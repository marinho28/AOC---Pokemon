# SaveGameData V5 (4,856-byte) Binary Codec & Species/Move Fixtures
# PowerShell 5.1 Desktop compatible (no PS 7+ syntax).

Set-StrictMode -Version Latest

$script:SAVE_V5_SIZE    = 4856
$script:SAVE_V5_MAGIC   = "AOCP"
$script:SAVE_V5_VERSION = 5

$script:MOVES_TABLE = @(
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

$script:SPECIES_TABLE = @(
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

function Get-MapVal {
    param(
        [hashtable]$Map,
        [string]$Key,
        [AllowNull()][object]$Default = 0
    )
    if ($null -ne $Map -and $Map.ContainsKey($Key)) {
        return $Map[$Key]
    }
    return $Default
}

function Write-Int32LE {
    param([byte[]]$Buf, [int]$Offset, [int]$Value)
    $b = [BitConverter]::GetBytes([int]$Value)
    [Array]::Copy($b, 0, $Buf, $Offset, 4)
}

function Write-UInt32LE {
    param([byte[]]$Buf, [int]$Offset, [uint32]$Value)
    $b = [BitConverter]::GetBytes([uint32]$Value)
    [Array]::Copy($b, 0, $Buf, $Offset, 4)
}

function Write-FixedString {
    param([byte[]]$Buf, [int]$Offset, [int]$Size, [AllowEmptyString()][AllowNull()][string]$Text)
    [Array]::Clear($Buf, $Offset, $Size)
    if ([string]::IsNullOrEmpty($Text)) { return }
    $raw = [System.Text.Encoding]::UTF8.GetBytes($Text)
    $copyLen = [Math]::Min($raw.Length, $Size - 1)
    if ($copyLen -gt 0) {
        [Array]::Copy($raw, 0, $Buf, $Offset, $copyLen)
    }
}

function Read-FixedString {
    param([byte[]]$Buf, [int]$Offset, [int]$Size)
    $len = 0
    while ($len -lt $Size -and $Buf[$Offset + $len] -ne 0) {
        $len++
    }
    if ($len -eq 0) { return "" }
    return [System.Text.Encoding]::UTF8.GetString($Buf, $Offset, $len)
}

function New-EmptyMove {
    return @{
        Id          = 0
        Name        = ""
        Type        = 0
        Power       = 0
        CurrentPp   = 0
        MaxPp       = 0
        InfinitePp  = 0
        LearnLevel  = 0
        Effect      = 0
        Description = ""
    }
}

function New-EmptyPokemon {
    $moves = @(
        (New-EmptyMove),
        (New-EmptyMove),
        (New-EmptyMove),
        (New-EmptyMove)
    )
    return @{
        Id            = 0
        Name          = ""
        Type1         = 0
        Type2         = 0
        Level         = 0
        Gender        = ""
        MaxHp         = 0
        CurrentHp     = 0
        Attack        = 0
        Defense       = 0
        Agility       = 0
        BattleAgility = 0
        CurrentExp    = 0
        MaxExp        = 0
        Moves         = $moves
        NumMoves      = 0
        SpriteId      = 0
    }
}

function New-MoveById {
    param([int]$MoveId)
    $idx = if ($MoveId -ge 1 -and $MoveId -le 16) { $MoveId - 1 } else { 12 }
    $m = $script:MOVES_TABLE[$idx]
    return @{
        Id          = [int]$m.Id
        Name        = [string]$m.Name
        Type        = [int]$m.Type
        Power       = [int]$m.Power
        CurrentPp   = [int]$m.MaxPp
        MaxPp       = [int]$m.MaxPp
        InfinitePp  = [int]$m.InfinitePp
        LearnLevel  = [int]$m.LearnLevel
        Effect      = [int]$m.Effect
        Description = [string]$m.Description
    }
}

function New-SpeciesPokemon {
    param(
        [Parameter(Mandatory=$true)][int]$Id,
        [Parameter(Mandatory=$true)][int]$Level
    )
    $idx = if ($Id -ge 1 -and $Id -le 11) { $Id - 1 } else { 10 }
    $spec = $script:SPECIES_TABLE[$idx]

    $cap = if ($spec.Id -eq 6) { 13 } else { 12 }
    $lvl = $Level
    if ($lvl -lt 5) { $lvl = 5 }
    if ($lvl -gt $cap) { $lvl = $cap }

    $extra = $lvl - 5
    $maxHp = [int]$spec.Hp + ($extra * 4)
    $atq   = [int]$spec.Atq + $extra
    $def   = [int]$spec.Def + $extra
    $agi   = [int]$spec.Agi + $extra

    $moves = @(
        (New-MoveById -MoveId ([int]$spec.Moves[0])),
        (New-MoveById -MoveId ([int]$spec.Moves[1])),
        (New-MoveById -MoveId ([int]$spec.Moves[2])),
        (New-MoveById -MoveId 13)
    )

    return @{
        Id            = [int]$spec.Id
        Name          = [string]$spec.Name
        Type1         = [int]$spec.Type1
        Type2         = [int]$spec.Type2
        Level         = $lvl
        Gender        = [string]$spec.Gender
        MaxHp         = $maxHp
        CurrentHp     = $maxHp
        Attack        = $atq
        Defense       = $def
        Agility       = $agi
        BattleAgility = $agi
        CurrentExp    = 0
        MaxExp        = $lvl * 10
        Moves         = $moves
        NumMoves      = 4
        SpriteId      = [int]$spec.Id
    }
}

function New-SaveV5State {
    $team = @(
        (New-SpeciesPokemon -Id 1 -Level 5),
        (New-EmptyPokemon),
        (New-EmptyPokemon),
        (New-EmptyPokemon),
        (New-EmptyPokemon),
        (New-EmptyPokemon)
    )
    $bag = @(
        @{ Type = 0; Name = "Capsula AOC"; Description = "Captura selvagem se HP*4 < HP_max"; Count = 5; Price = 30 },
        @{ Type = 1; Name = "Pocao";       Description = "Cura 40% do HP maximo";            Count = 2; Price = 50 },
        @{ Type = 2; Name = "Revive";      Description = "Revive com metade do HP";          Count = 0; Price = 150 }
    )
    $care = @(
        @{ Hunger = 65; Hygiene = 65; Affection = 65 },
        @{ Hunger = 65; Hygiene = 65; Affection = 65 },
        @{ Hunger = 65; Hygiene = 65; Affection = 65 },
        @{ Hunger = 65; Hygiene = 65; Affection = 65 },
        @{ Hunger = 65; Hygiene = 65; Affection = 65 },
        @{ Hunger = 65; Hygiene = 65; Affection = 65 }
    )

    return @{
        Magic             = $script:SAVE_V5_MAGIC
        Version           = $script:SAVE_V5_VERSION
        PlayTimeSeconds   = [uint32]0
        CurrentMap        = 0
        PlayerTx          = 15
        PlayerTy          = 10
        PlayerDir         = 0
        FixedBosqueDone   = 0
        GymTrainer1Done   = 0
        GymTrainer2Done   = 0
        GymLeaderDefeated = 0
        HasEarthBadge     = 0
        PlayerState       = @{
            Team      = $team
            TeamCount = 1
            ActiveIdx = 0
            Credits   = 500
            Bag       = $bag
        }
        PlayerGender      = 0
        GiraloloDone      = 0
        CareStats         = $care
    }
}

function Write-SaveV5File {
    param(
        [Parameter(Mandatory=$true)][string]$Path,
        [Parameter(Mandatory=$true)][hashtable]$State
    )

    $buf = New-Object byte[] $script:SAVE_V5_SIZE

    $magic = [string](Get-MapVal -Map $State -Key "Magic" -Default "")
    $magicBytes = [System.Text.Encoding]::ASCII.GetBytes($magic)
    if ($magicBytes.Length -ne 4) {
        throw [System.ArgumentException]::new("SaveGameData Magic must be exactly 4 ASCII bytes (got '$magic').")
    }
    [Array]::Copy($magicBytes, 0, $buf, 0, 4)

    Write-Int32LE  -Buf $buf -Offset 4  -Value ([int](Get-MapVal -Map $State -Key "Version" -Default 0))
    Write-UInt32LE -Buf $buf -Offset 8  -Value ([uint32](Get-MapVal -Map $State -Key "PlayTimeSeconds" -Default 0))
    Write-Int32LE  -Buf $buf -Offset 12 -Value ([int](Get-MapVal -Map $State -Key "CurrentMap" -Default 0))
    Write-Int32LE  -Buf $buf -Offset 16 -Value ([int](Get-MapVal -Map $State -Key "PlayerTx" -Default 0))
    Write-Int32LE  -Buf $buf -Offset 20 -Value ([int](Get-MapVal -Map $State -Key "PlayerTy" -Default 0))
    Write-Int32LE  -Buf $buf -Offset 24 -Value ([int](Get-MapVal -Map $State -Key "PlayerDir" -Default 0))
    Write-Int32LE  -Buf $buf -Offset 28 -Value ([int](Get-MapVal -Map $State -Key "FixedBosqueDone" -Default 0))
    Write-Int32LE  -Buf $buf -Offset 32 -Value ([int](Get-MapVal -Map $State -Key "GymTrainer1Done" -Default 0))
    Write-Int32LE  -Buf $buf -Offset 36 -Value ([int](Get-MapVal -Map $State -Key "GymTrainer2Done" -Default 0))
    Write-Int32LE  -Buf $buf -Offset 40 -Value ([int](Get-MapVal -Map $State -Key "GymLeaderDefeated" -Default 0))
    Write-Int32LE  -Buf $buf -Offset 44 -Value ([int](Get-MapVal -Map $State -Key "HasEarthBadge" -Default 0))

    $psBase = 48
    $ps = Get-MapVal -Map $State -Key "PlayerState" -Default @{}
    $team = Get-MapVal -Map $ps -Key "Team" -Default @()

    for ($i = 0; $i -lt 6; $i++) {
        if ($i -ge $team.Count -or $null -eq $team[$i]) { continue }
        $p = $team[$i]
        $po = $psBase + ($i * 732)

        Write-Int32LE     -Buf $buf -Offset ($po + 0)  -Value ([int](Get-MapVal -Map $p -Key "Id" -Default 0))
        Write-FixedString -Buf $buf -Offset ($po + 4)  -Size 32 -Text ([string](Get-MapVal -Map $p -Key "Name" -Default ""))
        Write-Int32LE     -Buf $buf -Offset ($po + 36) -Value ([int](Get-MapVal -Map $p -Key "Type1" -Default 0))
        Write-Int32LE     -Buf $buf -Offset ($po + 40) -Value ([int](Get-MapVal -Map $p -Key "Type2" -Default 0))
        Write-Int32LE     -Buf $buf -Offset ($po + 44) -Value ([int](Get-MapVal -Map $p -Key "Level" -Default 0))

        $gStr = [string](Get-MapVal -Map $p -Key "Gender" -Default "")
        if (-not [string]::IsNullOrEmpty($gStr)) {
            $buf[$po + 48] = [byte]([int][char]$gStr[0] -band 0xFF)
        }
        # +49..+51 remain 0x00 (3-byte C struct alignment pad)

        Write-Int32LE -Buf $buf -Offset ($po + 52) -Value ([int](Get-MapVal -Map $p -Key "MaxHp" -Default 0))
        Write-Int32LE -Buf $buf -Offset ($po + 56) -Value ([int](Get-MapVal -Map $p -Key "CurrentHp" -Default 0))
        Write-Int32LE -Buf $buf -Offset ($po + 60) -Value ([int](Get-MapVal -Map $p -Key "Attack" -Default 0))
        Write-Int32LE -Buf $buf -Offset ($po + 64) -Value ([int](Get-MapVal -Map $p -Key "Defense" -Default 0))
        Write-Int32LE -Buf $buf -Offset ($po + 68) -Value ([int](Get-MapVal -Map $p -Key "Agility" -Default 0))
        Write-Int32LE -Buf $buf -Offset ($po + 72) -Value ([int](Get-MapVal -Map $p -Key "BattleAgility" -Default 0))
        Write-Int32LE -Buf $buf -Offset ($po + 76) -Value ([int](Get-MapVal -Map $p -Key "CurrentExp" -Default 0))
        Write-Int32LE -Buf $buf -Offset ($po + 80) -Value ([int](Get-MapVal -Map $p -Key "MaxExp" -Default 0))

        $moves = Get-MapVal -Map $p -Key "Moves" -Default @()
        for ($m = 0; $m -lt 4; $m++) {
            if ($m -ge $moves.Count -or $null -eq $moves[$m]) { continue }
            $mv = $moves[$m]
            $mo = $po + 84 + ($m * 160)
            Write-Int32LE     -Buf $buf -Offset ($mo + 0)  -Value ([int](Get-MapVal -Map $mv -Key "Id" -Default 0))
            Write-FixedString -Buf $buf -Offset ($mo + 4)  -Size 32 -Text ([string](Get-MapVal -Map $mv -Key "Name" -Default ""))
            Write-Int32LE     -Buf $buf -Offset ($mo + 36) -Value ([int](Get-MapVal -Map $mv -Key "Type" -Default 0))
            Write-Int32LE     -Buf $buf -Offset ($mo + 40) -Value ([int](Get-MapVal -Map $mv -Key "Power" -Default 0))
            Write-Int32LE     -Buf $buf -Offset ($mo + 44) -Value ([int](Get-MapVal -Map $mv -Key "CurrentPp" -Default 0))
            Write-Int32LE     -Buf $buf -Offset ($mo + 48) -Value ([int](Get-MapVal -Map $mv -Key "MaxPp" -Default 0))
            Write-Int32LE     -Buf $buf -Offset ($mo + 52) -Value ([int](Get-MapVal -Map $mv -Key "InfinitePp" -Default 0))
            Write-Int32LE     -Buf $buf -Offset ($mo + 56) -Value ([int](Get-MapVal -Map $mv -Key "LearnLevel" -Default 0))
            Write-Int32LE     -Buf $buf -Offset ($mo + 60) -Value ([int](Get-MapVal -Map $mv -Key "Effect" -Default 0))
            Write-FixedString -Buf $buf -Offset ($mo + 64) -Size 96 -Text ([string](Get-MapVal -Map $mv -Key "Description" -Default ""))
        }

        Write-Int32LE -Buf $buf -Offset ($po + 724) -Value ([int](Get-MapVal -Map $p -Key "NumMoves" -Default 0))
        Write-Int32LE -Buf $buf -Offset ($po + 728) -Value ([int](Get-MapVal -Map $p -Key "SpriteId" -Default 0))
    }

    Write-Int32LE -Buf $buf -Offset ($psBase + 4392) -Value ([int](Get-MapVal -Map $ps -Key "TeamCount" -Default 0))
    Write-Int32LE -Buf $buf -Offset ($psBase + 4396) -Value ([int](Get-MapVal -Map $ps -Key "ActiveIdx" -Default 0))
    Write-Int32LE -Buf $buf -Offset ($psBase + 4400) -Value ([int](Get-MapVal -Map $ps -Key "Credits" -Default 0))

    $bag = Get-MapVal -Map $ps -Key "Bag" -Default @()
    for ($b = 0; $b -lt 3; $b++) {
        if ($b -ge $bag.Count -or $null -eq $bag[$b]) { continue }
        $it = $bag[$b]
        $bo = $psBase + 4404 + ($b * 108)
        Write-Int32LE     -Buf $buf -Offset ($bo + 0)   -Value ([int](Get-MapVal -Map $it -Key "Type" -Default 0))
        Write-FixedString -Buf $buf -Offset ($bo + 4)   -Size 32 -Text ([string](Get-MapVal -Map $it -Key "Name" -Default ""))
        Write-FixedString -Buf $buf -Offset ($bo + 36)  -Size 64 -Text ([string](Get-MapVal -Map $it -Key "Description" -Default ""))
        Write-Int32LE     -Buf $buf -Offset ($bo + 100) -Value ([int](Get-MapVal -Map $it -Key "Count" -Default 0))
        Write-Int32LE     -Buf $buf -Offset ($bo + 104) -Value ([int](Get-MapVal -Map $it -Key "Price" -Default 0))
    }

    Write-Int32LE -Buf $buf -Offset 4776 -Value ([int](Get-MapVal -Map $State -Key "PlayerGender" -Default 0))
    Write-Int32LE -Buf $buf -Offset 4780 -Value ([int](Get-MapVal -Map $State -Key "GiraloloDone" -Default 0))

    $care = Get-MapVal -Map $State -Key "CareStats" -Default @()
    for ($c = 0; $c -lt 6; $c++) {
        if ($c -ge $care.Count -or $null -eq $care[$c]) { continue }
        $cs = $care[$c]
        $co = 4784 + ($c * 12)
        Write-Int32LE -Buf $buf -Offset ($co + 0) -Value ([int](Get-MapVal -Map $cs -Key "Hunger" -Default 0))
        Write-Int32LE -Buf $buf -Offset ($co + 4) -Value ([int](Get-MapVal -Map $cs -Key "Hygiene" -Default 0))
        Write-Int32LE -Buf $buf -Offset ($co + 8) -Value ([int](Get-MapVal -Map $cs -Key "Affection" -Default 0))
    }

    $full = [System.IO.Path]::GetFullPath($Path)
    $parent = [System.IO.Path]::GetDirectoryName($full)
    if (-not [string]::IsNullOrWhiteSpace($parent)) {
        [void][System.IO.Directory]::CreateDirectory($parent)
    }

    $tmp = $full + ".tmp"
    try {
        $fs = [System.IO.File]::Open($tmp, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
        try {
            $fs.Write($buf, 0, $buf.Length)
            $fs.Flush($true)
        }
        finally {
            $fs.Dispose()
        }

        if (Test-Path -LiteralPath $full -PathType Leaf) {
            [System.IO.File]::Replace($tmp, $full, [NullString]::Value)
        }
        else {
            [System.IO.File]::Move($tmp, $full)
        }
    }
    finally {
        if (Test-Path -LiteralPath $tmp -PathType Leaf) {
            Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue | Out-Null
        }
    }
}

function Read-SaveV5File {
    param(
        [Parameter(Mandatory=$true)][string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new("Save file not found: '$Path'")
    }

    $bytes = [System.IO.File]::ReadAllBytes($Path)
    if ($bytes.Length -ne $script:SAVE_V5_SIZE) {
        throw [System.IO.InvalidDataException]::new("Invalid SaveGameData V5 size: expected $($script:SAVE_V5_SIZE) bytes, got $($bytes.Length) bytes.")
    }

    $magic = [System.Text.Encoding]::ASCII.GetString($bytes, 0, 4)
    if ($magic -cne $script:SAVE_V5_MAGIC) {
        throw [System.IO.InvalidDataException]::new("Invalid SaveGameData V5 magic: expected 'AOCP', got '$magic'.")
    }

    $version = [BitConverter]::ToInt32($bytes, 4)
    if ($version -ne $script:SAVE_V5_VERSION) {
        throw [System.IO.InvalidDataException]::new("Unsupported SaveGameData version: expected 5, got $version.")
    }

    $psBase = 48
    $team = New-Object System.Collections.ArrayList
    for ($i = 0; $i -lt 6; $i++) {
        $po = $psBase + ($i * 732)
        $gByte = $bytes[$po + 48]
        $gender = if ($gByte -eq 0) { "" } else { [string][char]$gByte }

        $moves = New-Object System.Collections.ArrayList
        for ($m = 0; $m -lt 4; $m++) {
            $mo = $po + 84 + ($m * 160)
            [void]$moves.Add(@{
                Id          = [BitConverter]::ToInt32($bytes, $mo + 0)
                Name        = Read-FixedString -Buf $bytes -Offset ($mo + 4) -Size 32
                Type        = [BitConverter]::ToInt32($bytes, $mo + 36)
                Power       = [BitConverter]::ToInt32($bytes, $mo + 40)
                CurrentPp   = [BitConverter]::ToInt32($bytes, $mo + 44)
                MaxPp       = [BitConverter]::ToInt32($bytes, $mo + 48)
                InfinitePp  = [BitConverter]::ToInt32($bytes, $mo + 52)
                LearnLevel  = [BitConverter]::ToInt32($bytes, $mo + 56)
                Effect      = [BitConverter]::ToInt32($bytes, $mo + 60)
                Description = Read-FixedString -Buf $bytes -Offset ($mo + 64) -Size 96
            })
        }

        [void]$team.Add(@{
            Id            = [BitConverter]::ToInt32($bytes, $po + 0)
            Name          = Read-FixedString -Buf $bytes -Offset ($po + 4) -Size 32
            Type1         = [BitConverter]::ToInt32($bytes, $po + 36)
            Type2         = [BitConverter]::ToInt32($bytes, $po + 40)
            Level         = [BitConverter]::ToInt32($bytes, $po + 44)
            Gender        = $gender
            MaxHp         = [BitConverter]::ToInt32($bytes, $po + 52)
            CurrentHp     = [BitConverter]::ToInt32($bytes, $po + 56)
            Attack        = [BitConverter]::ToInt32($bytes, $po + 60)
            Defense       = [BitConverter]::ToInt32($bytes, $po + 64)
            Agility       = [BitConverter]::ToInt32($bytes, $po + 68)
            BattleAgility = [BitConverter]::ToInt32($bytes, $po + 72)
            CurrentExp    = [BitConverter]::ToInt32($bytes, $po + 76)
            MaxExp        = [BitConverter]::ToInt32($bytes, $po + 80)
            Moves         = $moves.ToArray()
            NumMoves      = [BitConverter]::ToInt32($bytes, $po + 724)
            SpriteId      = [BitConverter]::ToInt32($bytes, $po + 728)
        })
    }

    $bag = New-Object System.Collections.ArrayList
    for ($b = 0; $b -lt 3; $b++) {
        $bo = $psBase + 4404 + ($b * 108)
        [void]$bag.Add(@{
            Type        = [BitConverter]::ToInt32($bytes, $bo + 0)
            Name        = Read-FixedString -Buf $bytes -Offset ($bo + 4) -Size 32
            Description = Read-FixedString -Buf $bytes -Offset ($bo + 36) -Size 64
            Count       = [BitConverter]::ToInt32($bytes, $bo + 100)
            Price       = [BitConverter]::ToInt32($bytes, $bo + 104)
        })
    }

    $care = New-Object System.Collections.ArrayList
    for ($c = 0; $c -lt 6; $c++) {
        $co = 4784 + ($c * 12)
        [void]$care.Add(@{
            Hunger    = [BitConverter]::ToInt32($bytes, $co + 0)
            Hygiene   = [BitConverter]::ToInt32($bytes, $co + 4)
            Affection = [BitConverter]::ToInt32($bytes, $co + 8)
        })
    }

    return @{
        Magic             = $magic
        Version           = $version
        PlayTimeSeconds   = [BitConverter]::ToUInt32($bytes, 8)
        CurrentMap        = [BitConverter]::ToInt32($bytes, 12)
        PlayerTx          = [BitConverter]::ToInt32($bytes, 16)
        PlayerTy          = [BitConverter]::ToInt32($bytes, 20)
        PlayerDir         = [BitConverter]::ToInt32($bytes, 24)
        FixedBosqueDone   = [BitConverter]::ToInt32($bytes, 28)
        GymTrainer1Done   = [BitConverter]::ToInt32($bytes, 32)
        GymTrainer2Done   = [BitConverter]::ToInt32($bytes, 36)
        GymLeaderDefeated = [BitConverter]::ToInt32($bytes, 40)
        HasEarthBadge     = [BitConverter]::ToInt32($bytes, 44)
        PlayerState       = @{
            Team      = $team.ToArray()
            TeamCount = [BitConverter]::ToInt32($bytes, $psBase + 4392)
            ActiveIdx = [BitConverter]::ToInt32($bytes, $psBase + 4396)
            Credits   = [BitConverter]::ToInt32($bytes, $psBase + 4400)
            Bag       = $bag.ToArray()
        }
        PlayerGender      = [BitConverter]::ToInt32($bytes, 4776)
        GiraloloDone      = [BitConverter]::ToInt32($bytes, 4780)
        CareStats         = $care.ToArray()
    }
}
