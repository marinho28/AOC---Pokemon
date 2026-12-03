# Tier 1 Runtime Tests (Category-Partition) for Features F6..F18
# PowerShell 5.1 Desktop compatible.

Set-StrictMode -Version Latest

$script:E2EM2_T1_HELPERS = Join-Path (Split-Path -Parent (Split-Path -Parent $PSCommandPath)) "lib\runtime_helpers.ps1"
. $script:E2EM2_T1_HELPERS

function New-E2EM2T1Case {
    param(
        [string]$Id,
        [string]$Feature,
        [string]$Name,
        [scriptblock]$ScriptBlock
    )
    return @{
        Id          = $Id
        Tier        = 1
        Feature     = $Feature
        Name        = $Name
        ScriptBlock = $ScriptBlock
    }
}

function Get-Tier1RuntimeTests {
    $tests = New-Object System.Collections.ArrayList

    # =========================================================================
    # F6 — Pure-ASM Image Pipeline (PNG/JPG, no .c) [6 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F6-01" -Feature "F6" -Name "Asset inventory parity (279 files: 261 PNG, 5 JPG, 11 WAV, 1 MP3, 1 TTF)" -ScriptBlock {
        param($Context)
        $srcDir = Get-E2EM2TargetSourceDir -Context $Context
        $assetsDir = Join-Path $srcDir "assets"
        Assert-True (Test-Path -LiteralPath $assetsDir -PathType Container) "assets dir missing at $assetsDir"
        $files = @(Get-ChildItem -LiteralPath $assetsDir -Recurse -File)
        Assert-Equal $files.Count 279 "Total asset count"
        Assert-Equal (@($files | Where-Object { $_.Extension -ieq ".png" }).Count) 261 "PNG count"
        Assert-Equal (@($files | Where-Object { $_.Extension -ieq ".jpg" }).Count) 5 "JPG count"
        Assert-Equal (@($files | Where-Object { $_.Extension -ieq ".wav" }).Count) 11 "WAV count"
        Assert-Equal (@($files | Where-Object { $_.Extension -ieq ".mp3" }).Count) 1 "MP3 count"
        Assert-Equal (@($files | Where-Object { $_.Extension -ieq ".ttf" }).Count) 1 "TTF count"
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F6-02" -Feature "F6" -Name "Title cover PNG (title_cover.png) decoded and rendered" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::WaitFrames(10)
            $png = Join-Path $h.WorkDir "t1_f6_02.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            $avgTop = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($png, 0, 0, 800, 480)
            $avgBtn = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($png, 308, 493, 186, 70)
            Assert-True (($avgTop[0] + $avgTop[1] + $avgTop[2]) -gt 40) "Top title cover region appears black/blank"
            Assert-True (($avgBtn[0] + $avgBtn[1] + $avgBtn[2]) -gt 40) "Runic button region appears black/blank"
            # Verify title cover differs from missing-asset fallback #0E121C
            $px = [LolomonE2E.Win32Driver]::SamplePixelFromPng($png, 100, 100)
            Assert-True ($px -ne 0x0E121C) "Title screen rendered fallback solid fill instead of title_cover.png"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F6-03" -Feature "F6" -Name "Protagonist portrait and walk-sheet PNGs render and animate in CharSelect" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::WaitFrames(12)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504)
            [LolomonE2E.Win32Driver]::WaitFrames(10)
            $pngA = Join-Path $h.WorkDir "t1_f6_03_a.png"
            $pngB = Join-Path $h.WorkDir "t1_f6_03_b.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pngA)
            [LolomonE2E.Win32Driver]::WaitFrames(12)
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pngB)
            $avg = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($pngA, 65, 90, 310, 430)
            Assert-True (($avg[0] + $avg[1] + $avg[2]) -gt 60) "Character portrait card rendered blank"
            Assert-True ([LolomonE2E.Win32Driver]::FramesDiffer($pngA, $pngB)) "Walk preview sprites did not animate"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F6-04" -Feature "F6" -Name "Overworld map and props PNGs render distinctly (MAP_VILA vs MAP_BOSQUE)" -ScriptBlock {
        param($Context)
        $stVila = New-SaveV5State; $stVila.CurrentMap = 0; $stVila.PlayerTx = 15; $stVila.PlayerTy = 10
        $stBosq = New-SaveV5State; $stBosq.CurrentMap = 3; $stBosq.PlayerTx = 13; $stBosq.PlayerTy = 29
        $h1 = $null; $h2 = $null
        try {
            $h1 = Start-E2EM2GameFromV5 -Context $Context -State $stVila
            $p1 = Join-Path $h1.WorkDir "vila.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h1.Hwnd, $p1)
            $avg1 = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($p1, 0, 0, 800, 600)
            Assert-True (($avg1[0] + $avg1[1] + $avg1[2]) -gt 60) "MAP_VILA viewport blank"
            Stop-E2EM2Session $h1; $h1 = $null

            $h2 = Start-E2EM2GameFromV5 -Context $Context -State $stBosq
            $p2 = Join-Path $h2.WorkDir "bosque.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h2.Hwnd, $p2)
            $avg2 = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($p2, 0, 0, 800, 600)
            Assert-True (($avg2[0] + $avg2[1] + $avg2[2]) -gt 50) "MAP_BOSQUE viewport blank"
            $diff = [Math]::Abs($avg1[0] - $avg2[0]) + [Math]::Abs($avg1[1] - $avg2[1]) + [Math]::Abs($avg1[2] - $avg2[2])
            Assert-True ($diff -gt 8) "MAP_VILA and MAP_BOSQUE renders unexpectedly identical"
        }
        finally { Stop-E2EM2Session $h1; Stop-E2EM2Session $h2 }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F6-05" -Feature "F6" -Name "Battle JPG background (gym.jpg) and front/back PNG sprites render" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            $png = Join-Path $h.WorkDir "battle_gym.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            $bgAvg = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($png, 0, 0, 800, 200)
            Assert-True (($bgAvg[0] + $bgAvg[1] + $bgAvg[2]) -gt 60) "Gym battle background blank"
            # Verify not fallback sky RGB(175,215,245) at (400,100)
            $skyPx = [LolomonE2E.Win32Driver]::SamplePixelFromPng($png, 400, 100)
            Assert-True ($skyPx -ne 0xAFD7F5) "Gym JPG background fell back to solid sky color"
            $enemyAvg = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($png, 495, 12, 180, 180)
            $playerAvg = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($png, 130, 150, 210, 210)
            Assert-True (($enemyAvg[0] + $enemyAvg[1] + $enemyAvg[2]) -gt 50) "Enemy front sprite region blank"
            Assert-True (($playerAvg[0] + $playerAvg[1] + $playerAvg[2]) -gt 50) "Player back sprite region blank"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F6-06" -Feature "F6" -Name "Team menu icon PNGs (Bearso, Lavitite, Tubarina) render non-uniform" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 5
        $st.PlayerState.Team[1] = New-SpeciesPokemon -Id 2 -Level 5
        $st.PlayerState.Team[2] = New-SpeciesPokemon -Id 3 -Level 5
        $st.PlayerState.TeamCount = 3
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'T', 50)
            [LolomonE2E.Win32Driver]::WaitFrames(8)
            $png = Join-Path $h.WorkDir "team_icons.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            # Icon slots are at rx+8=68, ry+(68-52)/2 = 56+8 + i*76 = 79, 155, 231 (52x52)
            $i0 = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($png, 68, 79, 52, 52)
            $i1 = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($png, 68, 155, 52, 52)
            $i2 = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($png, 68, 231, 52, 52)
            Assert-True (($i0[0] + $i0[1] + $i0[2]) -gt 60) "Icon 0 blank"
            Assert-True (($i1[0] + $i1[1] + $i1[2]) -gt 60) "Icon 1 blank"
            Assert-True (($i2[0] + $i2[1] + $i2[2]) -gt 60) "Icon 2 blank"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F7 — 800x600 Double-Buffered Window, Fonts & UI Helpers [6 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F7-01" -Feature "F7" -Name "Exact 800x600 client dimensions and window creation" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            Assert-Equal $h.Session.ClientWidth 800 "ClientWidth"
            Assert-Equal $h.Session.ClientHeight 600 "ClientHeight"
            Assert-True ($h.Session.IsProcessAlive()) "Process should be alive"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F7-02" -Feature "F7" -Name "pokemon_pixel.ttf loaded and gold title text rendered in CharSelect" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::WaitFrames(12)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504)
            [LolomonE2E.Win32Driver]::WaitFrames(8)
            $png = Join-Path $h.WorkDir "char_font.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            $goldPixels = [LolomonE2E.Win32Driver]::CountColorInPngRegion($png, 120, 20, 560, 36, 210, 255, 180, 240, 20, 100)
            Assert-True ($goldPixels -ge 30) "Expected gold title text pixels >= 30, got $goldPixels"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F7-03" -Feature "F7" -Name "draw_round_box and draw_ui_btn render Start Menu 8 options" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50)
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            $png = Join-Path $h.WorkDir "start_menu.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            # Start Menu panel border RGB(240,165,40) at x=516, y=200
            $borderPx = [LolomonE2E.Win32Driver]::SamplePixelFromPng($png, 516, 200)
            Assert-Equal $borderPx 0xF0A528 "Start Menu gold border"
            # Focused option 0 border RGB(255,240,120) at x=528, y=71
            $focusPx = [LolomonE2E.Win32Driver]::SamplePixelFromPng($png, 528, 71)
            Assert-Equal $focusPx 0xFFF078 "Start Menu option 0 focus border"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F7-04" -Feature "F7" -Name "render_shutter_transition draws 12 alternating horizontal 50px bands" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::SleepMs(160)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            # Capture during 20-frame (~333ms) closing shutter
            $observedBand = $false
            for ($attempt = 0; $attempt -lt 6; $attempt++) {
                [LolomonE2E.Win32Driver]::SleepMs(45)
                $png = Join-Path $h.WorkDir ("shutter_" + $attempt + ".png")
                [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
                $leftEven = [LolomonE2E.Win32Driver]::SamplePixelFromPng($png, 20, 25)
                $rightOdd = [LolomonE2E.Win32Driver]::SamplePixelFromPng($png, 780, 75)
                if ($leftEven -eq 0x0C0F16 -or $rightOdd -eq 0x0C0F16) {
                    $observedBand = $true
                    break
                }
            }
            Assert-True $observedBand "Did not observe RGB(12,15,22) shutter bands during battle transition"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F7-05" -Feature "F7" -Name "draw_screen_fade_overlay fades in cleanly on MAP_CIDADE -> MAP_GINASIO" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 4; $st.PlayerTx = 9; $st.PlayerTy = 5; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            # Capture pre-entry and post-entry frames to confirm fade completes cleanly
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_UP, 50)
            [LolomonE2E.Win32Driver]::SleepMs(80)
            $pDark = Join-Path $h.WorkDir "fade_early.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pDark)
            [LolomonE2E.Win32Driver]::SleepMs(550)
            $pBright = Join-Path $h.WorkDir "fade_done.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pBright)
            $avgDark = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($pDark, 100, 100, 600, 400)
            $avgBright = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($pBright, 100, 100, 600, 400)
            $sumDark = $avgDark[0] + $avgDark[1] + $avgDark[2]
            $sumBright = $avgBright[0] + $avgBright[1] + $avgBright[2]
            Assert-True ($sumBright -gt $sumDark) "Expected settled frame brightness ($sumBright) > early fade brightness ($sumDark)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F7-06" -Feature "F7" -Name "Continuous 60 FPS animation updates without flicker on Title Screen" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            $frames = @()
            for ($i = 0; $i -lt 5; $i++) {
                $p = Join-Path $h.WorkDir ("pulse_" + $i + ".png")
                [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $p)
                $avg = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($p, 0, 0, 800, 600)
                Assert-True ($avg[0] -lt 240 -and ($avg[0] + $avg[1] + $avg[2]) -gt 30) "Frame $i showed white-flash or black-tear flicker"
                $frames += $p
                [LolomonE2E.Win32Driver]::WaitFrames(6)
            }
            $anyDiff = $false
            for ($i = 1; $i -lt $frames.Count; $i++) {
                if ([LolomonE2E.Win32Driver]::FramesDiffer($frames[0], $frames[$i])) {
                    $anyDiff = $true; break
                }
            }
            Assert-True $anyDiff "Expected Title cursor pulse animation across 30 frames"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F8 — Battle Visuals, HUDs, HP/XP Bars & FX/Capture Sprites [6 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F8-01" -Feature "F8" -Name "Enemy and Player Status HUDs render with beige interiors and dark borders" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            $png = Join-Path $h.WorkDir "huds.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            # Enemy HUD (35,30,270,64) interior at (42,40) = RGB(232,232,220) = 0xE8E8DC
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixelFromPng($png, 42, 40)) 0xE8E8DC "Enemy HUD beige interior"
            # Player HUD (470,318,270,84) interior at (478,326) = 0xE8E8DC
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixelFromPng($png, 478, 326)) 0xE8E8DC "Player HUD beige interior"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F8-02" -Feature "F8" -Name "ui_bottom_bar.png and 4 Battle Main Menu buttons shift on VK_RIGHT" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            $p0 = Join-Path $h.WorkDir "menu0.png"
            $p1 = Join-Path $h.WorkDir "menu1.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $p0)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RIGHT, 50)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $p1)
            $barAvg = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($p0, 0, 420, 800, 180)
            Assert-True (($barAvg[0] + $barAvg[1] + $barAvg[2]) -gt 100) "Bottom bar appears blank"
            Assert-True ([LolomonE2E.Win32Driver]::FramesDiffer($p0, $p1)) "Cursor did not shift from LUTAR to MOCHILA"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F8-03" -Feature "F8" -Name "Green HP bar (>50%) and Blue EXP bar (current_exp > 0) render accurately" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $mon = New-SpeciesPokemon -Id 1 -Level 7
        $mon.CurrentExp = 35
        $st.PlayerState.Team[0] = $mon
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            $png = Join-Path $h.WorkDir "bars.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            # Player HP bar fill (522..724, 354..364) Green RGB(112,248,168)
            $greenHits = [LolomonE2E.Win32Driver]::CountColorInPngRegion($png, 522, 354, 200, 10, 100, 125, 235, 255, 155, 180)
            Assert-True ($greenHits -ge 200) "Expected green HP bar fill >= 200 px, got $greenHits"
            # EXP bar fill (521..623, 389..393) Blue RGB(64,184,248)
            $blueHits = [LolomonE2E.Win32Driver]::CountColorInPngRegion($png, 521, 389, 100, 4, 50, 80, 170, 200, 235, 255)
            Assert-True ($blueHits -ge 50) "Expected blue EXP bar fill >= 50 px, got $blueHits"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F8-04" -Feature "F8" -Name "Attack Effect Animation alters enemy arena during move execution" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            $pre = Join-Path $h.WorkDir "fx_pre.png"
            $mid = Join-Path $h.WorkDir "fx_mid.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pre)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475) # LUTAR
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 302, 479) # Chicotada (FX_GRASS 28f ~476ms)
            [LolomonE2E.Win32Driver]::SleepMs(180)
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $mid)
            $ratio = [LolomonE2E.Win32Driver]::FrameDiffRatio($pre, $mid, 12)
            Assert-True ($ratio -gt 0.01) "Expected visible attack FX/message difference, diff ratio=$ratio"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F8-05" -Feature "F8" -Name "Capture Capsule Animation renders cyan beam over wild arena" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 7; $st.PlayerTx = 11; $st.PlayerTy = 6; $st.PlayerDir = 1; $st.GiraloloDone = 0
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 12
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGiraloloBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 475) # MOCHILA
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 208, 464) # Capsula AOC
            $sawCyan = $false
            for ($i = 0; $i -lt 25; $i++) {
                [LolomonE2E.Win32Driver]::SleepMs(80)
                $hits = [LolomonE2E.Win32Driver]::CountColorInRegion($h.Hwnd, 380, 60, 260, 240, 0, 140, 170, 255, 220, 255)
                if ($hits -ge 25) { $sawCyan = $true; break }
            }
            Assert-True $sawCyan "Did not observe cyan capture beam pixels during throw/beam phases"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F8-06" -Feature "F8" -Name "BG_CAVE (cave.jpg) and BG_GYM (gym.jpg) render distinct battle arenas" -ScriptBlock {
        param($Context)
        $stGym = New-SaveV5State; $stGym.CurrentMap = 5; $stGym.PlayerTx = 9; $stGym.PlayerTy = 6; $stGym.PlayerDir = 1
        $stCav = New-SaveV5State; $stCav.CurrentMap = 7; $stCav.PlayerTx = 11; $stCav.PlayerTy = 6; $stCav.PlayerDir = 1; $stCav.GiraloloDone = 0
        $h1 = $null; $h2 = $null
        try {
            $h1 = Start-E2EM2GameFromV5 -Context $Context -State $stGym
            Invoke-E2EM2TriggerGymBattle -Handle $h1
            $avg1 = [LolomonE2E.Win32Driver]::RegionAverageRgb($h1.Hwnd, 10, 10, 300, 150)
            Stop-E2EM2Session $h1; $h1 = $null

            $h2 = Start-E2EM2GameFromV5 -Context $Context -State $stCav
            Invoke-E2EM2TriggerGiraloloBattle -Handle $h2
            $avg2 = [LolomonE2E.Win32Driver]::RegionAverageRgb($h2.Hwnd, 10, 10, 300, 150)
            $diff = [Math]::Abs($avg1[0] - $avg2[0]) + [Math]::Abs($avg1[1] - $avg2[1]) + [Math]::Abs($avg1[2] - $avg2[2])
            Assert-True ($diff -gt 15) "BG_GYM and BG_CAVE top-left arena RGB too similar (diff=$diff)"
        }
        finally { Stop-E2EM2Session $h1; Stop-E2EM2Session $h2 }
    }))

    # =========================================================================
    # F9 — Audio Engine (3 BGMs + 9 SFX via WinMM) [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F9-01" -Feature "F9" -Name "All 3 BGM files present with valid RIFF/WAVE or MP3 data" -ScriptBlock {
        param($Context)
        $audioDir = Join-Path (Join-Path (Get-E2EM2TargetSourceDir -Context $Context) "assets") "audio"
        foreach ($wav in @("bgm_title.wav", "bgm_overworld.wav")) {
            $p = Join-Path $audioDir $wav
            Assert-True (Test-Path -LiteralPath $p -PathType Leaf) "Missing $wav"
            $fi = Get-Item -LiteralPath $p
            Assert-True ($fi.Length -gt 3000000) "$wav unexpectedly small ($($fi.Length))"
            $hdr = [System.IO.File]::ReadAllBytes($p)[0..11]
            Assert-Equal ([System.Text.Encoding]::ASCII.GetString($hdr, 0, 4)) "RIFF" "$wav RIFF"
            Assert-Equal ([System.Text.Encoding]::ASCII.GetString($hdr, 8, 4)) "WAVE" "$wav WAVE"
        }
        $mp3 = Join-Path $audioDir "bgm_battle.mp3"
        Assert-True (Test-Path -LiteralPath $mp3 -PathType Leaf) "Missing bgm_battle.mp3"
        Assert-True ((Get-Item -LiteralPath $mp3).Length -gt 4000000) "bgm_battle.mp3 unexpectedly small"
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F9-02" -Feature "F9" -Name "All 9 SFX WAVs have valid 44.1kHz 16-bit mono PCM headers" -ScriptBlock {
        param($Context)
        $audioDir = Join-Path (Join-Path (Get-E2EM2TargetSourceDir -Context $Context) "assets") "audio"
        $sfxList = @(
            "sfx_click.wav", "sfx_hit_normal.wav", "sfx_hit_crit.wav",
            "sfx_hit_weak.wav", "sfx_hit_super.wav", "sfx_door.wav",
            "sfx_step_l.wav", "sfx_step_r.wav", "sfx_capture_success.wav"
        )
        foreach ($s in $sfxList) {
            $p = Join-Path $audioDir $s
            Assert-True (Test-Path -LiteralPath $p -PathType Leaf) "Missing $s"
            $b = [System.IO.File]::ReadAllBytes($p)
            Assert-True ($b.Length -gt 44) "$s too small"
            Assert-Equal ([System.Text.Encoding]::ASCII.GetString($b, 0, 4)) "RIFF" "$s RIFF"
            Assert-Equal ([System.Text.Encoding]::ASCII.GetString($b, 8, 4)) "WAVE" "$s WAVE"
            Assert-Equal ([BitConverter]::ToUInt16($b, 20)) 1 "$s PCM format"
            Assert-Equal ([BitConverter]::ToUInt16($b, 22)) 1 "$s mono channels"
            Assert-Equal ([BitConverter]::ToUInt32($b, 24)) ([uint32]44100) "$s 44100 Hz"
            Assert-Equal ([BitConverter]::ToUInt16($b, 34)) 16 "$s 16-bit"
        }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F9-03" -Feature "F9" -Name "BGM mode switching (Title -> Overworld -> Battle) runs cleanly" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $h = Start-E2EM2Session -Context $Context -PreSaveState $st
        try {
            [LolomonE2E.Win32Driver]::SleepMs(300)
            Assert-True ($h.Session.IsProcessAlive()) "Died in BGM_TITLE"
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 527) # -> Overworld
            [LolomonE2E.Win32Driver]::SleepMs(450)
            Assert-True ($h.Session.IsProcessAlive()) "Died in BGM_OVERWORLD"
            Invoke-E2EM2TriggerGymBattle -Handle $h # -> Battle
            [LolomonE2E.Win32Driver]::SleepMs(400)
            Assert-True ($h.Session.IsProcessAlive()) "Died in BGM_BATTLE"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F9-04" -Feature "F9" -Name "Navigation, door, and step SFX triggers remain non-blocking" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 4; $st.PlayerTx = 17; $st.PlayerTy = 9; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50) # SFX_CLICK
            [LolomonE2E.Win32Driver]::SleepMs(80)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50) # SFX_CLICK
            [LolomonE2E.Win32Driver]::SleepMs(80)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_UP, 50) # Enter Center -> SFX_DOOR
            [LolomonE2E.Win32Driver]::SleepMs(1400)
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 2 -StepWaitMs 420 # SFX_STEP_L/R
            Assert-True ($h.Session.IsProcessAlive()) "Process crashed/hung during SFX sequence"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F9-05" -Feature "F9" -Name "Battle hit SFX and clean audio shutdown on WM_CLOSE" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 10
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475) # LUTAR
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 302, 479) # Chicotada -> SFX_HIT_SUPER
            [LolomonE2E.Win32Driver]::SleepMs(600)
            Assert-True ($h.Session.IsProcessAlive()) "Process died during hit SFX"
            Assert-True ($h.Session.CloseGame(3000)) "audio_engine_shutdown did not complete cleanly within 3s"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F10 — Battle Turn Engine, Agility Order & Message Queue [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F10-01" -Feature "F10" -Name "Player higher agility strikes first (Bearso Lv5 vs Rocky Lv6)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 302, 479) # Chicotada (28f = 476ms) -> advances to msg 1 (damage!)
            [LolomonE2E.Win32Driver]::SleepMs(1000) # let HP drain finish
            $png = Join-Path $h.WorkDir "t1_f10_01.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            # Enemy HP bar right half (220..285, 71) should now have gray empty pixels RGB(65,70,78), Player HP bar still full green!
            $enemyGray = [LolomonE2E.Win32Driver]::CountColorInPngRegion($png, 220, 68, 65, 6, 55, 75, 60, 80, 68, 88)
            $playerGreen = [LolomonE2E.Win32Driver]::CountColorInPngRegion($png, 700, 356, 20, 6, 100, 125, 235, 255, 155, 180)
            Assert-True ($enemyGray -ge 30) "Enemy HP should drain first (gray=$enemyGray)"
            Assert-True ($playerGreen -ge 30) "Player HP should still be full before enemy turn (green=$playerGreen)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F10-02" -Feature "F10" -Name "Agility tie favors Player (Bearso Lv5 AGI=6 vs Disciple 2 Rocky Lv7 AGI=6)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 13; $st.PlayerTy = 11; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 302, 479) # Chicotada (28f) -> msg 1 damage
            [LolomonE2E.Win32Driver]::SleepMs(1000)
            $png = Join-Path $h.WorkDir "t1_f10_02.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            $enemyGray = [LolomonE2E.Win32Driver]::CountColorInPngRegion($png, 220, 68, 65, 6, 55, 75, 60, 80, 68, 88)
            $playerGreen = [LolomonE2E.Win32Driver]::CountColorInPngRegion($png, 700, 356, 20, 6, 100, 125, 235, 255, 155, 180)
            Assert-True ($enemyGray -ge 30) "On agility tie, Enemy HP should drain first (gray=$enemyGray)"
            Assert-True ($playerGreen -ge 30) "On agility tie, Player HP should remain full first (green=$playerGreen)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F10-03" -Feature "F10" -Name "Enemy higher agility strikes first (Bearso Lv5 AGI=6 vs Leader Rocky Lv8 AGI=7)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 479) # Arranhar (FX_PHYSICAL 16f ~272ms) -> enemy attacks first!
            [LolomonE2E.Win32Driver]::SleepMs(900)
            $png = Join-Path $h.WorkDir "t1_f10_03.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
            $playerGray = [LolomonE2E.Win32Driver]::CountColorInPngRegion($png, 670, 356, 50, 6, 55, 75, 60, 80, 68, 88)
            $enemyGreen = [LolomonE2E.Win32Driver]::CountColorInPngRegion($png, 265, 68, 20, 6, 100, 125, 235, 255, 155, 180)
            Assert-True ($playerGray -ge 20) "Player HP should drain first when enemy is faster (gray=$playerGray)"
            Assert-True ($enemyGreen -ge 25) "Enemy HP should still be full when enemy goes first (green=$enemyGreen)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F10-04" -Feature "F10" -Name "Sequential Message Queue and HP Drain Snap (advance_message)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 2 -Level 5 # Lavitite AGI=7
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475)
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 302, 479) # Brasa (24f = ~408ms)
            [LolomonE2E.Win32Driver]::SleepMs(480) # enter msg 1 (HP draining at 0.5/f)
            $pngA = Join-Path $h.WorkDir "snap_a.png"
            $pngB = Join-Path $h.WorkDir "snap_b.png"
            $pngC = Join-Path $h.WorkDir "snap_c.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pngA)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50) # snaps display_hp
            [LolomonE2E.Win32Driver]::WaitFrames(3)
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pngB)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50) # advances to next queued message
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pngC)
            Assert-True ([LolomonE2E.Win32Driver]::FramesDiffer($pngA, $pngB)) "Expected HP drain / snap change between A and B"
            Assert-True ([LolomonE2E.Win32Driver]::FramesDiffer($pngB, $pngC)) "Expected next queued message text change between B and C"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F10-05" -Feature "F10" -Name "Gym Leader 2-Pokemon queue and XP Level-Up unlock" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $mon = New-SpeciesPokemon -Id 1 -Level 6
        $mon.CurrentExp = 55 # Lv6 max_exp=60, Rocky Lv8 gives >= 20 XP -> Level 7!
        $st.PlayerState.Team[0] = $mon
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            # Defeat Rocky Lv8 with Chicotada (or Folha? Lv6 doesn't have Folha yet; Chicotada 2 hits)
            for ($turn = 0; $turn -lt 5; $turn++) {
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) {
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475)
                    [LolomonE2E.Win32Driver]::WaitFrames(4)
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 302, 479) # Chicotada
                    [LolomonE2E.Win32Driver]::SleepMs(600)
                }
                for ($s = 0; $s -lt 8; $s++) {
                    [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                    [LolomonE2E.Win32Driver]::SleepMs(260)
                    if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
                }
                # Check if Player HUD EXP bar or Enemy sprite changed to Richterino (fight continues!)
                if ($turn -ge 2) {
                    # Win whole battle cleanly or check level 7 after KOing Rocky
                    $curPx = [LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 40, 40)
                    # If still in battle after turn 2, see if we're in move select / main menu -> defeat Richterino too
                    if ($curPx -eq 0xE8E8DC) { continue } else { break }
                }
            }
            # Finish remaining battle turns with Folha Cortante (now unlocked at Lv7!) or Chicotada
            for ($turn = 0; $turn -lt 6; $turn++) {
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) {
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475)
                    [LolomonE2E.Win32Driver]::WaitFrames(4)
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539) # Folha Cortante (if Lv7 unlocked!)
                    [LolomonE2E.Win32Driver]::SleepMs(600)
                    # Fallback if still Lv6
                    if (-not (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd)) {
                        for ($s = 0; $s -lt 10; $s++) {
                            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                            [LolomonE2E.Win32Driver]::SleepMs(280)
                            $menuPx = [LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13)
                            if ($menuPx -eq 0xE0A028) { break }
                            if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
                        }
                    }
                }
                $ovw = [LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13)
                if ($ovw -eq 0xE0A028) { break }
                $dlg = [LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520)
                if ($dlg -eq 0xF4F2E6) { break }
            }
            # Dismiss victory dialog if present
            [LolomonE2E.Win32Driver]::SleepMs(600)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::SleepMs(300)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-True ($saved.PlayerState.Team[0].Level -ge 7) "Expected Bearso to level up to >= 7, got $($saved.PlayerState.Team[0].Level)"
            Assert-Equal $saved.GymLeaderDefeated 1 "GymLeaderDefeated"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F11 — Battle Menus, Switch, Capture Sequence & Exit Rewards [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F11-01" -Feature "F11" -Name "Wild encounter flee returns to Overworld and decays CareStats" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 3; $st.PlayerTx = 14; $st.PlayerTy = 25; $st.PlayerDir = 3
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 10
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            $triggered = $false
            for ($step = 0; $step -lt 48; $step++) {
                $vk = if (($step % 8) -lt 4) { $script:VK_RIGHT } else { $script:VK_LEFT }
                Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $vk -Steps 1 -StepWaitMs 420
                if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13) -ne 0xE0A028) {
                    $triggered = $true; break
                }
            }
            Assert-True $triggered "Wild encounter did not trigger in 48 tall-grass steps"
            [LolomonE2E.Win32Driver]::SleepMs(1400)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50) # INTRO -> MAIN_MENU
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 544) # FUGIR
            [LolomonE2E.Win32Driver]::SleepMs(300)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50) # -> BATTLE_OVER
            [LolomonE2E.Win32Driver]::SleepMs(1600)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13)) 0xE0A028 "Expected return to Overworld after flee"
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.CurrentMap 3 "CurrentMap after flee"
            Assert-True ($saved.CareStats[0].Hunger -le 61) "Expected battle Care decay (-4 hunger)"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F11-02" -Feature "F11" -Name "Wild capture success (HP*4 < max_hp) adds mon and inits CareStats(65)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 7; $st.PlayerTx = 11; $st.PlayerTy = 6; $st.PlayerDir = 1; $st.GiraloloDone = 0
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 3 -Level 12 # Tubarina
        $st.PlayerState.Team[1] = New-SpeciesPokemon -Id 1 -Level 12 # Bearso backup
        $st.PlayerState.TeamCount = 2
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGiraloloBattle -Handle $h
            # Weaken Giralolo until Enemy HP bar < 25% (x=136, y=71 is empty gray RGB(65,70,78))
            for ($turn = 0; $turn -lt 5; $turn++) {
                $px136 = [LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 136, 71)
                if ($px136 -eq 0x41464E) { break }
                [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475) # LUTAR
                [LolomonE2E.Win32Driver]::WaitFrames(4)
                if ($turn -lt 2) {
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539) # Nado Letal (22 dmg)
                } else {
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 302, 479) # Jato-Aquatico / Chicotada
                }
                [LolomonE2E.Win32Driver]::SleepMs(700)
                for ($s = 0; $s -lt 8; $s++) {
                    [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                    [LolomonE2E.Win32Driver]::SleepMs(350)
                    if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
                }
            }
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 136, 71)) 0x41464E "Enemy HP bar did not drop below 25%"
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 475) # MOCHILA
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 208, 464) # Capsula AOC
            [LolomonE2E.Win32Driver]::SleepMs(4800) # 218f capture sequence (~3.7s)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::SleepMs(250)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::SleepMs(1600)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50) # dismiss post-capture dialog
            [LolomonE2E.Win32Driver]::SleepMs(300)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerState.Bag[0].Count 4 "Capsula AOC decremented"
            Assert-Equal $saved.PlayerState.TeamCount 3 "Giralolo added to team"
            Assert-Equal $saved.PlayerState.Team[2].Id 6 "Captured species ID 6 (Giralolo)"
            Assert-Equal $saved.GiraloloDone 1 "GiraloloDone set"
            Assert-Equal $saved.CareStats[2].Hunger 65 "New capture Care Hunger"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F11-03" -Feature "F11" -Name "Battle Bag Pocao heals active Pokemon and consumes enemy turn" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $mon = New-SpeciesPokemon -Id 1 -Level 10 # MaxHp=60
        $mon.CurrentHp = 15 # +((60*51)>>7)=23 -> 38/60 (>50% green!)
        $st.PlayerState.Team[0] = $mon
        $st.PlayerState.Bag[1].Count = 2
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 475) # MOCHILA
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 208, 506) # Pocao
            [LolomonE2E.Win32Driver]::SleepMs(500)
            # HP should jump into green (>50%) after Pocao message applies
            $green = [LolomonE2E.Win32Driver]::CountColorInRegion($h.Hwnd, 522, 354, 120, 10, 100, 125, 235, 255, 155, 180)
            Assert-True ($green -ge 100) "Expected green HP bar after Pocao heal (green=$green)"
            # Defeat Disciple 1 and save to verify Bag[1].Count == 1
            for ($s = 0; $s -lt 8; $s++) {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                [LolomonE2E.Win32Driver]::SleepMs(300)
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
            }
            for ($t = 0; $t -lt 3; $t++) {
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) {
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475)
                    [LolomonE2E.Win32Driver]::WaitFrames(4)
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539) # Folha Cortante
                    [LolomonE2E.Win32Driver]::SleepMs(600)
                    for ($s = 0; $s -lt 8; $s++) {
                        [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                        [LolomonE2E.Win32Driver]::SleepMs(300)
                        if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6) { break }
                        if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
                    }
                }
            }
            [LolomonE2E.Win32Driver]::SleepMs(1200)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::SleepMs(250)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerState.Bag[1].Count 1 "Battle Pocao decremented"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F11-04" -Feature "F11" -Name "Battle Bag Revive revives fainted teammate with half HP" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 12
        $fainted = New-SpeciesPokemon -Id 4 -Level 5 # Rabito max=30
        $fainted.CurrentHp = 0
        $st.PlayerState.Team[1] = $fainted
        $st.PlayerState.TeamCount = 2
        $st.PlayerState.Bag[2].Count = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 687, 475) # MOCHILA
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 208, 548) # Revive
            [LolomonE2E.Win32Driver]::SleepMs(400)
            for ($s = 0; $s -lt 8; $s++) {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                [LolomonE2E.Win32Driver]::SleepMs(300)
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
            }
            # Beat Rocky Lv6 with Lv12 Folha Cortante (1-2 hits)
            for ($t = 0; $t -lt 3; $t++) {
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) {
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475)
                    [LolomonE2E.Win32Driver]::WaitFrames(4)
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539)
                    [LolomonE2E.Win32Driver]::SleepMs(700)
                    for ($s = 0; $s -lt 8; $s++) {
                        [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                        [LolomonE2E.Win32Driver]::SleepMs(300)
                        if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6) { break }
                        if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
                    }
                }
            }
            [LolomonE2E.Win32Driver]::SleepMs(1200)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::SleepMs(250)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerState.Bag[2].Count 0 "Revive count decremented"
            Assert-Equal $saved.PlayerState.Team[1].CurrentHp 15 "Revived Rabito HP == 30>>1"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F11-05" -Feature "F11" -Name "Battle Team switch and Gym Leader victory grants EarthBadge and 250 Cr" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 4 -Level 5
        $st.PlayerState.Team[1] = New-SpeciesPokemon -Id 1 -Level 12
        $st.PlayerState.TeamCount = 2
        $st.PlayerState.Credits = 500
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Invoke-E2EM2TriggerGymBattle -Handle $h
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 544) # POKEMON
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 293, 459) # Slot 1 Bearso Lv12
            [LolomonE2E.Win32Driver]::SleepMs(300)
            for ($s = 0; $s -lt 8; $s++) {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                [LolomonE2E.Win32Driver]::SleepMs(280)
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
            }
            # Defeat Leader Rocky Lv8 & Richterino Lv9 with Folha Cortante
            for ($t = 0; $t -lt 6; $t++) {
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) {
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475)
                    [LolomonE2E.Win32Driver]::WaitFrames(4)
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539)
                    [LolomonE2E.Win32Driver]::SleepMs(700)
                    for ($s = 0; $s -lt 10; $s++) {
                        [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                        [LolomonE2E.Win32Driver]::SleepMs(280)
                        if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6) { break }
                        if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
                    }
                }
                if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6) { break }
            }
            [LolomonE2E.Win32Driver]::SleepMs(1400)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::SleepMs(250)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.GymLeaderDefeated 1 "GymLeaderDefeated"
            Assert-Equal $saved.HasEarthBadge 1 "HasEarthBadge"
            Assert-Equal $saved.PlayerState.Credits 750 "Credits 500+250"
            Assert-Equal $saved.PlayerState.ActiveIdx 1 "ActiveIdx switched to Bearso"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F12 — 10 Overworld Maps & Tile Collisions [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F12-01" -Feature "F12" -Name "All 10 Overworld maps load and render distinct scenes" -ScriptBlock {
        param($Context)
        $spawns = @(
            @(0,15,10), @(1,9,12), @(2,9,12), @(3,13,29), @(4,9,13),
            @(5,9,12), @(6,15,7), @(7,11,28), @(8,9,12), @(9,9,12)
        )
        $avgs = @()
        foreach ($sp in $spawns) {
            $st = New-SaveV5State
            $st.CurrentMap = $sp[0]; $st.PlayerTx = $sp[1]; $st.PlayerTy = $sp[2]
            $h = Start-E2EM2GameFromV5 -Context $Context -State $st
            try {
                $png = Join-Path $h.WorkDir ("map_" + $sp[0] + ".png")
                [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
                $avg = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($png, 0, 0, 800, 600)
                Assert-True (($avg[0] + $avg[1] + $avg[2]) -gt 45) "Map $($sp[0]) rendered blank"
                Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixelFromPng($png, 666, 13)) 0xE0A028 "Map $($sp[0]) missing Overworld MENU button"
                $avgs += ,@($sp[0], $avg)
            }
            finally { Stop-E2EM2Session $h }
        }
        # Verify maps are visually diverse (e.g. Caverna vs Vila)
        $diff = [Math]::Abs($avgs[0][1][0] - $avgs[7][1][0]) + [Math]::Abs($avgs[0][1][1] - $avgs[7][1][1]) + [Math]::Abs($avgs[0][1][2] - $avgs[7][1][2])
        Assert-True ($diff -gt 20) "Expected MAP_VILA and MAP_CAVERNA to have distinct RGB averages"
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F12-02" -Feature "F12" -Name "MAP_VILA walkable road vs forest and fence collisions" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 0; $st.PlayerTx = 3; $st.PlayerTy = 10; $st.PlayerDir = 2
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_LEFT -Steps 1
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 2
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 # blocked by Casa fence (5,9)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerTx 5 "PlayerTx"
            Assert-Equal $saved.PlayerTy 10 "PlayerTy"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F12-03" -Feature "F12" -Name "MAP_BOSQUE grid collisions (BOSQUE_GRID '#' vs '.')" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 3; $st.PlayerTx = 12; $st.PlayerTy = 29; $st.PlayerDir = 2
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_LEFT -Steps 1 # blocked (11,29)='#'
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 1 # (13,29)
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 # (13,28)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerTx 13 "PlayerTx"
            Assert-Equal $saved.PlayerTy 28 "PlayerTy"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F12-04" -Feature "F12" -Name "MAP_CAVERNA grid collisions and blocked Giralolo tile (!giralolo_done)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 7; $st.PlayerTx = 11; $st.PlayerTy = 6; $st.PlayerDir = 1; $st.GiraloloDone = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 # blocked by 'G'
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_LEFT -Steps 4 # (10,6),(9,6),(8,6), blocked at (7,6)='#'
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerTx 8 "PlayerTx"
            Assert-Equal $saved.PlayerTy 6 "PlayerTy"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F12-05" -Feature "F12" -Name "Interior NPC/pillar collisions in MAP_GINASIO" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 # blocked by Disciple 1 (6,8)
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_LEFT -Steps 1 # (5,9)
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 # (5,8)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerTx 5 "PlayerTx"
            Assert-Equal $saved.PlayerTy 8 "PlayerTy"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F13 — Tile Movement, Camera, Doors, Stairs, Portal & Grass [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F13-01" -Feature "F13" -Name "Tile movement (Shift-run when interactive, multi-step PostMessage walk otherwise)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 0; $st.PlayerTx = 5; $st.PlayerTy = 10; $st.PlayerDir = 3
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 1
            $s1 = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $s1.PlayerTx 6 "Single walk step"

            if ([LolomonE2E.Win32Driver]::HasInteractiveInput()) {
                [LolomonE2E.Win32Driver]::SendKeyCombo($h.Hwnd, $script:VK_SHIFT, $script:VK_RIGHT, 1050)
                [LolomonE2E.Win32Driver]::SleepMs(300)
                $s2 = Save-E2EM2AndReadV5 -Handle $h
                Assert-True ($s2.PlayerTx -ge 10) "Expected Shift-run >= 4 tiles (tx=$($s2.PlayerTx))"
            }
            else {
                Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 4 -StepWaitMs 420
                $s2 = Save-E2EM2AndReadV5 -Handle $h
                Assert-Equal $s2.PlayerTx 10 "Multi-step PostMessage walk to tx=10"
            }
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F13-02" -Feature "F13" -Name "Animated door entry and exit (MAP_VILA <-> MAP_CASA)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 0; $st.PlayerTx = 8; $st.PlayerTy = 9; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_UP, 50)
            [LolomonE2E.Win32Driver]::SleepMs(1450)
            $inCasa = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $inCasa.CurrentMap 1 "Entered MAP_CASA"
            Assert-Equal $inCasa.PlayerTx 9 "Casa Tx"
            Assert-Equal $inCasa.PlayerTy 12 "Casa Ty"

            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_DOWN, 50)
            [LolomonE2E.Win32Driver]::SleepMs(1000)
            $outVila = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $outVila.CurrentMap 0 "Returned MAP_VILA"
            Assert-Equal $outVila.PlayerTx 8 "Vila Tx"
            Assert-Equal $outVila.PlayerTy 9 "Vila Ty"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F13-03" -Feature "F13" -Name "2-Floor stairs auto-step choreography (MAP_CASA <-> MAP_QUARTO)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 1; $st.PlayerTx = 1; $st.PlayerTy = 6; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_UP, 50)
            [LolomonE2E.Win32Driver]::SleepMs(1050)
            $up = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $up.CurrentMap 6 "MAP_QUARTO"
            Assert-Equal $up.PlayerTx 1 "Quarto Tx"
            Assert-Equal $up.PlayerTy 4 "Quarto Ty after 2 auto-steps"

            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_DOWN, 50)
            [LolomonE2E.Win32Driver]::SleepMs(1200)
            $down = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $down.CurrentMap 1 "MAP_CASA"
            Assert-Equal $down.PlayerTx 1 "Casa Tx"
            Assert-Equal $down.PlayerTy 8 "Casa Ty after 3 auto-steps"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F13-04" -Feature "F13" -Name "Bosque <-> Cidade direct road transitions" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 3; $st.PlayerTx = 11; $st.PlayerTy = 2; $st.PlayerDir = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 -StepWaitMs 550
            $c = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $c.CurrentMap 4 "MAP_CIDADE"
            Assert-Equal $c.PlayerTx 9 "Cidade Tx"
            Assert-Equal $c.PlayerTy 13 "Cidade Ty"

            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_DOWN -Steps 1 -StepWaitMs 550
            $b = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $b.CurrentMap 3 "MAP_BOSQUE"
            Assert-Equal $b.PlayerTx 11 "Bosque Tx"
            Assert-Equal $b.PlayerTy 2 "Bosque Ty"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F13-05" -Feature "F13" -Name "Tall grass wild encounter triggers on MAP_BOSQUE via PostMessage stepping" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 3; $st.PlayerTx = 14; $st.PlayerTy = 25; $st.PlayerDir = 3
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            $triggered = $false
            for ($step = 0; $step -lt 48; $step++) {
                $vk = if (($step % 8) -lt 4) { $script:VK_RIGHT } else { $script:VK_LEFT }
                Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $vk -Steps 1 -StepWaitMs 420
                if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13) -ne 0xE0A028) {
                    $triggered = $true; break
                }
            }
            Assert-True $triggered "Tall grass encounter did not trigger within 48 steps"
            [LolomonE2E.Win32Driver]::SleepMs(1400)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-True (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) "Battle MAIN_MENU did not appear after tall grass encounter"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F14 — NPCs, Lab Intro Cutscene, Center, Gym & Giralolo [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F14-01" -Feature "F14" -Name "Prof. Carvalho Lab Intro Cutscene full sequence and Starter Select unlock" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 0; $st.PlayerTx = 24; $st.PlayerTy = 9; $st.PlayerDir = 1
        $st.PlayerState.TeamCount = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_UP, 50)
            [LolomonE2E.Win32Driver]::SleepMs(2700) # 59f door + 9f fade + 34f '!' + 28f walk = 130f (~2.2s)
            # Page 1: Prof Carvalho nameplate RGB(196,126,26) = 0xC47E1A at (100,449)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 100, 449)) 0xC47E1A "Prof Carvalho nameplate page 1"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(160)
            # Page 2: Bruno nameplate RGB(36,126,72) = 0x247E48
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 100, 449)) 0x247E48 "Protagonist nameplate page 2"
            for ($i = 0; $i -lt 4; $i++) {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(160)
            }
            # Now at (9,10): walk RIGHT x2 to (11,10), UP x4 to (11,6), face UP, Space -> Starter Select!
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 2
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 4
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 -StepWaitMs 150
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(250)
            # Starter Select Escolher Tubarina cyan button at (267, 544)
            $px = [LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 267, 526)
            Assert-Equal $px 0x249ADE "Starter Select Tubarina button not visible"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F14-02" -Feature "F14" -Name "Mom NPC heal (MAP_CASA) and Quarto Bed heal (MAP_QUARTO)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 1; $st.PlayerTx = 11; $st.PlayerTy = 7; $st.PlayerDir = 1
        $mon = New-SpeciesPokemon -Id 1 -Level 5
        $mon.CurrentHp = 10; $mon.Moves[0].CurrentPp = 2
        $st.PlayerState.Team[0] = $mon
        $h1 = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h1.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h1.Hwnd, 100, 449)) 0xC45670 "Mom nameplate"
            [LolomonE2E.Win32Driver]::SendKey($h1.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            $saved1 = Save-E2EM2AndReadV5 -Handle $h1
            Assert-Equal $saved1.PlayerState.Team[0].CurrentHp 40 "Mom healed HP"
            Assert-Equal $saved1.PlayerState.Team[0].Moves[0].CurrentPp 25 "Mom healed PP"
        }
        finally { Stop-E2EM2Session $h1 }

        $st2 = New-SaveV5State; $st2.CurrentMap = 6; $st2.PlayerTx = 15; $st2.PlayerTy = 7; $st2.PlayerDir = 3
        $mon2 = New-SpeciesPokemon -Id 1 -Level 5; $mon2.CurrentHp = 7; $mon2.Moves[0].CurrentPp = 1
        $st2.PlayerState.Team[0] = $mon2
        $h2 = Start-E2EM2GameFromV5 -Context $Context -State $st2
        try {
            [LolomonE2E.Win32Driver]::SendKey($h2.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            [LolomonE2E.Win32Driver]::SendKey($h2.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            $saved2 = Save-E2EM2AndReadV5 -Handle $h2
            Assert-Equal $saved2.PlayerState.Team[0].CurrentHp 40 "Bed healed HP"
            Assert-Equal $saved2.PlayerState.Team[0].Moves[0].CurrentPp 25 "Bed healed PP"
        }
        finally { Stop-E2EM2Session $h2 }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F14-03" -Feature "F14" -Name "Lolo Center 24H full heal restores HP, fainted mons, and PP" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 8; $st.PlayerTx = 9; $st.PlayerTy = 6; $st.PlayerDir = 1
        $m0 = New-SpeciesPokemon -Id 1 -Level 5; $m0.CurrentHp = 5; $m0.Moves[0].CurrentPp = 0
        $m1 = New-SpeciesPokemon -Id 4 -Level 5; $m1.CurrentHp = 0; $m1.Moves[0].CurrentPp = 0
        $st.PlayerState.Team[0] = $m0; $st.PlayerState.Team[1] = $m1; $st.PlayerState.TeamCount = 2
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520)) 0xF4F2E6 "Lolo Center dialog"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerState.Team[0].CurrentHp 40 "Center healed Team[0] HP"
            Assert-Equal $saved.PlayerState.Team[0].Moves[0].CurrentPp 25 "Center healed Team[0] PP"
            Assert-Equal $saved.PlayerState.Team[1].CurrentHp 30 "Center revived & healed Team[1]"
            Assert-Equal $saved.PlayerState.Team[1].Moves[0].CurrentPp 25 "Center healed Team[1] PP"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F14-04" -Feature "F14" -Name "Lolo Store counter opens shop UI and processes purchase" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 9; $st.PlayerTx = 3; $st.PlayerTy = 7; $st.PlayerDir = 1
        $st.PlayerState.Credits = 500
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 150)) 0x162030 "LoloStore panel dark blue"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::SleepMs(140)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::SleepMs(140)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerState.Credits 470 "Credits 500-30"
            Assert-Equal $saved.PlayerState.Bag[0].Count 6 "Capsula AOC 5+1"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F14-05" -Feature "F14" -Name "Gym Disciple 1 portrait dialog and victory reward" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 5; $st.PlayerTx = 6; $st.PlayerTy = 9; $st.PlayerDir = 1
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 12
        $st.PlayerState.Credits = 500
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 100, 449)) 0xA66C30 "Disciple nameplate RGB(166,108,48)"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(1500)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(200)
            for ($t = 0; $t -lt 3; $t++) {
                if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) {
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 506, 475)
                    [LolomonE2E.Win32Driver]::WaitFrames(4)
                    [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 122, 539)
                    [LolomonE2E.Win32Driver]::SleepMs(700)
                    for ($s = 0; $s -lt 8; $s++) {
                        [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                        [LolomonE2E.Win32Driver]::SleepMs(300)
                        if ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520) -eq 0xF4F2E6) { break }
                        if (Test-E2EM2IsBattleMainMenu -Hwnd $h.Hwnd) { break }
                    }
                }
            }
            [LolomonE2E.Win32Driver]::SleepMs(1400)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(250)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.GymTrainer1Done 1 "GymTrainer1Done"
            Assert-Equal $saved.PlayerState.Credits 580 "Credits 500+80"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F15 — Title, Character Select & Starter Select [6 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F15-01" -Feature "F15" -Name "Title Screen NOVO JOGO enters Character Select" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::WaitFrames(15)
            $pTitle = Join-Path $h.WorkDir "t_title.png"
            $pChar = Join-Path $h.WorkDir "t_char.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pTitle)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504)
            [LolomonE2E.Win32Driver]::WaitFrames(10)
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pChar)
            Assert-True ([LolomonE2E.Win32Driver]::FramesDiffer($pTitle, $pChar)) "Title and CharSelect did not differ"
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixelFromPng($pChar, 10, 10)) 0x121A26 "CharSelect bg RGB(18,26,38)"
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixelFromPng($pChar, 66, 91)) 0xFFE650 "Bruno card gold border"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F15-02" -Feature "F15" -Name "Title Screen CARREGAR JOGO restores saved state" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 0; $st.PlayerTx = 15; $st.PlayerTy = 10
        $st.PlayerGender = 1; $st.PlayerState.Credits = 777
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13)) 0xE0A028 "Not in Overworld after Load"
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerGender 1 "PlayerGender"
            Assert-Equal $saved.PlayerState.Credits 777 "Credits"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F15-03" -Feature "F15" -Name "Title Screen SAIR DO JOGO exits cleanly via keyboard" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::WaitFrames(10)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_DOWN, 50); [LolomonE2E.Win32Driver]::WaitFrames(3)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_DOWN, 50); [LolomonE2E.Win32Driver]::WaitFrames(3)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::SleepMs(600)
            Assert-True (-not $h.Session.IsProcessAlive()) "SAIR DO JOGO did not exit process"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F15-04" -Feature "F15" -Name "Character Select BIANCA spawns in MAP_QUARTO with Mom dialog" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504)
            [LolomonE2E.Win32Driver]::WaitFrames(8)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 580, 305) # BIANCA
            [LolomonE2E.Win32Driver]::WaitFrames(10)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 55, 449)) 0xC45670 "Mom badge on spawn"
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 400, 520)) 0xF4F2E6 "Dialog cream box"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerGender 1 "PlayerGender=BIANCA"
            Assert-Equal $saved.CurrentMap 6 "MAP_QUARTO"
            Assert-Equal $saved.PlayerTx 15 "Tx"
            Assert-Equal $saved.PlayerTy 7 "Ty"
            Assert-Equal $saved.PlayerState.TeamCount 0 "TeamCount=0"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F15-05" -Feature "F15" -Name "Character Select returns to Title via Escape and WM_RBUTTONUP" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504)
            [LolomonE2E.Win32Driver]::WaitFrames(8)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50)
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            Assert-True ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 10, 10) -ne 0x121A26) "Escape did not leave CharSelect"

            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504)
            [LolomonE2E.Win32Driver]::WaitFrames(8)
            [LolomonE2E.Win32Driver]::RightClickClient($h.Hwnd, 400, 300)
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            Assert-True ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 10, 10) -ne 0x121A26) "RightClick did not leave CharSelect"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F15-06" -Feature "F15" -Name "Starter Select inspects Bearso, Lavitite, Tubarina via discrete steps and picks Tubarina" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 2; $st.PlayerTx = 8; $st.PlayerTy = 9; $st.PlayerDir = 3
        $st.PlayerState.TeamCount = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            # Start + advance 5-page Prof Carvalho chat
            for ($i = 0; $i -lt 6; $i++) {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50)
                [LolomonE2E.Win32Driver]::SleepMs(140)
            }
            # Discrete VK_UP x3 -> (8,6) facing UP
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 3 -StepWaitMs 420
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            $pBearso = Join-Path $h.WorkDir "st_bearso.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pBearso)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixelFromPng($pBearso, 267, 526)) 0x2CB25E "Bearso green button"
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 601, 544) # VOLTAR
            [LolomonE2E.Win32Driver]::WaitFrames(5)

            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 1 -StepWaitMs 420
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 -StepWaitMs 150
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            $pLavi = Join-Path $h.WorkDir "st_lavi.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pLavi)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixelFromPng($pLavi, 267, 526)) 0xDE5C24 "Lavitite orange button"
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 601, 544) # VOLTAR
            [LolomonE2E.Win32Driver]::WaitFrames(5)

            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_RIGHT -Steps 2 -StepWaitMs 420
            Step-E2EM2Tile -Hwnd $h.Hwnd -Vk $script:VK_UP -Steps 1 -StepWaitMs 150
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            $pTuba = Join-Path $h.WorkDir "st_tuba.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pTuba)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixelFromPng($pTuba, 267, 526)) 0x249ADE "Tubarina cyan button"

            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 267, 544) # ESCOLHER TUBARINA
            [LolomonE2E.Win32Driver]::SleepMs(200)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::SleepMs(180)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerState.TeamCount 1 "TeamCount"
            Assert-Equal $saved.PlayerState.Team[0].Id 3 "Tubarina ID 3"
            Assert-Equal $saved.PlayerState.Team[0].Level 5 "Starter Level 5"
            Assert-Equal $saved.CareStats[0].Hunger 65 "CareStats init 65"
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F16 — Start Menu, Team/Release, Giralolo Learn Move & Bag [6 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F16-01" -Feature "F16" -Name "Floating MENU button opens Start Menu and VOLTAR/Escape closes it" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 725, 28) # MENU [ENTER]
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 516, 200)) 0xF0A528 "Start Menu border"
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 426) # VOLTAR AO MAPA
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13)) 0xE0A028 "Returned to OVW_SUB_NONE"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 516, 200)) 0xF0A528 "Start Menu via VK_RETURN"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13)) 0xE0A028 "Closed via Escape"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F16-02" -Feature "F16" -Name "Overworld direct shortcuts T (Team), B (Bag), P (Profile)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'T', 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 41, 200)) 0xF0A528 "Team panel border"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)

            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'B', 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 81, 200)) 0xF0A528 "Bag panel border"
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)

            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'P', 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 81, 200)) 0xF0A528 "Profile panel border"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F16-03" -Feature "F16" -Name "Team Menu click switches active lead Pokemon" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 5
        $st.PlayerState.Team[1] = New-SpeciesPokemon -Id 2 -Level 5
        $st.PlayerState.TeamCount = 2; $st.PlayerState.ActiveIdx = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'T', 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 200, 181) # card 1 outside [LIBERAR]
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            $saved = Save-E2EM2AndReadV5 -Handle $h -FromSubMenu
            Assert-Equal $saved.PlayerState.ActiveIdx 1 "ActiveIdx updated to 1"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F16-04" -Feature "F16" -Name "Team Menu release confirmation removes Pokemon and shifts team" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 5
        $st.PlayerState.Team[1] = New-SpeciesPokemon -Id 2 -Level 5
        $st.PlayerState.TeamCount = 2; $st.PlayerState.ActiveIdx = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'T', 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 677, 105) # [LIBERAR] card 0
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 282, 337) # [SIM, LIBERTAR]
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 400, 557) # VOLTAR
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            $saved = Save-E2EM2AndReadV5 -Handle $h -FromSubMenu
            Assert-Equal $saved.PlayerState.TeamCount 1 "TeamCount after release"
            Assert-Equal $saved.PlayerState.Team[0].Id 2 "Lavitite shifted to Team[0]"
            Assert-Equal $saved.PlayerState.ActiveIdx 0 "ActiveIdx reset to 0"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F16-05" -Feature "F16" -Name "Giralolo GOLPES [G] 2-stage Learn Move modal replaces slot move" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 5
        $st.PlayerState.Team[1] = New-SpeciesPokemon -Id 6 -Level 13 # Giralolo moves [14,11,2,13]
        $st.PlayerState.TeamCount = 2
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'T', 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 665, 36) # GOLPES [G]
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 621, 122) # Slot 2 (Arranhar)
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 235, 269) # Folha Cortante (ID 3)
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            $saved = Save-E2EM2AndReadV5 -Handle $h -FromSubMenu
            Assert-Equal $saved.PlayerState.Team[1].Moves[2].Id 3 "Giralolo slot 2 learned Folha Cortante (ID 3)"
            Assert-Equal $saved.PlayerState.Team[1].Moves[0].Id 14 "Slot 0 untouched"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F16-06" -Feature "F16" -Name "Overworld Bag Revive and mode-branched Pocao (idx==1 ASM fix vs C bug)" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $m0 = New-SpeciesPokemon -Id 1 -Level 5; $m0.CurrentHp = 10 # max 40
        $m1 = New-SpeciesPokemon -Id 4 -Level 5; $m1.CurrentHp = 0  # max 30
        $st.PlayerState.Team[0] = $m0; $st.PlayerState.Team[1] = $m1; $st.PlayerState.TeamCount = 2
        $st.PlayerState.Bag[0].Count = 5; $st.PlayerState.Bag[1].Count = 2; $st.PlayerState.Bag[2].Count = 1
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, [int][char]'B', 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 610, 348) # Revive [USAR]
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 610, 256) # Pocao [USAR] (i==1)
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 400, 523) # VOLTAR
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            $saved = Save-E2EM2AndReadV5 -Handle $h -FromSubMenu
            Assert-Equal $saved.PlayerState.Team[1].CurrentHp 15 "Revive half HP (30>>1)"
            Assert-Equal $saved.PlayerState.Bag[2].Count 0 "Revive consumed"
            if ($Context.Mode -ieq "cref") {
                # Known C bug gui_battle.c:5954 checks idx==0 instead of idx==1
                Assert-Equal $saved.PlayerState.Bag[1].Count 2 "C reference idx==0 bug leaves Pocao untouched"
                Assert-Equal $saved.PlayerState.Team[0].CurrentHp 10 "C reference idx==0 bug leaves HP at 10"
            }
            else {
                Assert-Equal $saved.PlayerState.Bag[1].Count 1 "ASM fixed idx==1 consumes Pocao"
                Assert-Equal $saved.PlayerState.Team[0].CurrentHp 25 "ASM fixed idx==1 heals 10+15=25"
            }
        }
        finally { Stop-E2EM2Session $h }
    }))

    # =========================================================================
    # F17 — Pou Care Menu, Lolo Store, Save UI, Profile & Exit Confirm [6 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F17-01" -Feature "F17" -Name "Pou Care +25 actions (ALIMENTAR, ESCOVAR, CARINHO) and berry animation" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $st.CareStats[0] = @{ Hunger = 40; Hygiene = 40; Affection = 40 }
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 138) # CUIDAR
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            $pre = Join-Path $h.WorkDir "care_pre.png"
            $anim = Join-Path $h.WorkDir "care_anim.png"
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $pre)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 145, 514) # ALIMENTAR
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $anim)
            Assert-True ([LolomonE2E.Win32Driver]::FramesDiffer($pre, $anim)) "Care berry animation did not render"
            [LolomonE2E.Win32Driver]::SleepMs(700)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 315, 514) # ESCOVAR
            [LolomonE2E.Win32Driver]::SleepMs(700)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 485, 514) # CARINHO
            [LolomonE2E.Win32Driver]::SleepMs(700)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 655, 514) # VOLTAR
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            $saved = Save-E2EM2AndReadV5 -Handle $h -FromSubMenu
            Assert-Equal $saved.CareStats[0].Hunger 65 "Hunger 40+25"
            Assert-Equal $saved.CareStats[0].Hygiene 65 "Hygiene 40+25"
            Assert-Equal $saved.CareStats[0].Affection 65 "Affection 40+25"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F17-02" -Feature "F17" -Name "Pou Care multi-Pokemon selector (< / >) and direct stage pet click" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $st.PlayerState.Team[0] = New-SpeciesPokemon -Id 1 -Level 5
        $st.PlayerState.Team[1] = New-SpeciesPokemon -Id 2 -Level 5
        $st.PlayerState.TeamCount = 2
        $st.CareStats[0] = @{ Hunger = 50; Hygiene = 50; Affection = 50 }
        $st.CareStats[1] = @{ Hunger = 30; Hygiene = 30; Affection = 30 }
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 138) # CUIDAR
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 226, 276) # Pet Bearso on stage
            [LolomonE2E.Win32Driver]::SleepMs(700)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 595, 83) # '>' next mon Lavitite
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 226, 276) # Pet Lavitite on stage
            [LolomonE2E.Win32Driver]::SleepMs(700)
            $saved = Save-E2EM2AndReadV5 -Handle $h -FromSubMenu
            Assert-Equal $saved.CareStats[0].Affection 75 "Bearso Affection 50+25"
            Assert-Equal $saved.CareStats[1].Affection 55 "Lavitite Affection 30+25"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F17-03" -Feature "F17" -Name "Pou Care all 4 mood badges (CARENTE, TRANQUILO, FELIZ, RADIANTE!)" -ScriptBlock {
        param($Context)
        $cases = @(
            @(20, "CARENTE"),
            @(45, "TRANQUILO"),
            @(65, "FELIZ"),
            @(95, "RADIANTE!")
        )
        foreach ($c in $cases) {
            $st = New-SaveV5State
            $st.CareStats[0] = @{ Hunger = $c[0]; Hygiene = $c[0]; Affection = $c[0] }
            $h = Start-E2EM2GameFromV5 -Context $Context -State $st
            try {
                [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
                [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 138)
                [LolomonE2E.Win32Driver]::WaitFrames(5)
                $png = Join-Path $h.WorkDir ("mood_" + $c[0] + ".png")
                [LolomonE2E.Win32Driver]::CaptureClientPng($h.Hwnd, $png)
                $mood = Test-E2EM2MoodFromPng -PngPath $png
                Assert-Equal $mood $c[1] "Mood for avg $($c[0])"
            }
            finally { Stop-E2EM2Session $h }
        }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F17-04" -Feature "F17" -Name "Lolo Store purchases Capsula, Pocao, and Revive and updates Credits/Bag" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 9; $st.PlayerTx = 3; $st.PlayerTy = 7; $st.PlayerDir = 1
        $st.PlayerState.Credits = 500
        $st.PlayerState.Bag[0].Count = 5; $st.PlayerState.Bag[1].Count = 2; $st.PlayerState.Bag[2].Count = 0
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 400, 237) # Capsula 30
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 400, 299) # Pocao 50
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 400, 361) # Revive 150
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 400, 437) # SAIR
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            Assert-Equal $saved.PlayerState.Credits 270 "Credits 500-30-50-150"
            Assert-Equal $saved.PlayerState.Bag[0].Count 6 "Capsula 5+1"
            Assert-Equal $saved.PlayerState.Bag[1].Count 3 "Pocao 2+1"
            Assert-Equal $saved.PlayerState.Bag[2].Count 1 "Revive 0+1"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F17-05" -Feature "F17" -Name "Save Menu UI transitions status box blue->green and writes savegame.bin" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.PlayerState.Credits = 333
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 234) # SALVAR O JOGO
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 120, 350)) 0x202E44 "Pre-save blue box RGB(32,46,68)"
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 217, 473) # [SALVAR JOGO]
            [LolomonE2E.Win32Driver]::WaitFrames(8)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 120, 350)) 0x1E5532 "Post-save green box RGB(30,85,50)"
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 111, 350)) 0x50F078 "Post-save green border RGB(80,240,120)"
            $saved = Read-SaveV5File -Path (Join-Path $h.WorkDir "savegame.bin")
            Assert-Equal $saved.PlayerState.Credits 333 "Saved Credits"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F17-06" -Feature "F17" -Name "Profile Card Earth Badge dim/lit and Exit Confirm Save-and-Exit flows" -ScriptBlock {
        param($Context)
        $stA = New-SaveV5State; $stA.HasEarthBadge = 0; $stA.PlayerState.Credits = 610
        $hA = Start-E2EM2GameFromV5 -Context $Context -State $stA
        try {
            [LolomonE2E.Win32Driver]::SendKey($hA.Hwnd, [int][char]'P', 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($hA.Hwnd, 126, 347)) 0x505F73 "Dim badge border RGB(80,95,115)"
            [LolomonE2E.Win32Driver]::SendKey($hA.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($hA.Hwnd, 645, 330) # MENU PRINCIPAL
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($hA.Hwnd, 228, 358) # SALVAR E SAIR
            [LolomonE2E.Win32Driver]::WaitFrames(8)
            [LolomonE2E.Win32Driver]::ClickClient($hA.Hwnd, 401, 504) # Verify on Title -> CharSelect
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($hA.Hwnd, 10, 10)) 0x121A26 "Returned to Title after MENU PRINCIPAL"
        }
        finally { Stop-E2EM2Session $hA }

        $stB = New-SaveV5State; $stB.HasEarthBadge = 1; $stB.PlayerState.Credits = 888
        $hB = Start-E2EM2GameFromV5 -Context $Context -State $stB
        try {
            [LolomonE2E.Win32Driver]::SendKey($hB.Hwnd, [int][char]'P', 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($hB.Hwnd, 126, 347)) 0xFFD700 "Lit badge border RGB(255,215,0)"
            [LolomonE2E.Win32Driver]::SendKey($hB.Hwnd, $script:VK_ESCAPE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($hB.Hwnd, 645, 378) # FECHAR O JOGO
            [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($hB.Hwnd, 228, 358) # SALVAR E SAIR
            [LolomonE2E.Win32Driver]::SleepMs(500)
            Assert-True (-not $hB.Session.IsProcessAlive()) "Process should exit after FECHAR O JOGO -> SALVAR E SAIR"
            $savedB = Read-SaveV5File -Path (Join-Path $hB.WorkDir "savegame.bin")
            Assert-Equal $savedB.PlayerState.Credits 888 "Saved Credits before exit"
        }
        finally { Stop-E2EM2Session $hB }
    }))

    # =========================================================================
    # F18 — Atomic Save V5, WndProc & 60 FPS Loop (Runtime) [5 tests]
    # =========================================================================
    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F18-01" -Feature "F18" -Name "Live atomic save creates exact 4856-byte savegame.bin with no .tmp leftover" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504) # NOVO JOGO
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 220, 305) # BRUNO
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_SPACE, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            $saved = Save-E2EM2AndReadV5 -Handle $h
            $savePath = Join-Path $h.WorkDir "savegame.bin"
            $tmpPath = Join-Path $h.WorkDir "savegame.bin.tmp"
            Assert-Equal ((Get-Item -LiteralPath $savePath).Length) 4856 "savegame.bin size"
            Assert-True (-not (Test-Path -LiteralPath $tmpPath)) "savegame.bin.tmp leftover exists"
            Assert-Equal $saved.Magic "AOCP" "Magic"
            Assert-Equal $saved.Version 5 "Version"
            Assert-Equal $saved.CurrentMap 6 "MAP_QUARTO"
            Assert-Equal $saved.PlayerTx 15 "Tx"
            Assert-Equal $saved.PlayerTy 7 "Ty"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F18-02" -Feature "F18" -Name "Save -> Exit -> Cold Relaunch -> CARREGAR JOGO restores full V5 state" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State; $st.CurrentMap = 4; $st.PlayerTx = 9; $st.PlayerTy = 10
        $st.PlayerState.Credits = 777; $st.HasEarthBadge = 1
        $st.CareStats[0] = @{ Hunger = 80; Hygiene = 90; Affection = 95 }

        $h1 = Start-E2EM2GameFromV5 -Context $Context -State $st
        $workDir = $h1.WorkDir
        $exePath = $h1.ExePath
        $h2Session = $null
        try {
            $s1 = Save-E2EM2AndReadV5 -Handle $h1
            Assert-Equal $s1.PlayerState.Credits 777 "First save credits"
            Assert-True ($h1.Session.CloseGame(3000)) "First session close"
            $h1.Session = $null

            # Relaunch in SAME isolated dir containing saved savegame.bin
            $h2Session = [LolomonE2E.Win32Driver]::StartGame($exePath, $workDir, 20000)
            $h2 = @{ WorkDir = $workDir; ExePath = $exePath; Session = $h2Session; Hwnd = $h2Session.Hwnd }
            [LolomonE2E.Win32Driver]::WaitFrames(15)
            [LolomonE2E.Win32Driver]::ClickClient($h2.Hwnd, 401, 527) # CARREGAR JOGO
            [LolomonE2E.Win32Driver]::SleepMs(450)

            [LolomonE2E.Win32Driver]::SendKey($h2.Hwnd, [int][char]'P', 50); [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h2.Hwnd, 126, 347)) 0xFFD700 "Earth Badge restored on Profile"
            $s2 = Save-E2EM2AndReadV5 -Handle $h2 -FromSubMenu
            Assert-Equal $s2.CurrentMap 4 "CurrentMap preserved"
            Assert-Equal $s2.PlayerState.Credits 777 "Credits preserved"
            Assert-Equal $s2.HasEarthBadge 1 "HasEarthBadge preserved"
            Assert-Equal $s2.CareStats[0].Hunger 80 "Care Hunger preserved"
            Assert-Equal $s2.CareStats[0].Hygiene 90 "Care Hygiene preserved"
            Assert-Equal $s2.CareStats[0].Affection 95 "Care Affection preserved"
        }
        finally {
            if ($null -ne $h2Session) { [void][LolomonE2E.Win32Driver]::CloseGame($h2Session, 3000) }
            Stop-E2EM2Session $h1
        }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F18-03" -Feature "F18" -Name "WM_RBUTTONUP hierarchical back-navigation across menus" -ScriptBlock {
        param($Context)
        $st = New-SaveV5State
        $h = Start-E2EM2GameFromV5 -Context $Context -State $st
        try {
            [LolomonE2E.Win32Driver]::SendKey($h.Hwnd, $script:VK_RETURN, 50); [LolomonE2E.Win32Driver]::WaitFrames(4)
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 645, 90) # LOLOMONS -> Team
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 41, 200)) 0xF0A528 "Team open"
            [LolomonE2E.Win32Driver]::RightClickClient($h.Hwnd, 400, 300) # -> Start Menu
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 516, 200)) 0xF0A528 "Returned to Start Menu"
            [LolomonE2E.Win32Driver]::RightClickClient($h.Hwnd, 400, 300) # -> OVW_SUB_NONE
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 666, 13)) 0xE0A028 "Returned to Overworld"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F18-04" -Feature "F18" -Name "WM_KILLFOCUS, WM_MOUSELEAVE, and WM_ACTIVATE(WA_INACTIVE) reset hover cleanly" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            [LolomonE2E.Win32Driver]::MoveMouseClient($h.Hwnd, 401, 527)
            [LolomonE2E.Win32Driver]::SendWindowMessage($h.Hwnd, $script:WM_MOUSELEAVE, [IntPtr]::Zero, [IntPtr]::Zero)
            [LolomonE2E.Win32Driver]::SendWindowMessage($h.Hwnd, $script:WM_KILLFOCUS, [IntPtr]::Zero, [IntPtr]::Zero)
            [LolomonE2E.Win32Driver]::SendWindowMessage($h.Hwnd, $script:WM_ACTIVATE, [IntPtr]::Zero, [IntPtr]::Zero)
            [LolomonE2E.Win32Driver]::WaitFrames(5)
            Assert-True ($h.Session.IsProcessAlive()) "Process crashed on focus/leave messages"
            # Verify hover didn't trap input: click NOVO JOGO works normally
            [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 504)
            [LolomonE2E.Win32Driver]::WaitFrames(6)
            Assert-Equal ([LolomonE2E.Win32Driver]::SamplePixel($h.Hwnd, 10, 10)) 0x121A26 "Input remained responsive after focus reset"
        }
        finally { Stop-E2EM2Session $h }
    }))

    [void]$tests.Add((New-E2EM2T1Case -Id "T1-F18-05" -Feature "F18" -Name "Clean WM_CLOSE -> WM_DESTROY -> PostQuitMessage(0) exit code 0" -ScriptBlock {
        param($Context)
        $h = Start-E2EM2Session -Context $Context
        try {
            Assert-True ($h.Session.CloseGame(3000)) "Game did not close cleanly on WM_CLOSE"
            Assert-Equal $h.Session.Process.ExitCode 0 "ExitCode"
        }
        finally { Stop-E2EM2Session $h }
    }))

    return $tests.ToArray()
}
