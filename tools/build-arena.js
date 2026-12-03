// 起床战争地图生成器（输出 RCON 命令文件）
// 用法: node build-arena.js canyon out.txt
const fs = require('fs');

const palette = process.argv[2] || 'canyon';
const outFile = process.argv[3] || 'arena-build.txt';

const P = {
  canyon: { ground: 'minecraft:sand', base: 'minecraft:smooth_sandstone', accent: 'minecraft:cut_sandstone', edge: 'minecraft:sandstone' },
  island: { ground: 'minecraft:grass_block', base: 'minecraft:smooth_stone', accent: 'minecraft:stone_bricks', edge: 'minecraft:stone_bricks' },
  tower:  { ground: 'minecraft:stone', base: 'minecraft:stone_bricks', accent: 'minecraft:polished_andesite', edge: 'minecraft:stone_bricks' }
}[palette];

const cmds = [];
const fill = (x1, y1, z1, x2, y2, z2, block) => cmds.push(`fill ${x1} ${y1} ${z1} ${x2} ${y2} ${z2} ${block}`);
const set = (x, y, z, block) => cmds.push(`setblock ${x} ${y} ${z} ${block}`);

// 地面
fill(-30, 1, -30, 30, 1, 30, P.ground);
fill(-30, 0, -30, 30, 0, 30, 'minecraft:bedrock');

// 四队基地
const teams = [
  { name: 'red',    cx: 0,  cz: -26, face: 'north', bedZ: -24, spawnZ: -28, ironZ: -20 },
  { name: 'blue',   cx: 0,  cz: 26,  face: 'south', bedZ: 24,  spawnZ: 28,  ironZ: 20 },
  { name: 'green',  cx: -26, cz: 0,  face: 'west',  bedX: -24, spawnX: -28, ironX: -20 },
  { name: 'yellow', cx: 26, cz: 0,  face: 'east',  bedX: 24,  spawnX: 28,  ironX: 20 }
];

for (const t of teams) {
  const x1 = t.cx - 6, x2 = t.cx + 6, z1 = t.cz - 6, z2 = t.cz + 6;
  fill(x1, 2, z1, x2, 2, z2, P.base);
  // 队伍色边框
  fill(x1, 2, z1, x2, 2, z1, `minecraft:${t.name}_wool`);
  fill(x1, 2, z2, x2, 2, z2, `minecraft:${t.name}_wool`);
  fill(x1, 2, z1, x1, 2, z2, `minecraft:${t.name}_wool`);
  fill(x2, 2, z1, x2, 2, z2, `minecraft:${t.name}_wool`);

  // 床 head/foot
  let hx, hz;
  if (t.face === 'north') { hx = t.cx; hz = t.bedZ; }
  if (t.face === 'south') { hx = t.cx; hz = t.bedZ; }
  if (t.face === 'west')  { hx = t.bedX; hz = t.cz; }
  if (t.face === 'east')  { hx = t.bedX; hz = t.cz; }
  const off = { north: [0, 1], south: [0, -1], west: [1, 0], east: [-1, 0] }[t.face];
  set(hx, 3, hz, `minecraft:${t.name}_bed[part=head,facing=${t.face}]`);
  set(hx + off[0], 3, hz + off[1], `minecraft:${t.name}_bed[part=foot,facing=${t.face}]`);

  // 桥到中心（3 宽 y=2）
  if (t.cz < 0) fill(-1, 2, -20, 1, 2, -5, P.accent);
  else if (t.cz > 0) fill(-1, 2, 5, 1, 2, 20, P.accent);
  else if (t.cx < 0) fill(-20, 2, -1, -5, 2, 1, P.accent);
  else fill(5, 2, -1, 20, 2, 1, P.accent);
}

// 中心岛 9x9
fill(-4, 2, -4, 4, 2, 4, P.base);
fill(-4, 2, -4, 4, 2, -4, P.accent);
fill(-4, 2, 4, 4, 2, 4, P.accent);
fill(-4, 2, -4, -4, 2, 4, P.accent);
fill(4, 2, -4, 4, 2, 4, P.accent);
set(0, 2, 0, 'minecraft:emerald_block');

// 两个绿宝石小岛
for (const [px, pz] of [[18, 18], [-18, -18]]) {
  fill(px - 3, 2, pz - 3, px + 3, 2, pz + 3, P.base);
  fill(px - 3, 2, pz - 3, px + 3, 2, pz - 3, P.edge);
  fill(px - 3, 2, pz + 3, px + 3, 2, pz + 3, P.edge);
}

// 等待平台（悬空 y=46）+ 玻璃围墙
fill(-8, 46, -8, 8, 46, 8, 'minecraft:glass');
fill(-8, 47, -8, 8, 47, -8, 'minecraft:glass');
fill(-8, 47, 8, 8, 47, 8, 'minecraft:glass');
fill(-8, 47, -8, -8, 47, 8, 'minecraft:glass');
fill(8, 47, -8, 8, 47, 8, 'minecraft:glass');
cmds.push('setworldspawn 0 47 0');
cmds.push('save-all flush');

fs.writeFileSync(outFile, cmds.join('\n'), 'utf8');
console.log(`生成 ${cmds.length} 条命令 -> ${outFile}`);
