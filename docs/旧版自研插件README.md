# 起床战争插件（测试版）

一个简易的 Paper 起床战争插件：**超平坦地图、四队四床（东南西北）、资源生成器、商店、重生/淘汰、胜负判定**。

> ✅ **已验证**：使用 Paper **1.21.8-60**（Java 22）编译并实测通过 —— 插件正常加载、`/bw` 命令通过 RCON 端到端测试正常。
> 服务端当前已在本机运行中，直接用 1.21.8 客户端连 `localhost` 就能玩。

## 一、环境要求

| 项目 | 要求 |
|------|------|
| JDK | 17 以上（推荐 21；Paper 1.21.x 服务端必须用 Java 21） |
| 服务端 | Paper 1.20.5 ~ 1.21.x（测试推荐 1.21.8） |
| 测试世界 | 超平坦（flat），本插件会在地图中心四方向自动生成基地和床 |

> 你机器上已经有的 JDK：
> - `D:\MCLDownload\ext\jre-v64-220420\jdk22`（22，可跑 1.21.x 服务端）
> - `E:\资料\kobe\U盘backup\Game\mc\java\java21`（21，推荐）
> - `D:\MCLDownload\ext\jre-v64-220420\jdk17`（17，只能跑 1.20.4 及以下）

## 二、目录结构

```
BedWars\
├── build.bat          # 一键编译打包（不需要 Maven）
├── run.bat            # 一键启动超平坦 Paper 测试服务端
├── pom.xml            # （可选）以后想用 Maven 构建用这个
├── README.md
├── server\            # 放 Paper 服务端 jar，服务端数据也在这里
│   ├── paper-1.21.8-xxx.jar   ← 你下载的服务端
│   └── plugins\                # 编译好的 BedWars.jar 会自动复制到这里
└── src\main\
    ├── java\com\bedwars\       # 插件源码
    └── resources\              # plugin.yml / config.yml
```

## 三、构建步骤

1. **下载 Paper 服务端**（只需一个文件）：
   - 打开 <https://papermc.io/downloads>，选版本 **1.21.8**，下载 `paper-1.21.8-xxx.jar`
   - 放到 `BedWars\server\` 文件夹里
   - （也可以下载其他 1.21.x 或 1.20.x 版本，代码兼容）

2. **双击运行 `build.bat`**：
   - 自动找本机 javac、自动找 server 里的 paper jar 作为编译依赖
   - 编译成功后生成 `build\BedWars.jar` 并复制到 `server\plugins\BedWars.jar`

3. **双击运行 `run.bat`** 启动测试服务端：
   - 自动接受 EULA、自动写超平坦 `server.properties`
   - 第一次启动较慢，看到 `Done (xx.xxxs)!` 就成功了
   - 本机测试用：客户端（1.21.8）在多人游戏里填 `localhost` 即可进入

## 四、怎么玩（测试流程）

1. 至少 **2 名玩家** 进服后输入 `/bw join`（也可以先 `/bw team red` 选队）
2. 人数够了自动倒计时 10 秒开始；或管理员输入 `/bw start` 立即开始
3. 游戏开始后每人自动传送到自己队伍的基地：
   - 红队北、蓝队南、绿队西、黄队东，基地有一张本队颜色的床
   - 出生点在床后面，**床就是你的重生点**
4. 玩法：
   - **保护自己的床**：床被摧毁后阵亡就无法重生（变旁观者）
   - **摧毁其他三队的床**：跑到对方基地拆床（只能拆床和玩家放的方块，拆不了地图）
   - **资源**：基地附近的铁矿/金矿点会自动掉铁锭/金锭，地图中心掉钻石
   - **商店**：输入 `/bw shop`，用铁锭/金锭/钻石买羊毛、剑、弓、金苹果、末影珍珠、砖块等
   - **胜利条件**：最后还剩一支有床或有人存活的队伍获胜

常用命令：

| 命令 | 说明 |
|------|------|
| `/bw join` | 加入游戏 |
| `/bw team <红\|蓝\|绿\|黄>` | 选择队伍（red/blue/green/yellow） |
| `/bw shop` | 打开商店 |
| `/bw list` | 查看各队状态 |
| `/bw leave` | 离开 |
| `/bw start` / `/bw stop` | 管理员：开始/结束 |
| `/bw setlobby` | 管理员：把当前位置设为大本营/大厅 |

## 五、单人快速测试（可选）

把 `server\plugins\BedWars\config.yml` 里的 `min-players` 改成 `1`，重启后单人 `/bw join` → `/bw start` 即可开始（结束后因为只有一队存活会直接判胜，属正常）。

## 六、配置说明（config.yml）

| 配置项 | 默认 | 说明 |
|--------|------|------|
| `world` | 空 | 游戏世界名；空则用 `/bw start` 时第一个玩家所在的世界 |
| `center-x / center-z` | 0 / 0 | 地图中心坐标 |
| `base-distance` | 40 | 基地离中心的距离（方块） |
| `game.min-players` | 2 | 最少人数 |
| `game.max-per-team` | 4 | 每队上限 |
| `game.countdown-seconds` | 10 | 开局倒计时 |
| `generators.iron-seconds` | 3 | 铁生成间隔 |
| `generators.gold-seconds` | 8 | 金生成间隔 |
| `generators.diamond-seconds` | 12 | 钻石生成间隔 |

## 七、常见问题

- **服务端启动报错 “Java 版本不够”**：Paper 1.21.x 需要 Java 21，确认 run.bat 用的是 java21/java22。
- **玩家进服提示版本不兼容**：客户端版本要和服务端版本匹配（1.21.8 客户端 ↔ 1.21.8 服务端）。
- **第一次启动服务端很慢/提示下载**：如果是 paperclip 引导包，首次运行会自动下载正式服务端（需要联网），等它完成即可。
- **想重新编译**：改了源码后重新双击 `build.bat`，然后重启服务端（或控制台输入 `reload`）。
- **用 RCON 远程执行命令（可选）**：本服务端已开启 RCON（端口 25575，密码 `CHANGE_ME`），可用 `tools\rcotest.js`（需要 Node.js）执行命令：
  ```
  node tools\rcotest.js
  ```
  也可以把 `server.properties` 里的 `enable-rcon` 改为 `false` 关闭。
