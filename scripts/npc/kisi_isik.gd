extends RefCounted
## KİŞİ IŞIĞI (22 Aralık; sahibi: "karakterleri koruyup yeni ışık vermek evet").
## Karakterler, elleri, tuttukları eşya ve hayvanlar çizgi film ışığıyla (DIFFUSE_TOON) boyanıyordu: yakın lamba ve güneş
## yüzü tek parça beyaza patlatıyor, kişi mekâna "sonradan yapıştırılmış" duruyordu. Yeni ışık yumuşak yayılır (sarmalı
## Lambert), parıltı yüzeye göre küçülür; doku ve yüz aynı kalır. GDERI_ISIK0=1: eski görünüş (önce kareleri).
static var ACIK := not OS.has_environment("GDERI_ISIK0")
const PURUZ := 0.62

## Mekânın pozlaması: Blender'da modellenmiş, dolaylı ışığı pişmiş mekânlar (garaj) kişiyi biraz koyu ister. Mekân kurulurken
## `mekan(düğüm, k)` çağırır; düğüm ağaçtan çıkınca 1'e döner.
static var k := 1.0


static func mekan(n: Node, yeni: float) -> void:
	k = yeni
	n.tree_exiting.connect(func(): k = 1.0)


## Önbellek anahtarına eklenir (aynı model iki mekânda ayrı malzeme)
static func ek() -> String:
	return "|i%d" % roundi(k * 100.0) if ACIK else ""


## G36: malzemenin ayarlarına dokunulmaz; "kisi_isik" işareti konur, ışığı scripts/level/isik.gd bağlar (doğru toplama,
## yarım küre ortam, ten/kumaş/metal). İşaretin değeri yüzeyin pürüzüdür.
static func uygula(m: BaseMaterial3D, puruz := PURUZ) -> void:
	if not ACIK:
		return
	m.set_meta("kisi_isik", puruz)
	if k != 1.0:
		m.albedo_color = Color(m.albedo_color.r * k, m.albedo_color.g * k, m.albedo_color.b * k, m.albedo_color.a)


## ShaderMaterial kodları (yüzlü model): aynı ışık. İşareti scripts/level/isik.gd yama() okur
static func kod(s: String) -> String:
	return s.replace("shader_type spatial;", "shader_type spatial;\n//KISI_ISIK") if ACIK else s
