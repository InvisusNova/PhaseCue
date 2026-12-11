param(
    [string]$AppVersion = '',
    [switch]$RebuildFlutter
)

$ErrorActionPreference = 'Stop'
$projectRoot = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$releaseDir = Join-Path $projectRoot 'build\windows\x64\runner\Release'
$issFile = Join-Path $PSScriptRoot 'phasecue_setup.iss'

if ([string]::IsNullOrWhiteSpace($AppVersion)) {
    $pubspecPath = Join-Path $projectRoot 'pubspec.yaml'
    $versionLine = Get-Content $pubspecPath | Where-Object { $_ -match '^version:\s*([^\s+#]+)' } | Select-Object -First 1
    if ($versionLine -and $versionLine -match '^version:\s*([^\s+#]+)') {
        $AppVersion = $Matches[1]
    }
    else {
        $AppVersion = '1.1.0'
    }
}

if ($RebuildFlutter -or -not (Test-Path (Join-Path $releaseDir 'phasecue.exe'))) {
    Push-Location $projectRoot
    try {
        Write-Host 'Building Flutter Windows Release binary...'
        flutter build windows --release
        if ($LASTEXITCODE -ne 0) {
            throw "flutter build windows --release failed with exit code $LASTEXITCODE"
        }
    }
    finally {
        Pop-Location
    }
}

$isccCandidates = @(
    (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'),
    'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
    'C:\Program Files\Inno Setup 6\ISCC.exe'
)
$iscc = $isccCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) {
    $cmd = Get-Command 'ISCC.exe' -ErrorAction SilentlyContinue
    if ($cmd) { $iscc = $cmd.Source }
}
if (-not $iscc) {
    throw 'Inno Setup 6 (ISCC.exe) not found. Install it via: winget install JRSoftware.InnoSetup --scope user'
}

$crtCandidates = [System.Collections.Generic.List[string]]::new()
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (Test-Path $vswhere) {
    $vsPaths = & $vswhere -all -products * -property installationPath 2>$null
    foreach ($vsPath in $vsPaths) {
        if (-not [string]::IsNullOrWhiteSpace($vsPath)) {
            $crtCandidates.Add((Join-Path $vsPath 'VC\Redist\MSVC'))
        }
    }
}
$crtCandidates.Add('C:\Program Files\Microsoft Visual Studio\18\Community\VC\Redist\MSVC')
$crtCandidates.Add('C:\Program Files\Microsoft Visual Studio\2022\Enterprise\VC\Redist\MSVC')
$crtCandidates.Add('C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Redist\MSVC')
$crtCandidates.Add('C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Redist\MSVC')

$crtDir = $null
foreach ($base in ($crtCandidates | Select-Object -Unique)) {
    if (Test-Path $base) {
        $found = Get-ChildItem $base -Directory -Recurse -Filter 'Microsoft.VC*.CRT' -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -match '\\x64\\' } |
            Sort-Object FullName -Descending |
            Select-Object -First 1
        if ($found -and (Test-Path (Join-Path $found.FullName 'vcruntime140.dll'))) {
            $crtDir = $found.FullName
            break
        }
    }
}

$isccArgs = @(
    "/DAppVersion=$AppVersion",
    "/DReleaseDir=$releaseDir"
)
if ($crtDir) {
    Write-Host "Bundling VC++ CRT DLLs from: $crtDir"
    $isccArgs += "/DVcCrtDir=$crtDir"
}
else {
    Write-Warning 'VC++ CRT directory not auto-detected; target PCs may require Microsoft Visual C++ Redistributable.'
}
$isccArgs += $issFile

Write-Host "Running ISCC: $iscc $($isccArgs -join ' ')"
& $iscc @isccArgs
if ($LASTEXITCODE -ne 0) {
    throw "ISCC.exe failed with exit code $LASTEXITCODE"
}
