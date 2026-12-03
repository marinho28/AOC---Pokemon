# Tier 1 Core Tests (F1-F5, F18 binary/integrity + V5 Save Codec)
# PowerShell 5.1 Desktop compatible.

Set-StrictMode -Version Latest

$script:CoreLibDir = Split-Path -Parent $PSScriptRoot
. (Join-Path $script:CoreLibDir "lib\common.ps1")
. (Join-Path $script:CoreLibDir "lib\save_v5.ps1")

function New-CoreTempDir {
    param([hashtable]$Context, [string]$Prefix = "lolomon_e2e_t1_")
    $dir = Join-Path ([System.IO.Path]::GetTempPath()) ($Prefix + [Guid]::NewGuid().ToString("N").Substring(0, 12))
    [void][System.IO.Directory]::CreateDirectory($dir)
    if ($null -ne $Context -and $Context.ContainsKey("_ManagedTempDirs") -and $null -ne $Context["_ManagedTempDirs"]) {
        [void]$Context["_ManagedTempDirs"].Add($dir)
    }
    return $dir
}

function Invoke-CoreOracle {
    param(
        [Parameter(Mandatory=$true)][hashtable]$Context,
        [Parameter(Mandatory=$true)][string[]]$Arguments
    )

    $mode      = [string]$Context["Mode"]
    $targetDir = [string]$Context["TargetDir"]
    $refDir    = [string]$Context["RefDir"]
    $rootTests = [string]$Context["RootTestsDir"]

    $oracleExe = ""
    $ephemeralDir = $null

    if ($Context.ContainsKey("CoreOracleExe") -and -not [string]::IsNullOrWhiteSpace([string]$Context["CoreOracleExe"])) {
        if (Test-Path -LiteralPath ([string]$Context["CoreOracleExe"]) -PathType Leaf) {
            $oracleExe = [string]$Context["CoreOracleExe"]
        }
    }

    if ([string]::IsNullOrEmpty($oracleExe)) {
        $cacheKey = "$mode|$targetDir|$refDir"
        if ($Context.ContainsKey("_CoreOracleCache") -and $Context["_CoreOracleCache"].ContainsKey($cacheKey)) {
            $cached = [string]$Context["_CoreOracleCache"][$cacheKey]
            if (Test-Path -LiteralPath $cached -PathType Leaf) {
                $oracleExe = $cached
            }
        }

        if ([string]::IsNullOrEmpty($oracleExe)) {
            $workDir = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_oracle_"
            if (-not $Context.ContainsKey("_ManagedTempDirs")) {
                $ephemeralDir = $workDir
            }

            $oracleSrc = Join-Path (Join-Path $rootTests "native") "core_oracle.c"
            $outExe    = Join-Path $workDir "core_oracle.exe"

            if ($mode -ieq "asm") {
                $typesS   = Join-Path $targetDir "types.s"
                $pokeS    = Join-Path $targetDir "pokemon.s"
                $typesObj = Join-Path $workDir "types.o"
                $pokeObj  = Join-Path $workDir "pokemon.o"
                $r1 = Invoke-NativeCaptured -Command "gcc" -Arguments @("-c", "-I", $targetDir, $typesS, "-o", $typesObj)
                if ($r1.ExitCode -ne 0) { throw "Failed to assemble types.s: $($r1.Output)" }
                $r2 = Invoke-NativeCaptured -Command "gcc" -Arguments @("-c", "-I", $targetDir, $pokeS, "-o", $pokeObj)
                if ($r2.ExitCode -ne 0) { throw "Failed to assemble pokemon.s: $($r2.Output)" }
                $r3 = Invoke-NativeCaptured -Command "gcc" -Arguments @("-std=c99", "-Wall", "-Wextra", "-Werror", $oracleSrc, $typesObj, $pokeObj, "-o", $outExe)
                if ($r3.ExitCode -ne 0) { throw "Failed to link core_oracle.exe (-Mode asm): $($r3.Output)" }
            }
            else {
                $typesC = Join-Path $refDir "types.c"
                $pokeC  = Join-Path $refDir "pokemon.c"
                $r = Invoke-NativeCaptured -Command "gcc" -Arguments @("-std=c99", "-Wall", "-Wextra", "-Werror", $oracleSrc, $typesC, $pokeC, "-o", $outExe)
                if ($r.ExitCode -ne 0) { throw "Failed to compile core_oracle.exe (-Mode cref): $($r.Output)" }
            }

            $oracleExe = $outExe
            if ($Context.ContainsKey("_CoreOracleCache")) {
                $Context["_CoreOracleCache"][$cacheKey] = $oracleExe
            }
        }
    }

    try {
        $res = Invoke-NativeCaptured -Command $oracleExe -Arguments $Arguments
        if ($res.ExitCode -ne 0) {
            throw "core_oracle.exe exited with code $($res.ExitCode) for args: $($Arguments -join ' ') :: $($res.Output)"
        }
        return $res.Output
    }
    finally {
        if ($null -ne $ephemeralDir) {
            Remove-IsolatedGameDir -Path $ephemeralDir
        }
    }
}

function Get-Tier1CoreTests {
    $tests = New-Object System.Collections.ArrayList

    # =========================================================================
    # F1: 7x7 Type Matrix & Dual-Type (6 Tier 1 tests)
    # =========================================================================
    [void]$tests.Add(@{
        Id = "T1-F1-01"; Tier = 1; Feature = "F1"; Name = "Full 8x8 TYPE_CHART matrix parity (64 pairs)"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_matrix_all")
            $actualRows = $out -split "`r?`n"
            $expectedRows = @(
                "0:0,0,0,0,0,0,0,0",
                "1:0,0,0,0,0,0,0,0",
                "2:0,0,-1,-1,1,1,1,0",
                "3:0,0,1,-1,-1,0,-1,0",
                "4:0,0,-1,1,-1,1,-1,0",
                "5:0,0,-1,1,0,0,1,0",
                "6:0,0,-1,1,1,-1,-1,0",
                "7:0,0,0,0,0,0,0,0"
            )
            Assert-Equal -Actual $actualRows -Expected $expectedRows -Message "8x8 TYPE_CHART rows mismatch"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F1-02"; Tier = 1; Feature = "F1"; Name = "Type names for types 1..7"
        ScriptBlock = {
            param($Context)
            $expected = @{
                1 = "Normal"; 2 = "Planta"; 3 = "Fogo"; 4 = "Agua";
                5 = "Terra"; 6 = "Eletrico"; 7 = "Lendario"
            }
            foreach ($t in 1..7) {
                $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_name_color", [string]$t)
                $parts = $out -split '\|'
                Assert-Equal -Actual $parts[0] -Expected $expected[$t] -Message "Type name mismatch for type $t"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F1-03"; Tier = 1; Feature = "F1"; Name = "Type RGB colors for types 1..7"
        ScriptBlock = {
            param($Context)
            $expected = @{
                1 = "0x00A8A878"; 2 = "0x0078C850"; 3 = "0x00F08030"; 4 = "0x006890F0";
                5 = "0x00E0C068"; 6 = "0x00F8D030"; 7 = "0x00B060E8"
            }
            foreach ($t in 1..7) {
                $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_name_color", [string]$t)
                $parts = $out -split '\|'
                Assert-Equal -Actual $parts[1] -Expected $expected[$t] -Message "Type color mismatch for type $t"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F1-04"; Tier = 1; Feature = "F1"; Name = "Single-type dual-shift with def2 == TYPE_NONE"
        ScriptBlock = {
            param($Context)
            $cases = @(
                @("2", "4", "0", "1"),
                @("3", "4", "0", "-1"),
                @("5", "4", "0", "0"),
                @("6", "5", "0", "-1"),
                @("7", "3", "0", "0")
            )
            foreach ($c in $cases) {
                $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_dual", $c[0], $c[1], $c[2])
                Assert-Equal -Actual $out -Expected $c[3] -Message "Dual-shift failed for ($($c[0]),$($c[1]),$($c[2]))"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F1-05"; Tier = 1; Feature = "F1"; Name = "Dual-type shift across full range (-2 to +2)"
        ScriptBlock = {
            param($Context)
            $cases = @(
                @("2", "4", "5", "2"),
                @("6", "3", "4", "2"),
                @("5", "3", "6", "2"),
                @("2", "1", "2", "-1"),
                @("6", "6", "4", "0"),
                @("4", "6", "4", "-2"),
                @("2", "2", "3", "-2")
            )
            foreach ($c in $cases) {
                $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_dual", $c[0], $c[1], $c[2])
                Assert-Equal -Actual $out -Expected $c[3] -Message "Dual-type shift failed for ($($c[0]),$($c[1]),$($c[2]))"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F1-06"; Tier = 1; Feature = "F1"; Name = "Asymmetric type matchups check"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_relation", "2", "6")) -Expected "1" -Message "Planta vs Eletrico"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_relation", "6", "2")) -Expected "-1" -Message "Eletrico vs Planta"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_relation", "5", "4")) -Expected "0" -Message "Terra vs Agua"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f1_relation", "4", "5")) -Expected "1" -Message "Agua vs Terra"
        }
    })

    # =========================================================================
    # F2: 16 Moves & 11 Species Tables (6 Tier 1 tests)
    # =========================================================================
    [void]$tests.Add(@{
        Id = "T1-F2-01"; Tier = 1; Feature = "F2"; Name = "All 16 moves table parity (id = 1..16)"
        ScriptBlock = {
            param($Context)
            foreach ($m in $script:MOVES_TABLE) {
                $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_move", [string]$m.Id)
                $exp = "{0}|{1}|{2}|{3}|{4}|{5}|{6}|{7}|{8}|1" -f $m.Id, $m.Name, $m.Type, $m.Power, $m.MaxPp, $m.MaxPp, $m.InfinitePp, $m.LearnLevel, $m.Effect
                Assert-Equal -Actual $out -Expected $exp -Message "Move table mismatch for id $($m.Id)"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F2-02"; Tier = 1; Feature = "F2"; Name = "get_struggle_move() parity"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_struggle")
            Assert-Equal -Actual $out -Expected "13|Esforco|1|3|999|999|1|1|0|1" -Message "Struggle move mismatch"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F2-03"; Tier = 1; Feature = "F2"; Name = "All 11 species base stats at Lv.5"
        ScriptBlock = {
            param($Context)
            foreach ($sp in $script:SPECIES_TABLE) {
                $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_species", [string]$sp.Id, "5")
                $mStr = "{0},{1},{2},13" -f $sp.Moves[0], $sp.Moves[1], $sp.Moves[2]
                $exp = "{0}|{1}|{2}|{3}|5|{4}|{5}|{5}|{6}|{7}|{8}|{8}|0|50|4|{0}|{9}" -f `
                    $sp.Id, $sp.Name, $sp.Type1, $sp.Type2, $sp.Gender, $sp.Hp, $sp.Atq, $sp.Def, $sp.Agi, $mStr
                Assert-Equal -Actual $out -Expected $exp -Message "Species Lv.5 mismatch for id $($sp.Id)"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F2-04"; Tier = 1; Feature = "F2"; Name = "All 11 individual factory exports (create_bearso..create_sparkie)"
        ScriptBlock = {
            param($Context)
            foreach ($lvl in @(5, 8)) {
                foreach ($id in 1..11) {
                    $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_factory_parity", [string]$id, [string]$lvl)
                    Assert-Equal -Actual $out -Expected "MATCH" -Message "Factory parity mismatch for id=$id level=$lvl"
                }
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F2-05"; Tier = 1; Feature = "F2"; Name = "Level scaling formula (+4 HP, +1 ATQ/DEF/AGI per level above 5)"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_species", "1", "8")) `
                -Expected "1|Bearso|2|0|8|M|52|52|11|12|9|9|0|80|4|1|2,4,3,13" -Message "Bearso Lv.8 scaling"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_species", "3", "7")) `
                -Expected "3|Tubarina|4|0|7|F|45|45|12|10|9|9|0|70|4|3|1,8,7,13" -Message "Tubarina Lv.7 scaling"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_species", "6", "10")) `
                -Expected "6|Giralolo|7|0|10|M|70|70|17|14|17|17|0|100|4|6|14,11,2,13" -Message "Giralolo Lv.10 scaling"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F2-06"; Tier = 1; Feature = "F2"; Name = "Move unlock, PP consumption & add_move 160-B by-value ABI"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_move_pp", "3", "5", "0")) `
                -Expected "0|0|8|0" -Message "Folha Cortante locked at Lv.5"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_move_pp", "3", "5", "1")) `
                -Expected "0|0|7|0" -Message "consume_move_pp decrements PP independently of level"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_move_pp", "4", "5", "1")) `
                -Expected "1|1|19|1" -Message "Chicotada PP decrement"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_move_pp", "13", "5", "5")) `
                -Expected "1|1|999|1" -Message "Esforco infinite PP"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f2_add_move", "0", "14")) `
                -Expected "1|14|0" -Message "add_move 160-byte by-value ABI"
        }
    })

    # =========================================================================
    # F3: AOC Shift Damage & 1/16 Crit (6 Tier 1 tests)
    # =========================================================================
    [void]$tests.Add(@{
        Id = "T1-F3-01"; Tier = 1; Feature = "F3"; Name = "Neutral damage (shift = 0, crit = 0)"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage", "1", "5", "5", "5", "2", "0")
            Assert-Equal -Actual $out -Expected "8|0|0" -Message "Bearso Arranhar vs Trincaco"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F3-02"; Tier = 1; Feature = "F3"; Name = "Single type advantage (shift = +1, crit = 0)"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage", "2", "5", "1", "5", "6", "0")
            Assert-Equal -Actual $out -Expected "24|0|1" -Message "Lavitite Brasa vs Bearso"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F3-03"; Tier = 1; Feature = "F3"; Name = "Double type advantage (shift = +2, crit = 0)"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage", "1", "5", "8", "5", "4", "0")
            Assert-Equal -Actual $out -Expected "44|0|2" -Message "Bearso Chicotada vs Nimbus"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F3-04"; Tier = 1; Feature = "F3"; Name = "Single (-1) and double (-2) type resistance (crit = 0)"
        ScriptBlock = {
            param($Context)
            $out1 = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage", "2", "5", "3", "5", "6", "0")
            Assert-Equal -Actual $out1 -Expected "6|0|-1" -Message "Lavitite Brasa vs Tubarina"
            $out2 = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage", "3", "5", "8", "5", "8", "0")
            Assert-Equal -Actual $out2 -Expected "3|0|-2" -Message "Tubarina Jato-Aquatico vs Nimbus"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F3-05"; Tier = 1; Feature = "F3"; Name = "1/16 critical hit doubles damage (crit = 1)"
        ScriptBlock = {
            param($Context)
            $out1 = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage", "1", "5", "5", "5", "2", "3")
            Assert-Equal -Actual $out1 -Expected "16|1|0" -Message "Neutral crit damage"
            $out2 = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage", "2", "5", "1", "5", "6", "3")
            Assert-Equal -Actual $out2 -Expected "48|1|1" -Message "Advantage crit damage"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F3-06"; Tier = 1; Feature = "F3"; Name = "Legendary type neutrality (Gira-Gira vs Nimbus)"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f3_damage", "6", "5", "8", "5", "14", "0")
            Assert-Equal -Actual $out -Expected "19|0|0" -Message "Giralolo Gira-Gira vs Nimbus"
        }
    })

    # =========================================================================
    # F4: XP, Level-Up & Items (6 Tier 1 tests)
    # =========================================================================
    [void]$tests.Add(@{
        Id = "T1-F4-01"; Tier = 1; Feature = "F4"; Name = "Partial XP gain without level-up"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_xp", "1", "5", "0", "25")
            Assert-Equal -Actual $out -Expected "0|5|25|50|40|40|8|9|6|6" -Message "Partial XP gain"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F4-02"; Tier = 1; Feature = "F4"; Name = "Exact single level-up (+4 HP, +1 ATQ/DEF/AGI)"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_xp", "1", "5", "0", "50")
            Assert-Equal -Actual $out -Expected "1|6|0|60|44|44|9|10|7|7" -Message "Exact single level-up"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F4-03"; Tier = 1; Feature = "F4"; Name = "use_potion 40% ((max_hp * 51) >> 7) heal"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_potion", "1", "5", "10")
            Assert-Equal -Actual $out -Expected "15|25|40|0" -Message "Potion heal amount"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F4-04"; Tier = 1; Feature = "F4"; Name = "use_revive (max_hp >> 1) on fainted creature"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_revive", "1", "5", "0")
            Assert-Equal -Actual $out -Expected "20|20|40|0" -Message "Revive fainted creature"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F4-05"; Tier = 1; Feature = "F4"; Name = "can_capture_wild valid capture (HP * 4 < max_hp)"
        ScriptBlock = {
            param($Context)
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_capture", "40", "9")) -Expected "1|0" -Message "HP=9/40 capturable"
            Assert-Equal -Actual (Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_capture", "40", "1")) -Expected "1|0" -Message "HP=1/40 capturable"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F4-06"; Tier = 1; Feature = "F4"; Name = "init_player_state defaults (Bearso Lv.5, 500 Cr, 3 bag items)"
        ScriptBlock = {
            param($Context)
            $out = Invoke-CoreOracle -Context $Context -Arguments @("--test", "f4_init_player")
            Assert-Equal -Actual $out -Expected "1|1|1|0|500|0,Capsula AOC,5,30|1,Pocao,2,50|2,Revive,0,150" -Message "init_player_state defaults"
        }
    })

    # =========================================================================
    # F5: Pure-ASM Composition, Assets Copy (279) & Clean Build (6 Tier 1 tests)
    # =========================================================================
    [void]$tests.Add(@{
        Id = "T1-F5-01"; Tier = 1; Feature = "F5"; Name = "Assets 279-file recursive parity & SHA-256 match"
        ScriptBlock = {
            param($Context)
            $mode      = [string]$Context["Mode"]
            $rootTests = [string]$Context["RootTestsDir"]
            $baseDir   = if ($mode -ieq "cref") { [string]$Context["RefDir"] } else { [string]$Context["TargetDir"] }
            $manifestPath = Join-Path (Join-Path $rootTests "fixtures") "ref_manifest.json"
            $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
            $assetEntries = @($manifest.files | Where-Object { $_.path -like "assets/*" })
            Assert-Equal -Actual $assetEntries.Count -Expected 279 -Message "Manifest assets count"

            $assetsDir = Join-Path $baseDir "assets"
            Assert-True -Condition (Test-Path -LiteralPath $assetsDir -PathType Container) -Message "Missing assets directory: $assetsDir"

            $resolvedBase = (Resolve-Path -LiteralPath $baseDir).Path.TrimEnd('\')
            $actualAssets = @(Get-ChildItem -LiteralPath $assetsDir -Recurse -File -Force)
            Assert-Equal -Actual $actualAssets.Count -Expected 279 -Message "Actual assets file count in '$assetsDir'"

            $extCounts = @{}
            $actualMap = @{}
            foreach ($f in $actualAssets) {
                $rel = $f.FullName.Substring($resolvedBase.Length + 1).Replace('\', '/')
                $actualMap[$rel] = $f
                $ext = $f.Extension.ToLowerInvariant()
                if (-not $extCounts.ContainsKey($ext)) { $extCounts[$ext] = 0 }
                $extCounts[$ext]++
            }
            Assert-Equal -Actual $extCounts[".png"] -Expected 261 -Message ".png count"
            Assert-Equal -Actual $extCounts[".wav"] -Expected 11  -Message ".wav count"
            Assert-Equal -Actual $extCounts[".jpg"] -Expected 5   -Message ".jpg count"
            Assert-Equal -Actual $extCounts[".ttf"] -Expected 1   -Message ".ttf count"
            Assert-Equal -Actual $extCounts[".mp3"] -Expected 1   -Message ".mp3 count"

            foreach ($entry in $assetEntries) {
                $p = [string]$entry.path
                Assert-True -Condition ($actualMap.ContainsKey($p)) -Message "Missing asset '$p'"
                $f = $actualMap[$p]
                Assert-Equal -Actual ([long]$f.Length) -Expected ([long]$entry.size) -Message "Size mismatch for '$p'"
                $h = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
                Assert-Equal -Actual $h -Expected ([string]$entry.sha256).ToUpperInvariant() -Message "SHA-256 mismatch for '$p'"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F5-02"; Tier = 1; Feature = "F5"; Name = "Pure-ASM source composition (0 .c/.h, 8 .s + lolomon_defs.inc)"
        ScriptBlock = {
            param($Context)
            $mode = [string]$Context["Mode"]
            if ($mode -ieq "asm") {
                $comp = Test-PureAsmComposition -Dir ([string]$Context["TargetDir"])
                Assert-True -Condition $comp.Valid -Message ("Pure-ASM composition failed: " + ($comp.Errors -join "; "))
            }
            else {
                $refDir = [string]$Context["RefDir"]
                $cFiles = @(Get-ChildItem -LiteralPath $refDir -Recurse -File -Force | Where-Object { $_.Extension -ieq ".c" })
                $hFiles = @(Get-ChildItem -LiteralPath $refDir -Recurse -File -Force | Where-Object { $_.Extension -ieq ".h" })
                Assert-Equal -Actual $cFiles.Count -Expected 4 -Message "C reference .c count"
                Assert-Equal -Actual $hFiles.Count -Expected 4 -Message "C reference .h count"

                $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_asmchk_"
                try {
                    $utf8 = New-Object System.Text.UTF8Encoding($false)
                    [System.IO.File]::WriteAllText((Join-Path $tmp "lolomon_defs.inc"), ".equ ABI_VER, 1`n", $utf8)
                    foreach ($sName in @("types.s","pokemon.s","battle_logic.s","video_ui.s","overworld.s","menus_care.s","audio.s","save_main.s")) {
                        [System.IO.File]::WriteAllText((Join-Path $tmp $sName), ".intel_syntax noprefix`n.text`n", $utf8)
                    }
                    $comp = Test-PureAsmComposition -Dir $tmp
                    Assert-True -Condition $comp.Valid -Message ("Synthetic pure-ASM composition check failed: " + ($comp.Errors -join "; "))
                }
                finally {
                    Remove-IsolatedGameDir -Path $tmp
                }
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F5-03"; Tier = 1; Feature = "F5"; Name = "lolomon_defs.inc & mingw32 .intel_syntax noprefix assembly probe"
        ScriptBlock = {
            param($Context)
            $machRes = Invoke-NativeCaptured -Command "gcc" -Arguments @("-dumpmachine")
            Assert-Equal -Actual $machRes.ExitCode -Expected 0 -Message ("gcc -dumpmachine failed: " + $machRes.Output)
            $mach = $machRes.Output
            Assert-Equal -Actual $mach -Expected "mingw32" -Message "Expected mingw32 target"

            $mode = [string]$Context["Mode"]
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_probe_"
            try {
                $utf8 = New-Object System.Text.UTF8Encoding($false)
                $probeS = Join-Path $tmp "probe.s"
                $probeO = Join-Path $tmp "probe.o"

                if ($mode -ieq "asm") {
                    $targetDir = [string]$Context["TargetDir"]
                    $defsPath = Join-Path $targetDir "lolomon_defs.inc"
                    Assert-True -Condition (Test-Path -LiteralPath $defsPath -PathType Leaf) -Message "Missing lolomon_defs.inc"
                    $defsText = Get-Content -LiteralPath $defsPath -Raw -Encoding UTF8
                    Assert-True -Condition ($defsText -match '\.equ\s+') -Message "lolomon_defs.inc lacks .equ definitions"
                    Assert-True -Condition ($defsText -notmatch '(?m)^\s*#include\b|typedef\s+struct') -Message "lolomon_defs.inc contains C syntax"

                    [System.IO.File]::WriteAllText($probeS, ".intel_syntax noprefix`n.include ""lolomon_defs.inc""`n.text`n.globl _probe_fn`n_probe_fn:`n  xor eax, eax`n  ret`n", $utf8)
                    $res = Invoke-NativeCaptured -Command "gcc" -Arguments @("-c", "-I", $targetDir, $probeS, "-o", $probeO)
                    Assert-Equal -Actual $res.ExitCode -Expected 0 -Message ("Probe assembly with lolomon_defs.inc failed: " + $res.Output)
                }
                else {
                    $refDir = [string]$Context["RefDir"]
                    foreach ($hdr in @("types.h", "pokemon.h", "gui_battle.h")) {
                        Assert-True -Condition (Test-Path -LiteralPath (Join-Path $refDir $hdr) -PathType Leaf) -Message "Missing reference header $hdr"
                    }
                    [System.IO.File]::WriteAllText((Join-Path $tmp "probe_defs.inc"), ".equ PROBE_CONST, 4856`n", $utf8)
                    [System.IO.File]::WriteAllText($probeS, ".intel_syntax noprefix`n.include ""probe_defs.inc""`n.text`n.globl _probe_fn`n_probe_fn:`n  mov eax, PROBE_CONST`n  ret`n", $utf8)
                    $res = Invoke-NativeCaptured -Command "gcc" -Arguments @("-c", "-I", $tmp, $probeS, "-o", $probeO)
                    Assert-Equal -Actual $res.ExitCode -Expected 0 -Message ("Minimal .intel_syntax probe failed: " + $res.Output)
                }
                Assert-True -Condition (Test-Path -LiteralPath $probeO -PathType Leaf) -Message "Probe object file not created"
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F5-04"; Tier = 1; Feature = "F5"; Name = "Clean mingw32 build into isolated %TEMP% output"
        ScriptBlock = {
            param($Context)
            $mode = [string]$Context["Mode"]
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_build_"
            try {
                if ($mode -ieq "asm") {
                    $targetDir = [string]$Context["TargetDir"]
                    $objs = New-Object System.Collections.Generic.List[string]
                    foreach ($sName in @("types.s","pokemon.s","battle_logic.s","video_ui.s","overworld.s","menus_care.s","audio.s","save_main.s")) {
                        $sPath = Join-Path $targetDir $sName
                        $oPath = Join-Path $tmp ($sName + ".o")
                        $res = Invoke-NativeCaptured -Command "gcc" -Arguments @("-c", "-I", $targetDir, $sPath, "-o", $oPath)
                        Assert-Equal -Actual $res.ExitCode -Expected 0 -Message ("Failed assembling $sName`: " + $res.Output)
                        [void]$objs.Add($oPath)
                    }
                    $outExe = Join-Path $tmp "lolomon_asm_buildtest.exe"
                    $linkArgs = @($objs.ToArray()) + @("-lgdi32", "-lmsimg32", "-lwinmm", "-lgdiplus", "-lole32", "-luser32", "-lkernel32", "-lm", "-o", $outExe)
                    $lres = Invoke-NativeCaptured -Command "gcc" -Arguments $linkArgs
                    Assert-Equal -Actual $lres.ExitCode -Expected 0 -Message ("Failed linking lolomon_asm: " + $lres.Output)
                    $pe = Test-Win32Pe32Binary -ExePath $outExe
                    Assert-True -Condition $pe.Valid -Message ("Built EXE invalid PE32: " + ($pe.Errors -join "; "))
                }
                else {
                    $refDir = [string]$Context["RefDir"]
                    $outExe = Join-Path $tmp "pokemon_battle_buildtest.exe"
                    $cFiles = @(
                        (Join-Path $refDir "main.c"),
                        (Join-Path $refDir "pokemon.c"),
                        (Join-Path $refDir "types.c"),
                        (Join-Path $refDir "gui_battle.c")
                    )
                    $cArgs = @("-Wall", "-Wextra", "-std=c99") + $cFiles + @("-lgdi32", "-lmsimg32", "-lwinmm", "-o", $outExe)
                    $res = Invoke-NativeCaptured -Command "gcc" -Arguments $cArgs
                    Assert-Equal -Actual $res.ExitCode -Expected 0 -Message ("Failed building C reference in temp: " + $res.Output)
                    $pe = Test-Win32Pe32Binary -ExePath $outExe
                    Assert-True -Condition $pe.Valid -Message ("Built C-ref EXE invalid PE32: " + ($pe.Errors -join "; "))
                }
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F5-05"; Tier = 1; Feature = "F5"; Name = "Critical asset paths & space-containing subpaths reachable"
        ScriptBlock = {
            param($Context)
            $mode    = [string]$Context["Mode"]
            $baseDir = if ($mode -ieq "cref") { [string]$Context["RefDir"] } else { [string]$Context["TargetDir"] }
            $relPaths = @(
                "assets/ui_bottom_bar.png",
                "assets/fonts/pokemon_pixel.ttf",
                "assets/audio/bgm_battle.mp3",
                "assets/audio/sfx_capture_success.wav",
                "assets/sprites/sprites atualizados/frente_tras_m/player_m_down_1.png"
            )
            foreach ($rel in $relPaths) {
                $full = Join-Path $baseDir ($rel.Replace('/', '\'))
                Assert-True -Condition (Test-Path -LiteralPath $full -PathType Leaf) -Message "Critical asset missing: $full"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F5-06"; Tier = 1; Feature = "F5"; Name = "New-IsolatedGameDir & Remove-IsolatedGameDir isolation contract"
        ScriptBlock = {
            param($Context)
            $mode    = [string]$Context["Mode"]
            $baseDir = if ($mode -ieq "cref") { [string]$Context["RefDir"] } else { [string]$Context["TargetDir"] }
            $expectedExe = if ($mode -ieq "cref") { "pokemon_battle.exe" } else { "lolomon_asm.exe" }

            $iso = New-IsolatedGameDir -SourceDir $baseDir
            try {
                Assert-True -Condition (Test-Path -LiteralPath (Join-Path $iso $expectedExe) -PathType Leaf) -Message "Isolated dir missing $expectedExe"
                Assert-True -Condition (-not (Test-Path -LiteralPath (Join-Path $iso "savegame.bin"))) -Message "Cold isolated dir should not copy savegame.bin"
                $codeFiles = @(Get-ChildItem -LiteralPath $iso -Recurse -File -Force | Where-Object { $_.Extension -in @(".c", ".h", ".s") })
                Assert-Equal -Actual $codeFiles.Count -Expected 0 -Message "Isolated dir must not contain source files"
                $assetCount = @(Get-ChildItem -LiteralPath (Join-Path $iso "assets") -Recurse -File -Force).Count
                Assert-Equal -Actual $assetCount -Expected 279 -Message "Isolated dir asset count"
            }
            finally {
                Remove-IsolatedGameDir -Path $iso
            }
            Assert-True -Condition (-not (Test-Path -LiteralPath $iso)) -Message "Remove-IsolatedGameDir did not remove '$iso'"
        }
    })

    # =========================================================================
    # F18: Binary, Ref Integrity & Save V5 Codec (9 Tier 1 tests)
    # =========================================================================
    [void]$tests.Add(@{
        Id = "T1-F18-01"; Tier = 1; Feature = "F18"; Name = "Executable exists & valid Win32 PE32 (0x014C) header"
        ScriptBlock = {
            param($Context)
            $mode    = [string]$Context["Mode"]
            $exePath = if ($mode -ieq "cref") {
                Join-Path ([string]$Context["RefDir"]) "pokemon_battle.exe"
            } else {
                Join-Path ([string]$Context["TargetDir"]) "lolomon_asm.exe"
            }
            $pe = Test-Win32Pe32Binary -ExePath $exePath
            Assert-True -Condition $pe.Valid -Message ("PE32 validation failed: " + ($pe.Errors -join "; "))
            Assert-Equal -Actual $pe.Machine -Expected 0x014C -Message "Expected x86 0x014C Machine"
            Assert-True -Condition ($pe.SizeBytes -gt 16384) -Message "Executable suspiciously small: $($pe.SizeBytes)"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F18-02"; Tier = 1; Feature = "F18"; Name = "ref_manifest.json schema & deterministic baseline counts (291 = 12 + 279)"
        ScriptBlock = {
            param($Context)
            $manifestPath = Join-Path (Join-Path ([string]$Context["RootTestsDir"]) "fixtures") "ref_manifest.json"
            Assert-True -Condition (Test-Path -LiteralPath $manifestPath -PathType Leaf) -Message "Missing ref_manifest.json"
            $m = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
            Assert-Equal -Actual ([int]$m.schemaVersion) -Expected 1 -Message "schemaVersion"
            Assert-Equal -Actual ([string]$m.algorithm) -Expected "SHA256" -Message "algorithm"
            Assert-Equal -Actual ([int]$m.fileCount) -Expected 291 -Message "fileCount"
            Assert-Equal -Actual ([int]$m.rootFileCount) -Expected 12 -Message "rootFileCount"
            Assert-Equal -Actual ([int]$m.assetsFileCount) -Expected 279 -Message "assetsFileCount"
            Assert-Equal -Actual $m.files.Count -Expected 291 -Message "files array length"

            $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
            foreach ($entry in $m.files) {
                $p = [string]$entry.path
                Assert-True -Condition (-not $p.Contains('\')) -Message "Backslash in manifest path: $p"
                Assert-True -Condition ($seen.Add($p)) -Message "Duplicate path in manifest: $p"
                Assert-True -Condition (([string]$entry.sha256) -cmatch '^[0-9A-F]{64}$') -Message "Invalid uppercase SHA-256 for $p"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F18-03"; Tier = 1; Feature = "F18"; Name = "Test-RefIntegrity confirms zero mutation of Pokemon Fire Red - AOC"
        ScriptBlock = {
            param($Context)
            $manifestPath = Join-Path (Join-Path ([string]$Context["RootTestsDir"]) "fixtures") "ref_manifest.json"
            $res = Test-RefIntegrity -RefDir ([string]$Context["RefDir"]) -ManifestPath $manifestPath
            Assert-True -Condition $res.Valid -Message ("Reference directory mutated: " + ($res.Errors -join "; "))
            Assert-Equal -Actual $res.CheckedCount -Expected 291 -Message "CheckedCount"
            Assert-Equal -Actual $res.Errors.Count -Expected 0 -Message "Errors count"
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F18-04"; Tier = 1; Feature = "F18"; Name = "Reference live savegame.bin V5 binary & codec parity (4,856 B, AOCP, v5)"
        ScriptBlock = {
            param($Context)
            $refDir  = [string]$Context["RefDir"]
            $savePath = Join-Path $refDir "savegame.bin"
            $bytes = [System.IO.File]::ReadAllBytes($savePath)
            Assert-Equal -Actual $bytes.Length -Expected 4856 -Message "savegame.bin byte size"
            Assert-Equal -Actual ([System.Text.Encoding]::ASCII.GetString($bytes, 0, 4)) -Expected "AOCP" -Message "savegame.bin magic"
            Assert-Equal -Actual ([BitConverter]::ToInt32($bytes, 4)) -Expected 5 -Message "savegame.bin version"

            $manifestPath = Join-Path (Join-Path ([string]$Context["RootTestsDir"]) "fixtures") "ref_manifest.json"
            $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
            $entry = $manifest.files | Where-Object { $_.path -eq "savegame.bin" }
            $actHash = (Get-FileHash -LiteralPath $savePath -Algorithm SHA256).Hash.ToUpperInvariant()
            Assert-Equal -Actual $actHash -Expected ([string]$entry.sha256).ToUpperInvariant() -Message "savegame.bin SHA-256"

            $parsed = Read-SaveV5File -Path $savePath
            Assert-Equal -Actual $parsed.Magic -Expected "AOCP" -Message "Parsed Magic"
            Assert-Equal -Actual $parsed.Version -Expected 5 -Message "Parsed Version"
            Assert-Equal -Actual ([uint32]$parsed.PlayTimeSeconds) -Expected ([uint32]922) -Message "Parsed PlayTimeSeconds"
            Assert-Equal -Actual $parsed.CurrentMap -Expected 3 -Message "Parsed CurrentMap"
            Assert-Equal -Actual $parsed.PlayerState.TeamCount -Expected 6 -Message "Parsed TeamCount"
            Assert-Equal -Actual $parsed.PlayerState.ActiveIdx -Expected 5 -Message "Parsed ActiveIdx"
            Assert-Equal -Actual $parsed.PlayerState.Team[5].Name -Expected "Giralolo" -Message "Parsed Team[5].Name"
            Assert-Equal -Actual $parsed.PlayerState.Team[5].Level -Expected 13 -Message "Parsed Team[5].Level"
            Assert-Equal -Actual $parsed.HasEarthBadge -Expected 1 -Message "Parsed HasEarthBadge"
            Assert-Equal -Actual $parsed.GiraloloDone -Expected 1 -Message "Parsed GiraloloDone"
            Assert-Equal -Actual $parsed.PlayerGender -Expected 1 -Message "Parsed PlayerGender"
            for ($ci = 0; $ci -lt 6; $ci++) {
                Assert-Equal -Actual $parsed.CareStats[$ci].Hunger -Expected 87 -Message "CareStats[$ci].Hunger"
                Assert-Equal -Actual $parsed.CareStats[$ci].Hygiene -Expected 88 -Message "CareStats[$ci].Hygiene"
                Assert-Equal -Actual $parsed.CareStats[$ci].Affection -Expected 89 -Message "CareStats[$ci].Affection"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F18-05"; Tier = 1; Feature = "F18"; Name = "Executable DLL import allowlist (standard Win32/CRT only)"
        ScriptBlock = {
            param($Context)
            $mode    = [string]$Context["Mode"]
            $exePath = if ($mode -ieq "cref") {
                Join-Path ([string]$Context["RefDir"]) "pokemon_battle.exe"
            } else {
                Join-Path ([string]$Context["TargetDir"]) "lolomon_asm.exe"
            }
            $objRes = Invoke-NativeCaptured -Command "objdump" -Arguments @("-p", $exePath)
            Assert-Equal -Actual $objRes.ExitCode -Expected 0 -Message ("objdump -p failed on $exePath`: " + $objRes.Output)
            $lines = $objRes.Lines

            $dlls = New-Object System.Collections.Generic.List[string]
            foreach ($line in $lines) {
                if ($line -match '^\s*DLL Name:\s*(.+?)\s*$') {
                    [void]$dlls.Add($Matches[1].ToLowerInvariant())
                }
            }
            Assert-True -Condition ($dlls.Count -gt 0) -Message "No DLL imports found by objdump -p"
            $allowed = @("kernel32.dll", "user32.dll", "gdi32.dll", "msimg32.dll", "winmm.dll", "gdiplus.dll", "ole32.dll", "msvcrt.dll")
            foreach ($dll in $dlls) {
                Assert-True -Condition ($allowed -contains $dll) -Message "Disallowed third-party DLL import: $dll"
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F18-06"; Tier = 1; Feature = "F18"; Name = "Default V5 state serializes to exact 4,856 bytes with valid header and defaults"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_v5_"
            try {
                $path = Join-Path $tmp "savegame.bin"
                $state = New-SaveV5State
                Write-SaveV5File -Path $path -State $state
                $fi = Get-Item -LiteralPath $path
                Assert-Equal -Actual ([long]$fi.Length) -Expected ([long]4856) -Message "Serialized byte length"

                $rt = Read-SaveV5File -Path $path
                Assert-Equal -Actual $rt.Magic -Expected "AOCP" -Message "Magic"
                Assert-Equal -Actual $rt.Version -Expected 5 -Message "Version"
                Assert-Equal -Actual $rt.PlayerState.Credits -Expected 500 -Message "Credits"
                Assert-Equal -Actual $rt.PlayerState.TeamCount -Expected 1 -Message "TeamCount"
                Assert-Equal -Actual $rt.PlayerState.Team[0].Name -Expected "Bearso" -Message "Team[0].Name"
                Assert-Equal -Actual $rt.PlayerState.Bag[0].Count -Expected 5 -Message "Bag[0].Count"
                Assert-Equal -Actual $rt.PlayerState.Bag[1].Count -Expected 2 -Message "Bag[1].Count"
                Assert-Equal -Actual $rt.PlayerState.Bag[2].Count -Expected 0 -Message "Bag[2].Count"
                for ($ci = 0; $ci -lt 6; $ci++) {
                    Assert-Equal -Actual $rt.CareStats[$ci].Hunger -Expected 65 -Message "Care[$ci].Hunger"
                    Assert-Equal -Actual $rt.CareStats[$ci].Hygiene -Expected 65 -Message "Care[$ci].Hygiene"
                    Assert-Equal -Actual $rt.CareStats[$ci].Affection -Expected 65 -Message "Care[$ci].Affection"
                }
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F18-07"; Tier = 1; Feature = "F18"; Name = "Full 6-slot team & PlayerState round-trip parity"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_v5_"
            try {
                $path = Join-Path $tmp "savegame.bin"
                $st = New-SaveV5State
                $st.PlayTimeSeconds = [uint32]12345
                $st.CurrentMap = 4
                $st.PlayerTx = 8
                $st.PlayerTy = 12
                $st.PlayerDir = 2
                $st.PlayerGender = 1
                $st.PlayerState.TeamCount = 6
                $st.PlayerState.ActiveIdx = 2
                $st.PlayerState.Credits = 2750

                $specs = @(@(1,7), @(3,8), @(4,6), @(6,13), @(7,9), @(8,10))
                for ($i = 0; $i -lt 6; $i++) {
                    $p = New-SpeciesPokemon -Id $specs[$i][0] -Level $specs[$i][1]
                    $p.CurrentHp = [Math]::Max(1, $p.MaxHp - ($i + 3))
                    $p.CurrentExp = $i * 7 + 3
                    $p.Moves[0].CurrentPp = [Math]::Max(0, $p.Moves[0].MaxPp - ($i + 1))
                    $st.PlayerState.Team[$i] = $p
                }
                $st.PlayerState.Bag[0].Count = 9
                $st.PlayerState.Bag[1].Count = 4
                $st.PlayerState.Bag[2].Count = 3

                Write-SaveV5File -Path $path -State $st
                $rt = Read-SaveV5File -Path $path

                Assert-Equal -Actual $rt.PlayTimeSeconds -Expected ([uint32]12345) -Message "PlayTimeSeconds"
                Assert-Equal -Actual $rt.CurrentMap -Expected 4 -Message "CurrentMap"
                Assert-Equal -Actual $rt.PlayerTx -Expected 8 -Message "PlayerTx"
                Assert-Equal -Actual $rt.PlayerTy -Expected 12 -Message "PlayerTy"
                Assert-Equal -Actual $rt.PlayerDir -Expected 2 -Message "PlayerDir"
                Assert-Equal -Actual $rt.PlayerGender -Expected 1 -Message "PlayerGender"
                Assert-Equal -Actual $rt.PlayerState.TeamCount -Expected 6 -Message "TeamCount"
                Assert-Equal -Actual $rt.PlayerState.ActiveIdx -Expected 2 -Message "ActiveIdx"
                Assert-Equal -Actual $rt.PlayerState.Credits -Expected 2750 -Message "Credits"

                for ($i = 0; $i -lt 6; $i++) {
                    $ep = $st.PlayerState.Team[$i]
                    $ap = $rt.PlayerState.Team[$i]
                    Assert-Equal -Actual $ap.Id -Expected $ep.Id -Message "Team[$i].Id"
                    Assert-Equal -Actual $ap.Name -Expected $ep.Name -Message "Team[$i].Name"
                    Assert-Equal -Actual $ap.Gender -Expected $ep.Gender -Message "Team[$i].Gender"
                    Assert-Equal -Actual $ap.Level -Expected $ep.Level -Message "Team[$i].Level"
                    Assert-Equal -Actual $ap.CurrentHp -Expected $ep.CurrentHp -Message "Team[$i].CurrentHp"
                    Assert-Equal -Actual $ap.CurrentExp -Expected $ep.CurrentExp -Message "Team[$i].CurrentExp"
                    for ($m = 0; $m -lt 4; $m++) {
                        Assert-Equal -Actual $ap.Moves[$m].Id -Expected $ep.Moves[$m].Id -Message "Team[$i].Moves[$m].Id"
                        Assert-Equal -Actual $ap.Moves[$m].Name -Expected $ep.Moves[$m].Name -Message "Team[$i].Moves[$m].Name"
                        Assert-Equal -Actual $ap.Moves[$m].CurrentPp -Expected $ep.Moves[$m].CurrentPp -Message "Team[$i].Moves[$m].CurrentPp"
                        Assert-Equal -Actual $ap.Moves[$m].Description -Expected $ep.Moves[$m].Description -Message "Team[$i].Moves[$m].Description"
                    }
                }
                for ($b = 0; $b -lt 3; $b++) {
                    Assert-Equal -Actual $rt.PlayerState.Bag[$b].Count -Expected $st.PlayerState.Bag[$b].Count -Message "Bag[$b].Count"
                }
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F18-08"; Tier = 1; Feature = "F18"; Name = "New-SpeciesPokemon stat scaling & move tables for all 11 species"
        ScriptBlock = {
            param($Context)
            foreach ($sp in $script:SPECIES_TABLE) {
                $levels = if ($sp.Id -eq 6) { @(5, 7, 12, 13) } else { @(5, 7, 12) }
                foreach ($lvl in $levels) {
                    $p = New-SpeciesPokemon -Id $sp.Id -Level $lvl
                    $extra = $lvl - 5
                    Assert-Equal -Actual $p.Name -Expected $sp.Name -Message "Name id=$($sp.Id)"
                    Assert-Equal -Actual $p.Type1 -Expected $sp.Type1 -Message "Type1 id=$($sp.Id)"
                    Assert-Equal -Actual $p.Type2 -Expected $sp.Type2 -Message "Type2 id=$($sp.Id)"
                    Assert-Equal -Actual $p.Gender -Expected $sp.Gender -Message "Gender id=$($sp.Id)"
                    Assert-Equal -Actual $p.MaxHp -Expected ($sp.Hp + ($extra * 4)) -Message "MaxHp id=$($sp.Id) lvl=$lvl"
                    Assert-Equal -Actual $p.Attack -Expected ($sp.Atq + $extra) -Message "Attack id=$($sp.Id) lvl=$lvl"
                    Assert-Equal -Actual $p.Defense -Expected ($sp.Def + $extra) -Message "Defense id=$($sp.Id) lvl=$lvl"
                    Assert-Equal -Actual $p.Agility -Expected ($sp.Agi + $extra) -Message "Agility id=$($sp.Id) lvl=$lvl"
                    Assert-Equal -Actual $p.MaxExp -Expected ($lvl * 10) -Message "MaxExp id=$($sp.Id) lvl=$lvl"
                    Assert-Equal -Actual $p.SpriteId -Expected $sp.Id -Message "SpriteId id=$($sp.Id)"
                    Assert-Equal -Actual @($p.Moves[0].Id, $p.Moves[1].Id, $p.Moves[2].Id, $p.Moves[3].Id) `
                        -Expected @($sp.Moves[0], $sp.Moves[1], $sp.Moves[2], 13) -Message "Move IDs id=$($sp.Id)"
                }
            }
        }
    })

    [void]$tests.Add(@{
        Id = "T1-F18-09"; Tier = 1; Feature = "F18"; Name = "CareStats[6] & campaign flags independent round-trip"
        ScriptBlock = {
            param($Context)
            $tmp = New-CoreTempDir -Context $Context -Prefix "lolomon_e2e_v5_"
            try {
                $path = Join-Path $tmp "savegame.bin"
                $flagNames = @("FixedBosqueDone", "GymTrainer1Done", "GymTrainer2Done", "GymLeaderDefeated", "HasEarthBadge", "GiraloloDone")
                foreach ($activeFlag in $flagNames) {
                    $st = New-SaveV5State
                    foreach ($f in $flagNames) {
                        $st[$f] = if ($f -eq $activeFlag) { 1 } else { 0 }
                    }
                    for ($ci = 0; $ci -lt 6; $ci++) {
                        $st.CareStats[$ci] = @{
                            Hunger    = 10 + ($ci * 11)
                            Hygiene   = 20 + ($ci * 9)
                            Affection = 30 + ($ci * 7)
                        }
                    }
                    Write-SaveV5File -Path $path -State $st
                    $rt = Read-SaveV5File -Path $path
                    foreach ($f in $flagNames) {
                        $expVal = if ($f -eq $activeFlag) { 1 } else { 0 }
                        Assert-Equal -Actual $rt[$f] -Expected $expVal -Message "Flag isolation mismatch for $f (active=$activeFlag)"
                    }
                    for ($ci = 0; $ci -lt 6; $ci++) {
                        Assert-Equal -Actual $rt.CareStats[$ci].Hunger -Expected (10 + ($ci * 11)) -Message "CareStats[$ci].Hunger"
                        Assert-Equal -Actual $rt.CareStats[$ci].Hygiene -Expected (20 + ($ci * 9)) -Message "CareStats[$ci].Hygiene"
                        Assert-Equal -Actual $rt.CareStats[$ci].Affection -Expected (30 + ($ci * 7)) -Message "CareStats[$ci].Affection"
                    }
                }
            }
            finally {
                Remove-IsolatedGameDir -Path $tmp
            }
        }
    })

    return $tests.ToArray()
}
