# BedWars2023 × Minecraft 1.21.11 — 本地构建与部署说明

> 本文档记录：为什么选 BedWars2023、本地如何构建出支持 1.21.11 的 jar、构建过程中踩的坑与绕过方法、部署方式。
> 构建日期：2026-10-21　构建机：Windows 11（中国电信网络，全程国内镜像）

---

## 一、结论

| 项目 | 内容 |
|---|---|
| 插件来源 | [tomkeuper/BedWars2023](https://github.com/tomkeuper/BedWars2023) `development` 分支（GPL-3.0，BedWars1058 社区分支） |
| 版本 | 6.0.1-SNAPSHOT（本地 git tag `v6.0.0` 推导） |
| 1.21.11 支持 | ✅ 内置 `versionsupport_v1_21_r7`，启动日志 `NMS version: v1_21_R7` |
| 产物 | `dist/BedWars2023-6.0.1-1.21.11.jar`（10.5 MB，依赖已内置，无需联网下载） |
| 必要依赖 | **TAB ≥ 5.0.0**（本次使用 6.2.1，`dist/TAB-6.2.1.jar`） |
| 许可证 | GPL-3.0：私有服自用无限制；对外分发需附带源码 |

为什么不是上游 BedWars1058：上游版本支持模块只到 `v1_20_R4`（官方最高 1.21.4），**没有任何 v1_21 模块**；BedWars2023 分支已实现 `case "1.21.11": nmsVersion = "v1_21_R7"`，是现成移植。

---

## 二、构建环境

| 组件 | 版本/路径 |
|---|---|
| Gradle | 9.0.0（腾讯云镜像 `mirrors.cloud.tencent.com/gradle/gradle-9.0.0-bin.zip`，原仓库要求 9.0.0-rc-2） |
| 运行 Gradle 的 JDK | JDK 22（`D:\MCLDownload\ext\jre-v64-220420\jdk22`） |
| 工具链 JDK | **JDK 21**（华为云镜像 `mirrors.huaweicloud.com/openjdk/21.0.2/...`，解压到 `tools/jdk21`） |
| Git | 便携版（npmmirror `registry.npmmirror.com/-/binary/git-for-windows/`），仅用于生成版本号 |
| 源码 | ghfast 镜像下载 `development` 分支 zip |
| Spigot NMS 依赖 | `repo.codemc.io/repository/nms`（`org.spigotmc:spigot:1.21.11-R0.2-SNAPSHOT`） |

---

## 三、构建步骤（`rebuild.ps1` 可一键复现）

1. **准备源码与 git 仓库**（版本号来自 git tag）
   ```powershell
   git init; git add -A; git commit -m "local build"; git tag v6.0.0
   ```
2. **精简 settings.gradle**：只保留 3 个模块（省去 10 个旧版本模块约 1GB+ 的 Spigot NMS 下载）
   ```groovy
   include ':bedwars-api'
   include ':bedwars-plugin'
   include ':versionsupport_common'
   ```
3. **`bedwars-plugin/build.gradle` 两处修改**
   - `versions` 列表只保留 `':versionsupport_common'`
   - 去掉 `id 'dev.racci.slimjar'`，把 `slim` 依赖改成 `implementation`（依赖直接打包，避免运行时下载）
   - 删除 `slimJar {}` 块与相关 `mustRunAfter`
4. **`BedWars.java` 打补丁**：SlimJar 注入失败不再中断启动
   ```java
   } catch (IOException | ReflectiveOperationException | URISyntaxException | NoSuchAlgorithmException | RuntimeException e) {
       this.getLogger().warning("SlimJar 运行时依赖注入跳过（依赖已打包在内）: " + e);
   }
   ```
5. **构建（必须 `--no-daemon`，守护进程会导致 r7 模块类路径解析失败）**
   ```powershell
   .\gradlew.bat :bedwars-plugin:shadowJar -x test --no-daemon
   # 产物: bedwars-plugin/build/libs/BedWars-6.0.1-SNAPSHOT.jar  (10.5 MB)
   ```
6. **手动编译 r7 模块并注入**
   - 用 javac `@argfile`（避免命令行过长、路径用正斜杠）
   - 类路径顺序关键：**spigot-1.21.11 → spigot-api-1.21.11 → bedwars-api → versionsupport_common → 其余 Gradle 缓存 jar**（顺序错了会命中旧版 spigot-api，报 `Tag.ITEMS_HEAD_ARMOR` 找不到）
   ```powershell
   javac @build\r7args.txt        # --release 21，输出 build\r7classes
   jar uf BedWars-6.0.1-1.21.11.jar -C build\r7classes .
   ```
   注入后校验：jar 内应含 13 个 `v1_21_R7` 类。

---

## 四、部署

1. 把 `dist/BedWars2023-6.0.1-1.21.11.jar` 和 `dist/TAB-6.2.1.jar` 放进 `plugins/`
2. 启动服务端
3. **首次启动会自我重启一次**：BedWars2023 检测到 TAB 未配置时会写入 `plugins/TAB/config.yml` 并请求重启（Windows 下因没有 `start.sh` 会直接停服）→ **手动再启动一次**即可，之后不再触发
4. 成功标志（控制台）：
   ```
   [BedWars2023] NMS version: v1_21_R7
   [BedWars2023] TAB Version: 6.2.1
   [BedWars2023] TAB Features: Scoreboard: true ...
   ```

---

## 五、注意事项 / 后续

- 本 jar **只含 1.21.11 的版本模块**（为了省 1GB+ 依赖下载）；如需支持 1.8–1.21.8 服务端，需恢复全部模块重新构建
- 客户端 1.8 连入 1.21.11 服务端仍由 ViaVersion/ViaRewind 负责，与本插件无关
- 竞技场（Arena）需要**进游戏**用插件自带的 setup 向导创建：生成世界 → 摆床/生成器/商店/NPC → 保存。无法从我们自研插件的 `.bwmap` 导入
- 与本插件无关、可继续沿用的组件：`/hub`（Velocity 插件）、Floodgate（BE_ 前缀）、OCM（禁盾/禁格挡）、Via 系列
- 原自研 BedWars 插件已归档到 `BedWars-1.21.11/server/plugins-disabled/`，可随时切回
- GPL-3.0：修改后如对外分发，需提供对应源码
