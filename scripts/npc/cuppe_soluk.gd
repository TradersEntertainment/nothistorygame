extends Node
## Kadro modelinin yalnız al kırmızı kumaşını başka (soluk) renge çevirir; yüz, sakal, el aynı kalır. Kılık değiştirmiş biri için.
## Kur: preload("res://scripts/npc/cuppe_soluk.gd").tak(kisi)  ·  başka renk: tak(kisi, Color(…))
## Dokuyu değil gölgelendiriciyi değiştirir; model uzakta/yakında yeniden giyilse de tutar (tek seferlik boya: npc/kumas_boya.gd).

const RENK := Color(0.27, 0.165, 0.085)      # yıpranmış kahverengi (doğrusal)
const SATIR := "	albedo_tex *= COLOR;"        # gölgelendiricide boyanın girdiği yer

const KOD := """	{
		float cs_d = max(albedo_tex.g, albedo_tex.b);
		float cs_k = smoothstep(4.0, 8.0, albedo_tex.r / max(cs_d, 0.003));      // tende oran 2-3, kırmızı kumaşta 20'nin üstünde
		albedo_tex.rgb = mix(albedo_tex.rgb, vec3(%s) * albedo_tex.r + vec3(0.004), cs_k);
	}
	albedo_tex *= COLOR;"""
static var _cevrik := {}      # renk → {asıl gölgelendirici → boyalısı (yoksa null)}
var _renk := RENK
var _t := 0.0


static func tak(kisi: Node3D, renk := RENK) -> void:
	if not kisi.has_node("CuppeSoluk"):
		var n: Node = new()
		n.name = "CuppeSoluk"
		n._renk = renk
		kisi.add_child(n)


## Model sonradan giyiliyor, yakına gelince yenileniyor: arada bir bakılır
func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	var cevrik: Dictionary = _cevrik.get_or_add(_renk, {})
	for mi: MeshInstance3D in get_parent().find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("gderi") or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null or m.shader == null or m.shader in cevrik.values():
				continue
			if not cevrik.has(m.shader):
				var yeni: Shader = null
				if m.shader.code.contains(SATIR):
					yeni = Shader.new()
					yeni.code = m.shader.code.replace(SATIR, KOD % ("%f, %f, %f" % [_renk.r, _renk.g, _renk.b]))
				else:
					push_warning("cuppe_soluk: gölgelendiricide boya satırı yok, kumaş boyanmadı")
				cevrik[m.shader] = yeni
			if cevrik[m.shader] != null:
				m.shader = cevrik[m.shader]
