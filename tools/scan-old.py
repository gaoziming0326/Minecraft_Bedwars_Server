#!/usr/bin/env python3
"""扫描旧版 (1.8-1.12) Anvil 世界，找出床(id 26)、钻石块(57)、绿宝石块(133)。"""
import gzip, os, struct, sys, zlib, collections, importlib.util

spec = importlib.util.spec_from_file_location("scan", os.path.join(os.path.dirname(__file__), "scan-map.py"))
scan = importlib.util.module_from_spec(spec); spec.loader.exec_module(scan)

COLORS = {0:'white',1:'orange',2:'magenta',3:'light_blue',4:'yellow',5:'lime',6:'pink',7:'gray',
          8:'light_gray',9:'cyan',10:'purple',11:'blue',12:'brown',13:'green',14:'red',15:'black'}

def scan_old(world_dir):
    region_dir = os.path.join(world_dir, 'region')
    beds = collections.defaultdict(list)
    markers = []
    chunks = 0
    nonempty = 0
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
            try:
                with open(path, 'rb') as f:
                    f.seek(sector*4096)
                    length = struct.unpack('>I', f.read(4))[0]
                    comp = f.read(1)[0]
                    raw = f.read(length-1)
                if comp == 1: data = gzip.decompress(raw)
                elif comp == 2: data = zlib.decompress(raw)
                elif comp == 3: data = raw
                else: continue
                name, nbt = scan.read_nbt(data)
            except Exception:
                continue
            chunks += 1
            level = nbt.get('Level') or {}
            cx = rx*32 + (i % 32); cz = rz*32 + (i // 32)
            for sec in level.get('Sections', []) or []:
                blocks = sec.get('Blocks')
                if blocks is None or len(blocks) != 4096: continue
                nonempty += 1
                y0 = sec.get('Y', 0) * 16
                data_nib = sec.get('Data') or b'\x00'*2048
                add = sec.get('Add') or b'\x00'*2048
                for idx in range(4096):
                    bid = blocks[idx]
                    if bid == 0: continue
                    lx = idx % 16; lz = (idx // 16) % 16; ly = idx // 256
                    wx, wy, wz = cx*16+lx, y0+ly, cz*16+lz
                    if bid == 26:  # bed
                        d = (data_nib[idx//2] >> (4*(idx % 2))) & 0xF
                        beds[COLORS.get(d, str(d))].append((wx, wy, wz))
                    elif bid == 57:
                        markers.append(('diamond', wx, wy, wz))
                    elif bid == 133:
                        markers.append(('emerald', wx, wy, wz))
    return beds, markers, chunks, nonempty

if __name__ == '__main__':
    world = sys.argv[1]
    beds, markers, chunks, nonempty = scan_old(world)
    print(f'区块数: {chunks}, 非空 section: {nonempty}')
    print(f'床类型: {len(beds)}')
    for color, pts in beds.items():
        xs=[p[0] for p in pts]; ys=[p[1] for p in pts]; zs=[p[2] for p in pts]
        print(f'  {color}: {len(pts)} 个  x {min(xs)}..{max(xs)} y {min(ys)}..{max(ys)} z {min(zs)}..{max(zs)}')
    print(f'标记块: {len(markers)}')
    for t, x, y, z in markers[:20]:
        print(f'  {t} @ ({x},{y},{z})')
