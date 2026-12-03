# Common E2E Test Harness Library (PowerShell 5.1 Desktop compatible)
# Do NOT use PS 7+ syntax (no ??, ?:, 3-arg Join-Path, ConvertFrom-Json -AsHashtable).

Set-StrictMode -Version Latest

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

function Test-ValuesEqualInternal {
    param(
        [AllowNull()][object]$A,
        [AllowNull()][object]$B,
        [bool]$CaseInsensitive
    )
    if ($null -eq $A -and $null -eq $B) { return $true }
    if ($null -eq $A -or $null -eq $B) { return $false }

    if (($A -is [System.Array]) -or ($B -is [System.Array])) {
        if (-not (($A -is [System.Array]) -and ($B -is [System.Array]))) {
            return $false
        }
        if ($A.Length -ne $B.Length) {
            return $false
        }
        for ($i = 0; $i -lt $A.Length; $i++) {
            if (-not (Test-ValuesEqualInternal -A $A[$i] -B $B[$i] -CaseInsensitive $CaseInsensitive)) {
                return $false
            }
        }
        return $true
    }

    if ($A -is [char]) { $A = [string]$A }
    if ($B -is [char]) { $B = [string]$B }

    if (($A -is [string]) -and ($B -is [string])) {
        if ($CaseInsensitive) {
            return ($A -ieq $B)
        }
        return ($A -ceq $B)
    }

    if (($A -is [string]) -or ($B -is [string])) {
        return $false
    }

    if (($A -is [bool]) -ne ($B -is [bool])) {
        return $false
    }

    return ($A -eq $B)
}

function Format-AssertValue {
    param([AllowNull()][object]$Value)
    if ($null -eq $Value) { return "<null>" }
    if ($Value -is [System.Array]) {
        $items = New-Object System.Collections.Generic.List[string]
        foreach ($item in $Value) {
            [void]$items.Add((Format-AssertValue -Value $item))
        }
        return "[" + ($items -join ", ") + "]"
    }
    if ($Value -is [string]) {
        return '"' + $Value + '"'
    }
    return [string]$Value
}

function Assert-Equal {
    param(
        [Parameter(Mandatory=$true)][AllowNull()][object]$Actual,
        [Parameter(Mandatory=$true)][AllowNull()][object]$Expected,
        [Parameter(Mandatory=$false)][AllowEmptyString()][AllowNull()][string]$Message = "Values are not equal.",
        [Parameter(Mandatory=$false)][switch]$CaseInsensitive
    )
    $equal = Test-ValuesEqualInternal -A $Actual -B $Expected -CaseInsensitive ([bool]$CaseInsensitive)
    if (-not $equal) {
        if ([string]::IsNullOrEmpty($Message)) { $Message = "Values are not equal." }
        $expStr = Format-AssertValue -Value $Expected
        $actStr = Format-AssertValue -Value $Actual
        throw [System.Exception]::new("ASSERT_EQUAL_FAILED: $Message (Expected: $expStr, Actual: $actStr)")
    }
}

function Get-TestProperty {
    param(
        [Parameter(Mandatory=$true)][object]$Obj,
        [Parameter(Mandatory=$true)][string]$Name
    )
    if ($Obj -is [System.Collections.IDictionary]) {
        if ($Obj.Contains($Name)) { return $Obj[$Name] }
        return $null
    }
    $prop = $Obj.PSObject.Properties[$Name]
    if ($null -ne $prop) { return $prop.Value }
    return $null
}

function Invoke-NativeCaptured {
    param(
        [Parameter(Mandatory=$true)][string]$Command,
        [Parameter(Mandatory=$false)][AllowEmptyCollection()][string[]]$Arguments = @()
    )

    $prevEap = $ErrorActionPreference
    $lines = New-Object System.Collections.Generic.List[string]
    $exitCode = 0

    try {
        $ErrorActionPreference = 'Continue'
        $global:LASTEXITCODE = 0
        if ($null -ne $Arguments -and $Arguments.Count -gt 0) {
            $raw = & $Command @Arguments 2>&1
        }
        else {
            $raw = & $Command 2>&1
        }
        $exitCode = [int]$LASTEXITCODE

        if ($null -ne $raw) {
            foreach ($item in @($raw)) {
                if ($null -eq $item) { continue }
                if ($item -is [System.Management.Automation.ErrorRecord]) {
                    if ($item.FullyQualifiedErrorId -eq 'CommandNotFoundException') {
                        throw $item.Exception
                    }
                    [void]$lines.Add($item.ToString())
                }
                else {
                    [void]$lines.Add([string]$item)
                }
            }
        }
    }
    finally {
        $ErrorActionPreference = $prevEap
    }

    $lineArr = $lines.ToArray()
    return [PSCustomObject]@{
        ExitCode = $exitCode
        Lines    = $lineArr
        Output   = ($lineArr -join "`n").Trim()
    }
}

function Invoke-TestSuite {
    param(
        [Parameter(Mandatory=$true)][AllowEmptyCollection()][object[]]$Tests,
        [Parameter(Mandatory=$true)][hashtable]$Context,
        [Parameter(Mandatory=$false)][string]$TierFilter = "all",
        [Parameter(Mandatory=$false)][string]$FeatureFilter = "all",
        [Parameter(Mandatory=$false)][switch]$StopOnFail,
        [Parameter(Mandatory=$false)][switch]$Quiet
    )

    $suiteSw = [System.Diagnostics.Stopwatch]::StartNew()
    if (-not $Context.ContainsKey("_ManagedTempDirs")) {
        $Context["_ManagedTempDirs"] = New-Object System.Collections.Generic.List[string]
    }
    if (-not $Context.ContainsKey("_CoreOracleCache")) {
        $Context["_CoreOracleCache"] = @{}
    }
    try {
    $filtered = New-Object System.Collections.ArrayList

    foreach ($t in $Tests) {
        if ($null -eq $t) { continue }
        $tTier = [int](Get-TestProperty -Obj $t -Name "Tier")
        $tFeat = [string](Get-TestProperty -Obj $t -Name "Feature")

        if (-not [string]::IsNullOrWhiteSpace($TierFilter) -and ($TierFilter -ine "all")) {
            if ($tTier -ne [int]$TierFilter) { continue }
        }
        if (-not [string]::IsNullOrWhiteSpace($FeatureFilter) -and ($FeatureFilter -ine "all")) {
            if ($tFeat -ine $FeatureFilter) { continue }
        }
        [void]$filtered.Add($t)
    }

    $results = New-Object System.Collections.ArrayList
    $passedCount = 0
    $failedCount = 0

    foreach ($t in $filtered) {
        $id      = [string](Get-TestProperty -Obj $t -Name "Id")
        $tier    = [int](Get-TestProperty -Obj $t -Name "Tier")
        $feature = [string](Get-TestProperty -Obj $t -Name "Feature")
        $name    = [string](Get-TestProperty -Obj $t -Name "Name")
        $sb      = Get-TestProperty -Obj $t -Name "ScriptBlock"
        if ($null -eq $sb) {
            $sb = Get-TestProperty -Obj $t -Name "Run"
        }

        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $passed = $false
        $msg = ""

        try {
            if ($null -eq $sb) {
                throw [System.Exception]::new("Test '$id' defines neither ScriptBlock nor Run.")
            }
            $ret = & $sb $Context
            $resultObjects = New-Object System.Collections.Generic.List[object]
            if ($null -ne $ret) {
                foreach ($item in @($ret)) {
                    if ($null -ne $item -and (($item -is [PSCustomObject]) -or ($item -is [System.Collections.IDictionary]))) {
                        $itemPassed = Get-TestProperty -Obj $item -Name "Passed"
                        $itemId     = Get-TestProperty -Obj $item -Name "Id"
                        if (($itemPassed -is [bool]) -and (-not [string]::IsNullOrEmpty([string]$itemId))) {
                            [void]$resultObjects.Add($item)
                        }
                    }
                }
            }
            if ($resultObjects.Count -gt 0) {
                $failedResults = New-Object System.Collections.Generic.List[object]
                foreach ($ro in $resultObjects) {
                    if (-not [bool](Get-TestProperty -Obj $ro -Name "Passed")) {
                        [void]$failedResults.Add($ro)
                    }
                }
                if ($failedResults.Count -gt 0) {
                    $passed = $false
                    $failMsgs = New-Object System.Collections.Generic.List[string]
                    foreach ($fr in $failedResults) {
                        $fm = Get-TestProperty -Obj $fr -Name "Message"
                        if ($null -ne $fm -and -not [string]::IsNullOrEmpty([string]$fm)) {
                            [void]$failMsgs.Add([string]$fm)
                        }
                    }
                    if ($failMsgs.Count -gt 0) {
                        $msg = ($failMsgs -join "; ")
                    }
                    else {
                        $msg = "Test returned explicit failure result."
                    }
                }
                else {
                    $passed = $true
                    $lastRo = $resultObjects[$resultObjects.Count - 1]
                    $retMsg = Get-TestProperty -Obj $lastRo -Name "Message"
                    if ($null -eq $retMsg) { $msg = "" } else { $msg = [string]$retMsg }
                }
            }
            else {
                $passed = $true
                $msg = "OK"
            }
        }
        catch {
            $passed = $false
            $msg = $_.Exception.Message
            if ([string]::IsNullOrEmpty($msg)) { $msg = [string]$_ }
        }
        finally {
            $sw.Stop()
        }

        $durMs = $sw.Elapsed.TotalMilliseconds
        $resObj = New-TestResult -Id $id -Tier $tier -Feature $feature -Name $name -Passed $passed -Message $msg -DurationMs $durMs
        [void]$results.Add($resObj)

        if ($passed) {
            $passedCount++
            if (-not $Quiet) {
                Write-Host ("[PASS] T{0} {1} {2} - {3} ({4:N1} ms)" -f $tier, $feature, $id, $name, $resObj.DurationMs)
            }
        }
        else {
            $failedCount++
            if (-not $Quiet) {
                Write-Host ("[FAIL] T{0} {1} {2} - {3} :: {4} ({5:N1} ms)" -f $tier, $feature, $id, $name, $msg, $resObj.DurationMs)
            }
            if ($StopOnFail) { break }
        }
    }

    $suiteSw.Stop()

    # Aggregate ByTier
    $tierMap = @{}
    $featureMap = @{}
    foreach ($r in $results) {
        if (-not $tierMap.ContainsKey($r.Tier)) {
            $tierMap[$r.Tier] = @{ Tier = $r.Tier; Total = 0; Passed = 0; Failed = 0; DurationMs = 0.0 }
        }
        $tm = $tierMap[$r.Tier]
        $tm.Total++
        if ($r.Passed) { $tm.Passed++ } else { $tm.Failed++ }
        $tm.DurationMs += $r.DurationMs

        if (-not $featureMap.ContainsKey($r.Feature)) {
            $featureMap[$r.Feature] = @{ Feature = $r.Feature; Total = 0; Passed = 0; Failed = 0; DurationMs = 0.0 }
        }
        $fm = $featureMap[$r.Feature]
        $fm.Total++
        if ($r.Passed) { $fm.Passed++ } else { $fm.Failed++ }
        $fm.DurationMs += $r.DurationMs
    }

    $byTier = New-Object System.Collections.ArrayList
    foreach ($k in ($tierMap.Keys | Sort-Object)) {
        $v = $tierMap[$k]
        [void]$byTier.Add([PSCustomObject]@{
            Tier       = $v.Tier
            Total      = $v.Total
            Passed     = $v.Passed
            Failed     = $v.Failed
            DurationMs = [math]::Round($v.DurationMs, 2)
        })
    }

    $byFeatureKeys = $featureMap.Keys | Sort-Object {
        if ($_ -match '^F(\d+)$') { [int]$Matches[1] } else { 9999 }
    }, { $_ }
    $byFeature = New-Object System.Collections.ArrayList
    foreach ($k in $byFeatureKeys) {
        $v = $featureMap[$k]
        [void]$byFeature.Add([PSCustomObject]@{
            Feature    = $v.Feature
            Total      = $v.Total
            Passed     = $v.Passed
            Failed     = $v.Failed
            DurationMs = [math]::Round($v.DurationMs, 2)
        })
    }

    $modeVal = if ($Context.ContainsKey("Mode")) { [string]$Context["Mode"] } else { "" }
    $tDirVal = if ($Context.ContainsKey("TargetDir")) { [string]$Context["TargetDir"] } else { "" }
    $rDirVal = if ($Context.ContainsKey("RefDir")) { [string]$Context["RefDir"] } else { "" }

    return [PSCustomObject]@{
        Mode         = $modeVal
        TargetDir    = $tDirVal
        RefDir       = $rDirVal
        TimestampUtc = [DateTime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")
        Total        = $filtered.Count
        Executed     = $results.Count
        Passed       = $passedCount
        Failed       = $failedCount
        DurationMs   = [math]::Round($suiteSw.Elapsed.TotalMilliseconds, 2)
        Results      = $results.ToArray()
        ByTier       = $byTier.ToArray()
        ByFeature    = $byFeature.ToArray()
    }
    }
    finally {
        if ($Context.ContainsKey("_ManagedTempDirs") -and $null -ne $Context["_ManagedTempDirs"]) {
            foreach ($td in $Context["_ManagedTempDirs"]) {
                try { Remove-IsolatedGameDir -Path $td } catch { }
            }
            $Context.Remove("_ManagedTempDirs")
        }
        if ($Context.ContainsKey("_CoreOracleCache")) {
            $Context.Remove("_CoreOracleCache")
        }
    }
}

function New-IsolatedGameDir {
    param(
        [Parameter(Mandatory=$true)][string]$SourceDir,
        [Parameter(Mandatory=$false)][string]$ExeName = "",
        [Parameter(Mandatory=$false)][switch]$IncludeSave
    )

    if (-not (Test-Path -LiteralPath $SourceDir -PathType Container)) {
        throw [System.IO.DirectoryNotFoundException]::new("Source directory not found: '$SourceDir'")
    }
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
            throw [System.IO.FileNotFoundException]::new("Neither 'lolomon_asm.exe' nor 'pokemon_battle.exe' found in '$resolvedSource'.")
        }
    }

    $srcExePath = Join-Path $resolvedSource $chosenExe
    if (-not (Test-Path -LiteralPath $srcExePath -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new("Executable not found: '$srcExePath'")
    }

    $srcAssetsDir = Join-Path $resolvedSource "assets"
    if (-not (Test-Path -LiteralPath $srcAssetsDir -PathType Container)) {
        throw [System.IO.DirectoryNotFoundException]::new("Assets directory not found: '$srcAssetsDir'")
    }

    $tempRoot = [System.IO.Path]::GetTempPath()
    $dirName = "lolomon_e2e_" + [Guid]::NewGuid().ToString("N").Substring(0, 12)
    $tempDir = Join-Path $tempRoot $dirName

    [void][System.IO.Directory]::CreateDirectory($tempDir)
    Copy-Item -LiteralPath $srcExePath -Destination (Join-Path $tempDir $chosenExe) -Force | Out-Null
    Copy-Item -LiteralPath $srcAssetsDir -Destination (Join-Path $tempDir "assets") -Recurse -Force | Out-Null

    if ($IncludeSave) {
        $srcSave = Join-Path $resolvedSource "savegame.bin"
        if (Test-Path -LiteralPath $srcSave -PathType Leaf) {
            Copy-Item -LiteralPath $srcSave -Destination (Join-Path $tempDir "savegame.bin") -Force | Out-Null
        }
    }

    return [string]$tempDir
}

function Remove-IsolatedGameDir {
    param(
        [Parameter(Mandatory=$true)][AllowEmptyString()][AllowNull()][string]$Path
    )
    if ([string]::IsNullOrWhiteSpace($Path)) { return }
    if (-not (Test-Path -LiteralPath $Path)) { return }

    $fullPath = [System.IO.Path]::GetFullPath($Path).TrimEnd('\')
    $tempBase = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath()).TrimEnd('\') + '\'
    $leaf = [System.IO.Path]::GetFileName($fullPath)

    $inTemp = $fullPath.StartsWith($tempBase, [System.StringComparison]::OrdinalIgnoreCase)
    $validLeaf = ($leaf -match '^lolomon_e2e_[A-Za-z0-9_-]+$')
    if (-not ($inTemp -and $validLeaf)) {
        throw [System.UnauthorizedAccessException]::new("REFUSING_UNSAFE_DELETE: '$Path' is not an isolated lolomon_e2e_* temp directory.")
    }

    for ($attempt = 1; $attempt -le 3; $attempt++) {
        try {
            if (Test-Path -LiteralPath $fullPath) {
                Remove-Item -LiteralPath $fullPath -Recurse -Force -ErrorAction Stop | Out-Null
            }
            return
        }
        catch {
            if ($attempt -eq 3) { throw }
            Start-Sleep -Milliseconds 100
        }
    }
}

function Test-RefIntegrity {
    param(
        [Parameter(Mandatory=$true)][string]$RefDir,
        [Parameter(Mandatory=$true)][string]$ManifestPath
    )

    if (-not (Test-Path -LiteralPath $RefDir -PathType Container)) {
        throw [System.IO.DirectoryNotFoundException]::new("Reference directory not found: '$RefDir'")
    }
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new("Manifest file not found: '$ManifestPath'")
    }

    $resolvedRef = (Resolve-Path -LiteralPath $RefDir).Path.TrimEnd('\')
    $manifest = Get-Content -LiteralPath $ManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json

    $expectedMap = @{}
    foreach ($entry in $manifest.files) {
        $expectedMap[[string]$entry.path] = $entry
    }

    $actualFiles = @(Get-ChildItem -LiteralPath $resolvedRef -Recurse -File -Force)
    $actualMap = @{}
    foreach ($f in $actualFiles) {
        $rel = $f.FullName.Substring($resolvedRef.Length + 1).Replace('\', '/')
        $actualMap[$rel] = $f
    }

    $errors = New-Object System.Collections.Generic.List[string]
    $missing = New-Object System.Collections.Generic.List[string]
    $extra = New-Object System.Collections.Generic.List[string]
    $mismatched = New-Object System.Collections.Generic.List[string]

    $expectedCount = [int]$manifest.fileCount
    $actualCount = $actualFiles.Count
    if ($actualCount -ne $expectedCount) {
        [void]$errors.Add("File count mismatch: expected $expectedCount, actual $actualCount.")
    }

    foreach ($k in $expectedMap.Keys) {
        if (-not $actualMap.ContainsKey($k)) {
            [void]$missing.Add($k)
            [void]$errors.Add("Missing file: $k")
        }
    }

    foreach ($k in $actualMap.Keys) {
        if (-not $expectedMap.ContainsKey($k)) {
            [void]$extra.Add($k)
            [void]$errors.Add("Extra file: $k")
        }
    }

    foreach ($k in $expectedMap.Keys) {
        if ($actualMap.ContainsKey($k)) {
            $entry = $expectedMap[$k]
            $f = $actualMap[$k]
            $expSize = [long]$entry.size
            $actSize = [long]$f.Length
            if ($actSize -ne $expSize) {
                [void]$mismatched.Add($k)
                [void]$errors.Add("Size mismatch for '$k': expected $expSize, actual $actSize.")
                continue
            }
            $actHash = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
            $expHash = ([string]$entry.sha256).ToUpperInvariant()
            if ($actHash -cne $expHash) {
                [void]$mismatched.Add($k)
                [void]$errors.Add("SHA-256 mismatch for '$k': expected $expHash, actual $actHash.")
            }
        }
    }

    return [PSCustomObject]@{
        Valid           = ($errors.Count -eq 0)
        CheckedCount    = $actualCount
        ExpectedCount   = $expectedCount
        Errors          = $errors.ToArray()
        MissingFiles    = $missing.ToArray()
        ExtraFiles      = $extra.ToArray()
        MismatchedFiles = $mismatched.ToArray()
    }
}

function Test-PureAsmComposition {
    param(
        [Parameter(Mandatory=$true)][string]$Dir
    )

    if (-not (Test-Path -LiteralPath $Dir -PathType Container)) {
        throw [System.IO.DirectoryNotFoundException]::new("Directory not found: '$Dir'")
    }
    $resolvedDir = (Resolve-Path -LiteralPath $Dir).Path.TrimEnd('\')

    $allFiles = @(Get-ChildItem -LiteralPath $resolvedDir -Recurse -File -Force)
    $cFiles = New-Object System.Collections.Generic.List[string]
    $hFiles = New-Object System.Collections.Generic.List[string]
    $errors = New-Object System.Collections.Generic.List[string]

    foreach ($f in $allFiles) {
        $rel = $f.FullName.Substring($resolvedDir.Length + 1).Replace('\', '/')
        if ($f.Extension -ieq ".c") {
            [void]$cFiles.Add($rel)
            [void]$errors.Add("Disallowed C source file found: $rel")
        }
        elseif ($f.Extension -ieq ".h") {
            [void]$hFiles.Add($rel)
            [void]$errors.Add("Disallowed C header file found: $rel")
        }
    }

    $hasDefsInc = Test-Path -LiteralPath (Join-Path $resolvedDir "lolomon_defs.inc") -PathType Leaf
    if (-not $hasDefsInc) {
        [void]$errors.Add("Missing required file: lolomon_defs.inc")
    }

    $requiredAsm = @(
        "types.s",
        "pokemon.s",
        "battle_logic.s",
        "video_ui.s",
        "overworld.s",
        "menus_care.s",
        "audio.s",
        "save_main.s"
    )
    $missingAsm = New-Object System.Collections.Generic.List[string]
    foreach ($asmName in $requiredAsm) {
        $p = Join-Path $resolvedDir $asmName
        if (-not (Test-Path -LiteralPath $p -PathType Leaf)) {
            [void]$missingAsm.Add($asmName)
            [void]$errors.Add("Missing required ASM module: $asmName")
        }
    }

    return [PSCustomObject]@{
        Valid           = ($errors.Count -eq 0)
        CFiles          = $cFiles.ToArray()
        HFiles          = $hFiles.ToArray()
        MissingAsmFiles = $missingAsm.ToArray()
        HasDefsInc      = $hasDefsInc
        Errors          = $errors.ToArray()
    }
}

function Test-Win32Pe32Binary {
    param(
        [Parameter(Mandatory=$true)][string]$ExePath
    )

    $errors = New-Object System.Collections.Generic.List[string]
    if (-not (Test-Path -LiteralPath $ExePath -PathType Leaf)) {
        [void]$errors.Add("Executable not found: $ExePath")
        return [PSCustomObject]@{ Valid = $false; Machine = 0; SizeBytes = 0; Errors = $errors.ToArray() }
    }

    $bytes = [System.IO.File]::ReadAllBytes($ExePath)
    $size = $bytes.Length
    $machine = 0

    if ($size -lt 512) {
        [void]$errors.Add("File too small ($size bytes) to be a valid PE32 executable.")
        return [PSCustomObject]@{ Valid = $false; Machine = 0; SizeBytes = $size; Errors = $errors.ToArray() }
    }

    if ($bytes[0] -ne 0x4D -or $bytes[1] -ne 0x5A) {
        [void]$errors.Add("Missing MZ DOS header signature.")
    }

    $peOffset = [BitConverter]::ToInt32($bytes, 0x3C)
    if ($peOffset -lt 0x40 -or ($peOffset + 28) -gt $size) {
        [void]$errors.Add("Invalid e_lfanew PE header offset: $peOffset")
    }
    else {
        if ($bytes[$peOffset] -ne 0x50 -or $bytes[$peOffset + 1] -ne 0x45 -or $bytes[$peOffset + 2] -ne 0x00 -or $bytes[$peOffset + 3] -ne 0x00) {
            [void]$errors.Add("Missing PE\0\0 signature at offset $peOffset.")
        }
        $machine = [int][BitConverter]::ToUInt16($bytes, $peOffset + 4)
        if ($machine -ne 0x014C) {
            [void]$errors.Add(("Unexpected COFF Machine: 0x{0:X4} (expected 0x014C x86)." -f $machine))
        }
        $optMagic = [int][BitConverter]::ToUInt16($bytes, $peOffset + 24)
        if ($optMagic -ne 0x010B) {
            [void]$errors.Add(("Unexpected OptionalHeader Magic: 0x{0:X4} (expected 0x010B PE32)." -f $optMagic))
        }
    }

    return [PSCustomObject]@{
        Valid     = ($errors.Count -eq 0)
        Machine   = $machine
        SizeBytes = $size
        Errors    = $errors.ToArray()
    }
}

function New-RefManifest {
    param(
        [Parameter(Mandatory=$true)][string]$RefDir,
        [Parameter(Mandatory=$false)][string]$OutPath = ""
    )

    if (-not (Test-Path -LiteralPath $RefDir -PathType Container)) {
        throw [System.IO.DirectoryNotFoundException]::new("Reference directory not found: '$RefDir'")
    }
    $resolvedRef = (Resolve-Path -LiteralPath $RefDir).Path.TrimEnd('\')
    $allFiles = @(Get-ChildItem -LiteralPath $resolvedRef -Recurse -File -Force)

    $entriesList = New-Object System.Collections.Generic.List[object]
    foreach ($f in $allFiles) {
        $rel = $f.FullName.Substring($resolvedRef.Length + 1).Replace('\', '/')
        $hash = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToUpperInvariant()
        [void]$entriesList.Add([PSCustomObject]@{
            path   = $rel
            size   = [long]$f.Length
            sha256 = $hash
        })
    }

    $entries = $entriesList.ToArray()
    [Array]::Sort($entries, [System.Comparison[object]]{
        param($a, $b)
        [System.StringComparer]::Ordinal.Compare([string]$a.path, [string]$b.path)
    })

    $rootCount = @($entries | Where-Object { $_.path -notlike '*/*' }).Count
    $assetsCount = @($entries | Where-Object { $_.path -like 'assets/*' }).Count

    $manifest = [PSCustomObject]@{
        schemaVersion   = 1
        generatedUtc    = [DateTime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")
        sourceName      = [System.IO.Path]::GetFileName($resolvedRef)
        algorithm       = "SHA256"
        fileCount       = $entries.Count
        rootFileCount   = $rootCount
        assetsFileCount = $assetsCount
        files           = $entries
    }

    if (-not [string]::IsNullOrWhiteSpace($OutPath)) {
        $parent = [System.IO.Path]::GetDirectoryName([System.IO.Path]::GetFullPath($OutPath))
        if (-not [string]::IsNullOrWhiteSpace($parent)) {
            [void][System.IO.Directory]::CreateDirectory($parent)
        }
        $json = $manifest | ConvertTo-Json -Depth 6
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($OutPath, $json + "`n", $utf8NoBom)
    }

    return $manifest
}

function ConvertTo-TestReportJson {
    param([Parameter(Mandatory=$true)][object]$SuiteResult)
    return ($SuiteResult | ConvertTo-Json -Depth 6)
}

function ConvertTo-TestReportMarkdown {
    param([Parameter(Mandatory=$true)][object]$SuiteResult)
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("# Lolomon E2E Test Report")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("## Run Metadata")
    [void]$sb.AppendLine("- **Mode**: ``$($SuiteResult.Mode)``")
    [void]$sb.AppendLine("- **TargetDir**: ``$($SuiteResult.TargetDir)``")
    [void]$sb.AppendLine("- **RefDir**: ``$($SuiteResult.RefDir)``")
    [void]$sb.AppendLine("- **Timestamp (UTC)**: ``$($SuiteResult.TimestampUtc)``")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("## Summary")
    [void]$sb.AppendLine("| Total | Executed | Passed | Failed | Duration (ms) |")
    [void]$sb.AppendLine("|---:|---:|---:|---:|---:|")
    [void]$sb.AppendLine(("| {0} | {1} | {2} | {3} | {4} |" -f $SuiteResult.Total, $SuiteResult.Executed, $SuiteResult.Passed, $SuiteResult.Failed, $SuiteResult.DurationMs))
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("## By Tier")
    [void]$sb.AppendLine("| Tier | Total | Passed | Failed | Duration (ms) |")
    [void]$sb.AppendLine("|---:|---:|---:|---:|---:|")
    foreach ($t in $SuiteResult.ByTier) {
        [void]$sb.AppendLine(("| {0} | {1} | {2} | {3} | {4} |" -f $t.Tier, $t.Total, $t.Passed, $t.Failed, $t.DurationMs))
    }
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("## By Feature")
    [void]$sb.AppendLine("| Feature | Total | Passed | Failed | Duration (ms) |")
    [void]$sb.AppendLine("|---|---:|---:|---:|---:|")
    foreach ($f in $SuiteResult.ByFeature) {
        [void]$sb.AppendLine(("| {0} | {1} | {2} | {3} | {4} |" -f $f.Feature, $f.Total, $f.Passed, $f.Failed, $f.DurationMs))
    }
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("## Failures")
    $failures = @($SuiteResult.Results | Where-Object { -not $_.Passed })
    if ($failures.Count -eq 0) {
        [void]$sb.AppendLine("None.")
    }
    else {
        [void]$sb.AppendLine("| Id | Tier | Feature | Name | Message |")
        [void]$sb.AppendLine("|---|---:|---|---|---|")
        foreach ($fail in $failures) {
            $safeMsg = ([string]$fail.Message).Replace("`r", " ").Replace("`n", " ").Replace("|", "\|")
            [void]$sb.AppendLine(("| {0} | {1} | {2} | {3} | {4} |" -f $fail.Id, $fail.Tier, $fail.Feature, $fail.Name, $safeMsg))
        }
    }
    return $sb.ToString()
}

function Write-TestReports {
    param(
        [Parameter(Mandatory=$true)][object]$SuiteResult,
        [Parameter(Mandatory=$true)][string]$ReportOut
    )
    $full = [System.IO.Path]::GetFullPath($ReportOut)
    if ($full.EndsWith(".json", [System.StringComparison]::OrdinalIgnoreCase) -or
        $full.EndsWith(".md", [System.StringComparison]::OrdinalIgnoreCase)) {
        $base = $full.Substring(0, $full.LastIndexOf('.'))
    }
    else {
        $base = $full
    }

    $parent = [System.IO.Path]::GetDirectoryName($base)
    if (-not [string]::IsNullOrWhiteSpace($parent)) {
        [void][System.IO.Directory]::CreateDirectory($parent)
    }

    $jsonPath = $base + ".json"
    $mdPath = $base + ".md"
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($jsonPath, (ConvertTo-TestReportJson -SuiteResult $SuiteResult) + "`n", $utf8NoBom)
    [System.IO.File]::WriteAllText($mdPath, (ConvertTo-TestReportMarkdown -SuiteResult $SuiteResult), $utf8NoBom)

    return [PSCustomObject]@{
        JsonPath = $jsonPath
        MdPath   = $mdPath
    }
}
