# BedWars2023 在 Paper 1.21.11 上的修复记录

本项目使用自建的 BedWars2023（`tomkeuper/BedWars2023` development 分支，NMS `v1_21_R7`）。
在 1.21.11 + Velocity + 单世界（多竞技场模式）部署下，遇到并修复了以下问题。记录于此，便于复现与上游反馈。

---

## 1. 无法拾取生成器资源（铁/金）

**现象**：站在生成器上，物品可见但无法拾取；`PlayerAttemptPickupItemEvent` 触发，但 `EntityPickupItemEvent` 被取消。

**原因**：`versionsupport_common/.../utils/MainUtils.java` 的 `managePickup` 中：

```java
if (api.getServerType() == ServerType.MULTIARENA) {
    if (player.getLocation().getWorld().getName().equalsIgnoreCase(api.getLobbyWorld())) {
        return true;   // 大厅世界禁止拾取
    }
}
```

单世界部署时 **竞技场世界 == `lobbyLoc` 世界**，该判断恒为真 → 竞技场内所有拾取被取消。

**修复**：移除该判断（后续已有 `if (a == null) return false;` 兜底）。

```java
// 本地补丁：移除 MULTIARENA 下"在大厅世界就取消拾取"的判断。
Player p = (Player) player;
```

---

## 2. `/bw leave` 无效果

**现象**：执行 `/bw leave` 无报错、无传送、无移出竞技场。

**原因**：`bedwars-plugin/.../arena/Misc.java` 的 `moveToLobbyOrKick`：

```java
if (!p.getWorld().getName().equalsIgnoreCase(config.getLobbyWorldName())) {
    ... 传送 + 移出竞技场 ...
}
```

单世界部署时玩家世界 == 大厅世界 → 整个逻辑被跳过。

**修复**：改为无条件执行（`if (true)`），传送目标仍是 `lobbyLoc`。

---

## 3. 商店分类点击无效

**现象**：商店打开后点击分类图标无反应（Java 客户端同样复现）。

**原因**：`bedwars-plugin/.../shop/listeners/InventoryListener.java` 第一行：

```java
if (e.isCancelled()) return;
```

其他监听器先取消了点击事件，BedWars2023 直接跳过处理 → 分类永远不打开。

**修复**：移除该提前返回，本插件 GUI 自行处理点击与取消。

```java
// 本地补丁：不再因其它监听器提前取消而跳过
if (!(e.getWhoClicked() instanceof Player)) return;
```

> 诊断方法：装一个监听 `InventoryClickEvent` 的插件，在 `LOWEST` 与 `MONITOR` 分别记录 `isCancelled()`，即可确认"进来时未取消、处理时已取消"。

---

## 4. 地图重置失败（`Failed to unload world`）

**现象**：对局结束或中途退出后地图不还原（床被拆不会回来、方块残留）。日志：

```
Restore Adapter: Internal Restore Adapter
Failed to unload world: canyon
```

**原因**：BedWars2023 的内部还原适配器（`InternalAdapter`）通过
`Bukkit.unloadWorld(arenaWorld, false)` 卸载世界后从 `Cache/<map>.zip` 还原。
但竞技场世界就是服务器主世界（`level-name=canyon`），**Paper 不允许卸载主世界**。

**修复**：把主世界与竞技场世界分离。

```properties
# server.properties
level-name=world
level-type=minecraft\:flat
generator-settings={"layers":[],"biome":"minecraft\:plains"}
```

- 主世界 `world`：虚空世界，用于大厅（`lobbyLoc`）
- 竞技场世界 `canyon`：由插件 `WorldCreator` 加载，可正常卸载/还原

改完后日志不再出现 `Failed to unload world`，重置正常。

---

## 5. 部分队伍没有床

**现象**：开局后只有部分队伍有床。

**原因**：地图重置失败期间，被拆掉的床没有还原，世界里的床块缺失（检查发现南/西/东三个床位置是空气）。

**修复**：

1. 用控制台 `setblock` 按队伍颜色补回 4 张床（head + foot，朝向正确）
2. 删除旧的 `plugins/BedWars2023/Cache/<map>.zip`（旧快照里没有床）
3. 重启后插件基于当前世界重建缓存

---

## 6. 计分板出现 `%bw_team_5%` ~ `%bw_team_8%`

**原因**：语言文件（`Languages/messages_<lang>.yml`）的计分板模板默认写了 8 个队伍占位符；
插件只替换实际存在的队伍，4 队地图下 5~8 队占位符原样显示。

**修复**：从语言文件计分板模板中删除 `%bw_team_5%` ~ `%bw_team_8%`，并 `/bw reload`。

同时可在计分板加入个人统计（占位符已由插件支持）：

```yaml
- '&f击杀：&a%bw_kills%'
- '&f最终击杀：&a%bw_final_kills%'
- '&f拆床数：&a%bw_beds%'
```

---

## 7. 其他小问题

| 问题 | 处理 |
|---|---|
| `Enchantment.LUCK` 在 1.21.11 不存在，导致 `Misc.java` 无法编译 | 改为 `Enchantment.LUCK_OF_THE_SEA` |
| `lobbyLoc` 指向不存在的世界 → `/bw leave` 抛 `Target world cannot be null` | 指向真实存在的世界 |
| 语言目录里放 `*.bak-*` 备份会被插件当成语言加载 | 备份移出 `Languages/` 目录 |

---

## 构建方式（无 Gradle 时的单类热补丁）

```powershell
$plug = "plugins\BedWars2023-1.0.0-1.21.11.jar"
$paper = "versions\1.21.11\paper-1.21.11.jar"
$libs = Get-ChildItem "libraries" -Recurse -Filter *.jar | % FullName
$cp = (@($plug, $paper) + $libs) -join ';'
javac --release 21 -encoding UTF-8 -nowarn -proc:none -cp "@cpfile" -d out <Patched.java>
jar uf $plug -C out com/tomkeuper/...
```

> 修改 `versionsupport_common` 或 `bedwars-plugin` 后，注意 jar 内需保留 `versionsupport_v1_21_r7` 的 NMS 类，否则启动报 `I can't run on your version: 1.21.11`。
