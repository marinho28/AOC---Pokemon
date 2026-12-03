# Runtime E2E Helpers & Standalone Fallbacks for Milestone E2E-M2
# PowerShell 5.1 Desktop compatible. Defers cleanly to lib/common.ps1 & lib/save_v5.ps1 if already loaded.

Set-StrictMode -Version Latest

$script:E2EM2_ROOT_TESTS_DIR = Split-Path -Parent (Split-Path -Parent $PSCommandPath)

if (-not (Get-Command New-TestResult -ErrorAction SilentlyContinue)) {
    function New-TestResult {
        param(
            [Parameter(Mandatory=$true)][string]$Id,
            [Parameter(Mandatory=$true)][int]$Tier,
            [Parameter(Mandatory=$true)][string]$Feature,
            [Parameter(Mandatory=$true)][string]$Name,
            [Parameter(Mandatory=$true)][bool]$Passed,
            [Parameter(Mandatory=$false)][AllowEmptyString()][AllowNull()][string]$Message = "",
            [Parameter(Mandatory=$false)][double]$DurationMs = 0.0
        )
        if ($null -eq $Message) { $Message = "" }
        return [PSCustomObject]@{
            Id         = $Id
            Tier       = $Tier
            Feature    = $Feature
            Name       = $Name
            Passed     = $Passed
            Message    = $Message
            DurationMs = [math]::Round($DurationMs, 2)
        }
    }
}

if (-not (Get-Command Assert-True -ErrorAction SilentlyContinue)) {
    function Assert-True {
        param(
            [Parameter(Mandatory=$true)][AllowNull()][bool]$Condition,
            [Parameter(Mandatory=$false)][AllowEmptyString()][AllowNull()][string]$Message = "Expected condition to be True."
        )
        if (-not $Condition) {
            if ([string]::IsNullOrEmpty($Message)) { $Message = "Expected condition to be True." }
            throw [System.Exception]::new("ASSERT_TRUE_FAILED: $Message")
        }
    }
}

if (-not (Get-Command Assert-Equal -ErrorAction SilentlyContinue)) {
    function Assert-Equal {
        param(
            [Parameter(Mandatory=$true)][AllowNull()][object]$Actual,
            [Parameter(Mandatory=$true)][AllowNull()][object]$Expected,
            [Parameter(Mandatory=$false)][AllowEmptyString()][AllowNull()][string]$Message = "Values are not equal.",
            [Parameter(Mandatory=$false)][switch]$CaseInsensitive
        )
        $eq = $false
        if ($null -eq $Actual -and $null -eq $Expected) {
            $eq = $true
        }
        elseif ($null -ne $Actual -and $null -ne $Expected) {
            if (($Actual -is [string]) -and ($Expected -is [string])) {
                $eq = if ($CaseInsensitive) { $Actual -ieq $Expected } else { $Actual -ceq $Expected }
            }
            else {
                $eq = ($Actual -eq $Expected)
            }
        }
        if (-not $eq) {
            if ([string]::IsNullOrEmpty($Message)) { $Message = "Values are not equal." }
            throw [System.Exception]::new("ASSERT_EQUAL_FAILED: $Message (Expected: '$Expected', Actual: '$Actual')")
        }
    }
}

if (-not (Get-Command Invoke-TestSuite -ErrorAction SilentlyContinue)) {
    function Invoke-TestSuite {
        param(
            [Parameter(Mandatory=$true)][object[]]$Tests,
            [Parameter(Mandatory=$true)][hashtable]$Context,
            [Parameter(Mandatory=$false)][string]$TierFilter = "all",
            [Parameter(Mandatory=$false)][string]$FeatureFilter = "all",
            [Parameter(Mandatory=$false)][switch]$StopOnFail,
            [Parameter(Mandatory=$false)][switch]$Quiet
        )
        $suiteSw = [System.Diagnostics.Stopwatch]::StartNew()
        $filtered = New-Object System.Collections.ArrayList
        foreach ($t in $Tests) {
            if ($null -eq $t) { continue }
            if ($TierFilter -ine "all" -and [int]$t.Tier -ne [int]$TierFilter) { continue }
            if ($FeatureFilter -ine "all" -and $t.Feature -ine $FeatureFilter) { continue }
            [void]$filtered.Add($t)
        }
        $results = New-Object System.Collections.ArrayList
        $passed = 0
        $failed = 0
        foreach ($t in $filtered) {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            $ok = $false
            $msg = ""
            try {
                $sb = if ($null -ne $t.ScriptBlock) { $t.ScriptBlock } else { $t.Run }
                & $sb $Context | Out-Null
                $ok = $true
                $msg = "OK"
            }
            catch {
                $ok = $false
                $msg = $_.Exception.Message
            }
            finally {
                $sw.Stop()
            }
            $res = New-TestResult -Id $t.Id -Tier ([int]$t.Tier) -Feature $t.Feature -Name $t.Name -Passed $ok -Message $msg -DurationMs $sw.Elapsed.TotalMilliseconds
            [void]$results.Add($res)
            if ($ok) {
                $passed++
                if (-not $Quiet) { Write-Host ("[PASS] T{0} {1} {2} - {3} ({4:N1} ms)" -f $res.Tier, $res.Feature, $res.Id, $res.Name, $res.DurationMs) }
            }
            else {
                $failed++
                if (-not $Quiet) { Write-Host ("[FAIL] T{0} {1} {2} - {3} :: {4} ({5:N1} ms)" -f $res.Tier, $res.Feature, $res.Id, $res.Name, $res.Message, $res.DurationMs) }
                if ($StopOnFail) { break }
            }
        }
        $suiteSw.Stop()
        return [PSCustomObject]@{
            Mode       = [string]$Context.Mode
            Total      = $filtered.Count
            Executed   = $results.Count
            Passed     = $passed
            Failed     = $failed
            DurationMs = [math]::Round($suiteSw.Elapsed.TotalMilliseconds, 2)
            Results    = $results.ToArray()
        }
    }
}

if (-not (Get-Command New-IsolatedGameDir -ErrorAction SilentlyContinue)) {
    function New-IsolatedGameDir {
        param(
            [Parameter(Mandatory=$true)][string]$SourceDir,
            [Parameter(Mandatory=$false)][string]$ExeName = "",
            [Parameter(Mandatory=$false)][switch]$IncludeSave
        )
        $resolvedSource = (Resolve-Path -LiteralPath $SourceDir).Path
        $chosenExe = $ExeName
        if ([string]::IsNullOrWhiteSpace($chosenExe)) {
            if (Test-Path -LiteralPath (Join-Path $resolvedSource "lolomon_asm.exe") -PathType Leaf) {
                $chosenExe = "lolomon_asm.exe"
            }
            elseif (Test-Path -LiteralPath (Join-Path $resolvedSource "pokemon_battle.exe") -PathType Leaf) {
                $chosenExe = "pokemon_battle.exe"
            }
            else {
                throw [System.IO.FileNotFoundException]::new("Executable not found in '$resolvedSource'.")
            }
        }
        $srcExe = Join-Path $resolvedSource $chosenExe
        $srcAssets = Join-Path $resolvedSource "assets"
        if (-not (Test-Path -LiteralPath $srcExe -PathType Leaf)) {
            throw [System.IO.FileNotFoundException]::new("Executable not found: '$srcExe'")
        }
        if (-not (Test-Path -LiteralPath $srcAssets -PathType Container)) {
            throw [System.IO.DirectoryNotFoundException]::new("Assets folder not found: '$srcAssets'")
        }

        $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("lolomon_e2e_" + [Guid]::NewGuid().ToString("N").Substring(0, 12))
        [void][System.IO.Directory]::CreateDirectory($tempDir)
        Copy-Item -LiteralPath $srcExe -Destination (Join-Path $tempDir $chosenExe) -Force | Out-Null
        Copy-Item -LiteralPath $srcAssets -Destination (Join-Path $tempDir "assets") -Recurse -Force | Out-Null
        if ($IncludeSave) {
            $srcSave = Join-Path $resolvedSource "savegame.bin"
            if (Test-Path -LiteralPath $srcSave -PathType Leaf) {
                Copy-Item -LiteralPath $srcSave -Destination (Join-Path $tempDir "savegame.bin") -Force | Out-Null
            }
        }
        return [string]$tempDir
    }
}

if (-not (Get-Command Remove-IsolatedGameDir -ErrorAction SilentlyContinue)) {
    function Remove-IsolatedGameDir {
        param([Parameter(Mandatory=$true)][AllowEmptyString()][AllowNull()][string]$Path)
        if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) { return }
        $fullPath = [System.IO.Path]::GetFullPath($Path).TrimEnd('\')
        $tempBase = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath()).TrimEnd('\') + '\'
        $leaf = [System.IO.Path]::GetFileName($fullPath)
        if (-not ($fullPath.StartsWith($tempBase, [System.StringComparison]::OrdinalIgnoreCase) -and ($leaf -match '^lolomon_e2e_[A-Za-z0-9_-]+$'))) {
            throw [System.UnauthorizedAccessException]::new("Refusing to delete non-isolated path: '$Path'")
        }
        for ($i = 0; $i -lt 3; $i++) {
            try {
                if (Test-Path -LiteralPath $fullPath) {
                    Remove-Item -LiteralPath $fullPath -Recurse -Force -ErrorAction Stop | Out-Null
                }
                return
            }
            catch {
                if ($i -eq 2) { throw }
                Start-Sleep -Milliseconds 100
            }
        }
    }
}

if (-not (Get-Command New-SpeciesPokemon -ErrorAction SilentlyContinue)) {
    $script:E2EM2_FALLBACK_MOVES = @(
        @{ Id = 1;  Name = "Investida";         Type = 1; Power = 6; MaxPp = 15;  InfinitePp = 0; LearnLevel = 5; Effect = 0; Description = "O atacante se joga com forca contra o alvo." }
        @{ Id = 2;  Name = "Arranhar";          Type = 1; Power = 4; MaxPp = 25;  InfinitePp = 0; LearnLevel = 5; Effect = 0; Description = "Golpe rapido e fraco com as garras." }
        @{ Id = 3;  Name = "Folha Cortante";    Type = 2; Power = 7; MaxPp = 8;   InfinitePp = 0; LearnLevel = 7; Effect = 0; Description = "Lanca folhas afiadas como laminas contra o alvo." }
        @{ Id = 4;  Name = "Chicotada";         Type = 2; Power = 5; MaxPp = 20;  InfinitePp = 0; LearnLevel = 5; Effect = 0; Description = "Acoita o alvo com cipos ou folhas." }
        @{ Id = 5;  Name = "Churrascada";       Type = 3; Power = 7; MaxPp = 8;   InfinitePp = 0; LearnLevel = 7; Effect = 0; Description = "Uma labareda intensa que queima o alvo." }
        @{ Id = 6;  Name = "Brasa";             Type = 3; Power = 5; MaxPp = 20;  InfinitePp = 0; LearnLevel = 5; Effect = 0; Description = "Cospe pequenas brasas contra o alvo." }
        @{ Id = 7;  Name = "Nado Letal";        Type = 4; Power = 7; MaxPp = 8;   InfinitePp = 0; LearnLevel = 7; Effect = 0; Description = "Investe em alta velocidade com o corpo envolto em agua." }
        @{ Id = 8;  Name = "Jato-Aquatico";     Type = 4; Power = 5; MaxPp = 20;  InfinitePp = 0; LearnLevel = 5; Effect = 0; Description = "Dispara um jato de agua em direcao ao alvo." }
        @{ Id = 9;  Name = "Treme Terra";       Type = 5; Power = 7; MaxPp = 8;   InfinitePp = 0; LearnLevel = 7; Effect = 0; Description = "Faz o chao tremer e atinge o alvo com a forca do impacto." }
        @{ Id = 10; Name = "Escavacao Sismica"; Type = 5; Power = 5; MaxPp = 20;  InfinitePp = 0; LearnLevel = 5; Effect = 0; Description = "Cava rapido e surge de baixo do alvo." }
        @{ Id = 11; Name = "Maratona";          Type = 1; Power = 0; MaxPp = 10;  InfinitePp = 0; LearnLevel = 5; Effect = 1; Description = "Aquece o corpo e aumenta a propria agilidade." }
        @{ Id = 12; Name = "Espreguicar";       Type = 1; Power = 0; MaxPp = 10;  InfinitePp = 0; LearnLevel = 5; Effect = 2; Description = "Contagia o alvo com moleza e reduz a agilidade dele." }
        @{ Id = 13; Name = "Esforco";           Type = 1; Power = 3; MaxPp = 999; InfinitePp = 1; LearnLevel = 1; Effect = 0; Description = "4o ataque padrao com PP infinito e dano baixo (Poder 3)." }
        @{ Id = 14; Name = "Gira-Gira";         Type = 7; Power = 7; MaxPp = 12;  InfinitePp = 0; LearnLevel = 5; Effect = 0; Description = "Gira o cajado mistico liberando energia lendaria contra o oponente." }
        @{ Id = 15; Name = "Choque do Trovao";  Type = 6; Power = 5; MaxPp = 20;  InfinitePp = 0; LearnLevel = 5; Effect = 0; Description = "Dispara uma rajada eletrica crepitante contra o alvo." }
        @{ Id = 16; Name = "Raio Eletrico";     Type = 6; Power = 7; MaxPp = 8;   InfinitePp = 0; LearnLevel = 7; Effect = 0; Description = "Uma poderosa descarga de alta voltagem eletrica." }
    )
    $script:E2EM2_FALLBACK_SPECIES = @(
        @{ Id = 1;  Name = "Bearso";     Type1 = 2; Type2 = 0; Gender = "M"; Hp = 40; Atq = 8;  Def = 9;  Agi = 6;  Moves = @(2, 4, 3) }
        @{ Id = 2;  Name = "Lavitite";   Type1 = 3; Type2 = 0; Gender = "M"; Hp = 35; Atq = 11; Def = 8;  Agi = 7;  Moves = @(1, 6, 5) }
        @{ Id = 3;  Name = "Tubarina";   Type1 = 4; Type2 = 0; Gender = "F"; Hp = 37; Atq = 10; Def = 8;  Agi = 7;  Moves = @(1, 8, 7) }
        @{ Id = 4;  Name = "Rabito";     Type1 = 1; Type2 = 5; Gender = "M"; Hp = 30; Atq = 7;  Def = 6;  Agi = 9;  Moves = @(2, 12, 10) }
        @{ Id = 5;  Name = "Trincaco";   Type1 = 1; Type2 = 0; Gender = "M"; Hp = 38; Atq = 6;  Def = 8;  Agi = 4;  Moves = @(2, 11, 1) }
        @{ Id = 6;  Name = "Giralolo";   Type1 = 7; Type2 = 0; Gender = "M"; Hp = 50; Atq = 12; Def = 9;  Agi = 12; Moves = @(14, 11, 2) }
        @{ Id = 7;  Name = "Rosaldo";    Type1 = 1; Type2 = 2; Gender = "M"; Hp = 40; Atq = 9;  Def = 8;  Agi = 5;  Moves = @(4, 12, 1) }
        @{ Id = 8;  Name = "Nimbus";     Type1 = 6; Type2 = 4; Gender = "M"; Hp = 36; Atq = 10; Def = 7;  Agi = 8;  Moves = @(8, 15, 11) }
        @{ Id = 9;  Name = "Rocky";      Type1 = 5; Type2 = 0; Gender = "M"; Hp = 40; Atq = 9;  Def = 9;  Agi = 4;  Moves = @(2, 12, 10) }
        @{ Id = 10; Name = "Richterino"; Type1 = 5; Type2 = 0; Gender = "M"; Hp = 46; Atq = 10; Def = 10; Agi = 5;  Moves = @(1, 10, 9) }
        @{ Id = 11; Name = "Sparkie";    Type1 = 6; Type2 = 0; Gender = "M"; Hp = 36; Atq = 10; Def = 7;  Agi = 9;  Moves = @(1, 15, 16) }
    )

    function New-SpeciesPokemon {
        param([Parameter(Mandatory=$true)][int]$Id, [Parameter(Mandatory=$true)][int]$Level)
        $idx = if ($Id -ge 1 -and $Id -le 11) { $Id - 1 } else { 10 }
        $spec = $script:E2EM2_FALLBACK_SPECIES[$idx]
        $cap = if ($spec.Id -eq 6) { 13 } else { 12 }
        $lvl = [Math]::Max(5, [Math]::Min($cap, $Level))
        $extra = $lvl - 5
        $moves = @()
        foreach ($mid in @($spec.Moves[0], $spec.Moves[1], $spec.Moves[2], 13)) {
            $m = $script:E2EM2_FALLBACK_MOVES[$mid - 1]
            $moves += @{
                Id = [int]$m.Id; Name = [string]$m.Name; Type = [int]$m.Type; Power = [int]$m.Power
                CurrentPp = [int]$m.MaxPp; MaxPp = [int]$m.MaxPp; InfinitePp = [int]$m.InfinitePp
                LearnLevel = [int]$m.LearnLevel; Effect = [int]$m.Effect; Description = [string]$m.Description
            }
        }
        $hp = [int]$spec.Hp + ($extra * 4)
        return @{
            Id = [int]$spec.Id; Name = [string]$spec.Name; Type1 = [int]$spec.Type1; Type2 = [int]$spec.Type2
            Level = $lvl; Gender = [string]$spec.Gender; MaxHp = $hp; CurrentHp = $hp
            Attack = ([int]$spec.Atq + $extra); Defense = ([int]$spec.Def + $extra)
            Agility = ([int]$spec.Agi + $extra); BattleAgility = ([int]$spec.Agi + $extra)
            CurrentExp = 0; MaxExp = ($lvl * 10); Moves = $moves; NumMoves = 4; SpriteId = [int]$spec.Id
        }
    }
}

if (-not (Get-Command New-SaveV5State -ErrorAction SilentlyContinue)) {
    function New-SaveV5State {
        $emptyMove = { @{ Id=0; Name=""; Type=0; Power=0; CurrentPp=0; MaxPp=0; InfinitePp=0; LearnLevel=0; Effect=0; Description="" } }
        $emptyMon = {
            @{
                Id=0; Name=""; Type1=0; Type2=0; Level=0; Gender=""; MaxHp=0; CurrentHp=0
                Attack=0; Defense=0; Agility=0; BattleAgility=0; CurrentExp=0; MaxExp=0
                Moves=@((& $emptyMove),(& $emptyMove),(& $emptyMove),(& $emptyMove)); NumMoves=0; SpriteId=0
            }
        }
        return @{
            Magic = "AOCP"; Version = 5; PlayTimeSeconds = [uint32]0
            CurrentMap = 0; PlayerTx = 15; PlayerTy = 10; PlayerDir = 0
            FixedBosqueDone = 0; GymTrainer1Done = 0; GymTrainer2Done = 0; GymLeaderDefeated = 0; HasEarthBadge = 0
            PlayerState = @{
                Team = @((New-SpeciesPokemon -Id 1 -Level 5), (& $emptyMon), (& $emptyMon), (& $emptyMon), (& $emptyMon), (& $emptyMon))
                TeamCount = 1; ActiveIdx = 0; Credits = 500
                Bag = @(
                    @{ Type=0; Name="Capsula AOC"; Description="Captura selvagem se HP*4 < HP_max"; Count=5; Price=30 },
                    @{ Type=1; Name="Pocao";       Description="Cura 40% do HP maximo";            Count=2; Price=50 },
                    @{ Type=2; Name="Revive";      Description="Revive com metade do HP";          Count=0; Price=150 }
                )
            }
            PlayerGender = 0; GiraloloDone = 0
            CareStats = @(
                @{ Hunger=65; Hygiene=65; Affection=65 }, @{ Hunger=65; Hygiene=65; Affection=65 },
                @{ Hunger=65; Hygiene=65; Affection=65 }, @{ Hunger=65; Hygiene=65; Affection=65 },
                @{ Hunger=65; Hygiene=65; Affection=65 }, @{ Hunger=65; Hygiene=65; Affection=65 }
            )
        }
    }
}

if (-not (Get-Command Write-SaveV5File -ErrorAction SilentlyContinue)) {
    function Write-SaveV5File {
        param([Parameter(Mandatory=$true)][string]$Path, [Parameter(Mandatory=$true)][hashtable]$State)
        $buf = New-Object byte[] 4856
        $w32 = { param([int]$off, [int]$val) [Array]::Copy([BitConverter]::GetBytes([int]$val), 0, $buf, $off, 4) }
        $wstr = {
            param([int]$off, [int]$sz, [string]$txt)
            [Array]::Clear($buf, $off, $sz)
            if (-not [string]::IsNullOrEmpty($txt)) {
                $r = [System.Text.Encoding]::UTF8.GetBytes($txt)
                $n = [Math]::Min($r.Length, $sz - 1)
                if ($n -gt 0) { [Array]::Copy($r, 0, $buf, $off, $n) }
            }
        }
        $mb = [System.Text.Encoding]::ASCII.GetBytes([string]$State.Magic)
        [Array]::Copy($mb, 0, $buf, 0, [Math]::Min(4, $mb.Length))
        & $w32 4 ([int]$State.Version)
        [Array]::Copy([BitConverter]::GetBytes([uint32]$State.PlayTimeSeconds), 0, $buf, 8, 4)
        & $w32 12 ([int]$State.CurrentMap); & $w32 16 ([int]$State.PlayerTx); & $w32 20 ([int]$State.PlayerTy); & $w32 24 ([int]$State.PlayerDir)
        & $w32 28 ([int]$State.FixedBosqueDone); & $w32 32 ([int]$State.GymTrainer1Done); & $w32 36 ([int]$State.GymTrainer2Done)
        & $w32 40 ([int]$State.GymLeaderDefeated); & $w32 44 ([int]$State.HasEarthBadge)
        $ps = $State.PlayerState
        for ($i = 0; $i -lt 6; $i++) {
            if ($i -ge $ps.Team.Count) { continue }
            $p = $ps.Team[$i]; $po = 48 + ($i * 732)
            & $w32 $po ([int]$p.Id); & $wstr ($po + 4) 32 ([string]$p.Name)
            & $w32 ($po + 36) ([int]$p.Type1); & $w32 ($po + 40) ([int]$p.Type2); & $w32 ($po + 44) ([int]$p.Level)
            if (-not [string]::IsNullOrEmpty([string]$p.Gender)) { $buf[$po + 48] = [byte][char]([string]$p.Gender)[0] }
            & $w32 ($po + 52) ([int]$p.MaxHp); & $w32 ($po + 56) ([int]$p.CurrentHp)
            & $w32 ($po + 60) ([int]$p.Attack); & $w32 ($po + 64) ([int]$p.Defense)
            & $w32 ($po + 68) ([int]$p.Agility); & $w32 ($po + 72) ([int]$p.BattleAgility)
            & $w32 ($po + 76) ([int]$p.CurrentExp); & $w32 ($po + 80) ([int]$p.MaxExp)
            for ($m = 0; $m -lt 4; $m++) {
                if ($m -ge $p.Moves.Count) { continue }
                $mv = $p.Moves[$m]; $mo = $po + 84 + ($m * 160)
                & $w32 $mo ([int]$mv.Id); & $wstr ($mo + 4) 32 ([string]$mv.Name)
                & $w32 ($mo + 36) ([int]$mv.Type); & $w32 ($mo + 40) ([int]$mv.Power)
                & $w32 ($mo + 44) ([int]$mv.CurrentPp); & $w32 ($mo + 48) ([int]$mv.MaxPp)
                & $w32 ($mo + 52) ([int]$mv.InfinitePp); & $w32 ($mo + 56) ([int]$mv.LearnLevel)
                & $w32 ($mo + 60) ([int]$mv.Effect); & $wstr ($mo + 64) 96 ([string]$mv.Description)
            }
            & $w32 ($po + 724) ([int]$p.NumMoves); & $w32 ($po + 728) ([int]$p.SpriteId)
        }
        & $w32 (48 + 4392) ([int]$ps.TeamCount); & $w32 (48 + 4396) ([int]$ps.ActiveIdx); & $w32 (48 + 4400) ([int]$ps.Credits)
        for ($b = 0; $b -lt 3; $b++) {
            if ($b -ge $ps.Bag.Count) { continue }
            $it = $ps.Bag[$b]; $bo = 48 + 4404 + ($b * 108)
            & $w32 $bo ([int]$it.Type); & $wstr ($bo + 4) 32 ([string]$it.Name); & $wstr ($bo + 36) 64 ([string]$it.Description)
            & $w32 ($bo + 100) ([int]$it.Count); & $w32 ($bo + 104) ([int]$it.Price)
        }
        & $w32 4776 ([int]$State.PlayerGender); & $w32 4780 ([int]$State.GiraloloDone)
        for ($c = 0; $c -lt 6; $c++) {
            if ($c -ge $State.CareStats.Count) { continue }
            $cs = $State.CareStats[$c]; $co = 4784 + ($c * 12)
            & $w32 $co ([int]$cs.Hunger); & $w32 ($co + 4) ([int]$cs.Hygiene); & $w32 ($co + 8) ([int]$cs.Affection)
        }
        [System.IO.File]::WriteAllBytes($Path, $buf)
    }
}

if (-not (Get-Command Read-SaveV5File -ErrorAction SilentlyContinue)) {
    function Read-SaveV5File {
        param([Parameter(Mandatory=$true)][string]$Path)
        $bytes = [System.IO.File]::ReadAllBytes($Path)
        if ($bytes.Length -ne 4856) { throw [System.IO.InvalidDataException]::new("Expected 4856 bytes, got $($bytes.Length)") }
        $rstr = {
            param([int]$off, [int]$sz)
            $n = 0; while ($n -lt $sz -and $bytes[$off + $n] -ne 0) { $n++ }
            if ($n -eq 0) { "" } else { [System.Text.Encoding]::UTF8.GetString($bytes, $off, $n) }
        }
        $team = @()
        for ($i = 0; $i -lt 6; $i++) {
            $po = 48 + ($i * 732)
            $moves = @()
            for ($m = 0; $m -lt 4; $m++) {
                $mo = $po + 84 + ($m * 160)
                $moves += @{
                    Id = [BitConverter]::ToInt32($bytes, $mo); Name = (& $rstr ($mo + 4) 32)
                    Type = [BitConverter]::ToInt32($bytes, $mo + 36); Power = [BitConverter]::ToInt32($bytes, $mo + 40)
                    CurrentPp = [BitConverter]::ToInt32($bytes, $mo + 44); MaxPp = [BitConverter]::ToInt32($bytes, $mo + 48)
                    InfinitePp = [BitConverter]::ToInt32($bytes, $mo + 52); LearnLevel = [BitConverter]::ToInt32($bytes, $mo + 56)
                    Effect = [BitConverter]::ToInt32($bytes, $mo + 60); Description = (& $rstr ($mo + 64) 96)
                }
            }
            $g = if ($bytes[$po + 48] -eq 0) { "" } else { [string][char]$bytes[$po + 48] }
            $team += @{
                Id = [BitConverter]::ToInt32($bytes, $po); Name = (& $rstr ($po + 4) 32)
                Type1 = [BitConverter]::ToInt32($bytes, $po + 36); Type2 = [BitConverter]::ToInt32($bytes, $po + 40)
                Level = [BitConverter]::ToInt32($bytes, $po + 44); Gender = $g
                MaxHp = [BitConverter]::ToInt32($bytes, $po + 52); CurrentHp = [BitConverter]::ToInt32($bytes, $po + 56)
                Attack = [BitConverter]::ToInt32($bytes, $po + 60); Defense = [BitConverter]::ToInt32($bytes, $po + 64)
                Agility = [BitConverter]::ToInt32($bytes, $po + 68); BattleAgility = [BitConverter]::ToInt32($bytes, $po + 72)
                CurrentExp = [BitConverter]::ToInt32($bytes, $po + 76); MaxExp = [BitConverter]::ToInt32($bytes, $po + 80)
                Moves = $moves; NumMoves = [BitConverter]::ToInt32($bytes, $po + 724); SpriteId = [BitConverter]::ToInt32($bytes, $po + 728)
            }
        }
        $bag = @()
        for ($b = 0; $b -lt 3; $b++) {
            $bo = 48 + 4404 + ($b * 108)
            $bag += @{
                Type = [BitConverter]::ToInt32($bytes, $bo); Name = (& $rstr ($bo + 4) 32); Description = (& $rstr ($bo + 36) 64)
                Count = [BitConverter]::ToInt32($bytes, $bo + 100); Price = [BitConverter]::ToInt32($bytes, $bo + 104)
            }
        }
        $care = @()
        for ($c = 0; $c -lt 6; $c++) {
            $co = 4784 + ($c * 12)
            $care += @{
                Hunger = [BitConverter]::ToInt32($bytes, $co)
                Hygiene = [BitConverter]::ToInt32($bytes, $co + 4)
                Affection = [BitConverter]::ToInt32($bytes, $co + 8)
            }
        }
        return @{
            Magic = [System.Text.Encoding]::ASCII.GetString($bytes, 0, 4)
            Version = [BitConverter]::ToInt32($bytes, 4); PlayTimeSeconds = [BitConverter]::ToUInt32($bytes, 8)
            CurrentMap = [BitConverter]::ToInt32($bytes, 12); PlayerTx = [BitConverter]::ToInt32($bytes, 16)
            PlayerTy = [BitConverter]::ToInt32($bytes, 20); PlayerDir = [BitConverter]::ToInt32($bytes, 24)
            FixedBosqueDone = [BitConverter]::ToInt32($bytes, 28); GymTrainer1Done = [BitConverter]::ToInt32($bytes, 32)
            GymTrainer2Done = [BitConverter]::ToInt32($bytes, 36); GymLeaderDefeated = [BitConverter]::ToInt32($bytes, 40)
            HasEarthBadge = [BitConverter]::ToInt32($bytes, 44)
            PlayerState = @{
                Team = $team; TeamCount = [BitConverter]::ToInt32($bytes, 48 + 4392)
                ActiveIdx = [BitConverter]::ToInt32($bytes, 48 + 4396); Credits = [BitConverter]::ToInt32($bytes, 48 + 4400); Bag = $bag
            }
            PlayerGender = [BitConverter]::ToInt32($bytes, 4776); GiraloloDone = [BitConverter]::ToInt32($bytes, 4780); CareStats = $care
        }
    }
}

# --- Virtual-Key Constants for E2E-M2 Runtime Tests ---
$script:VK_BACK   = 0x08
$script:VK_TAB    = 0x09
$script:VK_RETURN = 0x0D
$script:VK_SHIFT  = 0x10
$script:VK_ESCAPE = 0x1B
$script:VK_SPACE  = 0x20
$script:VK_LEFT   = 0x25
$script:VK_UP     = 0x26
$script:VK_RIGHT  = 0x27
$script:VK_DOWN   = 0x28

$script:WM_ACTIVATE   = [uint32]0x0006
$script:WM_KILLFOCUS  = [uint32]0x0008
$script:WM_CLOSE      = [uint32]0x0010
$script:WM_MOUSELEAVE = [uint32]0x02A3

# --- Shared E2E-M2 Runtime Helpers ---

function Initialize-E2EM2Win32Driver {
    param([Parameter(Mandatory=$true)][string]$RootTestsDir)
    if (-not ("LolomonE2E.Win32Driver" -as [type])) {
        $driverPath = Join-Path (Join-Path $RootTestsDir "lib") "win32_driver.cs"
        if (-not (Test-Path -LiteralPath $driverPath -PathType Leaf)) {
            throw [System.IO.FileNotFoundException]::new("win32_driver.cs not found at '$driverPath'")
        }
        Add-Type -Path $driverPath -ReferencedAssemblies System.Drawing
    }
}

function Get-E2EM2TargetSourceDir {
    param([Parameter(Mandatory=$true)][hashtable]$Context)
    if ($Context.ContainsKey("Mode") -and ([string]$Context["Mode"] -ieq "cref")) {
        return [string]$Context["RefDir"]
    }
    return [string]$Context["TargetDir"]
}

function Get-E2EM2ExeName {
    param(
        [Parameter(Mandatory=$true)][string]$SourceDir,
        [Parameter(Mandatory=$false)][string]$Mode = "asm"
    )
    if ($Mode -ieq "cref") {
        if (Test-Path -LiteralPath (Join-Path $SourceDir "pokemon_battle.exe") -PathType Leaf) {
            return "pokemon_battle.exe"
        }
    }
    if (Test-Path -LiteralPath (Join-Path $SourceDir "lolomon_asm.exe") -PathType Leaf) {
        return "lolomon_asm.exe"
    }
    if (Test-Path -LiteralPath (Join-Path $SourceDir "pokemon_battle.exe") -PathType Leaf) {
        return "pokemon_battle.exe"
    }
    throw [System.IO.FileNotFoundException]::new("No target executable found in '$SourceDir' for mode '$Mode'.")
}

function Get-E2EM2TargetExePath {
    param([Parameter(Mandatory=$true)][hashtable]$Context)
    $srcDir = Get-E2EM2TargetSourceDir -Context $Context
    $mode = if ($Context.ContainsKey("Mode")) { [string]$Context["Mode"] } else { "asm" }
    $exeName = Get-E2EM2ExeName -SourceDir $srcDir -Mode $mode
    return (Join-Path $srcDir $exeName)
}

function Start-E2EM2Session {
    param(
        [Parameter(Mandatory=$true)][hashtable]$Context,
        [Parameter(Mandatory=$false)][hashtable]$PreSaveState = $null,
        [Parameter(Mandatory=$false)][byte[]]$PreSaveBytes = $null,
        [Parameter(Mandatory=$false)][int]$TimeoutMs = 20000,
        [Parameter(Mandatory=$false)][scriptblock]$BeforeLaunch = $null
    )
    Initialize-E2EM2Win32Driver -RootTestsDir ([string]$Context["RootTestsDir"])
    $srcDir = Get-E2EM2TargetSourceDir -Context $Context
    $mode = if ($Context.ContainsKey("Mode")) { [string]$Context["Mode"] } else { "asm" }
    $exeName = Get-E2EM2ExeName -SourceDir $srcDir -Mode $mode

    $workDir = New-IsolatedGameDir -SourceDir $srcDir -ExeName $exeName
    try {
        $savePath = Join-Path $workDir "savegame.bin"
        if ($null -ne $PreSaveState) {
            Write-SaveV5File -Path $savePath -State $PreSaveState
        }
        elseif ($null -ne $PreSaveBytes) {
            [System.IO.File]::WriteAllBytes($savePath, $PreSaveBytes)
        }
        if ($null -ne $BeforeLaunch) {
            & $BeforeLaunch $workDir
        }

        $exePath = Join-Path $workDir $exeName
        $session = [LolomonE2E.Win32Driver]::StartGame($exePath, $workDir, $TimeoutMs)
        return @{
            WorkDir = $workDir
            ExePath = $exePath
            ExeName = $exeName
            Session = $session
            Hwnd    = $session.Hwnd
        }
    }
    catch {
        Remove-IsolatedGameDir -Path $workDir
        throw
    }
}

function Stop-E2EM2Session {
    param([Parameter(Mandatory=$false)][AllowNull()][hashtable]$Handle)
    if ($null -eq $Handle) { return }
    try {
        if ($Handle.ContainsKey("Session") -and $null -ne $Handle.Session) {
            [void][LolomonE2E.Win32Driver]::CloseGame($Handle.Session, 3000)
        }
    }
    finally {
        if ($Handle.ContainsKey("WorkDir") -and -not [string]::IsNullOrWhiteSpace([string]$Handle.WorkDir)) {
            Remove-IsolatedGameDir -Path ([string]$Handle.WorkDir)
        }
    }
}

function Start-E2EM2GameFromV5 {
    param(
        [Parameter(Mandatory=$true)][hashtable]$Context,
        [Parameter(Mandatory=$true)][hashtable]$State,
        [Parameter(Mandatory=$false)][int]$WaitAfterLoadMs = 450,
        [Parameter(Mandatory=$false)][scriptblock]$BeforeLaunch = $null
    )
    $h = Start-E2EM2Session -Context $Context -PreSaveState $State -BeforeLaunch $BeforeLaunch
    try {
        [LolomonE2E.Win32Driver]::WaitFrames(15)
        [LolomonE2E.Win32Driver]::ClickClient($h.Hwnd, 401, 527)
        [LolomonE2E.Win32Driver]::SleepMs($WaitAfterLoadMs)
        return $h
    }
    catch {
        Stop-E2EM2Session -Handle $h
        throw
    }
}

function Save-E2EM2AndReadV5 {
    param(
        [Parameter(Mandatory=$true)][hashtable]$Handle,
        [Parameter(Mandatory=$false)][switch]$FromSubMenu
    )
    if ($FromSubMenu) {
        [LolomonE2E.Win32Driver]::SendKey($Handle.Hwnd, $script:VK_ESCAPE, 50)
        [LolomonE2E.Win32Driver]::SleepMs(140)
    }
    [LolomonE2E.Win32Driver]::SendKey($Handle.Hwnd, $script:VK_RETURN, 50)
    [LolomonE2E.Win32Driver]::SleepMs(150)
    [LolomonE2E.Win32Driver]::ClickClient($Handle.Hwnd, 645, 234)
    [LolomonE2E.Win32Driver]::SleepMs(160)
    [LolomonE2E.Win32Driver]::ClickClient($Handle.Hwnd, 217, 473)
    [LolomonE2E.Win32Driver]::SleepMs(250)
    [LolomonE2E.Win32Driver]::SendKey($Handle.Hwnd, $script:VK_ESCAPE, 50)
    [LolomonE2E.Win32Driver]::SleepMs(120)
    [LolomonE2E.Win32Driver]::SendKey($Handle.Hwnd, $script:VK_ESCAPE, 50)
    [LolomonE2E.Win32Driver]::SleepMs(120)

    $savePath = Join-Path $Handle.WorkDir "savegame.bin"
    return (Read-SaveV5File -Path $savePath)
}

function Step-E2EM2Tile {
    param(
        [Parameter(Mandatory=$true)][IntPtr]$Hwnd,
        [Parameter(Mandatory=$true)][int]$Vk,
        [Parameter(Mandatory=$false)][int]$Steps = 1,
        [Parameter(Mandatory=$false)][int]$StepWaitMs = 430
    )
    for ($i = 0; $i -lt $Steps; $i++) {
        [LolomonE2E.Win32Driver]::SendKey($Hwnd, $Vk, 50)
        [LolomonE2E.Win32Driver]::SleepMs($StepWaitMs)
    }
}

function Invoke-E2EM2TriggerGymBattle {
    param([Parameter(Mandatory=$true)][hashtable]$Handle)
    [LolomonE2E.Win32Driver]::SendKey($Handle.Hwnd, $script:VK_SPACE, 50)
    [LolomonE2E.Win32Driver]::SleepMs(180)
    [LolomonE2E.Win32Driver]::SendKey($Handle.Hwnd, $script:VK_SPACE, 50)
    [LolomonE2E.Win32Driver]::SleepMs(1500)
    [LolomonE2E.Win32Driver]::SendKey($Handle.Hwnd, $script:VK_SPACE, 50)
    [LolomonE2E.Win32Driver]::SleepMs(200)
}

function Invoke-E2EM2TriggerGiraloloBattle {
    param([Parameter(Mandatory=$true)][hashtable]$Handle)
    [LolomonE2E.Win32Driver]::SendKey($Handle.Hwnd, $script:VK_SPACE, 50)
    [LolomonE2E.Win32Driver]::SleepMs(180)
    [LolomonE2E.Win32Driver]::SendKey($Handle.Hwnd, $script:VK_SPACE, 50)
    [LolomonE2E.Win32Driver]::SleepMs(1500)
    [LolomonE2E.Win32Driver]::SendKey($Handle.Hwnd, $script:VK_SPACE, 50)
    [LolomonE2E.Win32Driver]::SleepMs(200)
}

function Test-E2EM2IsBattleMainMenu {
    param([Parameter(Mandatory=$true)][IntPtr]$Hwnd)
    # In GUI_STATE_MAIN_MENU, LUTAR (422..590, 445..505) has red border or light button fill vs cream dialog
    $tmp = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), ("lolomon_chk_" + [Guid]::NewGuid().ToString("N").Substring(0,8) + ".png"))
    try {
        [LolomonE2E.Win32Driver]::CaptureClientPng($Hwnd, $tmp)
        $lutarAvg = [LolomonE2E.Win32Driver]::RegionAverageRgbFromPng($tmp, 430, 455, 140, 40)
        $dialogPx = [LolomonE2E.Win32Driver]::SamplePixelFromPng($tmp, 500, 500)
        # In GUI_STATE_MESSAGE/INTRO, bottom bar left+right is cream/gray ui_bottom_bar; in MAIN_MENU, LUTAR has colorful/bordered card
        # More reliable: LUTAR button border RGB(220,40,40) when focused (cursor 0) or RGB(150,40,40)/(140,140,130)
        $redHits = [LolomonE2E.Win32Driver]::CountColorInPngRegion($tmp, 422, 445, 168, 60, 180, 255, 0, 80, 0, 80)
        $blueHits = [LolomonE2E.Win32Driver]::CountColorInPngRegion($tmp, 605, 445, 164, 60, 0, 100, 80, 255, 150, 255)
        return (($redHits -ge 20) -or ($blueHits -ge 20) -or ($lutarAvg[0] -gt 120 -and $dialogPx -ne 0))
    }
    finally {
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue | Out-Null
    }
}

function Test-E2EM2MoodFromPng {
    param([Parameter(Mandatory=$true)][string]$PngPath)
    $carente   = [LolomonE2E.Win32Driver]::CountColorInPngRegion($PngPath, 424, 150, 180, 28, 210, 255, 90, 165, 110, 180)
    $tranquilo = [LolomonE2E.Win32Driver]::CountColorInPngRegion($PngPath, 424, 150, 180, 28, 95, 165, 165, 225, 215, 255)
    $feliz     = [LolomonE2E.Win32Driver]::CountColorInPngRegion($PngPath, 424, 150, 180, 28, 70, 140, 200, 255, 105, 175)
    $radiante  = [LolomonE2E.Win32Driver]::CountColorInPngRegion($PngPath, 424, 150, 180, 28, 215, 255, 180, 240, 40, 110)

    $best = "UNKNOWN"
    $maxHits = 12
    if ($carente   -gt $maxHits) { $maxHits = $carente;   $best = "CARENTE" }
    if ($tranquilo -gt $maxHits) { $maxHits = $tranquilo; $best = "TRANQUILO" }
    if ($feliz     -gt $maxHits) { $maxHits = $feliz;     $best = "FELIZ" }
    if ($radiante  -gt $maxHits) { $maxHits = $radiante;  $best = "RADIANTE!" }
    return $best
}

function Invoke-E2EM2RunRuntimeTests {
    param(
        [Parameter(Mandatory=$false)][string]$TargetDir = "c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\lolomon_asm",
        [Parameter(Mandatory=$false)][string]$RefDir = "c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC",
        [Parameter(Mandatory=$false)][ValidateSet("asm", "cref")][string]$Mode = "cref",
        [Parameter(Mandatory=$false)][string]$Tier = "all",
        [Parameter(Mandatory=$false)][string]$Feature = "all",
        [Parameter(Mandatory=$false)][switch]$StopOnFail
    )
    $rootTestsDir = $script:E2EM2_ROOT_TESTS_DIR
    $t1Path = Join-Path (Join-Path $rootTestsDir "tiers") "tier1_runtime.ps1"
    $t2Path = Join-Path (Join-Path $rootTestsDir "tiers") "tier2_runtime.ps1"
    . $t1Path
    . $t2Path

    $allTests = @()
    $allTests += @(Get-Tier1RuntimeTests)
    $allTests += @(Get-Tier2RuntimeTests)

    $ctx = @{
        TargetDir    = $TargetDir
        RefDir       = $RefDir
        Mode         = $Mode
        RootTestsDir = $rootTestsDir
    }
    return (Invoke-TestSuite -Tests $allTests -Context $ctx -TierFilter $Tier -FeatureFilter $Feature -StopOnFail:$StopOnFail)
}
