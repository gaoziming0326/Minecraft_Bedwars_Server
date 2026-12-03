package com.bedwars.hub;

import com.velocitypowered.api.command.CommandManager;
import com.velocitypowered.api.command.CommandMeta;
import com.velocitypowered.api.command.SimpleCommand;
import com.velocitypowered.api.event.Subscribe;
import com.velocitypowered.api.event.proxy.ProxyInitializeEvent;
import com.velocitypowered.api.plugin.Plugin;
import com.velocitypowered.api.proxy.Player;
import com.velocitypowered.api.proxy.ProxyServer;
import com.velocitypowered.api.proxy.server.RegisteredServer;

import net.kyori.adventure.text.Component;
import net.kyori.adventure.text.format.NamedTextColor;

import jakarta.inject.Inject;
import java.util.Optional;

/**
 * Velocity 大厅返回插件：玩家输入 /hub（或 /lobby）即可返回大厅服务器。
 * 注册在 Velocity 代理上，因此在任意后端服务器（起床战争/大厅）输入都生效。
 */
@Plugin(id = "hub", name = "HubCommand", version = "1.0.0",
        description = "输入 /hub 返回大厅", authors = {"BedWars"})
public class HubPlugin {

    private final ProxyServer proxy;

    @Inject
    public HubPlugin(ProxyServer proxy) {
        this.proxy = proxy;
    }

    @Subscribe
    public void onProxyInitialize(ProxyInitializeEvent event) {
        CommandManager cm = proxy.getCommandManager();
        CommandMeta meta = cm.metaBuilder("hub")
                .aliases("lobby")
                .plugin(this)
                .build();
        cm.register(meta, new HubCommand(proxy));
    }

    public static class HubCommand implements SimpleCommand {

        private final ProxyServer proxy;

        public HubCommand(ProxyServer proxy) {
            this.proxy = proxy;
        }

        @Override
        public void execute(Invocation invocation) {
            if (!(invocation.source() instanceof Player)) {
                invocation.source().sendMessage(Component.text("该命令只能由玩家执行。", NamedTextColor.RED));
                return;
            }
            Player player = (Player) invocation.source();

            Optional<RegisteredServer> lobby = proxy.getServer("lobby");
            if (lobby.isEmpty()) {
                player.sendMessage(Component.text("找不到大厅服务器（lobby）。", NamedTextColor.RED));
                return;
            }

            // 已在大厅则提示
            if (player.getCurrentServer().isPresent()
                    && "lobby".equals(player.getCurrentServer().get().getServerInfo().getName())) {
                player.sendMessage(Component.text("你已经在大厅了。", NamedTextColor.GREEN));
                return;
            }

            player.sendMessage(Component.text("正在返回大厅……", NamedTextColor.YELLOW));
            player.createConnectionRequest(lobby.get()).connect();
        }

        @Override
        public boolean hasPermission(Invocation invocation) {
            return true; // 所有玩家可用
        }
    }
}
