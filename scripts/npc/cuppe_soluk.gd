extends Node
## Kılık değiştirmiş Kardinal Isidoros: kadro modeli kırmızı kardinal cüppesiyle geliyor, "tanınmadan" çıkan adam al al yanıyordu.
## Bu düğüm kişinin yalnız kırmızı kumaşını yıpranmış kahverengiye çevirir; yüz, sakal, el aynı kalır. 26 (esir kafilesi), 27 (rıhtım).
## Kullanım: preload("res://scripts/npc/cuppe_soluk.gd").tak(kisi)

const KOD := """	{
		float cs_d = max(albedo_tex.g, albedo_tex.b);
		float cs_k = smoothstep(4.0, 8.0, albedo_tex.r / max(cs_d, 0.003));      // tende oran 2-3, kırmızı kumaşta 20'nin üstünde
		albedo_tex.rgb = mix(albedo_tex.rgb, vec3(0.27, 0.165, 0.085) * albedo_tex.r + vec3(0.004), cs_k);
	}
	albedo_tex *= COLOR;"""
static var _cevrik := {}      # asıl gölgelendirici → kahverengilisi (yoksa null)
var _t := 0.0


static func tak(kisi: Node3D) -> void:
	if not kisi.has_node("CuppeSoluk"):
		var n: Node = new()
		n.name = "CuppeSoluk"
		kisi.add_child(n)


## Model sonradan giyiliyor, yakına gelince yenileniyor: arada bir bakılır
func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	for mi: MeshInstance3D in get_parent().find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("gderi") or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null or m.shader == null or m.shader in _cevrik.values():
				continue
			if not _cevrik.has(m.shader):
				var yeni: Shader = null
				if m.shader.code.contains("	albedo_tex *= COLOR;"):
					yeni = Shader.new()
					yeni.code = m.shader.code.replace("	albedo_tex *= COLOR;", KOD)
				_cevrik[m.shader] = yeni
			if _cevrik[m.shader] != null:
				m.shader = _cevrik[m.shader]
