extends Node3D
## KOŞAN KALABALIK (ortak parça): hücum eden, kaçan, vurulup düşen yüzlerce kişi. Donuk koşu pozları arasında zıplayan eski kopyaların yerine
## her kişi KENDİ adımında koşar: koşu, kişi modelinin gerçek hareket kaydından (GLB "run", "fall") bir kez pişer, kemik matrisleri dokuda durur
## (kum/birlik_figur.gd'nin düzeni), ekran kartı satırların arasını bulur. Kişi durur, koşar, kaçar, düşer: hep AYNI model, aynı giysi.
##   const KosuAgi := preload("res://scripts/npc/kosu_agi.gd")
##   var agi := KosuAgi.new(); add_child(agi)
##   var no: int = agi.ekle({"side": "O", "hat": "azap", "coat": renk, "arm": "spear"})      # Crowd.place'in tarifiyle aynı; "model" de verilebilir
##   agi.kur()                                                                  # eksik figürler birden pişer (sonra diskten okunur)
##   agi.adimla = func(no: int, dt: float) -> void: agi.koy(no, yer, yon, "kos")      # her kişi için ~0,1 sn'de bir; yer DÜNYA uzayında
## hal: "kos" (hızına göre dur, koş, saldır) · "hucum" (silah ileri) · "kac" (arkasına bakar, tökezler) · "comel" · "dur"
## vur(no) düşürür (ileri savrulma klibin içinde: çağıran yerini değiştirmez) · yatti(no) yerde mi · isinla(no, yer, yon) yeniden doğar ·
## gizle(no, true) · uc(no) meşalenin ucu (dünya) · yer(no) çizilen yer. Hız = adım boyu / süre: ayak yerde kaymaz.

const Bekle := preload("res://scripts/veri/bekle.gd")
const KodImza := preload("res://scripts/veri/kod_imza.gd")
const Evre := preload("res://scripts/veri/evre.gd")
const Figur := preload("res://scripts/kum/birlik_figur.gd")
const GDeri := preload("res://scripts/npc/g_deri.gd")
const GDeriPisir := preload("res://scripts/npc/g_deri_pisir.gd")
const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
const MizrakHamle := preload("res://scripts/npc/mizrak_hamle.gd")

const SURUM := 1
const ADIM := 0.1                      # sn: satırların yazılma aralığı; arasını gölgelendirici bulur
const UZAK := [10.0, 26.0, 60.0]       # m: ayrıntı basamağının sınırları (poz ve renk aynı köşelerden: geçişi görülmez)
const GEC := 0.24                      # sn: bir hareketten öbürüne geçiş

## Pişen hareketler. k: modelin klibi · yat: öne eğim (rad) · ac: adımı büyütme · tasi: silahın taşınışı · bak: başı geriye çevirme (rad)
## Koşu ailesi (kos hucum kac bak sendele) aynı evrede pişer: araları her an karışabilir, ayaklar dolaşmaz.
const KOSU := {
	"kos": {"yat": 0.0, "ac": 1.0, "tasi": "yan"},
	"hucum": {"yat": 0.14, "ac": 1.28, "tasi": "ileri"},
	"kac": {"yat": 0.1, "ac": 1.2, "tasi": "yan", "salla": 1.5},
	"bak": {"yat": 0.04, "ac": 1.12, "tasi": "yan", "salla": 1.4, "bak": 1.75},
	"sendele": {"yat": 0.06, "ac": 1.05, "tasi": "yan", "salla": 1.8, "sendele": 1.0},
}
## Silahlı kolun doğrultuları (x: dışa, y: yukarı, z: ileri): üst kol, ön kol, sap
const TUTUS := {
	"mizrak": [Vector3(0.3, -0.92, -0.15), Vector3(0.12, -0.78, 0.6), Vector3(0.05, 0.24, 0.96)],            # yanında, dengeden kavranmış
	"mizrak_ileri": [Vector3(0.35, -0.75, -0.55), Vector3(0.05, -0.66, 0.75), Vector3(0.02, 0.06, 1.0)],     # koltuk altından ileri
	"kilic": [Vector3(0.3, -0.92, -0.1), Vector3(0.15, -0.62, 0.75), Vector3(0.1, 0.5, 0.86)],                # belinin yanında, ucu ileri yukarı
	"kilic_ileri": [Vector3(0.6, 0.3, 0.6), Vector3(0.12, 0.95, 0.05), Vector3(0.12, 0.72, -0.68)],           # başının üstünde, indirmeye hazır
	"mesale": [Vector3(0.5, -0.1, 0.85), Vector3(0.1, 0.88, 0.45), Vector3(0.14, 0.96, 0.22)],
}
const COMUK2 := [0.2, -1.36, 0.4, 1.26, 1.5, -0.78, -0.72, -1.2, -1.32, 0.05, -0.47]      # diz üstünde bekleyen siner, etrafa bakar
const SATIR := 32                      # koşu klibinin satırı (iki tam adım çifti, 1,27 sn: satır arası 40 ms)
const AILE := ["kos", "hucum", "kac", "bak", "sendele"]


# ------------------------------------------------------------------ pişirme

static var _figur := {}                # anahtar → {f, uc}


static func _duz_renk() -> Color:
	for i in 200:
		var c := Color8(120, 90, i)
		if Esleme.ton(hash(c.to_html())) == 0:
			return c
	return Color.WHITE


static func _dosya(anahtar: String, model: String) -> String:
	var s := "%s|%d|%d|%s|%s|%s" % [anahtar, SURUM, Figur.SURUM, KodImza.al("kosu_agi", ["res://scripts/npc/kosu_agi.gd", "res://scripts/kum/birlik_figur.gd"]),
		GDeriPisir.tuz_kod("kosu_agi"), GDeriPisir.model_izi(model)]
	return "%s/k%s.bin" % [Figur.KLASOR, s.md5_text()]


static func _oku(yol: String) -> Dictionary:
	var y := KodImza.oku_yolu(yol)
	if not FileAccess.file_exists(y):
		return {}
	var f := FileAccess.open_compressed(y, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return {}
	var v: Variant = f.get_var()
	return v if v is Dictionary and (v as Dictionary).has("aglar") else {}


## Verilen figürleri ({model, silah}) hazırlar: bellekte yoksa diskten, orada da yoksa pişirir. Kişiler ana iş parçacığında kurulur,
## ağların sadeleşmesi çekirdeklere dağılır
static func hazirla(tanimlar: Array) -> void:
	var isler: Array = []
	for t0: Dictionary in tanimlar:
		var t := {"model": _guncel(t0["model"]), "silah": t0["silah"]}
		var a := _anahtar(t)
		if _figur.has(a):
			continue
		var y := _dosya(a, t["model"])
		var ham := _oku(y)
		if not ham.is_empty():
			_bitir(a, t, ham)
			continue
		var son := {}
		var ev := Evre.basla(str(t["model"]))      # aynı modelin boyu silahıyla değişmesin
		var h: Dictionary = (_pisir as Callable).call(t, son)
		Evre.bitir(ev)
		LoadingScreen.nabiz("kosu_agi")
		if h.is_empty():
			_figur[a] = {}
			continue
		isler.append([a, t, y, son, WorkerThreadPool.add_task(_agla.bind(h, son, "" if GDeriPisir.taze_model(t["model"]) else y), true, "kosu_agi")])
		_figur[a] = {}
	for i: Array in isler:
		Bekle.gorev(i[4])
		_bitir(i[0], i[1], i[3])
		LoadingScreen.nabiz("kosu_agi")


static func _anahtar(t: Dictionary) -> String:
	return "%s|%s|%s" % [_guncel(t["model"]), t["silah"], Props.outlines]


## Yerine yenisi geçmiş modelin adı (doku yenisinden, ağ eskisinden gelince gövde mozaik oluyordu)
static func _guncel(ad: String) -> String:
	var y := Esleme.guncel(ad)
	return y if y != "" else ad


static func _bitir(a: String, t: Dictionary, ham: Dictionary) -> void:
	if not ham.has("aglar"):
		return
	var f = Figur._kur(ham, GDeriPisir.malzeme(t["model"]))
	f.malz.set_shader_parameter("b_beyaz", GDeriPisir.beyaz_uv(t["model"]))
	_figur[a] = {"f": f, "uc": ham["uc"]}


## Havuzda: ağlar sadeleşir, paket diske yazılır
static func _agla(h: Dictionary, son: Dictionary, yol: String) -> void:
	son.merge(Figur._paket(Figur._aglar(h["parca"], h["satir"][0]), h["satir"]))
	for k: String in ["klip", "uc", "govde", "bayrak", "agiz"]:
		son[k] = h[k]
	Figur._yaz(yol, son)


## Kişi kurulur, silahı verilir, bütün hareketleri satır satır okunur
static func _pisir(t: Dictionary, _son: Dictionary) -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	var tasiyan: Node = tree.root.get_node_or_null("GameState")
	if tasiyan == null:
		tasiyan = tree.root
	var p := Person.new({"n": 3, "coat": _duz_renk()})
	p.set_meta("gderi_model", t["model"])
	for m in ["no_talk", "no_chat", "no_yield"]:
		p.set_meta(m, true)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	tasiyan.add_child(p)
	p.global_position = Vector3(0, -900, 0)
	var silah := str(t["silah"])
	_kusan(p, silah)
	var g = GDeriPisir.hazirla(p)
	if g == null:
		push_error("KOSU figur modeli yok: %s" % t)
		tasiyan.remove_child(p)
		p.queue_free()
		return {}
	var s := {"p": p, "g": g, "talim": null, "la": null, "silah": silah, "mizrak": p._elbow_r.get_node_or_null("Spear"), "gonder": [], "kumas": null, "bol": false,
		"kol": Figur.KOL_YAKIN if silah in ["kilic", ""] else []}
	var parca = Figur._parcalar.call(s)
	var satir: Array[PackedFloat32Array] = []
	var klip := {}
	var uc := PackedVector3Array()
	var ucd := p.find_child("TorchTip", true, false) as Node3D
	# Bebekten pişenler önce: sonra iskeletin kemikleri klipten yazılıyor, GDeri değişmedi sandığını yeniden yazmıyor
	for a: Array in [["dur", {"tur": "rig", "n": 31, "sn": 5.0, "d": true, "isin": 2.0, "ek": Figur.EK_C}],
			["comel", {"tur": "poz", "sn": 3.2, "n": 17, "d": true, "p": [[0.0, Figur.COMUK], [0.45, COMUK2], [0.6, COMUK2], [1.0, Figur.COMUK]]}]]:
		var r: Array = Figur._klip.call(s, parca, a[1])
		klip[a[0]] = [satir.size(), (r[0] as Array).size(), true, r[1], 0.0, 0.45]
		for st: PackedFloat32Array in r[0]:
			satir.append(st)
			uc.append(_uc_satirdan(ucd, parca, st))
	var u := _hazirlik(s, parca)
	for ad: String in KOSU:
		_kosu(s, parca, u, ad, satir, klip, uc)
	_dusler(s, parca, u, satir, klip, uc)
	tasiyan.remove_child(p)
	p.queue_free()
	return {"parca": parca, "satir": satir, "klip": klip, "uc": uc, "govde": parca.bag.size(), "bayrak": [], "agiz": Vector3(0, 1.4, 0.9)}


static func _kusan(p: Person, silah: String) -> void:
	if silah != "mesale":
		Figur._silah_ver(p, silah)
		return
	# Meşale: Soldier.equip("torch") ile aynı; alevi ayrı çizilir (uc)
	var tc := Node3D.new()
	tc.name = "Torch"
	tc.set_meta("esya_tur", "torch")
	p.set_meta("armed", true)
	p._elbow_r.add_child(tc)
	tc.position = Vector3(0, -0.28, 0.06)
	Props.cyl(tc, 0.026, 0.95, Vector3(0, 0.33, 0), Color("5a3e26"), Vector3.ZERO, 5)
	Props.cyl(tc, 0.05, 0.16, Vector3(0, 0.78, 0), Color("2a221c"), Vector3.ZERO, 6)
	var tip := Node3D.new()
	tip.name = "TorchTip"
	tc.add_child(tip)
	tip.position = Vector3(0, 0.85, 0)


## Kemik ve klip bilgisi bir kez: izlerin kemikleri, zincirler, silahın elde duruşu (GDeri'nin kurduğu kavrama)
static func _hazirlik(s: Dictionary, parca) -> Dictionary:
	var g = s["g"]
	var sk: Skeleton3D = g.skel
	var u := {"b": {}, "iz": {}, "kol": {}, "uc_dugum": (s["p"] as Node).find_child("TorchTip", true, false)}
	for i in sk.get_bone_count():
		var ad := sk.get_bone_name(i)
		u["b"][ad] = i
	for z: Dictionary in g._zincir:
		if z["tur"] == "kol":
			u["kol"][z["yan"]] = z["kem"]
	var pr := PackedInt32Array()
	for i in sk.get_bone_count():
		for q in ["Thumb", "Index", "Middle", "Ring", "Pinky", "Avuc"]:
			if sk.get_bone_name(i).contains(q):
				pr.append(i)
				break
	u["parmak"] = pr
	# Yere oturtmada yalnız ayaklar (900 köşe yerine ~150): eteğin ucu, sarkan kuşak kişiyi kaldırmasın
	var ay := PackedInt32Array()
	for k: int in parca.taban:
		var bn: int = parca.bag[int(parca.b[k * 4])][0]
		if sk.get_bone_name(bn).contains("Foot") or sk.get_bone_name(bn).contains("Toe"):
			ay.append(k)
	u["ayak"] = ay
	u["omuz_x"] = signf((s["p"] as Person).rig.arm_r.position.x)
	u["yan"] = _yakala(s, parca, u, "run_tm" if s["silah"] == "mesale" else "run_m")
	if s["silah"] == "mizrak":
		u["ileri"] = _yakala(s, parca, u, "hamle")
	# Kliplerin uzayı: modelin düz duruştaki yeri (iş pozları modeli eğer ve döndürür)
	_yakala(s, parca, u, "")
	var x0 := (s["p"] as Node3D).global_transform.affine_inverse() * sk.global_transform
	u["sx"] = Transform3D(Basis(Vector3.UP, x0.basis.get_euler().y) * Basis.from_scale(x0.basis.get_scale()), x0.origin)      # nefesin küçük eğimi girmez
	if OS.has_environment("KOSU_OLC"):
		print("KOSU duruş %s silah %s yan %s sap %s" % [g.ad, s["silah"], (u["sx"] as Transform3D).basis.get_euler(), u["yan"].get("sap")])
	return u


## Verilen iş pozunu GDeri kurar; kolların, parmakların ve elindekilerin yeri kemiklere göre saklanır
static func _yakala(s: Dictionary, parca, u: Dictionary, is_: String) -> Dictionary:
	var p: Person = s["p"]
	var r: Rig = p.rig
	var g = s["g"]
	var sk: Skeleton3D = g.skel
	Figur._sifirla(s)
	var mh = null
	if is_ == "hamle":
		mh = MizrakHamle.new(5)
		mh.k = 1.0
		mh.h = MizrakHamle.NOBET
	else:
		r.activity = is_
	for _a in 40:
		if mh != null:
			mh.yaz(p, s["mizrak"], 0.06)
		r.update(0.15, false, false)
	g._wa = 0.0
	var kilit: bool = GDeri._bbk
	GDeri._bbk = false
	g.poz_aktar()
	GDeri._bbk = kilit
	var y := {"q": [], "p": [], "kure": {}, "esya": []}
	var inv := p.global_transform.affine_inverse()
	var sx := inv * sk.global_transform
	for i in sk.get_bone_count():
		(y["q"] as Array).append(sk.get_bone_pose_rotation(i))
		(y["p"] as Array).append(sk.get_bone_pose_position(i))
		y["kure"][i] = (sx * sk.get_bone_global_pose(i)).basis.orthonormalized()
	y["don"] = _govde_donusu(sk, sx, u)
	y["yer"] = {}
	for yan: String in u["kol"]:
		for i: int in u["kol"][yan]:
			y["yer"][i] = (sx * sk.get_bone_global_pose(i)).origin
	for mi: MeshInstance3D in parca.esya:
		if not mi.is_visible_in_tree():
			(y["esya"] as Array).append(null)
			continue
		var kem: int = u["b"]["Spine02"]
		if p._elbow_r.is_ancestor_of(mi):
			kem = u["kol"]["r"][2]
		elif p._elbow_l.is_ancestor_of(mi):
			kem = u["kol"]["l"][1]
		elif not p.rig.body.is_ancestor_of(mi):
			kem = u["b"]["Hip"]
		(y["esya"] as Array).append([kem, (sx * sk.get_bone_global_pose(kem)).affine_inverse() * inv * mi.global_transform, p._elbow_r.is_ancestor_of(mi)])
	var sp: Node3D = null
	for c in p._elbow_r.get_children():
		if str(c.get_meta("esya_tur", "")) in ["spear", "torch", "sword"]:
			sp = c
	if sp != null:
		y["sap"] = (inv * sp.global_transform).basis.y.normalized()
	if u["uc_dugum"] != null:
		var el: int = u["kol"]["r"][2]
		y["uc"] = [el, (sx * sk.get_bone_global_pose(el)).affine_inverse() * inv * (u["uc_dugum"] as Node3D).global_position]
	if mh != null:
		mh.k = 0.0
		mh.yaz(p, s["mizrak"], 0.0)
		MizrakHamle.birak(p, s["mizrak"])
	r.activity = ""
	return y


## Klibin izleri kemiklere (AnimationPlayer'ın saati karışmaz)
static func _ornekle(sk: Skeleton3D, u: Dictionary, an: Animation, t: float) -> void:
	var k := an.get_instance_id()
	if not u["iz"].has(k):
		var l := []
		for i in an.get_track_count():
			var no := sk.find_bone(String(an.track_get_path(i)).get_slice(":", 1))
			var tur := an.track_get_type(i)
			if no >= 0 and (tur == Animation.TYPE_ROTATION_3D or (tur == Animation.TYPE_POSITION_3D and sk.get_bone_name(no) == "Hip")):
				l.append([i, no, tur == Animation.TYPE_ROTATION_3D])
		u["iz"][k] = l
	for i: Array in u["iz"][k]:
		if i[2]:
			sk.set_bone_pose_rotation(i[1], an.rotation_track_interpolate(i[0], t))
		else:
			sk.set_bone_pose_position(i[1], an.position_track_interpolate(i[0], t))


static func _rx(a: float) -> Basis:
	return Basis(Vector3.RIGHT, a)


## Kemiği kişi uzayında R kadar döndürür (yeri kalır, çocukları izler)
static func _dondur(sk: Skeleton3D, sx: Transform3D, i: int, r: Basis) -> void:
	var gb := (sx * sk.get_bone_global_pose(i)).basis.orthonormalized()
	_yonelt(sk, sx, i, r * gb)


static func _yonelt(sk: Skeleton3D, sx: Transform3D, i: int, hedef: Basis) -> void:
	var gp := (sx * sk.get_bone_global_pose(sk.get_bone_parent(i))).basis.orthonormalized()
	sk.set_bone_pose_rotation(i, (gp.inverse() * hedef).get_rotation_quaternion())


## Uzuv doğrultusunun öne eğimi (rad; aşağı 0, öne +)
static func _aci(sk: Skeleton3D, sx: Transform3D, a: int, b: int) -> float:
	var d := (sx * sk.get_bone_global_pose(b)).origin - (sx * sk.get_bone_global_pose(a)).origin
	return atan2(d.z, -d.y)


## Koşu ailesinden bir klip
static func _kosu(s: Dictionary, parca, u: Dictionary, ad: String, satir: Array[PackedFloat32Array], klip: Dictionary, uc: PackedVector3Array) -> void:
	var tr: Dictionary = KOSU[ad]
	var g = s["g"]
	var sk: Skeleton3D = g.skel
	var b: Dictionary = u["b"]
	var an: Animation = g.ap.get_animation("run")
	var sx: Transform3D = u["sx"]
	var y: Dictionary = u["ileri"] if tr["tasi"] == "ileri" and u.has("ileri") else u["yan"]
	var iki_el: bool = tr["tasi"] == "ileri" and u.has("ileri")
	# Bir tur: evre 0 = sol ayak en önde; uylukların ve kolların ortası
	if not u.has("tur"):
		var t0 := 0.0
		var en := -INF
		var ort := {"L_Thigh": 0.0, "R_Thigh": 0.0, "l": 0.0, "r": 0.0}
		var kalca := Vector3.ZERO
		for i in 40:
			var t := an.length * i / 40.0
			_ornekle(sk, u, an, t)
			var f := (sx * sk.get_bone_global_pose(b["L_Foot"])).origin.z - (sx * sk.get_bone_global_pose(b["R_Foot"])).origin.z
			if f > en:
				en = f
				t0 = t
			for q: String in ["L_Thigh", "R_Thigh"]:
				ort[q] += _aci(sk, sx, b[q], b[q.replace("Thigh", "Calf")]) / 40.0
			for q: String in ["l", "r"]:
				ort[q] += _aci(sk, sx, u["kol"][q][0], u["kol"][q][1]) / 40.0
			kalca += (sx * sk.get_bone_global_pose(b["Hip"])).origin / 40.0
		u["tur"] = [t0, ort, kalca]
	var t0: float = u["tur"][0]
	var ort: Dictionary = u["tur"][1]
	var kalca: Vector3 = u["tur"][2]
	var hepsi: Array = []
	var ayak: Array = []
	var ucl: Array = []
	var sap0 := Vector3.UP
	var lo := INF
	for i in SATIR:
		var f := float(i) / SATIR
		_ornekle(sk, u, an, fposmod(t0 + f * an.length, an.length))
		_parmaklar(sk, u, y)
		var sen := 0.0      # tökezleme: turun ortasında dizler boşalır, gövde öne kapaklanır, son yarıda toparlanır
		if tr.has("sendele"):
			sen = float(tr["sendele"]) * smoothstep(0.08, 0.34, f) * (1.0 - smoothstep(0.5, 0.94, f))
		# Adım: uyluğun salınımı ortasından büyütülür, savrulan bacağın dizi biraz daha bükülür
		var ac := float(tr["ac"]) - 0.12 * sen
		for q: String in ["L_", "R_"]:
			var a := _aci(sk, sx, b[q + "Thigh"], b[q + "Calf"])
			_dondur(sk, sx, b[q + "Thigh"], _rx(-(ac - 1.0) * (a - float(ort[q + "Thigh"])) - 0.22 * sen))
			_dondur(sk, sx, b[q + "Calf"], _rx(0.35 * sen))
		# Gövde: belden öne eğim; baş ileri bakar
		var yat := float(tr["yat"]) + 0.62 * sen
		_dondur(sk, sx, b["Waist"], _rx(yat * 0.55))
		_dondur(sk, sx, b["Spine01"], _rx(yat * 0.45) * Basis(Vector3.BACK, 0.16 * sen * sin(f * TAU)))
		_dondur(sk, sx, b["NeckTwist01"], _rx(-yat * 0.4))
		_dondur(sk, sx, b["Head"], _rx(-yat * 0.45))
		if tr.has("bak"):
			var bk := float(tr["bak"]) * (0.92 + 0.08 * sin(f * TAU))
			for q: Array in [["Waist", 0.12], ["Spine01", 0.14], ["Spine02", 0.16], ["NeckTwist01", 0.2], ["NeckTwist02", 0.14], ["Head", 0.24]]:
				_dondur(sk, sx, b[q[0]], Basis(Vector3.UP, bk * float(q[1])))
		# Silahlı kol
		if iki_el:
			# İki elle ileri uzatılmış mızrak: gövde nöbet duruşundaki dönüşünü taşır (koşunun salınımı üçte bire iner), kollar gövdeyle birlikte
			var hd: float = y["don"]
			var sm := _govde_donusu(sk, sx, u)
			var fark := wrapf(hd - sm * 0.65, -PI, PI)
			for q: String in ["Waist", "Spine01", "Spine02"]:
				_dondur(sk, sx, b[q], Basis(Vector3.UP, fark / 3.0))
			_dondur(sk, sx, b["NeckTwist01"], Basis(Vector3.UP, -fark * 0.5))
			_dondur(sk, sx, b["Head"], Basis(Vector3.UP, -fark * 0.5))
		var ek := _kollar(s, u, y, sx, tr, iki_el, ort, f, sen)
		var mats := _matlar(parca, sk, sx, y, ek)
		lo = minf(lo, _alt(parca, mats, u["ayak"]))
		hepsi.append(mats)
		ayak.append([(sx * sk.get_bone_global_pose(b["L_ToeBase"])).origin, (sx * sk.get_bone_global_pose(b["R_ToeBase"])).origin])
		ucl.append(_uc_yeri(sk, sx, y, ek))
		if i == 0 and y.has("sap"):
			var el: int = u["kol"]["r"][2]
			sap0 = (sx * sk.get_bone_global_pose(el)).basis.orthonormalized() * (y["kure"][el] as Basis).inverse() * (y["sap"] as Vector3)
	# Basan ayağın geriye hızı: kişi tam bu hızla ilerlerse ayak yerde durur (yol = hız × süre). Kalan fark gövdenin ileri geri salınımına yazılır
	var dt := an.length / SATIR
	var en_alt := [INF, INF]
	for q: Array in ayak:
		for k in 2:
			en_alt[k] = minf(en_alt[k], (q[k] as Vector3).y)
	var agir := PackedFloat32Array()
	var hz := PackedFloat32Array()
	var top := 0.0
	var agt := 0.0
	for i in SATIR:
		var w := 0.0
		var v := 0.0
		for k in 2:
			var h: float = (ayak[i][k] as Vector3).y - float(en_alt[k])
			var wk := 1.0 - smoothstep(0.015, 0.07, h)
			var vz: float = ((ayak[(i + 1) % SATIR][k] as Vector3).z - (ayak[(i + SATIR - 1) % SATIR][k] as Vector3).z) / (2.0 * dt)
			if vz > -0.8:
				wk = 0.0
			w += wk
			v -= wk * vz
		agir.append(minf(w, 1.0))
		hz.append(v / w if w > 0.001 else 0.0)
		top += v
		agt += w
	var hiz := top / maxf(agt, 0.001)
	var kay := PackedFloat32Array()
	var c := 0.0
	for i in SATIR:
		kay.append(c)
		c += (hz[i] - hiz) * agir[i] * dt
	for i in SATIR:
		kay[i] -= c * float(i) / SATIR
	var orta := 0.0
	for i in SATIR:
		orta += kay[i] / SATIR
	klip[ad] = [satir.size(), SATIR + 1, true, an.length, hiz * an.length, 0.45]
	for i in SATIR + 1:
		var j := i % SATIR
		var o := Vector3(-kalca.x, 0.0, -kalca.z + kay[j] - orta)
		satir.append(_yaz_satir(hepsi[j], o, lo))
		uc.append((ucl[j] as Vector3) + o - Vector3(0, lo, 0))
	if ad == "kos":      # düşen kişinin elinden çıkan silah buradan başlar
		var o0 := Vector3(-kalca.x, -lo, -kalca.z + kay[0] - orta)
		var l := []
		for j in parca.esya.size():
			l.append(Transform3D(Basis.IDENTITY, o0) * (hepsi[0][parca.bag.size() + j] as Transform3D))
		u["elde0"] = [l, (ucl[0] as Vector3) + o0, sap0]
	if OS.has_environment("KOSU_OLC"):
		print("KOSU %s %s hız %.2f yol %.2f kayma ±%.3f taban %.3f" % [g.ad, ad, hiz, hiz * an.length, (Array(kay).max() - Array(kay).min()) * 0.5, lo])


## Gövdenin baktığı yön (rad; 0 ileri): iki omuzdan
static func _govde_donusu(sk: Skeleton3D, sx: Transform3D, u: Dictionary) -> float:
	var v := (sx * sk.get_bone_global_pose(u["kol"]["r"][0])).origin - (sx * sk.get_bone_global_pose(u["kol"]["l"][0])).origin
	v *= signf(float(u.get("omuz_x", v.x)))
	return atan2(-v.z, v.x)


static func _parmaklar(sk: Skeleton3D, u: Dictionary, y: Dictionary) -> void:
	for i: int in u["parmak"]:
		sk.set_bone_pose_rotation(i, y["q"][i])


## Silahı tutan (ve kalkanlı) kollar yakalanan duruştan; gövdenin dönüşünü izler, adımla hafifçe salınır. Dönen: elindekilere eklenecek kayma
static func _kollar(s: Dictionary, u: Dictionary, y: Dictionary, sx: Transform3D, tr: Dictionary, iki_el: bool, ort: Dictionary, f: float, sen: float) -> Dictionary:
	var sk: Skeleton3D = s["g"].skel
	var b: Dictionary = u["b"]
	var silah := str(s["silah"])
	var ek := {"kay": Vector3.ZERO}
	if silah == "":
		return ek
	var t0: Basis = y["kure"][b["Spine02"]]
	var t1 := (sx * sk.get_bone_global_pose(b["Spine02"])).basis.orthonormalized()
	# İki elle uzatılmış sapın eğimi gövdenin eğimiyle yere bakmasın: yalnız dönüşü izler
	var gd := _govde_donusu(sk, sx, u)
	var d := Basis(Vector3.UP, wrapf(gd - float(y["don"]), -PI, PI)) if iki_el else Basis.IDENTITY.slerp(t1 * t0.inverse(), 0.6)
	var kollar := ["r"]
	if iki_el:
		kollar = ["r", "l"]
		for q: String in ["L_Clavicle", "R_Clavicle"]:
			_yonelt(sk, sx, b[q], d * (y["kure"][b[q]] as Basis))
	elif silah.ends_with("kalkan"):
		kollar = ["r", "l"]
	for yan: String in kollar:
		var kem: Array = u["kol"][yan]
		# Klipte o kolun salınımı (silahlı kolda dörtte biri kalır)
		var sal := (_aci(sk, sx, kem[0], kem[1]) - float(ort[yan])) * 0.22 * float(tr.get("salla", 1.0))
		var sw := _rx(-sal + 0.25 * sen)
		var kb: Array = [d * sw * (y["kure"][kem[0]] as Basis), d * sw * (y["kure"][kem[1]] as Basis), d * sw * (y["kure"][kem[2]] as Basis)]
		var tut: Array = [] if iki_el or yan == "l" else TUTUS.get(silah.trim_suffix("_kalkan") + ("_ileri" if tr["tasi"] == "ileri" and silah != "mesale" else ""), [])
		if not tut.is_empty() and y.has("sap"):
			# Doğrultular kişinin uzayında: gövde ne kadar yatarsa yatsın sap ileri, meşale yukarı bakar
			var yon := signf((y["yer"][kem[0]] as Vector3).x)
			var dy := Basis(Vector3.UP, gd * 0.5) * _rx(-sal * 0.45 + 0.3 * sen + 0.035 * sin(f * TAU * 4.0))
			var eski: Array = [((y["yer"][kem[1]] as Vector3) - (y["yer"][kem[0]] as Vector3)).normalized(), ((y["yer"][kem[2]] as Vector3) - (y["yer"][kem[1]] as Vector3)).normalized(), y["sap"]]
			for j in 3:
				var h: Vector3 = tut[j]
				kb[j] = dy * Basis(Quaternion(eski[j], Vector3(h.x * yon, h.y, h.z).normalized())) * (y["kure"][kem[j]] as Basis)
		for j in 3:
			_yonelt(sk, sx, kem[j], kb[j])
		for q in ["Upperarm", "Forearm"]:      # burulma kemikleri yakalandığı gibi
			for w in ["01", "02"]:
				var i := sk.find_bone(sk.get_bone_name(kem[0]).left(2) + q + "Twist" + w)
				if i >= 0:
					sk.set_bone_pose_rotation(i, y["q"][i])
	if silah.begins_with("mizrak") and not iki_el:
		ek["kay"] = -0.5      # sap boyunca geri: el dengede (arkada ~90, önde ~180 cm)
	return ek


## Elindekiler kemiğine göre, gövde kemikleri bağ duruşuyla
static func _matlar(parca, sk: Skeleton3D, sx: Transform3D, y: Dictionary, ek: Dictionary) -> Array[Transform3D]:
	var m: Array[Transform3D] = []
	for q: Array in parca.bag:
		m.append(sx * sk.get_bone_global_pose(q[0]) * (q[1] as Transform3D))
	var kay := Vector3.ZERO
	if y.has("sap") and ek["kay"] is float:
		kay = (y["sap"] as Vector3) * float(ek["kay"])
	for e: Variant in y["esya"]:
		if e == null:
			m.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, 1, 0)))
			continue
		var kem: int = e[0]
		var x: Transform3D = e[1]
		if e[2] and kay != Vector3.ZERO:
			x.origin += (y["kure"][kem] as Basis).inverse() * kay / sx.basis.get_scale().x
		m.append(sx * sk.get_bone_global_pose(kem) * x)
	return m


static func _alt(parca, mats: Array[Transform3D], kose: PackedInt32Array) -> float:
	var lo := INF
	for k in kose:
		var yk := 0.0
		for j in 4:
			var w: float = parca.w[k * 4 + j]
			if w > 0.0:
				yk += (mats[int(parca.b[k * 4 + j])] * (parca.v[k] as Vector3)).y * w
		lo = minf(lo, yk)
	return lo


static func _yaz_satir(mats: Array, o: Vector3, lo: float) -> PackedFloat32Array:
	var k: Array[Transform3D] = []
	for m: Transform3D in mats:
		k.append(Transform3D(m.basis, m.origin + o))
	return Figur._yazi(k, lo)


static func _uc_yeri(sk: Skeleton3D, sx: Transform3D, y: Dictionary, _ek: Dictionary) -> Vector3:
	return sx * sk.get_bone_global_pose(y["uc"][0]) * (y["uc"][1] as Vector3) if y.has("uc") else Vector3.ZERO


## Rig'den pişen satırda meşalenin ucu: meşalenin ağı kendi satırından
static func _uc_satirdan(ucd: Node3D, parca, st: PackedFloat32Array) -> Vector3:
	if ucd == null or parca.esya.is_empty():
		return Vector3.ZERO
	var o: int = (parca.bag.size()) * 12
	var mi: MeshInstance3D = parca.esya[0]
	var yr := mi.global_transform.affine_inverse() * ucd.global_position
	return Vector3(st[o] * yr.x + st[o + 1] * yr.y + st[o + 2] * yr.z + st[o + 3], st[o + 4] * yr.x + st[o + 5] * yr.y + st[o + 6] * yr.z + st[o + 7],
		st[o + 8] * yr.x + st[o + 9] * yr.y + st[o + 10] * yr.z + st[o + 11])


## Düşüşler: "dus" (koşarken vurulur: iki adım daha atar, öne kapaklanır), "dus2" (göğsünden vurulmuş, dizleri çözülür, geriye yığılır).
## Kaynak modelin "fall" klibi ve koşusu; koşunun hızı klibin içinde söner, çağıran kişinin yerini değiştirmez. Mızrak ve meşale elden düşer
static func _dusler(s: Dictionary, parca, u: Dictionary, satir: Array[PackedFloat32Array], klip: Dictionary, uc: PackedVector3Array) -> void:
	var g = s["g"]
	var sk: Skeleton3D = g.skel
	if not g.ap.has_animation("fall"):      # halk modellerinde yok: bebeğin düşüşü
		for a: Array in [["dus", {"tur": "dus", "sn": 1.1, "n": 16, "yon": 1.0, "yan": 1.0}], ["dus2", {"tur": "dus", "sn": 0.95, "n": 13, "yon": -1.0}]]:
			var r: Array = Figur._klip.call(s, parca, a[1])
			klip[a[0]] = [satir.size(), (r[0] as Array).size(), false, r[1], 0.0, 0.45]
			for i in (r[0] as Array).size():
				satir.append(r[0][i])
				uc.append(Vector3.ZERO)
		return
	var y: Dictionary = u["yan"]
	var sx: Transform3D = u["sx"]
	var an: Animation = g.ap.get_animation("fall")
	var ks: Animation = g.ap.get_animation("run")
	var hip: int = u["b"]["Hip"]
	# Yatan duruş: "fall" klibinin sonu, başı koşu yönünde
	_ornekle(sk, u, an, an.length)
	var son: Array[Quaternion] = []
	for i in sk.get_bone_count():
		son.append(sk.get_bone_pose_rotation(i))
	var hs := (sx * sk.get_bone_global_pose(hip)).basis.orthonormalized()
	var bas := (sx * sk.get_bone_global_pose(u["b"]["Head"])).origin - (sx * sk.get_bone_global_pose(hip)).origin
	hs = Basis(Vector3.UP, 0.25 - atan2(bas.x, bas.z)) * hs
	for ad: String in ["dus", "dus2"]:
		var one := ad == "dus"
		var n := 28 if one else 34
		var sn := 1.15 if one else 1.75
		var savrul := 1.5 if one else 0.3
		klip[ad] = [satir.size(), n, false, sn, 0.0, 0.3]
		var kalca := Vector3.ZERO
		for i in n:
			var f := float(i) / float(n - 1)
			var ts := sn * f
			if one:
				# Koşunun adımı yavaşlar, gövde öne devrilir, kollar ve bacaklar yatan duruşa çözülür
				var tk: float = float(u["tur"][0]) + 0.9 * (1.0 - exp(-ts / 0.42))
				_ornekle(sk, u, ks, fposmod(tk, ks.length))
				var hk := (sx * sk.get_bone_global_pose(hip)).basis.orthonormalized()
				var kg := pow(smoothstep(0.08, 0.66, f), 1.25)
				var ku := smoothstep(0.3, 0.86, f)
				for q in sk.get_bone_count():
					if q != hip:
						sk.set_bone_pose_rotation(q, sk.get_bone_pose_rotation(q).slerp(son[q], ku))
				_yonelt(sk, sx, hip, Basis(hk.get_rotation_quaternion().slerp(hs.get_rotation_quaternion(), kg)))
				# Düşerken dizler çözülür, boş kol öne atılır
				var bk := sin(clampf(f / 0.62, 0.0, 1.0) * PI)
				for q: String in ["L_", "R_"]:
					_dondur(sk, sx, u["b"][q + "Thigh"], _rx(-0.35 * bk))
					_dondur(sk, sx, u["b"][q + "Calf"], _rx(0.55 * bk))
			else:
				_ornekle(sk, u, an, an.length * lerpf(0.12, 0.95, f))
			_parmaklar(sk, u, y)
			if i == 0 or one:
				kalca = (sx * sk.get_bone_global_pose(hip)).origin
			var mats := _matlar(parca, sk, sx, y, {"kay": 0.0})
			var lo := Figur._taban(parca, mats)
			var o := Vector3(-kalca.x, 0.0, -kalca.z + savrul * (1.0 - exp(-ts / 0.34)))
			var ucy := Vector3.ZERO
			if y.has("sap"):
				# Sap elden çıkar, bir kavisle yanına düşer (satır yazılırken eklenecek kayma geri alınır)
				var k := smoothstep(0.06, 0.5, f) if one else smoothstep(0.0, 0.34, f)
				var e0: Array = u["elde0"]
				var el0: Vector3 = e0[1]
				if s["silah"] != "mesale":
					for j in parca.esya.size():
						if y["esya"][j] != null and y["esya"][j][2]:
							el0 = (e0[0][j] as Transform3D).origin
							break
				var sp0: Vector3 = e0[2]
				var don := Basis(Quaternion.IDENTITY.slerp(Quaternion(sp0, Vector3(0.42 * signf(el0.x), 0.0, 0.9).normalized()), k))
				var kg2 := Vector3(signf(el0.x) * 0.35 * k, lerpf(el0.y, 0.05, k * k), el0.z + savrul * 0.8 * (1.0 - exp(-ts / 0.34)))
				var x := Transform3D(don, kg2 - don * el0)
				for j in parca.esya.size():
					if y["esya"][j] != null and y["esya"][j][2]:
						var m: Transform3D = x * (e0[0][j] as Transform3D)
						m.origin += Vector3(0, lo, 0) - o
						mats[parca.bag.size() + j] = m
				ucy = x * (e0[1] as Vector3)
			satir.append(_yaz_satir(mats, o, lo))
			uc.append(ucy)


# ------------------------------------------------------------------ koşanlar

class Tur:                             # aynı figürü giyenler (model + silah): bir malzeme, dört ayrıntı basamağı
	var f                              # birlik_figur.gd F
	var uc := PackedVector3Array()
	var malz: Array[ShaderMaterial] = []
	var rid: Array[RID] = []
	var mm: Array[MultiMesh] = []
	var dugum: Array[MultiMeshInstance3D] = []
	var uye := PackedInt32Array()
	var mesale := false
	var t := 0.0
	var ilk := true

var adimla: Callable                   # func(no: int, dt: float): kişinin yeni yerini `koy` ile verir
var _isle := -1                        # isle(): sahibinin son çalıştığı kare
var golge := false                     # koşanların gölgesi (eski kopyalarda yoktu)
var alev := 0.0                        # > 0: meşalelilerin (silahı "torch") ucunda bu parlaklıkta alev ve hale; düşenin meşalesi yerde söner
var alev_mi: Array[Node3D] = []        # alevin ve halenin düğümü (gündüz kapatmak için)
var _alevli := PackedInt32Array()
var _tur: Array = []
var _tanim: Array = []                 # ekle sırasıyla: {model, silah}
var _kisi: Array = []                  # her kişi bir K
var _saat := 0.0
var _rng := RandomNumberGenerator.new()


class K:
	var tur := 0
	var gizli := false
	var taze := true                   # ilk yer: önceki adım yok
	var y0 := Vector3.ZERO
	var y1 := Vector3.ZERO
	var d0 := 0.0                      # yön
	var d1 := 0.0
	var e0 := 0.0                      # öne eğim (yamaçtaki ölü, kişinin kendi eğimi)
	var e1 := 0.0
	var boy := 0.5                     # 0..1: 0,95-1,05
	var renk := Color.WHITE
	var hal := "dur"
	var a := "dur"                     # çizilen klip ve bir önceki
	var b := "dur"
	var w0 := 1.0                      # a'nın payı
	var w1 := 1.0
	var faz0 := 0.0                    # koşu evresi
	var faz1 := 0.0
	var tek0 := 0.0                    # düşüşün evresi
	var tek1 := 0.0
	var kay := 0.0                     # döngülerin saat kayması
	var huy := 0.0                     # 0..1: kimi dik, kimi yatık koşar; kimi erken atılır
	var egik := 0.0
	var hiz := 0.0
	var sus := 0.0                     # sıradaki oyun (arkaya bakış, tökezleme) kaç sn sonra
	var oyun := ""
	var oyun_sn := 0.0
	var u0 := Vector3.ZERO             # meşalenin ucu: önceki adımda ve bu adımda
	var u1 := Vector3.ZERO
	var u_taze := true
	var sonen := 0.0                   # yere düşen meşale: 0 yanıyor, 1 söndü


## Bir kişi ekler, numarasını döndürür. tarif: Crowd'unki (side O/B/C, hat, coat, arm, tip) ya da "model"; "silah" doğrudan da verilir
func ekle(tarif: Dictionary) -> int:
	var t := {"model": model_sec(tarif), "silah": silah_sec(tarif)}
	var no := -1
	for i in _tanim.size():
		if _tanim[i] == t:
			no = i
			break
	if no < 0:
		no = _tanim.size()
		_tanim.append(t)
	var k := K.new()
	k.tur = no
	k.renk = Esleme.TONLAR[Esleme.ton(hash((tarif.get("coat", Color.WHITE) as Color).to_html()))]
	k.boy = _rng.randf_range(0.0, 0.98)
	k.faz1 = _rng.randf()
	k.kay = _rng.randf() * 20.0
	k.huy = _rng.randf()
	k.egik = _rng.randf_range(-0.03, 0.05)
	k.sus = _rng.randf_range(1.0, 7.0)
	_kisi.append(k)
	return _kisi.size() - 1


## Kişinin modeli POZDAN BAĞIMSIZ seçilir: siperde duran, koşan, kaçan, düşen aynı kişidir (tohuma poz giriyordu: koşarken giysi değişiyordu)
static func model_sec(t: Dictionary) -> String:
	if str(t.get("model", "")) != "":
		return str(t["model"])
	var coat: Color = t.get("coat", Color.WHITE)
	var yan := str(t.get("side", "O"))
	if yan == "C":
		var tip := Crowd._sivil_tip(t)
		var ad: Array = Esleme.TIP.get(tip, [])
		if tip == "biz_sivil":
			ad = Esleme.TIP["biz_erkek"]
		return str(ad[absi(hash(coat.to_html())) % ad.size()]) if not ad.is_empty() else tip
	var i := maxi(Crowd.BYZ_COATS.find(coat), 0) if yan == "B" else absi(hash(coat.to_html()))
	return Crowd._model_sec(yan, str(t.get("hat", "bork")), str(t.get("arm", "spear")), i, coat)


static func silah_sec(t: Dictionary) -> String:
	if t.has("silah"):
		return str(t["silah"])
	return {"spear": "mizrak", "spear_shield": "mizrak_kalkan", "torch": "mesale", "sword": "kilic", "sword_shield": "kilic_kalkan", "bow": "yay"}.get(str(t.get("arm", "")), "")


func _init() -> void:
	_rng.seed = 1453


## Eklenenlerin figürleri ve çizim katmanları. Sonradan ekle + kur da olur
func kur() -> void:
	hazirla(_tanim)
	while _tur.size() < _tanim.size():
		var i := _tur.size()
		var tr := Tur.new()
		var h: Dictionary = _figur.get(_anahtar(_tanim[i]), {})
		tr.t = ADIM * fposmod(i * 0.382, 1.0)      # figürlerin adımı aynı kareye düşmesin
		_tur.append(tr)
		if h.is_empty():
			continue
		tr.f = h["f"]
		tr.uc = h["uc"]
		tr.malz = [_malz(tr.f.malz)]
		if tr.f.malz.next_pass is ShaderMaterial:
			tr.malz[0].next_pass = _malz(tr.f.malz.next_pass)
			tr.malz.append(tr.malz[0].next_pass as ShaderMaterial)
		for m in tr.malz:
			tr.rid.append(m.get_rid())
		for l in 4:
			var m := MultiMesh.new()
			m.transform_format = MultiMesh.TRANSFORM_3D
			m.use_colors = true
			m.use_custom_data = true
			m.mesh = tr.f.aglar[l]
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = m
			mi.material_override = tr.malz[0]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge and l < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("no_walk", true)
			mi.visible = false
			add_child(mi)
			tr.mm.append(m)
			tr.dugum.append(mi)
	for tr: Tur in _tur:
		tr.uye.clear()
	for no in _kisi.size():
		(_tur[(_kisi[no] as K).tur] as Tur).uye.append(no)
	for i in _tur.size():
		(_tur[i] as Tur).mesale = _tanim[i]["silah"] == "mesale"
	if alev > 0.0:
		_alev_kur()


const GIZLI := Transform3D(Vector3(0.001, 0, 0), Vector3(0, 0.001, 0), Vector3(0, 0, 0.001), Vector3(0, -200, 0))


static var _golge_k := {}

## Figürün gölgelendiricisine öne eğim eklenir: yön sayısının 16'lık katında taşınır (yeni sütun yok)
static func _malz(m: ShaderMaterial) -> ShaderMaterial:
	var o := m.duplicate() as ShaderMaterial
	if not _golge_k.has(m.shader):
		var s := Shader.new()
		var kod := m.shader.code
		var y := kod.replace("float b_yon = mix(b_r1.z, b_r1.w, b_ara);", """vec2 b_ek = floor((b_r1.zw + 8.0) / 16.0);
	float b_yon = mix(b_r1.z - 16.0 * b_ek.x, b_r1.w - 16.0 * b_ek.y, b_ara);
	float b_eg = mix(b_ek.x, b_ek.y, b_ara) * 0.02;
	{
		float b_es = sin(b_eg);
		float b_ec = cos(b_eg);
		mat3 b_em = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, b_ec, b_es), vec3(0.0, -b_es, b_ec));
		VERTEX = b_em * VERTEX;
		NORMAL = b_em * NORMAL;
	}""")
		if y == kod:
			push_error("KOSU: gölgelendiricide yön satırı bulunamadı")
		s.code = y
		_golge_k[m.shader] = s
	o.shader = _golge_k[m.shader]
	return o


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY      # satırlar dünya yerini taşır
	process_priority = 90


## Sahibi her karede çağırırsa koşu onunla birlikte durur (EkranUykusu: ordu ekranda değil; hücum bitti). Hiç çağrılmazsa hep yürür
func isle() -> void:
	_isle = Engine.get_process_frames()


func sayi() -> int:
	return _kisi.size()


func gizle(no: int, g: bool) -> void:
	(_kisi[no] as K).gizli = g


## Bir sonraki adımın sonundaki yeri. egim: yamaç (rad, öne aşağı +); yalnız yatan kişi için gerekli
func koy(no: int, yer_: Vector3, yon: float, hal := "kos", egim := 0.0) -> void:
	var k: K = _kisi[no]
	if k.taze:
		k.y1 = yer_
		k.d1 = yon
		k.taze = false
		if hal == "dus" or hal == "dus2":
			k.tek1 = 1.0
	k.y0 = k.y1
	k.d0 = k.d1
	k.e0 = k.e1
	k.y1 = yer_
	k.d1 = k.d0 + wrapf(yon - k.d0, -PI, PI)
	k.hal = k.hal if k.hal.begins_with("dus") else hal
	k.e1 = egim


## Uzak bir yerde yeniden başlar (ölen yerine arkadan gelen): araya çizim girmez
func isinla(no: int, yer_: Vector3, yon: float) -> void:
	var k: K = _kisi[no]
	k.y0 = yer_
	k.y1 = yer_
	k.d0 = yon
	k.d1 = yon
	k.e0 = 0.0
	k.e1 = 0.0
	k.hal = "kos"
	k.a = "kos"
	k.b = "kos"
	k.w0 = 1.0
	k.w1 = 1.0
	k.taze = false
	k.u_taze = true


## Vuruldu: düşer, yerde kalır. geri: olduğu yere yığılır (göğsünden); yoksa hızıyla öne savrulur
func vur(no: int, geri := false) -> void:
	var k: K = _kisi[no]
	if k.hal.begins_with("dus"):
		return
	k.hal = "dus2" if geri else "dus"
	k.tek0 = 0.0
	k.tek1 = 0.0
	k.oyun = ""


func yatti(no: int) -> bool:
	return (_kisi[no] as K).tek1 >= 1.0 and (_kisi[no] as K).hal.begins_with("dus")


func dususuyor(no: int) -> bool:
	return (_kisi[no] as K).hal.begins_with("dus")


## Ekranda şu an çizilen yer
func yer(no: int) -> Vector3:
	var k: K = _kisi[no]
	return k.y0.lerp(k.y1, _ara(k))


func _ara(k: K) -> float:
	return clampf((_tur[k.tur] as Tur).t / ADIM, 0.0, 1.0)


## Meşalenin ucu (dünya), ekranda şu an çizildiği yerde
func uc(no: int) -> Vector3:
	var k: K = _kisi[no]
	return k.u0.lerp(k.u1, _ara(k))


## Bu adımın sonunda ucun yeri (alev arada düz gider: kişi başına saniyede on hesap)
func _uc_hesap(k: K, tr: Tur) -> Vector3:
	var p := _uc_klip(tr, k.a, _faz(k, tr, k.a, 1.0))
	if k.w1 < 0.99:
		p = _uc_klip(tr, k.b, _faz(k, tr, k.b, 1.0)).lerp(p, k.w1)
	p = Basis(Vector3.RIGHT, k.e1 + (k.egik if k.a in AILE else 0.0)) * p * (0.95 + k.boy * 0.1)
	return k.y1 + Basis(Vector3.UP, k.d1) * p


func _alev_kur() -> void:
	_alevli.clear()
	for no in _kisi.size():
		if _tanim[(_kisi[no] as K).tur]["silah"] == "mesale":
			_alevli.append(no)
	for n in alev_mi:
		n.queue_free()
	alev_mi.clear()
	if _alevli.is_empty():
		return
	var bos: Array = []
	for no in _alevli:
		bos.append(GIZLI)
	alev_mi = [Flame.scatter_flames(self, bos, alev), Flame.scatter_glows(self, bos, 0.5, Color("ffd890"), Color("ff7a20"))]


## Alevler sapın ucunda: koşanlarla aynı karede, onlardan sonra
func _alevler(delta: float) -> void:
	if alev_mi.is_empty() or not alev_mi[0].visible:
		return
	var f: MultiMesh = (alev_mi[0] as MultiMeshInstance3D).multimesh
	var h: MultiMesh = (alev_mi[1] as MultiMeshInstance3D).multimesh
	var alt := Vector3.INF
	var ust := -Vector3.INF
	for i in _alevli.size():
		var k: K = _kisi[_alevli[i]]
		k.sonen = move_toward(k.sonen, 1.0 if k.hal.begins_with("dus") else 0.0, delta / (4.5 if k.hal.begins_with("dus") else 0.2))
		var b := 1.0 - k.sonen
		if k.gizli or k.taze or b < 0.03:
			f.set_instance_transform(i, GIZLI)
			h.set_instance_transform(i, GIZLI)
			continue
		var p := k.u0.lerp(k.u1, _ara(k))
		alt = alt.min(p)
		ust = ust.max(p)
		var t := (0.85 + 0.25 * k.huy) * b
		f.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.3, 0.55, 0.3) * t), p))
		h.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 1.12 * b), p + Vector3(0, 0.18 * b, 0)))
	if alt.x < INF:
		for m: MultiMesh in [f, h]:
			m.custom_aabb = AABB(alt - Vector3.ONE * 1.5, ust - alt + Vector3.ONE * 3.0)


func _uc_klip(tr: Tur, ad: String, faz: float) -> Vector3:
	var q: Array = tr.f.klip[ad]
	var s := (fposmod(faz, 1.0) if q[2] else clampf(faz, 0.0, 1.0)) * float(int(q[1]) - 1)
	var i := int(s)
	return tr.uc[int(q[0]) + i].lerp(tr.uc[int(q[0]) + mini(i + 1, int(q[1]) - 1)], s - i)


## Klibin evresi: a = 0 önceki adım, 1 bu adım
func _faz(k: K, tr: Tur, ad: String, a: float) -> float:
	if ad.begins_with("dus"):
		return lerpf(k.tek0, k.tek1, a)
	if ad in AILE:
		return lerpf(k.faz0, k.faz1, a)
	return fposmod((_saat + k.kay - ADIM) / float(tr.f.klip[ad][3]), 1.0) + a * ADIM / float(tr.f.klip[ad][3])


func _process(delta: float) -> void:
	if not is_visible_in_tree() or (_isle >= 0 and Engine.get_process_frames() - _isle > 1):
		return
	var kam := get_viewport().get_camera_3d()
	var kp := kam.global_position if kam != null else Vector3.ZERO
	for tr: Tur in _tur:
		if tr.f == null:
			continue
		tr.t += delta
		if tr.t >= ADIM or tr.ilk:
			var n := 1 if tr.ilk else maxi(1, int(tr.t / ADIM))
			tr.t = 0.0 if tr.ilk else fmod(tr.t, ADIM)
			tr.ilk = false
			_adim_at(tr, minf(n, 4) * ADIM, kp)
		for r in tr.rid:
			RenderingServer.material_set_param(r, "b_ara", tr.t / ADIM)
	_saat += delta
	_alevler(delta)


func _adim_at(tr: Tur, dt: float, kp: Vector3) -> void:
	var var_ := adimla.is_valid()
	for no in tr.uye:
		var k: K = _kisi[no]
		k.y0 = k.y1      # bu adımda yeri verilmeyen durur
		k.d0 = k.d1
		k.e0 = k.e1
		if var_:      # gizli olan da sorulur: ne zaman yeniden çıkacağına sahibi karar verir
			adimla.call(no, dt)
	_yaz_tur(tr, dt, kp)


## Kişinin hareketi: hangi klip, hangi evrede, ne kadar karışık
func _yurut_kisi(k: K, tr: Tur, dt: float) -> void:
	var d := Vector2(k.y1.x - k.y0.x, k.y1.z - k.y0.z).length()
	k.hiz = lerpf(k.hiz, d / dt, 0.5)
	var hedef := k.a
	var alt := k.b
	var pay := 1.0
	match k.hal:
		"dus", "dus2", "comel", "dur":
			hedef = k.hal
		_:
			if d / dt < 0.35:
				hedef = "comel" if k.hal == "kac" and k.huy > 0.6 else "dur"
			else:
				k.sus -= dt
				if k.oyun != "":
					k.oyun_sn -= dt
					if k.oyun_sn <= 0.0:
						k.oyun = ""
						k.sus = _rng.randf_range(2.0, 7.0) if k.hal == "kac" else _rng.randf_range(7.0, 22.0)
				elif k.sus <= 0.0:
					if k.hal == "kac" and _rng.randf() < 0.65:
						k.oyun = "bak"
						k.oyun_sn = _rng.randf_range(0.7, 1.5)
					elif fposmod(k.faz1, 1.0) < 0.12:      # tökezleme klibi turun başında başlar, sonunda koşuya döner
						k.oyun = "sendele"
						k.oyun_sn = float(tr.f.klip["sendele"][4]) / maxf(k.hiz, 1.5) * 0.9
				if k.oyun != "":
					hedef = k.oyun
				elif k.hal == "kac":
					hedef = "kac"
				else:
					# Hızlanan öne yatar, silahını uzatır; kimi daha erken atılır
					var is_ := clampf((k.hiz - 3.1) / 1.3 + (k.huy - 0.5) * 0.7, 0.0, 1.0)
					if k.hal == "hucum":
						is_ = maxf(is_, 0.8 + 0.2 * k.huy)
					hedef = "hucum" if is_ >= 0.5 else "kos"
					alt = "kos" if hedef == "hucum" else "hucum"
					pay = is_ if is_ >= 0.5 else 1.0 - is_
					if tr.f.klip["hucum"] == tr.f.klip["kos"]:
						pay = 1.0
	k.w0 = k.w1
	var adim_ := dt / GEC
	if hedef == k.a:
		var h := pay if k.b == alt or k.w1 >= 0.999 else 1.0
		if k.w1 >= 0.999 and k.b != alt and pay < 1.0:
			k.b = alt
		k.w1 = move_toward(k.w1, h, adim_)
	elif hedef == k.b and k.w1 < 0.55:
		var c := k.a
		k.a = k.b
		k.b = c
		k.w0 = 1.0 - k.w0
		k.w1 = move_toward(k.w0, pay if k.b == alt else 1.0, adim_)
	elif k.w1 >= 0.97:
		k.b = k.a
		k.a = hedef
		k.w0 = 0.0
		k.w1 = minf(adim_, 1.0)
	elif k.w1 <= 0.03:
		k.a = hedef
		k.w0 = 0.0
		k.w1 = minf(adim_, 1.0)
	elif hedef == k.b:
		k.w1 = move_toward(k.w1, 0.0, adim_ * 1.4)
	else:
		k.w1 = move_toward(k.w1, 1.0 if k.w1 >= 0.5 else 0.0, adim_ * 1.8)
	# Evre alınan yoldan: ayak yerde durur
	k.faz0 = fposmod(k.faz1, 1.0)
	var ya := float(tr.f.klip[k.a][4])
	var yb := float(tr.f.klip[k.b][4])
	var yol := lerpf(yb if yb > 0.0 else ya, ya if ya > 0.0 else yb, k.w1)
	k.faz1 = k.faz0 + (d / (yol * (0.95 + k.boy * 0.1)) if yol > 0.0 else 0.0)
	if k.hal.begins_with("dus"):
		k.tek0 = k.tek1
		k.tek1 = minf(k.tek1 + dt / float(tr.f.klip[k.hal][3]), 1.0)


func _yaz_tur(tr: Tur, dt: float, kp: Vector3) -> void:
	var buf: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var alt: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
	var ust: Array[Vector3] = [-Vector3.INF, -Vector3.INF, -Vector3.INF, -Vector3.INF]
	for no in tr.uye:
		var k: K = _kisi[no]
		if k.taze:
			continue
		_yurut_kisi(k, tr, dt)
		if k.gizli:
			k.u_taze = true
			continue
		if tr.mesale:
			k.u0 = k.u1
			k.u1 = _uc_hesap(k, tr)
			if k.u_taze:
				k.u0 = k.u1
				k.u_taze = false
		var u := kp.distance_to(k.y1)
		var l := 0 if u < UZAK[0] else 1 if u < UZAK[1] else 2 if u < UZAK[2] else 3
		var kosar := k.a in AILE
		var e0 := k.e0 + (k.egik if kosar else 0.0)
		var e1 := k.e1 + (k.egik if kosar else 0.0)
		var d1 := wrapf(k.d1, -PI, PI)
		var d0 := d1 - (k.d1 - k.d0)
		buf[l].append_array(PackedFloat32Array([k.y0.x, k.y1.x, k.y0.z, k.y1.z, k.y0.y, k.y1.y, d0 + 16.0 * roundf(e0 * 50.0), d1 + 16.0 * roundf(e1 * 50.0),
			float(tr.f.klip_no[k.a]), _faz(k, tr, k.a, 0.0), _faz(k, tr, k.a, 1.0), float(tr.f.klip_no[k.b]) + k.boy,
			k.renk.r, k.renk.g, k.renk.b, 1.0, _faz(k, tr, k.b, 0.0), _faz(k, tr, k.b, 1.0), k.w0, k.w1]))
		alt[l] = alt[l].min(k.y0.min(k.y1))
		ust[l] = ust[l].max(k.y0.max(k.y1))
	for l in 4:
		var n := buf[l].size() / 20
		tr.dugum[l].visible = n > 0
		if n == 0:
			continue
		if tr.mm[l].instance_count != n:
			tr.mm[l].instance_count = n
		tr.mm[l].buffer = buf[l]
		tr.mm[l].custom_aabb = AABB(alt[l] - Vector3(2.5, 1.0, 2.5), ust[l] - alt[l] + Vector3(5.0, 4.5, 5.0))
