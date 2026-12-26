extends Node
## AÇILIR ZİNCİR: liman ağzını kapatan kütüklü zincir. Açılınca baklalar gürültüyle suya iner, kapanınca kalkar, gerilir, su döker.
## Kurulum:  var z := AcilirZincir.kur(host, a, b)            # a, b: iki ucun su yüzündeki yeri (host yereli); zinciri kendi örer
##           z.ac() · z.kapat() · await z.gerildi              # sessizce: z.acik = true / false
## Ayarlar:  AYAR tablosu. "govde": hazır örülmüş zincir düğümü (yenisi örülmez) · "yerler": onun kütüklerinin dünya yerleri

const DON := preload("res://scripts/level/donanma.gd")
const AYAR := {
	"inis": 3.6,           # açılınca kaç metre batar
	"hiz": 2.5,            # m/sn
	"adim": 6.0,           # kütük arası (m)
	"gergin": 0.75,        # gerilince sudan ne kadar çıkar (m)
	"gerilme_sn": 1.7,     # kapanmaya başladıktan kaç saniye sonra gerilir
	"sira_sn": 0.2,        # sıçrama kütükten kütüğe bu arayla ilerler
	"su": 1.7,             # sıçrayan suyun boyu (m)
	"damla": 70,           # kütük başına süzülen damla
	"ses_bakla": "kick_metal", "ses_su": "splash", "ses_gicirti": "wood_creak", "ses_db": -7.0,
}

signal gerildi

var acik := false
var govde: Node3D
var yerler: Array = []       # kütüklerin su yüzündeki dünya yerleri
var _a := {}
var _y0 := 0.0
var _gergin := 0.0


static func kur(host: Node3D, a: Vector3, b: Vector3, ayar := {}) -> Node:
	var z: Node = load("res://scripts/level/acilir_zincir.gd").new()
	z.name = "AcilirZincir"
	z._a = AYAR.merged(ayar, true)
	host.add_child(z)
	z.govde = ayar.get("govde")
	z.yerler = ayar.get("yerler", [])
	var n := maxi(1, int(a.distance_to(b) / float(z._a["adim"])))
	if z.govde == null:
		z.govde = DON.zincir_hatti(host, a, b, n, func(_k: int) -> bool: return true)
	if z.yerler.is_empty():
		for k in n:
			z.yerler.append(host.to_global(a.lerp(b, (k + 0.5) / n)))
	z._y0 = z.govde.position.y
	return z


func ac() -> void:
	acik = true
	_yuru()


func kapat() -> void:
	acik = false
	_yuru()
	await get_tree().create_timer(0.05 if Stage.fast() else float(_a["gerilme_sn"]), false).timeout
	if is_inside_tree() and not acik:
		_geril()
		gerildi.emit()


func _process(delta: float) -> void:
	if is_instance_valid(govde):
		govde.position.y = move_toward(govde.position.y, _y0 + _gergin - (float(_a["inis"]) if acik else 0.0), delta * float(_a["hiz"]))


## Baklalar babadan boşanır ya da toplanır: her kütüğün yerinde demir sesi, kalkan su ve halka
func _yuru() -> void:
	var db := float(_a["ses_db"])
	Audio.sfx(_a["ses_gicirti"], db + 3.0, 0.55)
	for i in yerler.size():
		var p: Vector3 = yerler[i]
		Audio.sfx(_a["ses_bakla"], db, randf_range(0.42, 0.6))
		if i % 2 == 0:
			Audio.sfx(_a["ses_su"], db - 2.0, randf_range(0.7, 0.9))
		DON.su_sutunu(get_parent(), p, float(_a["su"]))
		Vfx.water_ring(get_parent(), p, 0.02, 0.8, 5.0, 2.4, 0.7)
		await get_tree().create_timer(0.02 if Stage.fast() else float(_a["sira_sn"]), false).timeout
		if not is_inside_tree():
			return


## Gerilen zincir bir an sudan çıkar, kütüklerin boyunca su süzülür
func _geril() -> void:
	var db := float(_a["ses_db"])
	Audio.sfx(_a["ses_bakla"], db + 6.0, 0.4)
	Audio.sfx(_a["ses_gicirti"], db + 5.0, 0.7)
	var tw := create_tween()
	tw.tween_property(self, "_gergin", float(_a["gergin"]), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.5)
	tw.tween_property(self, "_gergin", 0.0, 1.1).set_trans(Tween.TRANS_SINE)
	var boyu := Vector3(0, 0, 1)
	if yerler.size() > 1:
		boyu = ((yerler[1] as Vector3) - (yerler[0] as Vector3)).normalized()
	for p: Vector3 in yerler:
		var d := Vfx._drop_particles(get_parent(), int(_a["damla"]), 0.045)
		d.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		d.emission_box_extents = Vector3(0.3, 0.12, float(_a["adim"]) * 0.42)
		d.global_transform = Transform3D(Basis.looking_at(boyu, Vector3.UP), p + Vector3(0, 0.55, 0))
		d.direction = Vector3.DOWN
		d.spread = 14.0
		d.gravity = Vector3(0, -9.8, 0)
		d.initial_velocity_min = 0.1
		d.initial_velocity_max = 0.7
		d.lifetime = 0.42
		d.emitting = true
		var son := d.create_tween()
		son.tween_interval(1.5)
		son.tween_callback(d.set_emitting.bind(false))
		son.tween_interval(0.7)
		son.tween_callback(d.queue_free)
		Vfx.water_ring(get_parent(), p, 0.02, 0.6, 3.6, 1.8, 0.6)
