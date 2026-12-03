# AI 重建提示词（可直接复制给其他 AI）

> 用法：把下面整段内容发给任意具备**文件读写 + 命令执行**能力的 AI（如 Claude Code、Cursor Agent、Codex CLI），它就能在本地从零重建这套 BedWars 服务器网络。

---

## 提示词正文（从这里开始复制）

你是一名 Minecraft 服务器运维工程师。请在**当前 Windows 机器**上从零重建一套 Minecraft 起床战争服务器网络，并与以下规格完全一致。请分阶段执行、每阶段结束自检，遇到失败先诊断再重试。

### 一、最终目标

一套"大厅 → 游戏大厅 → 独立房间"的 BedWars 网络：

```
Java 客户端 ─┐
             ├─► Velocity 代理 (25577)
基岩客户端 ─┘        │
   │                 ├─► 网络大厅 (25566, RCON 25576)
   └─► Geyser (19132)├─► 游戏大厅 (25567, RCON 25568)
                     └─► 房间 (25601/25604/25607, RCON 25602/25605/25608)
                             岛屿 / 峡谷 / 高塔（每图一个独立 Paper 进程）
```

流程：进服 → 游戏大厅（手持指南针右键打开选图 GUI）→ 点图 → 跳转独立房间 → 落地等待区 → 游戏结束回大厅。

### 二、环境要求

- Windows 10/11，PowerShell 5.1+，8GB+ 可用内存
- **Java 21**（Paper 用）与 **Java 25**（Velocity 4.x 用），两者都要
- 可用端口：25566/25567/25577/25601/25602/25604/25605/25607/25608 (TCP)、19132 (UDP)
- 可访问 GitHub / Modrinth / PaperMC 下载源（国内可先配镜像或用代理）

### 三、组件与版本（必须匹配，否则会出现协议/兼容问题）

| 组件 | 版本 | 说明 |
|---|---|---|
| Paper | 1.21.11 build 132 | 所有 Paper 服务端 |
| Velocity | **4.3.0**（需 Java 25）| 原生支持 Java 版 26.3 协议；若只能用 Java 21，则用 Velocity 3.5.1 + 代理层 ViaVersion |
| Geyser | **2.12.1**（standalone）| 基岩桥接，支持基岩 26.60 |
| Floodgate | 2.2.5+ | 基岩玩家前缀 `BE_`，**所有服务端 + 代理必须使用同一份 key.pem** |
| ViaVersion / ViaBackwards / ViaRewind | 5.12.2 / 5.12.2 / 4.2.0 | 跨版本；放 Paper 端（不要同时放代理和 Paper，避免双重翻译） |
| TAB | 6.2.1 | BedWars 插件硬依赖 |
| OldCombatMechanics | 2.7.0 | 禁盾牌格挡、关横扫/攻速 |
| Screaming BedWars | **0.2.44** | 推荐；原生支持 1.21.11，商店是标准箱子 GUI，基岩可点 |
| （可选替代）BedWars2023 | 6.0.1 自建 | 注意：`BUNGEE` 模式需要 BungeeCord 版 BedWarsProxy，Velocity 用不了，请改用 `MULTIARENA` 模式 |

### 四、目录结构（全部放在 `C:\BedWars\` 下）

```
BedWars/
├─ server/            主服（可不用，保留给单服模式）
├─ lobby/             网络大厅        25566 / RCON 25576
├─ bwlobby/           游戏大厅        25567 / RCON 25568
├─ rooms/bedwars-1/   房间：岛屿      25601 / RCON 25602
├─ rooms/bedwars-2/   房间：峡谷      25604 / RCON 25605
├─ rooms/bedwars-3/   房间：高塔      25607 / RCON 25608
├─ velocity/          代理           25577
├─ geyser/            基岩桥接        19132/UDP
├─ shared/
│  ├─ base/           Paper jar + libraries + versions + cache（用 junction 给各服复用，省磁盘）
│  └─ plugins/        lobby / room 两套插件 jar（硬链接到各服）
├─ tools/             rcon-port.js、rcon-batch.js、build-arena.js、scan-map.py
├─ node/              node 运行时（AutoServer 停服脚本需要）
├─ setup.ps1          初始化：建链接、复制 jar、同意 EULA、改 AutoServer 路径
├─ start-all.bat      启动 大厅+BW大厅+代理+基岩
└─ stop-all.bat       RCON 干净停服
```

### 五、逐服务器搭建

对 **lobby / bwlobby / rooms/bedwars-1..3** 每个目录：

1. 下载 `paper-1.21.11-132.jar`，首次运行前写 `eula.txt`（`eula=true`）
2. `server.properties` 关键项：
```properties
server-port=<该服端口>
online-mode=false
level-name=world
level-type=minecraft\:flat
generator-settings={"layers"\:[],"biome"\:"minecraft\:plains"}   # 虚空世界
enable-rcon=true
rcon.port=<该服 RCON 端口>
rcon.password=<强随机密码，不要提交>
```
3. `config/paper-global.yml` 中开启 Velocity 转发：
```yaml
proxies:
  velocity:
    enabled: true
    online-mode: true
    secret: '<与 velocity/forwarding.secret 完全相同>'
```
4. 放入插件：Floodgate、ViaVersion、ViaBackwards、ViaRewind、TAB、（房间还要 BedWars）、以及自研插件：
   - `bwlobby/plugins/BwLobbySelector.jar`（选图 GUI）
   - `rooms/*/plugins/RoomAutoJoin.jar`（进房自动 `/bw join`）
5. 大厅世界：由 `Lobby` 插件自动搭建平台与传送门；首次启动前删除 `plugins/Lobby/built.yml` 才会重建

### 六、Velocity 代理

`velocity/velocity.toml`：

```toml
bind = "0.0.0.0:25577"
online-mode = false
player-info-forwarding-mode = "modern"
forwarding-secret-file = "forwarding.secret"

[servers]
lobby = "127.0.0.1:25566"
bwlobby = "127.0.0.1:25567"
bedwars-1 = "127.0.0.1:25601"
bedwars-2 = "127.0.0.1:25604"
bedwars-3 = "127.0.0.1:25607"
try = ["bwlobby", "lobby"]
```

- 生成密钥：32 字节随机 → Base64 写入 `velocity/forwarding.secret`，并同步到所有 Paper 的 `paper-global.yml`
- 插件：`floodgate-velocity.jar`、（可选）`AutoServer.jar`（按需启停房间）、`Hub.jar`（`/hub` 返回大厅）、代理层 ViaVersion（**仅当代理版本低于客户端协议时**）

### 七、自研插件（源码在本仓库）

| 插件 | 目录 | 作用 |
|---|---|---|
| BwLobbySelector | `bwlobby-plugin/` | 进游戏大厅发指南针；右键打开 27 格 GUI；点击用 BungeeCord `Connect` 插件消息跳转房间 |
| RoomAutoJoin | `room-plugin/` | 玩家进房后延迟 20 tick 执行 `/bw join <arena>` |
| LobbyPlugin | `lobby-plugin/` | 网络大厅平台/传送门搭建 |
| HubPlugin | `velocity-hub/` | Velocity 上 `/hub` 回大厅 |

编译方法（无 Maven 时）：`javac --release 21 -cp "<paper.jar>;<libraries/**/*.jar>" -d out src/**/*.java`，再把 `plugin.yml` 一起 `jar cf`。

### 八、竞技场（以 Hypixel 地图为例，4 队）

把地图世界文件夹放到 `rooms/bedwars-2/canyon/`（`level-name=canyon`），清空 `plugins/BedWars2023/Cache/*.zip`。

用 `/bw admin <arena> ...`（Screaming BedWars）或 `/bw setupArena`（BedWars2023）在游戏内设置，参考坐标（该地图实测）：

| 队伍 | 床 | 出生点 | 商店 | 升级 |
|---|---|---|---|---|
| 红(北) | `0,75,-78` | `0,75,-81` | `3,75,-78` | `-3,75,-78` |
| 绿(南) | `0,75,77` | `0,75,80` | `-3,75,77` | `3,75,77` |
| 黄(西) | `-78,75,0` | `-81,75,0` | `-78,75,-3` | `-78,75,3` |
| 蓝(东) | `77,75,0` | `80,75,0` | `77,75,3` | `77,75,-3` |

- 地图地面 y=74，站位 y=75，等待区在地图自带出生岛（约 y=148）
- 钻石生成器在四角 `(±60,77,±60)`；绿宝石在 `(17,81,-17)`、`(-17,81,17)`
- 每队人数 `maxInTeam`、最少开局 `minPlayers` 按需设置；单人测试用 `/bw start debug`
- 没有现成坐标时，可用仓库 `tools/scan-map.py` 扫描世界 region 文件自动找床（支持新旧 Anubis/Anvil 格式）

### 九、基岩版（Geyser + NetherNet）

`geyser/config.yml` 关键项（NetherNet 单 UDP 端口方案，适合只有 2 个穿透端口的场景）：

```yaml
bedrock:
  port: 19132
  webrtc-port: 0          # 复用 19132
  transport: nethernet
  signaling:
    mode: nxs             # 外部信令，不占本地 TCP 端口
    nxs:
      token: ''
      endpoint: https://agent.warden.cloud
    advertise-addresses: ["<你的穿透域名>:<UDP 公网端口>"]
```

- 启动后日志会打印 `Players can join at https://xxx.wdn.gg`，玩家用该域名进服
- 该实例需要在 Warden 面板认领，否则约 24 小时后失效
- 若本地有 TCP 19132 可用，也可改 `signaling.mode: builtin`
- 必须给 Geyser 放行 UDP 19132（以及穿透映射），且 `advertise-addresses` 必须写**公网可达**地址

### 十、启动与停止

`start-all.bat`：依次启动 lobby → bwlobby → velocity（Java 25）→ geyser，间隔 4~6 秒。
`stop-all.bat`：用 RCON 逐服 `stop`（`node tools\rcon-port.js <rcon端口> stop`），再结束 velocity 与 geyser 进程。

### 十一、验证清单（全部通过才算完成）

1. `netstat`/端口检查：25566/25567/25577/25601/25604/25607 TCP + 19132 UDP 均监听
2. Java 客户端连 25577 → 进游戏大厅 → 指南针右键 GUI 打开 → 点图能跳转
3. 房间内 `/bw start debug` 能开局；能**捡铁/金**；能**打开商店各分类**并购买
4. 基岩客户端连 `xxx.wdn.gg` → 能进服 → 同上流程
5. 破坏床、死亡重生、旁观、`/hub` 回大厅均正常
6. 重启整机后 `start-all.bat` 仍能恢复（世界与配置未损坏）

### 十二、必须避开的坑（按重要性排序）

1. **Floodgate key.pem 不一致**：代理与所有后端必须同一份，否则基岩玩家被踢
2. **Velocity secret 不匹配**：Paper 报 `unknown data in login hostname` 或 `IP forwarding` 错误
3. **BedWars2023 的 BUNGEE 模式**在 Velocity 下不可用（需要 BungeeCord 版 BWProxy）→ 用 `MULTIARENA` + 自研 RoomAutoJoin
4. **代理 + 后端同时装 Via** 会造成双重协议翻译，导致商店点击/物品拾取失效 → 只保留一层
5. **Paper 世界生成器**：`level-type` 只在**新建世界**时生效；已有世界要改生成器需重建世界或编辑 level.dat
6. **BedWars 世界缓存**：BedWars2023 用 `plugins/BedWars2023/Cache/<map>.zip` 还原世界，改地图后必须先删缓存再重启，否则改动被覆盖
7. **等待区落点**：`lobbyLoc`/`waiting.Loc` 必须指向真实存在的方块上方，否则玩家卡墙或掉虚空
8. **客户端 26.x（Java/Bedrock）**：需要服务端协议链正确（Velocity 4.x 原生 26.3 + 后端 Via，或全链路升级到 26.x）
9. **AutoServer 自动关服**会把刚连上的玩家踢掉 → 房间设 `autoShutdownDelay = 0` 或手动常驻
10. **不要提交**：`forwarding.secret`、`*.pem`、`server.properties`、`ops.json`、世界存档、日志

### 十三、安全

- 所有密钥/密码在本机生成，不写入仓库
- `.gitignore` 至少覆盖：`**/server.properties`、`**/*.pem`、`**/forwarding.secret`、`**/world/**`、`**/logs/**`、`**/*.jar`
- RCON 密码用随机值，定期轮换

### 十四、参考

- 仓库：`https://github.com/gaoziming0326/Minecraft_Bedwars_Server`（源码、脚本、文档、模板）
- 文档：`docs/产物说明.md`、`docs/架构-独立房间.md`、`docs/BedWars2023构建部署.md`、`docs/发布包与Release.md`
- 发布包：Release `v1.0.0` 的 `BedWars-1.21.11-release.zip`

请按阶段执行并在每阶段结束时报告：已完成项、验证方式、遇到的问题与解决方式。
