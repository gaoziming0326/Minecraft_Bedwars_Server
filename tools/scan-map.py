#!/usr/bin/env python3
"""扫描 Minecraft Anvil 世界，找出床、钻石块、绿宝石块的位置。"""
import gzip, io, os, struct, sys, zlib, collections

def read_nbt(data):
    """返回 (tag, payload, offset)"""
    pos = [0]
    def u1():
        v = data[pos[0]]; pos[0] += 1; return v
    def i2():
        v = struct.unpack_from('>h', data, pos[0])[0]; pos[0] += 2; return v
    def i4():
        v = struct.unpack_from('>i', data, pos[0])[0]; pos[0] += 4; return v
    def i8():
        v = struct.unpack_from('>q', data, pos[0])[0]; pos[0] += 8; return v
    def f4():
        v = struct.unpack_from('>f', data, pos[0])[0]; pos[0] += 4; return v
    def f8():
        v = struct.unpack_from('>d', data, pos[0])[0]; pos[0] += 8; return v
    def s():
        n = struct.unpack_from('>H', data, pos[0])[0]; pos[0] += 2
        v = data[pos[0]:pos[0]+n].decode('utf-8', 'replace'); pos[0] += n
        return v
    def payload(t):
        if t == 1: return u1()
        if t == 2: return i2()
        if t == 3: return i4()
        if t == 4: return i8()
        if t == 5: return f4()
        if t == 6: return f8()
        if t == 7:
            n = i4(); v = data[pos[0]:pos[0]+n]; pos[0] += n; return v
        if t == 8: return s()
        if t == 9:
            et = u1(); n = i4()
            return [payload(et) for _ in range(n)]
        if t == 10:
            d = {}
            while True:
                tt = u1()
                if tt == 0: break
                k = s()
                d[k] = payload(tt)
            return d
        if t == 11:
            n = i4(); return [i4() for _ in range(n)]
        if t == 12:
            n = i4(); return [i8() for _ in range(n)]
        raise ValueError('tag %d' % t)
    tt = u1()
    name = s() if tt != 0 else ''
    return name, payload(tt)

def decode_section(sec):
    bs = sec.get('block_states')
    if not bs: return None
    pal = bs.get('palette') or []
    names = [p.get('Name', '') for p in pal]
    data = bs.get('data')
    if data is None:
        # 全部同一方块
        return ((0,0,0,0), names[0] if names else 'minecraft:air')
    bits = max(4, (len(pal) - 1).bit_length())
    per = 64 // bits
    out = []
    for li, lv in enumerate(data):
        v = lv & ((1 << 64) - 1)
        for k in range(per):
            idx = (v >> (k * bits)) & ((1 << bits) - 1)
            if idx < len(names):
                out.append(names[idx])
    return out

def scan_world(world_dir, max_chunks=100000):
    region_dir = os.path.join(world_dir, 'region')
    beds = []
    markers = []
    chunks = 0
    if not os.path.isdir(region_dir):
        print('没有 region 目录:', region_dir); return beds, markers
    for fn in sorted(os.listdir(region_dir)):
        if not fn.endswith('.mca'): continue
        parts = fn.split('.')
        rx, rz = int(parts[1]), int(parts[2])
        path = os.path.join(region_dir, fn)
        with open(path, 'rb') as f:
            header = f.read(8192)
        for i in range(1024):
            off = struct.unpack_from('>I', header, i*4)[0]
            if off == 0: continue
            sector = off >> 8
            with open(path, 'rb') as f:
                f.seek(sector * 4096)
                length = struct.unpack('>I', f.read(4))[0]
                comp = f.read(1)[0]
                raw = f.read(length - 1)
            try:
                if comp == 1: data = gzip.decompress(raw)
                elif comp == 2: data = zlib.decompress(raw)
                elif comp == 3: data = raw
                else: continue
                name, nbt = read_nbt(data)
            except Exception:
                continue
            chunks += 1
            cx = rx * 32 + (i % 32)
            cz = rz * 32 + (i // 32)
            sections = nbt.get('sections') or []
            for si, sec in enumerate(sections):
                y = sec.get('Y')
                if y is None: continue
                blocks = decode_section(sec)
                if not blocks: continue
                if isinstance(blocks, tuple):
                    continue
                for idx, b in enumerate(blocks):
                    if not b: continue
                    if b.endswith('_bed') or b in ('minecraft:bed',):
                        lx = idx % 16
                        lz = (idx // 16) % 16
                        ly = idx // 256
                        beds.append((cx*16 + lx, y*16 + ly, cz*16 + lz, b))
                    elif b in ('minecraft:diamond_block', 'minecraft:emerald_block'):
                        lx = idx % 16
                        lz = (idx // 16) % 16
                        ly = idx // 256
                        markers.append((cx*16 + lx, y*16 + ly, cz*16 + lz, b))
        if chunks >= max_chunks: break
    return beds, markers

if __name__ == '__main__':
    world = sys.argv[1]
    beds, markers = scan_world(world)
    print('扫描区块数:', len(markers) and 'n/a' or '')
    print('床方块数:', len(beds))
    bytype = collections.defaultdict(list)
    for x, y, z, b in beds:
        bytype[b].append((x, y, z))
    for b, pts in sorted(bytype.items()):
        xs = [p[0] for p in pts]; ys = [p[1] for p in pts]; zs = [p[2] for p in pts]
        print(f'  {b}: {len(pts)} 个  范围 x {min(xs)}..{max(xs)} y {min(ys)}..{max(ys)} z {min(zs)}..{max(zs)}')
        # 按区域聚类输出前 8 个中心
        clusters = []
        for p in pts:
            for c in clusters:
                if abs(p[0]-c[0]) < 30 and abs(p[2]-c[2]) < 30 and abs(p[1]-c[1]) < 10:
                    c[3] += 1
                    break
            else:
                clusters.append([p[0], p[1], p[2], 1])
        for c in clusters[:8]:
            print(f'      簇: ({c[0]}, {c[1]}, {c[2]})  {c[3]} 方块')
    print('标记方块数:', len(markers))
    for x, y, z, b in markers[:12]:
        print(f'  {b} @ ({x}, {y}, {z})')
