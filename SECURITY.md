# 安全说明

本仓库是**源代码与部署脚本**仓库，刻意不包含任何运行时秘密。以下是部署时必须自行生成的文件，以及它们为什么不能提交。

## 不能提交的文件

| 文件 | 说明 | 泄露后果 |
|---|---|---|
| `velocity/forwarding.secret` | Velocity 向 Paper 转发玩家身份的密钥 | 可伪造任意玩家身份进入后端 |
| `*/plugins/floodgate/key.pem` | Floodgate 基岩玩家身份密钥 | 可伪造基岩玩家身份 |
| `geyser/nethernet/**` | NetherNet 信令实例私钥、证书、ticket | 可劫持服务器信令实例 |
| `*/server.properties` | 含 `rcon.password` | 可远程执行控制台命令 |
| `*/ops.json`、`whitelist.json`、`banned-*.json` | 玩家 UUID/名单 | 暴露玩家信息 |
| `*/plugins/*/config.yml` | 可能含数据库/Redis 密码 | 凭据泄露 |
| `*/world/**`、`*/playerdata/**` | 世界与玩家数据 | 隐私与存档泄露 |

以上路径均已写入 `.gitignore`。

## 部署时的密钥生成

```powershell
# Velocity 转发密钥（随机 32 字节）
$bytes = New-Object byte[] 32
[System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
[System.IO.File]::WriteAllText("velocity\forwarding.secret", [Convert]::ToBase64String($bytes))
```

- Floodgate 的 `key.pem` 与 Geyser 的 `nethernet/` 会在首次启动时自动生成
- RCON 密码请在 `server.properties` 中设置强随机值，不要复用

## 历史清理

本仓库曾包含上述文件，已通过重建历史（单一干净提交）彻底移除。原始历史仅保留在本地备份 bundle 中，不再推送。
