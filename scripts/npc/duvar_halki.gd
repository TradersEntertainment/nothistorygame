extends Node3D
## DUVAR HALKI: sur, burç bedeni, rıhtım duvarı gibi korkuluklu bir çizginin ardına ayakta adam dizer. Yer, görünen duvarın kendi
## ağından bulunur (dışarıdan içeri taranır, korkuluktan sonra gelen yürüme yolu): kimse havada ya da dişin üstünde durmaz.
## Kurulum:  var h := DuvarHalki.kur(host, duvar_kok, a, b, {"kim": […]})     # a–b: duvarın DIŞINDA, ona koşut çizgi (dünya)
##           h.sevin()                                                       # bağırıp el kaldırırlar
## Ayarlar:  AYAR tablosu. "kim": [{Person seçenekleri}, …] sırayla dağıtılır, her birinde "tip" (kadro modeli) verilebilir

const AYAR := {
	"kim": [{"pants": Color("3a3028"), "mustache": true}],
	"ag": "*",                         # duvar ağlarının ad kalıbı
	"ara": 3.7,                        # iki kişi arası (m)
	"derin": 42.0,                     # çizgiden içeri kaç metre taranır
	"korkuluk": Vector2(0.8, 2.0),     # korkuluk ile yürüme yolu arasındaki basamak (en az, en çok)
	"en_alcak": 5.0,                   # bundan alçak yere kimse konmaz (dünya y)
	"geri": 0.35,                      # korkuluktan kaç metre içeride durur
	"jest": "cheer", "ses": "war_cry", "ses_db": -15.0, "ses_ton": 1.08,
}

var kisiler: Array[Person] = []
var _a := {}


static func kur(host: Node3D, duvar: Node, a: Vector3, b: Vector3, ayar := {}) -> Node3D:
	var h: Node3D = load("res://scripts/npc/duvar_halki.gd").new()
	h.name = "DuvarHalki"
	h._a = AYAR.merged(ayar, true)
	host.add_child(h)
	if duvar != null:
		h._diz(duvar, a, b)
	return h


func sevin(tur := 2, ara := 1.6) -> void:
	if kisiler.is_empty():
		return
	Audio.sfx(_a["ses"], float(_a["ses_db"]), float(_a["ses_ton"]))
	for i in tur:
		for q in kisiler:
			if is_instance_valid(q):
				q.get_tree().create_timer(randf_range(0.0, 0.5), false).timeout.connect(q.emote.bind(String(_a["jest"])))
		await get_tree().create_timer(0.05 if Stage.fast() else ara, false).timeout
		if not is_inside_tree():
			return


func _diz(duvar: Node, a: Vector3, b: Vector3) -> void:
	var boy := (b - a) * Vector3(1, 0, 1)
	var yon := boy.normalized()
	var ic := yon.cross(Vector3.UP)      # a'dan b'ye bakanın sağı; duvar solda kalıyorsa a ile b'yi değiştir
	var derin := float(_a["derin"])
	var alan := AABB(a, Vector3.ZERO).expand(b).expand(a + ic * derin).expand(b + ic * derin)
	var aglar: Array = []
	for m: MeshInstance3D in duvar.find_children(String(_a["ag"]), "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var k := m.global_transform * m.mesh.get_aabb()
		if k.position.x > alan.end.x or k.end.x < alan.position.x or k.position.z > alan.end.z or k.end.z < alan.position.z:
			continue
		var ucgen := m.mesh.generate_triangle_mesh()
		if ucgen:
			aglar.append([m.global_transform, m.global_transform.affine_inverse(), ucgen])
	var bas: Vector2 = _a["korkuluk"]
	var kim: Array = _a["kim"]
	for i in int(boy.length() / float(_a["ara"])) + 1:
		var p := a + yon * (i * float(_a["ara"]))
		var onceki := -INF
		var d := 0.0
		while d < derin:
			var q := p + ic * d
			var y := -INF
			for g: Array in aglar:
				var ters: Transform3D = g[1]
				var r: Dictionary = (g[2] as TriangleMesh).intersect_ray(ters * Vector3(q.x, a.y + 80.0, q.z), (ters.basis * Vector3.DOWN).normalized())
				if not r.is_empty():
					y = maxf(y, ((g[0] as Transform3D) * (r["position"] as Vector3)).y)
			if y > float(_a["en_alcak"]) and onceki - y > bas.x and onceki - y < bas.y:
				_koy(kim[kisiler.size() % kim.size()], Vector3(q.x, y, q.z) + ic * float(_a["geri"]), -ic)
				break
			onceki = y
			d += 0.25


func _koy(kim: Dictionary, yer: Vector3, bakis: Vector3) -> void:
	var n := Person.new(kim)
	if kim.has("tip"):
		n.set_meta("gderi_tip", kim["tip"])
	n.set_meta("no_talk", true)
	n.set_meta("no_chat", true)
	add_child(n)
	n.global_position = yer
	n.global_rotation.y = atan2(bakis.x, bakis.z)      # kişi +z'ye bakar
	kisiler.append(n)
