extends Node3D
## OMUZDA İNSAN: iki kişi, sırtüstü yatan birini omuzlarında taşır. Öndeki yatanın dış bileğini kavrar, arkadaki sırtını
##   dış yandan destekler; yürüyüş ve kol duruşu kişilerin kendisindendir (Rig "carry" + GDeri ortak omuz yükü).
## Kurmak: var t = preload("res://scripts/npc/omuzda_insan.gd").kur(host, [öndeki, arkadaki], yatan, {ayar})
##   Üçü de host'un çocuğu olur. Yürütmek: her karede t.koy(orta, yaw); ya da ayarda "yol" ver, kendi gidip gelir.
##   Bırakmak: t.birak() (kollar iner, eller boşalır; yatanı sahne kaldırır).
## Ayarları: AYAR tablosu (metre). "yol": [Vector3…] ve "hiz" (m/sn) verilirse kendi yürür; "zemin" (x, z) -> y (boşsa bölümünki).

const YerSor := preload("res://scripts/level/yer_sor.gd")

const AYAR := {
	"aralik": 0.5,       # taşıyanların ortadan uzaklığı
	"yan": 0.42,         # yatanın ortası, taşıyanın omuz yanında (yerel +X)
	"boy": 1.58,         # yatanın gövde ortasının yerden yüksekliği
	"topuk": 0.84,       # yatanın topukları ortanın bu kadar önünde
	"tut": [[0.52, 1.57, 0.052], [0.57, 1.5, 0.045]],      # [yan, yükseklik, yarıçap]: öndekinin ve arkadakinin kavradığı yer
	"yol": [],
	"hiz": 0.9,
	"zemin": Callable(),
}
## shoulder_load: kol yükü kavrar · no_turn: yönü yük verir, gövde adımın yönüne sapmaz · no_yield: yanındakine yol açıp yükten kaymaz
const IMLER := ["shoulder_load", "no_turn", "no_yield"]
const TUT_ON := 0.085      # tutamak omzun biraz önünde başlar: el omuzdan 0,2 m ileride kapanır
const TUT_BOY := 0.3
const DONUS := 1.6         # kendi yürürken dönüş hızı (rad/sn)

var ayar := {}
var tasiyan: Array = []
var yatan: Node3D
var orta := Vector3.ZERO
var yaw := 0.0
var _tutamak: Array[MeshInstance3D] = []
var _imler: Array = []
var _yol_i := 0
var _yol_yon := 1


static func kur(host: Node, tasiyanlar: Array, yatan_kisi: Node3D, p_ayar := {}) -> Node3D:
	var n: Node3D = (load("res://scripts/npc/omuzda_insan.gd") as GDScript).new()
	n._kur(host, tasiyanlar, yatan_kisi, p_ayar)
	return n


func _kur(host: Node, tasiyanlar: Array, yatan_kisi: Node3D, p_ayar: Dictionary) -> void:
	name = "OmuzdaInsan"
	ayar = AYAR.duplicate(true)
	ayar.merge(p_ayar, true)
	tasiyan = tasiyanlar
	yatan = yatan_kisi
	host.add_child(self)
	for k: Node3D in tasiyan + [yatan]:
		if k.get_parent() == null:
			host.add_child(k)
	for i in tasiyan.size():
		var k: Node3D = tasiyan[i]
		for im: String in IMLER:
			if not k.has_meta(im):
				k.set_meta(im, true)
				_imler.append([k, im])
		k.get("rig").activity = "carry"
		_tutamak.append(_tutamak_kur(float(ayar["tut"][i][2])))
	yatan.call("set_activity", "lie")      # kaskatı, kolları yanında
	yatan.get("rig").lock += 1
	var yol: Array = ayar["yol"]
	if yol.size() > 1:
		koy(yol[0], atan2(yol[1].x - yol[0].x, yol[1].z - yol[0].z))
	set_process(yol.size() > 1)


## İkisi birlikte, ortadaki yükle döner. Ayaklar önde, baş arkada; yüzü göğe
func koy(p_orta: Vector3, p_yaw: float) -> void:
	orta = p_orta
	yaw = p_yaw
	var ileri := Vector3(sin(yaw), 0, cos(yaw))
	var yan := Vector3(cos(yaw), 0, -sin(yaw))
	for i in tasiyan.size():
		var k: Node3D = tasiyan[i]
		k.position = orta + ileri * float(ayar["aralik"]) * (1.0 if i == 0 else -1.0)
		k.rotation.y = yaw
		var t: Array = ayar["tut"][i]
		_tutamak[i].transform = Transform3D(Basis(yan, ileri, yan.cross(ileri)), k.position + ileri * TUT_ON + yan * float(t[0]) + Vector3(0, float(t[1]), 0))
	yatan.transform = Transform3D(Basis((-ileri).cross(Vector3.UP), -ileri, Vector3.UP), orta + ileri * float(ayar["topuk"]) + yan * float(ayar["yan"]) + Vector3(0, float(ayar["boy"]), 0))


## Yük gitti: taşıma duruşu çözülür (boş omza tutunmasınlar)
func birak() -> void:
	set_process(false)
	for t in _tutamak:
		t.visible = false
	for k: Node3D in tasiyan:
		k.get("rig").activity = ""
	for q: Array in _imler:      # yalnız kendi koyduğu imler
		if is_instance_valid(q[0]):
			(q[0] as Node).remove_meta(q[1])
	_imler.clear()


func _process(delta: float) -> void:
	var yol: Array = ayar["yol"]
	var h: Vector3 = yol[_yol_i]
	var d := Vector3(h.x - orta.x, 0, h.z - orta.z)
	if d.length() < 0.15:
		if _yol_i + _yol_yon < 0 or _yol_i + _yol_yon >= yol.size():
			_yol_yon = -_yol_yon
		_yol_i += _yol_yon
		koy(orta, yaw)      # durakta da yerinde tutulur
		return
	var y := rotate_toward(yaw, atan2(d.x, d.z), DONUS * delta)
	var adim := minf(d.length(), float(ayar["hiz"]) * delta) if absf(angle_difference(y, atan2(d.x, d.z))) < 0.5 else 0.0
	var p := orta + d.normalized() * adim
	var f := YerSor.bic(ayar["zemin"])
	if f.is_valid():
		p.y = float(f.call(p.x, p.z))
	koy(p, y)


## Görünmez tutamak: GDeri omuz yükünü yakındaki ağlardan arar ve insanı yük saymaz (merdiveni, sedye sırığını bulur). Yük
## insan olunca el boşta kalıyor, kol başın arkasına bükülüyor, yen içi boş bir boruya dönüyordu. Çizilmez, gölge atmaz
func _tutamak_kur(r: float) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = TUT_BOY
	c.radial_segments = 8
	c.rings = 1
	var m := MeshInstance3D.new()
	m.mesh = c
	m.layers = 0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m
