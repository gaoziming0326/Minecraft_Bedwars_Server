package com.bedwars.bwlobby;

import org.bukkit.Bukkit;
import org.bukkit.ChatColor;
import org.bukkit.Material;
import org.bukkit.entity.Player;
import org.bukkit.event.EventHandler;
import org.bukkit.event.Listener;
import org.bukkit.event.block.Action;
import org.bukkit.event.inventory.InventoryClickEvent;
import org.bukkit.event.player.PlayerDropItemEvent;
import org.bukkit.event.player.PlayerInteractEvent;
import org.bukkit.event.player.PlayerJoinEvent;
import org.bukkit.inventory.Inventory;
import org.bukkit.inventory.ItemStack;
import org.bukkit.inventory.meta.ItemMeta;
import org.bukkit.plugin.java.JavaPlugin;

import java.io.ByteArrayOutputStream;
import java.io.DataOutputStream;
import java.io.IOException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * BedWars 专用大厅选择器：
 *  - 进服给"选择游戏"物品
 *  - 右键打开图形界面，点击后通过 BungeeCord/Velocity 插件消息传送到独立房间服务器
 */
public class BwLobbySelector extends JavaPlugin implements Listener {

    private static final String CHANNEL = "BungeeCord";
    private static final String GUI_TITLE = "§8起床战争 —— 选择游戏";

    /** 槽位 -> 房间服务器名 */
    private final Map<Integer, String> roomBySlot = new HashMap<>();
    /** 槽位 -> 显示名 */
    private final Map<Integer, String> nameBySlot = new HashMap<>();

    @Override
    public void onEnable() {
        saveDefaultConfig();
        getServer().getPluginManager().registerEvents(this, this);
        getServer().getMessenger().registerOutgoingPluginChannel(this, CHANNEL);

        // 读取房间列表: rooms.<slot>.server / .name / .material / .lore
        if (getConfig().getConfigurationSection("rooms") != null) {
            for (String key : getConfig().getConfigurationSection("rooms").getKeys(false)) {
                try {
                    int slot = Integer.parseInt(key);
                    roomBySlot.put(slot, getConfig().getString("rooms." + key + ".server", "bedwars-1"));
                    nameBySlot.put(slot, ChatColor.translateAlternateColorCodes('&',
                            getConfig().getString("rooms." + key + ".name", "房间")));
                } catch (NumberFormatException ignored) {
                }
            }
        }
        getLogger().info("BW 大厅选择器已启用，房间数：" + roomBySlot.size());
    }

    // ================= 进服初始化 =================

    @EventHandler
    public void onJoin(PlayerJoinEvent e) {
        Player p = e.getPlayer();
        p.setGameMode(org.bukkit.GameMode.ADVENTURE);
        Bukkit.getScheduler().runTaskLater(this, () -> giveSelector(p), 10L);
    }

    private void giveSelector(Player p) {
        if (roomBySlot.isEmpty()) {
            return;
        }
        p.getInventory().clear();
        ItemStack item = new ItemStack(Material.COMPASS);
        ItemMeta meta = item.getItemMeta();
        if (meta != null) {
            meta.setDisplayName("§a§l选择游戏");
            meta.setLore(Arrays.asList("§7右键打开游戏列表", "§8选择要加入的起床战争房间"));
            item.setItemMeta(meta);
        }
        p.getInventory().setItem(4, item);
        p.updateInventory();
    }

    // ================= 打开界面 =================

    @EventHandler
    public void onInteract(PlayerInteractEvent e) {
        if (e.getItem() == null || e.getItem().getType() != Material.COMPASS) {
            return;
        }
        if (e.getAction() == Action.RIGHT_CLICK_AIR || e.getAction() == Action.RIGHT_CLICK_BLOCK) {
            e.setCancelled(true);
            openGui(e.getPlayer());
        }
    }

    @EventHandler
    public void onCommand(org.bukkit.event.player.PlayerCommandPreprocessEvent e) {
        String msg = e.getMessage().toLowerCase();
        if (msg.startsWith("/bwgui") || msg.startsWith("/games")) {
            e.setCancelled(true);
            openGui(e.getPlayer());
        }
    }

    private void openGui(Player p) {
        Inventory inv = Bukkit.createInventory(null, 27, GUI_TITLE);
        for (Map.Entry<Integer, String> en : roomBySlot.entrySet()) {
            int slot = en.getKey();
            String name = nameBySlot.getOrDefault(slot, "房间");
            Material mat = materialFor(en.getValue());
            ItemStack it = new ItemStack(mat);
            ItemMeta meta = it.getItemMeta();
            if (meta != null) {
                meta.setDisplayName("§e§l" + name);
                List<String> lore = new ArrayList<>();
                lore.add("§7服务器: §f" + en.getValue());
                lore.add("§a▶ 点击加入");
                meta.setLore(lore);
                it.setItemMeta(meta);
            }
            inv.setItem(slot, it);
        }
        p.openInventory(inv);
    }

    private Material materialFor(String server) {
        String cfg = getConfig().getString("rooms." + findSlot(server) + ".material", null);
        if (cfg != null) {
            Material m = Material.matchMaterial(cfg);
            if (m != null) {
                return m;
            }
        }
        if (server.contains("island")) {
            return Material.GRASS_BLOCK;
        }
        if (server.contains("canyon")) {
            return Material.SAND;
        }
        if (server.contains("tower")) {
            return Material.STONE_BRICKS;
        }
        return Material.PAPER;
    }

    private int findSlot(String server) {
        for (Map.Entry<Integer, String> en : roomBySlot.entrySet()) {
            if (en.getValue().equals(server)) {
                return en.getKey();
            }
        }
        return -1;
    }

    @EventHandler
    public void onClick(InventoryClickEvent e) {
        if (!(e.getWhoClicked() instanceof Player)) {
            return;
        }
        if (!GUI_TITLE.equals(e.getView().getTitle())) {
            return;
        }
        e.setCancelled(true);
        Player p = (Player) e.getWhoClicked();
        if (e.getClickedInventory() == null || !e.getClickedInventory().equals(e.getView().getTopInventory())) {
            return;
        }
        String server = roomBySlot.get(e.getSlot());
        if (server == null) {
            return;
        }
        p.closeInventory();
        p.sendMessage("§a正在传送到 §e" + nameBySlot.getOrDefault(e.getSlot(), server) + " §a...");
        sendToServer(p, server);
    }

    private void sendToServer(Player p, String server) {
        try {
            ByteArrayOutputStream b = new ByteArrayOutputStream();
            DataOutputStream out = new DataOutputStream(b);
            out.writeUTF("Connect");
            out.writeUTF(server);
            p.sendPluginMessage(this, CHANNEL, b.toByteArray());
        } catch (IOException ex) {
            p.sendMessage("§c传送失败，请用 /server " + server);
        }
    }

    // ================= 防丢物品 =================

    @EventHandler
    public void onDrop(PlayerDropItemEvent e) {
        if (e.getItemDrop().getItemStack().getType() == Material.COMPASS) {
            e.setCancelled(true);
        }
    }
}
