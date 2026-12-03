// 用法: node rcon-port.js <port> "命令" ["命令2" ...]
// 通过 RCON 向指定端口的本地服务端发送控制台命令
const net = require('net');

class Rcon {
  constructor(host, port, password) {
    this.host = host; this.port = port; this.password = password;
    this.sock = null; this.id = 0; this.pending = new Map();
  }
  connect() {
    return new Promise((resolve, reject) => {
      this.sock = net.connect({ host: this.host, port: this.port }, () => resolve());
      this.sock.on('error', reject);
      let buf = Buffer.alloc(0);
      this.sock.on('data', (d) => {
        buf = Buffer.concat([buf, d]);
        while (buf.length >= 4) {
          const len = buf.readInt32LE(0);
          if (buf.length < 4 + len) break;
          const pkt = buf.slice(4, 4 + len);
          buf = buf.slice(4 + len);
          const reqId = pkt.readInt32LE(0);
          const body = pkt.slice(8, 4 + len - 2).toString('utf8');
          const cb = this.pending.get(reqId);
          if (cb) { this.pending.delete(reqId); cb(body); }
        }
      });
    });
  }
  sendRaw(id, type, body) {
    return new Promise((resolve, reject) => {
      this.pending.set(id, resolve);
      const payload = Buffer.alloc(4 + 4 + Buffer.byteLength(body, 'utf8') + 2);
      payload.writeInt32LE(id, 0);
      payload.writeInt32LE(type, 4);
      payload.write(body, 8, 'utf8');
      const pkt = Buffer.alloc(4 + payload.length);
      pkt.writeInt32LE(payload.length, 0);
      payload.copy(pkt, 4);
      this.sock.write(pkt);
      setTimeout(() => { if (this.pending.has(id)) { this.pending.delete(id); reject(new Error('timeout')); } }, 10000);
    });
  }
  async login() { await this.sendRaw(1, 3, this.password); return true; }
  cmd(command) { return this.sendRaw(2, 2, command); }
  close() { this.sock.end(); }
}

(async () => {
  const args = process.argv.slice(2);
  if (args.length < 2) { console.log('usage: node rcon-port.js <port> "cmd1" ["cmd2"...]'); process.exit(1); }
  const port = parseInt(args[0], 10);
  const cmds = args.slice(1);
  const r = new Rcon('127.0.0.1', port, (process.env.RCON_PASSWORD || 'CHANGE_ME'));
  await r.connect();
  await r.login();
  for (const c of cmds) {
    try {
      const resp = await r.cmd(c);
      console.log('>>> ' + c);
      console.log((resp || '(no response)').split('\n').map(s => '    ' + s).join('\n'));
    } catch (e) {
      console.log('>>> ' + c + ' => ERR ' + e.message);
    }
  }
  r.close();
  process.exit(0);
})();
