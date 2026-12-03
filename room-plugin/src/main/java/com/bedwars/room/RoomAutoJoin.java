package com.bedwars.room;

import org.bukkit.Bukkit;
import org.bukkit.entity.Player;
import org.bukkit.event.EventHandler;
import org.bukkit.event.Listener;
import org.bukkit.event.player.PlayerJoinEvent;
import org.bukkit.plugin.java.JavaPlugin;

/**
 * 房间自动加入插件：
 * 玩家进入本服务器（房间）后，自动执行 /bw join <arena>，直接进入本房间的竞技场。
 * 配合 BedWars2023 的 MULTIARENA 模式使用（避免 BUNGEE 模式对 BedWarsProxy 的依赖）。
 */
public class RoomAutoJoin extends JavaPlugin implements Listener {

    @Override
    public void onEnable() {
        saveDefaultConfig();
        getServer().getPluginManager().registerEvents(this, this);
        getLogger().info("房间自动加入已启用，目标竞技场: " + getConfig().getString("arena", "island"));
    }

    @EventHandler
    public void onJoin(PlayerJoinEvent e) {
        final Player p = e.getPlayer();
        final String arena = getConfig().getString("arena", "island");
        // 延迟 20 tick，等登录/切服完全完成
        Bukkit.getScheduler().runTaskLater(this, () -> {
            if (!p.isOnline()) {
                return;
            }
            getLogger().info("玩家 " + p.getName() + " 加入，自动执行 bw join " + arena);
            p.performCommand("bw join " + arena);
        }, 20L);
    }
}
