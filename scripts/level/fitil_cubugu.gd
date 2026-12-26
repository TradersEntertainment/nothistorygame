extends RefCounted
## Fitil çubuğu: topu ateşleyenin ince değneği; çatal ucuna yavaş yanan fitil sarılı, fitilin ucu için için kor, üstünde ince duman.
## Kur: FitilCubugu.ver(kisi, {"aim": falya, "aim_world": true}) → kişinin eline (eldeki aletler bırakılır; oyundaki tek satır)
##      FitilCubugu.kur(host, yer) → sivri dibi yere saplı durur, topun yanında bekler
##      FitilCubugu.yap(host, 1.18) → yalnız çubuk (+Z ucu fitil; duvara dayamak, elde tutmak için)
## Ayar: aim, aim_world, hand, phase (Items.attach_tool gibi) · boy (m) · yanik (false: sönük) · duman (false: dumansız) · yon (rad; kur)

const Mutfak := preload("res://scripts/level/mutfak.gd")
const R := 0.0125                      # değneğin yarıçapı
const DIP := -0.14                     # elin arkasında kalan pay
const EGIK := 0.09                     # yere saplı dururken eğimi (rad)
const AGAC := Color("8a6a46")
const FITIL := Color("a58e63")
const FITIL_R := 0.0065
const SARIM := 5
const KOR := Color("ff6a22")
const TUTAN := "handspike"             # iki elli tutuşu ödünç alınan alet (Items.TOOLS)


static func ver(kisi: Node3D, ayar := {}) -> Node3D:
	if kisi.has_method("drop_tools"):
		kisi.call("drop_tools")
	var t: Node3D = kisi.call("give_tool", TUTAN, ayar)
	if t == null:
		return null
	for c in t.get_children():
		c.free()
	var n := yap(t, float(ayar.get("boy", t.get_meta("len", 1.18))), ayar)
	t.set_meta("gderi_silah", [n, []])      # Kavrama üstüne ikinci bir model takmaz
	return t


static func kur(host: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var n := yap(host, float(ayar.get("boy", 1.18)), ayar)
	n.transform = Transform3D(Basis(Vector3.UP, float(ayar.get("yon", 0.0))) * Basis(Vector3.RIGHT, -PI * 0.5 + EGIK), yer + Vector3(0, -DIP - 0.05, 0))
	return n


static func yap(host: Node3D, boy := 1.18, ayar := {}) -> Node3D:
	var n := Node3D.new()
	n.name = "FitilCubugu"
	host.add_child(n)
	var cat := boy - 0.11                   # çatalın başı
	Mutfak.direkler(n, [[Vector3(0, 0, DIP), Vector3(0, 0, cat), R], [Vector3(0, 0, cat - 0.01), Vector3(0.034, 0.004, boy), R * 0.62],
		[Vector3(0, 0, cat - 0.01), Vector3(-0.03, -0.004, boy - 0.012), R * 0.62]], AGAC, 5)
	# Fitil değneğe sarılıp çatalın arasından öne uzanır; fazlası sapta bir halka sarkar
	var ps: Array = [Vector3(0.012, -0.10, cat - 0.30), Vector3(0.02, -0.055, cat - 0.24)]
	for i in SARIM * 8 + 1:
		var u := float(i) / (SARIM * 8)
		var o := TAU * SARIM * u
		ps.append(Vector3(cos(o), sin(o), 0) * (R + FITIL_R) + Vector3(0, 0, lerpf(cat - 0.2, cat - 0.02, u)))
	ps.append_array([Vector3(0.002, 0.012, boy - 0.05), Vector3(0.0, 0.014, boy), Vector3(0.003, 0.022, boy + 0.045)])
	var ip := MeshInstance3D.new()
	ip.name = "Fitil"
	ip.mesh = Stage.rope_mesh(ps, FITIL_R, FITIL)
	ip.material_override = Stage.rope_material()
	ip.set_meta("no_walk", true)
	n.add_child(ip)
	if bool(ayar.get("yanik", true)):
		var kor := Props.ball(n, FITIL_R * 1.35, ps[-1], KOR, Vector3(1, 1, 1.7), 8)
		kor.name = "Kor"
		kor.material_override = Props.mat(KOR, 3.0, false, "", false)
		kor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if bool(ayar.get("duman", true)):
			_duman(n, ps[-1])
	return n


## Korun ucundan tel gibi yükselen duman
static func _duman(n: Node3D, yer: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.name = "Duman"
	p.position = yer
	p.amount = 10
	p.lifetime = 1.5
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 5.0
	p.gravity = Vector3(0.05, 0.12, 0)
	p.initial_velocity_min = 0.16
	p.initial_velocity_max = 0.24
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var buyu := Curve.new()
	buyu.add_point(Vector2(0, 0.35))
	buyu.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = buyu
	var son := Gradient.new()
	son.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	son.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = son
	p.mesh = Vfx.duman(0.05, Color(0.78, 0.76, 0.73, 0.22))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(p)
