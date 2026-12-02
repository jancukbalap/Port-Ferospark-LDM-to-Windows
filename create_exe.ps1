$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$BuildRoot = Join-Path $ProjectRoot "build\windows"
$BuildVenv = Join-Path $BuildRoot "venv"
$Python = Join-Path $BuildVenv "Scripts\python.exe"
$DistDir = Join-Path $ProjectRoot "dist"
$IconSource = Join-Path $ProjectRoot "icons\linux-downloader-256.png"
$IconFile = Join-Path $BuildRoot "ferospark-ldm.ico"

if (-not (Get-Command py -ErrorAction SilentlyContinue)) {
    throw "Python Launcher 'py' was not found. Install Python 3.10+ and enable the Python Launcher."
}

New-Item -ItemType Directory -Force -Path $BuildRoot, $DistDir | Out-Null

if (-not (Test-Path $Python)) {
    & py -3 -m venv $BuildVenv
    if ($LASTEXITCODE -ne 0) {
        throw "Could not create the build virtual environment."
    }
}

& $Python -m pip install --upgrade pip
if ($LASTEXITCODE -ne 0) {
    throw "Could not upgrade pip in the build environment."
}

& $Python -m pip install -r (Join-Path $ProjectRoot "packaging\requirements.txt") pyinstaller pillow
if ($LASTEXITCODE -ne 0) {
    throw "Could not install the application or build dependencies."
}

$env:LDM_ICON_SOURCE = $IconSource
$env:LDM_ICON_OUTPUT = $IconFile
& $Python -c "from PIL import Image; import os; Image.open(os.environ['LDM_ICON_SOURCE']).save(os.environ['LDM_ICON_OUTPUT'], format='ICO', sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])"
if ($LASTEXITCODE -ne 0) {
    throw "Could not create the Windows application icon."
}
Remove-Item Env:\LDM_ICON_SOURCE
Remove-Item Env:\LDM_ICON_OUTPUT

$PyInstallerArgs = @(
    "--noconfirm",
    "--clean",
    "--onefile",
    "--windowed",
    "--name", "FerosparkLDM",
    "--icon", $IconFile,
    "--add-data", "$(Join-Path $ProjectRoot 'assets');assets",
    "--add-data", "$(Join-Path $ProjectRoot 'icons');icons",
    "--add-data", "$(Join-Path $ProjectRoot 'fonts');fonts",
    "--collect-all", "curl_cffi",
    "--collect-all", "yt_dlp",
    "--hidden-import", "PyQt6.QtSvg",
    "--distpath", $DistDir,
    "--workpath", (Join-Path $BuildRoot "pyinstaller-work"),
    "--specpath", $BuildRoot,
    (Join-Path $ProjectRoot "download_manager.py")
)

& $Python -m PyInstaller @PyInstallerArgs
if ($LASTEXITCODE -ne 0) {
    throw "PyInstaller failed to build FerosparkLDM.exe."
}

Write-Host ""
Write-Host "Build complete: $(Join-Path $DistDir 'FerosparkLDM.exe')"
Write-Host "FFmpeg and Deno are external tools and must be installed separately for full functionality."