extends Node
## Rüzgârdaki çadır: hazır bir çadırın bezi kendi dokusuyla çırpınır, direği kırılınca devrilir ya da ipi kopunca uçup gider.
## Kur: preload("res://scripts/level/cadir_ruzgar.gd").kur(cadir, {"yon": Vector3(0, 0, 1)}); döneni sakla:
##   siddet(0…2.5) rüzgârın gücü · devril() olduğu yere yatar · ucur(ipin bağlı olduğu nokta) · bitir() sahne atlayınca · baksinlar(kişiler, çadır, sn)
## Ayarlar: AYAR tablosu.

const GOLGE := preload("res://scripts/level/cadir_ruzgar.gdshader")
const AYAR := {
	"yon": Vector3(0, 0, 1),     # rüzgârın estiği yön (birim, yatay)
	"zemin": Callable(),         # (x, z) -> y; verilmezse çadırın kendi yüksekliği (level/yer_sor.gd)
	"siddet": 1.0,
	"devrilme": 1.5,             # sn
	"kayma": 2.5,                # devrilirken rüzgâr yönüne (m)
	"ucus": 9.0,                 # gözden kaybolana dek (sn)
	"uzaga": 70.0,               # uçarken gittiği yol (m)
	"asili": 2.4,                # büyüdükçe önce olduğu yerin üstünde döner, sonra savrulur (yolun üssü)
	"yukari": 3.0,               # ilk savruluşta yükseldiği (m)
	"tirman": 0.2,               # sonra gittiği her metrede yükseldiği (m): arkasından bakanın karesinde kalır
	"orta": 1.4,                 # dönme merkezinin yüksekliği (m)
	"ip_renk": Color("c09a68"),
	"ses_kop": "ip_kop", "ses_uc": "yelken", "ses_kir": "tahta_kir", "ses_dus": "bez",
}

var ayar := {}
var bez: Array = []              # bezin rüzgâr malzemeleri
var _c: Node3D
var _ucus: Tween


static func kur(cadir: Node3D, ayar_ := {}) -> Node:
	var r = new()
	r.name = "Ruzgar"
	r.ayar = AYAR.duplicate()
	r.ayar.merge(ayar_, true)
	r._c = cadir
	cadir.add_child(r)
	r._bezle()
	r.siddet(float(r.ayar["siddet"]))
	return r


func siddet(v: float) -> void:
	for m: ShaderMaterial in bez:
		m.set_shader_parameter("siddet", v)


## Direği kırılan çadır rüzgâr yönüne yatar, çöker; bezi yerde çırpınmayı sürdürür
func devril() -> void:
	_govdesiz()
	siddet(1.7)
	Audio.sfx_at(ayar["ses_kir"], _c, 4.0)
	var b0 := _c.basis
	var p0 := _c.position
	var yon: Vector3 = ayar["yon"]
	var eks := Vector3.UP.cross(yon).normalized()
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var e := k * k
		_c.basis = Basis(eks, 0.62 * sin(PI * k) + 0.1 * k) * b0 * Basis.from_scale(Vector3(1.0 + 0.18 * e, 1.0 - 0.76 * e, 1.0 + 0.18 * e))
		_c.position = _yere(p0 + yon * float(ayar["kayma"]) * e), 0.0, 1.0, float(ayar["devrilme"]))
	tw.tween_callback(Audio.sfx_at.bind(ayar["ses_dus"], _c, -4.0, 0.9))


## İpi kopar, bez şişer, rüzgâra yatar, döne döne yükselip gider; uzakta gizlenir
func ucur(ip_ucu := Vector3.INF) -> void:
	_govdesiz()
	siddet(2.2)
	if ip_ucu != Vector3.INF:      # kopan ipin ucu bezde sallanır
		Stage.rope(_c, _c.to_local(ip_ucu), _c.to_local(ip_ucu + Vector3(0.35, -1.5, 0.2)), 0.12, 0.022, ayar["ip_renk"])
	var p0 := _c.position
	var b0 := _c.basis
	var yon: Vector3 = ayar["yon"]
	var eks := Vector3.UP.cross(yon).normalized()
	var orta := Vector3(0, float(ayar["orta"]), 0)
	var sure: float = ayar["ucus"]
	var yatay := yon * float(ayar["uzaga"])
	var tw := create_tween()
	_ucus = tw
	tw.tween_method(func(k: float) -> void:
		var sn := k * sure
		var sis := smoothstep(0.0, 0.8, sn) * (1.0 - smoothstep(1.2, 2.4, sn))
		var r := Basis(Vector3.UP, 4.4 * k) * Basis(eks, 0.55 * smoothstep(0.1, 1.0, sn) + 1.9 * k + 0.16 * sin(sn * 4.0))
		_c.basis = r * b0 * Basis.from_scale(Vector3(1.0 + 0.10 * sis, 1.0 + 0.16 * sis, 1.0 + 0.10 * sis))
		var git := yatay * pow(k, float(ayar["asili"]))
		var yuksek := float(ayar["yukari"]) * smoothstep(0.0, 1.7, sn) + float(ayar["tirman"]) * git.length()
		_c.position = p0 + orta - r * orta + git + Vector3(0, yuksek, 0), 0.0, 1.0, sure)
	tw.tween_callback(_c.hide)
	Audio.sfx_at(ayar["ses_kop"], _c, 2.5)
	Audio.sfx_at(ayar["ses_uc"], _c, 1.5)


## Sahne atladı (fırtınadan sabaha): havadaki çadır çoktan gitmiştir, duranın bezi durulur
func bitir() -> void:
	siddet(0.25)
	if _ucus and _ucus.is_valid():
		_ucus.kill()
		_c.hide()


## Çevredekiler başını çevirip izler, `gosteren` sırayla eliyle gösterir; sonra eski işlerine (sonra[kişi] varsa ona) döner
static func baksinlar(kisiler: Array, hedef: Node3D, sn := 5.0, gosteren := [], sonra := {}) -> void:
	for p: Person in kisiler:
		if is_instance_valid(p):
			p.look_target = hedef
	for g in gosteren:
		if is_instance_valid(g):
			g.emote("point")
			await g.get_tree().create_timer(0.7, false).timeout
	if not is_instance_valid(hedef) or not hedef.is_inside_tree():
		return
	await hedef.get_tree().create_timer(maxf(0.1, sn - 0.7 * gosteren.size()), false).timeout
	for p in kisiler:
		if is_instance_valid(p) and (p as Person).look_target == hedef:
			(p as Person).look_target = sonra.get(p, null)


const YerSor := preload("res://scripts/level/yer_sor.gd")
func _yere(p: Vector3) -> Vector3:
	var f := YerSor.bic(ayar["zemin"])
	return Vector3(p.x, f.call(p.x, p.z), p.z) if f.is_valid() else p


func _govdesiz() -> void:
	for b in _c.find_children("*", "StaticBody3D", true, false):
		(b as StaticBody3D).collision_layer = 0


## Bez yüzeylere rüzgâr malzemesi (çadırın kendi dokusu ve rengiyle)
func _bezle() -> void:
	for n in _c.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var yeni := {}
		for y in mi.mesh.get_surface_count():
			var m := mi.get_active_material(y) as BaseMaterial3D
			if m == null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.uv1_triplanar:
				continue
			var sm := ShaderMaterial.new()
			sm.shader = GOLGE
			sm.set_shader_parameter("doku", m.albedo_texture)
			sm.set_shader_parameter("renk", m.albedo_color)
			sm.set_shader_parameter("uv_k", m.uv1_scale)
			sm.set_shader_parameter("uv_o", m.uv1_offset)
			if m.normal_enabled and m.normal_texture:
				sm.set_shader_parameter("kabart", m.normal_texture)
				sm.set_shader_parameter("kabart_var", 1.0)
			sm.set_shader_parameter("orta", mi.to_local(_c.global_position))
			sm.set_shader_parameter("yukari", mi.global_basis.inverse() * _c.global_basis.y.normalized())
			yeni[y] = sm
		if yeni.size() != mi.mesh.get_surface_count():
			continue
		mi.material_override = null
		for y: int in yeni:
			mi.set_surface_override_material(y, yeni[y])
			bez.append(yeni[y])
		mi.extra_cull_margin = 0.6
