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
# Arkada koşan iş ve yükleme gerçek saatte biter, sonucu her koşuda başka karede görünür: kopyada istendiği yerde beklenir. Bölüm ve
# perde yüklemesi (ana iş parçacığı gerekir) ile bitmeyen işler dokunulmadan kalır
ES_IS = "scripts/npc/es_is.gd"
ES_YOK = ("autoload/", "boot.gd", "veri/hazirlik.gd", "ui/loading_screen.gd", "ui/guncelleyici.gd", "level/donma_gunlugu.gd", "level/city_stream.gd", "kum/", "acikdunya/")
open(os.path.join(kok, ES_IS), "w", encoding="utf8", newline="\n").write('''extends RefCounted


static func gorev(c: Callable, once := false, ad := "") -> int:
	var id := WorkerThreadPool.add_task(c, once, ad)
	while not WorkerThreadPool.is_task_completed(id):
		OS.delay_usec(200)
	return id


static func iste(yol: String, tur := "", alt := false, kip := ResourceLoader.CACHE_MODE_REUSE) -> int:
	var e := ResourceLoader.load_threaded_request(yol, tur, alt, kip)
	while e == OK and ResourceLoader.load_threaded_get_status(yol) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		OS.delay_usec(200)
	return e


## Ortak rastgele dizi yerine her çağrı yerinin kendi dizisi: gerçek saate bağlı biri (ses, yükleme) fazladan sayı çekince başkasının sayısı kaymaz
static var _kare := -1
static var _say := {}
static var _r := RandomNumberGenerator.new()


static func _kur(yer: int) -> RandomNumberGenerator:
	var f := Engine.get_process_frames()
	if f != _kare:
		_kare = f
		_say.clear()
	var k: int = _say.get(yer, 0)
	_say[yer] = k + 1
	_r.seed = hash(Vector3i(f, yer, k))
	return _r


static func rf(yer: int) -> float:
	return _kur(yer).randf()


static func ri(yer: int) -> int:
	return _kur(yer).randi()


static func rfr(yer: int, a: float, b: float) -> float:
	return _kur(yer).randf_range(a, b)


static func rir(yer: int, a: int, b: int) -> int:
	return _kur(yer).randi_range(a, b)


static func rfn(yer: int, a: float, b: float) -> float:
	return _kur(yer).randfn(a, b)
''')
YER = 0
def rastgele(y):
    global YER
    ks = {"randf": "rf", "randi": "ri", "randf_range": "rfr", "randi_range": "rir", "randfn": "rfn"}
    def d(m):
        global YER
        YER += 1
        return "ESR_.%s(%d%s" % (ks[m[1]], YER, ")" if m[2] else ", ")
    c = []
    for l in y.split("\n"):
        c.append(l if l.lstrip().startswith("#") else re.sub(r"(?<![\w.\"])(randf|randi|randf_range|randi_range|randfn)\((\))?", d, l))
    z = "\n".join(c)
    if z == y:
        return y, 0
    b = re.match(r"(?:(?:\s*|#.*|@tool|@icon.*|class_name .*|extends .*)\r?\n)*?((?:class_name .*|extends .*)\r?\n)(?:(?:class_name .*|extends .*)\r?\n)?", z)
    i = b.end() if b else 0
    return z[:i] + 'const ESR_ := preload("res://%s")\n' % ES_IS + z[i:], 1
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
    if not ad.startswith(ES_YOK) and "scripts/" + ad != ES_IS:
        for eski, yeni in (("WorkerThreadPool.add_task(", "gorev("), ("ResourceLoader.load_threaded_request(", "iste(")):
            y = re.sub(r"(var \w+) := (?=" + re.escape(eski) + ")", r"\1: int = ", y)      # load(...) tür vermez
            a += y.count(eski)
            y = y.replace(eski, 'load("res://%s").%s' % (ES_IS, yeni))
    if ad.startswith("npc/"):      # adsız düğümün adı (@Node3D@52759) o ana dek kurulan düğüm sayısıdır, koşudan koşuya değişir; ad da kimlik gibi tohumdan çıkar
        y, b = re.subn(r"(seed = .*?)str\([\w.\[\]]+\.name\)", r'\1"ad"', y)
        y, c = re.subn(r"(seed = (?:hash\()?)[\w.]+\.get_instance_id\(\)", r"\g<1>4242", y)
        a += b + c
    if "scripts/" + ad != ES_IS:
        y, b = rastgele(y)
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
