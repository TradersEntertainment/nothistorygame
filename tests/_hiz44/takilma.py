#!/usr/bin/env python3
"""HIZ 44: hangi karede hangi işlev? takilma.gd'yi --tkprof ile koşar, Godot'un betik profilcisini KARE KARE dinler, en uzun
karelerin işlev dökümünü yazar (profilci süreyi ~1,3-2 kat uzatır: gerçek süre profilcisiz koşudan, bu yalnız pay içindir).
Kullanım: GODOT=... python3 tests/_hiz44/takilma.py [--ust 12] [--islev 8] [--kareler 80,83] -- <godot argümanları>
"""
import os, socket, struct, subprocess, sys
sys.argv, _a = [sys.argv[0]], sys.argv[1:]
_k = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "profil.py"), encoding="utf8").read()
exec(_k[:_k.index("def main():")])      # enc / dec ortak

def main():
    k = _a.index("--") if "--" in _a else len(_a)
    op, gd = _a[:k], _a[k + 1:]
    deger = lambda ad, v: op[op.index(ad) + 1] if ad in op else v
    ust = int(deger("--ust", 12)); isl = int(deger("--islev", 8)); ozel = {int(x) for x in deger("--kareler", "").split(",") if x}
    s = socket.socket(); s.bind(("127.0.0.1", 0)); s.listen(1)
    i = gd.index("--") if "--" in gd else len(gd)
    p = subprocess.Popen([os.environ.get("GODOT", "godot"), "--remote-debug", "tcp://127.0.0.1:%d" % s.getsockname()[1]] + gd + ["--tkprof"],
                         stdout=sys.stderr, stderr=subprocess.STDOUT)
    s.settimeout(60); c, _ = s.accept(); c.settimeout(None)
    sig = {}; kareler = []; ilk = []; buf = b""
    def yolla(m, d, t=1):
        b = enc([m, t, d]); c.sendall(struct.pack("<I", len(b)) + b)
    while True:
        d = c.recv(1 << 20)
        if not d: break
        buf += d
        while len(buf) >= 4:
            n, = struct.unpack_from("<I", buf, 0)
            if len(buf) < 4 + n: break
            ham = buf[4:4 + n]; buf = buf[4 + n:]
            if b"servers:profile_frame" in ham[:60]:
                kareler.append(ham)
                continue
            if b"servers:profile_total" in ham[:60]: continue
            m, _ = dec(ham, 0)
            if m[0] == "servers:function_signature": sig[m[2][1]] = m[2][0]
            elif m[0] == "debug_enter": yolla("continue", [], m[1])
            elif m[0] == "error": pass
    p.wait()
    say = []
    for ham in kareler:
        m, _ = dec(ham, 0); d = m[2]
        say.append((d[0], d[1] * 1e3, d))
    print("kare %d; işlev adı %d" % (len(say), len(sig)))
    sec = sorted(say, key=lambda x: -x[1])[:ust] + [x for x in say if x[0] in ozel]
    for no, sure, d in sorted({x[0]: x for x in sec}.values(), key=lambda x: -x[1]):
        o = 7
        for _ in range(d[6]):
            o += 2 + d[o + 1]
        nf = d[o]; o += 1; f = []
        n5 = nf if o + nf <= len(d) and nf % 5 == 0 and o + nf == len(d) else nf * 5
        for j in range(0, n5, 5):
            si, cc, kendi, topl, ic = d[o + j:o + j + 5]
            f.append((sig.get(si, str(si)).replace("res://scripts/", ""), cc, kendi * 1e3, topl * 1e3))
        print("== kare %d: %.1f ms (betik %.1f)" % (no, sure, d[5] * 1e3))
        for ad, cc, ke, to in sorted(f, key=lambda x: -x[2])[:isl]: print("   kendi %8.2f  toplam %8.2f  x%-6d %s" % (ke, to, cc, ad))
        print("   -- toplam süreye göre")
        for ad, cc, ke, to in sorted(f, key=lambda x: -x[3])[:isl * 2]: print("   toplam %8.2f  kendi %8.2f  x%-6d %s" % (to, ke, cc, ad))
main()
