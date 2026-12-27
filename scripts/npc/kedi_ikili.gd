extends Node3D
## KEDİ, OTURAN + AYAKTA: iki gerçek model tek düğümde. `otursun` istenince ayaktaki kedi oturmaya iner, baş aynı yere gelince
## oturan modele geçilir (kedi_ayakta.gd oturma duruşu ona göre ölçüldü: boy, renk ve yüz zıplamaz); kalkarken tersi.
## Yalnız gövdedir: `hiz`, `bak`, `egil` buraya, sinme ve pençe `ayakta`ya yazılır. Kendi başına yaşayan kedi: canli_hayvan.gd.
## Kurulum: KediIkili.yeni(0.26, Color("d8843a"), true, Color.TRANSPARENT) → host.add_child(…); boya: post boyası yerine düz çarpan
const KH := preload("res://scripts/npc/kucuk_hayvan.gd")
const DortAyak := preload("res://scripts/npc/dort_ayak.gd")

var ayakta: Node3D
var oturan: MeshInstance3D
var otursun := false
var hiz: float:
	set(v):
		ayakta.hiz = v
	get:
		return ayakta.hiz
var bak: float:
	set(v):
		ayakta.bak = v
	get:
		return ayakta.bak
var egil: float:
	set(v):
		ayakta.egil = v
	get:
		return ayakta.egil


## H: oturan kedinin ölçüsü (kucuk_hayvan.gd kedi_dugum ile aynı). Model yoksa null
static func yeni(H: float, renk: Color, otur := false, boya := Color.TRANSPARENT) -> Node3D:
	if not DortAyak.hazir("kedi"):
		return null
	var o := KH.kedi_dugum(H, renk)
	if o == null:
		return null
	var n: Node3D = (load("res://scripts/npc/kedi_ikili.gd") as GDScript).new()
	n.name = "KediIkili"
	n.oturan = o
	n.ayakta = DortAyak.yeni("kedi", H, renk)
	n.otursun = otur
	n.add_child(n.ayakta)
	n.add_child(o)
	n._goster(otur)
	if boya.a > 0.0:
		n.duz_boya(boya)
	return n


## Ortak post boyası yerine kendi tekiri, tek renkle çarpılmış: iki gövde aynı tonda
func duz_boya(renk: Color) -> void:
	for mi: MeshInstance3D in [oturan, ayakta.ag]:
		var m := StandardMaterial3D.new()
		m.albedo_texture = (mi.material_override as ShaderMaterial).get_shader_parameter("doku")
		m.albedo_color = renk
		m.roughness = 0.95
		m.metallic_specular = 0.15
		mi.material_override = m


func _goster(ot: bool) -> void:
	oturan.visible = ot
	ayakta.visible = not ot
	ayakta.ag.visible = not ot      # pişirici (Crowd._bake) ağın kendi görünürlüğüne bakar


func oturuyor() -> bool:
	return oturan.visible


## Oturuyor ya da henüz doğruluyor: yürümeye başlamasın
func kalkiyor() -> bool:
	return oturan.visible or ayakta._o > 0.25


## Yüzünü bir noktaya çevirir (dort_ayak.gd: bakis)
func bakis(nokta: Vector3, en := 1.1) -> bool:
	return ayakta.bakis(nokta, en)


func ayak_z() -> Vector2:
	return ayakta.ayak_z()


func _process(_delta: float) -> void:
	ayakta.otur = 1.0 if otursun else 0.0
	if otursun:
		if not oturan.visible and ayakta.oturdu():
			_goster(true)
	elif oturan.visible:
		ayakta.kalkmaya_basla()
		_goster(false)
