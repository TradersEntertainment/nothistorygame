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
## - Don: model dokusu çağrının rengine boyanır (KARAR 3: albedo çarpanı = renk / dokunun post rengi; desen kalır).
## - Bayrak: HAYVAN=0 ya da --hayvan=0 → kapalı (prosedürel canli_kit). GMODEL=0 da kapatır. GDERI etkilemez.
## Belge: docs/_kanit_hayvan30/rapor.md

const DIZIN := "res://assets/models/g/hayvan/%s.glb"
## tür → model adı
const MODEL := {"at": "at_sipahi", "at_sultan": "at_sultan", "at_yuk": "at_yuk", "okuz": "okuz", "manda": "manda",
	"deve": "deve", "katir": "katir", "esek": "esek", "keci": "keci", "koyun": "koyun", "kopek": "kopek"}
## Modele geçen türler (git/kal tablosu: docs/_kanit_hayvan30/olcum.md, rapor §2). Burada olmayan tür prosedürel kalır
## (KARAR 1: yakın + uzak + ayrıntı kitaplığı birlikte). KAL: keçi ve köpek (yürüyüş klibi bozuk: gövde yumağa dönüyor),
## eşek (iskelette bir bacak yok: o bacak yürürken kayıyor, adımda 6 cm), yük atı (adımda 8 cm; oyunda kullanılmıyor);
## kedi, tavuk iskeletsiz (KARAR 2). Deve yalnız durağan kullanılır (yürüyüşü bozuk; oyunda yürüyen deve yok).
## 0.99.138 (Fable denetimi): yalnız atlar. Öküz/manda (don boyaması düz plastik, 28o'da eski kutu boyunduruk, 2'de
## boyunduruk başlardan geçiyor, yatan öküz bacaksız), koyun (yünsüz) ve deve (düz sarı) G30b'de düzelince eklenir.
## HAYVAN_TUM=1: G30'un tam listesi (G30b ve karşılaştırma kareleri için).
const GIT_TUM := ["at", "at_sultan", "okuz", "manda", "katir", "koyun", "deve"]
const GIT_138 := ["at", "at_sultan"]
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
	return acik() and tur in GIT and MODEL.has(tur) and ResourceLoader.exists(DIZIN % MODEL[tur])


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
	var ps := load(DIZIN % ad) as PackedScene
	model = ps.instantiate() as Node3D
	model.name = "Model"
	O = olcum(ad)
	olcek = H / maxf(float(O["cidago"]), 0.01)
	# hizalı (gövde ekseni +Z, ayak çiftlerinin ortası 0) ve gerçek ölçekte; en alçak köşe y = 0 (zeminde)
	var hz: Transform3D = O.get("hiza", Transform3D.IDENTITY)
	model.transform = Transform3D(Basis.from_scale(Vector3.ONE * olcek), Vector3(0, -float(O["taban"]) * olcek, 0)) * hz
	add_child(model)
	skel = _ilk(model, "Skeleton3D") as Skeleton3D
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
	var p := kem * ag
	# kayma hizalı uzayda (yan, aşağı, geri) → kök uzayına
	var hz: Transform3D = O.get("hiza", Transform3D.IDENTITY)
	p += hz.basis.inverse() * Vector3(yan * 0.035 / olcek, -0.03 / olcek, -0.07 / olcek)
	return kok_xf * p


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


## Boyunduruğun oturduğu yer (bu düğümün yereli, dinlenme pozu): boynun üstü, ön bacak çiftinin %20 boy önünde
func boyunduruk_noktasi() -> Vector3:
	var b: Vector2 = O.get("boyun", Vector2(float(O["on_z"]) + 0.12, float(O["cidago"]) * 0.95))
	return Vector3(0, b.y * olcek, b.x * olcek)


## Ön ve arka ayak çiftinin host yerelindeki z'si (AyakHayvan)
func ayak_z() -> Vector2:
	var f: float = float(O["on_z"]) * olcek * signf(float(O["ileri"]))
	var r: float = float(O["arka_z"]) * olcek * signf(float(O["ileri"]))
	return Vector2(f, r)


# ================================================================ koşum (boyunduruk)

const BOYUNDURUK := "edirne_okuz_boyunduruk"
## Modelde U kayışların z ortası (±; model birimi), kirişin alt yüzü ve kayışların dibi (merkezden y), boyu
const BY_KAYIS := 0.329
const BY_KIRIS_ALT := 0.19
const BY_DIP := -0.31
## Kayışın kiriş altından dibine derinliği (m): öküz boynunun kalınlığı kadar
const BY_DERIN := 0.62


## Boyunduruk modeli (KARAR 4, DÜZELTME 9): iki U kayışın arası `aralik` (öküzlerin x aralığı, m), kiriş `boyun`
## noktasında boynun üstüne oturur (öküzün boyunduruk_noktasi; parent yerelinde). Kalınlık ve derinlik boyun ölçüsünde
## (boy ve derinlik ayrı ölçek). Görsel kabuk (çarpışmasız; eski kutu da çarpışmasızdı). Model yoksa null.
static func boyunduruk(parent: Node3D, aralik: float, boyun: Vector3) -> Node3D:
	if not GModel.acik() or not GModel.var_mi(BOYUNDURUK):
		return null
	var kok := Node3D.new()
	kok.name = "Boyunduruk"
	kok.position = boyun
	kok.rotation.y = PI * 0.5            # modelin uzun ekseni z → çağıranın x'i
	parent.add_child(kok)
	var s_boy := aralik / (2.0 * BY_KAYIS)
	var s_y := BY_DERIN / (BY_KIRIS_ALT - BY_DIP)
	var olc := Node3D.new()
	olc.scale = Vector3(s_y, s_y, s_boy)
	# kirişin alt yüzü kökün y'sinde
	olc.position = Vector3(0, -BY_KIRIS_ALT * s_y, 0)
	kok.add_child(olc)
	# GModel tabanı y = −gömme'ye koyar: gömmesiz ve yarı boy aşağı (model merkezi olc'un kökünde)
	var gm := GModel.kur(olc, BOYUNDURUK, {"uyum": "olcek", "olcek": 1.0, "gomme": 0.0, "ofs": Vector3(0, BY_DIP, 0), "kabuk": true, "kat": "ahsap"}, 0)
	if gm == null:
		kok.queue_free()
		return null
	if OS.has_environment("HAYVANDEBUG"):
		print("BOYUNDURUK_KUR parent=%s boyun=%s gm=%s cocuk=%d" % [parent.name, boyun, gm.name, gm.get_child_count()])
	return kok


# ================================================================ ölçüm (model başına bir kez)

## OLC: model kökü uzayında (derili, o anki poz) ölçümler; iskelet uzayı ağ uzayından kaymış olabilir (Tripo: kök
## kemiği dönük, iskelet ayak hizasında), bu yüzden her şey CPU derilemesiyle kök uzayına çevrilir.
## {ileri: ±1 (başın z işareti), cidago, eyer, taban (dört ayak yerde karesinde en alçak köşe), on_z, arka_z (model br.),
##  anim, uzunluk, kayma (model br/sn), dur_t, ayak: [kemik], bas, sirt, kuyruk: [kemik], bacak: {zincir: [kemik]},
##  on/arka: [zincir], agiz (iskelet uzayı, bağ pozu), agiz_b}
static func olcum(p_ad: String, _inst: Node3D = null) -> Dictionary:
	if _olc.has(p_ad):
		return _olc[p_ad]
	var o := {"ileri": 1.0, "cidago": 1.0, "eyer": 1.0, "taban": 0.0, "on_z": 0.3, "arka_z": -0.3, "anim": "", "uzunluk": 1.0,
		"kayma": 0.3, "dur_t": 0.0, "bas": [], "sirt": [], "kuyruk": [], "bacak": {}, "on": [], "arka": [], "ayak": [], "agiz_b": -1}
	var inst := (load(DIZIN % p_ad) as PackedScene).instantiate() as Node3D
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
	o["on_z"] = oz / maxf(on.size(), 1) if not on.is_empty() else 0.3
	o["arka_z"] = az / maxf(arka.size(), 1) if not arka.is_empty() else -0.3
	# derili köşeler (kök uzayı, durma karesi): taban, cidago, eyer, ağız
	var bas_set := {}
	for b: int in o["bas"]:
		bas_set[b] = true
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
				var psk := kok_ters * p
				ab_sk = AABB(psk, Vector3.ZERO) if ab_sk.size == Vector3.ZERO and ab_sk.position == Vector3.ZERO else ab_sk.expand(psk)
				taban = minf(taban, p.y)
				var kem: int = bind_bone[bb] if bb < bind_bone.size() else -1
				s_bas[k] = 1 if bas_set.has(kem) else 0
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
	inst.free()
	return o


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
					# Ton: oyunun canlı renkleri köşe rengi olarak sRGB değeriyle (doğrusal sayılıp) kullanılır: açık ve az
					# doygun görünür. Doğrusala çevrilen hedef sahnede turuncuya, çevrilmeyen gece dolgusuyla beyaza kaçıyordu
					# (35o, 2 kareleri): ikisinin ortası
					var bl := boya.srgb_to_linear().lerp(boya, 0.5)
					var pl := post_rengi(ad).srgb_to_linear()
					sm.set_shader_parameter("don_renk", Vector3(bl.r, bl.g, bl.b))
					sm.set_shader_parameter("post_lum", 0.2126 * pl.r + 0.7152 * pl.g + 0.0722 * pl.b)
					sm.set_shader_parameter("don_ac", 1.0)
				sm.set_shader_parameter("ortu_ac", 1.0 if ortu_ac else 0.0)
				if ortu_ac:
					var oc: Color = ortu
					var ol := oc.srgb_to_linear()
					sm.set_shader_parameter("ortu", Vector3(ol.r, ol.g, ol.b))
				sm.set_shader_parameter("gece", GECE_DOLGU if gece else 0.0)
				if Props.outlines:
					var o := StandardMaterial3D.new()
					o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					o.albedo_color = Props.OUTLINE_COLOR
					o.cull_mode = BaseMaterial3D.CULL_FRONT
					o.grow = true
					o.grow_amount = Props.OUTLINE_WIDTH / maxf(olcek, 0.01)
					o.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
					sm.next_pass = o
				m = sm
				_malz[k] = m
			mi.set_surface_override_material(si, m)


static var _sh: Shader

static func _shader() -> Shader:
	if _sh == null:
		_sh = load("res://assets/shaders/hayvan_boya.gdshader")
	return _sh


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
	var inst := (load(DIZIN % p_ad) as PackedScene).instantiate() as Node3D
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


## Boyama çarpanı: istenen renk / dokunun post rengi (kanal başına 0,2..2,0)
static func boya_carpani(p_ad: String, r: Color) -> Color:
	var p := post_rengi(p_ad)
	return Color(clampf(r.r / maxf(p.r, 0.02), 0.2, 2.0), clampf(r.g / maxf(p.g, 0.02), 0.2, 2.0), clampf(r.b / maxf(p.b, 0.02), 0.2, 2.0))


# ================================================================ canlandırma

## Animasyon pozu (_at) ile dinlenme pozu arasında _w ağırlığıyla karışım; taban poz olarak alınır
func _poz_kur() -> void:
	if _w >= 1.0:
		anim_uygula(skel, _an, _iz, _at)
	elif _w <= 0.0:
		skel.reset_bone_poses()
	else:
		anim_uygula(skel, _an, _iz, _at)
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


func _ek_kemikler() -> Array:
	var l: Array = []
	l.append_array(O.get("sirt", []))
	l.append_array(O.get("bas", []))
	l.append_array(O.get("kuyruk", []))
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
		_at = zaman_ilerlet(_at, minf(hiz, 6.0) * delta / olcek)
		_poz_kur()
	elif _w > 0.0:
		# durma: adım yavaşlayarak sürer, poz dinlenme pozuna karışır (sıçrama yok)
		_w = maxf(0.0, _w - delta / 0.4)
		_at = zaman_ilerlet(_at, float(O["kayma"]) * 0.6 * _w * delta)
		_poz_kur()
		if _w <= 0.0:
			_yuruyor = false
	_temas_guncelle(delta)
	# ek dönüşler (taban pozun üstüne)
	var k := clampf(delta * 3.0, 0.0, 1.0)
	_yat_k = lerpf(_yat_k, 1.0 if yat else 0.0, clampf(delta * 1.5, 0.0, 1.0))
	_otla_k = lerpf(_otla_k, otla, k)
	_kalk_k = lerpf(_kalk_k, bas_kalk, clampf(delta * 5.0, 0.0, 1.0))
	_ek_uygula()


## TOYNAK TEMASI: dört toynağın altındaki görünen zemine ışın (çeyrek saniyede bir, kameraya 30 m'den yakınken); gövde
## (bu düğüm) en alçak toynak yere değecek kadar iner/kalkar, ama hiçbir toynak 10 cm'den fazla gömülmez. AyakHayvan
## yalnız orta hatta iki ışınla oturtur: basamaklı molozda (26 gedik rampası) toynaklar başka basamaklara düşüyordu.
var _temas := 0.0
var _temas_hedef := 0.0
var _temas_t := 0.0

func _temas_guncelle(delta: float) -> void:
	_temas = lerpf(_temas, _temas_hedef, clampf(delta * 8.0, 0.0, 1.0))
	position.y = _temas
	_temas_t -= delta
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
		var zy := Unclip.floor_y(self, Vector3(bp.x, toynak, bp.z), 0.6, 1.2)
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
	# host eksenleri iskelet uzayında (ağaç dışı da: model ve ata dönüşümlerinden)
	var sb := (model.transform * _kok_xf()).basis
	var yan := (sb.inverse() * Vector3.RIGHT).normalized()
	var dik := (sb.inverse() * Vector3.UP).normalized()
	var ileri: float = O["ileri"]
	var hareket := 1.0 if _yuruyor else 0.0
	for b: int in _taban:
		skel.set_bone_pose_rotation(b, _taban[b])
	if _taban_poz.has(0):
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
			_don(e[0], ileri_ek, lerpf(tab[i], tab[i + 1], ft - i) * _w)
	# soluma: sırtın ortası hafif kalkar
	var sirt: Array = O.get("sirt", [])
	if sirt.size() > 2:
		_don(sirt[sirt.size() / 2], yan, sin(_t * 1.7) * 0.012 * (1.0 - hareket))
	# baş: otla (iner), kalk (kalkar), yana bakış
	var bas: Array = O.get("bas", [])
	if bas.size() > 0:
		var asagi := _otla_k * 0.9 - _kalk_k * 0.45 + sin(_t * 0.6) * 0.03 * (1.0 - hareket)
		_don(bas[0], yan, asagi * 0.6)
		if bas.size() > 1:
			_don(bas[1], yan, asagi * 0.4)
		_don(bas[0], dik, bas_yaw)
	# kuyruk: sinek kovar
	var kuy: Array = O.get("kuyruk", [])
	if kuy.size() > 0:
		_don(kuy[0], dik, sin(_t * 1.3) * 0.25)
		if kuy.size() > 1:
			_don(kuy[1], dik, sin(_t * 1.3 - 0.6) * 0.18)
	if _yat_k > 0.01:
		_yat_poz(yan, ileri)


## Kemiği iskelet uzayındaki eksen etrafında döndürür (pivotu kemiğin başı): yerel = P⁻¹ · R · P · yerel
func _don(b: int, eksen: Vector3, aci: float) -> void:
	if absf(aci) < 1e-5:
		return
	var par := skel.get_bone_parent(b)
	var P := kemik_kuresel(skel, par).basis.get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
	var R := Quaternion(eksen, aci)
	var q := P.inverse() * R * P * skel.get_bone_pose_rotation(b)
	skel.set_bone_pose_rotation(b, q.normalized())


## Yatma: ön bacaklar bilekten geriye katlanıp göğsün altına, arka bacaklar sağrının altına toplanır; gövde (kök kemiği)
## iner. Artı açı (yan eksen) bacağı geriye savurur.
func _yat_poz(yan: Vector3, _ileri: float) -> void:
	var y := _yat_k
	var bacak: Dictionary = O.get("bacak", {})
	for z: String in bacak:
		var ch: Array = bacak[z]
		if ch.size() < 3:
			continue
		var onde: bool = z in (O.get("on", []) as Array)
		if onde:
			_don(ch[1], yan, -0.35 * y)
			_don(ch[2], yan, 2.3 * y)
		else:
			_don(ch[1], yan, -1.05 * y)
			_don(ch[2], yan, 2.35 * y)
	# kök kemiği iskelet uzayında (model birimi): cidagonun %42'si iner
	var drop := float(O["cidago"]) * 0.42 * y
	if _taban_poz.has(0):
		# kök uzayında aşağı (model birimi) → iskelet uzayı (Armature ölçeği/dönüşü olabilir)
		skel.set_bone_pose_position(0, (_taban_poz[0] as Vector3) + _kok_xf().basis.inverse() * Vector3(0, -drop, 0))
