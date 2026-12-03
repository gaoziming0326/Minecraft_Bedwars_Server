# AI 从 GitHub 仓库重建提示词（复制整段发给 AI）

> 面向具备**网页抓取 + 文件读写 + 命令执行**能力的 AI。它会让 AI 自己去 GitHub 读仓库、按仓库文档重建，而不是依赖本对话。

---

```
你是一名 Minecraft 服务器运维工程师。请从 GitHub 仓库抓取资料，在本地从零重建一套 Minecraft 起床战争服务器网络，并验证可玩。

## 仓库
https://github.com/gaoziming0326/Minecraft_Bedwars_Server （public，master 分支）

## 第一步：抓取并阅读仓库（必须做，不要跳过）
1. git clone https://github.com/gaoziming0326/Minecraft_Bedwars_Server.git
2. 依次阅读以下文件，并以仓库内容为准（不要凭记忆猜版本号）：
   - README.md                     项目总览、架构、目录、环境要求
   - docs/AI重建提示词.md          完整重建规格（架构、版本、端口、每步配置、验证清单、常见坑）
   - docs/产物说明.md              各组件作用、配置说明、Geyser/NetherNet 说明
   - docs/架构-独立房间.md          代理/房间/端口的详细设计
   - docs/BedWars2023构建部署.md    插件构建（如仓库推荐 BedWars2023）
   - SECURITY.md                   哪些文件是密钥、如何生成、不能提交
   - templates/                    server.properties、velocity.toml 示例
3. 若某文件 404，尝试 GitHub 网页版或 raw.githubusercontent.com 读取；仍失败则记录并继续。

## 第二步：按仓库文档重建
严格按 docs/AI重建提示词.md 的「三、组件与版本」「四、目录结构」「五~九、逐服务器/代理/竞技场/基岩」执行。要点：
- Windows 10/11；安装 Java 21（Paper）与 Java 25（Velocity 4.x）
- 目录建议 C:\BedWars\：lobby、bwlobby、rooms\bedwars-1..3、velocity、geyser、shared、tools
- 端口：25566/25567/25577/25601/25604/25607（TCP），25602/25605/25608/25576/25568（RCON），19132/UDP（基岩）
- 从官方源下载指定版本：PaperMC API、Modrinth、GeyserMC download、GitHub Releases
- 插件源码在仓库 bwlobby-plugin/、room-plugin/、lobby-plugin/、velocity-hub/，按文档编译成 jar
- 所有密钥（forwarding.secret、floodgate key.pem、rcon 密码）自行生成，不写入仓库
- 竞技场坐标、地图相关：若仓库文档给出坐标则直接用；否则扫码/手动 `/bw admin` 设置

## 第三步：验证（每项都要实际执行并报告）
1. 端口全部监听（TCP 25566/25567/25577/25601/25604/25607 + UDP 19132）
2. Java 客户端连 25577：进游戏大厅 → 指南针 GUI → 选图 → 跳转独立房间
3. 房间内 `/bw start debug` 能开局；能捡铁/金；商店各分类能打开并购买
4. 基岩客户端（Geyser 域名或 IP:19132）能进服并完成同样流程
5. `/hub` 能回大厅；床破坏/重生/旁观正常
6. 重启后 `start-all.bat` 能恢复

## 约束
- 遇到与仓库文档冲突的信息，以仓库为准；仓库没写的，再查官方文档
- 不要提交任何密钥/密码/世界存档到 git
- 每一步失败时先诊断（看日志），修复后再继续；不要跳过验证
- 最后输出：完成的组件清单、使用的版本号、验证结果、与仓库文档的差异、遗留问题

现在开始，先报告你从仓库读到的架构与版本清单，再动手。
```

---

## 说明

- 这个提示词只让 AI 去**爬仓库**，具体细节由仓库里的 `docs/AI重建提示词.md` 承载，避免提示词过长和版本漂移
- 仓库是 public 的，AI 不需要 token 即可 clone
- 如果 AI 无法访问 GitHub，可在提示词里补一句"使用 https://ghfast.top/ 前缀代理"或让其用镜像
