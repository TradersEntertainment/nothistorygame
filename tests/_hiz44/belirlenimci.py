#!/usr/bin/env python3
"""HIZ 44: bir KOPYA ağacı koşudan koşuya aynı yapar: kişi fazı örnek kimliğinden, kısma, bütçe ve vuruş donması gerçek saatten, konuşma
satırının süresi ses aygıtının saatinden, bölümün açıldığı kare de yükleme hızından geliyor; hepsi iki koşuyu hesaptan bağımsız ayırır.
Kimlik fazı sabitlenir (kimliksiz.py), saat kare sayısından okunur, satır sessiz (metin süresiyle) yürür, bölüm hep aynı karede açılır.
Taban ve yeni yol AYNI kopyada koşulur (kitaplık da bu kopyadan üretilir). Kullanım: belirlenimci.py KOPYA_AĞAÇ"""
import glob, os, re, subprocess, sys

kok = os.path.abspath(sys.argv[1])
subprocess.check_call([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "kimliksiz.py"), kok])
ACILIS = 6000      # bölümün açıldığı kare (yükleme sürerken kare başına en az 10 ms)
OZEL = {      # dosya: (eski, yeni); bulunmazsa hata
    # havuzda boş yer olup olmadığı sesin gerçek saatte bitmesine bağlı; yer varsa ortak rastgele diziden bir sayı daha çekiliyor
    "autoload/audio.gd": [("		if not p.playing:\n			return p\n", "		if true:\n			return p\n")],
    "ui/hud.gd": [('var path := "res://assets/audio/voice/%s/%s.mp3"', 'var path := "res://yok/%s/%s.mp3"')],
    "autoload/game_state.gd": [
        ("	while ok and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:\n",
         "	while ok and (ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS or Engine.get_process_frames() < %d):\n"
         "		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:\n			OS.delay_msec(10)\n" % ACILIS)],
}
n = 0
for p in glob.glob(os.path.join(kok, "scripts", "**", "*.gd"), recursive=True):
    ad = os.path.relpath(p, os.path.join(kok, "scripts")).replace("\\", "/")
    s = open(p, encoding="utf8", newline="").read()
    y, a = re.subn(r"Time\.get_ticks_msec\(\)", "(Engine.get_process_frames() * 17)", s)
    b = 0
    if ad != "world/uzak_obek.gd":      # süre bitene dek dönen denetim döngüsü: sabit saatte hiç bitmez
        y, b = re.subn(r"Time\.get_ticks_usec\(\)", "(Engine.get_process_frames() * 16667)", y)
    a += b
    if not ad.startswith("npc/"):      # kimliksiz.py yalnız npc'ye bakar
        y, b = re.subn(r"(?<![\w.])(?:\w+\.)?get_instance_id\(\)(?=\s*[%&])", "4242", y)
        a += b
    for eski, yeni in OZEL.get(ad, []):
        cr = "\r\n" in y
        if cr: eski, yeni = eski.replace("\n", "\r\n"), yeni.replace("\n", "\r\n")
        if y.count(eski) != 1: sys.exit("%s: beklenen satır yok: %s" % (ad, eski[:60]))
        y = y.replace(eski, yeni); a += 1
    if a:
        open(p, "w", encoding="utf8", newline="").write(y)
        n += a
print("saat yeri", n)
