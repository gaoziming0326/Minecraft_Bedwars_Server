$ErrorActionPreference = "Stop"
$root = if ($PSScriptRoot) { Split-Path -Parent $PSScriptRoot } else { (Get-Location).Path }
$javac = "D:\MCLDownload\ext\jre-v64-220420\jdk22\bin\javac.exe"
$jarTool = "D:\MCLDownload\ext\jre-v64-220420\jdk22\bin\jar.exe"
$classes = Join-Path $root "velocity-hub\build\classes"
$out = Join-Path $root "velocity-hub\build"
$velJar = Join-Path $root "velocity\velocity-3.5.1-615.jar"

if (-not (Test-Path $velJar)) { Write-Host "NO velocity jar"; exit 1 }

if (Test-Path $classes) { Remove-Item $classes -Recurse -Force }
New-Item -ItemType Directory -Force -Path $classes | Out-Null

$sources = Get-ChildItem -Path (Join-Path $root "velocity-hub\src\main\java\com\bedwars\hub") -Filter "*.java" | ForEach-Object { $_.FullName }

& $javac --release 17 -encoding UTF-8 -cp $velJar -d $classes $sources
if ($LASTEXITCODE -ne 0) { Write-Host "COMPILE FAILED"; exit 1 }
Write-Host "COMPILE OK"

Copy-Item (Join-Path $root "velocity-hub\src\main\resources\velocity-plugin.json") (Join-Path $classes "velocity-plugin.json") -Force
& $jarTool cf (Join-Path $out "Hub.jar") -C $classes .
if ($LASTEXITCODE -ne 0) { Write-Host "PACKAGING FAILED"; exit 1 }
Write-Host "PACKAGED: $out\Hub.jar"
