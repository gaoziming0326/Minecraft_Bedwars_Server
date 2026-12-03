# 发布包（Release）说明与发布步骤

> 目标：任何人下载 zip → 解压 → 运行 `setup.ps1` → 双击 `start-all.bat` 即可使用。

---

## 1. 发布包信息

| 项 | 值 |
|---|---|
| 文件名 | `BedWars-1.21.11-release.zip` |
| 本地路径 | `C:\Users\Administrator\Documents\BedWars-1.21.11-release.zip` |
| 大小 | 394 MB |
| SHA256 | `5AE08CAD69323E1C1281D7B2A0BF3DFE8F8570DF42756B5D8A9EDB31F8354E9F` |
| 打包时间 | 2026-10-25 |
| 内容 | 网络大厅 + BW 专用大厅 + 3 个独立房间（岛屿/峡谷/高塔）+ Velocity + Geyser(含网易扩展) + 共享运行库 + 初始化/启动/停止脚本 + 使用说明 |

### 包内结构
```
BedWars-release/
├─ setup.ps1               一键初始化：建共享链接、复制插件、同意 EULA、重写 AutoServer 路径、探测 Java
├─ start-all.bat           启动 大厅 + BW大厅 + Velocity + Geyser
├─ stop-all.bat            RCON 干净停服 + 结束代理/基岩
├─ README-使用说明.md       面向使用者的完整说明
├─ shared/base/           paper jar + libraries + versions + cache（5 个服共享，链接复用）
├─ shared/plugins/{lobby,bwlobby,room}/  三套插件 jar（硬链接到各服）
├─ servers/lobby/         网络大厅 25566
├─ servers/bwlobby/       BW 专用大厅 25567（含 BwLobbySelector 选择器）
├─ servers/rooms/bedwars-{1,2,3}/  独立房间 25601/25604/25607
├─ servers/velocity/      代理 25577（含 AutoServer/Hub）
├─ servers/geyser/        Geyser 2.12.0（RakNet UDP 19132 + NetherNet UDP 19133/TCP 19132）
└─ node/                  AutoServer 停服脚本所需 node 运行时
```

### 已在真机验证（解压到 `D:\rel-test` 实测）
- `setup.ps1`：junction（libraries/versions/cache）+ hardlink（paper jar、插件 jar）全部创建成功，AutoServer 路径改写成功
- 解压后启动：25566 / 25567 / 25577 / 19132 全部正常监听，`Lobby` 插件与 `BwLobbySelector` 正常加载

---

## 2. 发布到 GitHub Release（两种方式）

### 方式 A：网页手动上传（最简单，无需给任何人 token）
1. 打开 https://github.com/gaoziming0326/Minecraft_Bedwars_Server/releases
2. 点 **Draft a new release**
3. Tag：`v1.0.0`（选择 "Create new tag on publish"）
4. Title：`BedWars 1.21.11 服务端 v1.0.0`
5. 说明里贴下面这段（可直接复制）
6. 把 `C:\Users\Administrator\Documents\BedWars-1.21.11-release.zip` **拖进 Assets 区域**
7. Publish release

> 注意：GitHub 单个 Release 资源上限 **2 GB**，本包 368 MB 完全没问题。

### 方式 B：我来发布（需要 token）
在 GitHub → Settings → Developer settings → **Fine-grained tokens** → Generate new token：
- Repository access：仅 `Minecraft_Bedwars_Server`
- Permissions：**Contents: Read and write**
- 有效期：7 天即可

把 token 发给我，我会：
```bash
# 创建 release
POST /repos/gaoziming0326/Minecraft_Bedwars_Server/releases
# 上传资源
POST https://uploads.github.com/repos/.../releases/<id>/assets?name=BedWars-1.21.11-release.zip
```
上传完成后我会给你下载链接并校验。

---

## 3. Release 说明文案（可直接贴）

```markdown
## BedWars 1.21.11 服务端 v1.0.0

开箱即用的 Minecraft 1.21.11 起床战争服务端（Paper + BedWars2023 + Velocity + Geyser）。

### 快速开始
1. 下载并解压 `BedWars-1.21.11-release.zip`
2. 右键 `setup.ps1` → 使用 PowerShell 运行（自动建立链接、初始化配置、探测 Java）
3. 双击 `start-all.bat`
4. Java 版连接 `本机IP:25577`，基岩版 `本机IP:19132`

### 玩法流程
网络大厅 → 传送门进入 BW 专用大厅 → 右键"选择游戏"指南针 → 选择 岛屿/峡谷/高塔 → 进入独立房间服务器开局

### 包含内容
- 3 张原创地图（岛屿/峡谷/高塔），独立房间服务器，按需自动启停
- BedWars2023（本地构建，原生支持 1.21.11，NMS v1_21_R7）
- 中文语言、已改价商店、铁1s/金6s/钻12s/绿25s 生成器
- TAB 计分板、Floodgate 基岩互通、OCM 禁盾/禁格挡、Via 1.8+ 客户端兼容
- Geyser 2.11.1 + 网易版扩展（请勿升级到 2.11.3，会破坏网易扩展）

### 运行要求
- Java 21+，Windows 10/11，建议可用内存 8GB+
- 需要放行 TCP 25577、UDP 19132

### 校验
SHA256: `5AE08CAD69323E1C1281D7B2A0BF3DFE8F8570DF42756B5D8A9EDB31F8354E9F`
```

---

## 4. 常见问题

| 问题 | 解决 |
|---|---|
| 上传 368MB 很慢 | 国内直连 GitHub 上传常见；可改用 Gitee Releases（同样支持大文件） |
| Release 资源名重复 | 修改版本号或文件名（如 `BedWars-1.21.11-release-v1.0.0.zip`） |
| 想给不同图单独开房间 | 见包内 README「新增房间」章节 |
| 想让它跑在 Linux/Mac | 需把 setup.ps1 改成 bash 版（建符号链接）；需要的话我可以补 |
