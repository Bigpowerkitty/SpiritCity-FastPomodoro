param(
    [ValidateSet('Install', 'Restore', 'Status')]
    [string]$Action = 'Status',
    [string]$GamePath = '',
    [string]$BackupPath = ''
)

$ErrorActionPreference = 'Stop'

$ControllerDiskOffset = [int64]86087680
$ControllerSlotSize = 16384
$ControllerBlockSizeOffset = 872609
$ControllerMetaOffset = 5441717
$ControllerOriginalCompressedSize = 14596
$ControllerPatchedCompressedSize = 14624
$ControllerOriginalIoHash = '96cc76d69d430a73ab7fb5e63f5d4006a6f2b213'
$ControllerPatchedIoHash = 'fdbba01125dcbbe2e0e2912b4bd0bfd0f94e9171'
$ControllerOriginalSlotSha256 = '7CA518EE68B5CA0EBD69F91A144D539B89374745B9F8BA5959AA719872062E84'
$ControllerPatchedSlotSha256 = '3EF1086D4DC56B4F90214991538131ECC14090596C906F7C40DD6CE767931C21'

$SectionDiskOffset = [int64]86896640
$SectionSlotSize = 16384
$SectionBlockSizeOffset = 873749
$SectionMetaOffset = 5366549
$SectionOriginalCompressedSize = 9481
$SectionPatchedCompressedSize = 9434
$SectionOriginalIoHash = 'f6031b2bccea69b1baa9418d72767699ee7fe993'
$SectionPatchedIoHash = '9d99eab144b173cd4e5055b41a726ac0dc3d854f'
$SectionOriginalSlotSha256 = '37C174A253F6932079E73FDF7EC949F5A3BE86B4575322C115610D5DB17FD136'
$SectionPatchedSlotSha256 = '058E5BE21D67512140C8AC327D906FBD5B48C80C0700A74290216D51B3F680BB'

$BackupRoot = if ($BackupPath) { $BackupPath } else { Join-Path $env:LOCALAPPDATA 'SpiritCityFastPomodoroMod\Backup-v1' }

function Find-GameRoot {
    param([string]$RequestedPath)

    $candidates = New-Object System.Collections.Generic.List[string]
    if ($RequestedPath) { $candidates.Add($RequestedPath) }

    $steamRoots = New-Object System.Collections.Generic.List[string]
    $defaultSteam = Join-Path ${env:ProgramFiles(x86)} 'Steam'
    if ($defaultSteam) { $steamRoots.Add($defaultSteam) }
    try {
        $registrySteam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath
        if ($registrySteam) { $steamRoots.Add($registrySteam) }
    } catch {}

    foreach ($steamRoot in $steamRoots | Select-Object -Unique) {
        $candidates.Add((Join-Path $steamRoot 'steamapps\common\Spirit City Lofi Sessions'))
        $vdf = Join-Path $steamRoot 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $vdf) {
            $text = [IO.File]::ReadAllText($vdf)
            foreach ($match in [regex]::Matches($text, '"path"\s+"([^"]+)"')) {
                $library = $match.Groups[1].Value -replace '\\\\', '\'
                $candidates.Add((Join-Path $library 'steamapps\common\Spirit City Lofi Sessions'))
            }
        }
    }

    foreach ($candidate in $candidates | Select-Object -Unique) {
        if (-not $candidate) { continue }
        $resolved = $candidate
        if ((Split-Path $resolved -Leaf) -eq 'Paks') {
            $resolved = Split-Path (Split-Path (Split-Path $resolved -Parent) -Parent) -Parent
        }
        $paks = Join-Path $resolved 'SpiritCity\Content\Paks'
        if ((Test-Path -LiteralPath (Join-Path $paks 'SpiritCity-Windows.utoc')) -and
            (Test-Path -LiteralPath (Join-Path $paks 'SpiritCity-Windows.ucas'))) {
            return (Resolve-Path -LiteralPath $resolved).Path
        }
    }
    throw 'Spirit City was not found. Use -GamePath to specify the game directory.'
}

function Assert-GameClosed {
    $running = Get-Process SpiritCity, SpiritCity-Win64-Shipping -ErrorAction SilentlyContinue
    if ($running) { throw 'Close Spirit City before installing or restoring the mod.' }
}

function Read-Range {
    param([string]$Path, [int64]$Offset, [int]$Count)
    $stream = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
    try {
        $buffer = New-Object byte[] $Count
        $stream.Position = $Offset
        $read = $stream.Read($buffer, 0, $Count)
        if ($read -ne $Count) { throw "Short read: $read/$Count" }
        return $buffer
    } finally { $stream.Dispose() }
}

function Write-Range {
    param([string]$Path, [int64]$Offset, [byte[]]$Data)
    $stream = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::Read)
    try {
        $stream.Position = $Offset
        $stream.Write($Data, 0, $Data.Length)
        $stream.Flush($true)
    } finally { $stream.Dispose() }
}

function Get-BytesSha256 {
    param([byte[]]$Data)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return (($sha.ComputeHash($Data) | ForEach-Object { $_.ToString('X2') }) -join '') }
    finally { $sha.Dispose() }
}

function Convert-HexToBytes {
    param([string]$Hex)
    $result = New-Object byte[] ($Hex.Length / 2)
    for ($i = 0; $i -lt $result.Length; $i++) {
        $result[$i] = [Convert]::ToByte($Hex.Substring($i * 2, 2), 16)
    }
    return $result
}

function Get-U24LE {
    param([byte[]]$Data, [int]$Offset)
    return [int]$Data[$Offset] + [int]$Data[$Offset + 1] * 256 + [int]$Data[$Offset + 2] * 65536
}

function Set-U24LE {
    param([byte[]]$Data, [int]$Offset, [int]$Value)
    $Data[$Offset] = [byte]($Value -band 0xff)
    $Data[$Offset + 1] = [byte](($Value -shr 8) -band 0xff)
    $Data[$Offset + 2] = [byte](($Value -shr 16) -band 0xff)
}

function Get-HexRange {
    param([byte[]]$Data, [int]$Offset, [int]$Count)
    return (($Data[$Offset..($Offset + $Count - 1)] | ForEach-Object { $_.ToString('x2') }) -join '')
}

function Apply-XorPatch {
    param([byte[]]$Original, [byte[]]$Patch)
    if ($Original.Length -ne $Patch.Length) { throw 'XOR patch length mismatch.' }
    $result = New-Object byte[] $Original.Length
    for ($i = 0; $i -lt $Original.Length; $i++) { $result[$i] = $Original[$i] -bxor $Patch[$i] }
    return $result
}

function Get-InstallState {
    param([byte[]]$Toc)
    $controllerSize = Get-U24LE $Toc $ControllerBlockSizeOffset
    $sectionSize = Get-U24LE $Toc $SectionBlockSizeOffset
    $controllerHash = Get-HexRange $Toc $ControllerMetaOffset 20
    $sectionHash = Get-HexRange $Toc $SectionMetaOffset 20

    if ($controllerSize -eq $ControllerOriginalCompressedSize -and
        $sectionSize -eq $SectionOriginalCompressedSize -and
        $controllerHash -eq $ControllerOriginalIoHash -and
        $sectionHash -eq $SectionOriginalIoHash) { return 'Original' }

    if ($controllerSize -eq $ControllerPatchedCompressedSize -and
        $sectionSize -eq $SectionPatchedCompressedSize -and
        $controllerHash -eq $ControllerPatchedIoHash -and
        $sectionHash -eq $SectionPatchedIoHash) { return 'Installed' }

    return 'Unsupported'
}

$root = Find-GameRoot $GamePath
$paks = Join-Path $root 'SpiritCity\Content\Paks'
$tocPath = Join-Path $paks 'SpiritCity-Windows.utoc'
$ucasPath = Join-Path $paks 'SpiritCity-Windows.ucas'
$toc = [IO.File]::ReadAllBytes($tocPath)
$state = Get-InstallState $toc

if ($Action -eq 'Status') {
    Write-Output "Game directory: $root"
    Write-Output "Mod status: $state"
    exit 0
}

Assert-GameClosed
New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null
$backupToc = Join-Path $BackupRoot 'SpiritCity-Windows.utoc.original'
$backupController = Join-Path $BackupRoot 'controller-slot.original.bin'
$backupSection = Join-Path $BackupRoot 'pomodorov2-section-slot.original.bin'

if ($Action -eq 'Restore') {
    if (-not (Test-Path -LiteralPath $backupToc) -or
        -not (Test-Path -LiteralPath $backupController) -or
        -not (Test-Path -LiteralPath $backupSection)) {
        throw "Complete backup not found: $BackupRoot"
    }
    Write-Range $ucasPath $ControllerDiskOffset ([IO.File]::ReadAllBytes($backupController))
    Write-Range $ucasPath $SectionDiskOffset ([IO.File]::ReadAllBytes($backupSection))
    Copy-Item -LiteralPath $backupToc -Destination $tocPath -Force
    Write-Output 'Restored the original Spirit City container.'
    exit 0
}

if ($state -eq 'Installed') {
    Write-Output 'The mod is already installed.'
    exit 0
}
if ($state -ne 'Original') {
    throw 'Unsupported game version or conflicting container mod. Verify the game files in Steam first.'
}

$controllerOriginal = Read-Range $ucasPath $ControllerDiskOffset $ControllerSlotSize
$sectionOriginal = Read-Range $ucasPath $SectionDiskOffset $SectionSlotSize
if ((Get-BytesSha256 $controllerOriginal) -ne $ControllerOriginalSlotSha256) { throw 'Controller data does not match the supported version.' }
if ((Get-BytesSha256 $sectionOriginal) -ne $SectionOriginalSlotSha256) { throw 'PomodoroV2 data does not match the supported version.' }

$controllerXor = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'payload\controller-slot.xor'))
$sectionXor = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'payload\pomodorov2-section-slot.xor'))
$controllerPatched = Apply-XorPatch $controllerOriginal $controllerXor
$sectionPatched = Apply-XorPatch $sectionOriginal $sectionXor
if ((Get-BytesSha256 $controllerPatched) -ne $ControllerPatchedSlotSha256) { throw 'Controller patch verification failed.' }
if ((Get-BytesSha256 $sectionPatched) -ne $SectionPatchedSlotSha256) { throw 'PomodoroV2 patch verification failed.' }

if (-not (Test-Path -LiteralPath $backupToc)) { [IO.File]::WriteAllBytes($backupToc, $toc) }
if (-not (Test-Path -LiteralPath $backupController)) { [IO.File]::WriteAllBytes($backupController, $controllerOriginal) }
if (-not (Test-Path -LiteralPath $backupSection)) { [IO.File]::WriteAllBytes($backupSection, $sectionOriginal) }

$patchedToc = [byte[]]$toc.Clone()
Set-U24LE $patchedToc $ControllerBlockSizeOffset $ControllerPatchedCompressedSize
(Convert-HexToBytes $ControllerPatchedIoHash).CopyTo($patchedToc, $ControllerMetaOffset)
Set-U24LE $patchedToc $SectionBlockSizeOffset $SectionPatchedCompressedSize
(Convert-HexToBytes $SectionPatchedIoHash).CopyTo($patchedToc, $SectionMetaOffset)

try {
    Write-Range $ucasPath $ControllerDiskOffset $controllerPatched
    Write-Range $ucasPath $SectionDiskOffset $sectionPatched
    [IO.File]::WriteAllBytes($tocPath, $patchedToc)
} catch {
    Write-Range $ucasPath $ControllerDiskOffset $controllerOriginal
    Write-Range $ucasPath $SectionDiskOffset $sectionOriginal
    [IO.File]::WriteAllBytes($tocPath, $toc)
    throw
}

Write-Output 'Installed: login/todo 5000 XP, Pomodoro 50000 XP, and 60x PomodoroV2 timer.'
Write-Output "Original backup: $BackupRoot"
