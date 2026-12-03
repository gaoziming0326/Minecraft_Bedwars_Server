package com.bedwars.lobby;

import org.bukkit.Bukkit;
import org.bukkit.GameMode;
import org.bukkit.GameRule;
import org.bukkit.Location;
import org.bukkit.Material;
import org.bukkit.World;
import org.bukkit.block.Block;
import org.bukkit.block.Sign;
import org.bukkit.command.Command;
import org.bukkit.command.CommandExecutor;
import org.bukkit.command.CommandSender;
import org.bukkit.command.PluginCommand;
import org.bukkit.configuration.file.YamlConfiguration;
import org.bukkit.entity.Player;
import org.bukkit.event.EventHandler;
import org.bukkit.event.Listener;
import org.bukkit.event.block.BlockBreakEvent;
import org.bukkit.event.block.BlockPlaceEvent;
import org.bukkit.event.entity.EntityDamageEvent;
import org.bukkit.event.entity.FoodLevelChangeEvent;
import org.bukkit.event.player.PlayerJoinEvent;
import org.bukkit.event.player.PlayerMoveEvent;
import org.bukkit.plugin.java.JavaPlugin;

import java.io.ByteArrayOutputStream;
import java.io.DataOutputStream;
import java.io.File;
import java.io.IOException;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

/**
 * 大厅插件：自动搭建大厅平台、传送门进入起床战争、进服欢迎信息。
 * 平台默认受保护（不能破坏/放置），管理员可用 /lobbyedit 切换编辑模式自由建造。
 * 平台只搭建一次（标记文件 plugins/Lobby/built.yml），重启不再重复生成。
 * 大厅世界禁止生物生成。
 */
public class LobbyPlugin extends JavaPlugin implements Listener, CommandExecutor {

    private Location spawn = null;
    private int portalMinX, portalMaxX, portalMinZ, portalMaxZ, portalMinY, portalMaxY;
    private final Map<UUID, Long> portalCooldown = new HashMap<>();
    /** 编辑模式开关：开启后允许自由破坏/放置方块 */
    private boolean allowBuild = false;

    @Override
    public void onEnable() {
        getServer().getPluginManager().registerEvents(this, this);
        getServer().getMessenger().registerOutgoingPluginChannel(this, "BungeeCord");
        PluginCommand cmd = getCommand("lobbyedit");
        if (cmd != null) {
            cmd.setExecutor(this);
        } else {
            getLogger().warning("未找到 lobbyedit 命令（plugin.yml 未注册？）");
        }
        getServer().getScheduler().runTaskLater(this, this::buildLobby, 20L);
        getLogger().info("大厅插件已启用！");
    }

    /** /lobbyedit [on|off]：切换大厅编辑模式（仅管理员） */
    @Override
    public boolean onCommand(CommandSender sender, Command command, String label, String[] args) {
        if (!(sender instanceof Player)) {
            sender.sendMessage("§c该命令只能由玩家执行。");
            return true;
        }
        Player p = (Player) sender;
        if (!p.isOp()) {
            p.sendMessage("§c你没有权限使用该命令（需要管理员）。");
            return true;
        }
        boolean target;
        if (args.length == 0) {
            target = !allowBuild;
        } else if (args[0].equalsIgnoreCase("on")) {
            target = true;
        } else if (args[0].equalsIgnoreCase("off")) {
            target = false;
        } else {
            p.sendMessage("§c用法：/lobbyedit [on|off]");
            return true;
        }
        allowBuild = target;
        String msg = allowBuild
                ? "§a大厅编辑模式已开启：所有玩家可以自由破坏/放置方块！（再次输入 /lobbyedit 关闭）"
                : "§c大厅编辑模式已关闭：恢复保护，禁止破坏/放置。";
        getServer().broadcastMessage(msg);
        return true;
    }

    /** 在世界出生点自动搭建大厅平台（仅首次搭建，重启不再重复生成） */
    private void buildLobby() {
        World w = Bukkit.getWorlds().get(0);
        applyWorldRules(w);

        int cx = w.getSpawnLocation().getBlockX();
        int cz = w.getSpawnLocation().getBlockZ();

        // 已搭建过（标记文件存在且世界名一致）→ 跳过搭建
        File marker = new File(getDataFolder(), "built.yml");
        boolean alreadyBuilt = false;
        if (marker.exists()) {
            try {
                YamlConfiguration cfg = YamlConfiguration.loadConfiguration(marker);
                alreadyBuilt = w.getName().equals(cfg.getString("world", ""));
            } catch (Exception ignored) {
            }
        }
        if (alreadyBuilt) {
            int y = w.getSpawnLocation().getBlockY() - 1;
            setupPortalRegion(cx, cz, y);
            spawn = new Location(w, cx + 0.5, y + 1, cz + 0.5);
            getLogger().info("大厅平台已存在（世界 " + w.getName() + "），跳过搭建。");
            return;
        }

        int y = w.getHighestBlockYAt(cx, cz) + 5;

        // 玻璃平台 21x21
        for (int dx = -10; dx <= 10; dx++) {
            for (int dz = -10; dz <= 10; dz++) {
                w.getBlockAt(cx + dx, y, cz + dz).setType(Material.WHITE_STAINED_GLASS);
            }
        }
        // 边框：队伍颜色羊毛
        Material[] border = {Material.RED_WOOL, Material.BLUE_WOOL, Material.GREEN_WOOL, Material.YELLOW_WOOL};
        int i = 0;
        for (int dx = -10; dx <= 10; dx++) {
            w.getBlockAt(cx + dx, y, cz - 10).setType(border[i++ % 4]);
            w.getBlockAt(cx + dx, y, cz + 10).setType(border[i++ % 4]);
        }
        for (int dz = -10; dz <= 10; dz++) {
            w.getBlockAt(cx - 10, y, cz + dz).setType(border[i++ % 4]);
            w.getBlockAt(cx + 10, y, cz + dz).setType(border[i++ % 4]);
        }
        // 四角灯柱
        for (int[] corner : new int[][]{{-10, -10}, {10, -10}, {-10, 10}, {10, 10}}) {
            for (int dy = 1; dy <= 4; dy++) {
                w.getBlockAt(cx + corner[0], y + dy, cz + corner[1]).setType(Material.SEA_LANTERN);
            }
        }
        // 传送门（假传送门，南侧）：黑曜石边框 + 品红色玻璃
        int px = cx, pz = cz + 11;
        for (int dx = -2; dx <= 2; dx++) {
            for (int dy = 0; dy <= 3; dy++) {
                boolean frame = dx == -2 || dx == 2 || dy == 0 || dy == 3;
                w.getBlockAt(px + dx, y + dy, pz).setType(frame ? Material.OBSIDIAN : Material.MAGENTA_STAINED_GLASS);
            }
        }
        setupPortalRegion(cx, cz, y);

        // 牌子
        placeSign(w, cx, y + 1, cz - 10, "§6起床战争", "§7欢迎来到服务器", "§e走进传送门", "§7开始游戏");
        placeSign(w, px - 1, y + 1, pz - 2, "§b传送到", "§e起床战争", "", "§7或 /server bedwars");

        // 出生点设为平台中心
        w.setSpawnLocation(cx, y + 1, cz);
        spawn = new Location(w, cx + 0.5, y + 1, cz + 0.5);

        // 保存标记，避免重启重复搭建
        try {
            YamlConfiguration cfg = new YamlConfiguration();
            cfg.set("world", w.getName());
            cfg.save(marker);
        } catch (Exception e) {
            getLogger().warning("无法保存平台标记: " + e.getMessage());
        }
        getLogger().info("大厅搭建完成：平台(" + cx + "," + y + "," + cz + ") 传送门(" + px + "," + pz + ")");
    }

    /** 传送门触发区域：在传送门墙前（北侧一格），玩家走到墙前即触发 */
    private void setupPortalRegion(int cx, int cz, int y) {
        int px = cx, pz = cz + 11;
        portalMinX = px - 1;
        portalMaxX = px + 1;
        portalMinZ = pz - 1;
        portalMaxZ = pz - 1;
        portalMinY = y;
        portalMaxY = y + 3;
    }

    /** 大厅世界规则：固定白天晴天、禁止生物生成 */
    private void applyWorldRules(World w) {
        try {
            w.setGameRule(GameRule.DO_DAYLIGHT_CYCLE, false);
            w.setGameRule(GameRule.DO_WEATHER_CYCLE, false);
            w.setGameRule(GameRule.DO_MOB_SPAWNING, false);
            w.setGameRule(GameRule.DO_INSOMNIA, false);
        } catch (Exception ignored) {
        }
        w.setTime(1000);
        w.setStorm(false);
        w.setThundering(false);
    }

    private void placeSign(World w, int x, int y, int z, String l1, String l2, String l3, String l4) {
        Block b = w.getBlockAt(x, y, z);
        b.setType(Material.OAK_SIGN);
        Sign sign = (Sign) b.getState();
        sign.setLine(0, l1);
        sign.setLine(1, l2);
        sign.setLine(2, l3);
        sign.setLine(3, l4);
        sign.update();
    }

    @EventHandler
    public void onJoin(PlayerJoinEvent event) {
        Player p = event.getPlayer();
        p.getInventory().clear();
        p.setGameMode(GameMode.ADVENTURE);
        p.setHealth(20.0);
        p.setFoodLevel(20);
        if (spawn != null) {
            p.teleport(spawn);
        }
        p.sendMessage("§6§l══════════════════════");
        p.sendMessage("§6§l   起床战争 服务器");
        p.sendMessage("§e走进传送门 §7或输入 §e/server bedwars §7开始游戏");
        p.sendMessage("§7回到大厅：/server lobby");
        p.sendMessage("§6§l══════════════════════");
    }

    /** 走进传送门 → 进入起床战争（BungeeCord Connect 消息，最可靠） */
    @EventHandler
    public void onMove(PlayerMoveEvent event) {
        Location to = event.getTo();
        if (to == null) {
            return;
        }
        int x = to.getBlockX();
        int z = to.getBlockZ();
        int yy = to.getBlockY();
        if (x >= portalMinX && x <= portalMaxX
                && z >= portalMinZ && z <= portalMaxZ
                && yy >= portalMinY && yy <= portalMaxY) {
            Player p = event.getPlayer();
            long now = System.currentTimeMillis();
            Long last = portalCooldown.get(p.getUniqueId());
            if (last == null || now - last > 2000) {
                portalCooldown.put(p.getUniqueId(), now);
                p.sendMessage("§e正在前往起床战争……");
                sendToServer(p, "bedwars");
            }
        }
    }

    /** 通过 BungeeCord 插件消息把玩家切到目标服务器 */
    private void sendToServer(Player p, String server) {
        try {
            ByteArrayOutputStream b = new ByteArrayOutputStream();
            DataOutputStream out = new DataOutputStream(b);
            out.writeUTF("Connect");
            out.writeUTF(server);
            p.sendPluginMessage(this, "BungeeCord", b.toByteArray());
        } catch (IOException e) {
            p.sendMessage("§c切换服务器失败，请手动输入 /server " + server);
        }
    }

    // ==================== 平台保护 ====================

    @EventHandler
    public void onBreak(BlockBreakEvent event) {
        if (!allowBuild) {
            event.setCancelled(true); // 编辑模式未开启：禁止破坏
        }
    }

    @EventHandler
    public void onPlace(BlockPlaceEvent event) {
        if (!allowBuild) {
            event.setCancelled(true); // 编辑模式未开启：禁止放置
        }
    }

    @EventHandler
    public void onDamage(EntityDamageEvent event) {
        if (event.getEntity() instanceof Player) {
            event.setCancelled(true); // 大厅无伤害
        }
    }

    @EventHandler
    public void onFood(FoodLevelChangeEvent event) {
        event.setCancelled(true); // 大厅不掉饥饿
    }
}
