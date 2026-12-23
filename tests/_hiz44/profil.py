#!/usr/bin/env python3
"""HIZ 44: Godot'un kendi betik profilcisini editörsüz dinler ve işlev işlev süre tablosu yazar.

Kullanım:  GODOT=... python3 tests/_hiz44/profil.py [--ust 60] [--yerli] [--ara METIN] -- <godot argümanları>
  Örnek: python3 tests/_hiz44/profil.py -- --headless --fixed-fps 60 --path . res://tests/_hiz44/hiz.tscn -- sen=konus n=16
Sahne, ölçülecek pencereyi EngineDebugger.profiler_enable("servers", ...) ile kendisi açıp kapatır (hiz.gd mod=profil);
sahne açmıyorsa --hemen ile bağlanır bağlanmaz açılır, süreç biterken kapatılır (--sure sn).
Sütunlar: kendi süresi, toplam süresi (ms/kare), çağrı/kare. --yerli: motor çağrıları (get_bone_global_pose...) ayrı satır.
"""
import os, socket, struct, subprocess, sys, threading, time

def enc(v):
    if isinstance(v, bool):
        return struct.pack("<II", 1, int(v))
    if isinstance(v, int):
        return struct.pack("<Iq", 2 | (1 << 16), v)
    if isinstance(v, float):
        return struct.pack("<Id", 3 | (1 << 16), v)
    if isinstance(v, str):
        b = v.encode()
        return struct.pack("<II", 4, len(b)) + b + b"\0" * (-len(b) % 4)
    if isinstance(v, list):
        return struct.pack("<II", 28, len(v)) + b"".join(enc(x) for x in v)
    raise TypeError(v)

SABIT = {5: 8, 6: 8, 7: 16, 8: 16, 9: 12, 10: 12, 11: 24, 12: 16, 13: 16, 14: 16, 15: 16, 16: 24, 17: 36, 18: 48, 19: 64, 20: 16}

def dec(b, o):
    h, = struct.unpack_from("<I", b, o); o += 4
    t = h & 0xff; f64 = (h >> 16) & 1
    if t == 0: return None, o
    if t == 1: return bool(struct.unpack_from("<I", b, o)[0]), o + 4
    if t == 2: return (struct.unpack_from("<q", b, o)[0], o + 8) if f64 else (struct.unpack_from("<i", b, o)[0], o + 4)
    if t == 3: return (struct.unpack_from("<d", b, o)[0], o + 8) if f64 else (struct.unpack_from("<f", b, o)[0], o + 4)
    if t in (4, 21):
        n, = struct.unpack_from("<I", b, o); o += 4
        return b[o:o + n].decode("utf8", "replace"), o + n + (-n % 4)
    if t in SABIT: return None, o + SABIT[t]
    if t == 24: return None, o + 8
    if t == 27:
        n, = struct.unpack_from("<I", b, o); o += 4; d = {}
        for _ in range(n & 0x7fffffff):
            k, o = dec(b, o); v, o = dec(b, o); d[str(k)] = v
        return d, o
    if t == 28:
        n, = struct.unpack_from("<I", b, o); o += 4; a = []
        for _ in range(n & 0x7fffffff):
            v, o = dec(b, o); a.append(v)
        return a, o
    if t in (29, 30, 31, 32, 33, 35, 36, 37, 38):
        n, = struct.unpack_from("<I", b, o); boy = {29: 1, 30: 4, 31: 8, 32: 4, 33: 8, 35: 8, 36: 12, 37: 16, 38: 16}[t] * n
        return None, o + 4 + boy + (-boy % 4)
    if t == 34:
        n, = struct.unpack_from("<I", b, o); o += 4
        for _ in range(n):
            k, = struct.unpack_from("<I", b, o); o += 4 + k + (-k % 4)
        return None, o
    raise ValueError("tür %d" % t)

def main():
    a = sys.argv[1:]; k = a.index("--") if "--" in a else len(a)
    op, gd = a[:k], a[k + 1:]
    def deger(ad, v): return op[op.index(ad) + 1] if ad in op else v
    ust = int(deger("--ust", 60)); ara = deger("--ara", ""); yerli = "--yerli" in op; sirala = deger("--sirala", "kendi")
    s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind(("127.0.0.1", 0)); s.listen(1)
    port = s.getsockname()[1]
    i = gd.index("--") if "--" in gd else len(gd)
    cmd = [os.environ.get("GODOT", "godot")] + ["--remote-debug", "tcp://127.0.0.1:%d" % port] + gd
    p = subprocess.Popen(cmd, stdout=sys.stdout, stderr=subprocess.STDOUT)
    s.settimeout(60); c, _ = s.accept(); c.settimeout(None)
    sig = {}; top = []; kare = [0]
    def yolla(m, d):
        b = enc([m, 1, d]); c.sendall(struct.pack("<I", len(b)) + b)
    if "--hemen" in op:
        yolla("profiler:servers", [True, [16384, yerli]])
        def bitir():
            time.sleep(float(deger("--sure", 30))); yolla("profiler:servers", [False])
        threading.Thread(target=bitir, daemon=True).start()
    buf = b""
    while True:
        d = c.recv(1 << 20)
        if not d: break
        buf += d
        while len(buf) >= 4:
            n, = struct.unpack_from("<I", buf, 0)
            if len(buf) < 4 + n: break
            m, _ = dec(buf, 4); buf = buf[4 + n:]
            if m[0] == "servers:function_signature": sig[m[2][1]] = m[2][0]
            elif m[0] == "servers:profile_frame": kare[0] += 1
            elif m[0] == "servers:profile_total": top.append((kare[0], m[2])); kare[0] = 0
            elif m[0] == "error" and "--hata" in op: print("HATA", m[2])
    p.wait()
    for no, (kr, d) in enumerate(top):
        # [kare_no, kare_sn, süreç_sn, fizik_sn, fizik_kare_sn, betik_sn, sunucu_say*?, sunucular..., işlev_say*5?, işlevler...]
        ns = d[6]; o = 7
        for _ in range(ns):
            m = d[o + 1]; o += 2 + m
        nf = d[o]; o += 1
        f = []
        adim = 5
        for j in range(0, nf, adim) if nf % adim == 0 and o + nf <= len(d) else range(0, nf * adim, adim):
            si, cc, kendi, topl, ic = d[o + j:o + j + adim]
            f.append((sig.get(si, str(si)), cc, kendi, topl, ic))
        kr = max(kr, 1)
        print("== pencere %d: %d kare; betik toplamı %.3f ms/kare; işlev %d" % (no, kr, sum(x[2] for x in f) * 1e3 / kr, len(f)))
        if ara: f = [x for x in f if ara in x[0]]
        f.sort(key=lambda x: -(x[2] if sirala == "kendi" else x[3]))
        print("%9s %9s %9s %9s  %s" % ("kendi ms", "toplam ms", "motor ms", "çağrı", "işlev"))
        for ad, cc, kendi, topl, ic in f[:ust]:
            print("%9.4f %9.4f %9.4f %9.1f  %s" % (kendi * 1e3 / kr, topl * 1e3 / kr, ic * 1e3 / kr, cc / kr, ad.replace("res://scripts/", "")))
main()
