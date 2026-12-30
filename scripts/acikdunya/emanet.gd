extends RefCounted
## AÇIK DÜNYA · EMANET. Dünya (ordugâh, sur, şehir) biten bölümden sıradakine YENİDEN KURULMADAN geçer.
## Örtü kapanınca dünyanın düğümü eski bölümden alınır, sahne değişir, yeni bölümün _ready'sinde ona çocuk olarak verilir:
## ağaç bugünküyle aynı olur, eski bölüm tümüyle silinir. _ready ikinci kez çalışmaz, kurulum tekrarlanmaz.
##
##   Emanet.tut(eski_sahne) -> bool        örtü kapanınca (ortulu_gecis "kapandi"); emanete girecek düğüm yoksa false
##   Emanet.iste("camp", self) -> Node3D   yeni bölümün _ready'sinde (CampDay.al bunu yapar); yoksa ya da başka dünyaysa null
##   Emanet.birak()                        kimse istemediyse siler, dünyanın genel ayarlarını sıfırlar
##
## Emanete girecek düğüm: "emanet" kümesinde, "emanet" metası anahtarı ("camp"). İsterse şu işlevleri verir:
##   emanet_olur() -> bool    şu an taşınabilir mi (kurulumu sürüyorsa hayır: geçiş bugünkü gibi tam kurulumla açılır)
##   emanet_temizle()         kimse almadı: çıkışta yapacağı genel temizlik
## Çıkışta (_exit_tree, tree_exiting) genel ayar sıfırlayan düğüm önce Emanet.tasinir(self) sorar: true ise dokunmaz.

const KUME := "emanet"
## Hangi bölüm hangi dünyayı Emanet.iste ile ister. Biten bölümün dünyası sıradakinin istediğiyse HER geçişte (yürüyerek, perdeyle,
## haritadan) ayakta taşınır: oyun açıkken aynı dünya ikinci kez kurulmaz. Ayarı uymazsa (gece, bölge) dünya kendini reddeder.
## Yeni bölüm iste/al ile dünya istiyorsa adı buraya yazılır. EMANET0=1: yalnız yürüyerek geçişte (ölçüm)
const ISTER := {
	"camp": ["9", "10", "10b", "10z", "24o", "25", "43o"],
	"sur": ["37o"],
	"v2": ["10h", "12b", "23", "24"],
}
## Yalnız bu bölgesi ayaktaysa: v2 şehri başka bölgeden söküp yeniden dizmek baştan kurmaktan yavaş (11 > 12b: 56 yerine 69 sn)
const BOLGE := {"v2": "byz_walls"}
static var hep := not OS.has_environment("EMANET0")

static var tasiyor := false              # açıkken _exit_tree temizlikleri bekler
static var olcum := {}                   # son taşımanın süreleri (ms) ve düğüm sayısı
static var _d: Node3D
static var _anahtar := ""
static var _kip := Node.PROCESS_MODE_INHERIT
static var _esya: Node


static func var_mi(anahtar := "") -> bool:
	return is_instance_valid(_d) and (anahtar == "" or anahtar == _anahtar)


## Bu düğüm şu an emanetle taşınıyor mu (kendisi ya da atası)
static func tasinir(n: Node) -> bool:
	return tasiyor and is_instance_valid(_d) and (n == _d or _d.is_ancestor_of(n))


## Perdeli geçiş: eski sahne boşaltılmadan hemen önce. Sıradaki sahne aynı dünyayı istemiyorsa hiçbir şey yapılmaz
static func devret(sahne: Node, yol: String) -> void:
	if not hep or sahne == null or is_instance_valid(_d):
		return
	var b := yol.get_file().get_basename().trim_prefix("chapter")
	for k: String in ISTER:
		if b in (ISTER[k] as Array) and tut(sahne, k):
			print("EMANET devret dunya=%s sonraki=%s" % [k, b])
			return
	var l: Array = []
	for n: Node in sahne.get_tree().get_nodes_in_group(KUME):
		l.append("%s:%s" % [n.get_meta("emanet", ""), n.call("emanet_olur") if n.has_method("emanet_olur") else true])
	print("EMANET yok sonraki=%s ayakta=%s" % [b, l])


static func tut(sahne: Node, yalniz := "") -> bool:
	if sahne == null or not sahne.is_inside_tree():
		return false
	birak()
	for n: Node in sahne.get_tree().get_nodes_in_group(KUME):
		if not (n is Node3D) or n.is_queued_for_deletion() or not sahne.is_ancestor_of(n):
			continue
		if yalniz != "" and (String(n.get_meta("emanet", "")) != yalniz or (BOLGE.has(yalniz) and n.get("region_name") != BOLGE[yalniz])):
			continue
		if n.has_method("emanet_olur") and not n.call("emanet_olur"):
			return false
		var t := Time.get_ticks_usec()
		_d = n
		_anahtar = String(n.get_meta("emanet", ""))
		_kip = n.process_mode
		# Uyanabilen dekor (fıçı, sandık) kayıtları bölümün altındaki yöneticide durur: o da dünyayla gelir, yoksa
		# devrilmiş fıçı yeni bölümde kaybolur, ötekiler tekmeye yanıt vermez
		_esya = _ef().call("ben")
		if _esya != null and _esya.get_parent() == sahne:
			tasiyor = true
			sahne.remove_child(_esya)
		else:
			_esya = null
		tasiyor = true
		# Süren gölgelendirici ısıtması (ShaderWarmup) ağaçtan çıkınca yarım kalır, gizli çizim yüzeyi açık durur: bırakılır
		for w in n.find_children("ShaderWarmup*", "", true, false):
			w.free()
		n.process_mode = Node.PROCESS_MODE_DISABLED
		n.get_parent().remove_child(n)
		olcum = {"cikis_ms": (Time.get_ticks_usec() - t) / 1000.0}
		return true
	return false


## ayar verilirse ve düğümde emanet_uyar(ayar) varsa sorulur: false ise bu dünya işe yaramaz (yeniden kurulur)
static func iste(anahtar: String, ebeveyn: Node, ayar := {}) -> Node3D:
	if not is_instance_valid(_d):
		return null
	if _anahtar != anahtar or (_d.has_method("emanet_uyar") and not _d.call("emanet_uyar", ayar)):
		birak()
		return null
	var t := Time.get_ticks_usec()
	var n := _d
	ebeveyn.add_child(n)
	if is_instance_valid(_esya):
		n.add_child(_esya)
		_ef().set("_ben", _esya)
		_esya_ayikla(_esya)
	n.process_mode = _kip
	tasiyor = false
	_d = null
	_esya = null
	_anahtar = ""
	olcum["giris_ms"] = (Time.get_ticks_usec() - t) / 1000.0
	return n


static func _ef() -> GDScript:
	return load("res://scripts/level/esya_fizik.gd")


## Eski bölümün kendi eşyaları (onunla silindi) kayıttan düşer: tekmede silinmiş düğüme dokunulmasın
static func _esya_ayikla(e: Node) -> void:
	var kalan: Array = []
	for k: Dictionary in e.get("items"):
		var var_ := is_instance_valid(k.get("dugum")) if k.get("kaynak") == "dugum" else is_instance_valid(k.get("kok"))
		if var_:
			kalan.append(k)
		else:
			e.call("_izgaradan", k)
			(e.get("uyanik") as Array).erase(k)
	e.set("items", kalan)


static func birak() -> void:
	tasiyor = false
	if is_instance_valid(_esya) and not _esya.is_inside_tree():
		_esya.free()
	_esya = null
	if is_instance_valid(_d) and not _d.is_inside_tree():
		if _d.has_method("emanet_temizle"):
			_d.call("emanet_temizle")
		_d.free()
	_d = null
	_anahtar = ""
