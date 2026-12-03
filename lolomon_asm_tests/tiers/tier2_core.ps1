# Tier 2 Boundary & Negative Core Tests (F1-F5, F18 binary/integrity + V5 Save Codec)
# PowerShell 5.1 Desktop compatible.

Set-StrictMode -Version Latest

$script:CoreLibDirT2 = Split-Path -Parent $PSScriptRoot
. (Join-Path $script:CoreLibDirT2 "lib\common.ps1")
. (Join-Path $script:CoreLibDirT2 "lib\save_v5.ps1")
. (Join-Path $script:CoreLibDirT2 "tiers\tier1_core.ps1")

function Assert-Throws {
    param(
        [Parameter(Mandatory=$true)][scriptblock]$Action,
        [Parameter(Mandatory=$false)][string]$ExpectedPattern = "",
        [Parameter(Mandatory=$false)][string]$Message = "Expected action to throw an exception."
    )
    $threw = $false
    $caughtMsg = ""
    try {
        & $Action
    }
    catch {
        $threw = $true
        $caughtMsg = $_.Exception.Message
    }
    Assert-True -Condition $threw -Message $Message
    if (-not [string]::IsNullOrEmpty($ExpectedPattern)) {
        Assert-True -Condition ($caughtMsg -match $ExpectedPattern) -Message "Exception message '$caughtMsg' did not match /$ExpectedPattern/"
    }
}

function Get-Tier2CoreTests {
    $tests = New-Object System.Collections.ArrayList

    # =========================================================================
    # F1: Type Matrix & Dual-Type Boundaries (6 Tier 2 tests)
    # =========================================================================
    [void]$tests.Add(@{
        Id = "T2-F1-01"; Tier = 2; Feature = "F1"; Name = "TYPE_NONE (0) boundary"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_name_color", "0")) `
                -Expected "---|0x0068A090" -Message "TYPE_NONE name/color"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_relation", "0", "3")) `
                -Expected "0" -Message "TYPE_NONE attacking"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_relation", "3", "0")) `
                -Expected "0" -Message "TYPE_NONE defending"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F1-02"; Tier = 2; Feature = "F1"; Name = "Negative type IDs (-1, -100) fallback safely"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_name_color", "-1")) `
                -Expected "---|0x0068A090" -Message "Negative type name/color"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_relation", "-1", "2")) `
                -Expected "0" -Message "Negative atk relation"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_relation", "2", "-100")) `
                -Expected "0" -Message "Negative def relation"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_dual", "-1", "2", "3")) `
                -Expected "0" -Message "Negative dual-type shift"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F1-03"; Tier = 2; Feature = "F1"; Name = "Upper out-of-range type IDs (8, 999) fallback safely"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_name_color", "8")) `
                -Expected "---|0x0068A090" -Message "Type 8 name/color"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_relation", "8", "2")) `
                -Expected "0" -Message "Type 8 atk relation"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_relation", "2", "999")) `
                -Expected "0" -Message "Type 999 def relation"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F1-04"; Tier = 2; Feature = "F1"; Name = "Duplicate dual-type guard (def2 == def1 does not double)"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_dual", "3", "2", "2")) `
                -Expected "1" -Message "Fogo vs Planta/Planta must be +1 not +2"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_dual", "3", "4", "4")) `
                -Expected "-1" -Message "Fogo vs Agua/Agua must be -1 not -2"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F1-05"; Tier = 2; Feature = "F1"; Name = "TYPE_LENDARIO (7) bidirectional & dual-type boundary"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_dual", "7", "2", "4")) `
                -Expected "0" -Message "Lendario attacking dual-type"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_dual", "2", "7", "4")) `
                -Expected "1" -Message "Planta vs Lendario/Agua"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F1-06"; Tier = 2; Feature = "F1"; Name = "def1 == TYPE_NONE with valid def2 & both NONE"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_dual", "3", "0", "2")) `
                -Expected "1" -Message "Fogo vs NONE/Planta"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_dual", "3", "0", "0")) `
                -Expected "0" -Message "Fogo vs NONE/NONE"
        }
    })

    # =========================================================================
    # F2: Moves & Species Boundaries (6 Tier 2 tests)
    # =========================================================================
    [void]$tests.Add(@{
        Id = "T2-F2-01"; Tier = 2; Feature = "F2"; Name = "Invalid move IDs fallback to Esforco (id=13)"
        ScriptBlock = {
            param($Context)
            foreach ($badId in @("0", "-1", "17", "999")) {
                $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_move", $badId)
                Assert-Equal -Actual $out -Expected "13|Esforco|1|3|999|999|1|1|0|1" -Message "Fallback for move id=$badId"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F2-02"; Tier = 2; Feature = "F2"; Name = "Invalid species IDs fallback to Sparkie (id=11)"
        ScriptBlock = {
            param($Context)
            foreach ($badId in @("0", "-5", "12", "999")) {
                $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_species", $badId, "5")
                Assert-Equal -Actual $out -Expected "11|Sparkie|6|0|5|M|36|36|10|7|9|9|0|50|4|11|1,15,16,13" -Message "Fallback for species id=$badId"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F2-03"; Tier = 2; Feature = "F2"; Name = "Below-minimum level clamping (< 5 clamps to 5)"
        ScriptBlock = {
            param($Context)
            foreach ($badLvl in @("-10", "0", "4")) {
                $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_species", "1", $badLvl)
                Assert-Equal -Actual $out -Expected "1|Bearso|2|0|5|M|40|40|8|9|6|6|0|50|4|1|2,4,3,13" -Message "Level clamp for lvl=$badLvl"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F2-04"; Tier = 2; Feature = "F2"; Name = "Above-cap level clamping (Lv.12 standard vs Giralolo Lv.13)"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_species", "1", "13")) `
                -Expected "1|Bearso|2|0|12|M|68|68|15|16|13|13|0|120|4|1|2,4,3,13" -Message "Bearso capped at 12"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_species", "6", "13")) `
                -Expected "6|Giralolo|7|0|13|M|82|82|20|17|20|20|0|130|4|6|14,11,2,13" -Message "Giralolo allowed at 13"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_species", "6", "99")) `
                -Expected "6|Giralolo|7|0|13|M|82|82|20|17|20|20|0|130|4|6|14,11,2,13" -Message "Giralolo capped at 13"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F2-05"; Tier = 2; Feature = "F2"; Name = "PP exhaustion floor & add_move full-slot cap (MAX_MOVES=4)"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_move_pp", "3", "7", "10")) `
                -Expected "1|1|0|0" -Message "PP floor at 0"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_add_move", "4", "14")) `
                -Expected "4|99|99" -Message "add_move ignores 5th move"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F2-06"; Tier = 2; Feature = "F2"; Name = "learn_level exact boundary & NULL-pointer safety"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_move_pp", "3", "6", "0")) `
                -Expected "0|0|8|0" -Message "learn_level=7 locked at Lv.6"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_move_pp", "3", "7", "0")) `
                -Expected "1|1|8|1" -Message "learn_level=7 unlocked at Lv.7"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_null_safety")) `
                -Expected "0|0" -Message "Move helpers NULL safety"
        }
    })

    # =========================================================================
    # F3: Damage & Crit Boundaries (6 Tier 2 tests)
    # =========================================================================
    [void]$tests.Add(@{
        Id = "T2-F3-01"; Tier = 2; Feature = "F3"; Name = "Zero-power status move returns 0 damage & 0 shift/crit"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage", "5", "5", "8", "5", "11", "3")
            Assert-Equal -Actual $out -Expected "0|0|0" -Message "Maratona power=0 with crit seed=3"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F3-02"; Tier = 2; Feature = "F3"; Name = "Pre-shift minimum clamp ((power<<1)+atk-def <= 0 -> 1)"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage_custom", "2", "50", "1", "0", "1", "1", "0")) `
                -Expected "1|0|0" -Message "Pre-shift clamp neutral"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage_custom", "2", "50", "4", "5", "2", "1", "0")) `
                -Expected "4|0|2" -Message "Pre-shift clamp then +2 shift"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F3-03"; Tier = 2; Feature = "F3"; Name = "Post-shift minimum clamp (base >> (-shift) == 0 -> 1)"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage_custom", "5", "5", "2", "3", "2", "1", "0")) `
                -Expected "1|0|-2" -Message "Post-shift clamp non-crit"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage_custom", "5", "5", "2", "3", "2", "1", "3")) `
                -Expected "2|1|-2" -Message "Post-shift clamp then crit"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F3-04"; Tier = 2; Feature = "F3"; Name = "Optional output pointers (NULL) & primary NULL guards"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage_nulls")
            Assert-Equal -Actual $out -Expected "1|1|1|8" -Message "NULL pointer guards in calculate_damage_aoc"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F3-05"; Tier = 2; Feature = "F3"; Name = "32-bit C-ABI struct sizes & field offsets check (ABI_OK)"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "abi")
            Assert-Equal -Actual $out -Expected "ABI_OK" -Message "C-ABI struct layout"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F3-06"; Tier = 2; Feature = "F3"; Name = "1/16 crit statistical distribution sanity (1600 trials)"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_crit_stats", "12345", "1600")
            $parts = $out -split '\|'
            $crits = [int]$parts[0]
            Assert-True -Condition ($crits -ge 60 -and $crits -le 140) -Message "Crit count $crits out of expected [60, 140] for 1600 trials"
        }
    })

    # =========================================================================
    # F4: XP, Level-Up & Items Boundaries (6 Tier 2 tests)
    # =========================================================================
    [void]$tests.Add(@{
        Id = "T2-F4-01"; Tier = 2; Feature = "F4"; Name = "Multi-level up with remainder XP"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_xp", "1", "5", "0", "120")
            Assert-Equal -Actual $out -Expected "1|7|10|70|48|48|10|11|8|8" -Message "Multi-level up 5->7"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F4-02"; Tier = 2; Feature = "F4"; Name = "MAX_LEVEL = 12 XP cap & Lv.13 Giralolo XP no-op"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_xp", "1", "11", "0", "500")) `
                -Expected "1|12|390|120|68|68|15|16|13|13" -Message "Bearso Lv.11->12 cap"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_xp", "1", "12", "10", "100")) `
                -Expected "0|12|10|120|68|68|15|16|13|13" -Message "Bearso Lv.12 no-op"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_xp", "6", "13", "0", "100")) `
                -Expected "0|13|0|130|82|82|20|17|20|20" -Message "Giralolo Lv.13 no-op"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F4-03"; Tier = 2; Feature = "F4"; Name = "use_potion boundaries (fainted, negative, full, overheal, max_hp=2)"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_potion", "1", "5", "0"))   -Expected "0|0|40|1"   -Message "Fainted HP=0"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_potion", "1", "5", "-5"))  -Expected "0|-5|40|1"  -Message "Fainted HP=-5"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_potion", "1", "5", "40"))  -Expected "0|40|40|0"  -Message "Full HP=40"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_potion", "1", "5", "35"))  -Expected "5|40|40|0"  -Message "Overheal clamp"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_potion", "1", "5", "1", "2")) -Expected "1|2|2|0" -Message "Tiny max_hp=2 min heal 1"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F4-04"; Tier = 2; Feature = "F4"; Name = "use_revive boundaries (alive, negative HP, odd max_hp, max_hp=1)"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_revive", "1", "5", "1"))       -Expected "0|1|40|0"   -Message "Alive ignored"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_revive", "1", "5", "-3"))      -Expected "20|20|40|0" -Message "Negative HP revived"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_revive", "3", "5", "0"))       -Expected "18|18|37|0" -Message "Odd max_hp=37 -> 18"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_revive", "1", "5", "0", "1"))  -Expected "1|1|1|0"    -Message "Tiny max_hp=1 -> 1"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F4-05"; Tier = 2; Feature = "F4"; Name = "can_capture_wild exact boundary (HP*4 == max_hp), fainted & NULL"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_capture", "40", "10"))      -Expected "0|0"  -Message "HP*4 == max_hp rejected"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_capture", "40", "9"))       -Expected "1|0"  -Message "HP*4 < max_hp allowed"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_capture", "40", "0"))       -Expected "0|1"  -Message "Fainted HP=0 rejected"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_capture", "40", "-1"))      -Expected "0|1"  -Message "Negative HP rejected"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_capture", "40", "1", "1"))  -Expected "0|-1" -Message "NULL wild_p rejected"
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F4-06"; Tier = 2; Feature = "F4"; Name = "init_player_state full-struct dirty-buffer (0xAA) zeroing"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_init_player")
            $parts = $out -split '\|'
            Assert-Equal -Actual $parts[0] -Expected "1" -Message "team[0] matches create_bearso(5)"
            Assert-Equal -Actual $parts[1] -Expected "1" -Message "team[1..5] fully zeroed from 0xAA"
        }
    })

    # =========================================================================
    # F5: Pure-ASM Composition, Assets & Isolation Negatives (6 Tier 2 tests)
    # =========================================================================
    [void]$tests.Add(@{
        Id = "T2-F5-01"; Tier = 2; Feature = "F5"; Name = "Negative: injected .c file triggers pure-ASM violation"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_f5neg_"
            try {
                $utf8 = New-Object System.Text.UTF8Encoding($false)
                [System.IO.File]::WriteAllText((Join-Path $tmp "lolomon_defs.inc"), ".equ A, 1`n", $utf8)
                foreach ($s in @("types.s","pokemon.s","battle_logic.s","video_ui.s","overworld.s","menus_care.s","audio.s","save_main.s")) {
                    [System.IO.File]::WriteAllText((Join-Path $tmp $s), ".text`n", $utf8)
                }
                [System.IO.File]::WriteAllText((Join-Path $tmp "rogue.c"), "int x = 0;`n", $utf8)

                $comp = Test-PureAsmComposition -Dir $tmp
                Assert-True -Condition (-not $comp.Valid) -Message "Expected pure-ASM failure when rogue.c is present"
                Assert-True -Condition ($comp.CFiles -contains "rogue.c") -Message "Expected rogue.c in CFiles"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F5-02"; Tier = 2; Feature = "F5"; Name = "Negative: injected .h header (stb_image.h) triggers pure-ASM violation"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_f5neg_"
            try {
                $utf8 = New-Object System.Text.UTF8Encoding($false)
                [System.IO.File]::WriteAllText((Join-Path $tmp "lolomon_defs.inc"), ".equ A, 1`n", $utf8)
                foreach ($s in @("types.s","pokemon.s","battle_logic.s","video_ui.s","overworld.s","menus_care.s","audio.s","save_main.s")) {
                    [System.IO.File]::WriteAllText((Join-Path $tmp $s), ".text`n", $utf8)
                }
                [System.IO.File]::WriteAllText((Join-Path $tmp "stb_image.h"), "/* forbidden */`n", $utf8)

                $comp = Test-PureAsmComposition -Dir $tmp
                Assert-True -Condition (-not $comp.Valid) -Message "Expected pure-ASM failure when stb_image.h is present"
                Assert-True -Condition ($comp.HFiles -contains "stb_image.h") -Message "Expected stb_image.h in HFiles"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F5-03"; Tier = 2; Feature = "F5"; Name = "Negative: missing required .s module or lolomon_defs.inc detected"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_f5neg_"
            try {
                $utf8 = New-Object System.Text.UTF8Encoding($false)
                [System.IO.File]::WriteAllText((Join-Path $tmp "lolomon_defs.inc"), ".equ A, 1`n", $utf8)
                foreach ($s in @("types.s","pokemon.s","battle_logic.s","video_ui.s","overworld.s","menus_care.s","save_main.s")) {
                    [System.IO.File]::WriteAllText((Join-Path $tmp $s), ".text`n", $utf8)
                }
                $c1 = Test-PureAsmComposition -Dir $tmp
                Assert-True -Condition (-not $c1.Valid) -Message "Missing audio.s should fail"
                Assert-True -Condition ($c1.MissingAsmFiles -contains "audio.s") -Message "audio.s should be reported missing"

                [System.IO.File]::WriteAllText((Join-Path $tmp "audio.s"), ".text`n", $utf8)
                Remove-Item -LiteralPath (Join-Path $tmp "lolomon_defs.inc") -Force | Out-Null
                $c2 = Test-PureAsmComposition -Dir $tmp
                Assert-True -Condition (-not $c2.Valid) -Message "Missing lolomon_defs.inc should fail"
                Assert-True -Condition (-not $c2.HasDefsInc) -Message "HasDefsInc should be false"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F5-04"; Tier = 2; Feature = "F5"; Name = "Boundary/Negative: asset count off-by-one (278 missing or 280 extra) detected"
        ScriptBlock = {
            param($Context)
            $mode    = [string]$Context["Mode"]
            $baseDir = if ($mode -ieq "cref") { [string]$Context["RefDir"] } else { [string]$Context["TargetDir"] }
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_assets_"
            try {
                $tmpAssets = Join-Path $tmp "assets"
                Copy-Item -LiteralPath (Join-Path $baseDir "assets") -Destination $tmpAssets -Recurse -Force | Out-Null
                $manifestPath = Join-Path $tmp "assets_manifest.json"
                $null = New-RefManifest -RefDir $tmpAssets -OutPath $manifestPath

                # Case A: 278 (delete 1 asset)
                $victim = Join-Path $tmpAssets "ui_bottom_bar.png"
                $backup = Join-Path $tmp "ui_bottom_bar.png.bak"
                Move-Item -LiteralPath $victim -Destination $backup -Force | Out-Null
                $chkMissing = Test-RefIntegrity -RefDir $tmpAssets -ManifestPath $manifestPath
                Assert-True -Condition (-not $chkMissing.Valid) -Message "278 assets should fail integrity"
                Assert-Equal -Actual $chkMissing.CheckedCount -Expected 278 -Message "CheckedCount when 1 missing"
                Assert-True -Condition ($chkMissing.MissingFiles -contains "ui_bottom_bar.png") -Message "Missing file reported"

                # Restore and Case B: 280 (add 1 extra asset)
                Move-Item -LiteralPath $backup -Destination $victim -Force | Out-Null
                [System.IO.File]::WriteAllBytes((Join-Path $tmpAssets "extra_dummy.png"), @(0x89, 0x50, 0x4E, 0x47))
                $chkExtra = Test-RefIntegrity -RefDir $tmpAssets -ManifestPath $manifestPath
                Assert-True -Condition (-not $chkExtra.Valid) -Message "280 assets should fail integrity"
                Assert-Equal -Actual $chkExtra.CheckedCount -Expected 280 -Message "CheckedCount when 1 extra"
                Assert-True -Condition ($chkExtra.ExtraFiles -contains "extra_dummy.png") -Message "Extra file reported"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F5-05"; Tier = 2; Feature = "F5"; Name = "Negative: invalid .s assembly syntax fails gcc -c"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_bad_s_"
            try {
                $utf8 = New-Object System.Text.UTF8Encoding($false)
                $badS = Join-Path $tmp "bad.s"
                $badO = Join-Path $tmp "bad.o"
                [System.IO.File]::WriteAllText($badS, ".intel_syntax noprefix`n.text`n  invalid_mnemonic_xyz eax, ebx`n", $utf8)
                $res = Invoke-NativeCaptured -Command "gcc" -Arguments @("-c", $badS, "-o", $badO)
                Assert-True -Condition ($res.ExitCode -ne 0) -Message "Expected non-zero exit code for invalid assembly"
                Assert-True -Condition (-not [string]::IsNullOrWhiteSpace($res.Output)) -Message "Expected assembler error output for invalid assembly"
                Assert-True -Condition (-not (Test-Path -LiteralPath $badO)) -Message "Object file should not be produced on failure"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F5-06"; Tier = 2; Feature = "F5"; Name = "Boundary/Negative: New-IsolatedGameDir without .exe & Remove-IsolatedGameDir unsafe guard"
        ScriptBlock = {
            param($Context)
            $emptyTmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_empty_"
            $unsafeDir = Join-Path ([System.IO.Path]::GetTempPath()) ("unsafe_guard_chk_" + [Guid]::NewGuid().ToString("N").Substring(0, 8))
            [void][System.IO.Directory]::CreateDirectory($unsafeDir)
            try {
                Assert-Throws -Action { New-IsolatedGameDir -SourceDir $emptyTmp | Out-Null } -Message "New-IsolatedGameDir should throw when no .exe exists"
                Assert-Throws -Action { Remove-IsolatedGameDir -Path $unsafeDir } -ExpectedPattern "REFUSING_UNSAFE_DELETE" -Message "Remove-IsolatedGameDir must refuse non-lolomon_e2e_* path"
                Assert-True -Condition (Test-Path -LiteralPath $unsafeDir -PathType Container) -Message "Unsafe directory must remain untouched"
            }
            finally {
                Remove-IsolatedGameDir -Path $emptyTmp
                if (Test-Path -LiteralPath $unsafeDir) {
                    Remove-Item -LiteralPath $unsafeDir -Recurse -Force | Out-Null
                }
            }
        }
    })

    # =========================================================================
    # F18: Binary/Integrity & Save V5 Boundary/Negative Tests (11 Tier 2 tests)
    # =========================================================================
    [void]$tests.Add(@{
        Id = "T2-F18-01"; Tier = 2; Feature = "F18"; Name = "Negative: same-size 1-byte tamper detected by Test-RefIntegrity"
        ScriptBlock = {
            param($Context)
            $refDir = [string]$Context["RefDir"]
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_tamper_"
            try {
                foreach ($fName in @("main.c", "types.c", "types.h", "pokemon.h", "savegame.bin")) {
                    Copy-Item -LiteralPath (Join-Path $refDir $fName) -Destination (Join-Path $tmp $fName) -Force | Out-Null
                }
                $manifestPath = Join-Path $tmp "manifest.json"
                # Keep manifest outside $tmp so Test-RefIntegrity on $tmp sees only the 5 files
                $manifestParent = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_man_"
                try {
                    $manifestPath = Join-Path $manifestParent "manifest.json"
                    $null = New-RefManifest -RefDir $tmp -OutPath $manifestPath

                    $targetFile = Join-Path $tmp "main.c"
                    $bytes = [System.IO.File]::ReadAllBytes($targetFile)
                    $bytes[0] = [byte]($bytes[0] -bxor 0x01)
                    [System.IO.File]::WriteAllBytes($targetFile, $bytes)

                    $res = Test-RefIntegrity -RefDir $tmp -ManifestPath $manifestPath
                    Assert-True -Condition (-not $res.Valid) -Message "1-byte tamper must fail integrity"
                    Assert-True -Condition ($res.MismatchedFiles -contains "main.c") -Message "main.c must be in MismatchedFiles"
                }
                finally {
                    Remove-IsolatedGameDir -Path $manifestParent
                }
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F18-02"; Tier = 2; Feature = "F18"; Name = "Negative: missing file in temp reference copy detected"
        ScriptBlock = {
            param($Context)
            $refDir = [string]$Context["RefDir"]
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_miss_"
            $manifestParent = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_man_"
            try {
                foreach ($fName in @("main.c", "types.c", "types.h", "pokemon.h", "savegame.bin")) {
                    Copy-Item -LiteralPath (Join-Path $refDir $fName) -Destination (Join-Path $tmp $fName) -Force | Out-Null
                }
                $manifestPath = Join-Path $manifestParent "manifest.json"
                $null = New-RefManifest -RefDir $tmp -OutPath $manifestPath

                Remove-Item -LiteralPath (Join-Path $tmp "types.h") -Force | Out-Null
                $res = Test-RefIntegrity -RefDir $tmp -ManifestPath $manifestPath
                Assert-True -Condition (-not $res.Valid) -Message "Missing file must fail integrity"
                Assert-True -Condition ($res.MissingFiles -contains "types.h") -Message "types.h must be in MissingFiles"
            }
            finally {
                Remove-IsolatedGameDir -Path $manifestParent
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F18-03"; Tier = 2; Feature = "F18"; Name = "Negative: extra injected file in temp reference copy detected"
        ScriptBlock = {
            param($Context)
            $refDir = [string]$Context["RefDir"]
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_extra_"
            $manifestParent = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_man_"
            try {
                foreach ($fName in @("main.c", "types.c", "types.h", "pokemon.h", "savegame.bin")) {
                    Copy-Item -LiteralPath (Join-Path $refDir $fName) -Destination (Join-Path $tmp $fName) -Force | Out-Null
                }
                $manifestPath = Join-Path $manifestParent "manifest.json"
                $null = New-RefManifest -RefDir $tmp -OutPath $manifestPath

                $utf8 = New-Object System.Text.UTF8Encoding($false)
                [System.IO.File]::WriteAllText((Join-Path $tmp "injected.txt"), "extra", $utf8)
                $res = Test-RefIntegrity -RefDir $tmp -ManifestPath $manifestPath
                Assert-True -Condition (-not $res.Valid) -Message "Extra file must fail integrity"
                Assert-True -Condition ($res.ExtraFiles -contains "injected.txt") -Message "injected.txt must be in ExtraFiles"
            }
            finally {
                Remove-IsolatedGameDir -Path $manifestParent
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F18-04"; Tier = 2; Feature = "F18"; Name = "Negative: tampered manifest SHA-256 detected without mutating RefDir"
        ScriptBlock = {
            param($Context)
            $refDir = [string]$Context["RefDir"]
            $origManifestPath = Join-Path (Join-Path ([string]$Context["RootTestsDir"]) "fixtures") "ref_manifest.json"
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_badman_"
            try {
                $manifest = Get-Content -LiteralPath $origManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
                foreach ($entry in $manifest.files) {
                    if ($entry.path -eq "main.c") {
                        $orig = [string]$entry.sha256
                        $first = if ($orig[0] -eq '0') { '1' } else { '0' }
                        $entry.sha256 = $first + $orig.Substring(1)
                    }
                }
                $tmpManifest = Join-Path $tmp "tampered_manifest.json"
                $utf8 = New-Object System.Text.UTF8Encoding($false)
                [System.IO.File]::WriteAllText($tmpManifest, ($manifest | ConvertTo-Json -Depth 6), $utf8)

                $res = Test-RefIntegrity -RefDir $refDir -ManifestPath $tmpManifest
                Assert-True -Condition (-not $res.Valid) -Message "Tampered manifest must fail integrity"
                Assert-True -Condition ($res.MismatchedFiles -contains "main.c") -Message "main.c must be flagged"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F18-05"; Tier = 2; Feature = "F18"; Name = "Negative: corrupted/truncated non-PE binary rejected by Test-Win32Pe32Binary"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_badpe_"
            try {
                $bad1 = Join-Path $tmp "bad1.exe"
                $b1 = New-Object byte[] 64
                $txt = [System.Text.Encoding]::ASCII.GetBytes("NOT_A_PE")
                [Array]::Copy($txt, 0, $b1, 0, $txt.Length)
                [System.IO.File]::WriteAllBytes($bad1, $b1)
                $r1 = Test-Win32Pe32Binary -ExePath $bad1
                Assert-True -Condition (-not $r1.Valid) -Message "64-byte dummy binary must be rejected"

                $bad2 = Join-Path $tmp "bad2.exe"
                $b2 = New-Object byte[] 1024
                $b2[0] = 0x4D; $b2[1] = 0x5A
                [Array]::Copy([BitConverter]::GetBytes([int]0x80), 0, $b2, 0x3C, 4)
                $b2[0x80] = 0x4E; $b2[0x81] = 0x4F; $b2[0x82] = 0x50; $b2[0x83] = 0x45
                [System.IO.File]::WriteAllBytes($bad2, $b2)
                $r2 = Test-Win32Pe32Binary -ExePath $bad2
                Assert-True -Condition (-not $r2.Valid) -Message "MZ binary with invalid PE signature must be rejected"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F18-06"; Tier = 2; Feature = "F18"; Name = "Save V5 negative: reject invalid magic bytes"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_v5neg_"
            try {
                $p1 = Join-Path $tmp "bad_magic.bin"
                $st = New-SaveV5State
                $st.Magic = "BAD!"
                Write-SaveV5File -Path $p1 -State $st
                Assert-Throws -Action { Read-SaveV5File -Path $p1 | Out-Null } -ExpectedPattern "magic" -Message "Should reject 'BAD!' magic"

                $bytes = [System.IO.File]::ReadAllBytes($p1)
                $bytes[0] = 0; $bytes[1] = 0; $bytes[2] = 0; $bytes[3] = 0
                $p2 = Join-Path $tmp "zero_magic.bin"
                [System.IO.File]::WriteAllBytes($p2, $bytes)
                Assert-Throws -Action { Read-SaveV5File -Path $p2 | Out-Null } -ExpectedPattern "magic" -Message "Should reject 0x00000000 magic"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F18-07"; Tier = 2; Feature = "F18"; Name = "Save V5 negative: reject truncated, zero-byte, and missing save files"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_v5neg_"
            try {
                $full = Join-Path $tmp "full.bin"
                Write-SaveV5File -Path $full -State (New-SaveV5State)
                $allBytes = [System.IO.File]::ReadAllBytes($full)

                $p4855 = Join-Path $tmp "short4855.bin"
                $b4855 = New-Object byte[] 4855
                [Array]::Copy($allBytes, 0, $b4855, 0, 4855)
                [System.IO.File]::WriteAllBytes($p4855, $b4855)
                Assert-Throws -Action { Read-SaveV5File -Path $p4855 | Out-Null } -ExpectedPattern "4856" -Message "Should reject 4855-byte file"

                $p4 = Join-Path $tmp "short4.bin"
                [System.IO.File]::WriteAllBytes($p4, [System.Text.Encoding]::ASCII.GetBytes("AOCP"))
                Assert-Throws -Action { Read-SaveV5File -Path $p4 | Out-Null } -ExpectedPattern "4856" -Message "Should reject 4-byte file"

                $p0 = Join-Path $tmp "empty.bin"
                [System.IO.File]::WriteAllBytes($p0, (New-Object byte[] 0))
                Assert-Throws -Action { Read-SaveV5File -Path $p0 | Out-Null } -ExpectedPattern "4856" -Message "Should reject 0-byte file"

                $pMissing = Join-Path $tmp "does_not_exist.bin"
                Assert-Throws -Action { Read-SaveV5File -Path $pMissing | Out-Null } -ExpectedPattern "not found" -Message "Should reject missing file"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F18-08"; Tier = 2; Feature = "F18"; Name = "Save V5 negative: reject oversized save files (> 4,856 bytes)"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_v5neg_"
            try {
                $full = Join-Path $tmp "full.bin"
                Write-SaveV5File -Path $full -State (New-SaveV5State)
                $allBytes = [System.IO.File]::ReadAllBytes($full)

                $b4857 = New-Object byte[] 4857
                [Array]::Copy($allBytes, 0, $b4857, 0, 4856)
                $p4857 = Join-Path $tmp "over4857.bin"
                [System.IO.File]::WriteAllBytes($p4857, $b4857)
                Assert-Throws -Action { Read-SaveV5File -Path $p4857 | Out-Null } -ExpectedPattern "4856" -Message "Should reject 4857-byte file"

                $b8192 = New-Object byte[] 8192
                [Array]::Copy($allBytes, 0, $b8192, 0, 4856)
                $p8192 = Join-Path $tmp "over8192.bin"
                [System.IO.File]::WriteAllBytes($p8192, $b8192)
                Assert-Throws -Action { Read-SaveV5File -Path $p8192 | Out-Null } -ExpectedPattern "4856" -Message "Should reject 8192-byte file"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F18-09"; Tier = 2; Feature = "F18"; Name = "Save V5 negative: reject unsupported save versions (0, 4, 6, -1)"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_v5neg_"
            try {
                foreach ($badVer in @(0, 4, 6, -1)) {
                    $p = Join-Path $tmp ("ver_" + $badVer + ".bin")
                    $st = New-SaveV5State
                    $st.Version = $badVer
                    Write-SaveV5File -Path $p -State $st
                    Assert-Throws -Action { Read-SaveV5File -Path $p | Out-Null } -ExpectedPattern "version" -Message "Should reject version=$badVer"
                }
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F18-10"; Tier = 2; Feature = "F18"; Name = "Save V5 boundary values round-trip & New-SpeciesPokemon clamping"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_v5bnd_"
            try {
                # Boundary value round-trip (raw serialization without re-clamping)
                $st = New-SaveV5State
                $st.PlayTimeSeconds = [uint32]::MaxValue
                $st.PlayerState.TeamCount = 0
                $st.PlayerState.Credits = [int]::MaxValue
                $st.PlayerState.Team[0].Level = 1
                $st.PlayerState.Team[0].Name = ("A" * 31) + "Z"  # 32 chars -> truncated to 31 + NUL
                $st.PlayerState.Team[0].Moves[0].Description = ("D" * 95) + "Z" # 96 -> truncated to 95 + NUL
                $st.PlayerState.Bag[0].Description = ("B" * 63) + "Z" # 64 -> truncated to 63 + NUL
                $st.CareStats[0] = @{ Hunger = 0; Hygiene = 15; Affection = 100 }

                $p1 = Join-Path $tmp "bnd1.bin"
                Write-SaveV5File -Path $p1 -State $st
                $raw1 = [System.IO.File]::ReadAllBytes($p1)
                Assert-Equal -Actual $raw1[48 + 4 + 31] -Expected ([byte]0) -Message "Pokemon.Name NUL terminator at byte 31"
                Assert-Equal -Actual $raw1[48 + 84 + 64 + 95] -Expected ([byte]0) -Message "Move.Description NUL terminator at byte 95"
                Assert-Equal -Actual $raw1[48 + 4404 + 36 + 63] -Expected ([byte]0) -Message "Item.Description NUL terminator at byte 63"

                $rt1 = Read-SaveV5File -Path $p1
                Assert-Equal -Actual $rt1.PlayTimeSeconds -Expected ([uint32]::MaxValue) -Message "PlayTimeSeconds MaxValue"
                Assert-Equal -Actual $rt1.PlayerState.TeamCount -Expected 0 -Message "TeamCount=0"
                Assert-Equal -Actual $rt1.PlayerState.Credits -Expected ([int]::MaxValue) -Message "Credits MaxValue"
                Assert-Equal -Actual $rt1.PlayerState.Team[0].Level -Expected 1 -Message "Raw Level=1 preserved"
                Assert-Equal -Actual $rt1.PlayerState.Team[0].Name -Expected ("A" * 31) -Message "31-char Name preserved"
                Assert-Equal -Actual $rt1.CareStats[0].Hunger -Expected 0 -Message "CareStats Hunger=0 preserved"
                Assert-Equal -Actual $rt1.CareStats[0].Hygiene -Expected 15 -Message "CareStats Hygiene=15 preserved"
                Assert-Equal -Actual $rt1.CareStats[0].Affection -Expected 100 -Message "CareStats Affection=100 preserved"

                # New-SpeciesPokemon clamping
                $low = New-SpeciesPokemon -Id 1 -Level 1
                Assert-Equal -Actual $low.Level -Expected 5 -Message "Level 1 clamps to 5"
                $highStd = New-SpeciesPokemon -Id 1 -Level 99
                Assert-Equal -Actual $highStd.Level -Expected 12 -Message "Standard species Level 99 clamps to 12"
                $highGira = New-SpeciesPokemon -Id 6 -Level 99
                Assert-Equal -Actual $highGira.Level -Expected 13 -Message "Giralolo Level 99 clamps to 13"
                $fbZero = New-SpeciesPokemon -Id 0 -Level 5
                Assert-Equal -Actual $fbZero.Id -Expected 11 -Message "Id 0 falls back to 11 (Sparkie)"
                Assert-Equal -Actual $fbZero.Name -Expected "Sparkie" -Message "Id 0 Name=Sparkie"
                $fbHigh = New-SpeciesPokemon -Id 99 -Level 5
                Assert-Equal -Actual $fbHigh.Id -Expected 11 -Message "Id 99 falls back to 11 (Sparkie)"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T2-F18-11"; Tier = 2; Feature = "F18"; Name = "Save V5 atomic temp-file overwrite & padding hygiene"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_v5atom_"
            try {
                $path = Join-Path $tmp "savegame.bin"
                $stateA = New-SaveV5State
                $stateA.PlayerState.Credits = 111
                Write-SaveV5File -Path $path -State $stateA

                $stateB = New-SaveV5State
                $stateB.PlayerState.Credits = 999
                $stateB.HasEarthBadge = 1
                $stateB.PlayerState.Team[0] = New-SpeciesPokemon -Id 3 -Level 7
                Write-SaveV5File -Path $path -State $stateB

                Assert-True -Condition (-not (Test-Path -LiteralPath ($path + ".tmp"))) -Message "No .tmp artifact may remain after atomic write"

                $bytes = [System.IO.File]::ReadAllBytes($path)
                Assert-Equal -Actual $bytes.Length -Expected 4856 -Message "Overwritten file length"

                # Check Pokemon[0] 3-byte gender pad (+49..+51 relative to +48)
                Assert-Equal -Actual $bytes[48 + 49] -Expected ([byte]0) -Message "Pokemon[0] pad byte 49"
                Assert-Equal -Actual $bytes[48 + 50] -Expected ([byte]0) -Message "Pokemon[0] pad byte 50"
                Assert-Equal -Actual $bytes[48 + 51] -Expected ([byte]0) -Message "Pokemon[0] pad byte 51"

                # Check unused tail of Pokemon[0].Name (Tubarina = 8 bytes -> bytes 8..31 must be 0x00)
                for ($k = 8; $k -lt 32; $k++) {
                    Assert-Equal -Actual $bytes[48 + 4 + $k] -Expected ([byte]0) -Message "Pokemon[0].Name tail byte $k must be 0x00"
                }

                $rt = Read-SaveV5File -Path $path
                Assert-Equal -Actual $rt.PlayerState.Credits -Expected 999 -Message "Overwritten Credits"
                Assert-Equal -Actual $rt.HasEarthBadge -Expected 1 -Message "Overwritten HasEarthBadge"
                Assert-Equal -Actual $rt.PlayerState.Team[0].Name -Expected "Tubarina" -Message "Overwritten Team[0]"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    return $tests.ToArray()
}
