$ErrorActionPreference = "Stop"
$root = if ($PSScriptRoot) { Split-Path -Parent $PSScriptRoot } else { (Get-Location).Path }
$javac = "D:\MCLDownload\ext\jre-v64-220420\jdk22\bin\javac.exe"
$jarTool = "D:\MCLDownload\ext\jre-v64-220420\jdk22\bin\jar.exe"
$classes = Join-Path $root "lobby-plugin\build\classes"
$out = Join-Path $root "lobby-plugin\build"

$serverJar = Get-ChildItem (Join-Path $root "server\versions") -Recurse -Filter "paper-*.jar" -ErrorAction SilentlyContinue |
    Sort-Object Length -Descending | Select-Object -First 1
if (-not $serverJar) { Write-Host "NO server jar"; exit 1 }
$libs = Get-ChildItem (Join-Path $root "server\libraries") -Recurse -Filter "*.jar" -ErrorAction SilentlyContinue
$cp = $serverJar.FullName + ';' + (($libs | ForEach-Object { $_.FullName }) -join ';')

if (Test-Path $classes) { Remove-Item $classes -Recurse -Force }
New-Item -ItemType Directory -Force -Path $classes | Out-Null

$sources = Get-ChildItem -Path (Join-Path $root "lobby-plugin\src\main\java\com\bedwars\lobby") -Filter "*.java" | ForEach-Object { $_.FullName }

& $javac --release 17 -encoding UTF-8 -cp $cp -d $classes $sources
if ($LASTEXITCODE -ne 0) { Write-Host "COMPILE FAILED"; exit 1 }
Write-Host "COMPILE OK"

Copy-Item (Join-Path $root "lobby-plugin\src\main\resources\plugin.yml") (Join-Path $classes "plugin.yml") -Force
& $jarTool cf (Join-Path $out "Lobby.jar") -C $classes .
if ($LASTEXITCODE -ne 0) { Write-Host "PACKAGING FAILED"; exit 1 }
Write-Host "PACKAGED: $out\Lobby.jar"
