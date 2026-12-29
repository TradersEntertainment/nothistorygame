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
## GÖVDE: `koy` kişinin yolundaki yeri söyler, gövde oraya kendi koşar: hızlanır, yavaşlar, dönerken kavis çizer, hep gittiği yöne bakar; öbür
## koşanın, ayaktaki kişinin, oyuncunun ve kameranın yanından dolanır, kimsenin içinden geçmez. Önü kapanıp geride kalanı beklemek için sahibi
## ilerleyişini serbest(no) ile çarpar (0..1). zemin(x, z) → y verilirse yükseklik gövdenin bastığı yerden okunur; yasak(x, z) → bool: girilmez yer.

const Bekle := preload("res://scripts/veri/bekle.gd")
const KodImza := preload("res://scripts/veri/kod_imza.gd")
const Evre := preload("res://scripts/veri/evre.gd")
const Figur := preload("res://scripts/kum/birlik_figur.gd")
const GDeri := preload("res://scripts/npc/g_deri.gd")
const GDeriPisir := preload("res://scripts/npc/g_deri_pisir.gd")
const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
const MizrakHamle := preload("res://scripts/npc/mizrak_hamle.gd")

const SURUM := 1
const ADIM := 0.1                      # sn: satırların yazılma aralığı; arasını gölgelendirici bulur. UZAK[1]'den ötedekiler iki, UZAK[2]'den ötedekiler dört kat aralıkla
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
const DIK := 0.3                       # rad: "kos"ta gövdenin en çok eğimi. Bazı modellerin kendi koşu kaydı iki büklüm (biz_muhafiz2 0,6): geri doğrultulur
const SATIR := 32                      # koşu klibinin satırı (iki tam adım çifti, 1,27 sn: satır arası 40 ms)
const AILE := ["kos", "hucum", "kac", "bak", "sendele"]
# Hâller ve klipler sayıyla tutulur (300 koşanda söz karşılaştırması pahalı): KLIP'teki sıra
enum {KOS, HUCUM, KAC, COMEL, DUR, DUS, DUS2, BAK, SENDELE}
const KLIP := ["kos", "hucum", "kac", "comel", "dur", "dus", "dus2", "bak", "sendele"]
const HAL := {"kos": KOS, "hucum": HUCUM, "kac": KAC, "comel": COMEL, "dur": DUR, "dus": DUS, "dus2": DUS2}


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


## Havuzda: paket diskten okunup açılır (figür başına ~25 ms), `son` dolar
static func _oku(y: String, son: Dictionary) -> void:
	var f := FileAccess.open_compressed(y, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return
	var v: Variant = f.get_var()
	if v is Dictionary and (v as Dictionary).has("aglar"):
		son.merge(v)


## Verilen figürleri ({model, silah}) hazırlar: bellekte yoksa diskten, orada da yoksa pişirir. Kişiler ana iş parçacığında kurulur,
## ağların sadeleşmesi çekirdeklere dağılır
static func hazirla(tanimlar: Array) -> void:
	var isler: Array = []
	var okunan: Array = []      # paketler çekirdeklere dağılıp okunur
	for t0: Dictionary in tanimlar:
		var t := {"model": _guncel(t0["model"]), "silah": t0["silah"]}
		var a := _anahtar(t)
		if _figur.has(a) or okunan.any(func(o: Array) -> bool: return o[0] == a):
			continue
		var y := _dosya(a, t["model"])
		var yol := KodImza.oku_yolu(y)
		var ham := {}
		okunan.append([a, t, y, ham, WorkerThreadPool.add_task(_oku.bind(yol, ham), true, "kosu_agi_oku") if FileAccess.file_exists(yol) else -1])
	for o: Array in okunan:
		var a: String = o[0]
		var t: Dictionary = o[1]
		var y: String = o[2]
		if int(o[4]) >= 0:
			Bekle.gorev(o[4])
		if not (o[3] as Dictionary).is_empty():
			_bitir(a, t, o[3])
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
			["comel", {"tur": "poz", "sn": 3.2, "n": 17, "d": true, "p": [[0.0, Figur.COMUK], [0.45, Figur.COMUK2], [0.6, Figur.COMUK2], [1.0, Figur.COMUK]]}]]:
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
		var egik_ := 0.0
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
			var bel := (sx * sk.get_bone_global_pose(b["NeckTwist01"])).origin - (sx * sk.get_bone_global_pose(b["Waist"])).origin
			egik_ += atan2(bel.z, bel.y) / 40.0
		u["tur"] = [t0, ort, kalca, minf(DIK - egik_, 0.0)]
		if OS.has_environment("KOSU_OLC"):
			print("KOSU %s gövde eğimi %.2f" % [g.ad, egik_])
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
		var yat := float(tr["yat"]) + 0.62 * sen + float(u["tur"][3])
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


## Yatan gövdeyi yere oturtan dönüş: boyunca (yon: başın yönü) alttan bakınca kalçanın iki yanında yere değecek iki köşe aynı yüksekliğe gelir
static func _yaslan(parca, mats: Array[Transform3D], kalca: Vector3, yon: float) -> Basis:
	var ek := Vector2(sin(yon), cos(yon))
	var n: Array[Vector2] = []
	for k: int in parca.taban:
		var p := -kalca
		for j in 4:
			var w: float = parca.w[k * 4 + j]
			if w > 0.0:
				p += (mats[int(parca.b[k * 4 + j])] * (parca.v[k] as Vector3)) * w
		n.append(Vector2(ek.dot(Vector2(p.x, p.z)), p.y))
	n.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var alt: Array[Vector2] = []      # alt dış çizgi
	for q in n:
		while alt.size() >= 2 and (alt[-1] - alt[-2]).cross(q - alt[-2]) <= 0.0:
			alt.pop_back()
		alt.append(q)
	for i in alt.size() - 1:
		if alt[i].x <= 0.0 and alt[i + 1].x > 0.0:
			var e := alt[i + 1] - alt[i]
			if OS.has_environment("KOSU_OLC"):
				print("KOSU yatan eğim %.2f, değen iki yer %.2f ve %.2f m" % [atan2(e.y, e.x), alt[i].x, alt[i + 1].x])
			return Basis(Vector3(ek.y, 0.0, -ek.x), clampf(atan2(e.y, e.x), -0.6, 0.6))
	return Basis.IDENTITY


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
	# Kaydın son karesinde gövde eğik kalıyor, bacaklar havada duruyordu: gövde yere değdiği iki yere yaslanana dek yatırılır
	var yasla2 := _yaslan(parca, _matlar(parca, sk, sx, y, {"kay": 0.0}), (sx * sk.get_bone_global_pose(hip)).origin, atan2(bas.x, bas.z))
	_yonelt(sk, sx, hip, hs)
	hs = _yaslan(parca, _matlar(parca, sk, sx, y, {"kay": 0.0}), (sx * sk.get_bone_global_pose(hip)).origin, 0.25) * hs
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
				_dondur(sk, sx, hip, Basis(Quaternion.IDENTITY.slerp(yasla2.get_rotation_quaternion(), smoothstep(0.5, 0.9, f))))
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

class Klip:                            # klibin adım adım gereken sayıları (her adımda sözlükte aranmasın)
	var no := 0.0
	var tur := 0                       # 0 koşu (evre yoldan), 1 düşüş, 2 bekleme (evre saatten)
	var sn := 1.0
	var yol := 0.0                     # m: bir turda alınan yol


class Tur:                             # aynı figürü giyenler (model + silah): bir malzeme, dört ayrıntı basamağı
	var f                              # birlik_figur.gd F
	var uc := PackedVector3Array()
	var malz: Array[ShaderMaterial] = []      # [yakın, uzak, ırak]
	var rid: Array[RID] = []           # yakın iki basamağın malzemesi
	var rid_u: Array[RID] = []         # üçüncü basamağınki: arası iki kat uzun
	var rid_i: Array[RID] = []         # dördüncü basamağınki: arası dört kat uzun
	var mm: Array[MultiMesh] = []
	var dugum: Array[MultiMeshInstance3D] = []
	var uye := PackedInt32Array()
	var mesale := false
	var t := 0.0
	var ilk := true
	var dilim := 0                     # 0-3: uzaktakiler çift dilimde, ıraktakiler yalnız 0'da adım atar
	var kl: Array[Klip] = []           # KLIP sırasıyla
	var tek_tutus := false             # bu silahta hücumun ayrı duruşu yok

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
	var hal := DUR
	var basamak := 0                   # 0 yakın · 1 (26 m'den uzak) iki, 2 (60 m'den ırak) dört kat aralıkla adım atar
	var uyku := 0                      # yerinde duran: gövdesi bu kadar adım daha hesaplanmaz
	var sik := 0.0                     # sn: duvara dayandı, bu süre `sola`dan geçmeyi dener
	var sola := false
	var zor := 0.0                     # sn: köşeye sıkışan bu süre `yasak`a bakmadan yoluna döner
	var a := DUR                       # çizilen klip ve bir önceki
	var b := DUR
	var w1 := 1.0                      # a'nın payı
	var faz0 := 0.0                    # koşu evresi
	var faz1 := 0.0
	var tek0 := 0.0                    # düşüşün evresi
	var tek1 := 0.0
	var kay := 0.0                     # döngülerin saat kayması
	var huy := 0.0                     # 0..1: kimi dik, kimi yatık koşar; kimi erken atılır
	var egik := 0.0
	var hiz := 0.0
	var sus := 0.0                     # sıradaki oyun (arkaya bakış, tökezleme) kaç sn sonra
	var oyun := -1
	var oyun_sn := 0.0
	var u0 := Vector3.ZERO             # meşalenin ucu: önceki adımda ve bu adımda
	var u1 := Vector3.ZERO
	var u_taze := true
	var sonen := 0.0                   # yere düşen meşale: 0 yanıyor, 1 söndü
	var h := Vector3.ZERO              # sahibinin istediği yer (yolundaki nokta), bir önceki adımdaki, ve dururken bakacağı yön
	var h0 := Vector3.ZERO
	var hd := 0.0
	var ek := 0.0                      # zeminin üstüne eklenen (sıçrayış; toprağın ardından çıkış)
	var ist := KOS                     # sahibinin istediği hâl: yerine varmadan çömelmez
	var v := 0.0                       # gövdenin hızı
	var ort := Vector2.ZERO            # m/sn: son yarım saniyede gerçekten aldığı yol
	var ger := 0.0                     # m: istenen yerin ne kadar gerisinde
	var takili := 0


## Bir kişi ekler, numarasını döndürür. tarif: Crowd'unki (side O/B/C, hat, coat, arm, tip) ya da "model"; "silah" doğrudan da verilir;
## "ton" (0-5): giysinin tonu (aynı modeli giyen iki kişi birbirinin kopyası durmasın)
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
	k.renk = Esleme.TONLAR[int(tarif["ton"]) % Esleme.TONLAR.size()] if tarif.has("ton") else Esleme.TONLAR[Esleme.ton(hash((tarif.get("coat", Color.WHITE) as Color).to_html()))]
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
		tr.tek_tutus = tr.f.klip["hucum"] == tr.f.klip["kos"]
		for ad: String in KLIP:
			var q := Klip.new()
			q.no = float(tr.f.klip_no[ad])
			q.tur = 1 if ad.begins_with("dus") else 0 if ad in AILE else 2
			q.sn = float(tr.f.klip[ad][3])
			q.yol = float(tr.f.klip[ad][4])
			tr.kl.append(q)
		for u in 3:
			var ml := _malz(tr.f.malz)
			tr.malz.append(ml)
			var rl := tr.rid if u == 0 else tr.rid_u if u == 1 else tr.rid_i
			rl.append(ml.get_rid())
			if tr.f.malz.next_pass is ShaderMaterial:
				ml.next_pass = _malz(tr.f.malz.next_pass)
				rl.append(ml.next_pass.get_rid())
		for l in 4:
			var m := MultiMesh.new()
			m.transform_format = MultiMesh.TRANSFORM_3D
			m.use_colors = true
			m.use_custom_data = true
			m.mesh = tr.f.aglar[l]
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = m
			mi.material_override = tr.malz[maxi(l - 1, 0)]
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
	for tr: Tur in _tur:
		for m in tr.mm:
			if m.instance_count != tr.uye.size():
				m.instance_count = tr.uye.size()
				tr.ilk = true
	for i in _tur.size():
		(_tur[i] as Tur).mesale = _tanim[i]["silah"] == "mesale"
	if alev > 0.0:
		_alev_kur()
	_komsu_kur()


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
## ek: zeminin üstüne eklenen (zemin verilmişse yer_.y okunmaz)
func koy(no: int, yer_: Vector3, yon: float, hal := "kos", egim := 0.0, ek := 0.0) -> void:
	var k: K = _kisi[no]
	var h: int = HAL[hal]
	if k.taze:
		k.y1 = yer_
		if zemin.is_valid():
			k.y1.y = float(zemin.call(yer_.x, yer_.z)) + ek
		k.y0 = k.y1
		k.d1 = yon
		k.d0 = yon
		k.taze = false
		k.h0 = yer_
		if h == DUS or h == DUS2:
			k.tek1 = 1.0
	elif k.hal == DUS or k.hal == DUS2:
		# Yatan düştüğü yerde kalır (yolundaki yer gövdenin yeri değil; dışarıdan vurulanın sahibi daha bilmeyip koşturuyor da olabilir)
		k.y1.y += (ek - k.ek) if zemin.is_valid() else (yer_.y - k.h.y) if h == DUS or h == DUS2 else 0.0
		if h == DUS or h == DUS2:
			k.e1 = egim
	else:
		k.e1 = egim
	if k.uyku > 0 and (h != k.ist or yer_ != k.h or yon != k.hd or ek != k.ek):
		k.uyku = 0
	k.h = yer_
	k.hd = yon
	k.ek = ek
	k.ist = h


## Uzak bir yerde yeniden başlar (ölen yerine arkadan gelen): araya çizim girmez
func isinla(no: int, yer_: Vector3, yon: float, ek := 0.0, hiz_ := 2.5) -> void:
	var k: K = _kisi[no]
	k.y0 = yer_
	k.y1 = yer_
	k.d0 = yon
	k.d1 = yon
	k.e0 = 0.0
	k.e1 = 0.0
	k.hal = KOS
	k.a = KOS
	k.b = KOS
	k.w1 = 1.0
	k.taze = false
	k.u_taze = true
	if zemin.is_valid():
		k.y1.y = float(zemin.call(yer_.x, yer_.z)) + ek
		k.y0.y = k.y1.y
	k.h = yer_
	k.h0 = yer_
	k.hd = yon
	k.ek = ek
	k.ist = KOS
	k.v = hiz_
	k.ort = Vector2(sin(yon), cos(yon)) * hiz_
	k.ger = 0.0
	if _pr.size() > no:
		_pr[no] = KISI_R
		_px[no] = yer_.x
		_pz[no] = yer_.z
		_pt[no] = _an
		_hucreye(no, yer_.x, yer_.z)


## Vuruldu: düşer, yerde kalır (isinla ile yeniden koşar). geri: olduğu yere yığılır (göğsünden); yoksa hızıyla öne savrulur
func vur(no: int, geri := false) -> void:
	var k: K = _kisi[no]
	if k.hal == DUS or k.hal == DUS2:
		return
	k.hal = DUS2 if geri else DUS
	k.tek0 = 0.0
	k.tek1 = 0.0
	k.oyun = -1
	k.v = 0.0
	if _pr.size() > no:      # yatanın üstünden atlanır, çevresinden dolanılır ama itmez
		_pr[no] = YATAN_R
		_vx[no] = 0.0
		_vz[no] = 0.0


func yatti(no: int) -> bool:
	return (_kisi[no] as K).tek1 >= 1.0 and dususuyor(no)


func dususuyor(no: int) -> bool:
	var h := (_kisi[no] as K).hal
	return h == DUS or h == DUS2


## Sahibi kişinin ilerleyişini bununla çarpar: önü kapanıp yolunun gerisinde kalan beklenir (1 serbest, 0 dur)
func serbest(no: int) -> float:
	return 1.0 - clampf(((_kisi[no] as K).ger - 1.4) / 2.2, 0.0, 1.0)


## Ekranda şu an çizilen yer
func yer(no: int) -> Vector3:
	var k: K = _kisi[no]
	return k.y0.lerp(k.y1, _ara(k))


## Gövdenin şu an baktığı yön (dünya, rad)
func yonu(no: int) -> float:
	return (_kisi[no] as K).d1


func _ara(k: K) -> float:
	var tr: Tur = _tur[k.tur]
	return clampf(tr.t / ADIM if k.basamak == 0 else (tr.dilim % 2 + tr.t / ADIM) * 0.5 if k.basamak == 1 else (tr.dilim + tr.t / ADIM) * 0.25, 0.0, 1.0)


## Meşalenin ucu (dünya), ekranda şu an çizildiği yerde
func uc(no: int) -> Vector3:
	var k: K = _kisi[no]
	return k.u0.lerp(k.u1, _ara(k))


## Bu adımın sonunda ucun yeri (alev arada düz gider: kişi başına saniyede on hesap)
func _uc_hesap(k: K, tr: Tur, fa: float, fb: float) -> Vector3:
	var p := _uc_klip(tr, k.a, fa)
	if k.w1 < 0.99:
		p = _uc_klip(tr, k.b, fb).lerp(p, k.w1)
	p = Basis(Vector3.RIGHT, k.e1 + (k.egik if tr.kl[k.a].tur == 0 else 0.0)) * p * (0.95 + k.boy * 0.1)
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
		var dusen := k.hal == DUS or k.hal == DUS2
		if dusen or k.sonen > 0.0:
			k.sonen = move_toward(k.sonen, 1.0 if dusen else 0.0, delta / (4.5 if dusen else 0.2))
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


func _uc_klip(tr: Tur, no: int, faz: float) -> Vector3:
	var q: Array = tr.f.klip[KLIP[no]]
	var s := (fposmod(faz, 1.0) if q[2] else clampf(faz, 0.0, 1.0)) * float(int(q[1]) - 1)
	var i := int(s)
	return tr.uc[int(q[0]) + i].lerp(tr.uc[int(q[0]) + mini(i + 1, int(q[1]) - 1)], s - i)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or (_isle >= 0 and Engine.get_process_frames() - _isle > 1):
		block_pts.clear()
		return
	var kam := get_viewport().get_camera_3d()
	var kp := kam.global_position if kam != null else Vector3.ZERO
	_cevre(delta, kam, kp)
	for tr: Tur in _tur:
		if tr.f == null:
			continue
		tr.t += delta
		if tr.t >= ADIM or tr.ilk:
			var n := 1 if tr.ilk else int(tr.t / ADIM)
			tr.t = fmod(tr.t, ADIM)      # ilk adımda da kendi kaydırması kalır: figürlerin adımı aynı kareye düşmesin
			_an = _saat + delta - tr.t
			_adim_at(tr, n, kp)
			tr.ilk = false
		for r in tr.rid:
			RenderingServer.material_set_param(r, "b_ara", tr.t / ADIM)
		for r in tr.rid_u:
			RenderingServer.material_set_param(r, "b_ara", (tr.dilim % 2 + tr.t / ADIM) * 0.5)
		for r in tr.rid_i:
			RenderingServer.material_set_param(r, "b_ara", (tr.dilim + tr.t / ADIM) * 0.25)
	_saat += delta
	_alevler(delta)


## n adım (0,1 sn) geçti. Yakındakiler her adımda, 26 m'den uzaktakiler iki, 60 m'den ıraktakiler dört adımda bir ilerler: o uzaklıkta fark
## görülmez (arayı ekran kartı düz çizer), işlemci işi azalır. Kişi basamak değiştirirken iki saat aynı anda sıfırda olmalı (yoksa yarım adım sıçrardı)
func _adim_at(tr: Tur, n: int, kp: Vector3) -> void:
	var son := tr.dilim + n
	var ug := 1 if tr.ilk else son / 2 - tr.dilim / 2
	var ig := 1 if tr.ilk else son / 4
	tr.dilim = 0 if tr.ilk else son % 4
	var dt := minf(n, 4) * ADIM
	var dtu := minf(ug, 2) * 2.0 * ADIM
	var dti := 4.0 * ADIM
	var var_ := adimla.is_valid()
	var u2: float = UZAK[1] * UZAK[1]
	var u3: float = UZAK[2] * UZAK[2]
	var u1: float = UZAK[0] * UZAK[0]
	var yaz: Array[int] = [0, 0, 0, 0]
	var alt: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
	var ust: Array[Vector3] = [-Vector3.INF, -Vector3.INF, -Vector3.INF, -Vector3.INF]
	for no in tr.uye:
		var k: K = _kisi[no]
		if tr.dilim == 0 or (tr.dilim == 2 and k.basamak < 2):
			var uk := kp.distance_squared_to(k.y1)
			k.basamak = 0 if uk <= u2 else 1 if uk <= u3 or tr.dilim == 2 else 2
		if k.basamak > 0 and (ug if k.basamak == 1 else ig) == 0:
			continue
		var d := dt if k.basamak == 0 else dtu if k.basamak == 1 else dti
		k.y0 = k.y1      # bu adımda yeri verilmeyen durur
		k.d0 = k.d1
		k.e0 = k.e1
		if var_:      # gizli olan da sorulur: ne zaman yeniden çıkacağına sahibi karar verir
			adimla.call(no, d)
		if k.taze:
			continue
		if k.gizli:
			k.u_taze = true
			if _hc[no] >= 0:
				_hucreden(no)
			continue
		if k.uyku > 0:      # yerinde duran: dibine gelen ondan sakınır, kendisi üç adımda bir bakar
			k.uyku -= 1
		elif k.hal != DUS and k.hal != DUS2:
			_govde(k, no, d)
		var y1 := k.y1
		var l := k.basamak + 1 if k.basamak > 0 or kp.distance_squared_to(y1) > u1 else 0
		var i := yaz[l]
		yaz[l] = i + 1
		_kisi_adimi(k, tr, d, tr.mm[l], i)
		alt[l] = alt[l].min(y1)
		ust[l] = ust[l].max(y1)
	if ig > 0:
		var a0 := alt[0].min(alt[1]).min(alt[2]).min(alt[3])
		if a0.x < INF:
			var a1 := ust[0].max(ust[1]).max(ust[2]).max(ust[3])
			_alan_alt = _alan_alt.min(a0 - Vector3(4, 0, 4)) if _alan_say > 0 else a0 - Vector3(4, 0, 4)
			_alan_ust = _alan_ust.max(a1 + Vector3(4, 0, 4)) if _alan_say > 0 else a1 + Vector3(4, 0, 4)
			_alan_say = (_alan_say + 1) % 64
	for l in 4:
		if (l == 2 and ug == 0) or (l == 3 and ig == 0):
			continue
		var c := yaz[l]
		tr.dugum[l].visible = c > 0
		if c > 0:
			tr.mm[l].visible_instance_count = c
			tr.mm[l].custom_aabb = AABB(alt[l] - Vector3(4.0, 1.5, 4.0), ust[l] - alt[l] + Vector3(8.0, 5.5, 8.0))


# ------------------------------------------------------------------ gövde: kimse kimsenin içinden geçmez

const KISI_R := 0.33                   # m: bir kişinin yarıçapı (iki koşan en az iki katı kadar aralı)
const YATAN_R := 0.12
const OYUNCU_R := 0.55                 # oyuncunun (ve kameranın) önünde daha geniş yer bırakılır: yüzü kameraya girmesin
const HUCRE := 2.5                     # m: komşu ızgarası
const ONGORU := 1.25                   # sn: bu kadar sonra çarpışacağını görüp yana açılır
const IVME := 9.0
const FREN := 14.0
const EN_KISI := 320                   # yakındaki kişilerden en çok bu kadarı tutulur

var zemin: Callable                    # func(x, z) -> float (dünya)
var yasak: Callable                    # func(x, z) -> bool: gövde buraya girmez
var block_pts := PackedVector3Array()  # oyuncunun dibindeki koşanlar (Player: kişi gibi yumuşakça itilir, içlerinden yürünmez)
# Sıra: önce koşanlar (_kisi sırasıyla), sonra oyuncu, kamera ve çevredeki kişiler (_n'den sonrası)
var _n := 0
var _px := PackedFloat32Array()
var _py := PackedFloat32Array()
var _pz := PackedFloat32Array()
var _vx := PackedFloat32Array()
var _vz := PackedFloat32Array()
var _pr := PackedFloat32Array()
var _pt := PackedFloat32Array()        # o yerde olacağı an: figürler ayrı karelerde adım atar, komşunun yeri aynı ana çekilir
var _yk := PackedInt32Array()          # o adımda dibindekiler
var _an := 0.0                         # bu adımın başladığı an
var _hc := PackedInt32Array()          # bulunduğu hücre (-1: ızgarada değil)
var _hucreler := {}                    # hücre → Array[int]
var _alan_alt := Vector3.INF           # koşanların şu an kapladığı alan (yalnız oradaki kişiler tutulur)
var _alan_ust := -Vector3.INF
var _alan_say := 0
var _tara: Array = []                  # çevredeki kişiler: sırası gelen
var _tara_i := 0
var _tara_t := 0.0
var _gorulen := {}                     # bu turda alanda görülenler
var _yuruyen := {}                     # yer değiştiren kişinin kimliği
var _yuru_t := 0.0
var _kisi_yeri := {}                   # kişinin kimliği → sırası
var _bos_yer := PackedInt32Array()
var _oyuncu: Node3D


func _komsu_kur() -> void:
	_n = _kisi.size()
	_hucreler.clear()
	_kisi_yeri.clear()
	_bos_yer.clear()
	var t := _n + 2 + EN_KISI
	_px.resize(t)
	_py.resize(t)
	_pz.resize(t)
	_vx.resize(t)
	_vz.resize(t)
	_pr.resize(t)
	_pt.resize(t)
	_hc.resize(t)
	_hc.fill(-1)
	_pr.fill(KISI_R)
	_pr[_n] = OYUNCU_R
	_pr[_n + 1] = OYUNCU_R
	for i in range(t - 1, _n + 1, -1):
		_bos_yer.append(i)
	_tara.clear()
	_tara_i = 0
	add_to_group("crowd_block")
	add_to_group("kosu_agi")


func _hucreye(no: int, x: float, z: float) -> void:
	var c := (int(floorf(x / HUCRE)) + 4096) * 8192 + int(floorf(z / HUCRE)) + 4096
	var e := _hc[no]
	if c == e:
		return
	if e >= 0:
		(_hucreler[e] as Array).erase(no)
	if _hucreler.has(c):
		(_hucreler[c] as Array).append(no)
	else:
		_hucreler[c] = [no]
	_hc[no] = c


func _hucreden(no: int) -> void:
	if _hc[no] >= 0:
		(_hucreler[_hc[no]] as Array).erase(no)
		_hc[no] = -1


## Oyuncu ve kamera her karede, çevredeki kişiler ~0,7 sn'de bir (her karede birkaçı) yerleştirilir
func _cevre(delta: float, kam: Camera3D, kp: Vector3) -> void:
	if not is_instance_valid(_oyuncu):
		_oyuncu = get_tree().get_first_node_in_group("player") as Node3D
	block_pts.clear()
	var op := Vector3.INF
	if _oyuncu != null and _oyuncu.is_inside_tree():
		op = _oyuncu.global_position
		var ov: Variant = _oyuncu.get("velocity")
		_engel_yaz(_n, op, ov if ov is Vector3 else Vector3.ZERO)
		for j in _yakindaki(op.x, op.z, 1.0):
			if j < _n and _pr[j] > YATAN_R:
				block_pts.append(yer(j))
	if kam != null and kp.distance_squared_to(op + Vector3(0, 1.6, 0)) > 1.0:      # konuşma, film kamerası
		_engel_yaz(_n + 1, kp - Vector3(0, 1.6, 0), Vector3.ZERO)
	else:
		_hucreden(_n + 1)
	# Yürüyenler sık izlenir: koşan, karşısına çıkanın o anki yerinden ve hızından sakınır
	_yuru_t += delta
	if _yuru_t > 0.066:
		_yuru_t = 0.0
		for id: int in _yuruyen.keys():
			var no: int = _kisi_yeri.get(id, -1)
			var o := instance_from_id(id) as Node3D
			if o == null or no < 0 or not o.is_inside_tree():
				_yuruyen.erase(id)
				continue
			var g := o.global_position
			var gt := maxf(_saat - _pt[no], 0.02)
			var hz := Vector3(g.x - _px[no], 0.0, g.z - _pz[no]) / gt
			_engel_yaz(no, g, hz.lerp(Vector3(_vx[no], 0.0, _vz[no]), 0.4))
			if absf(_vx[no]) + absf(_vz[no]) < 0.05:
				_yuruyen.erase(id)
	_tara_t -= delta
	if _tara_i >= _tara.size():
		if _tara_t > 0.0:
			return
		_tara_t = 0.4
		if _gorulen.size() < _kisi_yeri.size():      # silinenlerin yeri boşalır
			for id: int in _kisi_yeri.keys():
				if not _gorulen.has(id):
					_birak(_kisi_yeri[id])
					_kisi_yeri.erase(id)
		_gorulen.clear()
		_tara = get_tree().get_nodes_in_group("persons")
		_tara.append_array(get_tree().get_nodes_in_group("soldiers"))
		_tara_i = 0
	var son := mini(_tara_i + maxi(8, ceili(_tara.size() * delta / 0.7)), _tara.size())
	while _tara_i < son:
		var o: Variant = _tara[_tara_i]
		_tara_i += 1
		if not is_instance_valid(o):
			continue
		var n := o as Node3D
		var no: int = _kisi_yeri.get(n.get_instance_id(), -1)
		var g := n.global_position if n.is_inside_tree() else Vector3.INF
		if g.x < _alan_alt.x or g.x > _alan_ust.x or g.z < _alan_alt.z or g.z > _alan_ust.z or not n.is_visible_in_tree():
			if no >= 0:      # yeri başkasına kalır
				_kisi_yeri.erase(n.get_instance_id())
				_birak(no)
			continue
		if no < 0:
			if _bos_yer.is_empty():
				continue
			no = _bos_yer[-1]
			_bos_yer.remove_at(_bos_yer.size() - 1)
			_kisi_yeri[n.get_instance_id()] = no
			_px[no] = g.x
			_pz[no] = g.z
			_pt[no] = _saat
		_gorulen[n.get_instance_id()] = true
		if absf(g.x - _px[no]) + absf(g.z - _pz[no]) > 0.12:
			_yuruyen[n.get_instance_id()] = true
		if not _yuruyen.has(n.get_instance_id()):
			_engel_yaz(no, g, Vector3.ZERO)


func _birak(no: int) -> void:
	_hucreden(no)
	_bos_yer.append(no)


func _engel_yaz(no: int, p: Vector3, v: Vector3) -> void:
	_px[no] = p.x
	_py[no] = p.y
	_pz[no] = p.z
	_pt[no] = _saat
	_vx[no] = clampf(v.x, -5.0, 5.0)
	_vz[no] = clampf(v.z, -5.0, 5.0)
	_hucreye(no, p.x, p.z)


## Bir yerin r çevresindekiler (sıra numaraları)
func _yakindaki(x: float, z: float, r: float) -> PackedInt32Array:
	var l := PackedInt32Array()
	for cx in range(int(floorf((x - r) / HUCRE)), int(floorf((x + r) / HUCRE)) + 1):
		for cz in range(int(floorf((z - r) / HUCRE)), int(floorf((z + r) / HUCRE)) + 1):
			for j: int in _hucreler.get((cx + 4096) * 8192 + cz + 4096, []):
				if absf(_px[j] - x) < r and absf(_pz[j] - z) < r:
					l.append(j)
	return l


## Kendi yolunda yürüyen canlı kişi (BattleExtras) koşanların içinden geçmesin: p'nin r çevresindeki koşanlardan uzağa itiş, Unclip.push ölçüsüyle
static func itis(agac: SceneTree, p: Vector3, r: float) -> Vector3:
	var out := Vector3.ZERO
	for a in agac.get_nodes_in_group("kosu_agi"):
		if not a.is_visible_in_tree():
			continue
		for j: int in a._yakindaki(p.x, p.z, r + 0.6):
			if j >= a._n or a._pr[j] <= YATAN_R:
				continue
			var ta: float = a._saat - a._pt[j]
			var d := Vector3(p.x - a._px[j] - a._vx[j] * ta, 0.0, p.z - a._pz[j] - a._vz[j] * ta)
			var l := d.length()
			if l < r and l > 0.02 and absf(a.yer(j).y - p.y) < 1.3:
				out += d / l * (r - l) / r
	return out


## Gövdenin bir adımı: istenen yere koşar, önündekinin yanından dolanır. Yalnız baktığı yöne ilerler; dönecekse yavaşlar, kavis çizer
func _govde(k: K, no: int, dt: float) -> void:
	var p := k.y1
	var h := k.h
	var ex := h.x - p.x
	var ez := h.z - p.z
	var e := sqrt(ex * ex + ez * ez)
	if e > 16.0:      # sahibi haber vermeden uzağa koydu
		isinla(no, h, k.hd, k.ek)
		return
	var gx := (h.x - k.h0.x) / dt
	var gz := (h.z - k.h0.z) / dt
	var hv := sqrt(gx * gx + gz * gz)
	k.h0 = h
	k.ger = e
	var bekler := hv < 0.3 and e < (1.1 if k.v < 0.4 else 0.25)      # yerinde: itilse de geri yürümez
	if bekler:
		gx = 0.0
		gz = 0.0
	else:
		gx += ex * 1.8
		gz += ez * 1.8
	var fx := sin(k.d1)
	var fz := cos(k.d1)
	var v := k.v
	var vx := fx * v
	var vz := fz * v
	var ax := 0.0      # yana açılma (m/sn)
	var az := 0.0
	var sinir := 99.0  # önündekinin hızı
	var r0 := KISI_R
	var yakin_ := v * dt
	_yk.clear()
	# Baktığı yer: önünde hızının yettiği kadar (karşıdan gelenle 9 m/sn'yle kapanır), yanlarında bir adım
	var il := 0.0 if bekler else 0.8 + v * (0.35 if k.basamak == 2 else 1.2)      # 60 m'den ötedekinin erken kavis çizdiği görülmez
	var yx := absf(fx) * (il * 0.5 + 0.8) + absf(fz) * 1.2
	var yz := absf(fz) * (il * 0.5 + 0.8) + absf(fx) * 1.2
	var bx := p.x + fx * il * 0.5
	var bz := p.z + fz * il * 0.5
	var c0 := int(floorf((bx - yx) / HUCRE)) + 4096
	var c1 := int(floorf((bx + yx) / HUCRE)) + 4096
	var e0 := int(floorf((bz - yz) / HUCRE)) + 4096
	var e1 := int(floorf((bz + yz) / HUCRE)) + 4096
	var gx2 := yx + 0.9      # önce ucuz bakış: komşunun yazılı yeri en çok bir adım eski
	var gz2 := yz + 0.9
	var dibi := 1.0 + yakin_
	for cx in range(c0, c1 + 1):
		for cz in range(e0, e1 + 1):
			var l: Variant = _hucreler.get(cx * 8192 + cz)
			if l == null:
				continue
			for j: int in l:
				if absf(_px[j] - bx) > gx2 or absf(_pz[j] - bz) > gz2 or j == no:
					continue
				var ta := _an - _pt[j]
				var dx := _px[j] + _vx[j] * ta - p.x
				var dz := _pz[j] + _vz[j] * ta - p.z
				if absf(p.x + dx - bx) > yx or absf(p.z + dz - bz) > yz or (j >= _n and absf(_py[j] - p.y) > 1.3):
					continue
				var r := r0 + _pr[j]
				if absf(dx) < dibi and absf(dz) < dibi:
					_yk.append(j)
				if bekler:
					continue
				var on := dx * fx + dz * fz
				var oyn := j == _n or j == _n + 1      # oyuncu, kamera: uzaktan kavis çizer, önünde durup yüzüne bakmaz
				if on > 0.0 and on < (1.5 if not oyn else 1.0) and absf(dz * fx - dx * fz) < r * (0.9 if not oyn else 0.5):
					var sj := maxf(_vx[j] * fx + _vz[j] * fz, 0.0) + maxf(on - r, 0.0) * 3.5
					sinir = minf(sinir, sj)
					if sj < 1.6:      # önü kapalı: durup itişmez, boş yandan geçer (tam karşısındaysa sağından)
						var y0 := dz * fx - dx * fz
						var sola := y0 > (0.25 if j < _n else 0.0)
						if k.sik > 0.0:      # az önce o yanda duvara dayandı: öbür yandan dener
							sola = k.sola
						k.sola = sola
						var yn := (1.6 - sj) * (2.0 if sola else -2.0)
						ax += fz * yn
						az -= fx * yn
				var wx := vx - _vx[j]
				var wz := vz - _vz[j]
				var w2 := wx * wx + wz * wz
				if w2 < 0.15:
					continue
				var t := (dx * wx + dz * wz) / w2
				if t <= 0.0 or t > (ONGORU if not oyn else 1.6):
					continue
				var qx := dx - wx * t
				var qz := dz - wz * t
				var g := r + (0.22 if not oyn else 0.55)
				var q2 := qx * qx + qz * qz
				if q2 >= g * g:
					continue
				var yan := qz * fx - qx * fz      # + sağımda kalacak: sola açılırım
				if absf(yan) < 0.06:
					yan = -1.0 if j < _n else k.huy - 0.5      # tam karşıdan gelen: herkes kendi sağına
				var gu := (g - sqrt(q2)) / g * ((1.35 if not oyn else 2.2) - t) * (3.6 if yan > 0.0 else -3.6)
				ax += fz * gu
				az -= fx * gu
	if not bekler:
		var au := sqrt(ax * ax + az * az)
		if au > 3.4:
			ax *= 3.4 / au
			az *= 3.4 / au
		# Geride kalanın çekişi yana açılmayı bastırmasın: önü kapalıyken yolundan çok boşluğa bakar
		var gu := sqrt(gx * gx + gz * gz)
		var ge := minf(maxf(hv * 1.3, 1.6) + 0.5, maxf(sinir, 0.4) * 1.5)
		if gu > ge:
			gx *= ge / gu
			gz *= ge / gu
		gx += ax
		gz += az
	var hd := minf(sqrt(gx * gx + gz * gz), maxf(hv * 1.3, 1.6) + 0.5)
	if hd > 0.3:
		var fark := wrapf(atan2(gx, gz) - k.d1, -PI, PI)
		var af := absf(fark)
		hd = minf(hd * clampf(1.2 - af * 0.8, 0.0, 1.0), maxf(sinir, 0.5))
		v = move_toward(v, hd, (IVME if hd > v else FREN) * dt)
		var tr := lerpf(10.0, 5.0, minf(v / 4.5, 1.0)) * dt
		k.d1 += clampf(fark, -tr, tr)
	else:
		v = move_toward(v, 0.0, FREN * dt)
		if v < 0.5:
			var fark := wrapf(k.hd - k.d1, -PI, PI)
			k.d1 += clampf(fark, -4.5 * dt, 4.5 * dt)
	k.v = v
	var x := p.x + sin(k.d1) * v * dt
	var z := p.z + cos(k.d1) * v * dt
	if not _yk.is_empty():
		# Adımın sonunda kimsenin içinde kalmaz: yürüyen çekilir, duran yerinde kalır
		var x0 := x
		var z0 := z
		for tur in 2:
			var oynadi := false
			for j in _yk:
				var ta := _an + dt - _pt[j]
				var ux := x - _px[j] - _vx[j] * ta
				var uz := z - _pz[j] - _vz[j] * ta
				var r := KISI_R + _pr[j]
				var u2 := ux * ux + uz * uz
				if u2 >= r * r:
					continue
				var pay := 1.0
				if bekler and j < _n:
					pay = 0.55 if absf(_vx[j]) + absf(_vz[j]) < 0.3 else 0.15
				var dd := sqrt(u2)
				if dd < 0.02:
					ux = 0.02 if no > j else -0.02
					dd = 0.02
				var it := (r - dd) * pay / dd
				x += ux * it
				z += uz * it
				oynadi = true
			if not oynadi:
				break
		var ix := x - x0
		var iz := z - z0
		var iu := sqrt(ix * ix + iz * iz)
		if iu > 4.0 * dt:
			x = x0 + ix * 4.0 * dt / iu
			z = z0 + iz * 4.0 * dt / iu
	k.sik -= dt
	k.zor -= dt
	if k.zor <= 0.0 and yasak.is_valid() and yasak.call(x, z):
		k.takili += 1
		if k.sik <= 0.0:
			k.sola = not k.sola
			k.sik = 1.2
		if k.takili > 4:      # sıkıştı: kendi yoluna (açık olduğu bilinir) döner, köşeyi keserek
			k.zor = 1.2
			k.takili = 0
		elif not yasak.call(x, p.z):      # engelin boyunca kayar
			z = p.z
		elif not yasak.call(p.x, z):
			x = p.x
		else:
			x = p.x
			z = p.z
			k.v = v * 0.5
	else:
		k.takili = 0
	if zemin.is_valid():
		p.y = float(zemin.call(x, z)) + k.ek
	else:
		p.y = h.y if e < 0.3 else p.y + (h.y - p.y) * clampf(v * dt / e, 0.0, 1.0)
	p.x = x
	p.z = z
	k.y1 = p
	_px[no] = x
	_pz[no] = z
	_pt[no] = _an + dt
	_vx[no] = sin(k.d1) * v
	_vz[no] = cos(k.d1) * v
	_hucreye(no, x, z)
	if bekler and v < 0.05 and absf(wrapf(k.hd - k.d1, -PI, PI)) < 0.02:
		k.uyku = 3
	# Yerine varmadan çömelmez, durmaz
	k.hal = k.ist if k.ist <= KAC or v < 0.6 else KAC if k.hal == KAC else KOS


## Kişinin bir adımı: hangi klip, hangi evrede, ne kadar karışık; satırı m'nin i. sırasına yazılır
func _kisi_adimi(k: K, tr: Tur, dt: float, m: MultiMesh, i: int) -> void:
	var y0 := k.y0
	var y1 := k.y1
	var d := Vector2(y1.x - y0.x, y1.z - y0.z).length()
	var hiz := lerpf(k.hiz, d / dt, 0.5)
	k.hiz = hiz
	k.ort = k.ort.lerp(Vector2(y1.x - y0.x, y1.z - y0.z) / dt, minf(dt / 0.35, 1.0))
	var hal := k.hal
	var a := k.a
	var b := k.b
	var hedef := hal
	var alt := b
	var pay := 1.0
	if hal <= KAC:
		# Önü kapanan itişirken yarım adım gidip gelir: yol almıyorsa koşmaz, hazır bekler (kıpırtı koşu sayılıyor, yerinde koşuyordu)
		if d < 0.35 * dt or (k.v < 1.2 and k.ort.length() < (0.55 if k.a == DUR else 0.35)):
			hedef = COMEL if hal == KAC and k.huy > 0.6 else DUR
		else:
			k.sus -= dt
			if k.oyun >= 0:
				k.oyun_sn -= dt
				if k.oyun_sn <= 0.0:
					k.oyun = -1
					k.sus = _rng.randf_range(2.0, 7.0) if hal == KAC else _rng.randf_range(7.0, 22.0)
			elif k.sus <= 0.0:
				if hal == KAC and _rng.randf() < 0.65:
					k.oyun = BAK
					k.oyun_sn = _rng.randf_range(0.7, 1.5)
				elif fposmod(k.faz1, 1.0) < 0.12:      # tökezleme klibi turun başında başlar, sonunda koşuya döner
					k.oyun = SENDELE
					k.oyun_sn = tr.kl[SENDELE].yol / maxf(hiz, 1.5) * 0.9
			if k.oyun >= 0:
				hedef = k.oyun
			elif hal != KAC:
				# Hızlanan öne yatar, silahını uzatır; kimi daha erken atılır
				var is_ := clampf((hiz - 3.1) / 1.3 + (k.huy - 0.5) * 0.7, 0.0, 1.0)
				if hal == HUCUM:
					is_ = maxf(is_, 0.8 + 0.2 * k.huy)
				if is_ >= 0.5:
					hedef = HUCUM
					alt = KOS
					pay = is_
				else:
					hedef = KOS
					alt = HUCUM
					pay = 1.0 - is_
				if tr.tek_tutus:
					pay = 1.0
	var w0 := k.w1
	var w1 := w0
	var gec := dt / GEC
	if hedef == a:
		if w1 >= 0.999 and b != alt and pay < 1.0:
			b = alt
		w1 = move_toward(w1, pay if b == alt else 1.0, gec)
	elif hedef == b and w1 < 0.55:
		b = a
		a = hedef
		w0 = 1.0 - w0
		w1 = move_toward(w0, pay if b == alt else 1.0, gec)
	elif w1 >= 0.97:
		b = a
		a = hedef
		w0 = 0.0
		w1 = minf(gec, 1.0)
	elif w1 <= 0.03:
		a = hedef
		w0 = 0.0
		w1 = minf(gec, 1.0)
	elif hedef == b:
		w1 = move_toward(w1, 0.0, gec * 1.4)
	else:
		w1 = move_toward(w1, 1.0 if w1 >= 0.5 else 0.0, gec * 1.8)
	k.a = a
	k.b = b
	k.w1 = w1
	var ka: Klip = tr.kl[a]
	var kb: Klip = tr.kl[b]
	# Evre alınan yoldan: ayak yerde durur
	var f0 := fposmod(k.faz1, 1.0)
	var ya := ka.yol
	var yb := kb.yol
	var yol := lerpf(yb if yb > 0.0 else ya, ya if ya > 0.0 else yb, w1)
	var f1 := f0 + (d / (yol * (0.95 + k.boy * 0.1)) if yol > 0.0 else 0.0)
	k.faz1 = f1
	var a0 := f0
	var a1 := f1
	var b0 := f0
	var b1 := f1
	if hal == DUS or hal == DUS2:
		k.tek0 = k.tek1
		k.tek1 = minf(k.tek1 + dt / tr.kl[hal].sn, 1.0)
	if ka.tur == 1:
		a0 = k.tek0
		a1 = k.tek1
	elif ka.tur == 2:
		a0 = fposmod((_saat + k.kay) / ka.sn, 1.0)
		a1 = a0 + dt / ka.sn
	if kb.tur == 1:
		b0 = k.tek0
		b1 = k.tek1
	elif kb.tur == 2:
		b0 = fposmod((_saat + k.kay) / kb.sn, 1.0)
		b1 = b0 + dt / kb.sn
	if tr.mesale:
		k.u0 = k.u1
		k.u1 = _uc_hesap(k, tr, a1, b1)
		if k.u_taze:
			k.u0 = k.u1
			k.u_taze = false
	# Satır: yer, yön + eğim, klip numaraları, evreler, ton, karışım (gölgelendirici sütunları böyle okur: birlik_figur.gd)
	var eg := k.egik if ka.tur == 0 else 0.0
	var d1 := wrapf(k.d1, -PI, PI)
	m.set_instance_transform(i, Transform3D(Vector3(y0.x, y0.y, ka.no), Vector3(y1.x, y1.y, a0),
		Vector3(y0.z, d1 - (k.d1 - k.d0) + 16.0 * roundf((k.e0 + eg) * 50.0), a1), Vector3(y1.z, d1 + 16.0 * roundf((k.e1 + eg) * 50.0), kb.no + k.boy)))
	m.set_instance_color(i, k.renk)
	m.set_instance_custom_data(i, Color(b0, b1, w0, w1))
