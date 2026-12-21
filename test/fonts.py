# Chromium on Windows 10 (VS Code, Chrome) draws a colour glyph's plain outline in the text colour under its colours. So in every pet font
# that outline may only mark the corners of the picture's box (two contours of one repeated point each): it keeps the size and draws nothing
import struct, sys, glob
bad = 0
for path in sorted(glob.glob(sys.argv[1] + "/StatusPet4-*.ttf")):
    d = open(path, "rb").read(); n = struct.unpack(">H", d[4:6])[0]
    t = {d[12 + 16 * i:16 + 16 * i].decode(): struct.unpack(">II", d[20 + 16 * i:28 + 16 * i]) for i in range(n)}
    long = struct.unpack(">h", d[t["head"][0] + 50:t["head"][0] + 52])[0]; o, ln = t["loca"]
    loca = struct.unpack(f">{ln // 4}I", d[o:o + ln]) if long else [x * 2 for x in struct.unpack(f">{ln // 2}H", d[o:o + ln])]
    c = t["COLR"][0]; count, off = struct.unpack(">HI", d[c + 2:c + 8]); g0 = t["glyf"][0]; wrong = []
    for i in range(count):
        gid = struct.unpack(">H", d[c + off + 6 * i:c + off + 6 * i + 2])[0]; a, b = g0 + loca[gid], g0 + loca[gid + 1]
        if a == b: continue                      # no outline at all is fine too
        ends = struct.unpack(">hhhhh", d[a:a + 10])[0]
        if ends != 2: wrong.append(gid); continue
        e = struct.unpack(">HH", d[a + 10:a + 14]); ins = struct.unpack(">H", d[a + 14:a + 16])[0]; p = a + 16 + ins; npts = e[1] + 1; flags = []
        while len(flags) < npts:
            f = d[p]; p += 1; flags.append(f)
            if f & 8: flags += [f] * d[p]; p += 1
        pts = []
        for axis, short, same in ((0, 2, 16), (1, 4, 32)):
            v, out = 0, []
            for f in flags[:npts]:
                if f & short: dv = d[p]; p += 1; v += dv if f & same else -dv
                elif not f & same: v += struct.unpack(">h", d[p:p + 2])[0]; p += 2
                out.append(v)
            pts.append(out)
        xy = list(zip(*pts))
        if e != (2, 5) or len(set(xy[:3])) != 1 or len(set(xy[3:])) != 1: wrong.append(gid)
    print(f"{path.split('/')[-1]}: {count} colour glyphs, {len(wrong)} with an outline that draws" + (f" (glyph {wrong[:5]})" if wrong else ""))
    bad += bool(wrong) + (count < 2000)
if len(glob.glob(sys.argv[1] + "/StatusPet4-*.ttf")) != 7: print("expected 7 pet fonts in", sys.argv[1]); bad += 1
sys.exit(bad)
