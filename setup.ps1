# setup.ps1 - 上线部署准备
# 1) 把配置里写死的绝对路径改成当前实际路径
# 2) 重新建立 shared 共享链接（versions/libraries/cache/paper.jar/.paper-remapped 去重）
# 用法：双击 setup.bat（或 powershell -ExecutionPolicy Bypass -File setup.ps1）
# 每次把整个文件夹移动到新位置/新机器后，运行一次即可。

$ErrorActionPreference = "Stop"
$base = (Get-Item $PSScriptRoot).FullName.TrimEnd('\')
Write-Host "======================================================"
Write-Host " BedWars Live 部署配置脚本"
Write-Host " 当前文件夹: $base"
Write-Host "======================================================"

# ---------- 1. 查找 Java ----------
$java = $null
if ($env:JAVA_HOME) { $cand = Join-Path $env:JAVA_HOME "bin\java.exe"; if (Test-Path $cand) { $java = $cand } }
if (-not $java) {
    # 优先高版本 JDK：Paper 1.21.x 需要 Java 21+（jdk17 无法运行）
    foreach ($p in @(
        "D:\MCLDownload\ext\jre-v64-220420\jdk22\bin\java.exe",
        "D:\MCLDownload\ext\jre-v64-220420\jdk21\bin\java.exe",
        "C:\Program Files\Eclipse Adoptium\jdk-21*\bin\java.exe",
        "C:\Program Files\Eclipse Adoptium\jdk-22*\bin\java.exe",
        "C:\Program Files\Java\jdk-2*\bin\java.exe",
        "C:\Program Files\Microsoft\jdk-2*\bin\java.exe",
        "C:\Program Files\Zulu\jdk-2*\bin\java.exe",
        "C:\Program Files\Eclipse Adoptium\*\bin\java.exe",
        "C:\Program Files\Java\*\bin\java.exe",
        "C:\Program Files\Microsoft\jdk-*\bin\java.exe",
        "C:\Program Files\Zulu\*\bin\java.exe"
    )) {
        $m = Get-ChildItem $p -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch 'jdk1[0-9]\\' } | Select-Object -First 1
        if ($m) { $java = $m.FullName; break }
    }
}
if (-not $java) { $w = Get-Command java -ErrorAction SilentlyContinue; if ($w) { $java = $w.Source } }
if (-not $java) {
    Write-Host "[错误] 找不到 Java。请先安装 JDK 21+（https://adoptium.net/）并设置 JAVA_HOME 或加入 PATH。" -ForegroundColor Red
    exit 1
}
Write-Host "[OK] Java: $java"

# ---------- 2. 改写 AutoServer 配置里的绝对路径 ----------
$cfg = Join-Path $base "velocity\plugins\autoserver\config.toml"
if (Test-Path $cfg) {
    $content = [System.IO.File]::ReadAllText($cfg)
    $oldBase = "C:\Users\Administrator\Documents\BedWars-Live"
    $oldJava = "D:\MCLDownload\ext\jre-v64-220420\jdk22\bin\java.exe"
    $changed = $false
    if ($content.Contains($oldBase)) { $content = $content.Replace($oldBase, $base); $changed = $true }
    if ($content.Contains($oldJava)) { $content = $content.Replace($oldJava, $java); $changed = $true }
    if ($changed) {
        [System.IO.File]::WriteAllText($cfg, $content, (New-Object System.Text.UTF8Encoding($false)))
        Write-Host "[OK] 已改写 autoserver\config.toml 路径"
    } else { Write-Host "[OK] autoserver\config.toml 无需改写" }
}

# ---------- 3. 建立 shared 共享链接（磁盘去重） ----------
function New-Link([string]$link, [string]$target, [string]$type) {
    # 若已存在：
    #   - 类型正确（Junction/HardLink）-> 保留
    #   - 物理目录/普通文件（复制工具把链接展开成实体）-> 删除后重建
    if (Test-Path $link) {
        $item = Get-Item $link -Force
        if ($item.LinkType -eq $type) { return }
        Write-Host "[链接] 移除展开的实体并重建: $link"
        if ($item.PSIsContainer) { Remove-Item $link -Recurse -Force } else { Remove-Item $link -Force }
    }
    $dir = Split-Path $link -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    if ($type -eq 'Junction') {
        cmd /c mklink /J "`"$link`"" "`"$target`"" | Out-Null
    } else {
        cmd /c mklink /H "`"$link`"" "`"$target`"" | Out-Null
    }
    Write-Host "[OK] ${type}: $link"
}

$shared = Join-Path $base "shared"
if (Test-Path (Join-Path $shared "base")) {
    Write-Host "---- 重建共享链接（去重）----"
    # 主服 server + 房间
    $targets = @("server", "lobby")
    foreach ($n in 2..10) { $targets += "instances\bedwars-$n" }
    foreach ($t in $targets) {
        $dir = Join-Path $base $t
        if (-not (Test-Path $dir)) { continue }
        New-Link (Join-Path $dir "versions") (Join-Path $shared "base\versions") 'Junction'
        New-Link (Join-Path $dir "libraries") (Join-Path $shared "base\libraries") 'Junction'
        New-Link (Join-Path $dir "cache") (Join-Path $shared "base\cache") 'Junction'
        New-Link (Join-Path $dir "paper-1.21.11-132.jar") (Join-Path $shared "base\paper-1.21.11-132.jar") 'HardLink'
        # 房间共享 remap 缓存（主服不共享——它多了 OCM）
        if ($t -like "instances*") {
            New-Link (Join-Path $dir "plugins\.paper-remapped") (Join-Path $shared "rooms-remap") 'Junction'
        }
    }
    # 确保房间共享 remap 目录存在
    $rr = Join-Path $shared "rooms-remap"
    if (-not (Test-Path $rr)) { New-Item -ItemType Directory -Force -Path $rr | Out-Null }
} else {
    Write-Host "[警告] 未找到 shared\base（本次跳过链接重建）"
}

Write-Host ""
Write-Host "================ 完成 ================"
Write-Host " 接下来：双击 start-all.bat 启动全部服务"
Write-Host " Java 客户端连接: <本机IP>:25577"
Write-Host " 基岩版客户端连接: <本机IP>:19132 (UDP)"
Write-Host " 需要开放防火墙端口: TCP 25577、UDP 19132"
Write-Host "======================================"
