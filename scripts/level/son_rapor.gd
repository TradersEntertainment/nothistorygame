extends Node3D
## 14: Nihat'ın son raporu baştan sona tek kâğıttır. Daktiloda boş durur, oyuncu yazdıkça satırlar üstüne düşüp yukarı kayar,
## bitince çekilip Nihat'ın önüne konur, mühür ona basılır, sonra Saniye'nin eline geçer. Eskiden daktiloda başka bir dosyanın
## dolu sayfası duruyor, yazı yalnız ekranda çıkıyor, mühür boş bir yaprağa basılıyordu.

const EN := 0.209
const BOY := 0.29
const SILINDIR := Vector3(0.45, 1.022, 4.119)      # kâğıdın daktilodan çıktığı çizgi (oda modelinden ölçüldü)
const EGIM := -8.5
const MASADA := Vector3(0.95, 0.829, 4.42)      # koltuğun önündeki form destesinin üstü
const BAS := 0.044      # başlığın payı
const HARF := 54
const PIKSEL := 0.00026
const YAZI_EN := 0.176

var _metin: Label3D
var _yuk := 0.0
var _kay: Tween


## Oda modelinin daktilosundaki dolu sayfa çıkarılır (1977 dosyası; model tek ağ olduğu için üçgenleri ayıklanır)
static func eski_sayfayi_cikar(b: Node3D) -> void:
	var mi := b.get_node_or_null("M_esya") as MeshInstance3D
	if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return
	var a := mi.mesh.surface_get_arrays(0)
	if a.size() <= Mesh.ARRAY_INDEX or a[Mesh.ARRAY_INDEX] == null or a[Mesh.ARRAY_VERTEX] == null:
		return
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var sayfa := PackedByteArray()
	sayfa.resize(v.size())
	for i in v.size():
		var p := v[i]
		if p.x > 0.345 and p.x < 0.555 and p.y > 1.002 and p.y < 1.229 and p.z > 4.083 and p.z < 4.122 \
				and (p.z > 4.097 or p.y > 1.08):      # altındaki kâğıt desteği kalır
			sayfa[i] = 1
	var yeni := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if sayfa[ix[t]] + sayfa[ix[t + 1]] + sayfa[ix[t + 2]] < 3:
			yeni.append_array([ix[t], ix[t + 1], ix[t + 2]])
	if yeni.size() == ix.size():
		return
	a[Mesh.ARRAY_INDEX] = yeni
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mi.mesh = m


## Başka bir daktilonun kâğıdı (7: sahadaki): eğik düzlemde boş yaprak; dönen yazıya RaporYaz'ın dizdiği metin yazılır
static func yaprak(ust: Node3D, yer: Vector3, egim: float, olcu: Vector2) -> Label3D:
	var n := Node3D.new()
	n.position = yer
	n.rotation_degrees.x = egim
	ust.add_child(n)
	Props.box(n, Vector3(olcu.x, olcu.y, 0.001), Vector3.ZERO, Color("f6f1e2"))
	Props.strip_outlines(n)
	var l := Label3D.new()
	l.font = load("res://assets/fonts/ui_bold.ttf")
	l.font_size = 48
	l.pixel_size = olcu.x * 0.88 / (48 * 13.0)      # satıra ~24 harf
	l.width = olcu.x * 0.88 / l.pixel_size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.outline_size = 0
	l.modulate = Color("22201e")
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.position = Vector3(-olcu.x * 0.44, olcu.y * 0.45, 0.0012)      # sola yaslı yazı merkezden başlayıp kâğıdın dışına taşıyordu
	n.add_child(l)
	return l


func kur(ust: Node3D) -> void:
	Props.box(self, Vector3(EN, BOY, 0.0012), Vector3.ZERO, Color("f6f1e2"))
	Props.strip_outlines(self)
	var b := _yazi(tr("UI_CH14_REPORT_HEAD"), Vector3(0, BOY * 0.5 - 0.012, 0.0011), 26, Color("6a2a2a"))
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_metin = _yazi("", Vector3(-YAZI_EN * 0.5, BOY * 0.5 - BAS, 0.0011), HARF, Color("22201e"))      # sola yaslı yazı yerinden sağa akar
	ust.add_child(self)
	_yuk = BAS + 0.012
	_daktiloda(_yuk)


func _yazi(metin: String, yer: Vector3, boy: int, renk: Color) -> Label3D:
	var l := Label3D.new()
	l.text = metin
	l.font = load("res://assets/fonts/ui_bold.ttf")
	l.font_size = boy
	l.pixel_size = PIKSEL
	l.outline_size = 0
	l.modulate = renk
	l.width = YAZI_EN / PIKSEL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.position = yer
	add_child(l)
	return l


## Kâğıdın silindirden yukarıda kalan boyu
func _daktiloda(yuk: float) -> void:
	rotation_degrees = Vector3(EGIM, 0, 0)
	position = SILINDIR + basis.y * (yuk - BOY * 0.5)


## Dizilen her harfte çağrılır: yazı kâğıda düşer, satır doldukça kâğıt bir satır yukarı kayar
func yazildi(metin: String) -> void:
	_metin.text = metin
	var y := _metin.font.get_multiline_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, _metin.width, HARF).y * PIKSEL
	var hedef := minf(BAS + 0.012 + y, BOY - 0.02)
	if hedef > _yuk + 0.002:
		if _kay != null:
			_kay.kill()
		var once := (position - SILINDIR).dot(basis.y) + BOY * 0.5
		_yuk = hedef
		_kay = create_tween()
		_kay.tween_method(_daktiloda, once, _yuk, 0.12)


## Daktilodan çekilir, Nihat'ın önüne yatırılır
func masaya(aninda: bool) -> void:
	if _kay != null:
		_kay.kill()
	var son := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-90), deg_to_rad(6), 0)), MASADA)
	if aninda:
		transform = son
		return
	Audio.sfx("paper_tear", -14.0, 1.3)
	var bas := transform
	var ust := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-25), deg_to_rad(12), 0)), Vector3(0.6, 1.24, 4.3))
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(u: float) -> void: transform = bas.interpolate_with(ust, u), 0.0, 1.0, 0.4)
	tw.tween_method(func(u: float) -> void: transform = ust.interpolate_with(son, u), 0.0, 1.0, 0.5)
	await tw.finished


## İmza: düzgün ya da titrek (tahrifat: "Kendi imzamı taklit ettim. Çok kötü taklit ettim.")
func imza(sahte: bool) -> void:
	var n: Array[Vector2] = [Vector2(0, 0), Vector2(0.004, 0.016), Vector2(0.010, 0.001), Vector2(0.014, 0.017), Vector2(0.018, 0.004), Vector2(0.024, 0.008),
		Vector2(0.028, 0.003), Vector2(0.034, 0.009), Vector2(0.038, 0.003), Vector2(0.045, 0.007), Vector2(0.060, 0.004)]
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	if sahte:      # el titremiş: her çizgi ikiye bölünür, uçları kayar
		var t: Array[Vector2] = []
		for i in n.size() - 1:
			t.append(n[i] + Vector2(r.randf_range(-0.0016, 0.0016), r.randf_range(-0.003, 0.003)))
			t.append(n[i].lerp(n[i + 1], 0.5) + Vector2(r.randf_range(-0.002, 0.002), r.randf_range(-0.004, 0.004)))
		n = t
	var k := Node3D.new()
	k.position = Vector3(-0.08, -BOY * 0.5 + 0.03, 0.0012)
	add_child(k)
	for i in n.size() - 1:
		var d := n[i + 1] - n[i]
		var o := (n[i] + n[i + 1]) * 0.5
		Props.box(k, Vector3(d.length() + 0.0008, 0.0012, 0.0002), Vector3(o.x, o.y, 0), Color("1c2f6a"), Vector3(0, 0, rad_to_deg(d.angle())))
	Props.strip_outlines(k)


## Mührün vuracağı yer (kâğıdın sağ altı) ve vuruşta kalan yazı
func muhur_yeri() -> Vector3:
	return to_global(Vector3(0.045, -0.088, 0.001))


func muhur() -> void:
	var l := _yazi("1453-T", Vector3(0.045, -0.078, 0.0013), 64, Color("c8262f"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.rotation_degrees.z = 9.0
