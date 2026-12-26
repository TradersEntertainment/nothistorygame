extends Node3D
## KALAS KÖPRÜSÜ: iki yaka arasına (hendek, dere, çukur) taşınan kalasların kendisiyle, kalas kalas kurulan köprü. Üstünde
##   yürünen yer o an döşeli kalaslardır; basılan açıklık kendiliğinden esner, gıcırdar.
## Kurulum: const Kopru := preload("res://scripts/level/kalas_koprusu.gd")
##   var k := Kopru.kur(self, Vector3(orta_x, yaka_y, orta_z), {"derinlik": 6.0})   # boş sehpalar; {"hazir": true}: bitmiş köprü
##   k.yigin = Kopru.yigin_yap(self, yer); await k.ekip([a, b, c])                  # üçer kişilik ekip yığından getirip kurar
##   await k.sur(kalas, [a, b, c])                                                  # oyuncunun getirdiği tek kalası sürerler
## Ayarlar: VARSAYILAN tablosu. Kalas +z yakasından −z'ye sürülür ("yon" ile döner). İşaretler: uzadi, acildi (ilk dizi
##   karşıya yetişti, geçilir), bitti (bütün diziler tamam).

signal uzadi
signal acildi
signal bitti

const KULE := preload("res://scripts/world/ist/sur_kule.gd")
const YereIt := preload("res://scripts/npc/yere_it.gd")
const VARSAYILAN := {
	"yon": 0.0,               # derece
	"boy": 7.6, "en": 0.32, "kalin": 0.1,      # tek kalas (m)
	"uc_uca": 3,              # bir dizide uç uca kalas
	"dizi": 2,                # yan yana dizi
	"aciklik": 20.0,          # iki yaka arası (m)
	"yaka_payi": 1.0,         # yakanın kenarından kaç metre geride durulur
	"derinlik": 6.0,          # sehpa ayaklarının indiği dip (m)
	"sehpa": true, "hazir": false,
	"renk": Color("6a4a2c"),
	"model": "esya_kalas",
	"esneme": Vector2(0.045, 0.025),           # en çok çökme (m): tek diziyken, tamamken
	"zemin": Callable(),      # (x, z) -> y; boşsa yaka yüksekliği
	"oyuncu": null,           # yol verilecek, altında kalas esneyecek kişi; boşsa "player" öbeğindeki
}
const ARALIK := 0.01                       # yan yana kalasların arası
const OMUZ := 1.47                         # kalasın omuzdaki yüksekliği
const EKIP_ARA := [-2.5, 0.0, 2.5]         # kalas boyunca üç taşıyıcı
const EKIP_YAN := 0.42                     # taşıyıcının kalasa uzaklığı
const HIZ_GELIS := 3.4                     # yığına yürüyüş, kalasla yürüyüş (m/sn)
const HIZ_YUK := 2.4
const SURE_EGIL := 0.45                    # yığına eğilme, omza kaldırma, omuzdan yere, yerden boşluğa sürüş (sn)
const SURE_KALDIR := 0.8
const SURE_INDIR := 1.0
const SURE_SUR := 1.5
const IT_ACI := 0.8                        # eğilen taşıyıcı kalasa bu kadar döner (rad), elleri bu kadar önündedir (m)
const IT_ON := 0.32
const YIGIN_X := [0.0, 0.36, 0.19]         # yığın: ikisi yan yana yerde, biri üstlerinde
const YIGIN_Y := [0.06, 0.06, 0.165]

var ayar := {}
var yigin: Array[Node3D] = []              # alınma sırasıyla
var mesgul := false                        # kıyıda kalas sürülüyor
var dosenen := 0
var alinan := 0                            # ekiplerin yığından aldığı
var _dosek: Node3D                         # kalaslar ve çarpışma: esneyen parça
var _diziler: Array = []
var _govde: StaticBody3D
var _gicirti := 0.0
var _son_u := INF


static func kur(host: Node, yer: Vector3, secim := {}) -> Node3D:
	var k: Node3D = load("res://scripts/level/kalas_koprusu.gd").new()
	k.name = "KalasKoprusu"
	k.ayar = VARSAYILAN.merged(secim, true)
	k.set_meta("no_bake", true)
	host.add_child(k)
	k.global_position = yer
	k.rotation_degrees.y = float(k.ayar["yon"])
	k._hazirla()
	if bool(k.ayar["hazir"]):
		k.hepsi()
	return k


## Tek kalas: yığındaki, omuzdaki ve döşenen hep budur
static func kalas(host: Node, secim := {}) -> Node3D:
	var a := VARSAYILAN.merged(secim, true)
	var n := Node3D.new()
	n.name = "Kalas"
	host.add_child(n, true)
	Props.box(n, Vector3(a["en"], a["kalin"], a["boy"]), Vector3.ZERO, a["renk"])
	Props.strip_outlines(n)
	EsyaModel.k38(n, a["model"], {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez"})
	return n


## Yerde kalas yığını (ikişer boy, uçları kademeli); yigin'a verilir, ekip aldıkça eksilir
static func yigin_yap(host: Node3D, yer: Vector3, secim := {}) -> Array[Node3D]:
	var boy := float(VARSAYILAN.merged(secim, true)["boy"])
	var l: Array[Node3D] = []
	for k in YIGIN_X.size():
		for s: float in [-1.0, 1.0]:
			var n := kalas(host, secim)
			n.position = yer + Vector3(YIGIN_X[k] + s * 0.02, YIGIN_Y[k], s * (boy * 0.5 + 0.2 + 0.18 * (k % 2)))
			n.rotation_degrees.y = s * (1.0 - k) * 0.8
			n.set_meta("no_bake", true)
			l.append(n)
	return l


func acik() -> bool:
	return dosenen >= int(ayar["uc_uca"])


func tamam() -> bool:
	return dosenen >= _toplam() and not mesgul


## r. dizinin orta çizgisi (köprünün kendi x'i)
func dizi_x(r: int) -> float:
	return (r - (int(ayar["dizi"]) - 1) * 0.5) * (float(ayar["en"]) + ARALIK)


## Şu an güvenle yürünen çizgi: tek diziyken o dizinin, bitince köprünün ortası
func yol_x() -> float:
	return 0.0 if tamam() else dizi_x(0)


## Üstünde dengesini yitiren kişiyle köprü de yalpalar
func yalpa(a: float) -> void:
	_dosek.rotation.z = a


func _toplam() -> int:
	return int(ayar["uc_uca"]) * int(ayar["dizi"])


func _yaka() -> float:
	return float(ayar["aciklik"]) * 0.5 + float(ayar["yaka_payi"])


func _giris() -> float:      # kıyıda sürülmeye hazır kalasın ortası
	return (int(ayar["uc_uca"]) + 1) * 0.5 * float(ayar["boy"])


func _kisi() -> Node3D:
	var o = ayar["oyuncu"]
	return o if is_instance_valid(o) else get_tree().get_first_node_in_group("player") as Node3D


func _yer(x: float, z: float) -> float:
	var f: Callable = preload("res://scripts/level/yer_sor.gd").bic(ayar["zemin"])
	return float(f.call(x, z)) if f.is_valid() else global_position.y


func _hazirla() -> void:
	_dosek = Node3D.new()
	_dosek.name = "Dosek"
	add_child(_dosek)
	for r in int(ayar["dizi"]):
		_diziler.append([])
	_govde = StaticBody3D.new()
	_govde.name = "Ahsap_Kalas_Carp"      # "Ahsap": ayak sesi buradan seçilir
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.disabled = true
	_govde.add_child(cs)
	_dosek.add_child(_govde)
	if bool(ayar["sehpa"]):
		_sehpalar()


func _sehpalar() -> void:
	var ag = KULE.Ag.new()
	var dip := -float(ayar["derinlik"])
	var ust := -float(ayar["kalin"]) * 0.5 - 0.005
	var ay := maxf(-dip * 0.187, 0.35)      # ayakların açıldığı pay
	for i in range(1, int(ayar["uc_uca"])):
		var c := Vector3(0, ust, (i - int(ayar["uc_uca"]) * 0.5) * float(ayar["boy"]))      # kalasların ek yeri başlığın üstünde
		ag.kutu(c + Vector3(0, -0.18, -0.13), Vector3.RIGHT, Vector3.BACK, 1.5, 0.18, 0.26, Color.WHITE, true)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_dikme(ag, Vector3(sx * ay, dip, c.z + sz * ay * 0.6), c + Vector3(sx * 0.5, -0.12, sz * 0.05), 0.15)
			_dikme(ag, Vector3(sx * ay * 0.87, dip * 0.77, c.z - ay * 0.45), Vector3(sx * ay * 0.87, dip * 0.77, c.z + ay * 0.45), 0.09)
			var b := StaticBody3D.new()      # ayakların içinden geçilmez
			b.name = "Ahsap_Sehpa_Carp"
			b.set_meta("no_climb", true)
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(0.35, -dip * 0.5, ay)
			cs.shape = bs
			b.add_child(cs)
			add_child(b)
			b.position = Vector3(sx * ay * 0.87, dip * 0.75, c.z)
		_dikme(ag, Vector3(-ay * 0.85, dip * 0.72, c.z), Vector3(ay * 0.59, dip * 0.27, c.z), 0.1)
		_dikme(ag, Vector3(ay * 0.85, dip * 0.72, c.z + 0.06), Vector3(-ay * 0.59, dip * 0.27, c.z + 0.06), 0.1)
	var mi := MeshInstance3D.new()
	mi.name = "KalasSehpa"
	mi.mesh = ag.st.commit()
	mi.material_override = Props.mat(ayar["renk"], 0.0, false, "wood")
	mi.set_meta("no_walk", true)
	add_child(mi)


## Kare kesitli dikme (a → b)
static func _dikme(ag, a: Vector3, b: Vector3, t: float) -> void:
	var f := (b - a).normalized()
	var r := f.cross(Vector3.BACK if absf(f.z) < 0.9 else Vector3.RIGHT).normalized()
	var q := f.cross(r).normalized()
	var c: Array = []
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		c.append((r * s.x + q * s.y) * t * 0.5)
	for i in 4:
		var j := (i + 1) % 4
		ag.quad(a + c[i], a + c[j], b + c[j], b + c[i], (c[i] + c[j]).normalized())


## Köprünün tamamı bir anda (kum havuzu, sınama, kayıttan dönüş)
func hepsi() -> void:
	var uc := int(ayar["uc_uca"])
	while dosenen < _toplam():
		var r := dosenen / uc
		var n := kalas(_dosek, ayar)
		n.position = Vector3(dizi_x(r), -0.005, ((dosenen % uc) - (uc - 1) * 0.5) * float(ayar["boy"]))
		(_diziler[r] as Array).append(n)
		dosenen += 1
	for t in yigin:
		t.visible = false
	alinan = yigin.size()
	_carp()
	uzadi.emit()
	acildi.emit()
	bitti.emit()


## Çarpışma döşeli kalasları izler: önündeki boşluğa adım atan düşer
func _carp() -> void:
	var ilk: Array = _diziler[0]
	if ilk.is_empty():
		return
	var boy := float(ayar["boy"])
	var ard := int(ayar["uc_uca"]) * 0.5 * boy
	var uc := ard
	for n: Node3D in ilk:
		uc = minf(uc, n.position.z - boy * 0.5)
	var son := 0      # karşıya yetişen son dizi
	for r in _diziler.size():
		if (_diziler[r] as Array).size() >= int(ayar["uc_uca"]):
			son = r
	var cs := _govde.get_child(0) as CollisionShape3D
	(cs.shape as BoxShape3D).size = Vector3(dizi_x(son) - dizi_x(0) + float(ayar["en"]) + (0.2 if son == 0 else 0.1), 0.12, ard - uc)
	_govde.position = Vector3((dizi_x(0) + dizi_x(son)) * 0.5, float(ayar["kalin"]) * 0.5 - 0.065, (ard + uc) * 0.5)
	cs.set_deferred("disabled", false)


# ---------------------------------------------------------------- üstünde yürüyen

func _process(dt: float) -> void:
	if dosenen == 0:
		return
	var h := 0.0
	var o := _kisi()
	if o:
		var p := to_local(o.global_position)
		if absf(p.x) < 0.9 and p.y > -0.4 and p.y < 1.0 and absf(p.z) < float(ayar["aciklik"]) * 0.5:
			var e: Vector2 = ayar["esneme"]
			h = _cokme(p.z) * (e.y if tamam() else e.x)
			if _son_u != INF:
				_gicirti += absf(p.z - _son_u)
			_son_u = p.z
			if _gicirti > 2.6:
				_gicirti = 0.0
				Audio.sfx_at("wood_creak", o, -14.0 if tamam() else -9.0, randf_range(0.8, 1.15))
		else:
			_son_u = INF
	_dosek.position.y = move_toward(_dosek.position.y, -h, dt * 0.12)


## 0..1: bastığı açıklığın ortasında en çok, sehpada ve yakada sıfır
func _cokme(z: float) -> float:
	var y := float(ayar["aciklik"]) * 0.5
	var a := -y
	for i in range(1, int(ayar["uc_uca"]) + 1):
		var b := y if i == int(ayar["uc_uca"]) else (i - int(ayar["uc_uca"]) * 0.5) * float(ayar["boy"])
		if z <= b:
			return sin(PI * clampf((z - a) / (b - a), 0.0, 1.0))
		a = b
	return 0.0


# ---------------------------------------------------------------- taşıma ve sürme

func _yurut(k: Node3D, is_: String) -> void:
	var rg = k.get("rig")
	if rg:
		rg.activity = is_


func _don(k: Node3D, dt: float, aci := 0.0) -> void:
	var d := global_basis * Vector3(-sin(aci), 0, -cos(aci))
	k.global_rotation.y = lerp_angle(k.global_rotation.y, atan2(d.x, d.z), clampf(dt * 8.0, 0.0, 1.0))


## Önde duran öndeki yeri alır: listedeki sıra tersse kalas inerken baştakiyle sondaki yer değiştirip birbirinin içinden geçiyordu
func _sirala(kisi: Array) -> Array:
	var l := kisi.filter(func(k) -> bool: return is_instance_valid(k))
	l.sort_custom(func(a: Node3D, b: Node3D) -> bool: return to_local(a.global_position).z < to_local(b.global_position).z)
	return l


func _basina(p: Vector3) -> Vector3:
	return Vector3(p.x, _yer(p.x, p.z), p.z)


## Üç kişilik ekip yığındaki kalaslar bitene dek getirip sürer. izin(kaçıncı) false iken yeni kalas almaz;
## bekle() true iken kıyıda sırada durur (başkası kalasını indiriyordur).
func ekip(kisi: Array, izin := Callable(), bekle := Callable()) -> void:
	kisi = kisi.slice(0, EKIP_ARA.size())
	while alinan < yigin.size() and is_inside_tree():
		if izin.is_valid() and not bool(izin.call(alinan)):
			await get_tree().create_timer(0.2, false).timeout
			continue
		var t0 := yigin[alinan]
		alinan += 1
		await _getir(kisi, t0, bekle)


func _getir(kisi: Array, t0: Node3D, bekle: Callable) -> void:
	kisi = _sirala(kisi)
	for i in kisi.size():
		var y := t0.global_position + global_basis * Vector3(EKIP_YAN + 0.02, 0, EKIP_ARA[i])
		Stage.walk_on_ground(kisi[i], y, _yer, HIZ_GELIS, t0.global_position + global_basis * Vector3(0, 0.3, EKIP_ARA[i]))
	var t := 0.0
	while t < 6.0 and kisi.any(func(k: Node3D) -> bool: return k.has_meta("stage_walk")):
		await get_tree().process_frame
		t += get_process_delta_time()
	var n := kalas(get_parent(), ayar)
	n.global_transform = t0.global_transform
	t0.visible = false
	await _kaldir(n, kisi)
	var sirada := to_global(Vector3(1.45, OMUZ, _giris()))      # kıyıda sıra beklenen yer
	await _gotur(n, kisi, sirada, maxf(n.global_position.distance_to(sirada) / HIZ_YUK, 0.5))
	while mesgul or (bekle.is_valid() and bool(bekle.call())):
		await get_tree().process_frame
	mesgul = true
	await _gotur(n, kisi, to_global(Vector3(dizi_x(_siradaki()), OMUZ, _giris())), 0.6)
	await sur(n, kisi)


## Üçü kalasa eğilir, tutar, omuzlarına kaldırır
func _kaldir(n: Node3D, kisi: Array) -> void:
	var y0 := n.global_position.y
	var t := -SURE_EGIL
	while t < SURE_KALDIR and is_instance_valid(n):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		if t < 0.0 and t + dt >= 0.0:
			Audio.sfx_at("wood_creak", n, -8.0)
		t += dt
		n.global_position.y = lerpf(y0, global_position.y + OMUZ, smoothstep(0.0, SURE_KALDIR, t))
		for i in kisi.size():
			if elde(n):
				yaninda(kisi[i], n, EKIP_ARA[i], dt)
			else:
				omuzla(kisi[i])


## Kalas elle tutulacak alçaklıkta mı (üstüne omuz girer)
func elde(n: Node3D) -> bool:
	return n.global_position.y < global_position.y + OMUZ * 0.55


func omuzla(k: Node3D) -> void:
	if not k.has_meta("shoulder_load"):
		YereIt.birak(k)
		k.set_meta("shoulder_load", true)
		_yurut(k, "carry")


## Kişi kalasın yanında (kalas boyunca z'de) eğilir, elleri kalasın üstündedir
func yaninda(k: Node3D, n: Node3D, z: float, dt: float) -> void:
	k.remove_meta("shoulder_load")
	var kay := YereIt.sur(k, n.to_global(Vector3(0.1, float(ayar["kalin"]), z - IT_ON)), dt)
	k.global_position = k.global_position.move_toward(_basina(n.to_global(Vector3(EKIP_YAN + 0.1, 0, z)) + kay), dt * 6.0)
	_don(k, dt, IT_ACI)


func _siradaki() -> int:
	return mini(dosenen / int(ayar["uc_uca"]), int(ayar["dizi"]) - 1)


## Omuzdaki kalası taşıyanlarıyla götürür
func _gotur(n: Node3D, kisi: Array, hedef: Vector3, sure: float) -> void:
	var a := n.global_position
	var yb := n.global_rotation.y
	var t := 0.0
	while t < sure and is_instance_valid(n):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		var q := clampf(t / sure, 0.0, 1.0)
		q = q * q * (3.0 - 2.0 * q) if sure < 1.0 else q
		n.global_position = a.lerp(hedef, q)
		n.global_rotation.y = lerp_angle(yb, global_rotation.y, q)
		for i in kisi.size():
			var k := kisi[i] as Node3D
			k.global_position = k.global_position.move_toward(_basina(n.global_position + global_basis * Vector3(EKIP_YAN, 0, EKIP_ARA[i])), dt * 5.0)
			_don(k, dt)
		_yol_ver(n.global_position)


## Kalas yere iner, kıyıdan sürülür: dizinin bütünü bir kalas boyu ileri gider
func sur(n: Node3D, kisi: Array) -> void:
	kisi = _sirala(kisi.slice(0, EKIP_ARA.size()))
	mesgul = true
	var r := _siradaki()
	var boy := float(ayar["boy"])
	n.reparent(_dosek, true)
	var a := n.transform
	var b := Transform3D(Basis.IDENTITY, Vector3(dizi_x(r), 0.05, _giris()))
	var t := 0.0
	while t < SURE_INDIR:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var i := 1.0 - minf(t / SURE_INDIR, 1.0)
		n.transform = a.interpolate_with(b, 1.0 - i * i)      # yere yaklaştıkça yavaşlar: eğilenlerin elleri yetişir
		_yol_ver(n.global_position)
		if elde(n):
			_iten(n, kisi, 0.0, get_process_delta_time())
	Audio.sfx_at("wood_creak", n, -2.0)
	var dizi: Array = _diziler[r]
	dizi.append(n)
	var bas: Array = dizi.map(func(m: Node3D) -> Vector3: return m.position)
	t = 0.0
	while t < SURE_SUR:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var q := clampf(t / SURE_SUR, 0.0, 1.0)
		q = q * q * (3.0 - 2.0 * q)
		for i in dizi.size():
			var h: Vector3 = bas[i]
			(dizi[i] as Node3D).position = Vector3(h.x, lerpf(h.y, -0.005, q) + 0.1 * sin(PI * q), h.z - boy * q)
		_yol_ver(n.global_position)
		_iten(n, kisi, q, get_process_delta_time())
	dosenen += 1
	Vfx.dust(get_parent(), _dosek.to_global((dizi[0] as Node3D).position + Vector3(0, 0.1, 0.4 - boy * 0.5)), 0.5)
	Vfx.dust(get_parent(), to_global(Vector3(0, 0.1, _yaka())), 0.4)
	Audio.sfx_at("kalas", n, -7.0)
	for k: Node3D in kisi:
		YereIt.birak(k)
		_yurut(k, "")
	_carp()
	mesgul = false
	uzadi.emit()
	if dosenen == int(ayar["uc_uca"]):
		acildi.emit()
	if dosenen == _toplam():
		bitti.emit()


## İtenler kalasın yanında, yakanın kenarına kadar birlikte yürür
func _iten(n: Node3D, kisi: Array, q: float, dt: float) -> void:
	for i in kisi.size():
		var k := kisi[i] as Node3D
		var z := maxf(_giris() + EKIP_ARA[i] - float(ayar["boy"]) * q, _yaka() + 0.6 + i * 0.85)
		var zn := z - to_local(n.global_position).z
		if zn - IT_ON < float(ayar["boy"]) * 0.5 - 0.05:
			yaninda(k, n, zn, dt)
		elif k.has_meta("yere_it"):      # kalasın ucu ellerinden geçti: doğrulur
			YereIt.birak(k)
			_yurut(k, "")


## Kalasın yolunda dikilen oyuncu yana itilir: kalas ve taşıyanlar içinden geçmez
func _yol_ver(orta: Vector3) -> void:
	var o := _kisi()
	if o == null:
		return
	var p := to_local(o.global_position)
	var c := to_local(orta)
	if p.z < _yaka() + 0.1 or absf(p.z - c.z) > float(ayar["boy"]) * 0.5 + 0.4 or p.y > 1.2:
		return
	var d := p.x - c.x
	if d > -0.75 and d < 0.95:
		o.global_position += global_basis.x * (1.0 if d > 0.35 else -1.0) * get_process_delta_time() * 3.2
