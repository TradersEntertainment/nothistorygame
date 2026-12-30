class_name HayvanModel
extends Node3D
## G30: hayvanların gerçek (Tripo, iskeletli) modeli. Ortak katman: tür → model, gerçek ölçek, yön, yürüme, durma pozu.
##
## - Model: assets/models/g/hayvan/<ad>.glb (katalog kategori "hayvan"). İskeletli + `preset:quadruped:walk` (11 model);
##   kedi ve tavuk iskeletsiz: KARAR 2 gereği prosedürel kalır (bu katman onları kurmaz).
## - Ölçek: çağrı yerindeki etkin H (cidago = omuz yüksekliği, CanliKit.tanim "H"si ya da çağıranın ezdiği değer) modelin
##   ön bacak üstündeki sırt yüksekliğinden ölçülür (bağ pozu; OLC). Aynı tür aynı boyda: eyer, araba oku, ağıl ölçüleri.
## - Yön: +Z ileri (Person gibi). Tripo modelinin gövde ekseni dönük (öküz ~24°, at ~12°): ön ve arka ayak çiftinin
##   ortalarından eksen bulunur, model bu eksen +Z olacak biçimde döndürülüp ortalanır (OLC "hiza").
## - Yürüme: animasyon hızı ayak kaymasız: duruş evresindeki ayağın gövdeye göre geri kayma hızı (model birimi/sn) ×
##   ölçek = yürüme hızı → speed_scale = hız / (kayma × ölçek).
## - Durma: yürüme döngüsünün dört ayak yerde karesi (en yüksek ayağın en alçak olduğu kare); üstüne kemiklere küçük ek
##   dönüş: soluma (sırt), kuyruk, baş (otla / böğür). Yürümeden durmaya geçiş adımı tamamlar (poz sıçraması yok).
## - Yatma: bacak zincirleri katlanır, gövde iner (Ox.lie).
## - Don: model dokusu çağrının rengiyle çarpılır (G30b don_carpan: en çok ±%35, S ≤ 0,55; desen kalır).
## - Bayrak: HAYVAN=0 ya da --hayvan=0 → kapalı (prosedürel canli_kit). GMODEL=0 da kapatır. GDERI etkilemez.
## Belge: docs/_kanit_hayvan30/rapor.md

const SahneAc := preload("res://scripts/level/sahne_ac.gd")
const DIZIN := "res://assets/models/g/hayvan/%s.glb"
const IceIz := preload("res://scripts/npc/ice_iz.gd")
## tür → model adı
const MODEL := {"at": "at_sipahi", "at_sultan": "at_sultan", "at_yuk": "at_yuk", "okuz": "okuz", "manda": "manda",
	"deve": "deve", "katir": "katir", "esek": "esek", "keci": "keci", "koyun": "koyun", "kopek": "kopek"}
## Modele geçen türler (git/kal tablosu: docs/_kanit_hayvan30/olcum.md, rapor §2). Burada olmayan tür prosedürel kalır
## (KARAR 1: yakın + uzak + ayrıntı kitaplığı birlikte). KAL: keçi ve köpek (yürüyüş klibi bozuk: gövde yumağa dönüyor),
## eşek (iskelette bir bacak yok: o bacak yürürken kayıyor, adımda 6 cm), yük atı (adımda 8 cm; oyunda kullanılmıyor);
## kedi, tavuk iskeletsiz (KARAR 2). Deve yalnız durağan kullanılır (yürüyüşü bozuk; oyunda yürüyen deve yok).
## 0.99.138 (Fable denetimi): yalnız atlar. G30b: öküz (don çarpmayla, deri deseni; boyunduruk boynun en ince yerinde,
## parçalı ölçek, küçük sarkık zincir, öküzü izler; yatışta bacaklar katlı ve görünür), deve (don, doygunluk; çökme
## pişmiş ağda) ve koyun (yün deseni) eklendi. Manda ve katır oyunda kullanılmıyor (KARARLARIM 3): eklenmez.
## HAYVAN_TUM=1: G30'un tam listesi (karşılaştırma kareleri için).
const GIT_TUM := ["at", "at_sultan", "okuz", "manda", "katir", "koyun", "deve"]
const GIT_138 := ["at", "at_sultan", "okuz", "deve", "koyun"]
static var GIT: Array = GIT_TUM if OS.get_environment("HAYVAN_TUM") == "1" else GIT_138
## Yürümeyen (yalnız durağan/yatan kullanılır) modeller: hiz verilse de yürüyüş klibi oynamaz
const DURAGAN := ["deve"]
## Boyanmayan modeller (KARAR 3: Sultan'ın atı kendi dokusuyla)
const BOYASIZ := ["at_sultan"]

static var _acik := -1
static var _olc := {}            # model adı → ölçüm sözlüğü (OLC)
static var _malz := {}           # "ad|renk|ölçek|gece" → Material


## Bayrak (bir kez): HAYVAN=0 / --hayvan=0 kapatır; GMODEL=0 da kapatır
static func acik() -> bool:
	if _acik < 0:
		_acik = 1
		if OS.get_environment("HAYVAN") == "0":
			_acik = 0
		for a: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
			if a == "--hayvan=0":
				_acik = 0
			elif a == "--hayvan=1":
				_acik = 1
		print("HAYVAN bayrak acik=%d" % _acik)
	return _acik == 1 and GModel.acik()


## Tür modele geçti mi (bayrak açık, tür GIT'te, model dosyası var)
static func var_mi(tur: String) -> bool:
	return acik() and tur in GIT and MODEL.has(tur) and preload("res://scripts/npc/g_deri_cesit.gd").hazir(DIZIN % MODEL[tur])


## Yeni model düğümü. H: cidago (m). opt: renk (Color; boyanır), poz ("dur" | "otla" | "yat").
static func yeni(tur: String, H: float, opt := {}) -> HayvanModel:
	var m := HayvanModel.new()
	m.tur = tur
	m.ad = MODEL.get(tur, tur)
	m.H = H
	m.renk = opt.get("renk", null)
	m.ortu = opt.get("ortu", null)
	m.name = "HayvanModel_%s" % tur
	var pz := String(opt.get("poz", "dur"))
	m.otla = 1.0 if pz == "otla" else 0.0
	m.yat = pz == "yat"
	m._kur()
	return m


## Bölüm yüklenirken çağrılır: oyun sürerken gelecek hayvanın ölçümü ve dış hat ağı hazır olsun (ilk kuruluş oyun ortasında tek
## karede takılıyordu). Dönen kaynağı çağıran saklar: elde tutulmazsa model dosyası bellekten düşer ve yine baştan okunur.
static func isit(p_tur: String, p_H: float) -> Resource:
	if not var_mi(p_tur):
		return null
	var ps: Resource = load(DIZIN % MODEL[p_tur])
	yeni(p_tur, p_H).free()
	return ps


var tur := ""
var ad := ""
var H := 1.0
var renk = null                  # Color ya da null (boyasız)
var ortu = null                  # Color ya da null (modelin kendi örtüsü)
## Yürüme hızı (m/sn); 0: durur (adımı tamamlayıp dört ayak yerde)
var hiz := 0.0
## 0..1: baş otlamaya iner
var otla := 0.0
## 0..1: baş kalkar (böğürme, kişneme)
var bas_kalk := 0.0
## Yatma (bacaklar katlanır, gövde iner)
var yat := false
## Bakış: başın yana dönüşü (radyan)
var bas_yaw := 0.0

var olcek := 1.0
var model: Node3D
var skel: Skeleton3D
var ap: AnimationPlayer
var _an: Animation
var _iz: Array = []
var _at := 0.0                   # animasyon zamanı (sn)
var _w := 0.0                    # yürüyüş ağırlığı (0 dinlenme pozu, 1 yürüyüş)
var _anim := ""
var _t := 0.0
var _yuruyor := false
var _yat_k := 0.0
var _otla_k := 0.0
var _kalk_k := 0.0
var _taban := {}                 # kemik → Quaternion (animasyonun verdiği poz; ek dönüşler bunun üstüne)
var _taban_poz := {}             # kemik → Vector3 (kök kemiğinin yeri)
var O: Dictionary                # ölçüm


func _kur() -> void:
	model = SahneAc.ornek(DIZIN % ad)
	model.name = "Model"
	O = olcum(ad)
	olcek = H / maxf(float(O["cidago"]), 0.01)
	# hizalı (gövde ekseni +Z, ayak çiftlerinin ortası 0) ve gerçek ölçekte; en alçak köşe y = 0 (zeminde)
	var hz: Transform3D = O.get("hiza", Transform3D.IDENTITY)
	model.transform = Transform3D(Basis.from_scale(Vector3.ONE * olcek), Vector3(0, -float(O["taban"]) * olcek, 0)) * hz
	add_child(model)
	skel = _ilk(model, "Skeleton3D") as Skeleton3D
	if Props.outlines:
		_kenar_ag()
	# derili ağın bağ kutusu iskelet kaymasını bilmez (Tripo: ~0,4 birim aşağıda): dinlenme pozunun gerçek kutusu, yürüyüş
	# ve yatma payıyla (görünürlük ayıklaması ve görsel kutu: kum katalog, zemine oturtma)
	var abs_: AABB = O.get("ab_iskelet", AABB())
	if abs_.has_volume():
		# pay yanlara ve üste (yürüyüş, baş); taban ayak hizasında kalır (kutuyla zemine oturtan çağıranlar: kum)
		var pay := abs_.size * 0.12
		var ab2 := AABB(abs_.position - Vector3(pay.x, 0.0, pay.z), abs_.size + Vector3(pay.x * 2.0, pay.y, pay.z * 2.0))
		for c in model.find_children("*", "MeshInstance3D", true, false):
			if (c as MeshInstance3D).skin != null:
				(c as MeshInstance3D).custom_aabb = ab2
	ap = _ilk(model, "AnimationPlayer") as AnimationPlayer
	model.add_to_group("hayvanlar")      # zemin denetimi (testte)
	if ap and skel and String(O["anim"]) != "":
		# Animasyon AnimationPlayer'sız uygulanır (izler doğrudan kemik pozuna): ağaç dışında da (pişirme) aynı poz
		ap.active = false
		_an = ap.get_animation(String(O["anim"]))
		_iz = iz_listesi(skel, _an)
		if tur in KOSAN:
			_kosu_olcu()
		_at = float(O["dur_t"])
		_w = 0.0
		_poz_kur()
		# eyer kemiği: sırt zincirinde eyerin z'sine en yakın kemik
		var ez := lerpf(float(O["on_z"]), float(O["arka_z"]), float(O.get("eyer_u", 0.45)))
		var en := INF
		var kx := _kok_xf()
		for b: int in O.get("sirt", []):
			var d := absf((kx * kemik_kuresel(skel, b).origin).z - ez)
			if d < en:
				en = d
				_eyer_b = b
		if _eyer_b >= 0:
			_eyer0 = kemik_kuresel(skel, _eyer_b).origin
			_eyer_x0 = model.transform * _kok_xf() * kemik_kuresel(skel, _eyer_b)


func _enter_tree() -> void:
	_goz_bekle = 3
	if not _malz_ok:
		_malz_ok = true
		_malzeme()


var _malz_ok := false


## İskelet uzayı → model kökü uzayı (ağaç dışı da çalışır: ata dönüşümlerinin çarpımı)
func _kok_xf() -> Transform3D:
	var t := Transform3D.IDENTITY
	var q: Node = skel
	while q != null and q != model:
		if q is Node3D:
			t = (q as Node3D).transform * t
		q = q.get_parent()
	return t


static func _ilk(n: Node, cls: String) -> Node:
	var l := n.find_children("*", cls, true, false)
	return l[0] if not l.is_empty() else null


## Eyer üstü (binicinin oturduğu nokta) host yerelinde: sırtın en yüksek noktası, cidago ile sağrı arasının ortası
func eyer_y() -> float:
	return float(O.get("eyer", O["cidago"])) * olcek


## Eyerin host yerelindeki z'si (cidago ile sağrı arasının %35'i)
func eyer_z() -> float:
	return lerpf(float(O["on_z"]), float(O["arka_z"]), float(O.get("eyer_u", 0.45))) * olcek * signf(float(O["ileri"]))


## Eyer kemiğinin (sırt zincirinde eyere en yakın kemik) durma pozuna göre o anki kayması (host yereli): adımda inip kalkma
func eyer_kayma() -> Vector3:
	if skel == null or _eyer_b < 0:
		return Vector3.ZERO
	var g := skel.global_transform
	return to_local(g * kemik_kuresel(skel, _eyer_b).origin) - to_local(g * _eyer0)


var _eyer_b := -1
var _eyer0 := Vector3.ZERO
var _eyer_x0 := Transform3D.IDENTITY


## Eyer kemiğinin dinlenme pozuna göre o anki katı hareketi (bu düğümün yerelinde): binici bununla taşınır (adımda
## inip kalkma ve sırtın eğilmesi biniciye geçer)
func eyer_delta() -> Transform3D:
	if skel == null or _eyer_b < 0:
		return Transform3D.IDENTITY
	var x := model.transform * _kok_xf() * kemik_kuresel(skel, _eyer_b)
	return Transform3D(x.basis.orthonormalized(), x.origin) * Transform3D(_eyer_x0.basis.orthonormalized(), _eyer_x0.origin).affine_inverse()


## Gem noktası (dünya): ağzın en ön köşesinin biraz gerisi ve altı, baş kemiğiyle birlikte; yan: −1 sol, +1 sağ
func gem_konumu(yan: float) -> Vector3:
	if skel == null or int(O.get("agiz_b", -1)) < 0:
		return global_position + global_basis.z * H
	var b: int = O["agiz_b"]
	var ag: Vector3 = O["agiz_yerel"]
	# kemik yereli kök uzayından ölçüldü: kemiğin kök uzayı pozu × yerel = kök uzayı nokta → dünya
	var kok_xf := model.global_transform
	var kem := _kok_xf() * kemik_kuresel(skel, b)
	if _gem_yerel.is_empty():
		_gem_hazirla()
	if not _gem_yerel.is_empty():
		return kok_xf * (kem * (_gem_yerel[0 if yan < 0.0 else 1] as Vector3))
	var p := kem * ag
	# kayma hizalı uzayda (yan, aşağı, geri) → kök uzayına
	var hz: Transform3D = O.get("hiza", Transform3D.IDENTITY)
	p += hz.basis.inverse() * Vector3(yan * 0.035 / olcek, -0.03 / olcek, -0.07 / olcek)
	return kok_xf * p


## W17B GEM HALKASI: ağzın yan yüzünün GEM_PAY dışında (m). Halka ağız ortasından ±3,5 cm'deydi, ağzın İÇİNDE (sultan ağzı
## gem hizasında ±7,4 cm): dizgin uzak yumrukta ağızdan çıkmıyordu (28o 1on34). Sabit ±7,5 cm yalnız sultana uydu: at_sipahi'de
## ağız ortası gemden 2 cm kayık, sol halka 0,9 cm içeride, sağ 3,4 cm havadaydı. Halka bu modelin ağız kesitinin (gem
## hizasında, baş üçgenleri) kenarından ölçülür ve ağız kemiğinin yerelinde tutulur (baş dönünce ağızla döner)
const GEM_PAY := 0.005
## Gem ağız ucunun bu kadar altında ve gerisinde (m; eski değerler)
const GEM_ALT := 0.03
const GEM_GERI := 0.07
var _gem_yerel: Array = []

func _gem_hazirla() -> void:
	var au: PackedVector3Array = O.get("agiz_ucg", PackedVector3Array())
	if au.is_empty() or not O.has("agiz_kem0"):
		return
	var ag: Vector3 = O["agiz"]
	var gy := ag.y - GEM_ALT / olcek
	var gz := ag.z - GEM_GERI / olcek
	# (y, z) yatay doğrusunun baş üçgenleriyle kesiştiği x'lerin en azı/en çoğu
	var x0 := INF
	var x1 := -INF
	for t in au.size() / 3:
		var a := au[t * 3]
		var b := au[t * 3 + 1]
		var c := au[t * 3 + 2]
		if gz < minf(a.z, minf(b.z, c.z)) or gz > maxf(a.z, maxf(b.z, c.z)) or gy < minf(a.y, minf(b.y, c.y)) or gy > maxf(a.y, maxf(b.y, c.y)):
			continue
		var d := (b.y - a.y) * (c.z - a.z) - (c.y - a.y) * (b.z - a.z)
		if absf(d) < 1e-12:
			continue
		var u := ((gy - a.y) * (c.z - a.z) - (c.y - a.y) * (gz - a.z)) / d
		var v := ((b.y - a.y) * (gz - a.z) - (gy - a.y) * (b.z - a.z)) / d
		if u < 0.0 or v < 0.0 or u + v > 1.0:
			continue
		var xx := a.x + u * (b.x - a.x) + v * (c.x - a.x)
		x0 = minf(x0, xx)
		x1 = maxf(x1, xx)
	if x0 >= x1:
		return
	var k0i := (O["agiz_kem0"] as Transform3D).affine_inverse()
	_gem_yerel = [k0i * Vector3(x0 - GEM_PAY / olcek, gy, gz), k0i * Vector3(x1 + GEM_PAY / olcek, gy, gz)]


## W17B: eyer kaşı (sırt profilinin ön tepesi; bu düğümün yereli, dinlenme pozu); kaşsız modelde Vector3.INF
func on_kas() -> Vector3:
	if not O.has("on_kas"):
		return Vector3.INF
	var k: Vector2 = O["on_kas"]
	return Vector3(0.0, (k.y - float(O["taban"])) * olcek, k.x * olcek)


## W17B DİZGİN YOLU: dizgin noktaları (bu düğümün yereli; yerinde değişir) atın ağının içindeyse o yanın (sg: +1 +x, −1 −x)
## dış yüzünün pay dışına itilir (_dizgin_kesit tablosu; nokta, istasyonunun deri kemiklerinin bugünkü pozlarının ağırlıklı
## karışımıyla tablo pozuna taşınır). Tablo
## kaşın önünden gem hizasına: dışındaki noktalar (yumruk, halka) yerinde kalır. Nokta başına 4 hücre: komşu iki
## istasyon ve iki yükseklik bölmesinin birleşimi (istasyonlar 6-7 cm aralıklı; ince kayış iki istasyon arasında boyna girmesin)
var _dzk := {}

func dizgin_it(pts: Array[Vector3], sg: float, pay: float) -> void:
	if _dzk.is_empty():
		_dzk = {"ok": false}
		var d: Dictionary = O.get("dz_kesit", {})
		if not d.is_empty() and skel != null:
			var tb := float(O["taban"])
			var x := PackedFloat32Array(d["x"])
			for i in x.size():
				x[i] *= olcek
			var st := Transform3D(Basis.from_scale(Vector3.ONE * olcek), Vector3(0.0, -tb * olcek, 0.0))
			var k0i: Array = []
			for tl: Array in d["kem0"]:
				var il: Array[Transform3D] = []
				for t: Transform3D in tl:
					il.append((st * t).affine_inverse())
				k0i.append(il)
			_dzk = {"ok": true, "z0": float(d["z0"]) * olcek, "dz": float(d["dz"]) * olcek, "K": int(d["K"]),
				"y0": (float(d["y0"]) - tb) * olcek, "dy": float(d["dy"]) * olcek, "J": int(d["J"]), "x": x, "kem": d["kem"],
				"kw": d["kw"], "k0i": k0i}
	if not _dzk["ok"]:
		return
	var z0: float = _dzk["z0"]
	var dz: float = _dzk["dz"]
	var K: int = _dzk["K"]
	var y0: float = _dzk["y0"]
	var dy: float = _dzk["dy"]
	var J: int = _dzk["J"]
	var x: PackedFloat32Array = _dzk["x"]
	var kem: Array = _dzk["kem"]
	var kw: Array = _dzk["kw"]
	var k0i: Array = _dzk["k0i"]
	var kx := model.transform * _kok_xf()
	var F := {}
	var KK := {}
	for i in pts.size():
		var q: Vector3 = pts[i]
		var kf := (q.z - z0) / dz
		if kf < 0.0 or kf > K - 1:
			continue
		var k := mini(int(kf), K - 2)
		# yakın istasyonun kemikleri: (bugünkü poz × tablo pozunun tersi)'lerin ağırlıklı toplamı (doğrusal deri karışımı)
		var kn := k if kf - k < 0.5 else k + 1
		var f: Transform3D
		if F.has(kn):
			f = F[kn]
		else:
			var bl: PackedInt32Array = kem[kn]
			var wl: PackedFloat32Array = kw[kn]
			var il: Array = k0i[kn]
			f = Transform3D.IDENTITY
			if not bl.is_empty():
				var c := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
				for e in bl.size():
					var m: Transform3D = kx * _kemik_ortak(bl[e], KK) * (il[e] as Transform3D)
					c[0] += m.basis.x * wl[e]
					c[1] += m.basis.y * wl[e]
					c[2] += m.basis.z * wl[e]
					c[3] += m.origin * wl[e]
				f = Transform3D(Basis(c[0], c[1], c[2]), c[3])
			F[kn] = f
		var r := f.affine_inverse() * q
		var jf := (r.y - y0) / dy - 0.5
		if jf < -0.5 or jf > J - 0.5:
			continue
		var j := clampi(int(floorf(jf)), 0, J - 2)
		var lo := INF
		var hi := -INF
		for kk in [k, k + 1]:
			for jj in [j, j + 1]:
				var i2: int = (kk * J + jj) * 2
				lo = minf(lo, x[i2])
				hi = maxf(hi, x[i2 + 1])
		if lo < hi and r.x > lo - pay and r.x < hi + pay:
			r.x = (hi + pay) if sg > 0.0 else (lo - pay)
			pts[i] = f * r


## kemik_kuresel, çağrı içinde ortak atalarla (KK önbelleği; dizgin_it'in istasyon kemikleri aynı zincirde)
func _kemik_ortak(b: int, KK: Dictionary) -> Transform3D:
	var yol: Array[int] = []
	var q := b
	while q >= 0 and not KK.has(q):
		yol.append(q)
		q = skel.get_bone_parent(q)
	var t: Transform3D = KK[q] if q >= 0 else Transform3D.IDENTITY
	for i in range(yol.size() - 1, -1, -1):
		t = t * skel.get_bone_pose(yol[i])
		KK[yol[i]] = t
	return t


## Kemiğe bağlı düğüm (BoneAttachment3D): "bas" (başın son kemiği), "boyun" (baş zincirinin ilki), "kuyruk", "eyer".
## Eski sınıf alanları (_head, _tail) boş kalmasın; çocukları kemikle birlikte oynar.
func kemik_dugumu(hangi: String) -> Node3D:
	if skel == null:
		return self
	var b := -1
	match hangi:
		"bas":
			b = (O.get("bas", []) as Array).back() if not (O.get("bas", []) as Array).is_empty() else -1
		"boyun":
			b = (O.get("bas", []) as Array).front() if not (O.get("bas", []) as Array).is_empty() else -1
		"kuyruk":
			b = (O.get("kuyruk", []) as Array).front() if not (O.get("kuyruk", []) as Array).is_empty() else -1
		"eyer":
			b = _eyer_b
	if b < 0:
		return self
	var ba := BoneAttachment3D.new()
	ba.name = "Kemik_" + hangi
	skel.add_child(ba)
	ba.bone_idx = b
	return ba


## Boyunduruğun oturduğu yer (bu düğümün yereli, dinlenme pozu): kirişin alt yüzü boynun üstünde (G30b: kirişin
## kalınlığı boyunca boyun profilinin en yükseği + 1 cm; hörgüce/cidagoya girmez), boyun noktasının z'sinde
func boyunduruk_noktasi() -> Vector3:
	return boyun_noktasi_olc(O, olcek)


## Aynısı türden (örnek kurmadan: uzak sürü, pişmiş birikim): H cidago (m)
static func boyun_noktasi_tur(p_tur: String, p_H: float) -> Vector3:
	var o := olcum(String(MODEL.get(p_tur, p_tur)))
	return boyun_noktasi_olc(o, p_H / maxf(float(o["cidago"]), 0.01))


static func boyun_noktasi_olc(o: Dictionary, s: float) -> Vector3:
	# boyun: (z, kirişin kalınlığı boyunca (±%3 L) sırt çizgisinin en yükseği) — kiriş boyna girmez; 1 cm pay
	var b: Vector2 = o.get("boyun", Vector2(float(o["on_z"]) + 0.12, float(o["cidago"]) * 0.95))
	return Vector3(0, b.y * s + 0.01, b.x * s)


## Ön ve arka ayak çiftinin host yerelindeki z'si (AyakHayvan)
func ayak_z() -> Vector2:
	var f: float = float(O["on_z"]) * olcek * signf(float(O["ileri"]))
	var r: float = float(O["arka_z"]) * olcek * signf(float(O["ileri"]))
	return Vector2(f, r)


## Boyun kemiğinin (baş zincirinin ilki) bu düğümün yerelindeki o anki yeri (boyunduruk bunu izler)
func boyun_kemik_yerel() -> Vector3:
	var bas: Array = O.get("bas", [])
	if skel == null or bas.is_empty():
		return boyunduruk_noktasi()
	return model.transform * _kok_xf() * kemik_kuresel(skel, bas[0]).origin


## Dinlenme pozunda boyun kemiğinin yeri (bu düğümün yereli; boyunduruğun kemiğe göre payı bundan)
func boyun_kemik_dinlenme() -> Vector3:
	var bas: Array = O.get("bas", [])
	if skel == null or bas.is_empty():
		return boyunduruk_noktasi()
	if _boyun0 == Vector3.INF:
		_boyun0 = model.transform * _kok_xf() * skel.get_bone_global_rest(bas[0]).origin
	return _boyun0


var _boyun0 := Vector3.INF


## Yürürken başı dinlenme pozunda tutulan türler (G30b; klibin baş kaldırması)
const BAS_SABIT := ["okuz", "manda"]

## Boyunduruğa koşulu: başın gövdeye göre inip kalkması ±15°'yi aşmaz (böğürme, otlama boyundurukta kısıtlı)
var boyunduruklu := false
const BOYUNDURUK_BAS := 0.26


# ================================================================ koşum (boyunduruk)

const BOYUNDURUK := "edirne_okuz_boyunduruk"
## Modelde (model birimi; GLB'nin kendi ekseni: uzun eksen z, kalınlık x; ölçüm tests/_hayvan30b/yoke_probe.gd):
## U kayışların z ortası (±0,329; dış genişlik 0,225..0,449), kirişin kayış üstündeki alt yüzü (0,13; ortada 0,08'e
## iner), kayışların dibi (−0,146). Parçalar: kayış |z| > BY_KAYIS_Z0 ve y < BY_KAYIS_UST; zincir |z| < BY_ZINCIR_Z ve
## y < BY_ZINCIR_UST (ortadaki demir zincir: ağdan atılır, yerine sarkık Stage.chain); kalan kiriş (çivileriyle).
## G30'un 0,19 / −0,31 değerleri modelin kutusundandı (kiriş boynun 6 cm içine, kayışlar zincirin dibine ölçekleniyordu).
const BY_KAYIS := 0.329
const BY_KIRIS_ALT := 0.13
const BY_DIP := -0.146
const BY_KAYIS_Z0 := 0.17
const BY_KAYIS_UST := 0.12
const BY_ZINCIR_Z := 0.12
const BY_ZINCIR_UST := 0.06
## Kayışın iç yarı genişliği (kolların iç yüzü, kayış ortasından; dış yarı genişlik 0,112) ve kayışın derinliği (üstten dibe)
const BY_KAYIS_IC := 0.08
const BY_KAYIS_DER := 0.266
## Kirişin gerçek kesiti (m): kalınlık (öküzün boyu yönünde) ve kayışın kol kalınlığı ölçeği
const BY_KALIN := 0.2
## Kayışın iç yüzü ile boyun arasında pay (m)
const BY_PAY := 0.035
## G30c: boyunduruk dokusunun doygunluk çarpanı ve albedo tonu (kağnı ahşabına ΔE ≤ 15; studyo30c KOLRENK)
const BY_DOY := 0.55
const BY_YAT_KALK := -0.075
## G30c: alt çıtanın sarkık gerdanın altındaki payı (m; yürürken gerdan sallanır)
const BY_PAY_ALT := 0.05
## G30d (DÜZELTME 4): hiçbir kanal > 1,0 değil (G30c'nin 1,45/1,55/1,62 açması güneşte kemik beyazı yapıyordu: 28o L* 72)
const BY_TON := Color(0.96, 0.9, 0.82)


## Boyunduruk modeli (KARAR 4; G30b): iki U kayışın arası `aralik` (öküzlerin x aralığı, m), kirişin alt yüzü `boyun`
## noktasında (öküzün boyunduruk_noktasi; parent yerelinde) boynun üstünde. G30b:
##  - Parçalar ayrı ölçekli (DÜZELTME 4): kiriş boyda aralığa, kesitte BY_KALIN'a; her kayış kendi ortasında boyun kesitine
##    (öküzün boyun genişliği + pay, kirişten gerdana derinlik): G30'da tek ağ boyda ×2,28 / kesitte ×1,24 çarpıktı.
##  - GLB'nin ortadaki demir zinciri (baş büyüklüğünde halkalar) ağdan ayrılır; çağıran sarkık zinciri (Stage.chain, halka
##    ≤ 8 cm) kirişin altındaki halkadan (meta "zincir_nokta", parent yereli) arabaya/kızağa çeker.
##  - Kök öküzlerin boyun kemiğini izler (BoyundurukKok: iki öküzün boyun kemiğinin o anki yeri + dinlenme payı); öküzler
##    `boyunduruklu` (baş ±15°). Öküz bulunamazsa (uzak, pişmiş) yerinde durur.
## Görsel kabuk (çarpışmasız). Model yoksa null.
static func boyunduruk(parent: Node3D, aralik: float, boyun: Vector3) -> Node3D:
	if not GModel.acik() or not GModel.var_mi(BOYUNDURUK):
		return null
	var parca := _boyunduruk_parcalar(aralik, boyun_kesit_m(parent, aralik, boyun), boyun_cx_m(parent), boyun_girtlak_m(parent))
	if parca.is_empty():
		return null
	var kok := BoyundurukKok.new()
	kok.name = "Boyunduruk"
	kok.position = boyun
	kok.aralik = aralik
	parent.add_child(kok)
	for ad: String in parca:
		var e: Array = parca[ad]
		var mi := MeshInstance3D.new()
		mi.name = ad
		mi.mesh = e[0]
		for si in (e[1] as Array).size():
			mi.set_surface_override_material(si, e[1][si])
		mi.set_meta("no_walk", true)
		mi.set_meta("birlik_yok", true)
		mi.set_meta("gmodel", BOYUNDURUK)
		kok.add_child(mi)
	# zincir halkası: kirişin alt yüzünün ortası (parent yereli)
	parent.set_meta("zincir_nokta", boyun + Vector3(0, -0.03, 0))
	parent.set_meta("boyunduruk_kok", kok)
	if OS.has_environment("HAYVANDEBUG"):
		print("BOYUNDURUK_KUR parent=%s boyun=%s parca=%s" % [parent.name, boyun, parca.keys()])
	return kok


## KARARLARIM 1 (G30b): model yokken (HAYVAN=0 / GMODEL=0 yolu) kutu kiriş ve çubuk dikmeler yerine canli_kit'in boru
## boyunduruğu: yuvarlak kiriş (iki öküzün boynunun üstünde, `y` kirişin ekseni) ve her boynu saran kavisli yay. Tek ağ,
## köşe renkli (CanliKit malzemesi; prosedürel öküzle aynı görsel dil). parent yerelinde; z kirişin z'si.
static func boyunduruk_yedek(parent: Node3D, aralik: float, y: float, z: float) -> MeshInstance3D:
	var ck = load("res://scripts/world/ist/canli_kit.gd")
	var yk = ck.Acc.new()
	var h := aralik * 0.5
	var c0 := Color(0.55, 0.38, 0.24)
	ck._tube(yk, [[Vector3(-h - 0.3, y, z), 0.06, 0.065, 0.065, c0], [Vector3(0, y + 0.04, z), 0.075, 0.08, 0.08, c0.lightened(0.08)],
		[Vector3(h + 0.3, y, z), 0.06, 0.065, 0.065, c0]], 5, true, true, 0.5, [], 0.0, Vector3.BACK)
	for sx: float in [-h, h]:
		var pts: Array = []
		for k in 7:
			var a := PI * k / 6.0
			pts.append([Vector3(sx + cos(a) * 0.24, y - 0.05 - sin(a) * 0.4, z), 0.024, 0.024, 0.024, Color(0.37, 0.26, 0.16)])
		ck._tube(yk, pts, 4, false, false, 0.5, [], 0.0, Vector3.BACK)
	var mi := MeshInstance3D.new()
	mi.name = "BoyundurukYedek"
	mi.mesh = yk.mesh()
	mi.material_override = ck.mat()
	parent.add_child(mi)
	return mi


## Boyunduruk modelinin köşe renkli birikimi (CanliKit.Acc; uzak sürü, pişmiş çiftler): parçalar aynı (zincirsiz), doku köşe
## rengine örneklenir (HayvanPisir._renge_pisir gibi). Kirişin alt yüzü `boyun`da (yerel). Model yoksa null.
static func boyunduruk_acc(aralik: float, boyun: Vector3):
	if not GModel.acik() or not GModel.var_mi(BOYUNDURUK):
		return null
	var o := olcum(String(MODEL["okuz"]))
	var kesit: Vector3 = (o.get("boyun_kesit", Vector3(0.11, 0.55, 0.35)) as Vector3) * (1.48 / maxf(float(o["cidago"]), 0.01))
	var parca := _boyunduruk_parcalar(aralik, kesit, float(o.get("boyun_cx", 0.0)) * (1.48 / maxf(float(o["cidago"]), 0.01)),
		float(o.get("boyun_girtlak", -1.0)) * (1.48 / maxf(float(o["cidago"]), 0.01)))
	if parca.is_empty():
		return null
	var acc = load("res://scripts/world/ist/canli_kit.gd").Acc.new()
	for ad: String in parca:
		var e: Array = parca[ad]
		var am: ArrayMesh = e[0]
		var mat := (e[1] as Array)[0] as BaseMaterial3D if not (e[1] as Array).is_empty() else null
		var im: Image = null
		if mat and mat.albedo_texture:
			im = mat.albedo_texture.get_image()
			if im:
				im = im.duplicate()
				if im.is_compressed():
					im.decompress()
				im.resize(128, 128, Image.INTERPOLATE_BILINEAR)
		var arr := am.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
		if ix.is_empty():
			for i in v.size():
				ix.append(i)
		for i in ix:
			acc.v.append(v[i] + boyun)
			acc.n.append(n[i])
			var c := Color(0.55, 0.38, 0.24)
			if im and i < uv.size():
				c = im.get_pixel(clampi(int(fposmod(uv[i].x, 1.0) * 128.0), 0, 127), clampi(int(fposmod(uv[i].y, 1.0) * 128.0), 0, 127))
			acc.c.append(c)
	return acc


## G30c: boyunduruğun dokulu tek ağı (kiriş + iki kayış ayrı yüzeyler, kendi malzemeleriyle; kök uzayı: kirişin alt
## yüzü y = 0): uzak sürü çoklu ağı (28o). Öküz türünün ölçümünden (H 1,48). Model yoksa null.
static func boyunduruk_ag(aralik: float) -> ArrayMesh:
	if not GModel.acik() or not GModel.var_mi(BOYUNDURUK):
		return null
	var o := olcum(String(MODEL["okuz"]))
	var kesit: Vector3 = (o.get("boyun_kesit", Vector3(0.11, 0.55, 0.35)) as Vector3) * (1.48 / maxf(float(o["cidago"]), 0.01))
	var parca := _boyunduruk_parcalar(aralik, kesit, float(o.get("boyun_cx", 0.0)) * (1.48 / maxf(float(o["cidago"]), 0.01)),
		float(o.get("boyun_girtlak", -1.0)) * (1.48 / maxf(float(o["cidago"]), 0.01)))
	if parca.is_empty():
		return null
	var out := ArrayMesh.new()
	for ad: String in parca:
		var e: Array = parca[ad]
		var am: ArrayMesh = e[0]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, am.surface_get_arrays(0))
		var m = (e[1] as Array)[0] if not (e[1] as Array).is_empty() else null
		if m is BaseMaterial3D:
			var d := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
			d.next_pass = null              # uzak: dış hat yok
			m = d
		out.surface_set_material(out.get_surface_count() - 1, m)
	return out


## Boyun kesiti (m) kayışlar için: parent altındaki modelli öküzden (ilk bulunan), yoksa öküz türünün ölçümünden (H 1,48)
static func boyun_kesit_m(parent: Node3D, _aralik: float, _boyun: Vector3) -> Vector3:
	var hm: HayvanModel = null
	for c in parent.find_children("*", "HayvanModel", true, false):
		hm = c as HayvanModel
		break
	var o: Dictionary
	var s: float
	if hm:
		o = hm.O
		s = hm.olcek
	else:
		o = olcum(String(MODEL["okuz"]))
		s = 1.48 / maxf(float(o["cidago"]), 0.01)
	var k: Vector3 = o.get("boyun_kesit", Vector3(0.11, 0.55, 0.35))
	return k * s


## G30c: boyun kesitinin yatay ortası (m; parent altındaki modelli öküzden, yoksa türün ölçümünden)
## G30d: gırtlak yüksekliği (m; parent altındaki modelli öküzden, yoksa türün ölçümünden); yoksa −1
static func boyun_girtlak_m(parent: Node3D) -> float:
	for c in parent.find_children("*", "HayvanModel", true, false):
		var hm := c as HayvanModel
		var g := float(hm.O.get("boyun_girtlak", -1.0))
		return g * hm.olcek if g > 0.0 else -1.0
	var o := olcum(String(MODEL["okuz"]))
	var g2 := float(o.get("boyun_girtlak", -1.0))
	return g2 * (1.48 / maxf(float(o["cidago"]), 0.01)) if g2 > 0.0 else -1.0


static func boyun_cx_m(parent: Node3D) -> float:
	for c in parent.find_children("*", "HayvanModel", true, false):
		var hm := c as HayvanModel
		return float(hm.O.get("boyun_cx", 0.0)) * hm.olcek
	var o := olcum(String(MODEL["okuz"]))
	return float(o.get("boyun_cx", 0.0)) * (1.48 / maxf(float(o["cidago"]), 0.01))


static var _by_parca := {}

## Boyunduruğun parçaları (önbellekli; kök uzayında, metre): {"Kiris": [ArrayMesh, [mats]], "KayisL", "KayisR"}.
## Kök uzayı: x boyunca (öküzden öküze), y yukarı (kirişin alt yüzü y = 0), z öküzlerin ileri yönü.
static func _boyunduruk_parcalar(aralik: float, kesit: Vector3, cx := 0.0, girtlak := -1.0) -> Dictionary:
	var key := "%.3f|%.3f|%.3f|%.3f|%.3f|%s|%s|%.3f" % [aralik, kesit.x, kesit.y, kesit.z, cx, Props.outlines, ZEGLEN and not OS.has_environment("ZEGLEN0"), girtlak]
	if _by_parca.has(key):
		return _by_parca[key]
	var tmp := Node3D.new()
	# G30c: yıpranmış koyu ahşap (kağnı ahşabıyla aynı aile): dokunun doygunluğu düşer, ton kağnının ortalamasına çekilir
	# (G30b'de doygun düz turuncuydu)
	var gm := GModel.kur(tmp, BOYUNDURUK, {"uyum": "olcek", "olcek": 1.0, "gomme": 0.0, "kabuk": true, "kat": "ahsap",
		"doygunluk": BY_DOY, "ton": BY_TON}, 0)
	if gm == null:
		tmp.free()
		return {}
	# köşeler model uzayına (kutunun ortası 0; katalog kutusu ±)
	var mis: Array = []
	var ab := AABB()
	var ilk := true
	for c in gm.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := zincir_xf(mi, tmp)
		mis.append([mi, xf])
		var b := xf * mi.get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
	var merkez := ab.get_center()
	# ölçekler: kiriş boyda aralığa (kayış ortaları ±aralık/2), kesitte BY_KALIN / modelin kalınlığı (x); kayışlar kendi
	# ortalarında: genişlik (model z) boynun genişliği + pay, derinlik (model y) kirişten boynun (gerdanın) altına + pay
	var s_boy := aralik / (2.0 * BY_KAYIS)
	var s_k := BY_KALIN / maxf(ab.size.x, 0.01)
	var neck_w := maxf(kesit.x * 2.0, 0.2) + BY_PAY * 2.0
	var neck_d := maxf((kesit.y - kesit.z) + BY_PAY + BY_PAY_ALT, 0.3)
	var out := {"Kiris": [PackedInt32Array(), []], "KayisL": [PackedInt32Array(), []], "KayisR": [PackedInt32Array(), []]}
	var parca_ag := {}
	for ad: String in out:
		parca_ag[ad] = SurfaceTool.new()
		(parca_ag[ad] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var mats := {}
	# kayışın iç yarı genişliği ve iç derinliği (model) s_k ölçeğinde; boynu sarmak için kollar ek_w kadar açılır, dip ek_d
	# kadar iner
	var ek_w := maxf(neck_w * 0.5 - BY_KAYIS_IC * s_k, 0.0)
	var ek_d := maxf(neck_d - (BY_KAYIS_UST - BY_DIP) * s_k, 0.0)
	# G30d: GLB'nin yassı U kayışları (önden yüzü altıgen çerçeve gibi saran tahta) atılır; yerine her boyun için iki
	# yuvarlak zeğlen ve alt bağ örülür (_zeglen_or; kayışın doku adası ve malzemesi). Çiviler (zeğlen başları) zeğlenlerin
	# x'ine kayar. G30c'nin ek_w/ek_d yolu yalnız ZEGLEN kapalıyken.
	var zeglen := ZEGLEN and not OS.has_environment("ZEGLEN0")
	var kay_uv: Array = []
	var kay_uv_alan := 0.0
	var zx := _zeglen_x(aralik, kesit, cx, girtlak)
	var civi := _civi_kaydir(mis, merkez, s_boy, zx) if zeglen else {}
	for e: Array in mis:
		var mi: MeshInstance3D = e[0]
		var xf: Transform3D = e[1]
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_INDEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
			if ix.is_empty():
				for i in v.size():
					ix.append(i)
			var mat := mi.get_active_material(si)
			for t in range(0, ix.size() - 2, 3):
				var m0 := xf * v[ix[t]] - merkez
				var m1 := xf * v[ix[t + 1]] - merkez
				var m2 := xf * v[ix[t + 2]] - merkez
				var cc := (m0 + m1 + m2) / 3.0
				var ad := "Kiris"
				if absf(cc.z) < BY_ZINCIR_Z and cc.y < BY_ZINCIR_UST:
					continue                         # GLB zinciri: atılır
				if absf(cc.z) > BY_KAYIS_Z0 and cc.y < BY_KAYIS_UST:
					ad = "KayisR" if cc.z > 0.0 else "KayisL"
					if zeglen:
						# kayış atılır (zincir gibi); doku adası ve malzeme zeğlenlere
						if not mats.has(ad):
							mats[ad] = mat
						# doku: kayışın UV'de en geniş üçgeni (Tripo atlası parçalı: adanın kutusu başka adaları da
						# kapsar, benek olurdu); zeğlen bu üçgenin içinden örneklenir (boyuna lif gibi gerilmiş ahşap)
						if ix[t + 2] < uv.size():
							var ua := uv[ix[t]]
							var ub := uv[ix[t + 1]]
							var uc := uv[ix[t + 2]]
							var ar := absf((ub - ua).cross(uc - ua))
							if ar > kay_uv_alan:
								kay_uv_alan = ar
								kay_uv = [ua, ub, uc]
						continue
				var st: SurfaceTool = parca_ag[ad]
				if not mats.has(ad):
					mats[ad] = mat
				# G30d: çivi (zeğlen başı) üçgeni zeğlenin x'ine kayar (kök x'te)
				var civi_dx := float(civi.get(Vector3i(mis.find(e), si, t), 0.0)) if not civi.is_empty() else 0.0
				for j in 3:
					var k := ix[t + j]
					var m := xf * v[k] - merkez
					var n := (xf.basis * nr[k]).normalized() if k < nr.size() else Vector3.UP
					var p: Vector3
					var sc: Vector3
					if ad == "Kiris":
						sc = Vector3(s_k, s_k, s_boy)
						p = Vector3(m.x * s_k, (m.y - BY_KIRIS_ALT) * s_k, m.z * s_boy + civi_dx)
					else:
						# kayış: kolları kendi kalınlığında (s_k) kalır, U genişler ve derinleşir (kollar ayrılır, alt kavis
						# uzar): ince bükme ağaç görünür (tek ölçekle yassı geniş tahtaya dönüyordu)
						var z0 := BY_KAYIS * signf(cc.z)
						var dzk := m.z - z0
						var dd := BY_KAYIS_UST - m.y
						sc = Vector3(s_k, s_k, s_k)
						p = Vector3(m.x * s_k, (m.y - BY_KIRIS_ALT) * s_k - ek_d * clampf(dd / BY_KAYIS_DER, 0.0, 1.0),
							z0 * s_boy + dzk * s_k + signf(dzk) * ek_w * smoothstep(0.0, BY_KAYIS_IC, absf(dzk)) + cx)
					# kök uzayına: model z → kök x, model x → kök −z (kök y ekseni çevresinde +90°)
					var pk := Vector3(p.z, p.y, -p.x)
					var nn := Vector3(n.z / sc.z, n.y / sc.y, -n.x / sc.x).normalized()
					st.set_normal(nn)
					if k < uv.size():
						st.set_uv(uv[k])
					st.add_vertex(pk)
	if zeglen:
		if kay_uv.is_empty():
			kay_uv = [Vector2(0.4, 0.4), Vector2(0.6, 0.4), Vector2(0.5, 0.6)]
		for ad: String in ["KayisL", "KayisR"]:
			_zeglen_or(parca_ag[ad], zx[ad], kay_uv)
	var sonuc := {}
	for ad: String in parca_ag:
		var st: SurfaceTool = parca_ag[ad]
		var am := st.commit()
		if am.get_surface_count() == 0:
			continue
		sonuc[ad] = [am, [mats.get(ad)]]
	tmp.free()
	_by_parca[key] = sonuc
	return sonuc


## G30d (madde 1; DÜZELTME 2): Anadolu/Rumeli kağnı boyunduruğu: üst ağaç (kiriş) + her boyun için ağacı delip geçen iki
## dik ZEĞLEN (yuvarlak, hafif incelen) + zeğlenlerin alt uçlarını gırtlağın altından bağlayan ince ALT BAĞ (boğaz ipi).
## G30c'de GLB'nin yassı U kayışları boyundan geniş açılıyordu: önden yüzü altıgen çerçeve gibi sarıyordu.
const ZEGLEN := true
const ZG_R_UST := 0.024          # zeğlen yarıçapı üstte (çap 4,8 cm)
const ZG_R_ALT := 0.021          # altta (çap 4,2 cm)
const ZG_PAY := 0.015            # zeğlen ile boynun yanı arası
const ZG_UST := 0.02             # zeğlenin üst ucu kirişin içinde (kirişin alt yüzü y = 0)
const ZG_ALT_PAY := 0.03         # zeğlenin alt ucu boyun kesitinin altından
const BAG_R := 0.013             # alt bağ yarıçapı (çap 2,6 cm)
const BAG_SARK := 0.025          # alt bağın ortadaki sarkması
const CIVI_Y := 0.225            # model biriminde kirişin üst yüzünün üstü (yoke_probe30d: kiriş üstü ≈ 0,21-0,22, çiviler 0,23-0,31)

## Zeğlenlerin kök uzayındaki yeri: {"KayisL"/"KayisR": {"xc": boynun ortası, "x": [iç, dış], "y0": üst, "y1": alt}}
static func _zeglen_x(aralik: float, kesit: Vector3, cx: float, girtlak := -1.0) -> Dictionary:
	var out := {}
	var yari := maxf(kesit.x, 0.08) + ZG_PAY + ZG_R_UST
	# derinlik: kirişin alt yüzünden gırtlağa (gerdan sarkığı sayılmadan; DÜZELTME 2); ölçüm yoksa kesitin %60'ı
	var D := maxf(kesit.y - girtlak, 0.15) if girtlak > 0.0 else maxf((kesit.y - kesit.z) * 0.6, 0.15)
	for ad: String in ["KayisL", "KayisR"]:
		var sg := -1.0 if ad == "KayisL" else 1.0
		var xc := sg * aralik * 0.5 + cx
		out[ad] = {"xc": xc, "x": [xc - sg * yari, xc + sg * yari], "y0": ZG_UST, "y1": -D - ZG_ALT_PAY}
	return out


## Çivi üçgenlerinin kök x kayması: {Vector3i(mi sırası, yüzey, üçgen): dx}. Kirişin üstündeki dört çivi kümesi (yan ×
## iç/dış) en yakın zeğlenin x'ine kayar (çivi = zeğlenin başı; ağacın içinden geçen çubuğun üstte görünen ucu).
static func _civi_kaydir(mis: Array, merkez: Vector3, s_boy: float, zx: Dictionary) -> Dictionary:
	var kume := {}
	var uc: Array = []
	for mi_i in mis.size():
		var mi: MeshInstance3D = mis[mi_i][0]
		var xf: Transform3D = mis[mi_i][1]
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_INDEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
			for t in range(0, ix.size() - 2, 3):
				var a := xf * v[ix[t]] - merkez
				var b := xf * v[ix[t + 1]] - merkez
				var c := xf * v[ix[t + 2]] - merkez
				if a.y < CIVI_Y or b.y < CIVI_Y or c.y < CIVI_Y:
					continue
				var cc := (a + b + c) / 3.0
				if absf(cc.z) < BY_ZINCIR_Z:
					continue                     # ortadaki kelepçe
				var g := ("KayisR" if cc.z > 0.0 else "KayisL") + ("|ic" if absf(cc.z) < BY_KAYIS else "|dis")
				var e: Array = kume.get(g, [0.0, 0])
				e[0] += cc.z
				e[1] += 1
				kume[g] = e
				uc.append([Vector3i(mi_i, si, t), g])
	var out := {}
	for e: Array in uc:
		var g: String = e[1]
		var p := g.split("|")
		var z_ort: float = float(kume[g][0]) / float(kume[g][1])
		var hedef: float = float((zx[p[0]]["x"] as Array)[0 if p[1] == "ic" else 1])
		out[e[0]] = hedef - z_ort * s_boy
	return out


## Bir boynun iki zeğleni ve alt bağı (kök uzayı) SurfaceTool'a: yuvarlak kesit (zeğlen 8, bağ 6 kenar), kayışın doku
## üçgeninden UV (uvt: 3 UV köşesi; çevre ve boy üçgenin içinde gerilir: boyuna lif)
static func _zeglen_or(st: SurfaceTool, z: Dictionary, uvt: Array) -> void:
	var xs: Array = z["x"]
	var y0: float = z["y0"]
	var y1: float = z["y1"]
	for x: float in xs:
		_boru(st, [Vector3(x, y0, 0.0), Vector3(x, (y0 + y1) * 0.5, 0.0), Vector3(x, y1 - 0.01, 0.0)], [ZG_R_UST, (ZG_R_UST + ZG_R_ALT) * 0.5, ZG_R_ALT], 8, uvt, false, true)
	# alt bağ: iki zeğlenin alt ucundan, ortada sarkık (uçları zeğlenin içinde)
	var a := Vector3(float(xs[0]), y1 + 0.012, 0.0)
	var b := Vector3(float(xs[1]), y1 + 0.012, 0.0)
	var pts: Array = []
	var rs: Array = []
	for i in 9:
		var t := i / 8.0
		pts.append(a.lerp(b, t) + Vector3(0, -BAG_SARK * 4.0 * t * (1.0 - t), 0))
		rs.append(BAG_R)
	_boru(st, pts, rs, 6, uvt, false, false)


## Çoklu nokta boyunca yuvarlak boru (kapaklar isteğe bağlı); üçgenlerin sarımı Godot önyüzüne göre (dışa bakan normal)
static func _boru(st: SurfaceTool, pts: Array, rs: Array, seg: int, uvt: Array, kapak0: bool, kapak1: bool) -> void:
	var A: Vector2 = uvt[0]
	var B: Vector2 = uvt[1]
	var C: Vector2 = uvt[2]
	var uvf := func(s: float, t: float) -> Vector2: return A + (B - A) * (0.15 + 0.35 * s) + (C - A) * (0.1 + 0.35 * t)
	var halka: Array = []
	var n := pts.size()
	var L := 0.0
	var boy: Array = [0.0]
	for i in range(1, n):
		L += (pts[i] as Vector3).distance_to(pts[i - 1])
		boy.append(L)
	for i in n:
		var p: Vector3 = pts[i]
		var d: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var u := Vector3.FORWARD if absf(d.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
		var e1 := d.cross(u).normalized()
		var e2 := d.cross(e1).normalized()
		var r: Array = []
		for k in seg + 1:
			var a := TAU * k / seg
			var nn := (e1 * cos(a) + e2 * sin(a))
			r.append([p + nn * float(rs[i]), nn, uvf.call(float(k) / seg, float(boy[i]) / maxf(L, 0.001))])
		halka.append(r)
	var tri := func(q0: Array, q1: Array, q2: Array) -> void:
		var fn := ((q1[0] as Vector3) - (q0[0] as Vector3)).cross((q2[0] as Vector3) - (q0[0] as Vector3))
		var on := (q0[1] as Vector3) + (q1[1] as Vector3) + (q2[1] as Vector3)
		var l: Array = [q0, q1, q2] if fn.dot(on) <= 0.0 else [q0, q2, q1]
		for q: Array in l:
			st.set_normal(q[1])
			st.set_uv(q[2])
			st.add_vertex(q[0])
	for i in n - 1:
		for k in seg:
			var a0: Array = halka[i][k]
			var a1: Array = halka[i][k + 1]
			var b0: Array = halka[i + 1][k]
			var b1: Array = halka[i + 1][k + 1]
			tri.call(a0, b0, a1)
			tri.call(a1, b0, b1)
	for ki in [0, n - 1]:
		if (ki == 0 and not kapak0) or (ki == n - 1 and not kapak1):
			continue
		var d: Vector3 = ((pts[mini(ki + 1, n - 1)] as Vector3) - (pts[maxi(ki - 1, 0)] as Vector3)).normalized() * (1.0 if ki > 0 else -1.0)
		var mrk: Array = [pts[ki], d, uvf.call(0.5, 0.5)]
		for k in seg:
			tri.call(mrk, [halka[ki][k][0], d, halka[ki][k][2]], [halka[ki][k + 1][0], d, halka[ki][k + 1][2]])


## Boyunduruk kökü: iki öküzün boyun kemiğini izler (yürürken boyun iner kalkar; kiriş boynun üstünde kalır). Öküzler
## sahnedeki modelli hayvanlardan parent yerelinde x ≈ ±aralık/2, z kökün ±2,5 m'sinde olanlardır; bulununca
## `boyunduruklu` olurlar (baş ±15°).
class BoyundurukKok extends Node3D:
	var aralik := 1.5
	var _ox: Array = []
	var _ara := 0
	var _taban := Vector3.ZERO           # parent yerelinde dinlenme yeri (kuruluştaki position)
	var _tamam := false
	var _kayis := {}                     # "KayisL"/"KayisR" → düğüm (bulununca saklanır)

	func _kayis_al(k: String) -> Node3D:
		var n = _kayis.get(k)
		if not is_instance_valid(n):
			n = get_node_or_null(k)
			if n != null:
				_kayis[k] = n
		return n as Node3D

	func _ready() -> void:
		_taban = position

	func _bul() -> void:
		var p := get_parent() as Node3D
		if p == null:
			return
		var bul: Array = []
		# öküzler kökün atasının altında olmayabilir (35o: yol düğümünün çocukları): sahnedeki modelli hayvanlar
		for c in get_tree().get_nodes_in_group("hayvanlar"):
			var hm := c.get_parent() as HayvanModel
			if hm == null or hm.tur != "okuz" or not hm.is_inside_tree():
				continue
			# öküzün kendi boyunduruk noktası kökün dinlenme yerinin ±aralık/2 yanında (komşu çiftin öküzü değil)
			var w := p.to_local(hm.global_transform * hm.boyunduruk_noktasi())
			var d := Vector2(absf(w.x - _taban.x) - aralik * 0.5, w.z - _taban.z).length() + absf(w.y - _taban.y) * 0.5
			if d < 0.45:
				bul.append([d, hm, signf(w.x - _taban.x)])
		bul.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		var sec: Array = []
		var yanlar := {}
		for e: Array in bul:
			if not yanlar.has(e[2]):
				yanlar[e[2]] = true
				sec.append(e[1])
		bul = sec
		if bul.size() >= 1:
			_ox = bul
			for hm: HayvanModel in _ox:
				hm.boyunduruklu = true
			_tamam = true

	func _process(_delta: float) -> void:
		# arada yeniden eşleştirir (konvoy ilk karelerde yerine oturmadan herkes kökteydi)
		_ara += 1
		if _ara % (15 if not _tamam else 90) == 1:
			_bul()
		if not _tamam:
			return
		var p := get_parent() as Node3D
		var top := Vector3.ZERO
		var yan := 0.0
		var n := 0
		var yer := {}                    # öküz → boynunun parent yerelindeki o anki yeri (aşağıda kayış da kullanır)
		for hm: HayvanModel in _ox:
			if not is_instance_valid(hm) or not hm.is_inside_tree():
				continue
			# kemiğin dinlenme yerinden kayması (öküzün yerelinde) → parent yereline
			var d := hm.boyun_kemik_yerel() - hm.boyun_kemik_dinlenme()
			var w := hm.global_transform * (hm.boyunduruk_noktasi() + d)
			var wp := p.to_local(w)
			yer[hm] = wp
			top += wp
			# G30c: boynun yana salınımı da (iki öküzün ortalaması; kayış yürürken boynun yanına giriyordu)
			var sap := wp - p.to_local(hm.global_transform * hm.boyunduruk_noktasi())
			yan += sap.x
			n += 1
		if n == 0:
			return
		var hedef := top / n
		hedef.x = _taban.x + yan / n
		# G30c: yatan öküzde boyunduruk 4 cm yukarıda kalır (alt çıta gerdanın altından dolandığı için yatınca yere değiyordu)
		var yk := 0.0
		for hm: HayvanModel in _ox:
			if is_instance_valid(hm):
				yk = maxf(yk, float(hm.get("_yat_k")))
		# G30d: yatan öküzde kiriş boynun üstüne iner (alt bağ gırtlakta, yerden uzak; G30c +4 cm kalkıyordu, kiriş boynun
		# 11-12 cm üstündeydi)
		var kalk := BY_YAT_KALK * yk
		hedef.y += kalk
		position = hedef
		# G30c: her kayış (U) kendi öküzünün boynunu izler (kökten farkı: iki öküz ayrı salınır; kiriş ortalamada kalır)
		for hm: HayvanModel in _ox:
			if not is_instance_valid(hm) or not hm.is_inside_tree():
				continue
			var w2: Vector3 = yer[hm]
			var ks := _kayis_al("KayisR" if w2.x > _taban.x else "KayisL")
			if ks:
				var fark := w2 - hedef
				ks.position = Vector3(fark.x - (aralik * 0.5 * signf(w2.x - _taban.x)), clampf(fark.y + kalk, -0.08, 0.08), 0.0)


# ================================================================ ölçüm (model başına bir kez)

## Ölçümün diskteki yeri (kalabalığın önbellek klasörü): her açılışta model başına bütün köşe ve üçgenler GDScript'te yeniden
## geziliyordu. Anahtar bu betiğin özeti ve modelin baytı (HayvanPisir.tuz gibi): biri değişince yeniden ölçülür. Boş: diske
## yazılamaz (katalogda yok). HAYVANPROFIL ölçüm sırasında döküm yazar: o zaman hep ölçülür
const KodImza := preload("res://scripts/veri/kod_imza.gd")
static func _olcum_yolu(p_ad: String) -> String:
	var f := "res://scripts/npc/hayvan_model.gd"
	var oz := FileAccess.get_md5(f if FileAccess.file_exists(f) else f + "c")      # dağıtılan sürümde betik ikili (.gdc)
	var bayt := int((GModel.katalog().get(p_ad, {}) as Dictionary).get("bayt", 0))
	if oz == "" or bayt <= 0 or OS.has_environment("HAYVANPROFIL"):
		return ""
	return "user://crowd_cache/olcum_%s.bin" % ("%s|%s|%d|%s|%s" % [p_ad, oz, bayt, IceIz.iz(DIZIN % p_ad), Engine.get_version_info()["string"]]).md5_text()


static func _olcum_oku(p_ad: String) -> Dictionary:
	var y := KodImza.oku_yolu(_olcum_yolu(p_ad))
	if y == "" or not FileAccess.file_exists(y):
		return {}
	var f := FileAccess.open(y, FileAccess.READ)
	if f == null or f.get_length() < 64:
		return {}
	var v = f.get_var()
	return v if v is Dictionary and (v as Dictionary).has("yan_tab") and (v as Dictionary).has("dz_kesit") else {}


## Önce geçici dosyaya, sonra yerine (Crowd._to_disk gibi: koşut oyunlar yarım dosya okumasın). kose: ölçülen köşe sayısı;
## yarım yüklenmiş kaynakta 0 olur, öyle ölçüm saklanmaz
static func _olcum_yaz(p_ad: String, o: Dictionary, kose: int) -> void:
	var y := _olcum_yolu(p_ad)
	if y == "" or kose <= 0 or IceIz.yeni(DIZIN % p_ad) or not o.has("yan_tab") or not o.has("dz_kesit"):
		return
	DirAccess.make_dir_recursive_absolute(y.get_base_dir())
	var gec := "%s.%d.tmp" % [y, OS.get_process_id()]
	var f := FileAccess.open(gec, FileAccess.WRITE)
	if f == null:
		return
	f.store_var(o)
	var tamam := f.get_error() == OK
	f.close()
	if tamam:
		DirAccess.rename_absolute(gec, y)
	else:
		DirAccess.remove_absolute(gec)


## OLC: model kökü uzayında (derili, o anki poz) ölçümler; iskelet uzayı ağ uzayından kaymış olabilir (Tripo: kök
## kemiği dönük, iskelet ayak hizasında), bu yüzden her şey CPU derilemesiyle kök uzayına çevrilir.
## {ileri: ±1 (başın z işareti), cidago, eyer, taban (dört ayak yerde karesinde en alçak köşe), on_z, arka_z (model br.),
##  anim, uzunluk, kayma (model br/sn), dur_t, ayak: [kemik], bas, sirt, kuyruk: [kemik], bacak: {zincir: [kemik]},
##  on/arka: [zincir], agiz (iskelet uzayı, bağ pozu), agiz_b}
static func olcum(p_ad: String, _inst: Node3D = null) -> Dictionary:
	if _olc.has(p_ad):
		return _olc[p_ad]
	var saklanan := _olcum_oku(p_ad)
	if not saklanan.is_empty():
		_olc[p_ad] = saklanan
		return saklanan
	var o := {"ileri": 1.0, "cidago": 1.0, "eyer": 1.0, "taban": 0.0, "on_z": 0.3, "arka_z": -0.3, "anim": "", "uzunluk": 1.0,
		"kayma": 0.3, "dur_t": 0.0, "bas": [], "sirt": [], "kuyruk": [], "bacak": {}, "on": [], "arka": [], "ayak": [], "agiz_b": -1}
	var inst := SahneAc.ornek(DIZIN % p_ad)
	var sk := _ilk(inst, "Skeleton3D") as Skeleton3D
	var a := _ilk(inst, "AnimationPlayer") as AnimationPlayer
	if sk == null:
		_olc[p_ad] = o
		inst.free()
		return o
	var kok_inv := zincir_xf(sk, inst)      # iskelet → kök (ağaç dışı)
	# zincirler (Godot ':' → '_': "tripo::Head_0" → "tripo__Head_0")
	var zin := {}
	for i in sk.get_bone_count():
		var k := sk.get_bone_name(i).trim_prefix("tripo__").trim_prefix("tripo::")
		var z := k.rstrip("0123456789").trim_suffix("_")
		if not zin.has(z):
			zin[z] = []
		(zin[z] as Array).append(i)
	o["bas"] = zin.get("Head", [])
	o["sirt"] = zin.get("Spine", [])
	o["kuyruk"] = zin.get("Tail", [])
	var bacak := {}
	for z: String in zin:
		if z.contains("Limb"):
			bacak[z] = zin[z]
	o["bacak"] = bacak
	# animasyon: dört ayak yerde karesi
	var an: Animation = null
	var izl: Array = []
	if a and a.get_animation_list().size() > 0:
		o["anim"] = a.get_animation_list()[0]
		an = a.get_animation(o["anim"])
		o["uzunluk"] = an.length
		izl = iz_listesi(sk, an)
	var ayaklar: Array = []
	var zin_ad: Array = []
	for z: String in bacak:
		ayaklar.append((bacak[z] as Array)[-1])
		zin_ad.append(z)
	o["ayak"] = ayaklar
	# HİZA: Tripo modelinin gövde ekseni +Z'ye hizalı değil (öküz ~24°, at ~12° dönük; ön ve arka toynak çiftinin ortası
	# farklı x'te). Dinlenme pozunda ön çift (başa en yakın iki ayak) ve arka çiftin ortaları bulunur; model bu eksen
	# +Z olacak ve iki ortanın ortası x = z = 0'a gelecek biçimde döndürülüp kaydırılır. Bundan sonra her ölçü hizalı uzayda.
	sk.reset_bone_poses()
	var G0 := kuresel(sk)
	var bas_p := Vector3(0, 0, 1)
	if not (o["bas"] as Array).is_empty():
		bas_p = kok_inv * G0[(o["bas"] as Array)[-1]].origin
	var sira: Array = []
	for j in ayaklar.size():
		var pj := kok_inv * G0[ayaklar[j]].origin
		sira.append([Vector2(pj.x - bas_p.x, pj.z - bas_p.z).length(), j, pj])
	sira.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var on: Array = []
	var arka: Array = []
	var Fc := Vector3.ZERO
	var Hc := Vector3.ZERO
	for i in sira.size():
		var j: int = sira[i][1]
		if i < mini(2, sira.size() - 1):
			on.append(zin_ad[j])
			Fc += sira[i][2]
		else:
			arka.append(zin_ad[j])
			Hc += sira[i][2]
	Fc /= maxf(on.size(), 1)
	Hc /= maxf(arka.size(), 1)
	var eks := Vector2(Fc.x - Hc.x, Fc.z - Hc.z)
	if eks.length() < 0.05:
		eks = Vector2(bas_p.x, bas_p.z)
	var yaw := atan2(eks.x, eks.y)
	var hb := Basis(Vector3.UP, -yaw)
	var orta := hb * ((Fc + Hc) * 0.5)
	var hiza := Transform3D(hb, Vector3(-orta.x, 0.0, -orta.z))
	o["hiza"] = hiza
	o["hiza_yaw"] = rad_to_deg(yaw)
	kok_inv = hiza * kok_inv
	o["ileri"] = 1.0
	var ileri := 1.0
	o["on"] = on
	o["arka"] = arka
	var N := 48
	var iz: Array = []            # kare → [ayak kök uzayı konumları]
	if an:
		for f in N + 1:
			anim_uygula(sk, an, izl, an.length * f / N)
			var satir: Array = []
			for b: int in ayaklar:
				satir.append(kok_inv * kemik_kuresel(sk, b).origin)
			iz.append(satir)
		var miny: Array = []
		var maxy: Array = []
		for j in ayaklar.size():
			var lo := INF
			var hi := -INF
			for f in N + 1:
				lo = minf(lo, (iz[f][j] as Vector3).y)
				hi = maxf(hi, (iz[f][j] as Vector3).y)
			miny.append(lo)
			maxy.append(hi)
		var best := INF
		var bt := 0.0
		for f in N:
			var en := 0.0
			for j in ayaklar.size():
				en = maxf(en, (iz[f][j] as Vector3).y - float(miny[j]))
			if en < best:
				best = en
				bt = an.length * f / N
		o["dur_t"] = bt
		o["dur_kalkik"] = best
	# Durma pozu = modelin dinlenme (bağ) pozu: Tripo'nun ayakta duran özgün hâli (ön ayarlı yürüyüş tırıs benzeri;
	# dört ayağın birden yerde olduğu kare yok, en iyisinde bir ayak 4-9 cm havada). Ölçüler bu pozda.
	sk.reset_bone_poses()
	var G := kuresel(sk)
	# ön/arka çift z'si (hizalı uzayda; çift ortalarının z'si)
	var oz := 0.0
	var az := 0.0
	for z: String in on:
		oz += (kok_inv * G[(bacak[z] as Array)[-1]].origin).z
	for z: String in arka:
		az += (kok_inv * G[(bacak[z] as Array)[-1]].origin).z
	# ayak kemiğinin dinlenme pozunda yerden yüksekliği (model birimi; taban sonra çıkarılır): toynak teması
	var ayak_y: Array = []
	for b: int in ayaklar:
		ayak_y.append((kok_inv * G[b].origin).y)
	o["ayak_y"] = ayak_y
	# G30b: adsız kuyruk kemikleri (Tail zinciri olmayan modellerde: sağrının gerisindeki adsız `bone_n` zinciri). Yatışta
	# kuyruk yere uzanır (sarkık kalınca ucu zemine gömülüyordu)
	if (o["kuyruk"] as Array).is_empty():
		var kq: Array = []
		var az0 := INF
		for z: String in arka:
			az0 = minf(az0, (kok_inv * G[(bacak[z] as Array)[0]]).origin.z)
		for i in sk.get_bone_count():
			var nm := sk.get_bone_name(i).trim_prefix("tripo__").trim_prefix("tripo::")
			if not nm.begins_with("bone"):
				continue
			var pp := (kok_inv * G[i]).origin
			if az0 < INF and pp.z < az0 - 0.02 and pp.y > float(o.get("taban", 0.0)) + 0.3:
				kq.append([pp.y, i])
		kq.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		var kl: Array = []
		for e: Array in kq:
			kl.append(e[1])
		o["kuyruk_adsiz"] = kl
	o["on_z"] = oz / maxf(on.size(), 1) if not on.is_empty() else 0.3
	o["arka_z"] = az / maxf(arka.size(), 1) if not arka.is_empty() else -0.3
	# derili köşeler (kök uzayı, durma karesi): taban, cidago, eyer, ağız
	var bas_set := {}
	for b: int in o["bas"]:
		bas_set[b] = true
	# G30b: bacak zincirlerinin kemikleri (karın: bacak ve baş dışı en alçak köşe; yatışta gövdenin inişi)
	var bacak_set := {}
	for z: String in bacak:
		for b: int in bacak[z]:
			bacak_set[b] = true
	var karin := INF
	var karin_l: Array = []
	var oz_: float = o["on_z"]
	var az_: float = o["arka_z"]
	var L := absf(oz_ - az_)
	var taban := INF
	var cid := 0.0
	var agiz := Vector3(0, 0, -100.0 * ileri)
	var agiz_b := -1
	var agiz_yerel := Vector3.ZERO
	var profil := PackedFloat32Array()
	profil.resize(40)
	profil.fill(-INF)
	# derili ağın dinlenme pozundaki gerçek kutusu (iskelet = ağ düğümü uzayı): custom_aabb (görünürlük, kum kutusu)
	var kok_ters := kok_inv.affine_inverse()
	var ab_sk := AABB()
	var boyun_prof := PackedFloat32Array()
	boyun_prof.resize(40)
	boyun_prof.fill(-INF)
	var tum := PackedVector3Array()          # G30b: bütün derili köşeler (hizalı kök uzayı): boyun kesiti
	var eksik := false                       # yüzeyi boş gelen (yarım yüklenmiş) model: ölçüm diske yazılmaz
	# W17B: bütün üçgenler (üçer köşe, hizalı kök uzayı) ve üç köşesi de baş zincirinde mi: ağız kesiti (gem halkası), eyer
	# kaşının inceltilmesi ve dizgin kesiti (_dizgin_kesit) bunlardan
	var ucg := PackedVector3Array()
	var ucg_bas := PackedByteArray()
	# W17B: köşenin ilk dört kemik ağırlığı (tum ile koşut; baş zinciri ve ataları dışındaki kemik -1: kürek, bacak, kuyruk):
	# dizgin kesitinin istasyon kemikleri
	var tum_b := PackedInt32Array()
	var tum_w := PackedFloat32Array()
	var bas_ata := {}
	for b: int in o["bas"]:
		var pa := sk.get_bone_parent(b)
		while pa >= 0 and not bas_ata.has(pa):
			bas_ata[pa] = true
			pa = sk.get_bone_parent(pa)
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var skin := mi.skin
		var bind_bone: Array = []
		var bx: Array[Transform3D] = []
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(skin.get_bind_name(b))
			bind_bone.append(bi)
			bx.append(kok_inv * G[maxi(bi, 0)] * skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA tam136/tam139; G30 tam paketi)
			if arr.size() <= Mesh.ARRAY_WEIGHTS or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array) \
					or not (arr[Mesh.ARRAY_BONES] is PackedInt32Array) or not (arr[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array):
				eksik = true
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			var sv := PackedVector3Array()
			sv.resize(v.size())
			var s_bas := PackedByteArray()
			s_bas.resize(v.size())
			for k in v.size():
				var p := Vector3.ZERO
				var top := 0.0
				var bw := -1.0
				var bb := 0
				for j in bpv:
					var w := we[k * bpv + j]
					if w > 0.0:
						p += (bx[bo[k * bpv + j]] * v[k]) * w
						top += w
					if w > bw:
						bw = w
						bb = bo[k * bpv + j]
				if top <= 0.0:
					continue
				p /= top
				sv[k] = p
				tum.append(p)
				var psk := kok_ters * p
				ab_sk = AABB(psk, Vector3.ZERO) if ab_sk.size == Vector3.ZERO and ab_sk.position == Vector3.ZERO else ab_sk.expand(psk)
				taban = minf(taban, p.y)
				var kem: int = bind_bone[bb] if bb < bind_bone.size() else -1
				s_bas[k] = 1 if bas_set.has(kem) else 0
				for j in 4:
					var kj := -1
					var wj := 0.0
					if j < bpv and we[k * bpv + j] > 0.0 and bo[k * bpv + j] < bind_bone.size():
						kj = bind_bone[bo[k * bpv + j]]
						wj = we[k * bpv + j]
						if not (bas_set.has(kj) or bas_ata.has(kj)):
							kj = -1
					tum_b.append(kj)
					tum_w.append(wj)
				if not bas_set.has(kem) and not bacak_set.has(kem):
					karin = minf(karin, p.y)
					karin_l.append(p)
				if bas_set.has(kem):
					if p.z * ileri > agiz.z * ileri:
						agiz = p
						agiz_b = kem
						# ağız noktası baş kemiğinin yerelinde (kemikle birlikte oynar)
						agiz_yerel = (kok_inv * G[kem]).affine_inverse() * p
					continue
				if absf(p.z - oz_) < L * 0.06:
					cid = maxf(cid, p.y)
			# Orta hat profilleri üçgenlerden (köşe seyrek: x = 0 düşey hattının üçgenlerle kesişiminin en yükseği)
			#  - ön profil (ön çiftin %10 L gerisinden %60 L önüne; baş dahil): hörgüç, boyun çukuru, baş
			#  - sırt profili (ön çiftten sağrıya; baş hariç): eyerin ön/arka kaşı ve oturma çukuru
			var ixs: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			for t in range(0, ixs.size() - 2, 3):
				var ta: Vector3 = sv[ixs[t]]
				var tb: Vector3 = sv[ixs[t + 1]]
				var c3: Vector3 = sv[ixs[t + 2]]
				ucg.append(ta)
				ucg.append(tb)
				ucg.append(c3)
				ucg_bas.append(1 if s_bas[ixs[t]] == 1 and s_bas[ixs[t + 1]] == 1 and s_bas[ixs[t + 2]] == 1 else 0)
				if minf(ta.x, minf(tb.x, c3.x)) > 0.0 or maxf(ta.x, maxf(tb.x, c3.x)) < 0.0:
					continue
				var zmin := minf(ta.z, minf(tb.z, c3.z))
				var zmax := maxf(ta.z, maxf(tb.z, c3.z))
				var bas_tri := s_bas[ixs[t]] == 1 and s_bas[ixs[t + 1]] == 1 and s_bas[ixs[t + 2]] == 1
				for i in 40:
					var zb := oz_ - L * 0.1 + L * 0.7 * (i + 0.5) / 40.0
					if zb >= zmin and zb <= zmax:
						var yy := _ucgen_y(ta, tb, c3, zb)
						if yy > -INF:
							boyun_prof[i] = maxf(boyun_prof[i], yy)
					if not bas_tri and absf(az_ - oz_) > 0.01:
						var zs := lerpf(oz_, az_, (i + 0.5) / 40.0)
						if zs >= zmin and zs <= zmax and i >= 4 and i <= 37:
							var y2 := _ucgen_y(ta, tb, c3, zs)
							if y2 > -INF:
								profil[i] = maxf(profil[i], y2)

	o["taban"] = taban if taban < INF else 0.0
	o["karin"] = (karin - float(o["taban"])) if karin < INF else 0.0
	# G30b: karın çizgisi (gövdenin ön ve arka bacak arasındaki alt yüzü; sarkık gerdan/kese sayılmaz): bu bölgedeki gövde
	# köşelerinin y'sinin %8'lik dilimi. Yatışta gövde bu kadar iner (en alçak köşeyle inmek gövdeyi havada bırakıyordu).
	var ky: Array = []
	for q: Vector3 in karin_l:
		if q.z > float(o["arka_z"]) * 0.8 and q.z < float(o["on_z"]) * 0.8:
			ky.append(q.y)
	ky.sort()
	if ky.size() > 20:
		o["karin"] = float(ky[int(ky.size() * 0.08)]) - float(o["taban"])
	o["ab_iskelet"] = ab_sk
	o["cidago"] = (cid - float(o["taban"])) if cid > 0.0 else 1.0
	# Eyer (oturma) noktası: sırt profilinde ön bacak ile sağrı arasının %20-75'inde en yüksek iki tepe (ön/arka kaş) arasındaki
	# en alçak nokta; tepe yoksa (eyersiz) profilin %45'i
	var ey_u := 0.45
	var ey_y := -INF
	# seyrek orta hat: bölmeye yalnız karın köşesi düşmüş olabilir (ortancanın %85'inin altı boş sayılır)
	var gecerli: Array = []
	for i in 40:
		if profil[i] > -INF:
			gecerli.append(profil[i])
	gecerli.sort()
	var ortanca: float = gecerli[gecerli.size() / 2] if not gecerli.is_empty() else 0.0
	for i in 40:
		if profil[i] < ortanca * 0.85:
			profil[i] = -INF
	var t1 := -1
	var t2 := -1
	for i in range(8, 30):
		if profil[i] > -INF and (t1 < 0 or profil[i] > profil[t1]):
			t1 = i
	for i in range(8, 30):
		if absi(i - t1) >= 4 and profil[i] > -INF and (t2 < 0 or profil[i] > profil[t2]):
			t2 = i
	if t1 >= 0 and t2 >= 0:
		var a0 := mini(t1, t2)
		var a1 := maxi(t1, t2)
		var en := INF
		for i in range(a0 + 1, a1):
			if profil[i] > -INF and profil[i] < en:
				en = profil[i]
				ey_u = (i + 0.5) / 40.0
		ey_y = en if en < INF else maxf(profil[t1], profil[t2])
	else:
		ey_y = profil[18] if profil[18] > -INF else cid
	o["eyer_u"] = ey_u
	# Boyunduruk yeri: ön profilde hörgücün/cidagonun (ilk %40'taki en yüksek) önündeki boyun çukuru: hörgüçten sonra,
	# profil hörgüç yüksekliğinin %70'inin üstünde kaldığı sürece en alçak bölme (baş alçakta tutulsa da boynun üstü)
	var hm_i := -1
	for i in 16:
		if boyun_prof[i] > -INF and (hm_i < 0 or boyun_prof[i] > boyun_prof[hm_i]):
			hm_i = i
	if hm_i >= 0:
		var son := hm_i
		for i in range(hm_i + 1, 40):
			if boyun_prof[i] == -INF:
				continue
			if boyun_prof[i] < boyun_prof[hm_i] * 0.7:
				break
			son = i
		var en := hm_i
		for i in range(hm_i + 1, son + 1):
			if boyun_prof[i] > -INF and boyun_prof[i] <= boyun_prof[en]:
				en = i
		# çukur yoksa (boyun hörgüçten başa sürekli iniyor: boğa duruşu, baş alçakta) boynun ortası: hörgüçten başa inişin %40'ı
		if en == son and son > hm_i:
			var hedef_y: float = boyun_prof[hm_i] - (boyun_prof[hm_i] - boyun_prof[son]) * 0.4
			for i in range(hm_i + 1, son + 1):
				if boyun_prof[i] > -INF and boyun_prof[i] <= hedef_y:
					en = i
					break
		var zb := oz_ - L * 0.1 + L * 0.7 * (en + 0.5) / 40.0
		o["boyun"] = Vector2(zb, boyun_prof[en] - float(o.get("taban", 0.0)))
		o["boyun_i"] = en
		o["hm_i"] = hm_i
		o["boyun_kesit"] = _boyun_kesit(tum, zb, L, float(o.get("taban", 0.0)))
	o["boyun_prof"] = boyun_prof
	o["boyun_z0"] = oz_ - L * 0.1
	o["boyun_dz"] = L * 0.7 / 40.0
	# G30b BOYUNDURUK YERİ: boynun en ince yeri, ön bacakların önünde ensenin (baş zincirinin ikinci kemiği) gerisinde
	# (aralığın %35..%85'i). G30 hörgüç profilinden seçiyordu: kiriş omuzda/hörgüçte kalıyor, kesit omuz genişliğinde
	# (0,8 m) ölçülüyordu (sahip_07: kiriş hörgüce giriyor).
	var basz: Array = o["bas"]
	if basz.size() >= 2 and not tum.is_empty():
		var ense := (kok_inv * G[basz[1]]).origin
		# G30c: aralığın %30..%60'ı (omza yakın boyun; %85'e kadar aranınca kiriş yanağın gerisine, kollar yüzü çerçeveleyen
		# "L" kancalara düşüyordu)
		var z0 := oz_ + (ense.z - oz_) * 0.30
		var z1 := oz_ + (ense.z - oz_) * 0.60
		if z1 > z0 + 0.02:
			var en_z := (z0 + z1) * 0.5
			var en_w := INF
			for i in 12:
				var zc := lerpf(z0, z1, (i + 0.5) / 12.0)
				var k := _boyun_kesit(tum, zc, L * 0.5, 0.0)
				if OS.has_environment("HAYVANPROFIL"):
					print("BOYUNKESIT %s z=%.3f yari=%.3f ust=%.3f alt=%.3f" % [p_ad, zc, k.x, k.y, k.z])
				if k.x > 0.0 and k.x < en_w:
					en_w = k.x
					en_z = zc
			var ks := _boyun_kesit(tum, en_z, L, float(o.get("taban", 0.0)))
			o["boyun_kesit"] = ks
			o["boyun"] = Vector2(en_z, ks.y)
			o["boyun_cx"] = _boyun_cx(tum, en_z, L)
			o["boyun_girtlak"] = _boyun_girtlak(tum, en_z, L, float(o.get("taban", 0.0)))
	if OS.has_environment("HAYVANPROFIL"):
		var ps2 := ""
		for i in 40:
			ps2 += " %.2f" % boyun_prof[i]
		print("HAYVANBOYUN %s hm=%d boyun=%s:%s" % [p_ad, hm_i, o.get("boyun"), ps2])
	o["eyer"] = (ey_y - float(o["taban"])) if ey_y > -INF else o["cidago"]
	o["profil"] = profil
	if OS.has_environment("HAYVANPROFIL"):
		var ps := ""
		for i in 40:
			ps += " %.2f" % profil[i]
		print("HAYVANPROFIL %s t1=%d t2=%d u=%.2f:%s" % [p_ad, t1, t2, ey_u, ps])
	o["agiz"] = agiz
	o["agiz_b"] = agiz_b
	o["agiz_yerel"] = agiz_yerel
	# W17B EYER KAŞI (binicinin yumruk hedefi: GDeri._dizgin_hedef): sırt profilinin öndeki tepesi, çevresinde (±3 bölme)
	# ince adımla yeniden. 40 bölmelik profilde tepe aranan aralığın dışında kalabiliyor: at_sipahi'nin kaşı z 0,38'de
	# (8. bölmenin önünde), 8. bölmeden okunan kaş 3,5 cm alçak ve 3 cm gerideydi
	if t1 >= 0 and t2 >= 0:
		var zk := lerpf(oz_, az_, (mini(t1, t2) + 0.5) / 40.0)
		var bw := L / 40.0
		var kas := Vector2(zk, -INF)
		for i in ucg_bas.size():
			var ka := ucg[i * 3]
			var kb := ucg[i * 3 + 1]
			var kc := ucg[i * 3 + 2]
			if ucg_bas[i] == 1:
				continue
			# orta hattın ±%3,5 L'sindeki (±4 cm) köşeler de: sultan atının kaşının tepesi ortanın 2 cm yanında, orta hattan
			# 2,4 cm yüksek
			for kv: Vector3 in [ka, kb, kc]:
				if absf(kv.x) < L * 0.035 and absf(kv.z - zk) < bw * 3.0 and kv.y > kas.y:
					kas = Vector2(kv.z, kv.y)
			if minf(ka.x, minf(kb.x, kc.x)) > 0.0 or maxf(ka.x, maxf(kb.x, kc.x)) < 0.0:
				continue
			var z_lo := minf(ka.z, minf(kb.z, kc.z))
			var z_hi := maxf(ka.z, maxf(kb.z, kc.z))
			if z_hi < zk - bw * 3.0 or z_lo > zk + bw * 3.0:
				continue
			for s in 25:
				var zz := zk - bw * 3.0 + bw * 6.0 * s / 24.0
				if zz >= z_lo and zz <= z_hi:
					var yy := _ucgen_y(ka, kb, kc, zz)
					if yy > kas.y:
						kas = Vector2(zz, yy)
		if kas.y > -INF:
			o["on_kas"] = kas
	# W17B GEM: ağız ucunun gerisindeki baş üçgenleri (gem halkası ağzın yan yüzünde: gem_konumu) ve ağız kemiğinin
	# dinlenme pozu (halka kemiğin yerelinde: baş dönünce halka ağızla birlikte döner)
	if agiz_b >= 0:
		o["agiz_kem0"] = kok_inv * G[agiz_b]
		var au := PackedVector3Array()
		for i in ucg_bas.size():
			if ucg_bas[i] == 1 and maxf(ucg[i * 3].z, maxf(ucg[i * 3 + 1].z, ucg[i * 3 + 2].z)) > agiz.z - L * 0.15:
				au.append(ucg[i * 3])
				au.append(ucg[i * 3 + 1])
				au.append(ucg[i * 3 + 2])
		o["agiz_ucg"] = au
	o["dz_kesit"] = _dizgin_kesit(ucg, o, G, kok_inv, L, tum, tum_b, tum_w)
	# kayma: duruş evresi = ayağın gövdeye göre GERİ gittiği evre (ön önden arkaya; yerdeki ayak gövde ilerledikçe geride
	# kalır). Hız = o evredeki geri gidişin ortalaması (bütün ayaklar). Önayar yürüyüşte ayak yalnız 4-8 cm kalkar; y'ye göre
	# duruş kestirimi salınımın parçalarını da sayıyordu.
	if an:
		var yol := 0.0
		var sure := 0.0
		for j in ayaklar.size():
			for f in N:
				var p0: Vector3 = iz[f][j]
				var p1: Vector3 = iz[f + 1][j]
				var dz := (p1.z - p0.z) * ileri
				if dz < 0.0:
					yol += -dz
					sure += an.length / N
		o["kayma"] = maxf(yol / maxf(sure, 0.001), 0.02)
		# Yol–zaman tablosu (ayak kilidi): her an EN ALÇAKTAKİ ayak (yere basan çapraz çift) gövdeye göre geri gittiği kadar
		# gövde ilerlemiş sayılır. Oyunda gövdenin aldığı yol bu tablodan animasyon zamanına çevrilir: basan ayak yerde durur
		# (sabit hızlı oynatmada ön ayarlı klipte basan ayağın hızı adım içinde iki kat değişiyor, adımda 10-30 cm kayıyordu).
		var M := 240
		var dts := an.length / M
		var konum: Array = []
		for f in M + 1:
			anim_uygula(sk, an, izl, an.length * f / M)
			var satir: Array = []
			for b: int in ayaklar:
				satir.append(kok_inv * kemik_kuresel(sk, b).origin)
			konum.append(satir)
		# ayağın kendi yükseklik aralığına göre (ön toynak kemiği arkadakinden yüksekte olabilir): 0 = en alçak, 1 = en yüksek
		var ay_lo: Array = []
		var ay_hi: Array = []
		for j in ayaklar.size():
			var lo_ := INF
			var hi_ := -INF
			for f in M + 1:
				lo_ = minf(lo_, (konum[f][j] as Vector3).y)
				hi_ = maxf(hi_, (konum[f][j] as Vector3).y)
			ay_lo.append(lo_)
			ay_hi.append(maxf(hi_, lo_ + 0.001))
		o["ay_lo"] = ay_lo
		o["ay_hi"] = ay_hi
		var Sx := PackedFloat32Array()
		Sx.append(0.0)
		var taban_hiz := float(o["kayma"]) * 0.15
		for f in M:
			var j0 := 0
			var lo := INF
			for j in ayaklar.size():
				var yy: float = ((konum[f][j] as Vector3).y + (konum[f + 1][j] as Vector3).y) * 0.5
				yy = (yy - float(ay_lo[j])) / (float(ay_hi[j]) - float(ay_lo[j]))
				if yy < lo:
					lo = yy
					j0 = j
			var v := -((konum[f + 1][j0] as Vector3).z - (konum[f][j0] as Vector3).z) * ileri / dts
			Sx.append(Sx[f] + maxf(v, taban_hiz) * dts)
		o["yol"] = Sx
		o["yol_top"] = Sx[M]
		# Yanal düzeltme: ön ayarlı klipte basan ayak gövdeye göre yana da salınıyor (adımda 5-10 cm yana kayma). Her
		# bacağın üst kemiği kök uzayının ileri ekseni çevresinde döndürülür: ayağın x'i, o ayağın yere bastığı evredeki
		# ortalama x'te kalır (açı = −dx / bacak boyu). Tablo M+1 örnek, bacak başına.
		var yan_tab: Array = []
		for j in ayaklar.size():
			var xs := 0.0
			var ns := 0.0
			for f in M + 1:
				# yalnız en alçak iki ayaktan biriyse (çapraz çift birlikte basar)
				var alt_say := 0
				var hj := ((konum[f][j] as Vector3).y - float(ay_lo[j])) / (float(ay_hi[j]) - float(ay_lo[j]))
				for k in ayaklar.size():
					if ((konum[f][k] as Vector3).y - float(ay_lo[k])) / (float(ay_hi[k]) - float(ay_lo[k])) < hj:
						alt_say += 1
				if alt_say <= 1:
					xs += (konum[f][j] as Vector3).x
					ns += 1.0
			var xm := xs / maxf(ns, 1.0)
			var ust: int = (bacak[bacak.keys()[j]] as Array)[0]
			anim_uygula(sk, an, izl, float(o["dur_t"]))
			var Lb := (kok_inv * kemik_kuresel(sk, ust).origin).distance_to(kok_inv * kemik_kuresel(sk, ayaklar[j]).origin)
			var tab := PackedFloat32Array()
			for f in M + 1:
				tab.append(-((konum[f][j] as Vector3).x - xm) / maxf(Lb, 0.05))
			yan_tab.append([ust, tab])
		o["yan_tab"] = yan_tab
	print("HAYVANOLC %s yaw=%.1f ileri=%+d cidago=%.3f eyer=%.3f taban=%.3f on_z=%.3f arka_z=%.3f kayma=%.3f anim=%.2f dur_t=%.2f kalkik=%.3f on=%s arka=%s bas=%d sirt=%d kuyruk=%d" % [
		p_ad, float(o.get("hiza_yaw", 0.0)), int(o["ileri"]), o["cidago"], o["eyer"], o["taban"], o["on_z"], o["arka_z"], o["kayma"], o["uzunluk"], o["dur_t"],
		float(o.get("dur_kalkik", 0.0)), on, arka, (o["bas"] as Array).size(), (o["sirt"] as Array).size(), (o["kuyruk"] as Array).size()])
	_olc[p_ad] = o
	_olcum_yaz(p_ad, o, 0 if eksik else tum.size())
	inst.free()
	return o


## G30b boyun kesiti (boyunduruğun kayışları): z çevresindeki (±%3 L) köşelerin yarı genişliği ve altı; üstü kirişin
## kalınlığı boyunca (±0,035 model birimi ≈ ±8 cm: kirişin yarı kalınlığı) orta şeridin en yükseği (taban çıkarılmış; model birimi):
## Vector3(yarı genişlik, üst, alt). Kayış bu kesiti sarar, kiriş üstüne oturur.
static func _boyun_kesit(tum: PackedVector3Array, z: float, L: float, taban: float) -> Vector3:
	var kg := 0.0
	var ku := -INF
	var ka := INF
	var x0 := INF
	var x1 := -INF
	for q in tum:
		if absf(q.z - z) < L * 0.03:
			kg = maxf(kg, absf(q.x))
			x0 = minf(x0, q.x)
			x1 = maxf(x1, q.x)
	# G30c: alt çıta sarkık gerdanın da ALTINDAN dolanır (G30b gırtlakta bitiriyordu: çıta gerdanın içinden geçiyordu);
	# bacak köşeleri sayılmaz (kesitin üst yüzünün %40'ının altı)
	var ust0 := -INF
	for q in tum:
		if absf(q.z - z) < L * 0.03 and absf(q.x - (x0 + x1) * 0.5) < kg * 0.5:
			ust0 = maxf(ust0, q.y)
	for q in tum:
		if absf(q.z - z) < L * 0.03 and q.y > taban + (ust0 - taban) * 0.4:
			ka = minf(ka, q.y)
	# yarı genişlik kesitin kendi ortasına göre
	if x1 > x0:
		kg = (x1 - x0) * 0.5
	# üst: kirişin oturduğu sırt çizgisi (yarı genişliğin ortasındaki köşeler; boynuz/kulak yanlarda kalır)
	for q in tum:
		if absf(q.z - z) < maxf(L * 0.03, 0.035) and absf(q.x) < kg * 0.5:
			ku = maxf(ku, q.y)
	if ku == -INF:
		return Vector3.ZERO
	return Vector3(kg, ku - taban, ka - taban)


## G30c: boyun kesitinin yatay ortası (model birimi; Tripo modelinde boyun gövde ekseninin birkaç cm yanında: kayışın bir
## kolu boyna giriyordu) ve kesitin bütün köşelerinin en alçağı (sarkık gerdan dahil: alt çıta onun altından dolanır)
static func _boyun_cx(tum: PackedVector3Array, z: float, L: float) -> float:
	var x0 := INF
	var x1 := -INF
	for q in tum:
		if absf(q.z - z) < L * 0.03:
			x0 = minf(x0, q.x)
			x1 = maxf(x1, q.x)
	return (x0 + x1) * 0.5 if x1 > x0 else 0.0


## G30d: gırtlak (boynun altı, GERDAN SARKIĞI SAYILMADAN): kesitin yan şeritlerindeki (orta hattan yarı genişliğin
## %45'inden uzak; gerdan orta hatta sarkar) köşelerin, üst yüzün %40'ının üstündekilerin en alçağı (model birimi, taban
## çıkarılmış). Boyunduruğun alt bağı buradan geçer (G30c'nin alt çıtası sarkığın altından dolanıp dize iniyordu).
static func _boyun_girtlak(tum: PackedVector3Array, z: float, L: float, taban: float) -> float:
	var x0 := INF
	var x1 := -INF
	var ust := -INF
	for q in tum:
		if absf(q.z - z) < L * 0.03:
			x0 = minf(x0, q.x)
			x1 = maxf(x1, q.x)
			ust = maxf(ust, q.y)
	if x1 <= x0:
		return -1.0
	var c := (x0 + x1) * 0.5
	var kg := (x1 - x0) * 0.5
	var g := INF
	for q in tum:
		if absf(q.z - z) < L * 0.03 and absf(q.x - c) > kg * 0.45 and q.y > taban + (ust - taban) * 0.4:
			g = minf(g, q.y)
	return g - taban if g < INF else -1.0


## W17B DİZGİN KESİTİ (Horse dizgini boynun yanından geçirir: dizgin_it). Eyer kaşının önünden gemin hizasına DZ_K
## istasyon (z düzlemi), her birinde DZ_J yükseklik bölmesi; bölmede atın ağının x aralığı, üçgenlerin düzlemle
## kesişiminden (köşeler boynun yanında seyrek: köşe tablosu boyna 4 cm giren dizgini bulamıyordu). İstasyon, dilimin
## derisinin en ağır kemiklerine bağlı (yürürken boyun iner-kalkar, yana salınır, baş döner: nokta bu kemiklerin bugünkü
## pozlarının ağırlıklı karışımından tablonun dinlenme pozuna taşınır). Hizalı kök uzayı, model birimi:
## {z0, dz, K, y0, dy, J, x: [x_en_az, x_en_çok] × K × J (boşsa INF, −INF), kem: [[kemik]], kw: [[ağırlık]], kem0: [[dinlenme pozu]]}.
## Model başına bir kez (OLC ile önbellekte). Maliyet (W17B'nin olcum eklerinin hepsi): at_sultan 88 → 112 ms, at_sipahi
## 73 → 96 ms; 13 hayvan modelinin toplamı 758 → 908 ms (eski alanlar değişmedi)
const DZ_K := 16
const DZ_J := 20
## İstasyon başına en çok bu kadar kemik (deri çoğunlukla 2-3 kemiğe bağlı; karışım dizgin_it'te nokta başına değil istasyon başına)
const DZ_KEM := 3
static func _dizgin_kesit(ucg: PackedVector3Array, o: Dictionary, G: Array[Transform3D], kok_inv: Transform3D, L: float,
		tum: PackedVector3Array, tum_b: PackedInt32Array, tum_w: PackedFloat32Array) -> Dictionary:
	if not o.has("on_kas") or int(o.get("agiz_b", -1)) < 0:
		return {}
	var kas: Vector2 = o["on_kas"]
	var ag: Vector3 = o["agiz"]
	# kaşın %4 L önünden (kaşın ön yüzü: dizgin yumruktan kaşın önüne iner) ağız ucunun %5 L gerisine (gem halkası %6 L
	# geride); yükseklik gemin %15 L altından kaşın %12 L üstüne (yumruk kaş hizasında ya da altında)
	var z0 := kas.x + L * 0.04
	var z1 := ag.z - L * 0.05
	if z1 <= z0 + L * 0.05:
		return {}
	var dz := (z1 - z0) / (DZ_K - 1)
	var y0 := ag.y - L * 0.15
	var dy := (kas.y + L * 0.12 - y0) / DZ_J
	var x := PackedFloat32Array()
	x.resize(DZ_K * DZ_J * 2)
	for i in DZ_K * DZ_J:
		x[i * 2] = INF
		x[i * 2 + 1] = -INF
	for t in ucg.size() / 3:
		var a := ucg[t * 3]
		var b := ucg[t * 3 + 1]
		var c := ucg[t * 3 + 2]
		var k0 := maxi(ceili((minf(a.z, minf(b.z, c.z)) - z0) / dz), 0)
		var k1 := mini(floori((maxf(a.z, maxf(b.z, c.z)) - z0) / dz), DZ_K - 1)
		for k in range(k0, k1 + 1):
			var zk := z0 + dz * k
			# üçgenin z = zk düzlemiyle kesişimi (iki kenarın düzlemi kestiği noktalar; (x, y))
			var u := Vector2.INF
			var v := Vector2.INF
			for e in 3:
				var p := ucg[t * 3 + e]
				var q := ucg[t * 3 + (e + 1) % 3]
				if (p.z - zk) * (q.z - zk) <= 0.0 and p.z != q.z:
					var s := (zk - p.z) / (q.z - p.z)
					var w := Vector2(lerpf(p.x, q.x, s), lerpf(p.y, q.y, s))
					if u == Vector2.INF:
						u = w
					else:
						v = w
			if v == Vector2.INF:
				continue
			var j0 := maxi(floori((minf(u.y, v.y) - y0) / dy), 0)
			var j1 := mini(floori((maxf(u.y, v.y) - y0) / dy), DZ_J - 1)
			for j in range(j0, j1 + 1):
				# parçanın bu bölmede kalan kısmının x uçları
				var xa := u.x
				var xb := v.x
				if absf(v.y - u.y) > 1e-9:
					xa = lerpf(u.x, v.x, clampf((y0 + dy * j - u.y) / (v.y - u.y), 0.0, 1.0))
					xb = lerpf(u.x, v.x, clampf((y0 + dy * (j + 1) - u.y) / (v.y - u.y), 0.0, 1.0))
				var i2 := (k * DZ_J + j) * 2
				x[i2] = minf(x[i2], minf(xa, xb))
				x[i2 + 1] = maxf(x[i2 + 1], maxf(xa, xb))
	# İstasyonun kemikleri: dilimdeki (|z - zk| ≤ dz/2, tablonun yüksekliğinde) derili köşelerin kemik ağırlıklarının toplamında
	# en ağır DZ_KEM kemik (baş zinciri ve ataları); dizgin_it noktayı bunların ağırlıklı karışımıyla (ağın derisi gibi) taşır.
	# Eskiden baş zincirinin ilk kemiğinin gerisindeki istasyonlar kemiksizdi (dinlenme pozu): yürüyüşte boynun kökü 9 cm yana
	# salınınca sağ dizgin boynun %28'inde 5,7 cm içerideydi (Fatih, sultan atı); tek baskın kemikle %18 / 0,5 cm
	var say: Array = []
	for k in DZ_K:
		say.append({})
	for i in mini(tum.size(), tum_b.size() / 4):
		var p := tum[i]
		var k := roundi((p.z - z0) / dz)
		if k < 0 or k >= DZ_K or p.y < y0 or p.y > y0 + dy * DZ_J:
			continue
		var sk: Dictionary = say[k]
		for j in 4:
			var bj := tum_b[i * 4 + j]
			if bj >= 0:
				sk[bj] = float(sk.get(bj, 0.0)) + tum_w[i * 4 + j]
	var kem: Array = []
	var kw: Array = []
	var kem0: Array = []
	for k in DZ_K:
		var sira: Array = []
		for bb: int in say[k]:
			sira.append([float(say[k][bb]), bb])
		sira.sort_custom(func(u: Array, v: Array) -> bool: return u[0] > v[0])
		sira = sira.slice(0, DZ_KEM)
		var top := 0.0
		for e: Array in sira:
			top += e[0]
		var bl := PackedInt32Array()
		var wl := PackedFloat32Array()
		var tl: Array[Transform3D] = []
		for e: Array in sira:
			bl.append(e[1])
			wl.append(e[0] / top)
			tl.append(kok_inv * G[e[1]])
		kem.append(bl)
		kw.append(wl)
		kem0.append(tl)
	return {"z0": z0, "dz": dz, "K": DZ_K, "y0": y0, "dy": dy, "J": DZ_J, "x": x, "kem": kem, "kw": kw, "kem0": kem0}


## Üçgenin (x, z) = (0, z) noktasındaki y'si (nokta üçgenin xz izdüşümünde değilse −INF)
static func _ucgen_y(a: Vector3, b: Vector3, c: Vector3, z: float) -> float:
	var v0 := Vector2(c.x - a.x, c.z - a.z)
	var v1 := Vector2(b.x - a.x, b.z - a.z)
	var v2 := Vector2(0.0 - a.x, z - a.z)
	var d00 := v0.dot(v0)
	var d01 := v0.dot(v1)
	var d02 := v0.dot(v2)
	var d11 := v1.dot(v1)
	var d12 := v1.dot(v2)
	var den := d00 * d11 - d01 * d01
	if absf(den) < 1e-12:
		return -INF
	var u := (d11 * d02 - d01 * d12) / den
	var w := (d00 * d12 - d01 * d02) / den
	if u < -1e-4 or w < -1e-4 or u + w > 1.0001:
		return -INF
	return a.y + u * (c.y - a.y) + w * (b.y - a.y)


## İskelet uzayı → kök uzayı (ata dönüşümlerinin çarpımı; ağaç dışı da)
static func zincir_xf(n: Node, kok: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var q: Node = n
	while q != null and q != kok:
		if q is Node3D:
			t = (q as Node3D).transform * t
		q = q.get_parent()
	return t


## Derili ağın o anki pozdaki köşeleri (dünya; ağaçta). Derisizse ağın köşeleri. Yarım yüklenmiş yüzeyde boş.
static func derili_koseler(mi: MeshInstance3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	if mi.mesh == null:
		return out
	var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin != null else null
	var bx: Array[Transform3D] = []
	if sk:
		var G := kuresel(sk)
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			bx.append(sk.global_transform * G[maxi(bi, 0)] * mi.skin.get_bind_pose(b))
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		if arr.size() <= Mesh.ARRAY_WEIGHTS or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if sk == null or not (arr[Mesh.ARRAY_BONES] is PackedInt32Array) or not (arr[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array):
			for q in v:
				out.append(mi.global_transform * q)
			continue
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var bpv := bo.size() / maxi(v.size(), 1)
		for k in v.size():
			var p := Vector3.ZERO
			var top := 0.0
			for j in bpv:
				var w := we[k * bpv + j]
				if w > 0.0 and bo[k * bpv + j] < bx.size():
					p += (bx[bo[k * bpv + j]] * v[k]) * w
					top += w
			if top > 0.0:
				out.append(p / top)
	return out


## Bütün kemiklerin küresel pozu (iskelet uzayı) yerel pozlardan: ağaç dışında Skeleton3D küresel pozu güncellemez
static func kuresel(sk: Skeleton3D) -> Array[Transform3D]:
	var n := sk.get_bone_count()
	var out: Array[Transform3D] = []
	out.resize(n)
	var hazir := PackedByteArray()
	hazir.resize(n)
	for b in n:
		_kuresel_b(sk, b, out, hazir)
	return out


static func _kuresel_b(sk: Skeleton3D, b: int, out: Array[Transform3D], hazir: PackedByteArray) -> Transform3D:
	if hazir[b] == 1:
		return out[b]
	var par := sk.get_bone_parent(b)
	var t := sk.get_bone_pose(b)
	if par >= 0:
		t = _kuresel_b(sk, par, out, hazir) * t
	out[b] = t
	hazir[b] = 1
	return t


## Tek kemiğin küresel pozu (ataların yerel pozlarından)
static func kemik_kuresel(sk: Skeleton3D, b: int) -> Transform3D:
	var t := Transform3D.IDENTITY
	var q := b
	while q >= 0:
		t = sk.get_bone_pose(q) * t
		q = sk.get_bone_parent(q)
	return t


## Animasyonun kemik izleri: [[kemik, tür, iz]] (konum/dönüş/ölçek izleri; ':' sonrası kemik adı)
static func iz_listesi(sk: Skeleton3D, an: Animation) -> Array:
	var out: Array = []
	for i in an.get_track_count():
		var tt := an.track_get_type(i)
		if not (tt in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]):
			continue
		var b := sk.find_bone(String(an.track_get_path(i).get_concatenated_subnames()))
		if b >= 0:
			out.append([b, tt, i])
	return out


## Animasyonu t anında kemik pozlarına uygular (AnimationPlayer'sız; ağaç dışında da)
static func anim_uygula(sk: Skeleton3D, an: Animation, izl: Array, t: float) -> void:
	for e: Array in izl:
		match int(e[1]):
			Animation.TYPE_ROTATION_3D:
				sk.set_bone_pose_rotation(e[0], an.rotation_track_interpolate(e[2], t))
			Animation.TYPE_POSITION_3D:
				sk.set_bone_pose_position(e[0], an.position_track_interpolate(e[2], t))
			Animation.TYPE_SCALE_3D:
				sk.set_bone_pose_scale(e[0], an.scale_track_interpolate(e[2], t))


# ================================================================ malzeme

## Toon + kenar ışığı + ölçekli dış hat (GDeri malzemesi gibi); don ve örtü hayvan_boya gölgelendiricisinde (desen kalır)
func _malzeme() -> void:
	var boya: Color = renk if (renk is Color and not (tur in BOYASIZ)) else Color(0, 0, 0, 0)
	var ortu_ac := ortu is Color and not (tur in BOYASIZ)
	var gece := gece_mi(self)
	var key := "%s|%s|%s|%d|%s|%d" % [ad, boya.to_html(), (ortu as Color).to_html() if ortu_ac else "-", roundi(olcek * 20.0), Props.outlines, int(gece)]
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		mi.set_meta("birlik_yok", true)       # GorselDil dokunmaz (GDeri gibi; malzeme burada kurulur)
		mi.set_meta("hayvan_model", ad)
		for si in mi.mesh.get_surface_count():
			var k := "%s|%s|%d" % [key, mi.name, si]
			var m: Material = _malz.get(k)
			if m == null:
				var src := mi.get_active_material(si) as BaseMaterial3D
				var sm := ShaderMaterial.new()
				sm.shader = _shader()
				sm.set_shader_parameter("doku", src.albedo_texture if src else null)
				# istenen post rengi (doğrusal) ve dokunun post parlaklığı (doğrusal): renk = hedef × parlaklık oranı
				if boya.a > 0.0:
					if tur in DON_CARPMA:
						# G30b don kuralı (don_carpan): doku × çarpan (±%35, S ≤ 0,55); desen kalır
						var dc := don_carpan(tur, boya, true)
						sm.set_shader_parameter("don_carpan", Vector3(dc.r, dc.g, dc.b))
						sm.set_shader_parameter("don_eski", 0.0)
					else:
						# atlar (G30, denetimden geçti): post istenen renge (ara ton), desen parlaklık oranıyla
						var bl := boya.srgb_to_linear().lerp(boya, 0.5)
						var pl := post_rengi(ad).srgb_to_linear()
						sm.set_shader_parameter("don_renk", Vector3(bl.r, bl.g, bl.b))
						sm.set_shader_parameter("post_lum", 0.2126 * pl.r + 0.7152 * pl.g + 0.0722 * pl.b)
						sm.set_shader_parameter("don_eski", 1.0)
						if tur == "at" and not AT0:
							sm.shader = at_shader()
							sm.set_shader_parameter("post_lum", AT_POST_LUM)
					sm.set_shader_parameter("don_ac", 1.0)
				sm.set_shader_parameter("ortu_ac", 1.0 if ortu_ac else 0.0)
				if ortu_ac:
					var oc: Color = ortu
					var ol := oc.srgb_to_linear()
					sm.set_shader_parameter("ortu", Vector3(ol.r, ol.g, ol.b))
				sm.set_shader_parameter("gece", GECE_DOLGU if gece else 0.0)
				# G30b: koyunda yün deseni (nesne uzayı: model birimi; koyun ~1 birim boy → 1,5-2,5 cm'lik kıvrım)
				sm.set_shader_parameter("yun", 1.0 if tur == "koyun" else 0.0)
				sm.set_shader_parameter("keskin", float(KESKIN.get(tur, 0.0)))
				sm.set_shader_parameter("kil", float(KIL.get(tur, 0.0)))
				sm.set_shader_parameter("doy", float(DOY.get(tur, 1.0)))
				sm.set_shader_parameter("tavan", float(TAVAN.get(tur, 1.0)) * don_tavan_k(tur, boya))
				if Props.outlines:
					# G30b: dış hat köşe başına ağırlıkla (COLOR.r; _kenar_ag): ince kulak/boynuz kabuğunda %30 (iri kulak
					# konturu), gövdede tam
					var o := ShaderMaterial.new()
					o.shader = _kenar_shader()
					o.set_shader_parameter("grow", Props.OUTLINE_WIDTH / maxf(olcek, 0.01))
					o.set_shader_parameter("renk", Props.OUTLINE_COLOR)
					o.set_shader_parameter("ince", KENAR_YAT_INCE)
					sm.next_pass = o
				m = sm
				_malz[k] = m
			mi.set_surface_override_material(si, m)


static var _sh: Shader
static var _ksh: Shader

## Dış hat gölgelendiricisi (ters kabuk; grow köşe rengi R ile ağırlıklı). Köşe rengi yoksa (beyaz) tam kalınlık.
static func _kenar_shader() -> Shader:
	if _ksh == null:
		_ksh = Shader.new()
		_ksh.code = """shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled;
uniform float grow = 0.01;
uniform vec4 renk : source_color = vec4(0.08, 0.09, 0.13, 1.0);
// G30d: yatışta (yat = _yat_k) bacak kemiklerine bağlı köşelerde (COLOR.g) dış hat KENAR_INCE'ye iner: tam katlı dizde
// ters kabuk derinin içinden dışarı çıkıp kara kıvrım çizgisi yapıyordu
instance uniform float yat = 0.0;
uniform float ince = 0.3;
void vertex() {
	VERTEX += NORMAL * grow * COLOR.r * mix(1.0, ince, clamp(yat * COLOR.g, 0.0, 1.0));
}
void fragment() {
	ALBEDO = renk.rgb;
}
"""
	return _ksh


## G30d: dış hat gölgelendiricisinin yatış girdisi (instance uniform "yat"; bacak köşelerinde dış hat incelir)
var _kenar_yat_son := -1.0

func _kenar_yat() -> void:
	if not Props.outlines or model == null or absf(_yat_k - _kenar_yat_son) < 0.01:
		return
	_kenar_yat_son = _yat_k
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.skin != null:
			mi.set_instance_shader_parameter("yat", _yat_k)


## Ağın içe aktarmada üretilmiş LOD dizinleri (kopyada kaybolmasın: uzak canlı hayvanın üçgeni artmasın)
static func _lod_dizinleri(m: Mesh, si: int, nv: int) -> Dictionary:
	var out := {}
	var sdv = RenderingServer.mesh_get_surface(m.get_rid(), si)
	if not (sdv is Dictionary):
		return out                       # başsız (dummy) sunucu
	var sd: Dictionary = sdv
	for lv in sd.get("lods", []):
		if not (lv is Dictionary):
			continue
		var l: Dictionary = lv
		var bd: PackedByteArray = l.get("index_data", PackedByteArray())
		var ix := PackedInt32Array()
		if nv <= 65535:
			ix.resize(bd.size() / 2)
			for k in ix.size():
				ix[k] = bd.decode_u16(k * 2)
		else:
			ix = bd.to_int32_array()
		if not ix.is_empty():
			out[float(l.get("edge_length", 0.0))] = ix
	return out


## G30b: ince kabuk köşeleri (kulak, boynuz, püskül: adsız `bone_n` kemiklerine bağlı köşeler) dış hatta %30 ağırlık
## (COLOR.r); modelin ağının köşe renkli kopyası (model başına bir kez). Albedo köşe rengini kullanmaz.
const KENAR_INCE := 0.3
## G30d: yatışta bacak köşelerinin dış hat kalınlığı (tam katlı dizde kabuk derinin dışına taşmasın)
const KENAR_YAT_INCE := 0.0
static var _kenar := {}

func _kenar_ag() -> void:
	if skel == null:
		return
	var ince := {}
	for b in skel.get_bone_count():
		var n := skel.get_bone_name(b).trim_prefix("tripo__").trim_prefix("tripo::")
		if n.begins_with("bone"):
			ince[b] = true
	# G30d: bacak kemikleri (zincirin ilki dışında: omuz/kalça gövdenin yanı): yatışta dış hat incelir (COLOR.g)
	var bacak := {}
	for z: String in O.get("bacak", {}):
		var ch: Array = O["bacak"][z]
		for j in range(1, ch.size()):
			bacak[ch[j]] = true
	if ince.is_empty() and bacak.is_empty():
		return
	var i := 0
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var key := "%s|%d" % [ad, i]
		i += 1
		if not _kenar.has(key):
			var am := ArrayMesh.new()
			for si in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(si)
				if arr.size() <= Mesh.ARRAY_WEIGHTS or not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
					am = null
					break
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
				var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
				var bpv := bo.size() / maxi(v.size(), 1)
				var col := PackedColorArray()
				col.resize(v.size())
				for k in v.size():
					var w_ince := 0.0
					var w_bacak := 0.0
					for j in bpv:
						var bi := mi.skin.get_bind_bone(bo[k * bpv + j]) if bo[k * bpv + j] < mi.skin.get_bind_count() else -1
						if bi < 0 and bo[k * bpv + j] < mi.skin.get_bind_count():
							bi = skel.find_bone(mi.skin.get_bind_name(bo[k * bpv + j]))
						if ince.has(bi):
							w_ince += we[k * bpv + j]
						if bacak.has(bi):
							w_bacak += we[k * bpv + j]
					col[k] = Color(lerpf(1.0, KENAR_INCE, clampf(w_ince * 1.5, 0.0, 1.0)), clampf(w_bacak * 1.6, 0.0, 1.0), 1, 1)
				arr[Mesh.ARRAY_COLOR] = col
				var fl := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if bpv == 8 else 0
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], _lod_dizinleri(mi.mesh, si, v.size()), fl)
				am.surface_set_material(si, mi.mesh.surface_get_material(si))
			_kenar[key] = am
		if _kenar[key] != null:
			mi.mesh = _kenar[key]

static func _shader() -> Shader:
	if _sh == null:
		_sh = load("res://assets/shaders/hayvan_boya.gdshader")
	return _sh


## ASCI 44: atın don boyası tersineydi: doymamış pikselleri (siyah yele, bacak, eyer ve koşum) istenen dona boyuyor, doygun
## turuncu doru gövdeyi olduğu gibi bırakıyordu; açık donda eyer ve bacaklar bembeyaz, gövde kahve ("yamalı at"), koyu donda
## at tek ton. Şimdi yalnız doru gövde dona döner; yele, bacak, deri koşum, kırmızı eyer örtüsü ve sarı saçak dokudaki
## renginde kalır (boz at koyu yeleli, yağız at koyu, doru at siyah yeleli). GDERI_AT0=1: eskisi
const AT_POST_LUM := 0.25
const AT_AGIRLIK := """// doru gövde: turuncu-kahve ton (sRGB), doygun, çok koyu olmayan
float at_agirlik(vec3 c) {
	vec3 s = c;
	float mx = max(s.r, max(s.g, s.b));
	float d = mx - min(s.r, min(s.g, s.b));
	float ton = s.r >= mx - 0.0001 ? (s.g - s.b) / max(d, 0.0001) / 6.0 : 1.0;
	return smoothstep(0.02, 0.035, ton) * (1.0 - smoothstep(0.085, 0.105, ton)) * smoothstep(0.45, 0.6, d / max(mx, 0.0001)) * smoothstep(0.18, 0.32, mx);
}

"""
## Aynı ağırlığın betik hâli (köşe rengine pişen uzak atlar; CanliKit). c: doğrusal renk
static func at_agirlik(c: Color) -> float:
	var mx := maxf(c.r, maxf(c.g, c.b))
	var d := mx - minf(c.r, minf(c.g, c.b))
	var ton := (c.g - c.b) / maxf(d, 0.0001) / 6.0 if c.r >= mx - 0.0001 else 1.0
	return smoothstep(0.02, 0.035, ton) * (1.0 - smoothstep(0.085, 0.105, ton)) * smoothstep(0.45, 0.6, d / maxf(mx, 0.0001)) * smoothstep(0.18, 0.32, mx)


static var AT0 := OS.has_environment("GDERI_AT0")
static var _at_sh := {}

static func at_shader(yol := "res://assets/shaders/hayvan_boya.gdshader") -> Shader:
	var asil: Shader = load(yol)
	if AT0:
		return asil
	if not _at_sh.has(yol):
		var sh := Shader.new()
		sh.code = asil.code.replace("void fragment() {", AT_AGIRLIK + "void fragment() {").replace(
			"float w_post = (1.0 - smoothstep(0.5, 0.75, h.y)) * don_ac;", "float w_post = at_agirlik(c) * don_ac;").replace(
			"float w = (1.0 - smoothstep(0.5, 0.75, sat)) * don_ac;", "float w = at_agirlik(c) * don_ac;")
		if not sh.code.contains("at_agirlik(c) * don_ac"):
			push_error("at_shader: %s satırı bulunamadı" % yol)
			return asil
		sh.resource_path = "res://kod/at/" + yol.get_file()      # adı kaynağının adı: gün döngüsü (gun_cevre) geceyi bu adla yazıyor
		_at_sh[yol] = sh
	return _at_sh[yol]


const GECE_ESIK := 0.35
const GECE_DOLGU := 0.32
static var _gece_s := {}

## Gece sahnesi mi (GDeri._gece kalıbı: güneşin yüksekliği × enerjisi ve ortam ışığı düşük): dokulu model gece kara
## siluete dönmesin diye doku hafif ışır
static func gece_mi(n: Node) -> bool:
	if OS.has_environment("GDERI_GECE0") or not n.is_inside_tree():
		return false
	var t := n.get_tree()
	var sc := t.current_scene
	var sid := sc.get_instance_id() if sc else 0
	if _gece_s.has(sid):
		return _gece_s[sid]
	var gun := 0.0
	var kok: Node = sc if sc else t.root
	for d in kok.find_children("*", "DirectionalLight3D", true, false):
		var dl := d as DirectionalLight3D
		if dl.is_visible_in_tree() and not dl.sky_mode == DirectionalLight3D.SKY_MODE_SKY_ONLY:
			gun = maxf(gun, dl.light_energy * maxf(0.0, -dl.global_basis.z.y))
	var env: Environment = n.get_viewport().world_3d.environment if n.get_viewport() and n.get_viewport().world_3d else null
	if env == null:
		for w in kok.find_children("*", "WorldEnvironment", true, false):
			env = (w as WorldEnvironment).environment
	var amb := env.ambient_light_energy if env else 1.0
	var g := gun < GECE_ESIK and amb < 0.9
	_gece_s[sid] = g
	return g


static var _post := {}

## Dokunun post rengi (ortanca parlaklıktaki piksellerin ortalaması; eyer/örtü gibi doygun renkler az ağırlıkta)
static func post_rengi(p_ad: String) -> Color:
	if _post.has(p_ad):
		return _post[p_ad]
	var c := Color(0.5, 0.5, 0.5)
	var inst := SahneAc.ornek(DIZIN % p_ad)
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mat := (n as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		if mat and mat.albedo_texture:
			var im := mat.albedo_texture.get_image()
			if im:
				im = im.duplicate()
				if im.is_compressed():
					im.decompress()
				im.resize(64, 64, Image.INTERPOLATE_BILINEAR)
				var s := Vector3.ZERO
				var w := 0.0
				for y in 64:
					for x in 64:
						var px := im.get_pixel(x, y)
						var sat := px.s
						var ww := 1.0 - clampf(sat * 1.5 - 0.3, 0.0, 0.9)
						s += Vector3(px.r, px.g, px.b) * ww
						w += ww
				s /= maxf(w, 0.001)
				c = Color(s.x, s.y, s.z)
			break
	inst.free()
	_post[p_ad] = c
	return c


## G30b DON KURALI (sığır, manda, deve, koyun; tek kural: yakın gölgelendirici hayvan_boya, pişmiş köşe rengi
## CanliKit._model_birikim, İstanbul katmanı ist_hayvan/hayat.gd hep bundan): dokunun kendisi ÇARPMAYLA boyanır, deri
## dokusunun ışık-gölge deseni kalır.
##  - Doku türün ESAS donunu taşır (CanliKit.tanim(tür)["coat"]: öküz 8a6a4c, deve b49a6c, koyun e4dccb, manda 34302e):
##    esas donla çağrılan hayvan dokusuyla aynı görünür; başka don esasa göre oranlanır (koyu öküz koyu, açık öküz açık).
##  - hedef ve esas: doygunluğu %30 düşük ve HSV S ≤ DON_S (çağrı renkleri değişmez; prosedürel yol aynı kalır).
##  - çarpan: hedef / esas (sRGB), kanal başına [1 − DON_PAY, 1 + DON_PAY_UST]'e kırpılır (koyultma en çok %35, açma %20).
## dogrusal: gölgelendirici doğrusal renkte çarpar (sRGB çarpanının 2,2 kuvveti: aynı algılanan oran).
## G30'da piksel istenen renge çevriliyordu (renk = hedef × parlaklık oranı): ton ve doygunluk düz, desen silik (düz plastik).
## Atlar G30 kuralında kalır (denetimden geçti; koyu doru doku ±%35'le kır/ak donlara varamaz).
const DON_CARPMA := ["okuz", "manda", "deve", "koyun"]
## Deri dokusunun keskinleştirilmesi (hayvan_boya "keskin"): sığırın ve devenin dokusu yumuşak boyalı; ince desen görünsün
const KESKIN := {"okuz": 1.6, "manda": 1.6, "deve": 1.2, "koyun": 0.8}
## Kısa kıl / deri lekesi deseni gücü (hayvan_boya "kil")
const KIL := {"okuz": 1.3, "manda": 1.3, "deve": 1.0}
## Dokunun doygunluk ayarı (hayvan_boya "doy"; deve dokusu doygun sarı: S ~0,55 → ~0,42)
const DOY := {"deve": 0.64}
## G30c: albedo parlaklık tavanı (doğrusal; yumuşak dirsek): açık don ve koyun sırtı güneşte beyaza patlamasın (en
## parlak %5 piksel L* ≤ 88). Pişmiş köşe rengi de aynı eğriyle (don_tavan).
const TAVAN := {"okuz": 0.45, "manda": 0.45, "deve": 0.5, "koyun": 0.47}
const DON_PAY := 0.45
## açmada en çok %20 (açık doku ışıkta beyaza patlamasın; desen kalsın)
const DON_PAY_UST := 0.2
## G30d: açmada parlaklık oranının sıkıştırma payı (oran 1 + A'ya yaklaşır; açık donlar ayrışır)
const DON_ACMA_A := 0.45
const DON_ACMA_TON := 0.3
## G30d: koyu donda kırmızı artışı (G30c %18: kahve turuncuya, S 0,54'e kaydı)
const DON_KR := 0.14
const DON_S := 0.55
const DON_S_KAT := 0.66


## Tavan eğrisi sRGB köşe rengine (pişmiş ağ; gölgelendiricideki eğrinin aynısı, doğrusal parlaklıkta)
static func don_tavan(p_tur: String, c: Color) -> Color:
	var tv := float(TAVAN.get(p_tur, 1.0))
	if tv >= 0.999:
		return c
	var l := c.srgb_to_linear()
	var lf := 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	var diz := tv * 0.6
	if lf <= diz:
		return c
	var l2 := diz + (tv - diz) * tanh((lf - diz) / (tv - diz))
	var k := l2 / lf
	return Color(l.r * k, l.g * k, l.b * k).linear_to_srgb()


static func don_hedef(r: Color) -> Color:
	return Color.from_hsv(r.h, minf(r.s * DON_S_KAT, DON_S), r.v)


## Türün esas donu (dokunun taşıdığı don): CanliKit tanımı
static func don_esas(p_tur: String) -> Color:
	var t: Dictionary = load("res://scripts/world/ist/canli_kit.gd").tanim(p_tur)
	return t.get("coat", Color(0.5, 0.45, 0.4))


## G30d (DÜZELTME 19a): açık sığır donunda parlaklık tavanı hedef donun parlaklığıyla ölçeklenir (V / 0,95)^TAVAN_US:
## tek tavanda c8a878 ile b89868 aynı parlaklığa dayanıyordu (ΔE 1,5); krem (f2e6d0) tam tavanda, bej daha aşağıda.
## Koyu donlar tavana zaten varmaz (çarpan 1).
const TAVAN_US := 1.5

static func don_tavan_k(p_tur: String, r: Color) -> float:
	if r.a <= 0.0 or not (p_tur in ["okuz", "manda"]) or r.v < 0.6:
		return 1.0
	return clampf(pow(r.v / 0.95, _don_ayar(3, TAVAN_US)), 0.55, 1.0)


## Ayar denemesi (yalnız araç): HAYVAN_DON_DENE="a,ton,kr,tavan_us"
static func _don_ayar(i: int, v: float) -> float:
	if OS.has_environment("HAYVAN_DON_DENE"):
		var f := OS.get_environment("HAYVAN_DON_DENE").split_floats(",")
		if i < f.size():
			return f[i]
	return v


static func don_carpan(p_tur: String, r: Color, dogrusal := false) -> Color:
	var h := don_hedef(r)
	var p := don_hedef(don_esas(p_tur))
	var m := Color(clampf(h.r / maxf(p.r, 0.02), 1.0 - DON_PAY, 1.0 + DON_PAY_UST), clampf(h.g / maxf(p.g, 0.02), 1.0 - DON_PAY, 1.0 + DON_PAY_UST),
		clampf(h.b / maxf(p.b, 0.02), 1.0 - DON_PAY, 1.0 + DON_PAY_UST))
	# G30d (madde 8; DÜZELTME 19a): açmada kanal başına kırpma yerine parlaklık oranının tekdüze sıkıştırılması: c8a878,
	# b89868, f2e6d0 (ham oran 1,51 / 1,38 / 1,96) G30c'de üçü de +%20 sınırında AYNI çarpandı. Kanalların birbirine oranı
	# (ton, doygunluk farkı) DON_ACMA_TON kadar korunur, parlaklık oranı 1 + (l−1)·A ile sıralı sıkışır; beyaza patlamayı don
	# parlaklığıyla ölçeklenen tavan tutar (don_tavan_k).
	var lh := 0.2126 * h.r + 0.7152 * h.g + 0.0722 * h.b
	var lp := maxf(0.2126 * p.r + 0.7152 * p.g + 0.0722 * p.b, 0.02)
	var l_ham := lh / lp
	if l_ham > 1.0:
		var l2 := 1.0 + (l_ham - 1.0) * _don_ayar(0, DON_ACMA_A)
		# kanalların parlaklığa göre oranı (ton, doygunluk farkı) DON_ACMA_TON kadar korunur: tam oran dokunun turuncu esas
		# donunu (8a6a4c) açık donda maviye/yeşile çeviriyordu (doğrusal üs 2,2 farkı büyütür)
		var ton := _don_ayar(1, DON_ACMA_TON)
		var kt := func(c: float, e: float) -> float: return l2 * (1.0 + (c / maxf(e, 0.02) / l_ham - 1.0) * ton)
		m = Color(kt.call(h.r, p.r), kt.call(h.g, p.g), kt.call(h.b, p.b))
	# G30c: koyu donda kahve tonu (ışıkta koyu doku sarıya/griye kayıyordu: 4a3a2a ton 38°, gri): kırmızı hafif artar,
	# mavi azalır (hedef ne kadar koyuysa o kadar; en çok %18)
	# G30d: ağırlıkla çok koyu donda (4a3a2a tam, 6a4a2a ≈ %3: G30c'nin geniş eğrisi 6a4a2a'da S'yi 0,52'ye çıkarıyordu)
	var kr := 1.0 + _don_ayar(2, DON_KR) * clampf((0.45 - r.v) / 0.16, 0.0, 1.0)
	m = Color(m.r * kr, m.g, m.b / kr)
	# açık donda (krem, bej) ton sarıya: kırmızı ve mavi azıcık iner (dokunun kendisi pembeye çalıyor, güneşte "derisi
	# yüzülmüş" pembe görünüyordu)
	var ka := clampf((r.v - 0.6) / 0.25, 0.0, 1.0) if p_tur in ["okuz", "manda"] else 0.0
	m = Color(m.r * (1.0 - 0.02 * ka), m.g, m.b * (1.0 - 0.04 * ka))
	if dogrusal:
		m = Color(pow(m.r, 2.2), pow(m.g, 2.2), pow(m.b, 2.2))
	return m


# ================================================================ canlandırma

## Animasyon pozu (_at) ile dinlenme pozu arasında _w ağırlığıyla karışım; taban poz olarak alınır
func _poz_kur() -> void:
	_durus = 0
	if _w > 0.0:
		for b: int in _izsiz_kemikler():
			skel.reset_bone_pose(b)
	if _w >= 1.0:
		anim_uygula(skel, _an, _iz, _at)
		_bacak_evre()
	elif _w <= 0.0:
		skel.reset_bone_poses()
	else:
		anim_uygula(skel, _an, _iz, _at)
		_bacak_evre()
		for b in skel.get_bone_count():
			var r := skel.get_bone_rest(b)
			skel.set_bone_pose_rotation(b, r.basis.get_rotation_quaternion().slerp(skel.get_bone_pose_rotation(b), _w))
			skel.set_bone_pose_position(b, r.origin.lerp(skel.get_bone_pose_position(b), _w))
	_taban_al()


func _taban_al() -> void:
	_taban.clear()
	for b: int in _ek_kemikler():
		_taban[b] = skel.get_bone_pose_rotation(b)
	if skel.get_bone_count() > 0:
		_taban_poz[0] = skel.get_bone_pose_position(0)


## Ek dönüş alan ama klipte dönüş izi olmayan kemikler (atların başı ve boynu). Klip onları yazmadığı için ek dönüş her karede üst
## üste biniyordu: dörtnalda at başını geriye, binicinin yüzüne katlıyor, dönüşte boynu burkuluyordu
var _izsiz = null

func _izsiz_kemikler() -> PackedInt32Array:
	if _izsiz == null:
		var izli := {}
		for e: Array in _iz:
			if int(e[1]) == Animation.TYPE_ROTATION_3D:
				izli[e[0]] = true
		var l := PackedInt32Array()
		for b: int in _ek_kemikler():
			if not izli.has(b) and not l.has(b):
				l.append(b)
		_izsiz = l
	return _izsiz


func _ek_kemikler() -> Array:
	var l: Array = []
	l.append_array(O.get("sirt", []))
	l.append_array(O.get("bas", []))
	l.append_array(O.get("kuyruk", []))
	# G30c: adsız kuyruk kemikleri de her karede tabana döner (yatıştaki kuyruk dönüşü her karede üst üste biniyor,
	# kuyruk dikiliyordu: G30b "kuyruk direk gibi dik")
	if (O.get("kuyruk", []) as Array).is_empty():
		l.append_array(O.get("kuyruk_adsiz", []))
	for z: String in O.get("bacak", {}):
		l.append_array(O["bacak"][z])
	return l


func _process(delta: float) -> void:
	if _an == null or skel == null:
		return
	_t += delta
	var kayma: float = float(O["kayma"]) * olcek
	var dur_t: float = O["dur_t"]
	var uz: float = O["uzunluk"]
	var yuru := hiz > 0.05 and not yat and not (tur in DURAGAN)
	if yuru:
		_yuruyor = true
		_w = minf(1.0, _w + delta / 0.3)
		if not (tur in KOSAN) or not _kosu_ilerle(delta):
			_at = zaman_ilerlet(_at, minf(hiz, 6.0) * delta / olcek)
		_poz_kur()
	elif _w > 0.0:
		# durma: adım yavaşlayarak sürer, poz dinlenme pozuna karışır (sıçrama yok)
		_w = maxf(0.0, _w - delta / 0.4)
		_ks = _ks.move_toward(Vector2.ZERO, delta / 0.3)
		_son_yer = Vector3.INF
		_at = zaman_ilerlet(_at, float(O["kayma"]) * 0.6 * _w * delta)
		_poz_kur()
		if _w <= 0.0:
			_yuruyor = false
	_temas_guncelle(delta)
	_govde_sal()
	# ek dönüşler (taban pozun üstüne)
	var k := clampf(delta * 3.0, 0.0, 1.0)
	_yat_k = lerpf(_yat_k, 1.0 if yat else 0.0, clampf(delta * 1.5, 0.0, 1.0))
	_kenar_yat()
	_otla_k = lerpf(_otla_k, otla, k)
	_kalk_k = lerpf(_kalk_k, bas_kalk, clampf(delta * 5.0, 0.0, 1.0))
	if _yat_k > 0.9999 and yat:
		_yat_k = 1.0
	# Kadraj dışında yerleşik duran hayvan yazılmaz; sayaçlar yukarıda yürür, dönünce poz o anın pozudur
	_atlandi = _durus != 0 and _durus == _durus_sec() and _ekran_disi()
	if not _atlandi:
		_ek_uygula()


## TIRIS VE DÖRTNAL. Modellerin tek klibi yürüyüş: hızlanınca bacaklar delice dönüyor, hız kesilince toynak yerde kayıyordu.
## Koşuda bacaklar klipten değil hesaptan gelir: her toynağın izi çizilir (basınca yerde, gövdenin gittiği kadar geriye; kalkınca
## öne), bacak ona uzanır ya da katlanır, hepsi hayvanın yan düzleminde. Tırısta çapraz çiftler, dörtnalda arka iki, ön iki sırayla
## basar. Yerde geçen pay hızdan çıkar: toynak kaymaz. Gövde inip kalkar, dörtnalda öne arkaya sallanır; binici eyer kemiğini izler.
## Sıklık binek.gd'nin nal sesiyle aynı. Yürüyüşte (2,2 m/sn'ye dek) hiçbir şey değişmez.
const KOSAN := ["at", "at_sultan", "at_yuk", "katir", "esek"]
const TIRIS_EVRE := [0.0, 0.5, 0.5, 0.0]          # arka sol, arka sağ, ön sol, ön sağ: basış anı (çevrimin payı)
const DORTNAL_EVRE := [0.0, 0.14, 0.42, 0.56]
const KOSU_YOL := [[0.52, 0.5], [0.64, 0.62]]     # [tırıs, dörtnal][arka, ön]: basan toynağın gövdeye göre geriye yolu (cidago)
const KOSU_KALK := [[0.09, 0.14], [0.14, 0.22]]   # salınan toynağın kalkışı (cidago)
## Kemik sayısına göre [arka, ön] eklemlerin (kökten sonraki) [uzama, katlanma] açıları; artı: alt uç geriye
const KOSU_EKLEM := {5: [[[-0.14, 0.6], [0.14, -1.05], [-0.2, 0.45]], [[0.0, -0.8], [0.0, 1.45], [-0.2, 0.55]]], 3: [[[0.1, -0.7]], [[0.0, 1.2]]]}
static var _kosu_olc := {}       # model → [bacak ×4, [klipte başlangıç, klipteki adım sayısı]]; ölçülemezse boş (eski yürüyüş)
var _ks := Vector2.ZERO          # x: koşu, y: dörtnal ağırlığı
var _ks_hedef := Vector2.ZERO
var _evre := 0.0                 # adım çevrimi, 0: arka sol toynak basar
var _kos_v := 0.0
var _hiz_ol := 0.0               # gövdenin ölçülen hızı: çağıran klibe başka hız verse de toynak zeminle gider
var _son_yer := Vector3.INF


## Dinlenme pozundan bacak ölçüsü (hizalı model uzayında yan düzlem: Vector2(y, z)) ve katlanma tablosu [boy, yön, s, açı toplamı]
func _kosu_olcu() -> Array:
	if _kosu_olc.has(ad):
		return _kosu_olc[ad]
	var K: Array = []
	_kosu_olc[ad] = K
	var bacak: Dictionary = O.get("bacak", {})
	if bacak.size() != 4 or (O["on"] as Array).size() != 2:
		return K
	var x := (O.get("hiza", Transform3D.IDENTITY) as Transform3D) * _kok_xf()
	var sirala := func(cift: Array) -> Array:      # sol (+x) önce
		var u0 := x * skel.get_bone_global_rest((bacak[cift[0]] as Array)[-1]).origin
		var u1 := x * skel.get_bone_global_rest((bacak[cift[1]] as Array)[-1]).origin
		return cift if u0.x > u1.x else [cift[1], cift[0]]
	var sira: Array = (sirala.call(O["arka"]) as Array) + (sirala.call(O["on"]) as Array)
	for i in 4:
		var ch: Array = bacak[sira[i]]
		var n := ch.size()
		if not KOSU_EKLEM.has(n):
			K.clear()
			return K
		var G: Array[Transform3D] = []
		var p := PackedVector2Array()
		for j in n:
			if j > 0 and skel.get_bone_parent(ch[j]) != ch[j - 1]:
				K.clear()
				return K
			G.append(x * skel.get_bone_global_rest(ch[j]))
			p.append(Vector2(G[j].origin.y, G[j].origin.z))
		var ek: Array = KOSU_EKLEM[n][1 if i >= 2 else 0]
		var tab: Array = []
		for q in 33:
			var s := lerpf(-1.0, 1.4, q / 32.0)
			var uc := p[1] - p[0]
			var top := 0.0
			for m in range(1, n - 1):
				top += -s * float(ek[m - 1][0]) if s < 0.0 else s * float(ek[m - 1][1])
				uc += (p[m + 1] - p[m]).rotated(top)
			tab.append(Vector4(uc.length(), (-uc).angle(), s, top))      # yön aşağıdan sayılır (±PI atlaması olmasın)
		var eks: Array[Vector3] = [Vector3.RIGHT]      # yan eksen, kemiğin ebeveyninin yerelinde
		var din: Array[Quaternion] = [G[0].basis.orthonormalized().get_rotation_quaternion()]
		for j in range(1, n):
			eks.append((G[j - 1].basis.orthonormalized().inverse() * Vector3.RIGHT).normalized())
			din.append(skel.get_bone_rest(ch[j]).basis.get_rotation_quaternion())
		K.append([ch, p[n - 1].x, p[0].y, ek, tab, eks, din])
	# Klipte kaç adım var ve arka sol toynak ne zaman en önde (yürüyüşten koşuya bacaklar aynı evreden geçsin)
	const N := 60
	var uz: float = O["uzunluk"]
	var iz := PackedFloat32Array()
	for f in N:
		anim_uygula(skel, _an, _iz, uz * f / N)
		iz.append((x * kemik_kuresel(skel, (K[0][0] as Array)[-1])).origin.z)
	var gen := 0.0
	for f in N:
		gen = maxf(gen, absf(iz[f] - iz[0]))
	var adim := 1
	for q: int in [4, 3, 2]:
		var fark := 0.0
		for f in N:
			fark = maxf(fark, absf(iz[f] - iz[(f + N / q) % N]))
		if fark < gen * 0.15:
			adim = q
			break
	var on := 0
	for f in N / adim:
		if iz[f] > iz[on]:
			on = f
	K.append([float(on) / N, adim])
	return K


## Koşu ağırlığı ve adım çevrimi. false: yürüyüş (çağıran klibi eski yoluyla ilerletir)
func _kosu_ilerle(delta: float) -> bool:
	var K := _kosu_olcu()
	if K.is_empty() or not is_inside_tree():
		return false
	var p := global_position
	if _son_yer == Vector3.INF:
		_hiz_ol = hiz
	elif delta > 0.0:
		var d := Vector2(p.x - _son_yer.x, p.z - _son_yer.z).length()
		if d < maxf(0.6, hiz * delta * 4.0):      # ışınlanma hız sayılmaz
			_hiz_ol = lerpf(_hiz_ol, d / delta, clampf(delta * 6.0, 0.0, 1.0))
	_son_yer = p
	var v := _hiz_ol if _hiz_ol > 2.2 or (hiz > 2.2 and _hiz_ol > 0.3) else hiz
	var bk := sqrt(H / 1.66)
	_ks_hedef.x = 1.0 if v > (2.1 if _ks_hedef.x > 0.5 else 2.4) * bk else 0.0
	_ks_hedef.y = 1.0 if v > (4.4 if _ks_hedef.y > 0.5 else 5.0) * bk else 0.0
	_ks = Vector2(move_toward(_ks.x, _ks_hedef.x, delta / 0.45), move_toward(_ks.y, _ks_hedef.y, delta / 0.5))
	if _ks.x <= 0.0:
		return false
	_kos_v = v
	var uz: float = O["uzunluk"]
	var yuru := fposmod(zaman_ilerlet(_at, minf(v, 6.0) * delta / olcek) - _at, uz)
	_at = fposmod(_at + lerpf(yuru, _sikligi() * delta * uz / float(K[4][1]), _ks.x), uz)
	return true


## Koşuda saniyedeki adım çevrimi
func _sikligi() -> float:
	return lerpf(1.1 + 0.07 * _kos_v, 1.25 + 0.055 * _kos_v, _ks.y) / sqrt(H / 1.66)


static func _cember(a: float, b: float, k: float) -> float:
	return fposmod(a + (fposmod(b - a + 0.5, 1.0) - 0.5) * k, 1.0)


## Koşan gövdenin inişi (cidago) ve eğimi: tırısta her çapraz basışta bir sekme, dörtnalda çevrim başına bir yükseliş, öne arkaya sallanış
func _kosu_sal() -> Vector2:
	var t := -0.04 + 0.02 * (0.5 + 0.5 * cos((_evre - 0.43) * TAU * 2.0))
	var d := -0.06 + 0.05 * (0.5 + 0.5 * cos((_evre - 0.88) * TAU))
	return Vector2(lerpf(t, d, _ks.y), -0.055 * _ks.y * cos((_evre - 0.17) * TAU)) * _ks.x


## Koşan gövdenin kayması (model birimi; y, z): eğim sırtın ortası çevresinde
func _kosu_kay(sal: Vector2) -> Vector2:
	var c: float = O["cidago"]
	return Vector2(sal.x * c + 0.72 * c * (1.0 - cos(sal.y)), -0.72 * c * sin(sal.y))


## Bacakları kendi evresinde yeniden poza sokar (_at'taki bütün gövde pozunun üstüne)
func _bacak_evre() -> void:
	if _ks.x <= 0.0:
		return
	var K := _kosu_olcu()
	if K.is_empty():
		return
	_evre = fposmod((_at / float(O["uzunluk"]) - float(K[4][0])) * float(K[4][1]), 1.0)
	if _ekran_disi():      # gölgesi de görünmüyor: bacaklar çözülmez (çevrim ve gövde yürür, kadraja girince o anın pozu)
		return
	var c: float = O["cidago"]
	var tb := Vector2(float(O["taban"]), 0.0)
	var sal := _kosu_sal()
	var kay := _kosu_kay(sal)
	var x := (O.get("hiza", Transform3D.IDENTITY) as Transform3D) * _kok_xf()
	for i in 4:
		var e: Array = K[i]
		var ch: Array = e[0]
		var n := ch.size()
		var on := 1 if i >= 2 else 0
		var yol := lerpf(KOSU_YOL[0][on], KOSU_YOL[1][on], _ks.y)
		var pay := clampf(yol * H * _sikligi() / maxf(_kos_v, 0.5), 0.12, 0.62)
		var f := fposmod(_evre - _cember(TIRIS_EVRE[i], DORTNAL_EVRE[i], _ks.y), 1.0)
		var yer := f < pay
		var u := f / pay if yer else (f - pay) / (1.0 - pay)
		var hed := Vector2(float(e[1]), float(e[2]) - 0.03 * c * (1 - on))      # toynağın yeri: gövdesiz model uzayı
		if yer:
			hed.y += yol * c * (0.5 - u)
		else:
			hed.y -= yol * c * 0.5 * cos(PI * u)
			hed.x += lerpf(KOSU_KALK[0][on], KOSU_KALK[1][on], _ks.y) * c * sin(PI * pow(u, 0.8))
		hed = (hed - tb - kay).rotated(-sal.y) + tb
		var par := skel.get_bone_parent(ch[0])
		var Gp := x * kemik_kuresel(skel, par) if par >= 0 else x
		var kok := Gp * skel.get_bone_pose_position(ch[0])
		var uzak := hed - Vector2(kok.y, kok.z)
		var boy := uzak.length()
		var tab: Array = e[4]
		var j := 0
		while j < tab.size() - 2 and (tab[j + 1] as Vector4).x > boy:
			j += 1
		var t0: Vector4 = tab[j]
		var t1: Vector4 = tab[j + 1]
		var t := t0.lerp(t1, clampf((t0.x - boy) / maxf(t0.x - t1.x, 1e-6), 0.0, 1.0))
		var kalca := wrapf((-uzak).angle() - t.y, -PI, PI)
		var don: Array[float] = [kalca]
		for m in range(1, n - 1):
			var ek: Array = e[3][m - 1]
			don.append(-t.z * float(ek[0]) if t.z < 0.0 else t.z * float(ek[1]))
		# toynak basarken yere düz, salınırken geriye kıvrık
		var duz := 1.0 if yer else maxf(maxf(0.0, 1.0 - u / 0.18), (u - 0.75) / 0.25)
		don.append(duz * (-sal.y - kalca - t.w) + (0.0 if yer else (1.0 - duz) * 0.35 * sin(PI * u)))
		for m in n:
			var q: Quaternion = e[6][m]
			if m == 0:
				q = Gp.basis.orthonormalized().get_rotation_quaternion().inverse() * Quaternion(Vector3.RIGHT, don[0]) * q
			else:
				q = Quaternion(e[5][m], don[m]) * q
			skel.set_bone_pose_rotation(ch[m], (skel.get_bone_pose_rotation(ch[m]).slerp(q, _ks.x) if _ks.x < 1.0 else q).normalized())


## Koşan gövde yerinde inip kalkar ve sallanır (bacaklar _bacak_evre'de aynı değerlerle hesaplandı)
func _govde_sal() -> void:
	if _ks.x <= 0.0:
		if rotation.x != 0.0 or position.z != 0.0:
			rotation.x = 0.0
			position.z = 0.0
		return
	var sal := _kosu_sal() * _w
	var kay := _kosu_kay(sal) * olcek
	rotation.x = sal.y
	position = Vector3(position.x, _temas + kay.x, kay.y)


## YERLEŞİK DURUŞ (hız): dururken ve yatıp yerleşince kemiklerin çoğu hep aynı değerde (at_sipahi'de 42 kemikten 5'i oynar). Duruş
## bir kez tam yazılır, sonra yalnız oynayan kemikler. 1: ayakta (yürüyüş bitti, yatış yok), 2: yatmış, 0: geçiş ya da yürüyüş
## (hepsi yazılır). Sırtı 2 kemikten uzun türde yatış 2 sayılmaz: soluma bacakların ana kemiğini oynatır.
var _durus := 0                  # son tam yazılan yerleşik duruş
var _atlandi := false            # son karede poz yazılmadı (kadraj dışı)

func _durus_sec() -> int:
	if _yuruyor or _w > 0.0:
		return 0
	if _yat_k <= 0.01:
		return 1
	return 2 if _yat_k >= 1.0 and (O.get("sirt", []) as Array).size() <= 2 else 0


## Pozu dışarıdan izlenen hayvan (Horse binicisi eyer kemiğine, dizgin gem halkasına bağlı): kadraj dışında da yazılır
var hep_isle := false
var _goz: VisibleOnScreenNotifier3D
var _goz_bekle := 3              # ağaca girince / görünür olunca ilk karelerde kadraj bilinmez: yazılır
static var _bassiz := DisplayServer.get_name() == "headless"

## Hayvan ve gölgesi hiçbir görüntüde yok mu. Kutu 12 m büyük: alçak güneşte uzayan gölge kadraja girebilir, kamera dönerken
## poz hayvan görünmeden yenilenmiş olur
func _ekran_disi() -> bool:
	if _bassiz or hep_isle or boyunduruklu or not is_inside_tree():
		return false
	if _goz == null:
		_goz = VisibleOnScreenNotifier3D.new()
		_goz.name = "Goz"
		_goz.aabb = AABB(Vector3(-H - 12.0, -4.0, -H - 12.0), Vector3(2.0 * H + 24.0, 2.0 * H + 10.0, 2.0 * H + 24.0))
		add_child(_goz)
		visibility_changed.connect(_gorunum_degisti)
		_goz_bekle = 3
	if _goz_bekle > 0:
		_goz_bekle -= 1
		return false
	return not _goz.is_on_screen()


## Gizliyken yazılmadıysa görünür olduğu ilk karede o anın pozu
func _gorunum_degisti() -> void:
	_goz_bekle = 3
	if _atlandi and is_visible_in_tree():
		_atlandi = false
		_ek_uygula()


## TOYNAK TEMASI: dört toynağın altındaki görünen zemine ışın (çeyrek saniyede bir, kameraya 30 m'den yakınken); gövde
## (bu düğüm) en alçak toynak yere değecek kadar iner/kalkar, ama hiçbir toynak 10 cm'den fazla gömülmez. AyakHayvan
## yalnız orta hatta iki ışınla oturtur: basamaklı molozda (26 gedik rampası) toynaklar başka basamaklara düşüyordu.
var _temas := 0.0
var _temas_hedef := 0.0
var _temas_t := 0.0

func _temas_guncelle(delta: float) -> void:
	_temas = lerpf(_temas, _temas_hedef, clampf(delta * 8.0, 0.0, 1.0))
	if absf(_temas - _temas_hedef) < 0.0002:
		_temas = _temas_hedef
	if absf(position.y - _temas) > 0.0001 and _ks.x <= 0.0:      # duran hayvanda değişmeyen yer yazılmaz (yazım alt düğümlere "taşındı" bildirir)
		position.y = _temas
	_temas_t -= delta
	if _ks.x > 0.3:      # koşarken dört toynak birden yerde değil: ölçüm gövdeyi yere çekerdi
		_temas_hedef = 0.0
		return
	if _temas_t > 0.0 or yat or not is_inside_tree() or not is_visible_in_tree():
		return
	_temas_t = 0.25
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	if cam == null or cam.global_position.distance_to(global_position) > 30.0:
		_temas_hedef = 0.0
		return
	var ay: Array = O.get("ayak", [])
	var ayy: Array = O.get("ayak_y", [])
	if ay.size() != ayy.size() or ay.is_empty():
		return
	var tb: float = O["taban"]
	var sx := skel.global_transform
	var en_alt := INF
	var en_alt_bosluk := 0.0
	var en_az := INF
	for i in ay.size():
		var bp := sx * kemik_kuresel(skel, ay[i]).origin
		var toynak := bp.y - (float(ayy[i]) - tb) * olcek
		var zy := Unclip.floor_y(self, Vector3(bp.x, toynak, bp.z), 0.6, 1.2, true)
		if is_nan(zy):
			continue
		var g := toynak - zy
		en_az = minf(en_az, g)
		if toynak < en_alt:
			en_alt = toynak
			en_alt_bosluk = g
	if en_az == INF:
		return
	var c := minf(en_alt_bosluk, en_az + 0.10)
	if absf(c) > 0.02:
		_temas_hedef = clampf(_temas_hedef - c, -0.6, 0.6)


## Animasyon zamanını gövdenin aldığı yol kadar (model birimi) ilerletir: yol–zaman tablosu (OLC "yol") tersine okunur
func zaman_ilerlet(t: float, yol: float) -> float:
	var S: PackedFloat32Array = O.get("yol", PackedFloat32Array())
	var uz: float = O["uzunluk"]
	if S.size() < 2:
		return fposmod(t + yol / maxf(float(O["kayma"]), 0.01), uz)
	var M := S.size() - 1
	var top: float = S[M]
	# t → s
	var ft := fposmod(t, uz) / uz * M
	var i := mini(int(ft), M - 1)
	var s0 := lerpf(S[i], S[i + 1], ft - i) + yol
	var tur := floorf(s0 / top)
	s0 -= tur * top
	# s → t (ikili arama)
	var lo := 0
	var hi := M
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if S[mid] <= s0:
			lo = mid
		else:
			hi = mid
	var k := (s0 - S[lo]) / maxf(S[hi] - S[lo], 1e-6)
	return (lo + k) / M * uz


## Pişirme ve kare için: pozu bir anda kurar. poz: "dur" | "otla" | "yat" | "yuru" (evre 0..1: yürüyüş döngüsünde yer)
func poz_hemen(poz: String, evre := 0.0) -> void:
	if _an == null or skel == null:
		return
	otla = 1.0 if poz == "otla" else 0.0
	yat = poz == "yat"
	_otla_k = otla
	_yat_k = 1.0 if yat else 0.0
	_kalk_k = 0.0
	_t = 0.0
	_ks = Vector2.ZERO
	_kenar_yat()
	if poz == "yuru":
		_at = fmod(float(O["dur_t"]) + evre * float(O["uzunluk"]), float(O["uzunluk"]))
		_yuruyor = true
		_w = 1.0
	else:
		_at = float(O["dur_t"])
		_yuruyor = false
		_w = 0.0
	_poz_kur()
	_ek_uygula()


func _ek_uygula() -> void:
	# host eksenleri iskelet uzayında (ağaç dışı da: model ve ata dönüşümlerinden); model yerinden oynamadıkça aynı
	if not _eks_ok or _eks_xf != model.transform:
		_eks_ok = true
		_eks_xf = model.transform
		var sb := (_eks_xf * _kok_xf()).basis
		_eks_yan = (sb.inverse() * Vector3.RIGHT).normalized()
		_eks_dik = (sb.inverse() * Vector3.UP).normalized()
	var yan := _eks_yan
	var dik := _eks_dik
	var ileri: float = O["ileri"]
	var hareket := 1.0 if _yuruyor else 0.0
	var sirt: Array = O.get("sirt", [])
	var bas: Array = O.get("bas", [])
	var kuy: Array = O.get("kuyruk", [])
	# Yerleşik duruşta (_durus) öbür kemikler son tam yazımdaki değerinde: yalnız oynayanlar tabana dönüp yeniden döner
	var ds := _durus_sec()
	var az := ds != 0 and ds == _durus
	_durus = ds
	if az:
		if ds == 1:
			if sirt.size() > 2:
				_tabana(sirt[sirt.size() / 2])
			for i in mini(kuy.size(), 2):
				_tabana(kuy[i])
		for i in mini(bas.size(), 2):
			_tabana(bas[i])
	else:
		for b: int in _taban:
			skel.set_bone_pose_rotation(b, _taban[b])
	# G30b: boyunduruktaki (ve bütün sığır) başı yürüyüş klibinin kaldırdığı açıyla değil dinlenme pozunda taşır (ön ayarlı
	# klip başı göğe kaldırıyordu: bölüm 2 kızak takımı); otla/böğür/bakış ekleri bunun üstüne (boyundurukta ±15°)
	if (boyunduruklu or tur in BAS_SABIT) and _w > 0.0:
		for b: int in O.get("bas", []):
			skel.set_bone_pose_rotation(b, skel.get_bone_rest(b).basis.get_rotation_quaternion())
	if not az and _taban_poz.has(0):
		skel.set_bone_pose_position(0, _taban_poz[0])
	# yanal düzeltme (ayak düz hatta; OLC yan_tab): kök uzayının ileri ekseni çevresinde bacağın üst kemiği
	var yt: Array = O.get("yan_tab", [])
	if not yt.is_empty() and _w > 0.0:
		var ileri_ek := ((O.get("hiza", Transform3D.IDENTITY) as Transform3D).basis * _kok_xf().basis).inverse() * Vector3.BACK
		ileri_ek = ileri_ek.normalized()
		var uz: float = O["uzunluk"]
		for e: Array in yt:
			var tab: PackedFloat32Array = e[1]
			var M := tab.size() - 1
			var ft := fposmod(_at, uz) / uz * M
			var i := mini(int(ft), M - 1)
			_don(e[0], ileri_ek, lerpf(tab[i], tab[i + 1], ft - i) * _w * (1.0 - _ks.x))      # koşan bacak zaten kendi hattında
	# soluma: sırtın ortası hafif kalkar
	if sirt.size() > 2:
		_don(sirt[sirt.size() / 2], yan, sin(_t * 1.7) * 0.012 * (1.0 - hareket))
	# baş: otla (iner), kalk (kalkar), yana bakış
	if bas.size() > 0:
		var asagi := _otla_k * 0.9 - _kalk_k * 0.45 + sin(_t * 0.6) * 0.03 * (1.0 - hareket)
		if _ks.y > 0.0:      # dörtnalda boyun öne uzar, her adımda bir iner kalkar
			asagi += _ks.y * _w * (0.16 + 0.11 * sin((_evre - 0.34) * TAU))
		if boyunduruklu:
			asagi = clampf(asagi, -BOYUNDURUK_BAS, BOYUNDURUK_BAS)
		_don(bas[0], yan, asagi * 0.6)
		if bas.size() > 1:
			_don(bas[1], yan, asagi * 0.4)
		_don(bas[0], dik, bas_yaw)
	# kuyruk: sinek kovar
	if kuy.size() > 0:
		# G30c: yatarken kuyruk sarkık yatar (sallanmaz; yatıştaki kuyruk açısı _yat_poz'da)
		var sal := 1.0 - _yat_k
		_don(kuy[0], dik, sin(_t * 1.3) * 0.25 * sal)
		if _ks.x > 0.0:      # koşarken kuyruk geriye kalkar, adımla dalgalanır
			_don(kuy[0], yan, _w * _ks.x * lerpf(0.12, 0.42 + 0.1 * sin(_evre * TAU), _ks.y))
		if kuy.size() > 1:
			_don(kuy[1], dik, sin(_t * 1.3 - 0.6) * 0.18 * sal)
	if _yat_k > 0.01 and not az:
		_yat_poz(yan, ileri)


var _eks_ok := false
var _eks_xf := Transform3D.IDENTITY
var _eks_yan := Vector3.RIGHT
var _eks_dik := Vector3.UP

func _tabana(b: int) -> void:
	skel.set_bone_pose_rotation(b, _taban[b])


## Kemiği iskelet uzayındaki eksen etrafında döndürür (pivotu kemiğin başı): yerel = P⁻¹ · R · P · yerel
func _don(b: int, eksen: Vector3, aci: float) -> void:
	if absf(aci) < 1e-5:
		return
	var par := skel.get_bone_parent(b)
	var P := kemik_kuresel(skel, par).basis.get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
	var R := Quaternion(eksen, aci)
	var q := P.inverse() * R * P * skel.get_bone_pose_rotation(b)
	skel.set_bone_pose_rotation(b, q.normalized())


## G30b YATIŞ (göğüs üstü yatış, sığır/koyun/deve): tür başına kemik açıları (yan eksen; artı = bacağın alt ucu geriye).
## Zincir: 0 omuz/kalça, 1 dirsek/diz, 2 ön diz (bilek)/topuk, 3 bukağı, 4 tırnak.
##  - ön: kol öne yatar (dirsek göğsün altında), ön diz tam katlanır (incik kolun altına geriye), toynak dizin gerisinde
##  - arka: uyluk öne (diz karnın yanında), incik geriye katlanır, topuktan aşağısı öne yerde yatar; bir arka bacak yana
##    açılır (sığırın yatışı: bacaklar katlı ve görünür, gövdenin altında kaybolmaz)
## Gövde karnı yere değecek kadar iner (OLC "karin": dinlenme pozunda bacak ve baş dışı en alçak köşe): G30'da cidagonun
## %42'si sabit iniyordu, karın ve bacaklar zemine gömülüyordu (bacaksız yumak).
const YAT := {
	"okuz": {"on": [0.888, -1.513, 2.523, -0.147], "arka": [-0.499, 0.764, -1.678, -0.937], "on_r": [1.138, -0.614, 1.573, -1.254],
		"arka_r": [-0.549, 0.628, -1.437, -0.671], "acik": 0.334, "pay": -0.040, "kuyruk": 0.60, "kuyruk_yan": -0.256},
	"manda": {"on": [0.15, -1.7, 2.9, -0.4], "arka": [-0.55, 1.75, -1.65, 0.35], "acik": 0.45, "pay": -0.025, "kuyruk": 0.5},
	"koyun": {"on": [0.2, -1.5, 2.8, -0.5], "arka": [-0.5, 1.7, -1.6, 0.3], "kisa": [0.6, -1.2], "acik": 0.3, "pay": 0.0, "kuyruk": 0.5},
	"deve": {"on": [0.1, -1.35, 2.9, -0.5], "arka": [-0.35, 1.9, -2.1, 0.3], "acik": 0.0, "pay": 0.0},
}


static var _yat_dene := OS.get_environment("YAT_DENE")

func _yat_poz(yan: Vector3, ileri_y: float) -> void:
	var y := _yat_k
	var bacak: Dictionary = O.get("bacak", {})
	var t: Dictionary = YAT.get(tur, YAT["okuz"])
	if _yat_dene != "":
		# ayar denemesi: YAT_DENE="on:a,b,c,d;arka:a,b,c,d;acik:x"
		t = t.duplicate()
		for par in _yat_dene.split(";"):
			var kv := par.split(":")
			if kv.size() == 2:
				t[kv[0]] = Array(kv[1].split_floats(",")) if not (kv[0] in ["acik", "pay", "kuyruk", "kuyruk_yan", "kuyruk_egri", "kuyruk_yan2"]) else kv[1].to_float()
	var ileri_ek := (((O.get("hiza", Transform3D.IDENTITY) as Transform3D).basis * _kok_xf().basis).inverse() * Vector3.BACK).normalized()
	var i_arka := 0
	for z: String in bacak:
		var ch: Array = bacak[z]
		if ch.size() < 3:
			continue
		var onde: bool = z in (O.get("on", []) as Array)
		var aci: Array = t["on"] if onde else t["arka"]
		# G30c: modelin sağ ve sol bacakları bakışık değil (Tripo; sağ ön toynak 6 cm alçakta): sağ zincirin kendi açıları
		var sag_k := ("on_r" if onde else "arka_r")
		if z.contains("Right") and t.has(sag_k):
			aci = t[sag_k]
		if ch.size() < 5 and t.has("kisa"):
			aci = t["kisa"]              # eksik kemikli zincir (koyunun sol arka bacağı: 3 kemik)
		for j in mini(aci.size(), ch.size() - 1):
			_don(ch[j], yan, float(aci[j]) * y)
		if not onde:
			# bir arka bacak (ilk arka zincir) dışa açılır: kalça kemiği ileri eksen çevresinde (yanın işaretiyle)
			if i_arka == 0 and float(t["acik"]) > 0.0:
				var p0 := kemik_kuresel(skel, ch[0]).origin
				var sg := signf(((O.get("hiza", Transform3D.IDENTITY) as Transform3D).basis * _kok_xf().basis * p0).x)
				_don(ch[0], ileri_ek, float(t["acik"]) * y * (sg if sg != 0.0 else 1.0))
			i_arka += 1
	# kuyruk yere uzanır: kökü geriye kalkar (kuyruk zinciri ya da adsız kuyruk kemikleri)
	var kz: Array = O.get("kuyruk", [])
	if kz.is_empty():
		kz = O.get("kuyruk_adsiz", [])
	if not kz.is_empty():
		_don(kz[0], yan, float(t.get("kuyruk", 1.2)) * y)
		# G30c: kuyruk sarkık, sağrının yanına (bir yana) düşer
		if t.has("kuyruk_yan"):
			_don(kz[0], ileri_ek, float(t["kuyruk_yan"]) * y)
		# G30d (madde 7; DÜZELTME 16): kökten sonraki kemiklere kökten uca ARTAN bükülme (toplam kuyruk_egri): kuyruk
		# dümdüz çubuk değil, ucu yerde kıvrılır (G30c yalnız ilk kemiği çeviriyordu: ucu havada)
		var eg := float(t.get("kuyruk_egri", 0.0))
		if kz.size() > 1 and absf(eg) > 0.0:
			var top := 0.0
			for i in range(1, kz.size()):
				top += float(i)
			for i in range(1, kz.size()):
				_don(kz[i], yan, eg * float(i) / top * y)
				if t.has("kuyruk_yan2"):
					_don(kz[i], ileri_ek, float(t["kuyruk_yan2"]) * float(i) / top * y)
	# gövde karnı yere değecek kadar iner (model birimi; kök uzayında aşağı → iskelet uzayı)
	var drop := maxf(float(O.get("karin", float(O["cidago"]) * 0.42)) + float(t.get("pay", 0.0)), 0.0) * y
	if _taban_poz.has(0):
		skel.set_bone_pose_position(0, (_taban_poz[0] as Vector3) + _kok_xf().basis.inverse() * Vector3(0, -drop, 0))
