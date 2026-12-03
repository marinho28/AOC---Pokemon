# Tier 2 Runtime Tests (Boundary Value Analysis & Negative Testing) for Features F6..F18
# PowerShell 5.1 Desktop compatible.

Set-StrictMode -Version Latest

$script:E2EM2_T2_HELPERS = Join-Path (Split-Path -Parent (Split-Path -Parent $PSCommandPath)) "lib\runtime_helpers.ps1"
. $script:E2EM2_T2_HELPERS

function New-E2EM2T2Case {
    param(
        [string]$Id,
        [string]$Feature,
        [string]$Name,
        [scriptblock]$ScriptBlock
    )
    return @{
        Id          = $Id
        Tier        = 2
        Feature     = $Feature
        Name        = $Name
        ScriptBlock = $ScriptBlock
    }
}

function Get-Tier2RuntimeTests {
    $tests = New-Object System.Collections.ArrayList

    # =========================================================================
    # F6 — Pure-ASM Image Pipeline Boundaries & Negative [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F6-01" -Feature "F6" -Name "Zero .c/.h files in target ASM directory (or assets in cref mode)" -ScriptBlock {
        param($Context)
        if ($Context.Mode -ieq "asm") {
            $tDir = [string]$Context["TargetDir"]
            $cFiles = @(Get-ChildItem -LiteralPath $tDir -Recurse -File | Where-Object { $_.Extension -ieq ".c" -or $_.Extension -ieq ".h" })
            Assert-Equal $cFiles.Count 0 "Disallowed .c/.h files found in $tDir"
        }
        else {
            $assetsDir = Join-Path ([string]$Context["RefDir"]) "assets"
            $cInAssets = @(Get-ChildItem -LiteralPath $assetsDir -Recurse -File | Where-Object { $_.Extension -ieq ".c" -or $_.Extension -ieq ".h" })
            Assert-Equal $cInAssets.Count 0 "Unexpected .c/.h inside assets"
            Assert-True (Test-Path -LiteralPath (Get-E2EM2TargetExePath -Context $Context) -PathType Leaf) "Target exe missing"
        }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F6-02" -Feature "F6" -Name "Missing title_cover.png degrades gracefully to solid fallback #0E121C" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context -BeforeLaunch {
            param($wd)
            $cover = Join-Path $wd "assets\ui\title_cover.png"
            if (Test-Path -LiteralPath $cover) { Remove-Item -LiteralPath $cover -Force }
        }
        try {
            [LolomonE2E.Win32Driver]::WaitFrames(8)
            Assert-True ($h.Session.IsProcessAlive()) "Process crashed with missing title_cover.png"
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 100, 100)) 0x0E121C "Fallback title background RGB(14,18,28)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F6-03" -Feature "F6" -Name "Missing gym.jpg battle background degrades gracefully to sky fallback #AFD7F5" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st -BeforeLaunch {
            param($wd)
            $bg = Join-Path $wd "assets\backgrounds\gym.jpg"
            if (Test-Path -LiteralPath $bg) { Remove-Item -LiteralPath $bg -Force }
        }
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            Assert-True ($h.Session.IsProcessAlive()) "Process crashed with missing gym.jpg"
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 100)) 0xAFD7F5 "Fallback sky RGB(175,215,245)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F6-04" -Feature "F6" -Name "Alpha-channel sprite compositing around player in MAP_QUARTO (no black box)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 6; $st.PlayerTx = 15; $st.PlayerTy = 7; $st.PlayerDir = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            $png = Join-Path $h.WorkDir "alpha_quarto.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            # Player at (15,7) -> screen around (600, 280). Corners around sprite (590..650, 260..320) should NOT be uniform black 0x000000
            $blackHits = [LolomonE2E.Win32Driver]::CountColorInPngRegion($png, 595, 275, 50, 50, 0, 2, 0, 2, 0, 2)
            Assert-True ($blackHits -lt 800) "Detected large solid black alpha box around player sprite ($blackHits black px)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F6-05" -Feature "F6" -Name "All 33 species PNGs (front/back/icon 1..11) have valid PNG IHDR headers" -ScriptBlock {
        param($Context)
        $spritesDir = Join-Path (Join-Path (Get-E2EM2TargetSourceDir -Context $Context) "assets") "sprites"
        $checked = 0
        foreach ($prefix in @("front", "back", "icon")) {
            for ($id = 1; $id -le 11; $id++) {
                $p = Join-Path $spritesDir ("{0}_{1}.png" -f $prefix, $id)
                Assert-True (Test-Path -LiteralPath $p -PathType Leaf) "Missing sprite $p"
                $b = [System.IO.File]::ReadAllBytes($p)
                Assert-True ($b.Length -ge 24) "Sprite $p too short"
                Assert-Equal $b[0] 0x89 "$p PNG sig 0"
                Assert-Equal $b[1] 0x50 "$p PNG sig 1"
                Assert-Equal $b[2] 0x4E "$p PNG sig 2"
                Assert-Equal $b[3] 0x47 "$p PNG sig 3"
                Assert-Equal ([System.Text.Encoding]::ASCII.GetString($b, 12, 4)) "IHDR" "$p IHDR"
                $w = ([int]$b[16] -shl 24) -bor ([int]$b[17] -shl 16) -bor ([int]$b[18] -shl 8) -bor [int]$b[19]
                $ht = ([int]$b[20] -shl 24) -bor ([int]$b[21] -shl 16) -bor ([int]$b[22] -shl 8) -bor [int]$b[23]
                Assert-True ($w -gt 0 -and $w -le 1024 -and $ht -gt 0 -and $ht -le 1024) "$p invalid dimensions ${w}x${ht}"
                $checked++
            }
        }
        Assert-Equal $checked 33 "Checked 33 species PNGs"
    }))

    # =========================================================================
    # F7 — Window, Fonts & UI Helpers Boundaries & Negative [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F7-01" -Feature "F7" -Name "Missing pokemon_pixel.ttf falls back gracefully without crash" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context -BeforeLaunch {
            param($wd)
            $font = Join-Path $wd "assets\fonts\pokemon_pixel.ttf"
            if (Test-Path -LiteralPath $font) { Remove-Item -LiteralPath $font -Force }
        }
        try {
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504)
            [LolomonE2E.Win32Driver]::WaitFrames(8)
            Assert-True ($h.Session.IsProcessAlive()) "Process crashed with missing font"
            $gold = [LolomonE2E.Win32Driver]::CountColorInRegion($h.Hwnd, 120, 20, 560, 36, 200, 255, 170, 245, 20, 110)
            Assert-True ($gold -ge 15) "Fallback font did not render title text (gold=$gold)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F7-02" -Feature "F7" -Name "Double-buffered stability under rapid input spam (zero torn/black frames)" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504)
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            for ($i = 0; $i -lt 10; $i++) {
                $vk = if (($i % 2) -eq 0) { $script:VK_RIGHT } else { $script:VK_LEFT }
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $vk, 40)
                if (($i % 3) -eq 0) {
                    $avg = [LolomonE2E.Win32Driver]::RegionAverageRgb($h.Hwnd, 0, 0, 800, 600)
                    Assert-True (($avg[0] + $avg[1] + $avg[2]) -gt 40) "Black/torn frame during rapid input at iter $i"
                }
            }
            Assert-True ($h.Session.IsProcessAlive()) "Process died during input spam"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F7-03" -Feature "F7" -Name "Shutter transition locks WM_KEYDOWN input during active map_transition" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::SleepMs(160)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50) # triggers shutter
            [LolomonE2E.Win32Driver]::SleepMs(120)
            # Send Esc + Space mid-shutter -> should be ignored!
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 40)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 40)
            [LolomonE2E.Win32Driver]::SleepMs(1350)
            # Should land cleanly in GUI_STATE_INTRO (red triangle or '[ Pressione A / Z / ESPACO ]') or battle HUDs intact
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 42, 40)) 0xE8E8DC "Battle HUD not rendered cleanly after mid-shutter spam"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F7-04" -Feature "F7" -Name "Offscreen sprite/camera clipping near MAP_BOSQUE top-left corner (1,1)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 3; $st.PlayerTx = 1; $st.PlayerTy = 1; $st.PlayerDir = 2
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_LEFT -Steps 1
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1
            $avg = [LolomonE2E.Win32Driver]::RegionAverageRgb($h.Hwnd, 0, 0, 800, 600)
            Assert-True (($avg[0] + $avg[1] + $avg[2]) -gt 40) "Viewport blank near corner (1,1)"
            Assert-True ($h.Session.IsProcessAlive()) "Crash near map border"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F7-05" -Feature "F7" -Name "DT_WORDBREAK wraps long Mom dialog text inside dialog box bounds" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 1; $st.PlayerTx = 11; $st.PlayerTy = 7; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            $png = Join-Path $h.WorkDir "wordbreak.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            # Dark text RGB(32,32,32) inside [148..744, 476..548], and NO text leaking outside right border (772..798)
            $textPx = [LolomonE2E.Win32Driver]::CountColorInPngRegion($png, 148, 476, 590, 70, 0, 60, 0, 60, 0, 60)
            Assert-True ($textPx -ge 80) "Expected wrapped dialog text inside box (px=$textPx)"
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixelFromPng($png, 770, 520)) 0xE09A28 "Dialog border intact"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F8 — Battle Visuals, HUDs & FX Boundaries & Negative [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F8-01" -Feature "F8" -Name "Yellow HP bar color threshold (20% < ratio <= 50%: HP=18/48)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $mon = New-SpeciesPokemon -Id 1 -Level 7; $mon.CurrentHp = 18 # 18/48 = 37.5%
        $st.PlayerState.Team[0] = $mon
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            $yellow = [LolomonE2E.Win32Driver]::CountColorInRegion($h.Hwnd, 522, 354, 120, 10, 230, 255, 205, 240, 40, 75)
            Assert-True ($yellow -ge 100) "Expected yellow HP bar RGB(248,224,56) (hits=$yellow)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F8-02" -Feature "F8" -Name "Red HP bar color threshold (ratio <= 20%: HP=8/48)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $mon = New-SpeciesPokemon -Id 1 -Level 7; $mon.CurrentHp = 8 # 8/48 = 16.7%
        $st.PlayerState.Team[0] = $mon
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            $red = [LolomonE2E.Win32Driver]::CountColorInRegion($h.Hwnd, 522, 354, 60, 10, 230, 255, 70, 105, 40, 75)
            Assert-True ($red -ge 40) "Expected red HP bar RGB(248,88,56) (hits=$red)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F8-03" -Feature "F8" -Name "Zero EXP bar fill renders empty slot without blue pixels" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $mon = New-SpeciesPokemon -Id 1 -Level 5; $mon.CurrentExp = 0
        $st.PlayerState.Team[0] = $mon
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            $blue = [LolomonE2E.Win32Driver]::CountColorInRegion($h.Hwnd, 521, 389, 204, 4, 50, 80, 170, 200, 235, 255)
            Assert-Equal $blue 0 "Expected 0 blue EXP pixels when current_exp==0"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F8-04" -Feature "F8" -Name "Failed capture displays red beam/shatter alert and shards" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 7; $st.PlayerTx = 11; $st.PlayerTy = 6; $st.PlayerDir = 1; $st.GiraloloDone = 0
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 12
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGiraloloBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 475) # MOCHILA
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 208, 464) # Capsula AOC
            $sawRedFail = $false
            for ($i = 0; $i -lt 50; $i++) {
                [LolomonE2E.Win32Driver]::SleepMs(90)
                # Red fail title RGB(220,30,30) in [53..379, 467..497] or pulse dot RGB(230,40,40) at [362..374, 538..550]
                $redTitle = [LolomonE2E.Win32Driver]::CountColorInRegion($h.Hwnd, 53, 467, 326, 30, 195, 255, 10, 55, 10, 55)
                if ($redTitle -ge 20) { $sawRedFail = $true; break }
            }
            Assert-True $sawRedFail "Did not observe red capture failure alert text"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F8-05" -Feature "F8" -Name "Dual-type HUD renders two distinct type badges (Rabito Normal + Terra)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 4 -Level 5 # Rabito: Type1=1 Normal, Type2=5 Terra
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            $png = Join-Path $h.WorkDir "dual_badge.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            $t1 = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($png, 597, 330, 54, 11)
            $t2 = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($png, 660, 330, 42, 11)
            # Neither should be beige RGB(232,232,220) and they should differ from each other
            $diff12 = [Math]::Abs($t1[0] - $t2[0]) + [Math]::Abs($t1[1] - $t2[1]) + [Math]::Abs($t1[2] - $t2[2])
            Assert-True ($t1[0] -lt 210 -and $t2[0] -lt 210) "Type badges appear unpainted beige"
            Assert-True ($diff12 -gt 15) "Dual-type badges should have distinct colors (diff=$diff12)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F9 — Audio Engine Boundaries & Negative [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F9-01" -Feature "F9" -Name "8+ voice SFX saturation stability under rapid 15-click burst" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            for ($i = 0; $i -lt 15; $i++) {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_DOWN, 15)
            }
            Assert-True ($h.Session.IsProcessAlive()) "Process crashed under 15 rapid SFX voices"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F9-02" -Feature "F9" -Name "Rapid BGM mode switching (Title <-> CharSelect <-> Overworld <-> Title)" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            for ($i = 0; $i -lt 2; $i++) {
                [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504) # Title -> CharSelect
                [LolomonE2E.Win32Driver]::SleepMs(120)
                [LolomonE2E.Win32Driver]::RightClickClient($h.Hwnd, 400, 300) # CharSelect -> Title
                [LolomonE2E.Win32Driver]::SleepMs(120)
            }
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 220, 305) # Bruno -> Overworld
            [LolomonE2E.Win32Driver]::SleepMs(200)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 330) # MENU PRINCIPAL
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 408, 358) # SAIR S/ SALVAR -> Title
            [LolomonE2E.Win32Driver]::SleepMs(200)
            Assert-True ($h.Session.IsProcessAlive()) "Process died during rapid BGM switches"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F9-03" -Feature "F9" -Name "Missing and truncated SFX WAV files degrade gracefully" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 4; $st.PlayerTx = 17; $st.PlayerTy = 9; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st -BeforeLaunch {
            param($wd)
            $click = Join-Path $wd "assets\audio\sfx_click.wav"
            $door = Join-Path $wd "assets\audio\sfx_door.wav"
            if (Test-Path -LiteralPath $click) { Remove-Item -LiteralPath $click -Force }
            if (Test-Path -LiteralPath $door) { [System.IO.File]::WriteAllBytes($door, [byte[]](1..10)) }
        }
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_UP, 50); [LolomonE2E.Win32Driver]::SleepMs(1400)
            Assert-True ($h.Session.IsProcessAlive()) "Process crashed with missing/corrupt SFX WAVs"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F9-04" -Feature "F9" -Name "Missing BGM files degrade gracefully across Title and Battle" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st -BeforeLaunch {
            param($wd)
            foreach ($f in @("bgm_title.wav", "bgm_battle.mp3")) {
                $p = Join-Path $wd ("assets\audio\" + $f)
                if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force }
            }
        }
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            Assert-True ($h.Session.IsProcessAlive()) "Process crashed with missing BGM files"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F9-05" -Feature "F9" -Name "Clean WM_CLOSE shutdown during active BGM and SFX playback" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504)
            [LolomonE2E.Win32Driver]::SleepMs(80)
            Assert-True ($h.Session.CloseGame(3000)) "Clean close timed out with active audio"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F10 — Battle Turn Engine Boundaries & Negative [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F10-01" -Feature "F10" -Name "Maratona (+3 agility) flips Turn 2 initiative vs faster Rocky Lv8" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 5 -Level 5 # Trincaco AGI=4, moves=[2 Arranhar, 11 Maratona, 1 Investida]
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            # Turn 1: Maratona (4+3 = 7 == Rocky Lv8 AGI=7)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 302, 479) # Maratona
            [LolomonE2E.Win32Driver]::SleepMs(500)
            for ($s = 0; $s -lt 8; $s++) {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                [LolomonE2E.Win32Driver]::SleepMs(300)
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
            }
            # Turn 2: Investida (unlocked Lv5, Move 2? Trincaco Move 2 is Investida, learn_level=5!)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539) # Investida (16f ~272ms -> msg 1 damage)
            [LolomonE2E.Win32Driver]::SleepMs(750)
            # Enemy HP bar should drain on Turn 2 first attack (right side of enemy bar has gray)
            $enemyGray = [LolomonE2E.Win32Driver]::CountColorInRegion($h.Hwnd, 235, 68, 50, 6, 55, 75, 60, 80, 68, 88)
            Assert-True ($enemyGray -ge 15) "Expected Trincaco to act first on Turn 2 after Maratona (enemyGray=$enemyGray)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F10-02" -Feature "F10" -Name "KO mid-turn cancels enemy counterattack (Player HP preserved)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 12 # AGI=13, Folha Cortante 1-2 shots Rocky Lv6
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539) # Folha Cortante
            [LolomonE2E.Win32Driver]::SleepMs(700)
            # Advance until either MAIN_MENU (Turn 1 survived -> capture HP) or Overworld (if 1-hit crit KO!)
            $enteredTurn2 = $false
            for ($s = 0; $s -lt 8; $s++) {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                [LolomonE2E.Win32Driver]::SleepMs(300)
                if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6) { break }
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { $enteredTurn2 = $true; break }
            }
            if ($enteredTurn2) {
                # Record pre-KO Player HP bar green pixels
                $preGreen = [LolomonE2E.Win32Driver]::CountColorInRegion($h.Hwnd, 522, 354, 200, 10, 100, 125, 235, 255, 155, 180)
                [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
                [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539) # KO hit
                [LolomonE2E.Win32Driver]::SleepMs(700)
                for ($s = 0; $s -lt 6; $s++) {
                    $postGreen = [LolomonE2E.Win32Driver]::CountColorInRegion($h.Hwnd, 522, 354, 200, 10, 100, 125, 235, 255, 155, 180)
                    Assert-True ([Math]::Abs($postGreen - $preGreen) -le 5) "Enemy attacked after KO! pre=$preGreen post=$postGreen"
                    [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                    [LolomonE2E.Win32Driver]::SleepMs(300)
                    if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13) -eq 0xE0A028 -or [LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6) { break }
                }
            }
            else {
                # 1-hit crit KO: verify Player took 0 damage!
                [LolomonE2E.Win32Driver]::SleepMs(1200)
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(200)
                $saved = Save-E2EM2AndReadV5 -Handle $h
                Assert-Equal $saved.PlayerState.Team[0].CurrentHp $saved.PlayerState.Team[0].MaxHp "1-hit KO should take 0 enemy damage"
            }
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F10-03" -Feature "F10" -Name "Locked Lv7 move blocked in MOVE_SELECT; Esforco executes" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539) # Locked Folha Cortante
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            # Detail panel border RGB(224,144,40) at (409, 450) proves still in MOVE_SELECT
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 409, 450)) 0xE09028 "Locked move should keep MOVE_SELECT open"
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 302, 539) # Esforco
            [LolomonE2E.Win32Driver]::SleepMs(400)
            Assert-True ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 409, 450) -ne 0xE09028) "Esforco should execute turn and leave MOVE_SELECT"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F10-04" -Feature "F10" -Name "0-PP move blocked and fallback to infinite-PP Esforco succeeds" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $mon = New-SpeciesPokemon -Id 1 -Level 5
        $mon.Moves[0].CurrentPp = 0; $mon.Moves[1].CurrentPp = 0
        $st.PlayerState.Team[0] = $mon
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 479) # 0-PP Arranhar
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 409, 450)) 0xE09028 "0-PP move should not execute"
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 302, 539) # Esforco
            [LolomonE2E.Win32Driver]::SleepMs(500)
            Assert-True ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 409, 450) -ne 0xE09028) "Esforco should execute when other moves have 0 PP"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F10-05" -Feature "F10" -Name "Total team wipe blackout respawns at MAP_QUARTO (15,7) with full heal" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $mon = New-SpeciesPokemon -Id 4 -Level 5; $mon.CurrentHp = 1; $mon.Moves[0].CurrentPp = 2
        $st.PlayerState.Team[0] = $mon
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 479) # Arranhar -> Rocky Lv8 faster, KOs Rabito!
            [LolomonE2E.Win32Driver]::SleepMs(700)
            for ($s = 0; $s -lt 8; $s++) {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                [LolomonE2E.Win32Driver]::SleepMs(300)
                if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6) { break }
            }
            [LolomonE2E.Win32Driver]::SleepMs(1400)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50) # dismiss Mom blackout dialog
            [LolomonE2E.Win32Driver]::SleepMs(250)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.CurrentMap 6 "Respawned in MAP_QUARTO"
            Assert-Equal $saved.PlayerTx 15 "Respawn Tx"
            Assert-Equal $saved.PlayerTy 7 "Respawn Ty"
            Assert-Equal $saved.PlayerDir 2 "Respawn Dir DIR_LEFT"
            Assert-Equal $saved.PlayerState.Team[0].CurrentHp $saved.PlayerState.Team[0].MaxHp "Team full HP on blackout"
            Assert-Equal $saved.PlayerState.Team[0].Moves[0].CurrentPp $saved.PlayerState.Team[0].Moves[0].MaxPp "Team full PP on blackout"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F11 — Battle Menus & Capture Boundaries & Negative [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F11-01" -Feature "F11" -Name "Flee blocked in Trainer/Gym battle and returns to MAIN_MENU" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 544) # FUGIR
            [LolomonE2E.Win32Driver]::SleepMs(250)
            Assert-True (-not (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd)) "Should show blocked flee message"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-True (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) "Should return to MAIN_MENU after blocked flee"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F11-02" -Feature "F11" -Name "Capture blocked in Trainer/Gym battle and Capsula AOC preserved" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 12
        $st.PlayerState.Bag[0].Count = 5
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 208, 464) # Capsula AOC
            [LolomonE2E.Win32Driver]::SleepMs(200)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            Assert-True (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) "Should return to MAIN_MENU without capture"
            # Win battle and verify Bag[0].Count == 5
            for ($t = 0; $t -lt 3; $t++) {
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) {
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539); [LolomonE2E.Win32Driver]::SleepMs(700)
                    for ($s = 0; $s -lt 8; $s++) {
                        [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(300)
                        if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6) { break }
                        if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
                    }
                }
            }
            [LolomonE2E.Win32Driver]::SleepMs(1200)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(200)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerState.Bag[0].Count 5 "Capsula AOC preserved when blocked in trainer battle"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F11-03" -Feature "F11" -Name "Wild capture fails at HP*4 >= max_hp (Giralolo full HP, Capsula consumed)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 7; $st.PlayerTx = 11; $st.PlayerTy = 6; $st.PlayerDir = 1; $st.GiraloloDone = 0
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 12
        $st.PlayerState.Bag[0].Count = 5
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGiraloloBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 208, 464) # Capsula AOC
            [LolomonE2E.Win32Driver]::SleepMs(4400)
            # Advance fail messages (either returns to MAIN_MENU or enemy fled -> Overworld)
            for ($s = 0; $s -lt 8; $s++) {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(280)
                if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6 -or
                    [LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13) -eq 0xE0A028) { break }
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) {
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 544) # FUGIR (wild)
                    [LolomonE2E.Win32Driver]::SleepMs(300)
                    [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                    [LolomonE2E.Win32Driver]::SleepMs(1400)
                    break
                }
            }
            if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6) {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(200)
            }
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.GiraloloDone 0 "Giralolo not captured at full HP"
            Assert-Equal $saved.PlayerState.Bag[0].Count 4 "Capsula consumed on failed attempt"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F11-04" -Feature "F11" -Name "Pocao at full HP and Revive with 0 fainted blocked and preserved" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 12 # full 68/68
        $st.PlayerState.Bag[1].Count = 2; $st.PlayerState.Bag[2].Count = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 208, 506) # Pocao at full HP
            [LolomonE2E.Win32Driver]::SleepMs(200)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            Assert-True (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) "Should return directly to MAIN_MENU without enemy turn"
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 208, 548) # Revive with 0 fainted
            [LolomonE2E.Win32Driver]::SleepMs(200)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            # Win and verify counts unchanged
            for ($t = 0; $t -lt 3; $t++) {
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) {
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539); [LolomonE2E.Win32Driver]::SleepMs(700)
                    for ($s = 0; $s -lt 8; $s++) {
                        [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(300)
                        if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6) { break }
                        if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
                    }
                }
            }
            [LolomonE2E.Win32Driver]::SleepMs(1200)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(200)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerState.Bag[1].Count 2 "Pocao preserved"
            Assert-Equal $saved.PlayerState.Bag[2].Count 1 "Revive preserved"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F11-05" -Feature "F11" -Name "0-count bag item blocked, fainted team switch blocked, VOLTAR & RightClick return MAIN_MENU" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 5
        $f = New-SpeciesPokemon -Id 4 -Level 5; $f.CurrentHp = 0
        $st.PlayerState.Team[1] = $f; $st.PlayerState.TeamCount = 2
        $st.PlayerState.Bag[0].Count = 0; $st.PlayerState.Bag[1].Count = 0; $st.PlayerState.Bag[2].Count = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 208, 464) # 0 Capsulas
            [LolomonE2E.Win32Driver]::SleepMs(200)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-True (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) "Returned to MAIN_MENU after 0-item msg"

            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 596, 553) # VOLTAR [B]
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-True (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) "VOLTAR returned to MAIN_MENU"

            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 544); [LolomonE2E.Win32Driver]::WaitFrames(4) # POKEMON
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 293, 459) # fainted slot 1 ignored
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 409, 450)) 0xE09028 "Still in TEAM_MENU after clicking fainted slot"
            [LolomonE2E.Win32Driver]::RightClickClient($h.Hwnd, 400, 300)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-True (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) "WM_RBUTTONUP returned to MAIN_MENU"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F12 — 10 Overworld Maps & Collisions Boundaries & Negative [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F12-01" -Feature "F12" -Name "MAP_VILA pier walkability (15..16,13..15) vs water boundaries" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 0; $st.PlayerTx = 15; $st.PlayerTy = 15; $st.PlayerDir = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_DOWN -Steps 1 # blocked water (15,16)
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_LEFT -Steps 1 # blocked water (14,15)
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 1 # open pier (16,15)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerTx 16 "Pier Tx"
            Assert-Equal $saved.PlayerTy 15 "Pier Ty"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F12-02" -Feature "F12" -Name "MAP_VILA north exit road blocks tx=14 at ty=1 while tx=15 is open" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 0; $st.PlayerTx = 14; $st.PlayerTy = 2; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 # blocked by (14,1) tree
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 1 # (15,2)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.CurrentMap 0 "Remains in MAP_VILA"
            Assert-Equal $saved.PlayerTx 15 "Tx"
            Assert-Equal $saved.PlayerTy 2 "Ty"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F12-03" -Feature "F12" -Name "MAP_CAVERNA 'G' tile becomes walkable when giralolo_done == 1" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 7; $st.PlayerTx = 11; $st.PlayerTy = 6; $st.PlayerDir = 1; $st.GiraloloDone = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerTx 11 "Caverna Tx"
            Assert-Equal $saved.PlayerTy 5 "Walked onto G tile when giralolo_done==1"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F12-04" -Feature "F12" -Name "MAP_CIDADE Fountain and Gym wall collisions block movement" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 4; $st.PlayerTx = 8; $st.PlayerTy = 5; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 # blocked Gym wall (8,4)
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_DOWN -Steps 3 # (8,8)
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 1 # blocked Fountain (9,8)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerTx 8 "Cidade Tx"
            Assert-Equal $saved.PlayerTy 8 "Cidade Ty"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F12-05" -Feature "F12" -Name "MAP_QUARTO bed and ty=4 upper furniture collision bounds" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 6; $st.PlayerTx = 15; $st.PlayerTy = 7; $st.PlayerDir = 3
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 1 # blocked bed (16,7)
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 3 # (15,6), (15,5), blocked at (15,4)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerTx 15 "Quarto Tx"
            Assert-Equal $saved.PlayerTy 5 "Quarto Ty"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F13 — Movement, Camera, Doors & Portal Boundaries & Negative [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F13-01" -Feature "F13" -Name "MAP_VILA -> MAP_BOSQUE north exit blocked with dialog when team_count == 0" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 0; $st.PlayerTx = 15; $st.PlayerTy = 2; $st.PlayerDir = 1
        $st.PlayerState.TeamCount = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 -StepWaitMs 450
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520)) 0xF4F2E6 "Expected warning dialog blocking Bosque entry"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.CurrentMap 0 "Still in MAP_VILA"
            Assert-Equal $saved.PlayerTy 2 "Blocked at Ty=2"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F13-02" -Feature "F13" -Name "Quarto Wardrobe portal blocked before Gym Leader vs allowed after" -ScriptBlock {
        param($Context)
        $st0 = New-SaveV5State; $st0.CurrentMap = 6; $st0.PlayerTx = 11; $st0.PlayerTy = 5; $st0.PlayerDir = 1; $st0.GymLeaderDefeated = 0
        $h0 = Start-E2EM2GameFromV5 -Context $Context -State $st0
        try {
            Step-E2EM2Tile -Hwnd $h0.Hwnd -Vk $script:VK_UP -Steps 1 -StepWaitMs 450
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h0.Hwnd, 400, 520)) 0xF4F2E6 "Wardrobe blocked dialog"
            [LolomonE2E.Win32Driver]::SendKey($h0.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(150)
            $s0 = Save-E2EM2AndReadV5 -Handle $h0
            Assert-Equal $s0.CurrentMap 6 "Remains in MAP_QUARTO"
        }
        finally { Stop-E2EM2Session $h0 }

        $st1 = New-SaveV5State; $st1.CurrentMap = 6; $st1.PlayerTx = 11; $st1.PlayerTy = 5; $st1.PlayerDir = 1; $st1.GymLeaderDefeated = 1
        $h1 = Start-E2EM2GameFromV5 -Context $Context -State $st1
        try {
            Step-E2EM2Tile -Hwnd $h1.Hwnd -Vk $script:VK_UP -Steps 1 -StepWaitMs 550
            $s1 = Save-E2EM2AndReadV5 -Handle $h1
            Assert-Equal $s1.CurrentMap 7 "Teleported to MAP_CAVERNA"
            Assert-Equal $s1.PlayerTx 11 "Caverna Tx"
            Assert-Equal $s1.PlayerTy 28 "Caverna Ty"

            Step-E2EM2Tile -Hwnd $h1.Hwnd -Vk $script:VK_DOWN -Steps 2 -StepWaitMs 500
            $sBack = Save-E2EM2AndReadV5 -Handle $h1
            Assert-Equal $sBack.CurrentMap 6 "Returned to MAP_QUARTO via Caverna wardrobe"
        }
        finally { Stop-E2EM2Session $h1 }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F13-03" -Feature "F13" -Name "Camera clamp and top-2px stretch headroom at MAP_VILA (15,2)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 0; $st.PlayerTx = 15; $st.PlayerTy = 2; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            $png = Join-Path $h.WorkDir "cam_headroom.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            # Top 32px strip should NOT be dark background RGB(15,20,30) = 0x0F141E; terrain stretches into it!
            $darkCount = [LolomonE2E.Win32Driver]::CountColorInPngRegion($png, 50, 0, 500, 30, 12, 18, 17, 23, 27, 33)
            Assert-True ($darkCount -lt 500) "Top headroom strip appears unstretched dark clear color ($darkCount)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F13-04" -Feature "F13" -Name "Step Care decay boundary (11 steps = no decay vs 12th step = -1)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 0; $st.PlayerTx = 5; $st.PlayerTy = 10; $st.PlayerDir = 3
        $st.CareStats[0] = @{ Hunger = 65; Hygiene = 65; Affection = 65 }
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 11 -StepWaitMs 410
            $s11 = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $s11.CareStats[0].Hunger 65 "No decay at 11 steps"
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 1 -StepWaitMs 410
            $s12 = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $s12.CareStats[0].Hunger 64 "Decayed by 1 on 12th step"
            Assert-Equal $s12.CareStats[0].Hygiene 64 "Hygiene decayed on 12th step"
            Assert-Equal $s12.CareStats[0].Affection 64 "Affection decayed on 12th step"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F13-05" -Feature "F13" -Name "LoloStore animated door and Gym direct arch round-trip" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 4; $st.PlayerTx = 2; $st.PlayerTy = 9; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_UP, 50); [LolomonE2E.Win32Driver]::SleepMs(1450)
            $inStore = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $inStore.CurrentMap 9 "MAP_LOLOSTORE"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_DOWN, 50); [LolomonE2E.Win32Driver]::SleepMs(1000)
            $backCid = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $backCid.CurrentMap 4 "Back in MAP_CIDADE"
            Assert-Equal $backCid.PlayerTx 2 "Cidade Tx"
            Assert-Equal $backCid.PlayerTy 9 "Cidade Ty"
        }
        finally { Stop-E2EM2Session $h }

        $st2 = New-SaveV5State; $st2.CurrentMap = 4; $st2.PlayerTx = 9; $st2.PlayerTy = 5; $st2.PlayerDir = 1
        $h2 = Start-E2EM2GameFromV5 -Context $Context -State $st2
        try {
            Step-E2EM2Tile -Hwnd $h2.Hwnd -Vk $script:VK_UP -Steps 1 -StepWaitMs 550
            $inGym = Save-E2EM2AndReadV5 -Handle $h2
            Assert-Equal $inGym.CurrentMap 5 "Direct arch entered MAP_GINASIO"
            Assert-Equal $inGym.PlayerTy 12 "Gym spawn Ty=12"
        }
        finally { Stop-E2EM2Session $h2 }
    }))

    # =========================================================================
    # F14 — NPCs & Lab Cutscene Boundaries & Negative [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F14-01" -Feature "F14" -Name "Lab cutscene locks input mid-walk (team==0) and skips when team_count > 0" -ScriptBlock {
        param($Context)
        $st0 = New-SaveV5State; $st0.CurrentMap = 0; $st0.PlayerTx = 24; $st0.PlayerTy = 9; $st0.PlayerDir = 1; $st0.PlayerState.TeamCount = 0
        $h0 = Start-E2EM2GameFromV5 -Context $Context -State $st0
        try {
            [LolomonE2E.Win32Driver]::SendKey($h0.Hwnd, $script:VK_UP, 50)
            [LolomonE2E.Win32Driver]::SleepMs(1250) # mid exclamation / walk-to-prof
            [LolomonE2E.Win32Driver]::SendKey($h0.Hwnd, $script:VK_RETURN, 50) # Start menu ignored!
            [LolomonE2E.Win32Driver]::SleepMs(1500)
            # Should NOT have Start menu open; should be in Lab chat page 1 (Prof nameplate)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h0.Hwnd, 100, 449)) 0xC47E1A "Lab cutscene completed into chat despite input"
        }
        finally { Stop-E2EM2Session $h0 }

        $st1 = New-SaveV5State; $st1.CurrentMap = 0; $st1.PlayerTx = 24; $st1.PlayerTy = 9; $st1.PlayerDir = 1; $st1.PlayerState.TeamCount = 1
        $h1 = Start-E2EM2GameFromV5 -Context $Context -State $st1
        try {
            [LolomonE2E.Win32Driver]::SendKey($h1.Hwnd, $script:VK_UP, 50); [LolomonE2E.Win32Driver]::SleepMs(1450)
            $s1 = Save-E2EM2AndReadV5 -Handle $h1
            Assert-Equal $s1.CurrentMap 2 "Entered MAP_LABORATORIO"
            Assert-Equal $s1.PlayerTy 12 "No cutscene walk-up when team_count > 0"
        }
        finally { Stop-E2EM2Session $h1 }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F14-02" -Feature "F14" -Name "Starter bench blocked with Prof Carvalho dialog until lab_prof_chat_done == 1" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 2; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1; $st.PlayerState.TeamCount = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 100, 449)) 0xC47E1A "Prof Carvalho warning dialog"
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520)) 0xF4F2E6 "Dialog box open, not Starter Select"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F14-03" -Feature "F14" -Name "Mom and Bed zero-team (team_count == 0) edge case dialogs run without crash" -ScriptBlock {
        param($Context)
        $st1 = New-SaveV5State; $st1.CurrentMap = 1; $st1.PlayerTx = 11; $st1.PlayerTy = 7; $st1.PlayerDir = 1; $st1.PlayerState.TeamCount = 0
        $h1 = Start-E2EM2GameFromV5 -Context $Context -State $st1
        try {
            [LolomonE2E.Win32Driver]::SendKey($h1.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(160)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h1.Hwnd, 400, 520)) 0xF4F2E6 "Mom zero-team dialog"
            [LolomonE2E.Win32Driver]::SendKey($h1.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(120)
            Assert-True ($h1.Session.IsProcessAlive()) "Alive after Mom zero-team dialog"
        }
        finally { Stop-E2EM2Session $h1 }

        $st2 = New-SaveV5State; $st2.CurrentMap = 6; $st2.PlayerTx = 15; $st2.PlayerTy = 7; $st2.PlayerDir = 3; $st2.PlayerState.TeamCount = 0
        $h2 = Start-E2EM2GameFromV5 -Context $Context -State $st2
        try {
            [LolomonE2E.Win32Driver]::SendKey($h2.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(160)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h2.Hwnd, 400, 520)) 0xF4F2E6 "Bed zero-team dialog"
            [LolomonE2E.Win32Driver]::SendKey($h2.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(120)
            Assert-True ($h2.Session.IsProcessAlive()) "Alive after Bed zero-team dialog"
        }
        finally { Stop-E2EM2Session $h2 }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F14-04" -Feature "F14" -Name "MAP_VILA Morador NPC and Lab Sign environmental dialogs open/close cleanly" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 0; $st.PlayerTx = 16; $st.PlayerTy = 10; $st.PlayerDir = 3
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(160)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520)) 0xF4F2E6 "Morador dialog"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(150)

            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 6 -StepWaitMs 410 # (22,10)
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 -StepWaitMs 150 # face Lab sign (22,9)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(160)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520)) 0xF4F2E6 "Lab sign dialog"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(150)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13)) 0xE0A028 "Closed cleanly back to OVW_SUB_NONE"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F14-05" -Feature "F14" -Name "Giralolo defeated (not captured) allows retry vs giralolo_done==1 disables boss" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 7; $st.PlayerTx = 11; $st.PlayerTy = 6; $st.PlayerDir = 1; $st.GiraloloDone = 0
        $m = New-SpeciesPokemon -Id 1 -Level 12; $m.Attack = 45; $m.MaxHp = 150; $m.CurrentHp = 150
        $st.PlayerState.Team[0] = $m
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGiraloloBattle -Handle $h
            for ($t = 0; $t -lt 4; $t++) {
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) {
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475); [LolomonE2E.Win32Driver]::WaitFrames(4)
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539); [LolomonE2E.Win32Driver]::SleepMs(700)
                    for ($s = 0; $s -lt 8; $s++) {
                        [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(280)
                        if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6) { break }
                        if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
                    }
                }
            }
            [LolomonE2E.Win32Driver]::SleepMs(1200)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(200)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.GiraloloDone 0 "GiraloloDone remains 0 after KO without capture"
            # Can re-trigger battle!
            Invoke-E2EM2TriggerGiraloloBattle -Handle $h
            Assert-True (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) "Giralolo retry battle did not trigger"
        }
        finally { Stop-E2EM2Session $h }

        # When giralolo_done == 1, Space at (11,6) does NOT trigger battle
        $stDone = New-SaveV5State; $stDone.CurrentMap = 7; $stDone.PlayerTx = 11; $stDone.PlayerTy = 6; $stDone.PlayerDir = 1; $stDone.GiraloloDone = 1
        $hDone = Start-E2EM2GameFromV5 -Context $Context -State $stDone
        try {
            [LolomonE2E.Win32Driver]::SendKey($hDone.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(300)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($hDone.Hwnd, 666, 13)) 0xE0A028 "Giralolo should not re-trigger when giralolo_done==1"
        }
        finally { Stop-E2EM2Session $hDone }
    }))

    # =========================================================================
    # F15 — Title, Char Select & Starter Select Boundaries & Negative [6 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F15-01" -Feature "F15" -Name "Title CARREGAR JOGO with no savegame.bin displays coral missing-save toast" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 527)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 241, 580)) 0xF06E5F "Toast coral border RGB(240,110,95)"
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 250, 580)) 0x161C2C "Toast dark fill RGB(22,28,44)"
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504)
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 10, 10)) 0x121A26 "Still interactive on Title"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F15-02" -Feature "F15" -Name "Title rejects 4856-byte savegame.bin with corrupt BAD! magic" -ScriptBlock {
        param($Context)
        $bad = New-Object byte[] 4856
        [Array]::Copy([System.Text.Encoding]::ASCII.GetBytes("BAD!"), 0, $bad, 0, 4)
        $h = Start-E2EM2Session -Context $Context -PreSaveBytes $bad
        try {
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 527)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 241, 580)) 0xF06E5F "Missing/invalid save toast shown"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F15-03" -Feature "F15" -Name "Title OOB clicks ignored vs exact inclusive edge (308,493)" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            foreach ($pt in @(@(307,504), @(495,504), @(401,492), @(401,562))) {
                [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, $pt[0], $pt[1])
                [LolomonE2E.Win32Driver]::WaitFrames(3)
                Assert-True ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 10, 10) -ne 0x121A26) "OOB click ($($pt[0]),$($pt[1])) left Title"
            }
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 308, 493) # Exact top-left NOVO JOGO
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 10, 10)) 0x121A26 "Exact inclusive edge (308,493) entered CharSelect"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F15-04" -Feature "F15" -Name "CharSelect gap and OOB clicks ignored vs exact inclusive edge (425,90)" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504); [LolomonE2E.Win32Driver]::WaitFrames(6)
            foreach ($pt in @(@(400,305), @(64,305), @(736,305), @(220,89), @(220,521))) {
                [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, $pt[0], $pt[1])
                [LolomonE2E.Win32Driver]::WaitFrames(3)
                Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 10, 10)) 0x121A26 "OOB/gap ($($pt[0]),$($pt[1])) left CharSelect"
            }
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 425, 90) # Exact top-left Bianca card
            [LolomonE2E.Win32Driver]::WaitFrames(8)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520)) 0xF4F2E6 "Exact edge (425,90) selected Bianca"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F15-05" -Feature "F15" -Name "Starter Select Esc returns to Overworld with TeamCount == 0" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 2; $st.PlayerTx = 8; $st.PlayerTy = 9; $st.PlayerDir = 3; $st.PlayerState.TeamCount = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            for ($i = 0; $i -lt 6; $i++) { [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(140) }
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 3 -StepWaitMs 420
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 267, 526)) 0x2CB25E "Entered Starter Select"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerState.TeamCount 0 "TeamCount remains 0 after Esc"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F15-06" -Feature "F15" -Name "Starter Select gap/OOB clicks ignored vs exact edges (478,523) and (76,523)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 2; $st.PlayerTx = 8; $st.PlayerTy = 9; $st.PlayerDir = 3; $st.PlayerState.TeamCount = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            for ($i = 0; $i -lt 6; $i++) { [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(140) }
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 3 -StepWaitMs 420
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            foreach ($pt in @(@(468,544), @(267,522), @(267,567))) {
                [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, $pt[0], $pt[1]); [LolomonE2E.Win32Driver]::WaitFrames(3)
                Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 267, 526)) 0x2CB25E "Gap/OOB click ($($pt[0]),$($pt[1])) left Starter Select"
            }
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 478, 523) # Exact edge VOLTAR
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13)) 0xE0A028 "VOLTAR edge returned to Overworld"

            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 76, 523) # Exact edge ESCOLHER
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerState.TeamCount 1 "ESCOLHER edge selected Bearso"
            Assert-Equal $saved.PlayerState.Team[0].Id 1 "Bearso ID 1"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F16 — Start, Team, Learn Move & Bag Boundaries & Negative [7 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F16-01" -Feature "F16" -Name "Start Menu LOLOMONS and CUIDAR blocked with dialog when team_count == 0" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 6; $st.PlayerTx = 15; $st.PlayerTy = 7; $st.PlayerState.TeamCount = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 90) # LOLOMONS
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520)) 0xF4F2E6 "Team==0 LOLOMONS blocked dialog"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)

            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 138) # CUIDAR
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520)) 0xF4F2E6 "Team==0 CUIDAR blocked dialog"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F16-02" -Feature "F16" -Name "Start Menu gap/OOB clicks ignored vs exact inclusive edge (527,70)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            foreach ($pt in @(@(645,114), @(200,200))) {
                [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, $pt[0], $pt[1]); [LolomonE2E.Win32Driver]::WaitFrames(3)
                Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 516, 200)) 0xF0A528 "Gap/OOB ($($pt[0]),$($pt[1])) closed Start Menu"
            }
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 527, 70) # Exact edge LOLOMONS
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 41, 200)) 0xF0A528 "Exact edge (527,70) opened Team Menu"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F16-03" -Feature "F16" -Name "Release last Lolomon blocked with red modal; CANCELAR aborts 2-mon release" -ScriptBlock {
        param($Context)
        $st1 = New-SaveV5State
        $h1 = Start-E2EM2GameFromV5 -Context $Context -State $st1
        try {
            [LolomonE2E.Win32Driver]::SendKey($h1.Hwnd, [int][char]'T', 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h1.Hwnd, 677, 105) # [LIBERAR] on last mon
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h1.Hwnd, 121, 166)) 0xDC322D "Red warning modal RGB(220,50,45)"
            [LolomonE2E.Win32Driver]::ClickClient($h1.Hwnd, 400, 331) # ENTENDIDO
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            $s1 = Save-E2EM2AndReadV5 -Handle $h1 -FromSubMenu
            Assert-Equal $s1.PlayerState.TeamCount 1 "Last mon preserved"
        }
        finally { Stop-E2EM2Session $h1 }

        $st2 = New-SaveV5State
        $st2.PlayerState.Team[1] = New-SpeciesPokemon -Id 2 -Level 5; $st2.PlayerState.TeamCount = 2
        $h2 = Start-E2EM2GameFromV5 -Context $Context -State $st2
        try {
            [LolomonE2E.Win32Driver]::SendKey($h2.Hwnd, [int][char]'T', 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h2.Hwnd, 677, 105)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h2.Hwnd, 517, 337) # CANCELAR
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            $s2 = Save-E2EM2AndReadV5 -Handle $h2 -FromSubMenu
            Assert-Equal $s2.PlayerState.TeamCount 2 "CANCELAR aborted release"
        }
        finally { Stop-E2EM2Session $h2 }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F16-04" -Feature "F16" -Name "Team Menu blocks switching active lead to fainted teammate" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 5
        $f = New-SpeciesPokemon -Id 2 -Level 5; $f.CurrentHp = 0
        $st.PlayerState.Team[1] = $f; $st.PlayerState.TeamCount = 2; $st.PlayerState.ActiveIdx = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'T', 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 200, 181) # click fainted card 1
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            $saved = Save-E2EM2AndReadV5 -Handle $h -FromSubMenu
            Assert-Equal $saved.PlayerState.ActiveIdx 0 "ActiveIdx unchanged on fainted click"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F16-05" -Feature "F16" -Name "GOLPES [G] button hidden and G key ignored without Giralolo in team" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'T', 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-True ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 665, 36) -ne 0x603496) "Purple GOLPES [G] button should not appear without Giralolo"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'G', 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-True ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 51, 31) -ne 0xB060E8) "Learn Move modal should not open without Giralolo"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F16-06" -Feature "F16" -Name "Giralolo Learn Move rejects duplicate move and VOLTAR [620..730,528..558] steps Stage 2->1" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 6 -Level 13 # moves=[14,11,2,13]
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'T', 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'G', 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 175, 122) # Slot 0 (Gira-Gira 14)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 235, 231) # Arranhar (ID 2, already known!)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            $pDup = Join-Path $h.WorkDir "learn_dup.png"
            $pS1 = Join-Path $h.WorkDir "learn_s1.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pDup)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 675, 543) # VOLTAR [B] in [620..730, 528..558] -> Stage 1
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pS1)
            Assert-True ([LolomonE2E.Win32Driver]::FramesDiffer($pDup, $pS1)) "VOLTAR from Stage 2 did not change to Stage 1"
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixelFromPng($pS1, 51, 31)) 0xB060E8 "Modal remained open at Stage 1"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            $saved = Save-E2EM2AndReadV5 -Handle $h -FromSubMenu
            Assert-Equal $saved.PlayerState.Team[0].Moves[0].Id 14 "Duplicate did not overwrite Slot 0"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F16-07" -Feature "F16" -Name "Overworld Bag empty/full-HP guards and mode-branched cursor-0 parity" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $m0 = New-SpeciesPokemon -Id 1 -Level 5; $m0.CurrentHp = 20 # injured
        $st.PlayerState.Team[0] = $m0
        $st.PlayerState.Bag[0].Count = 5; $st.PlayerState.Bag[1].Count = 2; $st.PlayerState.Bag[2].Count = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'B', 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            # Cursor starts at 0 (Capsula AOC); pressing Space calls execute_bag_ovw_action(0)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            # Also try Revive when 0 fainted -> no-op
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 610, 348); [LolomonE2E.Win32Driver]::WaitFrames(4)
            $saved = Save-E2EM2AndReadV5 -Handle $h -FromSubMenu
            Assert-Equal $saved.PlayerState.Bag[2].Count 1 "Revive with 0 fainted is no-op"
            if ($Context.Mode -ieq "cref") {
                Assert-Equal $saved.PlayerState.Bag[1].Count 1 "C bug: cursor 0 consumed Bag[1]"
                Assert-Equal $saved.PlayerState.Team[0].CurrentHp 35 "C bug: cursor 0 healed HP 20->35"
            }
            else {
                Assert-Equal $saved.PlayerState.Bag[1].Count 2 "ASM fix: cursor 0 is no-op"
                Assert-Equal $saved.PlayerState.Team[0].CurrentHp 20 "ASM fix: cursor 0 leaves HP=20"
            }
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F17 — Care, Store, Save UI, Profile & Exit Boundaries & Negative [7 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F17-01" -Feature "F17" -Name "Pou Care Mood exact integer-division boundaries (34/35, 59/60, 84/85)" -ScriptBlock {
        param($Context)
        $boundaries = @(
            @(@(34,34,34), "CARENTE"),
            @(@(35,35,34), "CARENTE"), # 104/3 = 34
            @(@(35,35,35), "TRANQUILO"),
            @(@(59,59,59), "TRANQUILO"),
            @(@(60,60,60), "FELIZ"),
            @(@(84,84,84), "FELIZ"),
            @(@(85,85,85), "RADIANTE!")
        )
        foreach ($b in $boundaries) {
            $st = New-SaveV5State
            $st.CareStats[0] = @{ Hunger = $b[0][0]; Hygiene = $b[0][1]; Affection = $b[0][2] }
            $h = Start-E2EM2GameFromV5 -Context $Context -State $st
            try {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
                [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 138); [LolomonE2E.Win32Driver]::WaitFrames(5)
                $png = Join-Path $h.WorkDir "mood_b.png"
                [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
                $mood = Test-E2EM2MoodFromPng -PngPath $png
                Assert-Equal $mood $b[1] "Mood boundary ($($b[0] -join ','))"
            }
            finally { Stop-E2EM2Session $h }
        }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F17-02" -Feature "F17" -Name "Care outside-pet click ignored and +25 actions clamp at 100" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CareStats[0] = @{ Hunger = 80; Hygiene = 90; Affection = 95 }
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 138); [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 80, 130) # outside [106..346,154..398]
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            $s0 = Save-E2EM2AndReadV5 -Handle $h -FromSubMenu
            Assert-Equal $s0.CareStats[0].Affection 95 "Outside pet click did not change Affection"

            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 138); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 145, 514); [LolomonE2E.Win32Driver]::SleepMs(200)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 315, 514); [LolomonE2E.Win32Driver]::SleepMs(200)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 485, 514); [LolomonE2E.Win32Driver]::SleepMs(200)
            $s1 = Save-E2EM2AndReadV5 -Handle $h -FromSubMenu
            Assert-Equal $s1.CareStats[0].Hunger 100 "Hunger clamped at 100"
            Assert-Equal $s1.CareStats[0].Hygiene 100 "Hygiene clamped at 100"
            Assert-Equal $s1.CareStats[0].Affection 100 "Affection clamped at 100"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F17-03" -Feature "F17" -Name "Care 12-step decay enforces floor 15 (16->15, 15 stays 15)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 0; $st.PlayerTx = 6; $st.PlayerTy = 10; $st.PlayerDir = 3
        $st.CareStats[0] = @{ Hunger = 16; Hygiene = 15; Affection = 15 }
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 12 -StepWaitMs 410
            $s1 = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $s1.CareStats[0].Hunger 15 "16->15"
            Assert-Equal $s1.CareStats[0].Hygiene 15 "Floor 15"
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_LEFT -Steps 12 -StepWaitMs 410
            $s2 = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $s2.CareStats[0].Hunger 15 "Remains at floor 15 after 2nd 12 steps"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F17-04" -Feature "F17" -Name "Lolo Store rejects insufficient credits (29/49/149) and allows exact boundary (30)" -ScriptBlock {
        param($Context)
        $cases = @(
            @(29, 400, 237, 29, 5),
            @(30, 400, 237, 0,  6),
            @(49, 400, 299, 49, 2),
            @(149,400, 361, 149,0)
        )
        foreach ($c in $cases) {
            $st = New-SaveV5State; $st.CurrentMap = 9; $st.PlayerTx = 3; $st.PlayerTy = 7; $st.PlayerDir = 1
            $st.PlayerState.Credits = $c[0]
            $h = Start-E2EM2GameFromV5 -Context $Context -State $st
            try {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
                [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, $c[1], $c[2]); [LolomonE2E.Win32Driver]::WaitFrames(4)
                [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 400, 437); [LolomonE2E.Win32Driver]::WaitFrames(4)
                $saved = Save-E2EM2AndReadV5 -Handle $h
                Assert-Equal $saved.PlayerState.Credits $c[3] "Credits with start $($c[0])"
                $bagIdx = if ($c[2] -eq 237) { 0 } elseif ($c[2] -eq 299) { 1 } else { 2 }
                Assert-Equal $saved.PlayerState.Bag[$bagIdx].Count $c[4] "Bag[$bagIdx] count with start $($c[0])"
            }
            finally { Stop-E2EM2Session $h }
        }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F17-05" -Feature "F17" -Name "Exit Confirm CANCELAR stays in Start Menu and SAIR S/ SALVAR discards edits" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CareStats[0] = @{ Hunger = 50; Hygiene = 50; Affection = 50 }
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 138); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 145, 514); [LolomonE2E.Win32Driver]::SleepMs(200) # Hunger=75 in RAM
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 330); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 575, 358); [LolomonE2E.Win32Driver]::WaitFrames(4) # CANCELAR
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 516, 200)) 0xF0A528 "CANCELAR returned to Start Menu"
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 378); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 408, 358); [LolomonE2E.Win32Driver]::SleepMs(450) # SAIR S/ SALVAR
            Assert-True (-not $h.Session.IsProcessAlive()) "Process did not exit on SAIR S/ SALVAR"
            $disk = Read-SaveV5File -Path (Join-Path $h.WorkDir "savegame.bin")
            Assert-Equal $disk.CareStats[0].Hunger 50 "SAIR S/ SALVAR discarded in-memory Hunger=75"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F17-06" -Feature "F17" -Name "Care footer gap (230,514) and Save gap (400,473) ignored vs Care VOLTAR edge (576,490)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CareStats[0] = @{ Hunger = 50; Hygiene = 50; Affection = 50 }
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 138); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 230, 514); [LolomonE2E.Win32Driver]::WaitFrames(4) # 12px gap
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 576, 490); [LolomonE2E.Win32Driver]::WaitFrames(4) # exact VOLTAR edge
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 516, 200)) 0xF0A528 "Exact edge (576,490) returned to Start Menu"

            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 234); [LolomonE2E.Win32Driver]::WaitFrames(4) # SALVAR
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 400, 473); [LolomonE2E.Win32Driver]::WaitFrames(4) # gap between SALVAR & VOLTAR
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 120, 350)) 0x202E44 "Save gap kept status box blue"
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 582, 473); [LolomonE2E.Win32Driver]::WaitFrames(4)
            $saved = Save-E2EM2AndReadV5 -Handle $h -FromSubMenu
            Assert-Equal $saved.CareStats[0].Hunger 50 "Care gap did not modify Hunger"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F17-07" -Feature "F17" -Name "Profile VOLTAR AO MENU and WM_RBUTTONUP from Care/Save return to Start Menu" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'P', 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 400, 530); [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 516, 200)) 0xF0A528 "Profile VOLTAR returned to Start Menu"

            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 138); [LolomonE2E.Win32Driver]::WaitFrames(4) # CUIDAR
            [LolomonE2E.Win32Driver]::RightClickClient($h.Hwnd, 400, 300); [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 516, 200)) 0xF0A528 "RightClick Care returned to Start Menu"

            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 234); [LolomonE2E.Win32Driver]::WaitFrames(4) # SALVAR
            [LolomonE2E.Win32Driver]::RightClickClient($h.Hwnd, 400, 300); [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 516, 200)) 0xF0A528 "RightClick Save returned to Start Menu"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F18 — Save V5, WndProc & 60 FPS Loop Boundaries & Negative [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F18-01" -Feature "F18" -Name "Atomic save overwrite preserves 4856 B and increments PlayTimeSeconds" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.PlayTimeSeconds = 120
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SleepMs(2200)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal ((Get-Item -LiteralPath (Join-Path $h.WorkDir "savegame.bin")).Length) 4856 "Exact 4856 B"
            Assert-True (-not (Test-Path -LiteralPath (Join-Path $h.WorkDir "savegame.bin.tmp"))) "No .tmp leftover"
            Assert-True ($saved.PlayTimeSeconds -ge 122) "Expected PlayTimeSeconds >= 122, got $($saved.PlayTimeSeconds)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F18-02" -Feature "F18" -Name "Truncated 100-byte corrupt savegame.bin rejected cleanly on Load" -ScriptBlock {
        param($Context)
        $trunc = New-Object byte[] 100
        [Array]::Copy([System.Text.Encoding]::ASCII.GetBytes("AOCP"), 0, $trunc, 0, 4)
        $h = Start-E2EM2Session -Context $Context -PreSaveBytes $trunc
        try {
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 527)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-True ($h.Session.IsProcessAlive()) "Process crashed on truncated save"
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 241, 580)) 0xF06E5F "Toast rejected truncated save"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F18-03" -Feature "F18" -Name "Wrong magic XXXX 4856-byte savegame.bin rejected cleanly on Load" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.Magic = "XXXX"
        $h = Start-E2EM2Session -Context $Context -PreSaveState $st
        try {
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 527)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            Assert-True ($h.Session.IsProcessAlive()) "Process crashed on wrong magic"
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 241, 580)) 0xF06E5F "Toast rejected wrong magic"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F18-04" -Feature "F18" -Name "All-zero CareStats (0,0,0) in V5 fixture resets cleanly to default (65,65,65)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $st.CareStats[0] = @{ Hunger = 0; Hygiene = 0; Affection = 0 }
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.CareStats[0].Hunger 65 "Default hunger 65"
            Assert-Equal $saved.CareStats[0].Hygiene 65 "Default hygiene 65"
            Assert-Equal $saved.CareStats[0].Affection 65 "Default affection 65"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T2Case -Id "T2-F18-05" -Feature "F18" -Name "Single-slot savegame.bin writes strictly inside isolated WorkDir (RefDir untouched)" -ScriptBlock {
        param($Context)
        $refSave = Join-Path ([string]$Context["RefDir"]) "savegame.bin"
        $beforeHash = (Get-FileHash -LiteralPath $refSave -Algorithm SHA256).Hash
        $st = New-SaveV5State; $st.PlayerState.Credits = 999
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerState.Credits 999 "Saved inside WorkDir"
            $afterHash = (Get-FileHash -LiteralPath $refSave -Algorithm SHA256).Hash
            Assert-Equal $afterHash $beforeHash "RefDir savegame.bin must never be modified"
        }
        finally { Stop-E2EM2Session $h }
    }))

    return $tests.ToArray()
}
