// 批量 RCON：从 stdin 读命令（每行一条），单连接顺序发送
const net = require('net');
const fs = require('fs');

const host = process.argv[2] || '127.0.0.1';
const port = parseInt(process.argv[3] || '25575', 10);
const password = process.argv[4] || 'bedwars';
const propsPath = process.argv[5];

let pass = password;
if (propsPath && fs.existsSync(propsPath)) {
  const txt = fs.readFileSync(propsPath, 'utf8');
  const m = txt.match(/^rcon\.password=(.*)$/m);
  if (m) pass = m[1].trim();
}

let cmds;
const cmdFile = process.argv[6];
if (cmdFile && fs.existsSync(cmdFile)) {
  cmds = fs.readFileSync(cmdFile, 'utf8').split(/\r?\n/).filter(l => l.trim());
} else {
  cmds = fs.readFileSync(0, 'utf8').split(/\r?\n/).filter(l => l.trim());
}

const sock = net.connect(port, host);
let buf = Buffer.alloc(0);
let authed = false;
let i = 0;

function pkt (id, type, body) {
  const b = Buffer.from(body, 'utf8');
  const len = 4 + 4 + b.length + 2;
  const out = Buffer.alloc(4 + len);
  out.writeInt32LE(len, 0);
  out.writeInt32LE(id, 4);
  out.writeInt32LE(type, 8);
  b.copy(out, 12);
  out.writeInt16LE(0, 12 + b.length);
  return out;
}

function send (type, body) {
  sock.write(pkt(i + 1, type, body));
}

sock.on('connect', () => send(3, pass));

sock.on('data', (d) => {
  buf = Buffer.concat([buf, d]);
  while (buf.length >= 4) {
    const len = buf.readInt32LE(0);
    if (buf.length < 4 + len) break;
    const id = buf.readInt32LE(4);
    const type = buf.readInt32LE(8);
    const body = buf.slice(12, 4 + len - 2).toString('utf8');
    buf = buf.slice(4 + len);
    if (!authed) {
      if (type === 2) { authed = true; next(); }
      else { console.error('AUTH FAILED'); process.exit(1); }
      continue;
    }
    const clean = body.replace(/\u00a7./g, '').trim();
    if (clean) console.log(clean);
    next();
  }
});

function next () {
  if (i >= cmds.length) {
    sock.end();
    setTimeout(() => process.exit(0), 100);
    return;
  }
  const c = cmds[i++];
  send(2, c);
}

sock.on('error', (e) => { console.error('ERR ' + e.message); process.exit(1); });
setTimeout(() => { console.error('TIMEOUT'); process.exit(1); }, 120000);
