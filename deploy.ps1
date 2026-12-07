# BedWars 1.21.11 服务端发布包 —— 依赖下载脚本
# 用途：发布包不再内置任何 Minecraft 服务端/代理/第三方插件，由本脚本在首次部署时从官方源下载。
# 用法：右键“使用 PowerShell 运行”，或在 PowerShell 中：
#   powershell -ExecutionPolicy Bypass -File .\deploy.ps1
#
# 下载来源（均为官方发布渠道）：
#   Paper        -> https://fill.papermc.io (PaperMC 官方 API)
#   Velocity     -> https://fill.papermc.io (PaperMC 官方 API)
#   Geyser       -> https://download.geysermc.org (GeyserMC 官方 API)
#   Floodgate    -> https://download.geysermc.org (GeyserMC 官方 API)
#   ViaVersion / ViaBackwards / ViaRewind / TAB -> https://api.modrinth.com
#   AutoServer   -> https://github.com/Artificial-720/AutoServer (GitHub Releases)
#
# 说明：本包仅自带本项目自己的配置、世界、脚本，以及自建的 BedWars2023（GPLv3，源码见仓库）。
#       所有第三方服务端与插件均由使用者从官方源下载，遵循各自许可证。

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
Write-Host "=== BedWars 发布包依赖下载 ===" -ForegroundColor Cyan
Write-Host "目录: $root"

$UA = @{ "User-Agent" = "BedWars-Deploy/1.0 (github.com/gaoziming0326/Minecraft_Bedwars_Server)" }

function Get-Json([string]$Url) {
    return Invoke-RestMethod -Uri $Url -Headers $UA -TimeoutSec 60
}

function Download-File([string]$Url, [string]$Dest, [string]$Sha256 = $null, [int]$Retry = 3) {
    $dir = Split-Path -Parent $Dest
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    for ($i = 1; $i -le $Retry; $i++) {
        try {
            Write-Host "  下载 $(Split-Path $Dest -Leaf) ..." -NoNewline
            $tmp = "$Dest.part"
            $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
            if ($curl) {
                & curl.exe -L --fail --retry 2 --connect-timeout 20 --max-time 3600 -o $tmp $Url
                if ($LASTEXITCODE -ne 0) { throw "curl 退出码 $LASTEXITCODE" }
            } else {
                Invoke-WebRequest -Uri $Url -OutFile $tmp -Headers $UA -TimeoutSec 3600
            }
            if ($Sha256) {
                $got = (Get-FileHash $tmp -Algorithm SHA256).Hash.ToLower()
                if ($got -ne $Sha256.ToLower()) { throw "SHA256 校验失败: $got" }
            }
            Move-Item $tmp $Dest -Force
            $mb = [math]::Round((Get-Item $Dest).Length / 1MB, 1)
            Write-Host " OK ($mb MB)" -ForegroundColor Green
            return
        } catch {
            Write-Host " 失败: $($_.Exception.Message)" -ForegroundColor Yellow
            if ($i -eq $Retry) { throw "无法下载 $Url" }
            Start-Sleep -Seconds (3 * $i)
        }
    }
}

# ---------- 0. 目录 ----------
$dirs = @(
    "shared\base\cache", "shared\base\libraries", "shared\base\versions",
    "shared\plugins\lobby", "shared\plugins\bwlobby", "shared\plugins\room",
    "servers\velocity\plugins", "servers\geyser"
)
foreach ($d in $dirs) { New-Item -ItemType Directory -Force -Path (Join-Path $root $d) | Out-Null }

# ---------- 1. Paper ----------
Write-Host "`n[1/7] Paper 1.21.11" -ForegroundColor Cyan
$paperFile = "shared\base\paper-1.21.11-132.jar"
if (Test-Path (Join-Path $root $paperFile)) {
    Write-Host "  已存在，跳过"
} else {
    $builds = Get-Json "https://fill.papermc.io/v3/projects/paper/versions/1.21.11/builds"
    $b = $builds | Where-Object { $_.id -eq 132 } | Select-Object -First 1
    if (-not $b) { $b = $builds | Select-Object -First 1 }
    $dl = $b.downloads.PSObject.Properties["server:default"].Value
    Download-File $dl.url (Join-Path $root $paperFile) $dl.checksums.sha256
}

# ---------- 2. Velocity ----------
Write-Host "`n[2/7] Velocity 4.3.0 (build 44)" -ForegroundColor Cyan
$velocityFile = "servers\velocity\velocity-4.3.0-44.jar"
if (Test-Path (Join-Path $root $velocityFile)) {
    Write-Host "  已存在，跳过"
} else {
    $vbuilds = Get-Json "https://fill.papermc.io/v3/projects/velocity/versions/4.3.0/builds"
    $vb = $vbuilds | Where-Object { $_.id -eq 44 } | Select-Object -First 1
    if (-not $vb) { $vb = $vbuilds | Select-Object -First 1 }
    $vdl = $vb.downloads.PSObject.Properties[0].Value
    Download-File $vdl.url (Join-Path $root $velocityFile) $vdl.checksums.sha256
}

# ---------- 3. Geyser ----------
Write-Host "`n[3/7] Geyser 2.12.1 (standalone)" -ForegroundColor Cyan
$geyserFile = "servers\geyser\Geyser.jar"
if (Test-Path (Join-Path $root $geyserFile)) {
    Write-Host "  已存在，跳过"
} else {
    $gv = Get-Json "https://download.geysermc.org/v2/projects/geyser/versions/2.12.1/builds"
    $gb = ($gv.builds | Measure-Object -Maximum).Maximum
    $gu = "https://download.geysermc.org/v2/projects/geyser/versions/2.12.1/builds/$gb/downloads/standalone"
    Download-File $gu (Join-Path $root $geyserFile)
}

# ---------- 4. Floodgate ----------
Write-Host "`n[4/7] Floodgate 2.2.5 (spigot + velocity)" -ForegroundColor Cyan
function Get-Floodgate([string]$Type) {
    $fv = Get-Json "https://download.geysermc.org/v2/projects/floodgate/versions/2.2.5/builds"
    $fb = ($fv.builds | Measure-Object -Maximum).Maximum
    return "https://download.geysermc.org/v2/projects/floodgate/versions/2.2.5/builds/$fb/downloads/$Type"
}
$fgSpigot = Join-Path $root "shared\plugins\room\floodgate-spigot.jar"
if (-not (Test-Path $fgSpigot)) {
    Download-File (Get-Floodgate "spigot") $fgSpigot
    foreach ($set in "lobby", "bwlobby") {
        Copy-Item $fgSpigot (Join-Path $root "shared\plugins\$set\floodgate-spigot.jar") -Force
    }
} else { Write-Host "  已存在，跳过" }
$fgVelocity = Join-Path $root "servers\velocity\plugins\floodgate-velocity.jar"
if (-not (Test-Path $fgVelocity)) { Download-File (Get-Floodgate "velocity") $fgVelocity } else { Write-Host "  velocity 版已存在，跳过" }

# ---------- 5. ViaVersion 系列 + TAB（Modrinth）----------
Write-Host "`n[5/7] ViaVersion / ViaBackwards / ViaRewind / TAB" -ForegroundColor Cyan
function Get-ModrinthFile([string]$Slug, [string]$Loader = "paper") {
    $q = "https://api.modrinth.com/v2/project/$Slug/version?loaders=%5B%22$Loader%22%5D&game_versions=%5B%221.21.11%22%5D"
    $list = Get-Json $q
    if (-not $list -or $list.Count -eq 0) {
        $list = Get-Json "https://api.modrinth.com/v2/project/$Slug/version?loaders=%5B%22$Loader%22%5D"
    }
    $v = $list | Select-Object -First 1
    return @{ url = $v.files[0].url; sha = $v.files[0].hashes.sha256; name = $v.files[0].filename }
}
$mods = @(
    @{ slug = "viaversion";   file = "ViaVersion.jar" },
    @{ slug = "viabackwards"; file = "ViaBackwards.jar" },
    @{ slug = "viarewind";    file = "ViaRewind.jar" }
)
foreach ($m in $mods) {
    $src = Join-Path $root "shared\plugins\room\$($m.file)"
    if (-not (Test-Path $src)) {
        $info = Get-ModrinthFile $m.slug
        Download-File $info.url $src $info.sha
    } else { Write-Host "  $($m.file) 已存在，跳过" }
    foreach ($set in "lobby", "bwlobby") {
        Copy-Item $src (Join-Path $root "shared\plugins\$set\$($m.file)") -Force
    }
}
$tab = Join-Path $root "shared\plugins\room\TAB.jar"
if (-not (Test-Path $tab)) {
    $info = Get-ModrinthFile "tab"
    Download-File $info.url $tab $info.sha
} else { Write-Host "  TAB.jar 已存在，跳过" }

# ---------- 6. AutoServer（Velocity）----------
Write-Host "`n[6/7] AutoServer (Velocity)" -ForegroundColor Cyan
$asFile = Join-Path $root "servers\velocity\plugins\AutoServer.jar"
if (-not (Test-Path $asFile)) {
    $rel = Get-Json "https://api.github.com/repos/Artificial-720/AutoServer/releases/latest"
    $asset = $rel.assets | Where-Object { $_.name -like "*velocity*.jar" } | Select-Object -First 1
    if (-not $asset) { $asset = $rel.assets | Select-Object -First 1 }
    Download-File $asset.browser_download_url $asFile
} else { Write-Host "  已存在，跳过" }

# ---------- 7. 完成 ----------
Write-Host "`n[7/7] 完成" -ForegroundColor Cyan
Write-Host @"

已下载：
  shared\base\paper-1.21.11-132.jar
  servers\velocity\velocity-4.3.0-44.jar
  servers\geyser\Geyser.jar
  shared\plugins\room\{floodgate-spigot, ViaVersion, ViaBackwards, ViaRewind, TAB}.jar
  servers\velocity\plugins\{floodgate-velocity, AutoServer}.jar

下一步：
  1) 运行 setup.ps1（建立共享链接与配置）
  2) 双击 start-all.bat

需要 Java：
  - Paper / Geyser：Java 21+
  - Velocity 4.3.0：Java 25+（首次启动前请安装，或在 start-all.bat 里指定 JAVA25_HOME）

可选插件（需手动从官方获取，本包不附带）：
  - OldCombatMechanics：https://www.spigotmc.org/resources/oldcombatmechanics.37363/
"@
