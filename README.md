# BedWars 服务器（Paper 1.21.11 + Velocity + Geyser）

一套可运行的 Minecraft 起床战争服务器网络：**大厅 → 游戏大厅 → 独立房间服务器**，支持 Java 与基岩版（Geyser/Floodgate）互通。

> 本仓库为**源代码与部署脚本**仓库，不含世界存档、插件二进制、密钥与运行时数据。

## 架构

```
Java 客户端 ─┐
             ├─► Velocity 代理 (25577)
基岩客户端 ─┘        │
   │                 ├─► 大厅服务器 (25566)        网络大厅，传送门
   └─► Geyser (19132)├─► 游戏大厅 (25567)        选择游戏（指南针 GUI）
                     └─► 房间服务器 (25601/25604/25607)
                             岛屿 / 峡谷 / 高塔 独立进程
```

- **代理**：Velocity 4.x / 3.x，负责路由、鉴权（Floodgate 基岩接入）、`/hub` 返回大厅
- **房间**：每个地图一个独立 Paper 服务端，玩家从游戏大厅选择后跳转，游戏结束回大厅
- **跨版本**：ViaVersion / ViaBackwards / ViaRewind 支持 1.8+ 客户端
- **基岩**：Geyser + Floodgate（玩家名前缀 `BE_`），支持 NetherNet（新版基岩协议）

## 目录结构

```
bwlobby-plugin/    游戏大厅选择器插件（指南针 GUI → 跳转房间）
room-plugin/       房间插件（进入房间后自动加入竞技场）
lobby-plugin/      网络大厅插件（平台搭建、传送门）
velocity-hub/      Velocity /hub 返回大厅插件
tools/             RCON / 建图 / 地图扫描等运维脚本
docs/              架构、构建部署、产物说明等文档
setup.ps1          发布包初始化脚本（建链接、复制插件、EULA）
start-all.bat      一键启动（大厅 + 游戏大厅 + 代理 + 基岩桥接）
stop-all.bat       一键停止（RCON 干净停服）
```

## 环境要求

| 项目 | 要求 |
|---|---|
| Java | 21+（Paper 1.21.11）；Velocity 4.x 需要 Java 25 |
| 系统 | Windows 10/11（脚本为 PowerShell/BAT） |
| 内存 | 建议 8 GB 以上可用 |
| 端口 | 25577/TCP（Java）、19132/UDP（基岩）、各房间端口 |

## 快速部署

1. 准备 Paper 1.21.11、Velocity、Geyser、Floodgate、Via 系列与 BedWars 插件（见 `docs/`）
2. 复制 `templates/server.properties.example` 为各服务端的 `server.properties`，**修改 RCON 密码**
3. 生成 Velocity 转发密钥（`forwarding.secret`），各 Paper 服务端配置 `velocity.enabled: true` 与相同密钥
4. 生成 Floodgate 密钥（首次启动自动生成，**不要提交到仓库**）
5. 按 `docs/架构-独立房间.md` 配置代理与房间端口
6. 启动：`start-all.bat`；停止：`stop-all.bat`

## 插件源码

### bwlobby-plugin（游戏大厅选择器）
- 玩家进入游戏大厅发放指南针，右键打开 27 格 GUI
- 点击图标通过 BungeeCord `Connect` 插件消息跳转到对应房间服务器
- 配置：`config.yml` 中 `rooms.<slot>.{server,name,material}`

### room-plugin（房间自动加入）
- 玩家进入房间服务器后自动执行 `/bw join <arena>`
- 配合 BedWars 插件的 `MULTIARENA` 模式使用

### lobby-plugin（网络大厅）
- 首次启动自动搭建大厅平台与传送门
- 平台位置、传送门目标可在配置中调整

### velocity-hub（/hub）
- 在 Velocity 上注册 `/hub` 命令，把玩家送回大厅服务器

## 运维脚本（tools/）

| 脚本 | 用途 |
|---|---|
| `rcon-port.js` | 通过 RCON 执行单条命令（`node rcon-port.js <port> <command>`） |
| `rcon-batch.js` | 单连接批量执行 RCON 命令（从文件读取） |
| `build-arena.js` | 生成标准起床战争地图的 RCON 命令序列（虚空世界） |
| `scan-map.py` | 扫描 Anvil 世界，找出床/钻石块/绿宝石块坐标 |
| `opwildcard.js` / `uuidcheck.js` | OP 与 UUID 辅助工具 |

## 安全说明

本仓库**不包含**任何密钥、密码、令牌或玩家数据。部署时请自行生成并妥善保管：

- `velocity/forwarding.secret`（Velocity 转发密钥）
- `plugins/floodgate/key.pem`（Floodgate 密钥）
- 各服务端 `server.properties` 中的 `rcon.password`
- Geyser NetherNet 信令身份（`geyser/nethernet/`）

`.gitignore` 已忽略上述文件与所有运行时数据（世界、日志、缓存、玩家数据）。

## 第三方组件

| 组件 | 许可证 |
|---|---|
| Paper / Velocity | GPL-3.0 |
| Geyser / Floodgate | MIT |
| ViaVersion / ViaBackwards / ViaRewind | GPL-3.0 |
| TAB | GPL-3.0 |
| OldCombatMechanics | GPL-3.0 |
| BedWars 插件 | 见其各自仓库 |

本仓库自有代码（`bwlobby-plugin`、`room-plugin`、`lobby-plugin`、`velocity-hub`、`tools/`）以 MIT 许可证发布，详见 `LICENSE`。

## 文档

- [产物说明](docs/产物说明.md)
- [架构 - 独立房间](docs/架构-独立房间.md)
- [BedWars 构建部署](docs/BedWars2023构建部署.md)
- [发布包与 Release](docs/发布包与Release.md)
- [旧版自研插件说明](docs/旧版自研插件README.md)
