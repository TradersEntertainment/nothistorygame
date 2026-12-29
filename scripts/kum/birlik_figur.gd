extends RefCounted
## BİRLİK FİGÜRÜ: gerçek kişinin (Person + kadro modeli + elindeki silah) bütün hareketlerini bir kez pişirir; sonra yüzlercesi tek
## çizimle, her biri KENDİ hareketinde oynar. Donuk kopya değildir: kemik matrisleri dokuda, derileme köşe gölgelendiricisinde.
##   const Figur := preload("res://scripts/kum/birlik_figur.gd")
##   var f := Figur.al({"model": "asker_yeniceri_mavi", "silah": "kilic"})      # silah: "" kilic mizrak mizrak_kalkan kilic_kalkan yay tufek:<ad>
## tanim'da ayrıca: "kisi": {Person seçenekleri: renk, başlık…} (ayrı figür), "dur_sn": bekleme klibinin süresi (varsayılan 5), "yalniz": [klip adları] (yoksa hepsi), "klip": {ad: tarif} (tabloya eklenir ya da ezer), "n", "at"
##   mm.mesh = f.aglar[0]; mmi.material_override = f.malz;  f.klip["yuru"] -> [ilk satır, kare, döngü, süre sn, yol m]
## Aynı figürün 4 ayrıntı basamağı (aglar[0..3]) aynı köşelerden çıkar: basamak değişince poz, yer ve renk değişmez (zıplama yok).
##
## MultiMesh satırı (20 sayı; use_colors, use_custom_data): x0 x1 z0 z1 | y0 y1 yön0 yön1 | klipA fazA0 fazA1 klipB+boy | renk rgb 1 | fazB0 fazB1 karış0 karış1
## (0: önceki adım, 1: şimdiki adım; gölgelendirici `b_ara` ile arasını bulur, böylece satırlar yalnız benzetim adımında yazılır).
## klipB'nin kesir kısmı boydur: boy = BOY_EN_AZ + kesir * BOY_PAY. karış 1: yalnız A.

const Bekle := preload("res://scripts/veri/bekle.gd")
const Evre := preload("res://scripts/veri/evre.gd")

const GDeri := preload("res://scripts/npc/g_deri.gd")
const GDeriPisir := preload("res://scripts/npc/g_deri_pisir.gd")
const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
const Isik := preload("res://scripts/level/isik.gd")
const MizrakHamle := preload("res://scripts/npc/mizrak_hamle.gd")
const Talim := preload("res://scripts/kum/birlik_talim.gd")
const SURUM := 16
const FPS := 12.0
const BOY_EN_AZ := 0.95
const BOY_PAY := 0.1
const UCGEN := [16000, 5200, 1700, 520]      # basamak başına hedef üçgen
const KLASOR := "user://birlik_onbellek"

## Duruş anahtarları Rig.STATIC_POSES sırasıyla: gövde, sol bacak, sağ bacak, sol diz, sağ diz, sol kol, sağ kol, sol dirsek, sağ dirsek, kol açıklığı, kalça y
const DUZ := [0.0, 0.0, 0.0, 0.05, 0.05, -0.1, -0.1, -0.2, -0.2, 0.0, 0.0]
const COMUK := [0.1, -1.36, 0.4, 1.26, 1.5, -0.7, -0.7, -1.25, -1.25, 0.0, -0.45]      # sol ayak önde tam basar, sağ diz yerde, sağ ayak parmak ucunda
const COMUK2 := [0.2, -1.36, 0.4, 1.26, 1.5, -0.78, -0.72, -1.2, -1.32, 0.05, -0.47]      # diz üstünde bekleyen siner, etrafa bakar
const IRK := [-0.1, -0.35, 0.1, 0.55, 0.45, -1.5, -1.3, -1.7, -1.6, 0.12, -0.08]
const COS_A := [-0.1, 0.05, -0.05, 0.1, 0.1, -2.75, -2.6, -0.25, -0.3, 0.2, 0.0]
const COS_B := [0.02, -0.12, -0.1, 0.35, 0.35, -2.1, -2.0, -0.9, -0.9, 0.15, -0.05]
const IT_A := [0.38, -0.5, 0.35, 0.35, 0.15, -1.5, -1.5, -0.12, -0.12, -0.1, -0.05]      # tokmağı namluya iter
const IT_B := [0.02, -0.16, 0.1, 0.1, 0.05, -1.0, -1.0, -1.5, -1.5, -0.1, 0.0]
const SADAK_A := [0.04, -0.1, 0.06, 0.12, 0.05, -0.35, 0.45, -0.5, -1.7, 0.12, -0.15]      # sadaktan ok çeker
const SADAK_B := [0.06, -0.12, 0.08, 0.12, 0.05, -0.8, -0.55, -0.45, -1.75, 0.3, 0.05]      # oku kirişe oturtur
const YORGUN_A := [0.78, -1.2, -1.05, 0.12, 0.05, -0.8, -0.75, -0.4, -0.35, -0.02, 0.0, -0.4]      # belden eğilir, kalça geride, bacaklar dik; eller uyluklarda
const YORGUN_B := [0.7, -1.1, -0.95, 0.12, 0.05, -0.74, -0.69, -0.42, -0.37, -0.02, 0.0, -0.36]

## Klip tarifleri. tur: "rig" (Rig'in kendi boşta/yürüyüş hareketi; hiz m/sn), "ual" (LimbAnim klibi), "poz" (anahtar duruşlar [[t 0..1, duruş]…]),
## "is" (Rig işi; k: iş ya da çizelgesi [[0..1, iş]…]; "ek" verilirse baş ve gövde ona biner, "d" ise sonu başına dikilir, "isin": işin oturması için önden geçen sn, "gecis": iş değişirken kolun süresi, sn), "hamle" (mızrak dürtüşü [[t, h]…]), "talim" (tüfek talimi). d: döngü
## ek: klibin üstüne binen küçük hareket (_ek_koy). bas: [[t, sağa sola, aşağı yukarı]…] başın bakışı; agir: ağırlığı bir bacaktan öbürüne verme (m);
##   evre: ağırlığın başladığı yer; govde: gövdenin yana dönüşü; ayak: [sol, sağ] bacağın öne açısı (rad), duran erin basışı;
##   kol: [sol öne, sol içe, sağ öne, sağ içe] (rad) kolların düzeltmesi
const IS_GECIS := 0.4      # iş çizelgesinde bir işten öbürüne geçiş (sn); klipte "gecis" ile değişir
const KOL_YAY := [-0.42, 0.2, -0.12, 0.13]      # yay tutan sol el uyluğun önünde
const KOL_YAKIN := [-0.16, 0.13, -0.12, 0.13]      # bekleyenin kolu gövdeye yakın ve biraz önde (kalın kaftanda kollar açık duruyordu)
const EK_A := {"bas": [[0.0, 0.0, 0.0], [0.22, 0.38, 0.04], [0.4, 0.34, 0.0], [0.55, -0.12, 0.08], [0.8, -0.3, 0.0], [1.0, 0.0, 0.0]], "agir": 0.035, "ayak": [0.06, -0.03]}
const EK_B := {"bas": [[0.0, -0.2, 0.05], [0.3, -0.5, 0.0], [0.5, -0.45, 0.06], [0.7, 0.1, 0.22], [0.85, 0.05, 0.2], [1.0, -0.2, 0.05]], "agir": 0.045, "evre": 0.4, "ayak": [-0.05, 0.06]}
const EK_C := {"bas": [[0.0, 0.1, 0.16], [0.3, 0.05, 0.3], [0.55, 0.3, 0.05], [0.8, 0.25, 0.0], [1.0, 0.1, 0.16]], "agir": 0.04, "evre": 0.7, "ayak": [0.06, -0.04]}
## Yanındakiyle konuşan (sağ/sol: kişinin kendi yanı): başı ona dönük, sözüne başıyla katılır, arada öne bakar
const EK_KONUS_R := {"bas": [[0.0, -0.95, 0.05], [0.1, -1.0, 0.16], [0.18, -0.95, 0.0], [0.3, -1.0, 0.13], [0.45, -0.9, 0.02], [0.6, -0.25, 0.06], [0.72, -0.2, 0.04], [0.85, -0.95, 0.12], [1.0, -0.95, 0.05]], "agir": 0.03, "govde": -0.2, "ayak": [0.03, -0.06]}
const EK_KONUS_L := {"bas": [[0.0, 0.9, 0.02], [0.15, 0.98, 0.0], [0.3, 0.95, 0.14], [0.38, 0.95, 0.02], [0.52, 1.0, 0.12], [0.7, 0.9, 0.0], [0.82, 0.3, 0.05], [0.9, 0.35, 0.05], [1.0, 0.9, 0.02]], "agir": 0.03, "evre": 0.5, "govde": 0.2, "ayak": [-0.06, 0.03]}
const TEMEL := {
	"dur": {"tur": "rig", "n": 61, "d": true, "isin": 2.0, "ek": EK_A},
	"dur2": {"tur": "rig", "n": 61, "d": true, "isin": 3.1, "ek": EK_B},
	"konus_r": {"tur": "is", "k": [[0.0, "sohbet_el"], [0.5, "sohbet_dinle"]], "sn": 6.0, "n": 61, "d": true, "isin": 2.6, "ek": EK_KONUS_R},      # eliyle anlatır; silahlı eli yerinde
	"konus_l": {"tur": "is", "k": [[0.0, "sohbet_dinle"], [0.5, "sohbet_el"]], "sn": 6.0, "n": 61, "d": true, "isin": 2.6, "ek": EK_KONUS_L},
	"yuru": {"tur": "rig", "n": 17, "d": true, "hiz": 1.45},
	"kos": {"tur": "rig", "n": 15, "d": true, "hiz": 3.6},
	"kac": {"tur": "ual", "k": "Sprint_Loop", "d": true, "hiz": 4.6, "n": 15},
	"comel": {"tur": "poz", "elde": "hazir", "sn": 1.6, "n": 20, "p": [[0.0, DUZ], [0.14, COMUK], [0.42, COMUK2], [0.6, COMUK2], [0.86, COMUK], [1.0, DUZ]]},
	"irkil": {"tur": "poz", "elde": "hazir", "sn": 0.6, "n": 9, "p": [[0.0, DUZ], [0.28, IRK], [0.55, IRK], [1.0, DUZ]]},
	"sevin": {"tur": "poz", "sn": 1.1, "n": 14, "d": true, "p": [[0.0, COS_B], [0.35, COS_A], [0.6, COS_A], [1.0, COS_B]]},
	"soluk": {"tur": "poz", "elde": "capraz", "sn": 2.4, "n": 16, "d": true, "p": [[0.0, YORGUN_A], [0.5, YORGUN_B], [1.0, YORGUN_A]]},
	"ol_a": {"tur": "dus", "sn": 1.25, "n": 16, "yon": 1.0, "yan": 1.0},
	"ol_b": {"tur": "dus", "sn": 0.95, "n": 13, "yon": -1.0},
	"ol_c": {"tur": "dus", "sn": 1.05, "n": 14, "yon": 1.0},
}
const TAKIM := {
	"kilic": {"savun": {"tur": "ual", "k": "Sword_Idle", "d": true}, "vur_a": {"tur": "ual", "k": "Sword_Regular_A"}, "vur_b": {"tur": "ual", "k": "Sword_Regular_B"},
		"hucum": {"tur": "ual", "k": "Jog_Fwd_Loop", "d": true, "hiz": 3.4}},
	"mizrak": {"savun": {"tur": "hamle", "sn": 1.6, "n": 12, "d": true, "h": [[0.0, -0.35], [0.5, -0.22], [1.0, -0.35]]},
		"vur_a": {"tur": "hamle", "sn": 1.0, "n": 17, "h": [[0.0, -0.35], [0.28, -1.0], [0.43, 1.0], [0.53, 0.94], [1.0, -0.35]]},
		"vur_b": {"tur": "hamle", "sn": 1.0, "n": 17, "h": [[0.0, -0.35], [0.2, -0.8], [0.4, 0.8], [0.48, 0.75], [1.0, -0.35]], "egim": 0.16}},
	"yay": {"savun": {"tur": "poz", "sn": 1.4, "n": 10, "d": true, "p": [[0.0, IRK], [0.5, DUZ], [1.0, IRK]]}, "vur_a": {"tur": "ual", "k": "Melee_Hook"}, "vur_b": {"tur": "ual", "k": "Melee_Hook"},
		"doldur": {"tur": "poz", "sn": 3.6, "n": 30, "p": [[0.0, DUZ], [0.12, DUZ], [0.32, SADAK_A], [0.46, SADAK_A], [0.64, SADAK_B], [0.93, SADAK_B], [1.0, DUZ]]},
		"nisan": {"tur": "is", "k": "aim", "sn": 0.8, "n": 11}, "ates": {"tur": "is_birak", "k": "aim", "sn": 0.5, "n": 8}},
	"tufek": {"dur": {"tur": "talim", "f": [["capraz", 0.0]], "sn": 6.0, "n": 61, "d": true, "isin": 1.5, "ek": EK_A}, "dur2": {"tur": "talim", "f": [["dayali", 0.0]], "sn": 6.0, "n": 61, "d": true, "isin": 1.5, "ek": EK_B},
		"dur3": {"tur": "talim", "f": [["hazir", 0.0]], "sn": 6.0, "n": 61, "d": true, "isin": 1.5, "ek": EK_C},
		"konus_r": {"tur": "talim", "f": [["dayali", 0.0]], "sn": 6.0, "n": 61, "d": true, "isin": 1.5, "ek": EK_KONUS_R}, "konus_l": {"tur": "talim", "f": [["capraz", 0.0]], "sn": 6.0, "n": 61, "d": true, "isin": 1.5, "ek": EK_KONUS_L},
		"nisan": {"tur": "talim", "f": [["hazir", 0.0], ["nisan", 0.45]], "sn": 0.7, "n": 10}, "ates": {"tur": "talim", "f": [["nisan", 0.0]], "sn": 0.5, "n": 9, "tetik": 0.02},
		"doldur": {"tur": "talim", "f": [["doldur", 0.6]], "sn": 7.0, "n": 57}, "hazir": {"tur": "talim", "f": [["capraz", 0.0], ["hazir", 0.4]], "sn": 0.55, "n": 8},
		"savun": {"tur": "talim", "f": [["sungu", 0.0]], "sn": 2.0, "n": 16, "d": true, "isin": 0.6},
		"vur_a": {"tur": "talim", "f": [["sungu_geri", 0.24], ["sungu_it", 0.16], ["sungu", 0.5]], "sn": 1.0, "n": 17}, "vur_b": {"tur": "talim", "f": [["sungu_geri", 0.2], ["sungu_it", 0.18], ["sungu", 0.5]], "sn": 1.0, "n": 17},
		"hucum": {"tur": "rig", "n": 15, "d": true, "hiz": 3.6, "talim": "sungu"}, "yuru": {"tur": "rig", "n": 17, "d": true, "hiz": 1.35, "talim": "capraz"}, "kos": {"tur": "rig", "n": 15, "d": true, "hiz": 3.4, "talim": "capraz"}},
	"": {"is": {"tur": "poz", "sn": 1.9, "n": 20, "d": true, "p": [[0.0, IT_B], [0.32, IT_A], [0.5, IT_A], [1.0, IT_B]]}},
}

static var _hazir := {}


class F:
	var govde := 9999             # kemik numarası bundan küçükse gövde, değilse eldeki eşya
	var aglar: Array[ArrayMesh] = []
	var ucgen := PackedInt32Array()
	var doku: ImageTexture
	var klip := {}                 # ad -> [ilk satır, kare, döngü, süre (sn), yol (m; döngü başına), vuruş anı (0..1)]
	var bayrak: Array = []         # sancaklı figürde satır başına gönderin yeri (Transform3D); kumaşı ayrı düğüm dalgalandırır
	var agiz := Vector3(0, 1.4, 0.9)      # ateş anında namlu ağzı (kişinin yereli)
	var klip_no := {}              # ad -> gölgelendiricideki sıra
	var malz: ShaderMaterial
	var at: F                      # atlı figürde atın kendisi: aynı satırlar, aynı klipler


## Klibi yoksa en yakını
const YERINE := {"comel": "irkil", "hucum": "kos", "dur2": "dur", "dur3": "dur", "konus_r": "dur", "konus_l": "dur", "vur_b": "vur_a", "savun": "dur", "vur_a": "irkil", "nisan": "dur", "ates": "dur", "doldur": "dur", "hazir": "dur", "kos": "yuru"}


static func al(tanim: Dictionary) -> F:
	var key := _anahtar(tanim)
	if _hazir.has(key):
		return _hazir[key]
	var ham := _oku(key, _model(tanim))
	if ham.is_empty():
		# Callable ile: bölünmeden çağrılınca hiç beklemez, sonucu hemen döner
		ham = (_pisir_atli if tanim.has("at") else _pisir).call(tanim, false)
		if not ham.is_empty():
			_yaz(_yer(key, _model(tanim)), ham)
	return _bitir(tanim, key, ham)


static func _anahtar(tanim: Dictionary) -> String:
	return JSON.stringify(tanim) + str(Props.outlines)


## Beklemeden alınabilir mi (bellekte ya da önbellekte)
static func hazir_mi(tanim: Dictionary) -> bool:
	var key := _anahtar(tanim)
	return _hazir.has(key) or FileAccess.file_exists(_dosya(key, _model(tanim)))


static var _piser := {}

## Kare kare pişirir (ilk kurulum donmasın): `await Figur.hazirla(tanim)`; sonra al() beklemeden verir
static func hazirla(tanim: Dictionary) -> void:
	var key := _anahtar(tanim)
	var tree := Engine.get_main_loop() as SceneTree
	while _piser.has(key):
		await tree.process_frame
	if hazir_mi(tanim):
		return
	_piser[key] = true
	# Modelin dosyası ayrı iş parçacığında açılır (giydirme sonra bellekten alır)
	var yol := "res://assets/models/g/kadro/%s.glb" % _model(tanim)
	var tut: Resource = null
	if not ResourceLoader.has_cached(yol) and ResourceLoader.exists(yol) and ResourceLoader.load_threaded_request(yol) == OK:
		while ResourceLoader.load_threaded_get_status(yol) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		tut = ResourceLoader.load_threaded_get(yol)
	var ham: Dictionary = await (_pisir_atli if tanim.has("at") else _pisir).call(tanim, true)
	await tree.process_frame
	_adim()
	if not _hazir.has(key):
		_bitir(tanim, key, ham)
	_adim("kur")
	_piser.erase(key)
	tut = null
	if not ham.is_empty():
		await _yurut([_yaz.bind(_yer(key, _model(tanim)), ham)] as Array[Callable], true)      # sıkıştırma da ayrı iş parçacığında


## Modelin geçerli adı (yenisiyle değiştirilmiş modelde ağ yeniden, doku eski addan geliyordu: gövde mozaik oluyordu)
static func _model(tanim: Dictionary) -> String:
	var ad := str(tanim.get("model", ""))
	var y := Esleme.guncel(ad)
	return y if y != "" else ad


static func _bitir(tanim: Dictionary, key: String, ham: Dictionary) -> F:
	var ad := str(ham.get("model", _model(tanim)))      # doku, ağın çıktığı modelden
	if not ham.is_empty() and ad != _model(tanim):
		push_warning("BIRLIK figur: %s yerine %s giyildi" % [_model(tanim), ad])
	var f := _kur(ham, GDeriPisir.malzeme(ad)) if not ham.is_empty() else null
	if f != null:
		f.malz.set_shader_parameter("b_beyaz", GDeriPisir.beyaz_uv(ad))
	if f != null and ham.has("at"):
		var a: Dictionary = (ham["at"] as Dictionary).merged({"klip": ham["klip"], "bayrak": [], "agiz": Vector3.ZERO})
		f.at = _kur(a, _at_malz(tanim["at"]))
	_hazir[key] = f
	return f


# ------------------------------------------------------------------ önbellek

## HIZ (28 Aralık): yalnız kendi modelinin izi (g_deri_pisir.gd model_izi): başka bir kişi modeli yenilenince baştan pişmez
static func _dosya(key: String, ad: String) -> String:
	var s := "%s|%d|%s|%s" % [key, SURUM, GDeriPisir.tuz_kod(), GDeriPisir.model_izi(ad)]
	for b in ["birlik_figur.gd", "birlik_talim.gd"]:
		var y: String = "res://scripts/kum/" + b
		s += FileAccess.get_md5(y if FileAccess.file_exists(y) else y + "c")
	return "%s/%s.bin" % [KLASOR, s.md5_text()]


static func _oku(key: String, ad: String) -> Dictionary:
	var y := _dosya(key, ad)
	if not FileAccess.file_exists(y):
		return {}
	var f := FileAccess.open_compressed(y, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return {}
	var v: Variant = f.get_var()
	return v if v is Dictionary and (v as Dictionary).has("aglar") and str((v as Dictionary).get("model", "")) == ad else {}      # başka kişinin ağı okunmaz


## Yazılacak dosya ("": bu modelin ağı şimdi diske yazılmaz). Ortak sözlüklere bakar: ana iş parçacığında çağrılır
static func _yer(key: String, ad: String) -> String:
	return "" if GDeriPisir.taze_model(ad) else _dosya(key, ad)


## y: _yer'in verdiği yol. Başka iş parçacığında koşabilir
static func _yaz(y: String, ham: Dictionary) -> void:
	if y == "":
		return
	DirAccess.make_dir_recursive_absolute(KLASOR)
	var f := FileAccess.open_compressed(y + ".tmp%d" % OS.get_process_id(), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return
	f.store_var(ham)
	f.close()
	DirAccess.rename_absolute(y + ".tmp%d" % OS.get_process_id(), y)


# ------------------------------------------------------------------ pişirme

## Pişerken toplanan köşeler (dizi sınıfta durur: sözlükteki dizi "as" ile kopyalanıyordu)
class Parca:
	var bag: Array = []            # [kemik, bağ duruşu]
	var esya: Array = []           # eldeki ağlar; her biri bir kemik
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var b := PackedFloat32Array()
	var w := PackedFloat32Array()
	var i := PackedInt32Array()
	var son := 0                   # gövde köşelerinin sayısı (eşya bundan sonra)
	var doku: Image                # gövdenin dokusu (uzak basamakta köşe rengi buradan)
	var beyaz := Vector2.ZERO      # dokunun beyaz noktası
	var taban := PackedInt32Array()      # yere oturtmada bakılan köşeler


static func _silah_ver(p: Person, silah: String) -> Node:
	if silah.begins_with("tufek:"):
		var ad := silah.substr(6)
		var t := Talim.tak(p, ad.trim_suffix("+sungu"), {"tohum": 7, "bekleme": "capraz", "sungu": ad.ends_with("+sungu")})
		t.set_process(false)
		return t
	match silah:
		"kilic", "kilic_kalkan":
			var sw := Node3D.new()
			sw.set_meta("esya_tur", "sword")
			p.set_meta("armed", true)
			p._elbow_r.add_child(sw)
			sw.position = Vector3(0, -0.28, 0.02)
			sw.rotation_degrees = Vector3(60, 0, 0)
			Blades.kilij(sw)
			if silah == "kilic_kalkan":
				p.equip("shield")
		"mizrak": p.equip("spear")
		"mizrak_kalkan": p.equip("spear_shield")
		"yay": p.equip("bow")
		"sancak":
			p.equip("flag", Color.WHITE)
	return null


static func takim(silah: String) -> String:
	if silah.begins_with("tufek:"):
		return "tufek"
	return {"kilic": "kilic", "kilic_kalkan": "kilic", "mizrak": "mizrak", "mizrak_kalkan": "mizrak", "yay": "yay"}.get(silah, "")


## bol: aşamalar ve klipler arasında bir kare bekler, ağ sadeleştirme iş parçacığında
static func _pisir(tanim: Dictionary, bol := false) -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	_adim()
	var tasiyan: Node = tree.root.get_node_or_null("GameState")
	if tasiyan == null:
		tasiyan = tree.root
	# PİŞEN KİŞİ KOMŞUSUNA BAKMAZ (29 Aralık): bütün figürler aynı gizli noktada kurulur. İki yeniçeri aynı anda pişince çeşit kuralı (g_deri_cesit.gd
	# KARDES: yan yana aynı adam durmasın) birine öbürünün modelini giydiriyor, ağ yanlış adla diske yazılıyordu: ovadaki okçular mozaik gibi görünüyordu
	var anahtar := _anahtar(tanim)
	var ev := Evre.basla(anahtar)
	var p := Person.new({"n": int(tanim.get("n", 3))}.merged(tanim.get("kisi", {}), true))
	p.set_meta("gderi_model", _model(tanim))
	for m in ["no_talk", "no_chat", "no_yield"]:
		p.set_meta(m, true)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	tasiyan.add_child(p)
	p.global_position = Vector3(0, -900, 0)      # görünür kalmalı (GDeri gizli eşyayı kavratmaz); aynı karede kalkar
	if bol:
		p.remove_from_group("persons")      # birkaç kare sahnede kalır: kimse onu kişi saymasın
	var silah := str(tanim.get("silah", ""))
	_adim("kisi")
	var talim := _silah_ver(p, silah)
	Evre.bitir(ev)
	_adim("silah")
	if bol:
		await tree.process_frame
		_adim()
	ev = Evre.basla(anahtar)
	var g = GDeriPisir.hazirla(p)
	Evre.bitir(ev)
	_adim("giydir")
	if g == null:
		push_error("BIRLIK figur modeli yok: %s" % tanim)
		tasiyan.remove_child(p)
		p.queue_free()
		return {}
	var la := LimbAnim.new()
	p.add_child(la)
	la.set_process(false)
	la.bind(p.rig)
	var s := {"p": p, "g": g, "talim": talim, "la": la, "silah": silah, "mizrak": p._elbow_r.get_node_or_null("Spear"), "gonder": [], "kumas": null}
	if silah == "sancak":
		# Kumaş figüre girmez: dalgalanan ayrı düğümdür, yeri her satırda yazılır
		for c in p.find_children("Sanc*", "", true, false):
			s["kumas"] = c
			break
	if bol:
		await tree.process_frame
		_adim()
	s["bol"] = bol
	var parca: Parca = await _parcalar(s)
	var tarif: Dictionary = TEMEL.duplicate()
	tarif.merge(TAKIM[takim(silah)], true)
	tarif.merge(tanim.get("klip", {}), true)
	if tanim.has("dur_sn"):
		for ad: String in ["dur", "dur2", "dur3", "konus_r", "konus_l"]:
			if tarif.has(ad):
				tarif[ad] = (tarif[ad] as Dictionary).merged({"sn": float(tanim["dur_sn"]), "n": roundi(float(tanim["dur_sn"]) * FPS) + 1}, true)
	if tanim.has("yalniz"):
		for ad: String in tarif.keys():
			if ad != "dur" and not ad in tanim["yalniz"]:
				tarif.erase(ad)
	s["kol"] = KOL_YAY if silah == "yay" else KOL_YAKIN if silah in ["kilic", ""] else []      # iki eli boş ya da yanında silah tutan; mızrak, kalkan ve tüfek kendi tutuşunda
	var klipler := {}
	var satirlar: Array[PackedFloat32Array] = []
	var agiz := Vector3(0, 1.4, 0.9)
	for ad: String in tarif:
		var t: Dictionary = tarif[ad]
		if bol:
			await tree.process_frame
		if ad == "ates" and talim != null:
			talim.yap("nisan", 0.0)
			talim._process(0.0)
			agiz = p.global_transform.affine_inverse() * (talim.agiz() as Vector3)
		var r: Array = await _klip(s, parca, t)
		var vs := 0.45
		if t["tur"] == "ual":
			vs = LimbAnim.hit_time(str(t["k"])) / maxf(LimbAnim.length(str(t["k"])), 0.01)
		klipler[ad] = [satirlar.size(), (r[0] as Array).size(), bool(t.get("d", false)), r[1], r[2], clampf(vs, 0.2, 0.7)]
		satirlar.append_array(r[0])
	var giyilen := str(g.ad)      # aşağıdaki bekleyişte kişi silinmiş olur
	tasiyan.remove_child(p)
	p.queue_free()
	var son := []
	await _yurut([func() -> void: son.append(_paket(_aglar(parca, satirlar[0]), satirlar))] as Array[Callable], bol)
	var ham: Dictionary = son[0]
	ham["klip"] = klipler
	ham["bayrak"] = s["gonder"]
	ham["agiz"] = agiz
	ham["govde"] = parca.bag.size()
	ham["model"] = giyilen
	return ham


## Kare payı (mikrosaniye): kademeli pişirme karenin en çok beşte ikisini alır, en az PAY_US (yavaş makinede sabit 5 ms ile
## hazırlık dakikaya çıkıyordu)
const PAY_US := 5000
static var _pay := PAY_US
static var pay_en := 40000      # us; oyun sürerken pişiren (kalabalik_canli) düşürür: yavaş kareyi pişirme daha da yavaşlatmasın
static var pay0 := OS.has_environment("BIRLIK_PAY0")

## BIRLIK_OLC=1: kademeli pişirmede bir karede 30 ms'den uzun süren adımı yazar
static var _olc := OS.has_environment("BIRLIK_OLC")
static var _olc_t := 0

static func _adim(ad := "") -> void:
	if not _olc:
		return
	var t := Time.get_ticks_usec()
	if ad != "" and t - _olc_t > 30000:
		printerr("OLC %s %d ms" % [ad, (t - _olc_t) / 1000])
	_olc_t = t

static func _nefes(s: Dictionary) -> void:
	if Time.get_ticks_usec() - int(s.get("t0", 0)) > _pay:
		_adim("satir")
		await (Engine.get_main_loop() as SceneTree).process_frame
		_pay = clampi((Time.get_ticks_usec() - int(s.get("t0", Time.get_ticks_usec()))) * 2 / 5, PAY_US, maxi(PAY_US, pay_en))
		s["t0"] = Time.get_ticks_usec()
		_adim()


## Köşe işleri: kademeli pişirmede ayrı iş parçacığında (ağ ve doku dizileri önceden ana iş parçacığında alınmış olur)
static func _yurut(isler: Array[Callable], bol: bool) -> void:
	var hepsi := func() -> void:
		for i: Callable in isler:
			i.call()
	if not bol:
		hepsi.call()
		return
	var no := WorkerThreadPool.add_task(hepsi)
	while not WorkerThreadPool.is_task_completed(no):
		await (Engine.get_main_loop() as SceneTree).process_frame
	Bekle.gorev(no)


## Kemikler: [modelin deri bağları…, eşya ağları…]; köşeler bir kez
static func _parcalar(s: Dictionary) -> Parca:
	var p: Person = s["p"]
	var g = s["g"]
	var skel: Skeleton3D = g.skel
	var ust_ := float(GDeriPisir.ust(str(g.ad)))
	var boy_ := ust_ + float(GDeriPisir.DOKU + GDeriPisir.PAD)
	var byz := GDeriPisir.beyaz_uv(str(g.ad))
	var ton := GDeriPisir.ton_rengi(p)
	var o := Parca.new()
	var isler: Array[Callable] = []
	for c in g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or mi.has_meta("kucak_ortusu"):
			continue
		_derili(o, isler, mi, skel, func(u: Vector2) -> Vector2: return Vector2(u.x, (ust_ + u.y * float(GDeriPisir.DOKU)) / boy_), ton)
	o.beyaz = byz
	var dm := GDeriPisir.malzeme(str(g.ad)) as BaseMaterial3D
	var dim: Image = dm.albedo_texture.get_image() if dm != null and dm.albedo_texture != null else null
	isler.append(func() -> void:
		o.son = o.v.size()
		if dim != null:
			var im: Image = dim.duplicate()
			if im.is_compressed():
				im.decompress()
			im.resize(maxi(1, im.get_width() / 2), maxi(1, im.get_height() / 2), Image.INTERPOLATE_BILINEAR)
			o.doku = im)
	# Elindekiler: her ağ kendi kemiği
	for c in p.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if s["kumas"] != null and (mi == s["kumas"] or (s["kumas"] as Node).is_ancestor_of(mi)):
			continue
		if mi.mesh == null or g.model.is_ancestor_of(mi) or (not mi.is_visible_in_tree() and not _talim_parcasi(mi, s)):
			continue
		var yuzler: Array[Callable] = []
		for si in mi.mesh.get_surface_count():
			_esya_yuzey(o, yuzler, mi, si, byz)
		isler.append(func() -> void:
			var once: int = o.n.size()
			for y: Callable in yuzler:
				y.call()
			if o.n.size() > once:
				o.esya.append(mi))
	isler.append(_taban_sec.bind(o))
	_adim("dizi")
	await _yurut(isler, s["bol"])
	_adim()
	return o


## Yere oturtmada bakılan köşeler: yalnız çizilenlerden (dizinde geçmeyen artık köşe kişiyi havada bırakıyordu)
static func _taban_sec(o: Parca) -> void:
	var gv := {}
	for k in o.i:
		if k < o.son:
			gv[k] = true
	var l := gv.keys()
	for j in range(0, l.size(), maxi(1, l.size() / 900)):
		o.taban.append(l[j])


## Derili ağın köşeleri; uv: doku yerini çevirir, ton: köşe rengi (alfa işaretleri korunur)
static func _derili(o: Parca, isler: Array[Callable], mi: MeshInstance3D, skel: Skeleton3D, uvc: Callable, ton: Color) -> void:
	var b0: int = o.bag.size()
	for b in mi.skin.get_bind_count():
		var bi := mi.skin.get_bind_bone(b)
		if bi < 0:
			bi = skel.find_bone(mi.skin.get_bind_name(b))
		o.bag.append([maxi(bi, 0), mi.skin.get_bind_pose(b)])
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		isler.append(_deri_isle.bind(o, arr, b0, uvc, ton))


static func _deri_isle(o: Parca, arr: Array, b0: int, uvc: Callable, ton: Color) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var kc: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var bpv := bo.size() / maxi(v.size(), 1)
	var taban: int = o.n.size()
	for k in v.size():
		o.v.append(v[k])
		o.n.append(nr[k] if nr.size() > k else Vector3.UP)
		var ka := roundi(kc[k].a * 255.0) if kc.size() > k else 255
		o.c.append(ton if ka < 237 or ka > 254 else Color(ton.r, ton.g, ton.b, ka / 255.0))
		o.u.append(uvc.call(uv[k] if uv.size() > k else Vector2.ZERO))
		# En ağır 4 kemik
		var ag := []
		for j in bpv:
			if we[k * bpv + j] > 0.0:
				ag.append([we[k * bpv + j], bo[k * bpv + j] + b0])
		if ag.size() > 4:
			ag.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
			ag.resize(4)
		var top := 0.0
		for a: Array in ag:
			top += a[0]
		for j in 4:
			o.b.append(float(ag[j][1]) if j < ag.size() else 0.0)
			o.w.append(float(ag[j][0]) / top if j < ag.size() and top > 0.0 else 0.0)
	for k in ix:
		o.i.append(taban + k)


static func _talim_parcasi(mi: MeshInstance3D, s: Dictionary) -> bool:
	return s["talim"] != null and s["talim"]._harbi != null and s["talim"]._harbi.is_ancestor_of(mi)


static func _esya_yuzey(o: Parca, isler: Array[Callable], mi: MeshInstance3D, si: int, byz: Vector2) -> void:
	var arr := mi.mesh.surface_get_arrays(si)
	if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
		return
	var mt := mi.get_active_material(si) as BaseMaterial3D
	if mt != null and (mt.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or mt.albedo_color.a < 0.99):
		return
	var srgb: bool = mt == null or mt.vertex_color_is_srgb
	var kose_renk: bool = mt == null or mt.vertex_color_use_as_albedo
	var taban := mt.albedo_color if mt != null else Color(0.6, 0.6, 0.6)
	var im: Image = mt.albedo_texture.get_image() if mt != null and mt.albedo_texture != null and arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array else null
	isler.append(_esya_isle.bind(o, arr, im, taban, kose_renk, srgb, byz))


static func _esya_isle(o: Parca, arr: Array, im: Image, taban: Color, kose_renk: bool, srgb: bool, byz: Vector2) -> void:
	var no: int = o.bag.size() + o.esya.size()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var vc: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	# Eşyanın dokusu köşelere işlenir (tek malzeme, tek çizim)
	if im != null:
		im = im.duplicate()
		if im.is_compressed():
			im.decompress()
		im.resize(256, 256, Image.INTERPOLATE_BILINEAR)
	# Köşenin rengi çevresindeki üçgenlerin doku ortalamasıdır (tek piksel alınınca az köşeli mızrak sapında elin kararttığı yer
	# bütün sapa yayılıyordu)
	var top := PackedVector3Array()
	var say := PackedInt32Array()
	if im != null:
		top.resize(v.size())
		say.resize(v.size())
		var ince := 5 if ix.size() < 6000 else 2      # üçgen başına örnek: ince(ince+1)/2
		for t in range(0, ix.size() - 2, 3):
			var ua := uv[ix[t]]
			var ub := uv[ix[t + 1]]
			var uc := uv[ix[t + 2]]
			for a in ince:
				for b in ince - a:
					var ka := (a + 0.34) / ince
					var kb := (b + 0.33) / ince
					var q := ua * ka + ub * kb + uc * (1.0 - ka - kb)
					var px := im.get_pixel(clampi(int(fposmod(q.x, 1.0) * 256.0), 0, 255), clampi(int(fposmod(q.y, 1.0) * 256.0), 0, 255)).srgb_to_linear()
					for j in 3:
						top[ix[t + j]] += Vector3(px.r, px.g, px.b)
						say[ix[t + j]] += 1
	var bas: int = o.n.size()
	for k in v.size():
		o.v.append(v[k])
		o.n.append(nr[k] if nr.size() > k else Vector3.UP)
		var c := taban.srgb_to_linear()
		if im != null:
			var or_ := top[k] / maxf(say[k], 1.0)
			c *= Color(or_.x, or_.y, or_.z)
		elif vc.size() > k and kose_renk:
			c *= vc[k].srgb_to_linear() if srgb else vc[k]
		c = c.linear_to_srgb()      # malzeme köşe rengini sRGB okur (doğrusal yazılınca eldekiler kararıyordu)
		o.c.append(Color(c.r, c.g, c.b, 1.0))
		o.u.append(byz)
		o.b.append_array(PackedFloat32Array([no, 0, 0, 0]))
		o.w.append_array(PackedFloat32Array([1, 0, 0, 0]))
	for k in ix:
		o.i.append(bas + k)


## Dik duran gövdeye göre konmuş eşyanın, gövde eğilip alçalınca geldiği yer
static func _govdeyle(r: Rig, dik: Vector3, x: Transform3D) -> Transform3D:
	var ust := (r.body.get_parent() as Node3D).global_transform
	return ust * r.body.transform * Transform3D(Basis.IDENTITY, dik).affine_inverse() * ust.affine_inverse() * x


## Duran erin gövdesi ve bacakları klip boyunca ilk duruşta kalır: Rig'in boşta salınımı ayağı yerde 15 cm kaydırıyordu (ağırlığı "ek" verir)
static func _basis_sabit(s: Dictionary, r: Rig, ek: Dictionary) -> void:
	var ay: Array = ek.get("ayak", [0.0, 0.0])
	# Gövde 1,5 cm çökük: GDeri ayağı o zaman bebeğin (yerinde duran) bileğine basar; yoksa açıdan hesaplıyor, ayak 6-13 cm geziyordu
	s["alt"] = [[r.body, Vector3(0, -0.015, 0), Vector3.ZERO], [r.leg_l, r.leg_l.position, Vector3(-float(ay[0]), 0, -0.05)], [r.leg_r, r.leg_r.position, Vector3(-float(ay[1]), 0, 0.05)],
		[r.knee_l, r.knee_l.position, Vector3(0.05, 0, 0)], [r.knee_r, r.knee_r.position, Vector3(0.05, 0, 0)]]


## İş klibinin adı: düz yazı ya da çizelge [[0..1, iş]…] (o andan sonra o iş; kol arada IS_GECIS sn'de iner kalkar)
static func _is_adi(k: Variant, f: float) -> String:
	if not k is Array:
		return str(k)
	var ad := str(k[0][1])
	for q: Array in k:
		if f >= float(q[0]):
			ad = str(q[1])
	return ad


## Klibin "ek" hareketiyle birlikte satır: kişiye bindirilir, yazılır, kişi eski hâline döner (Rig ve talim kendi hareketini sürdürür)
static func _satir_ek(s: Dictionary, parca: Parca, t: Dictionary, f: float) -> PackedFloat32Array:
	var ek: Dictionary = t.get("ek", {})
	if ek.is_empty():
		return _satir(s, parca)
	var r: Rig = (s["p"] as Person).rig
	var eski := []
	for d: Node3D in [r.body, r.head, r.arm_l, r.arm_r, r.leg_l, r.leg_r, r.knee_l, r.knee_r]:
		if d != null:
			eski.append([d, d.position, d.rotation])
	for e: Array in s.get("alt", []):
		(e[0] as Node3D).position = e[1]
		(e[0] as Node3D).rotation = e[2]
	_ek_koy(r, ek, s.get("kol", []) if str(t["tur"]) != "is" else [], fposmod(f, 1.0))      # iş duruşunun kolu kendinindir
	var o := _satir(s, parca)
	for e: Array in eski:
		(e[0] as Node3D).position = e[1]
		(e[0] as Node3D).rotation = e[2]
	return o


static func _ek_koy(r: Rig, ek: Dictionary, kol: Array, f: float) -> void:
	if r.head and ek.has("bas"):
		var h := _ara((ek["bas"] as Array).map(func(q: Array) -> Array: return [q[0], q.slice(1)]), f)
		r.head.rotation.y = r.head.rotation.y * 0.3 + float(h[0])
		r.head.rotation.x += float(h[1])
	if not kol.is_empty() and r.arm_l and r.arm_r:
		r.arm_l.rotation.x += float(kol[0])
		r.arm_l.rotation.z += float(kol[1])
		r.arm_r.rotation.x += float(kol[2])
		r.arm_r.rotation.z -= float(kol[3])
	if r.body == null or r.leg_l == null or r.leg_r == null:
		return
	r.body.rotation.y += float(ek.get("govde", 0.0))
	# Ağırlık: kalça bir yana kayar ve o yanda yükselir, boşta kalan diz hafif bükülür; ayaklar yerinden oynamaz
	var a := float(ek.get("agir", 0.0))
	if a <= 0.0:
		return
	var x := a * tanh(2.4 * sin((f + float(ek.get("evre", 0.0))) * TAU)) / tanh(2.4)
	var egik := -x * 0.9
	var boy := maxf(r.leg_l.position.y, 0.5)      # kalçanın yerden yüksekliği (gövdenin yereli)
	r.body.position.x += x + sin(egik) * boy
	r.body.rotation.z += egik
	for q: Array in [[r.leg_l, r.knee_l], [r.leg_r, r.knee_r]]:
		(q[0] as Node3D).rotation.z += -x / boy - egik
	var bos := r.leg_l if x * r.leg_l.position.x < 0.0 else r.leg_r
	var diz := r.knee_l if bos == r.leg_l else r.knee_r
	var k := absf(x) / a
	bos.rotation.x -= 0.13 * k
	if diz:
		diz.rotation.x += 0.27 * k


## O anki pozun kemik satırı (kemik başına 3 × RGBA: matrisin üç satırı), en alçak köşe yere oturtulmuş
static func _satir(s: Dictionary, parca: Parca) -> PackedFloat32Array:
	var p: Person = s["p"]
	if s.get("kok") == null:
		s["g"]._wa = 0.0      # bacaklar Rig'den: süreci durmuş modelde kendi bekleme klibi kalıyor, yürüyen kaymış gibi görünüyordu
	# Basan ayağı yere kilitleyen yazım yürüyen kişi içindir; burada kişi yerinde adım atar, kilit bacağı donduruyordu
	var kilit: bool = GDeri._bbk
	GDeri._bbk = false
	s["g"].poz_aktar()
	GDeri._bbk = kilit
	var inv := Transform3D(s.get("don", Basis.IDENTITY), Vector3.ZERO) * p.global_transform.affine_inverse()      # don: düşenin yatışı
	var sp := s.get("mizrak") as Node3D
	var eski := Transform3D.IDENTITY
	if sp != null and s.has("alt"):
		eski = sp.global_transform
		sp.global_transform = _dibi_yerinde(s, sp)
	var mats := _mats(parca, s["g"].skel, inv, Transform3D.IDENTITY)
	if sp != null and s.has("alt"):
		sp.global_transform = eski
	var lo := _taban(parca, mats)
	if s["kumas"] != null:
		var kt := inv * (s["kumas"] as Node3D).global_transform
		kt.origin.y -= lo
		(s["gonder"] as Array).append(kt)
	return _yazi(mats, lo)


## Bekleyenin yere dayalı mızrağı: dibi ilk bastığı yerde kalır, el oynadıkça mızrak dibinin çevresinde döner (dibi toprakta 12 cm geziyordu)
static func _dibi_yerinde(s: Dictionary, sp: Node3D) -> Transform3D:
	var x := sp.global_transform
	if not s.has("dip"):
		var inv := x.affine_inverse()
		var kutu := AABB()
		for mi: MeshInstance3D in sp.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh != null:
				var k := inv * mi.global_transform * mi.get_aabb()
				kutu = k if kutu.size == Vector3.ZERO else kutu.merge(k)
		var ek := kutu.size.max_axis_index()
		var yari := Vector3.ZERO
		yari[ek] = kutu.size[ek] * 0.5
		var a := kutu.get_center() + yari
		var b := kutu.get_center() - yari
		var yerel := a if (x * a).y < (x * b).y else b
		# Tutuş: elin mızrağın ekseni üstündeki izi (düğümün kendi yeri el değildir)
		var tut := (a + b) * 0.5
		var g: Object = s["g"]
		for z: Dictionary in g.get("_zincir"):
			if z["tur"] == "kol" and z["yan"] == "r":
				var kem: Variant = z["kem"][2]
				var no: int = kem if kem is int else (g.get("skel") as Skeleton3D).find_bone(String(kem))
				if no >= 0:
					tut = Geometry3D.get_closest_point_to_segment(inv * ((g.get("skel") as Skeleton3D).global_transform * (g.get("skel") as Skeleton3D).get_bone_global_pose(no).origin), a, b)
		s["dip"] = [yerel, x * yerel, tut]
	var el := x * (s["dip"][2] as Vector3)
	var d0 := x * (s["dip"][0] as Vector3) - el
	var d1 := (s["dip"][1] as Vector3) - el
	if d0.length() < 0.2 or d1.length() < 0.2:
		return x
	var dn := Basis(Quaternion(d0.normalized(), d1.normalized()))
	return Transform3D(dn * x.basis, el + dn * (x.origin - el))


static func _mats(parca: Parca, skel: Skeleton3D, inv: Transform3D, ek: Transform3D) -> Array[Transform3D]:
	var sk := ek * inv * skel.global_transform
	var mats: Array[Transform3D] = []
	for b: Array in parca.bag:
		mats.append(sk * skel.get_bone_global_pose(b[0]) * (b[1] as Transform3D))
	for mi: MeshInstance3D in parca.esya:
		mats.append(ek * inv * mi.global_transform if mi.is_visible_in_tree() else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, 1, 0)))
	return mats


## Gövdenin seyrek köşelerinden en alçağı (eşya sayılmaz)
static func _taban(parca: Parca, mats: Array[Transform3D]) -> float:
	var V := parca.v
	var B := parca.b
	var W := parca.w
	var lo := INF
	for k in parca.taban:
		var y := 0.0
		for j in 4:
			var w := W[k * 4 + j]
			if w > 0.0:
				y += (mats[int(B[k * 4 + j])] * V[k]).y * w
		lo = minf(lo, y)
	return lo


static func _yazi(mats: Array[Transform3D], lo: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for m in mats:
		var b := m.basis
		out.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, m.origin.x, b.x.y, b.y.y, b.z.y, m.origin.y - lo, b.x.z, b.y.z, b.z.z, m.origin.z]))
	return out


# ------------------------------------------------------------------ atlı

## At ve binici aynı satır düzeninde, iki ayrı figür olarak pişer. v: m/sn, kol: [[t, omuz x, omuz z, dirsek]…], egil: gövde, dev: devrilme
const ATLI := {
	"dur": {"v": 0.0, "n": 61, "d": true, "sn": 5.0}, "savun": {"v": 0.0, "n": 25, "d": true, "sn": 2.0, "kol": [[0.0, -1.5, 0.2, -1.1], [1.0, -1.5, 0.2, -1.1]]},
	"yuru": {"v": 1.6, "n": 25, "d": true}, "kos": {"v": 3.7, "n": 17, "d": true}, "hucum": {"v": 7.6, "n": 17, "d": true, "kol": [[0.0, -1.75, 0.15, -0.25], [1.0, -1.75, 0.15, -0.25]], "egil": 0.3},
	"kac": {"v": 7.0, "n": 17, "d": true, "egil": 0.42},
	"vur_a": {"v": 0.0, "n": 15, "sn": 1.1, "kol": [[0.0, -1.5, 0.2, -1.1], [0.3, -2.75, 0.45, -0.9], [0.46, -0.75, 0.3, -0.1], [0.6, -0.35, 0.05, -0.2], [1.0, -1.5, 0.2, -1.1]], "egil": 0.18},
	"vur_b": {"v": 7.0, "n": 17, "tur": 2, "kol": [[0.0, -1.75, 0.15, -0.25], [0.28, -2.75, 0.5, -0.7], [0.46, -0.8, 0.45, -0.1], [0.62, 0.35, 0.3, -0.1], [1.0, -1.75, 0.15, -0.25]], "egil": 0.3},
	"irkil": {"v": 0.0, "n": 11, "sn": 0.8, "kalk": 1.0, "egil": -0.12},
	"sevin": {"v": 0.0, "n": 14, "d": true, "sn": 1.2, "kol": [[0.0, -2.5, 0.15, -0.4], [0.5, -2.85, 0.25, -0.15], [1.0, -2.5, 0.15, -0.4]]},
	"soluk": {"v": 1.2, "n": 25, "d": true, "egil": 0.3},
	"ol_a": {"v": 0.0, "n": 17, "sn": 1.3, "dev": 1.0}, "ol_b": {"v": 0.0, "n": 17, "sn": 1.3, "dev": -1.0}, "ol_c": {"v": 4.0, "n": 17, "sn": 1.2, "dev": 1.0, "burun": 0.5},
}


static func _pisir_atli(tanim: Dictionary, bol := false) -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	var tasiyan: Node = tree.root.get_node_or_null("GameState")
	if tasiyan == null:
		tasiyan = tree.root
	var at: Dictionary = tanim["at"]
	var h := Horse.new(Color(str(at.get("don", "#5a3a22"))), Color(str(at.get("ortu", "#7a2a24"))), str(at.get("tur", "at")))
	h.process_mode = Node.PROCESS_MODE_DISABLED
	tasiyan.add_child(h)
	h.global_position = Vector3(0, -900, 0)
	var hm: HayvanModel = h._hm
	if hm == null:
		push_error("BIRLIK at modeli yok")
		tasiyan.remove_child(h)
		h.queue_free()
		return {}
	hm.hep_isle = true
	var ev := Evre.basla(_anahtar(tanim))      # komşusuna bakmaz: _pisir'deki not
	var p := Person.new({"n": int(tanim.get("n", 3))}.merged(tanim.get("kisi", {}), true))
	p.set_meta("gderi_model", _model(tanim))
	for m in ["no_talk", "no_chat", "no_yield"]:
		p.set_meta(m, true)
	h.mount(p)
	_silah_ver(p, str(tanim.get("silah", "")))
	var g = GDeriPisir.hazirla(p)
	Evre.bitir(ev)
	if g == null:
		push_error("BIRLIK figur modeli yok: %s" % tanim)
		tasiyan.remove_child(h)
		h.queue_free()
		return {}
	for i in 40:
		p.rig.update(0.1, false, false)
	g.poz_aktar()
	h._oturus_t = 1.0
	h._oturus_olc()
	var s := {"p": p, "g": g, "talim": null, "kumas": null, "gonder": [], "kok": h}
	if str(tanim.get("silah", "")) == "sancak":
		for c in p.find_children("Sanc*", "", true, false):
			s["kumas"] = c
			break
	if bol:
		p.remove_from_group("persons")
		await tree.process_frame
	s["bol"] = bol
	var bp: Parca = await _parcalar(s)
	var ap: Parca = await _parca_at(hm, bol)
	var klipler := {}
	var bs: Array[PackedFloat32Array] = []
	var asat: Array[PackedFloat32Array] = []
	for ad: String in ATLI:
		var t: Dictionary = ATLI[ad]
		if bol:
			await tree.process_frame
		var r: Array = await _klip_atli(s, h, bp, ap, t)
		klipler[ad] = [bs.size(), (r[0] as Array).size(), bool(t.get("d", false)), r[2], r[3], 0.45]
		bs.append_array(r[0])
		asat.append_array(r[1])
	var son := []
	await _yurut([func() -> void:
		son.append(_paket(_aglar(bp, bs[0]), bs))
		son.append(_paket(_aglar(ap, asat[0]), asat))] as Array[Callable], bol)
	var ham: Dictionary = son[0]
	ham["klip"] = klipler
	ham["bayrak"] = s["gonder"]
	ham["agiz"] = Vector3(0, 2.2, 0.8)
	ham["at"] = son[1]
	ham["model"] = str(g.ad)
	tasiyan.remove_child(h)
	h.queue_free()
	return ham


static func _paket(aglar: Array, satirlar: Array[PackedFloat32Array]) -> Dictionary:
	var gen := satirlar[0].size() / 4
	var hepsi := PackedFloat32Array()
	for st in satirlar:
		hepsi.append_array(st)
	var im := Image.create_from_data(gen, satirlar.size(), false, Image.FORMAT_RGBAF, hepsi.to_byte_array())
	im.convert(Image.FORMAT_RGBAH)
	return {"aglar": aglar, "gen": gen, "boy": satirlar.size(), "piksel": im.get_data()}


static func _parca_at(hm: HayvanModel, bol: bool) -> Parca:
	var o := Parca.new()
	var isler: Array[Callable] = []
	for c in hm.model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh != null and mi.skin != null:
			_derili(o, isler, mi, hm.skel, func(u: Vector2) -> Vector2: return u, Color.WHITE)
	isler.append(func() -> void: o.son = o.v.size())
	isler.append(_taban_sec.bind(o))
	await _yurut(isler, bol)
	return o


static func _klip_atli(s: Dictionary, h: Horse, bp: Parca, ap: Parca, t: Dictionary) -> Array:
	var hm: HayvanModel = h._hm
	var p: Person = s["p"]
	var r: Rig = p.rig
	var v := float(t["v"])
	var n := int(t["n"])
	var dongu := bool(t.get("d", false))
	var sn := float(t.get("sn", 1.0))
	var yol := 0.0
	hm.poz_hemen("dur")
	hm.hiz = v
	h.global_position = Vector3(0, -900, 0)
	hm._son_yer = Vector3.INF
	# Koşuya yerleşene dek ilerlet, sonra tam bir çevrim al
	if v > 0.0:
		for i in 60:
			h.global_position.z += v * 0.05
			hm._process(0.05)
		sn = (1.0 / hm._sikligi() if v > 2.2 else _yuru_sn(hm, v)) * float(t.get("tur", 1))
		yol = v * sn
	var dt := sn / float(n - 1)
	var o1: Array[PackedFloat32Array] = []
	var o2: Array[PackedFloat32Array] = []
	var ek := (10 if v <= 0.0 else 5) if dongu else 0      # binicinin nefesi atın adımıyla birlikte dönmez: kılıç başa dönerken sıçrıyordu
	for i in n + ek:
		var f := float(i) / float(n - 1)
		if i > 0:
			hm.bas_kalk = float(t.get("kalk", 0.0)) * sin(clampf(f, 0.0, 1.0) * PI)
			for _a in 2:
				h.global_position.z += v * dt * 0.5
				hm._process(dt * 0.5)
		r.update(minf(dt, 0.05), false, false)
		var a := h.global_transform.affine_inverse() * hm.global_transform
		p.transform = a * hm.eyer_delta() * Transform3D(Basis.IDENTITY, Vector3(0, h.eyer - h._ride_dy, h.eyer_z - h._ride_dz))
		if r.body:
			r.body.rotation.x = 0.05 + float(t.get("egil", 0.0)) * (sin(clampf(f, 0.0, 1.0) * PI) if not dongu and t.has("kalk") else 1.0)
		if t.has("kol") and r.arm_r:
			var k := _ara(t["kol"].map(func(q: Array) -> Array: return [q[0], q.slice(1)]), clampf(f, 0.0, 1.0))
			r.arm_r.rotation = Vector3(k[0], 0.0, float(k[1]) * signf(r.arm_r.position.x))
			if r.elbow_r:
				r.elbow_r.rotation = Vector3(k[2], 0, 0)
		s["g"].poz_aktar()
		var dv := float(t.get("dev", 0.0))
		var ekx := Transform3D.IDENTITY
		if dv != 0.0:
			# At yanına devrilir, binici onunla birlikte iner
			var y := pow(clampf((f - 0.1) / 0.75, 0.0, 1.0), 1.7)
			ekx = Transform3D(Basis(Vector3.BACK, dv * y * 1.45) * Basis(Vector3.RIGHT, float(t.get("burun", 0.0)) * sin(y * PI) * 0.8), Vector3.ZERO)
		var inv := h.global_transform.affine_inverse()
		var m2 := _mats(ap, hm.skel, inv, ekx)
		var m1 := _mats(bp, s["g"].skel, inv, ekx)
		var lo := _taban(ap, m2)
		if v > 2.2:
			lo = minf(lo, 0.0) if lo > -0.02 else lo      # dörtnalda dört toynak havada kalabilir
		if dv != 0.0:
			lo = minf(lo, _taban(bp, m1))
		if s["kumas"] != null:
			var kt: Transform3D = ekx * inv * (s["kumas"] as Node3D).global_transform
			kt.origin.y -= lo
			(s["gonder"] as Array).append(kt)
		o1.append(_yazi(m1, lo))
		o2.append(_yazi(m2, lo))
		if s["bol"]:
			await _nefes(s)
	if ek > 0:
		_dikis(o2, n, ek)
		_dikis(o1, n, ek, s)
	return [o1, o2, sn, yol]


## Yürüyüş çevriminin süresi (klipteki yolun gerçek ölçekte hıza bölümü)
static func _yuru_sn(hm: HayvanModel, v: float) -> float:
	var y: PackedFloat32Array = hm.O.get("yol", PackedFloat32Array())
	var top := y[-1] if y.size() > 1 else float(hm.O["kayma"]) * float(hm.O["uzunluk"])
	return maxf(0.4, top * hm.olcek / v)


## [satırlar, süre, döngü başına yol]
static func _klip(s: Dictionary, parca: Parca, t: Dictionary) -> Array:
	var p: Person = s["p"]
	var r: Rig = p.rig
	var la: LimbAnim = s["la"]
	var talim = s["talim"]
	var tur := str(t["tur"])
	var dongu := bool(t.get("d", false))
	var n := int(t.get("n", 12))
	var sn := float(t.get("sn", float(n - 1) / FPS))
	var yol := 0.0
	var out: Array[PackedFloat32Array] = []
	_sifirla(s)
	match tur:
		"rig":
			var v := float(t.get("hiz", 0.0))
			r.lock = 0
			r.speed = v
			if v > 0.0:
				sn = TAU / Rig.kadans(v)
				yol = v * sn
			var dt := sn / float(n - 1)
			var isin := float(t.get("isin", sn * 2.0))
			while isin > 0.0:
				r.speed = v
				r.update(minf(dt, 0.05), false, false)
				isin -= minf(dt, 0.05)
			if talim != null and t.has("talim"):
				talim.yuruyor = true
				talim.yap(str(t["talim"]), 0.0)
			if v <= 0.0:
				_basis_sabit(s, r, t.get("ek", {}))
			var ek := 3 if v > 0.0 else 12      # boşta hareket kendiliğinden dönmez: sonu başına karıştırılır
			for i in n + ek:
				if i > 0:
					for _a in 2:
						r.speed = v
						r.update(dt * 0.5, false, false)
				if talim != null and t.has("talim"):
					talim._process(dt)
				out.append(_satir_ek(s, parca, t, float(i) / float(n - 1)))
				if s["bol"]:
					await _nefes(s)
			_dikis(out, n, ek, s)
			s.erase("alt")
			s.erase("dip")
			if talim != null:
				talim.yuruyor = false
		"ual":
			sn = LimbAnim.length(str(t["k"]))
			n = int(t.get("n", clampi(roundi(sn * FPS) + 1, 8, 30)))
			r.lock = 1
			la.ground_mode = int(t.get("yer", 1))
			for i in n:
				la.scrub(str(t["k"]), sn * float(i) / float(n - 1))
				for _a in (8 if i == 0 else 4):
					la._process(0.2)
				out.append(_satir(s, parca))
				if s["bol"]:
					await _nefes(s)
			if dongu:
				out[n - 1] = out[0]
			yol = float(t.get("hiz", 0.0)) * sn
			la.stop_driving()
		"poz", "dus":
			r.lock = 0
			r.activity = "run_m"
			var dik := r.body.position      # ayakta gövdenin yeri
			if talim != null and t.has("elde"):
				r.poz_ek = []
				for _a in 3:
					r.update(5.0, false, false)
				dik = r.body.position
			for i in n:
				var f := float(i) / float(n - 1)
				if tur == "poz":
					r.poz_ek = _ara(t["p"], f)
				else:
					r.poz_ek = _dusus(f, float(t["yon"]), s, float(t.get("yan", 0.0)))
				for _a in 3:
					r.update(5.0, false, false)
				if talim != null and t.has("elde"):
					# Tüfek çömelirken, irkilirken de iki elde (kollar boşa kalkınca tüfek başın arkasına gidiyordu)
					if i == 0:
						talim.yuruyor = true      # gövde ve bacaklar duruşta kalır (talim onları ayakta tutuyor, çömelen erin ayakları boşta sallanıyordu)
						talim.yap(str(t["elde"]), 0.0)
					talim._process(0.05)
					# Tüfek ayakta duran erin yerine göre konuyor: eğilen, çömelen gövdeyle birlikte gider (eller yüzün önünde kalıyordu)
					talim.silah.global_transform = _govdeyle(r, dik, talim.silah.global_transform)
				out.append(_satir(s, parca))
				if s["bol"]:
					await _nefes(s)
			r.poz_ek = []
			r.activity = ""
			s.erase("don")
			if talim != null:
				talim.yuruyor = false
		"is", "is_birak":
			r.lock = 0
			var yay := p._elbow_l.get_node_or_null("Bow") as Node3D
			if tur == "is_birak":
				r.activity = str(t["k"])
				for _a in 30:
					r.update(0.1, false, false)
				if yay:
					yay.rotation.x = 1.45
			var is_ek: Dictionary = t.get("ek", {})
			if tur == "is" and t.has("isin"):      # kol kalkarken klibin ilk karesine girmesin
				r.activity = _is_adi(t["k"], 1.0)      # döngünün başı sonuna otursun
				for _a in ceili(float(t["isin"]) / 0.05):
					r.update(0.05, false, false)
			if is_ek.has("ayak"):
				_basis_sabit(s, r, is_ek)
			var dik_n := 12 if dongu and not is_ek.is_empty() else 0
			var satir_sn := sn / float(n - 1)
			var gec := INF      # çizelgede iş değişeli kaç sn oldu
			for i in n + dik_n:
				var onceki: String = r.activity
				r.activity = _is_adi(t["k"], float(i % (n - 1)) / float(n - 1) if dongu else float(i) / float(n - 1)) if tur == "is" or i < 2 else ""
				gec = satir_sn if t["k"] is Array and r.activity != onceki else gec + satir_sn
				# Rig yeni duruşa tek satırda atılıyordu (el 0,1 sn'de 25 cm): geçişte saati yavaş başlar, hızlanır
				var agir := pow(minf(gec / float(t.get("gecis", IS_GECIS)), 1.0), 1.5)
				for _a in 2:
					r.update(satir_sn * 0.5 * agir * (1.6 if is_ek.is_empty() else 1.0), false, false)
				if yay:
					yay.rotation.x = lerpf(yay.rotation.x, 1.45 if r.activity != "" and is_ek.is_empty() else 0.0, 0.42)
				out.append(_satir_ek(s, parca, t, float(i) / float(n - 1)))
				if s["bol"]:
					await _nefes(s)
			if dik_n > 0:
				_dikis(out, n, dik_n, s)
			s.erase("alt")
			s.erase("dip")
			r.activity = ""
		"hamle":
			r.lock = 0
			var sp: Node3D = s["mizrak"]
			var mh := MizrakHamle.new(5)
			mh.k = 1.0
			for i in n:
				mh.h = _ara_say(t["h"], float(i) / float(n - 1))
				for _a in (12 if i == 0 else 3):
					mh.yaz(p, sp, float(t.get("egim", 0.02)))
					r.update(0.3, false, false)
				out.append(_satir(s, parca))
				if s["bol"]:
					await _nefes(s)
			mh.k = 0.0
			mh.yaz(p, sp, 0.0)
			MizrakHamle.birak(p, sp)
			r.activity = ""
			if dongu:
				out[n - 1] = out[0]
		"talim":
			var dt := sn / float(n - 1)
			var fl: Array = (t["f"] as Array).duplicate()
			var isin := float(t.get("isin", 0.0))
			talim.sure_doldur = maxf(0.5, sn - 0.9)
			var sira := 0
			var kal := 0.0
			talim.yap(str(fl[0][0]), float(fl[0][1]))
			kal = float(fl[0][1])
			while isin > 0.0:
				talim._process(0.05)
				isin -= 0.05
			var ek := 12 if dongu else 0
			for i in n + ek:
				if i > 0:
					kal -= dt
					if kal <= 0.0 and sira < fl.size() - 1:
						sira += 1
						talim.yap(str(fl[sira][0]), float(fl[sira][1]))
						kal = float(fl[sira][1])
					talim._process(dt)
				else:
					talim._process(0.0)
				if t.has("tetik") and i == 1:
					talim.ates("ates")
				out.append(_satir_ek(s, parca, t, float(i) / float(n - 1)))
				if s["bol"]:
					await _nefes(s)
			if ek > 0:
				_dikis(out, n, ek, s)
	return [out, sn, yol]


static func _sifirla(s: Dictionary) -> void:
	var p: Person = s["p"]
	var r: Rig = p.rig
	r.lock = 0
	r.activity = ""
	r.poz_ek = []
	r.speed = 0.0
	p.rotation = Vector3.ZERO
	p.position.x = 0.0
	for d in [r.body, r.head, r.leg_l, r.leg_r, r.knee_l, r.knee_r]:
		if d != null:
			(d as Node3D).rotation = Vector3.ZERO
	if r.body:
		r.body.position = Vector3.ZERO
	for i in 20:
		r.update(0.1, false, false)
	if s["talim"] != null:
		r.lock = 1
		s["talim"]._an = {}
		s["talim"]._tep = 0.0


## Döngü dikişi: fazladan alınan kareler başa karıştırılır (son = ilk)
static func _dikis(out: Array[PackedFloat32Array], n: int, ek: int, s := {}) -> void:
	var gd: Array = s.get("gonder", [])
	if gd.size() >= n + ek:
		var g0 := gd.size() - n - ek
		for i in ek:
			gd[g0 + i] = (gd[g0 + n - 1 + i] as Transform3D).interpolate_with(gd[g0 + i], smoothstep(0.0, 1.0, float(i) / float(ek)))
		gd.resize(g0 + n)
		gd[g0 + n - 1] = gd[g0]
	for i in ek:
		var a := out[i]
		var b := out[n - 1 + i]
		var k := smoothstep(0.0, 1.0, float(i) / float(ek))
		var y := PackedFloat32Array()
		y.resize(a.size())
		for j in a.size():
			y[j] = lerpf(b[j], a[j], k)
		out[i] = y
	out.resize(n)
	out[n - 1] = out[0]


static func _ara(p: Array, f: float) -> Array:
	for i in range(1, p.size()):
		if f <= float(p[i][0]):
			var k := smoothstep(0.0, 1.0, inverse_lerp(float(p[i - 1][0]), float(p[i][0]), f))
			var a: Array = p[i - 1][1]
			var b: Array = p[i][1]
			var o := []
			for j in a.size():
				o.append(lerpf(float(a[j]), float(b[j]), k))
			return o
	return p[-1][1]


static func _ara_say(p: Array, f: float) -> float:
	for i in range(1, p.size()):
		if f <= float(p[i][0]):
			return lerpf(float(p[i - 1][1]), float(p[i][1]), smoothstep(0.0, 1.0, inverse_lerp(float(p[i - 1][0]), float(p[i][0]), f)))
	return float(p[-1][1])


## Vurulup düşme: dizler boşalır, gövde öne (yon 1), sırtüstü (-1) yatar; yan: vuruşla dönerek (±1); kollar açılır, bir kez hafif seker
static func _dusus(f: float, yon: float, s: Dictionary, yan := 0.0) -> Array:
	var diz := smoothstep(0.0, 0.35, f)
	var yat := pow(clampf((f - 0.12) / 0.62, 0.0, 1.0), 1.9)
	var sek := sin(clampf((f - 0.74) / 0.26, 0.0, 1.0) * PI) * 0.05
	# Bebek dik durur, satır yatar (kişinin kökü eğilirse duruş denetimi haklı olarak yazıyor)
	s["don"] = Basis.from_euler(Vector3(yon * (yat - sek) * PI * 0.5, yan * smoothstep(0.05, 0.8, f) * 1.3, 0.0))
	var bk := diz * (1.0 - yat * 0.75)
	return [0.12 * diz * yon * (1.0 - yat), -0.55 * bk - 0.1 * yat, -0.25 * bk + 0.16 * yat, 1.0 * bk + 0.22 * yat, 0.75 * bk + 0.1 * yat,
		-0.5 * diz - (0.9 if yon < 0.0 else 1.6) * yat, -0.3 * diz - (0.5 if yon < 0.0 else 1.1) * yat, -0.6 * diz + 0.2 * yat, -0.5 * diz, 0.2 + 0.75 * yat, -0.3 * bk]


# ------------------------------------------------------------------ ağlar

static func _aglar(parca: Parca, ilk: PackedFloat32Array) -> Array:
	# Basamak dizinleri DURUŞTAKİ köşelerden üretilir (derinin bağ uzayı ile eşyanın uzayı ayrıdır)
	var V: PackedVector3Array = parca.v
	var N: PackedVector3Array = parca.n
	var B: PackedFloat32Array = parca.b
	var W: PackedFloat32Array = parca.w
	var dv := PackedVector3Array()
	var dn := PackedVector3Array()
	for k in V.size():
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		for j in 4:
			var w := W[k * 4 + j]
			if w <= 0.0:
				continue
			var o := int(B[k * 4 + j]) * 12
			var v := V[k]
			var nn := N[k]
			a += Vector3(ilk[o] * v.x + ilk[o + 1] * v.y + ilk[o + 2] * v.z + ilk[o + 3], ilk[o + 4] * v.x + ilk[o + 5] * v.y + ilk[o + 6] * v.z + ilk[o + 7],
				ilk[o + 8] * v.x + ilk[o + 9] * v.y + ilk[o + 10] * v.z + ilk[o + 11]) * w
			b += Vector3(ilk[o] * nn.x + ilk[o + 1] * nn.y + ilk[o + 2] * nn.z, ilk[o + 4] * nn.x + ilk[o + 5] * nn.y + ilk[o + 6] * nn.z, ilk[o + 8] * nn.x + ilk[o + 9] * nn.y + ilk[o + 10] * nn.z) * w
		dv.append(a)
		dn.append(b.normalized() if b.length_squared() > 1e-12 else Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = dv
	arr[Mesh.ARRAY_NORMAL] = dn
	arr[Mesh.ARRAY_TEX_UV] = parca.u
	# Gövde ve eldekiler ayrı sadeleşir (birlikte: gövde yok oluyor, uzakta yalnız kılıçla kalkan kalıyordu)
	var gd := PackedInt32Array()
	var es := PackedInt32Array()
	for k in range(0, parca.i.size(), 3):
		var ed := gd if parca.i[k] < parca.son else es
		for j in 3:
			ed.append(parca.i[k + j])
		if parca.i[k] < parca.son:
			gd = ed
		else:
			es = ed
	var dikisli := _lodlar(arr, gd, true)
	var dikissiz := _lodlar(arr, gd, false) if parca.doku != null else []
	var esya := _lodlar(arr, es, false)
	var out := []
	for l in UCGEN.size():
		var pay := mini(es.size() / 3, int(ESYA_UCGEN[l]))
		var hd := maxi(200, int(UCGEN[l]) - pay)
		var g := _yakin(dikisli, hd, dv, 0.8 if l <= 1 else 0.0)
		var boya := false
		if l >= 2 and not dikissiz.is_empty() and g.size() > hd * 3 * 1.4:
			# Doku adaları dikişten birleşince karışır (mozaik): uzakta renk dokudan köşeye işlenir
			var g2 := _yakin(dikissiz, hd, dv)
			if g2.size() < g.size() * 0.8:
				g = g2
				boya = true
		if l >= 2 and parca.doku != null and g.size() > hd * 3 * 1.6:
			g = _kume(gd, dv, hd)
			boya = true
		out.append(_sikistir(parca, g, _yakin(esya, pay, dv), _ucgen_renk(parca, g, gd, dv, dn) if boya else PackedColorArray()))
	return out


## Uzak basamağın renkleri (dizin sırasıyla): her üçgen, kapladığı yerdeki ince ağın dokusundan ortalama rengini alır. Renk köşeye yazılıp
## üçgende yumuşatılınca kuşağın kırmızısı yüze, zırhın beji eteğe bulaşıyordu
const RENK_KARE := 0.06      # m: ince köşelerin arandığı kutu
const RENK_YER := [Vector3(0.34, 0.33, 0.33), Vector3(0.7, 0.15, 0.15), Vector3(0.15, 0.7, 0.15), Vector3(0.15, 0.15, 0.7), Vector3(0.45, 0.45, 0.1), Vector3(0.1, 0.45, 0.45), Vector3(0.45, 0.1, 0.45)]

static func _ucgen_renk(parca: Parca, g: PackedInt32Array, ince: PackedInt32Array, v: PackedVector3Array, n: PackedVector3Array) -> PackedColorArray:
	var im: Image = parca.doku.duplicate()
	im.resize(maxi(64, im.get_width() / 4), maxi(64, im.get_height() / 4), Image.INTERPOLATE_BILINEAR)      # tek leke bütün üçgeni boyamasın
	var gen := im.get_width()
	var boy := im.get_height()
	var kova := {}
	var gordu := {}
	for k in ince:
		if gordu.has(k):
			continue
		gordu[k] = true
		var a := Vector3i((v[k] / RENK_KARE).floor())
		if not kova.has(a):
			kova[a] = []
		(kova[a] as Array).append(k)
	var uc := PackedVector3Array()      # üçgenin rengi
	var komsu := {}                     # köşe -> değdiği üçgenler
	for t in range(0, g.size() - 2, 3):
		for j in 3:
			if not komsu.has(g[t + j]):
				komsu[g[t + j]] = []
			(komsu[g[t + j]] as Array).append(t / 3)
		var top := Vector3.ZERO
		var say := 0.0
		var yon := n[g[t]] + n[g[t + 1]] + n[g[t + 2]]
		for q: Vector3 in RENK_YER:
			var p := v[g[t]] * q.x + v[g[t + 1]] * q.y + v[g[t + 2]] * q.z
			var o := Vector3i((p / RENK_KARE).floor())
			var en := INF
			var ek := -1
			for x in range(-1, 2):
				for y in range(-1, 2):
					for z in range(-1, 2):
						var kl: Variant = kova.get(o + Vector3i(x, y, z))
						if kl == null:
							continue
						for k: int in kl:
							var u := p.distance_squared_to(v[k]) + (0.01 if n[k].dot(yon) < 0.0 else 0.0)      # arka yüzün rengi öne geçmesin
							if u < en:
								en = u
								ek = k
			if ek < 0:
				ek = g[t]
			var r := im.get_pixel(clampi(int(fposmod(parca.u[ek].x, 1.0) * gen), 0, gen - 1), clampi(int(clampf(parca.u[ek].y, 0.0, 1.0) * boy), 0, boy - 1))
			var c := parca.c[ek]
			top += Vector3(r.r * c.r, r.g * c.g, r.b * c.b)
			say += 1.0
		uc.append(top / say)
	# Köşede yalnız benzer renkli komşular ortalanır: kumaşın içi yumuşak, kuşakla etek ve yüzle börk arası keskin
	var out := PackedColorArray()
	for q in g.size():
		var ben := uc[q / 3]
		var top := Vector3.ZERO
		var say := 0
		for t: int in komsu[g[q]]:
			if uc[t].distance_to(ben) < RENK_FARK:
				top += uc[t]
				say += 1
		top /= say
		out.append(Color(snappedf(top.x, RENK_ADIM), snappedf(top.y, RENK_ADIM), snappedf(top.z, RENK_ADIM), 1.0))
	return out


const RENK_FARK := 0.24
const RENK_ADIM := 1.0 / 32.0      # yakın renkler birleşir: komşu üçgenler köşelerini paylaşır


## Kutu kümesiyle sadeleştirme (çok parçalı donanımı olan modelde ortak sadeleştirici duruyor, 60 m ötedeki er 7000 üçgen kalıyordu):
## kutudaki köşeler ortalarına en yakın olanda birleşir; hedef üçgene inene dek kutu büyür
static func _kume(ix: PackedInt32Array, v: PackedVector3Array, hd: int) -> PackedInt32Array:
	var kullan := {}
	var dip := INF
	for k in ix:
		kullan[k] = true
		dip = minf(dip, v[k].y)
	var az := 0.015
	var cok := 0.2
	var iyi := ix
	for _a in 7:
		var kutu := sqrt(az * cok)
		var top := {}
		var yer := {}
		for k: int in kullan:
			var a := Vector3i((v[k] / kutu).floor())
			yer[k] = a
			var q: Vector4 = top.get(a, Vector4.ZERO)
			top[a] = q + Vector4(v[k].x, v[k].y, v[k].z, 1.0)
		var sec := {}
		var en := {}
		for k: int in kullan:
			var a: Vector3i = yer[k]
			var q: Vector4 = top[a]
			var u := v[k].distance_squared_to(Vector3(q.x, q.y, q.z) / q.w)
			if v[k].y < dip + 0.05:
				u = v[k].y - dip - 1.0      # tabanda en alttaki köşe kalır: uzaktaki er de yere basar
			if u < float(en.get(a, INF)):
				en[a] = u
				sec[a] = k
		var out := PackedInt32Array()
		var gordu := {}
		for t in range(0, ix.size() - 2, 3):
			var x: int = sec[yer[ix[t]]]
			var y: int = sec[yer[ix[t + 1]]]
			var z: int = sec[yer[ix[t + 2]]]
			if x == y or y == z or x == z:
				continue
			var e := mini(x, mini(y, z))
			var no := Vector3i(x, y, z) if e == x else (Vector3i(y, z, x) if e == y else Vector3i(z, x, y))
			if gordu.has(no):
				continue
			gordu[no] = true
			out.append_array(PackedInt32Array([x, y, z]))
		if out.size() / 3 > hd:
			az = kutu
		else:
			cok = kutu
		if absf(log(maxf(out.size() / 3.0, 1.0) / hd)) < absf(log(iyi.size() / 3.0 / hd)):
			iyi = out
		if absf(out.size() / 3.0 / hd - 1.0) < 0.12:
			break
	return iyi


const ESYA_UCGEN := [4000, 1300, 420, 110]      # eldekilerin payı

static func _lodlar(arr: Array, ix: PackedInt32Array, dikisli: bool) -> Array:
	if ix.is_empty():
		return []
	arr[Mesh.ARRAY_INDEX] = ix
	var o: Array = [ix]
	o.append_array((GDeriPisir.lod_dizinleri_uv(arr) if dikisli else GDeriPisir.lod_dizinleri(arr)).values())
	return o


## Boyun dörtte birlik kuşaklarında yüzey alanı (sadeleşen ağda bacak ya da gövde eksilmiş mi)
static func _kusak(v: PackedVector3Array, ix: PackedInt32Array, alt: float, boy: float) -> Vector4:
	var a := Vector4.ZERO
	for t in range(0, ix.size() - 2, 3):
		var p := v[ix[t]]
		var q := v[ix[t + 1]]
		var r := v[ix[t + 2]]
		a[clampi(int(((p.y + q.y + r.y) / 3.0 - alt) / boy * 4.0), 0, 3)] += (q - p).cross(r - p).length()
	return a


## Boyun en üst yedide birindeki yüzey (baş ve başlık)
static func _tepe(v: PackedVector3Array, ix: PackedInt32Array, alt: float, boy: float) -> float:
	var a := 0.0
	for t in range(0, ix.size() - 2, 3):
		var p := v[ix[t]]
		var q := v[ix[t + 1]]
		var r := v[ix[t + 2]]
		if (p.y + q.y + r.y) / 3.0 > alt + boy * 0.86:
			a += (q - p).cross(r - p).length()
	return a


## Hedef üçgene en yakın (oranca) basamak; hedefin yarısından seyreği ve bir kuşağında yüzeyin yarısı eksileni alınmaz.
## tepe: başlığın en az bu kadarı kalmalı (şakonun düz tepesi sivri külaha dönüyor, ponponu havada kalıyordu)
static func _yakin(l: Array, hd: int, v: PackedVector3Array, tepe := 0.0) -> PackedInt32Array:
	if l.is_empty():
		return PackedInt32Array()
	var iyi: PackedInt32Array = l[0]
	var en := INF
	var alt := INF
	var ust := -INF
	for k in iyi:
		alt = minf(alt, v[k].y)
		ust = maxf(ust, v[k].y)
	var tam := _kusak(v, iyi, alt, maxf(ust - alt, 0.01))
	var bas := _tepe(v, iyi, alt, ust - alt) * tepe
	for ix: PackedInt32Array in l:
		var t := float(ix.size()) / 3.0
		var ku := _kusak(v, ix, alt, maxf(ust - alt, 0.01))
		if ku.x < tam.x * 0.5 or ku.y < tam.y * 0.5 or ku.z < tam.z * 0.5 or ku.w < tam.w * 0.5:
			continue
		if t < hd * 0.5 or (bas > 0.0 and _tepe(v, ix, alt, ust - alt) < bas):
			continue
		var u := absf(log(maxf(t, 1.0) / maxf(hd, 1.0)))
		if u < en:
			en = u
			iyi = ix
	return iyi


## Yalnız kullanılan köşeler. boya: gövde üçgenlerinin köşe renkleri, dizinle aynı sırada (boşsa doku kullanılır); farklı renkteki komşu üçgenlerin köşesi ayrılır
static func _sikistir(parca: Parca, g: PackedInt32Array, e: PackedInt32Array, boya: PackedColorArray) -> Array:
	var es := {}
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var b := PackedFloat32Array()
	var w := PackedFloat32Array()
	var i2 := PackedInt32Array()
	var ix := g + e
	for q in ix.size():
		var k := ix[q]
		var boyali := not boya.is_empty() and q < g.size()
		var no: Variant = [k, boya[q].to_rgba32()] if boyali else k
		if not es.has(no):
			es[no] = v.size()
			v.append(parca.v[k])
			n.append(parca.n[k])
			c.append(boya[q] if boyali else parca.c[k])
			u.append(parca.beyaz if boyali else parca.u[k])
			b.append_array(parca.b.slice(k * 4, k * 4 + 4))
			w.append_array(parca.w.slice(k * 4, k * 4 + 4))
		i2.append(es[no])
	return [v, n, c, u, b, w, i2]


# ------------------------------------------------------------------ figür: ağ + doku + malzeme

## Atın kendi boyasıyla malzemesi (HayvanModel kurar)
static func _at_malz(at: Dictionary) -> Material:
	var tree := Engine.get_main_loop() as SceneTree
	var h := HayvanModel.yeni(str(at.get("tur", "at")), Horse.H, {"renk": Color(str(at.get("don", "#5a3a22"))), "ortu": Color(str(at.get("ortu", "#7a2a24")))})
	h.process_mode = Node.PROCESS_MODE_DISABLED
	tree.root.add_child(h)
	var m: Material = null
	for c in h.model.find_children("*", "MeshInstance3D", true, false):
		if (c as MeshInstance3D).skin != null:
			m = (c as MeshInstance3D).get_active_material(0)
			break
	tree.root.remove_child(h)
	h.queue_free()
	return m


static func _kur(ham: Dictionary, asil: Material) -> F:
	var f := F.new()
	for a: Array in ham["aglar"]:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = a[0]
		arr[Mesh.ARRAY_NORMAL] = a[1]
		arr[Mesh.ARRAY_COLOR] = a[2]
		arr[Mesh.ARRAY_TEX_UV] = a[3]
		arr[Mesh.ARRAY_CUSTOM0] = a[4]
		arr[Mesh.ARRAY_CUSTOM1] = a[5]
		arr[Mesh.ARRAY_INDEX] = a[6]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		m.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 5, 6))
		f.aglar.append(m)
		f.ucgen.append((a[6] as PackedInt32Array).size() / 3)
	var im := Image.create_from_data(int(ham["gen"]), int(ham["boy"]), false, Image.FORMAT_RGBAH, ham["piksel"])
	f.doku = ImageTexture.create_from_image(im)
	f.klip = ham["klip"]
	f.bayrak = ham["bayrak"]
	f.agiz = ham["agiz"]
	f.govde = int(ham.get("govde", 9999))
	for k: String in YERINE:
		var y := k
		while not f.klip.has(y) and YERINE.has(y):
			y = YERINE[y]
		if not f.klip.has(k) and f.klip.has(y):
			f.klip[k] = f.klip[y]
	var tablo := PackedVector4Array()
	for k: String in f.klip:
		f.klip_no[k] = tablo.size()
		var q: Array = f.klip[k]
		tablo.append(Vector4(float(q[0]), float(q[1]), 1.0 if q[2] else 0.0, 0.0))
	tablo.resize(32)
	f.malz = _malzeme(asil, f.doku, tablo, float(ham["boy"]))
	return f


const KOSE_BAS := """
uniform sampler2D b_kemik : filter_linear, repeat_disable;
uniform float b_ara = 1.0;
uniform float b_boy = 1.0;
uniform vec4 b_klip[32];
uniform vec2 b_beyaz = vec2(-9.0);      // eldeki eşyanın ve uzak basamağın doku yeri (rengi köşesindedir)
mat4 b_mat(float kemik, float satir) {
	float w = 1.0 / float(textureSize(b_kemik, 0).x);
	float y = (satir + 0.5) / b_boy;
	return transpose(mat4(textureLod(b_kemik, vec2((kemik * 3.0 + 0.5) * w, y), 0.0), textureLod(b_kemik, vec2((kemik * 3.0 + 1.5) * w, y), 0.0),
		textureLod(b_kemik, vec2((kemik * 3.0 + 2.5) * w, y), 0.0), vec4(0.0, 0.0, 0.0, 1.0)));
}
mat4 b_deri(float klip, float faz, vec4 ke, vec4 ag) {
	vec4 q = b_klip[int(klip + 0.5)];
	float s = q.x + (q.z > 0.5 ? fract(faz) : clamp(faz, 0.0, 1.0)) * (q.y - 1.0);
	mat4 m = b_mat(ke.x, s) * ag.x;
	if (ag.y > 0.0) m += b_mat(ke.y, s) * ag.y;
	if (ag.z > 0.0) m += b_mat(ke.z, s) * ag.z;
	if (ag.w > 0.0) m += b_mat(ke.w, s) * ag.w;
	return m;
}
"""
const KOSE_IC := """
	// Satırlar MODEL_MATRIX'in içinde (birlik_figur.gd başı)
	vec4 b_r0 = vec4(MODEL_MATRIX[0][0], MODEL_MATRIX[1][0], MODEL_MATRIX[2][0], MODEL_MATRIX[3][0]);
	vec4 b_r1 = vec4(MODEL_MATRIX[0][1], MODEL_MATRIX[1][1], MODEL_MATRIX[2][1], MODEL_MATRIX[3][1]);
	vec4 b_r2 = vec4(MODEL_MATRIX[0][2], MODEL_MATRIX[1][2], MODEL_MATRIX[2][2], MODEL_MATRIX[3][2]);
	float b_olc = 0.95 + fract(b_r2.w) * 0.1;
	float b_kar = clamp(mix(INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w, b_ara), 0.0, 1.0);
	mat4 b_m = b_deri(b_r2.x, mix(b_r2.y, b_r2.z, b_ara), CUSTOM0, CUSTOM1);
	if (b_kar < 0.999) b_m = b_deri(floor(b_r2.w), mix(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, b_ara), CUSTOM0, CUSTOM1) * (1.0 - b_kar) + b_m * b_kar;
	VERTEX = (b_m * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(mat3(b_m) * NORMAL);
	float b_yon = mix(b_r1.z, b_r1.w, b_ara);
	float b_s = sin(b_yon) * b_olc;
	float b_c = cos(b_yon) * b_olc;
	mat4 b_dun = mat4(vec4(b_c, 0.0, -b_s, 0.0), vec4(0.0, b_olc, 0.0, 0.0), vec4(b_s, 0.0, b_c, 0.0), vec4(mix(b_r0.x, b_r0.y, b_ara), mix(b_r1.x, b_r1.y, b_ara), mix(b_r0.z, b_r0.w, b_ara), 1.0));
"""
const KOSE_SON := """
	VERTEX = (VIEW_MATRIX * b_dun * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * b_dun * vec4(NORMAL, 0.0)).xyz);
"""


## Ortak ışığın kişi gölgelendiricisi (level/isik.gd) + kemik derilemesi. Dış çizgi açıksa ikinci geçişi de aynı köşeyi izler
static func _malzeme(asil: Material, doku: Texture2D, tablo: PackedVector4Array, boy: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if asil is ShaderMaterial:
		var am := asil as ShaderMaterial
		m.shader = _golgelendirici(am.shader.code)
		for u: Dictionary in am.shader.get_shader_uniform_list():
			var d: Variant = am.get_shader_parameter(u["name"])
			if d != null:
				m.set_shader_parameter(u["name"], d)
	else:
		_kisi_malz(m, asil as StandardMaterial3D)
	var hepsi: Array[ShaderMaterial] = [m]
	if Props.outlines:
		var o := ShaderMaterial.new()
		o.shader = _golgelendirici("shader_type spatial;\nrender_mode unshaded, cull_front, depth_draw_never, shadows_disabled;\nuniform vec4 renk : source_color;\nuniform float grow;\nvoid vertex() {\n	VERTEX += NORMAL * grow;\n}\nvoid fragment() {\n	ALBEDO = renk.rgb;\n}\n")
		o.set_shader_parameter("renk", Props.OUTLINE_COLOR)
		o.set_shader_parameter("grow", Props.OUTLINE_WIDTH * 0.7)
		m.next_pass = o
		hepsi.append(o)
	for q in hepsi:
		q.set_shader_parameter("b_kemik", doku)
		q.set_shader_parameter("b_klip", tablo)
		q.set_shader_parameter("b_boy", boy)
	return m


static func _kisi_malz(m: ShaderMaterial, sm: StandardMaterial3D) -> void:
	m.shader = _golgelendirici(Isik.kod(sm))
	m.set_shader_parameter("albedo", sm.albedo_color)
	m.set_shader_parameter("texture_albedo", sm.albedo_texture)
	m.set_shader_parameter("roughness", sm.roughness)
	m.set_shader_parameter("metallic", sm.metallic)
	m.set_shader_parameter("specular", sm.metallic_specular)
	m.set_shader_parameter("uv1_scale", Vector3.ONE)
	m.set_shader_parameter("uv1_offset", Vector3.ZERO)
	m.set_shader_parameter("is_kisi", float(sm.get_meta("kisi_isik", 0.62)))


static var _golge := {}

static func _golgelendirici(kod: String) -> Shader:
	var h := kod.hash()
	if _golge.has(h):
		return _golge[h]
	var i := kod.find("render_mode ")
	kod = kod.insert(i + 12, "skip_vertex_transform, ") if i >= 0 else kod.replace("shader_type spatial;", "shader_type spatial;\nrender_mode skip_vertex_transform;")
	var v := kod.find("void vertex()")
	var a := kod.find("{", v)
	var son := Isik._govde_sonu(kod, a)
	var govde := kod.substr(a + 1, son - a - 1)
	govde = govde.replace("MODELVIEW_MATRIX", "(VIEW_MATRIX * b_dun)").replace("MODEL_NORMAL_MATRIX", "mat3(b_dun)").replace("MODEL_MATRIX", "b_dun")
	if "isg_ao" in govde:      # ortak ışık tahta rengini ten sanıyordu: tüfek kundağı ve mızrak sapı turuncu parlıyor, uzakta yüz kızarıyordu
		govde += "	if (distance(UV, b_beyaz) < 0.001) isg_ao.y = 0.0;\n"
	var s := Shader.new()
	s.code = kod.substr(0, v) + KOSE_BAS + "void vertex() {" + KOSE_IC + govde + KOSE_SON + "}" + kod.substr(son + 1)
	_golge[h] = s
	return s


## Bir askerin MultiMesh satırı (20 sayı) — yardımcı: tek figür çizerken (deneme, vitrin)
static func satir(yer: Vector3, yon: float, klip_no: int, faz: float, boy := 1.0, renk := Color.WHITE) -> PackedFloat32Array:
	return PackedFloat32Array([yer.x, yer.x, yer.z, yer.z, yer.y, yer.y, yon, yon, float(klip_no), faz, faz, clampf((boy - BOY_EN_AZ) / BOY_PAY, 0.0, 0.99),
		renk.r, renk.g, renk.b, 1.0, 0.0, 0.0, 1.0, 1.0])
