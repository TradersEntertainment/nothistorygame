extends "res://tests/_ist/ist3d_kare.gd"
## IST3DKAPSAM (ŞARTNAME §11.3): kit dışındaki her görünen ağ mor çizilir; altı karede mor piksel 0 olmalı. İzinli istisna (§10 kapsam
## tablosunun son satırı): gök, z > 18,5 ve |x| > 30 ötesindeki arazi, kişiler ve ellerindeki eşya. Onlar gri çizilir, SAYILMAZ ama yazılır.
##   xvfb-run … res://tests/_ist/ist3d_kapsam.tscn -- --ist3d=cadde [--ist3d-ara] [shots=KLASÖR]
## Satır: IST3DKAPSAM ad=… mor=N pay=%… · IST3DKAPSAM OZET PASS|FAIL

const MOR := Color(1, 0, 1)
static var _mor: ShaderMaterial
static var _gri: StandardMaterial3D
static var _siyah: StandardMaterial3D


## Kit ve kişi dışındaki her görünür ağı boyar: bölge kutusunda (|x| ≤ 30, z ≤ 18,5) mor, ötesinde gri. Dönen: boyanan düğüm sayısı
## Kit düz siyaha çekilir, parıltı, renk düzeltmesi ve sis kapanır: mor yalnız kit dışı ağdan gelebilir (pembe sıva mor sayılmaz).
static func boya(kok: Node) -> int:
	if _mor == null:
		_mor = ShaderMaterial.new()
		_mor.shader = Shader.new()
		_mor.shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, fog_disabled;\nvarying vec3 w;\nvoid vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }\nvoid fragment() { bool ic = abs(w.x) <= 30.0 && w.z <= 18.5; ALBEDO = ic ? vec3(1.0, 0.0, 1.0) : vec3(0.35); }\n"
		_gri = StandardMaterial3D.new()
		_gri.albedo_color = Color(0.5, 0.5, 0.5)
		_siyah = StandardMaterial3D.new()
		_siyah.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_siyah.albedo_color = Color.BLACK
		_siyah.disable_fog = true
		_siyah.cull_mode = BaseMaterial3D.CULL_DISABLED
	for we: WorldEnvironment in kok.get_tree().root.find_children("*", "WorldEnvironment", true, false):
		we.environment.glow_enabled = false
		we.environment.adjustment_enabled = false
		we.environment.fog_enabled = false
	for m: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("ist3d"):
			m.material_override = _siyah
	var n := 0
	for d in _hepsi(kok, []):
		(d as GeometryInstance3D).material_override = _mor
		(d as GeometryInstance3D).material_overlay = null
		n += 1
	return n


static func _hepsi(n: Node, out: Array) -> Array:
	if n.has_meta("ist3d") or n is Person or n is CharacterBody3D or n is Skeleton3D or n is Soldier or n is CanvasLayer or n is Camera3D:
		return out
	if n is GeometryInstance3D and not n is Label3D and n.name != "Yildiz":
		out.append(n)
	for c in n.get_children(true):
		_hepsi(c, out)
	return out


## Karede (çizginin sıkıştırmasından önce, ham görüntüde) mor piksel. Glow ve renk düzeltmesi moru kaydırır: ton eşiğiyle sayılır
static func say(im: Image) -> int:
	var b := im.duplicate() as Image
	b.convert(Image.FORMAT_RGB8)
	var d := b.get_data()
	var n := 0
	for i in range(0, d.size(), 3):
		if d[i] > 150 and d[i + 2] > 150 and d[i + 1] < 90:
			n += 1
	return n


func _surus() -> void:
	await _kur31()
	print("IST3DKAPSAM boyanan=%d" % boya(ch))
	var kotu := 0
	for k: int in kamlar:
		var b: Array = KAMERA[k]
		_kamera(b[1], b[2])
		await _bekle(1.0)
		boya(ch)                    # akışla sonradan gelenler
		await _bekle(0.4)
		await _cek("mor_" + String(b[0]))
		var m := say(get_viewport().get_texture().get_image())
		if k <= 6:
			kotu += m
		print("IST3DKAPSAM ad=%s mor=%d pay=%%%.2f%s" % [b[0], m, m / 20736.0, "" if k <= 6 else " (puanlanmaz)"])
	print("IST3DKAPSAM OZET %s mor=%d" % ["PASS" if kotu == 0 else "FAIL", kotu])
	get_tree().quit()
