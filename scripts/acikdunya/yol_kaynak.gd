extends RefCounted
## Yol ağını oyunun dünyasından verir. Eski dünya (World1453): pişmiş yol_veri_eski.res. v2 (IstDunya): pişmiş sur dışı ağı
## (yol_veri_v2.res) ile o bölümde kurulan şehir sokakları (IstSehir.sokak; bölümün oyun alanına göre değişir) birleşir.
## ARAYÜZ (hepsi static): dunya(tree) → "eski" | "v2" | "" · iste(dunya) (iş parçacığında kurmaya başlar)
##   hazir(dunya) → yol_agi örneği ya da null · birak() (dünya değişince)
## Veriyi üreten: yol_pisir.gd (koşu: tests/_cevre/acik_yol_ham.gd + D:/oyun_gecici/mini_yol/pisir.gd)

const AG := preload("res://scripts/acikdunya/yol_agi.gd")
const VERI := "res://scripts/acikdunya/yol_veri_%s.res"

static var _ag := {}            # dünya → yol_agi
static var _is := {}            # dünya → [görev kimliği, kutu]
static var _sokak: Object       # v2 ağının kurulduğu sokak düzeni


static func dunya(tree: SceneTree) -> String:
	if MapView.field(tree) == null:
		return ""
	return "v2" if MapView.v2 else "eski"


static func hazir(d: String) -> RefCounted:
	if d == "v2" and _ag.has(d) and _sokak != IstSehir.sokak:
		_ag.erase(d)
	if _ag.has(d):
		return _ag[d]
	if _is.has(d) and WorkerThreadPool.is_task_completed(_is[d][0]):
		WorkerThreadPool.wait_for_task_completion(_is[d][0])
		var kutu: Array = _is[d][1]
		_is.erase(d)
		if not kutu.is_empty():
			_ag[d] = kutu[0]
			return kutu[0]
	return null


static func iste(d: String) -> void:
	if d == "" or _is.has(d) or hazir(d) != null or not ResourceLoader.exists(VERI % d):
		return
	var kutu: Array = []
	if d == "v2":
		var s: IstSokak = IstSehir.sokak
		if s == null or s.streets.is_empty():
			return                                    # şehir daha kurulmadı: sonraki istekte
		_sokak = s
		var iz := {"occ": s.occ, "x0": s.x0, "z0": s.z0, "nx": s.nx, "nz": s.nz, "g": IstSokak.G}
		var st: Array = s.streets.duplicate()
		_is[d] = [WorkerThreadPool.add_task(func() -> void: kutu.append(birlestir(_oku(d), st, iz)), false, "yol_agi_v2"), kutu]
	else:
		_is[d] = [WorkerThreadPool.add_task(func() -> void:
			var a := AG.new()
			a.kur(_oku(d))
			kutu.append(a), false, "yol_agi_eski"), kutu]


static func birak() -> void:
	for d: String in _is:
		WorkerThreadPool.wait_for_task_completion(_is[d][0])
	_is.clear()
	_ag.clear()
	_sokak = null


static func _oku(d: String) -> Dictionary:
	return (ResourceLoader.load(VERI % d, "", ResourceLoader.CACHE_MODE_IGNORE) as Resource).get_meta("ag")


## Sur dışı ağı + şehir sokakları: kapının içindeki nokta en yakın sokağa bağlanır
static func birlestir(dis: Dictionary, sokaklar: Array, iz: Dictionary) -> RefCounted:
	var a := AG.new()
	a.engel_kur(dis["engel"])
	a.kur(AG.birles(dis, AG.sokaktan(sokaklar, iz, a), iz))
	return a
