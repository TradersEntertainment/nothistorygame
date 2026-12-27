extends Node
## YERİNE KOY: iki elde taşınan eşya yerine ELLERLE gider (namluya sürme, ocağa atma, sofraya koyma): uzaksa oyuncu bir iki adım yaklaşır,
##   avuçlar eşyayla uzanır, istenirse içeri iter, sonra geri çekilir. Eşyanın elden kopup tek başına uçması yok.
## Kurulum: var k := YerineKoy.gotur(oyuncu, esya, dunya, hedef, {ayar}); await k.bitti      (hedef: dünya noktası ya da her karede sorulan Callable)
##   Eller Player.iki_kolla / avuclarla / hold_both ile eşyayı tutuyor olmalı; tutmuyorsa eşya yine gider. Eşya "dunya"nın çocuğu olur.
## Ayarlar: AYAR tablosu.

signal koydu      # eşya yerine vardı (itmeden önce)
signal bitti

const SagTut := preload("res://scripts/player/sag_tut.gd")
const AYAR := {
	"sn": 0.0,                        # eldeki yerinden varışa (0: yolun uzunluğundan)
	"hiz": 1.6, "sn_ara": Vector2(0.4, 0.9),
	"erim": 0.86,                     # iki omzun ortasından eşyaya en çok (m)
	"yakin": 0.38,                    # varışa en çok bu kadar sokulur: gözden yatay uzaklık (m)
	"adim": 2.0, "adim_sn": 1.6,      # kol yetişene dek yaklaşma (m/sn, en çok sn); adim 0: yerinde durur
	"bak": true,                      # hedef kadraj dışındaysa göz ona döner
	"egil": 0.8, "goz_ust": 0.55,     # alçak yere koyarken göz en çok bu kadar iner (m; 0: eğilmez) ve varışın bu kadar üstünde durur
	"don": null,                      # varıştaki dönüş (Quaternion, dünya); yoksa eldeki
	"it": null, "it_sn": 0.4, "it_olcek": 1.0, "el_it": 0.16,      # varıştan sonra itileceği nokta; avuçlar bu kadar yol iter, sonra çekilir
	"olcek": 1.0,                     # varıştaki ölçek (eldekinin katı)
	"sil": false,                     # iş bitince eşya silinir
}

var p: Player
var esya: Node3D
var hedef: Variant
var a := {}
var _x0 := Transform3D.IDENTITY      # başlarken kameranın yerelindeki yeri
var _olc := Vector3.ONE
var _t := 0.0
var _sn := 0.5
var _itiyor := false
var _p0 := Vector3.ZERO
var _oldu := false
var _egildi := false


static func gotur(oyuncu: Player, it: Node3D, dunya: Node, p_hedef: Variant, ayar := {}) -> Node:
	var n: Node = (load("res://scripts/player/yerine_koy.gd") as GDScript).new()
	n.name = "YerineKoy"
	n.p = oyuncu
	n.esya = it
	n.hedef = p_hedef
	n.a = AYAR.merged(ayar, true)
	var g := it.global_transform
	if it.get_parent() != dunya:
		if it.get_parent() != null:
			it.get_parent().remove_child(it)
		dunya.add_child(it)
		it.global_transform = g
	if it.has_meta("carry"):
		it.remove_meta("carry")
	it.add_child(n)
	n._basla(g)
	return n


func _init() -> void:
	process_priority = 40      # eller (AvucIsi 50) eşyanın bu karedeki yerini görür


func _basla(g: Transform3D) -> void:
	_x0 = p.camera.global_transform.affine_inverse() * g
	_olc = g.basis.get_scale()
	var r: Vector2 = a["sn_ara"]
	_sn = float(a["sn"]) if float(a["sn"]) > 0.0 else clampf(g.origin.distance_to(_nokta()) / float(a["hiz"]), r.x, r.y)
	p.hiz_ver("yerine_koy", 0.05)
	if p._instant():
		_sn = 0.02
		a["adim"] = 0.0
		a["erim"] = 99.0
		a["it_sn"] = 0.02
		return
	# Alçak yer: omuz, kolun yeteceği yüksekliğe iner
	var goz := _nokta().y - p.global_position.y + float(a["goz_ust"])
	if float(a["egil"]) > 0.0 and goz < p.eye_height - 0.05 and not p.seated:
		_egildi = true
		p.create_tween().tween_property(p, "eye_height", maxf(goz, p.eye_rest - float(a["egil"])), maxf(_sn * 0.85, 0.45)).set_trans(Tween.TRANS_SINE)


func _nokta() -> Vector3:
	return hedef.call() if hedef is Callable else hedef


func _tutuyor() -> bool:
	return p._both_r != Vector3.INF and p._both_target != null and p._both_target.get_ref() == esya


func _birak() -> void:
	if is_instance_valid(p) and _tutuyor():
		p.release_both()


func _dogrul() -> void:
	if _egildi and is_instance_valid(p) and p.is_inside_tree():
		p.create_tween().tween_property(p, "eye_height", p.eye_rest, 0.4).set_trans(Tween.TRANS_SINE)
	_egildi = false


func _exit_tree() -> void:
	if is_instance_valid(p):
		p.hiz_al("yerine_koy")
		_dogrul()
		if not _oldu:
			_birak()


func _process(delta: float) -> void:
	if _oldu or not is_instance_valid(p) or p.camera == null:
		return
	_t += delta
	if _itiyor:
		_it()
		return
	var h := _nokta()
	_yaklas(h, delta)
	var s := smoothstep(0.0, 1.0, minf(_t / _sn, 1.0))
	var x := p.camera.global_transform * _x0
	var yer := x.origin.lerp(h, s)
	if _tutuyor():      # kol yetişmiyorsa eşya elin ucunda bekler, ayak yaklaşınca varır
		var om := _omuz()
		yer = om + (yer - om).limit_length(float(a["erim"]))
	var q := x.basis.orthonormalized().get_rotation_quaternion()
	if a["don"] != null:
		q = q.slerp(a["don"], s)
	esya.global_transform = Transform3D(Basis(q) * Basis.from_scale(_olc * lerpf(1.0, float(a["olcek"]), s)), yer)
	if s >= 1.0 and (yer.distance_to(h) < 0.03 or _t > _sn + float(a["adim_sn"])):
		_vardi(yer)


## İki omzun ortası (kollar kameraya bağlı: aşağı bakınca omuz geri kayar)
func _omuz() -> Vector3:
	return p.camera.global_transform * Vector3(0, -0.45, 0.12)


## Hedef elin eriminden uzaksa ayak yaklaşır, kadraj dışındaysa göz döner
func _yaklas(h: Vector3, delta: float) -> void:
	var d := h - p.camera.global_position
	var yatay := Vector3(d.x, 0, d.z)
	var kalan := yatay.length() - float(a["yakin"])
	if float(a["adim"]) > 0.0 and kalan > 0.02 and _omuz().distance_to(h) > float(a["erim"]) - 0.02 and _t < _sn + float(a["adim_sn"]):
		var c := p.move_and_collide(yatay.normalized() * minf(kalan, float(a["adim"]) * smoothstep(0.0, 0.18, _t) * delta))
		if c != null:      # yere değen gövde: kalan yol yüzey boyunca (kaymazsa yerinde çakılıyordu)
			p.move_and_collide(c.get_remainder().slide(c.get_normal()) + c.get_normal() * 0.002)
	if not bool(a["bak"]) or yatay.length() < 0.15:
		return
	var dy := angle_difference(p.rotation.y, atan2(-d.x, -d.z))
	if absf(dy) > 0.12:
		p.rotation.y += clampf(dy * 6.0, -4.0, 4.0) * delta
	var dx := atan2(d.y - 0.12, yatay.length()) - p.camera.rotation.x
	if absf(dx) > 0.5:      # başını sonuna dek eğmez: eşya kadrajın alt yarısında kalır, omuz geri kaymaz
		p.camera.rotation.x += clampf(dx * 4.0, -2.5, 2.5) * delta


func _vardi(yer: Vector3) -> void:
	koydu.emit()
	if a["it"] == null:
		_son(_nokta())
		return
	_itiyor = true
	_t = 0.0
	_p0 = yer
	if not _tutuyor():
		return
	# Avuçlar yükün arkasına geçer, iter
	var dis := (yer - (a["it"] as Vector3)).normalized()
	var yan := dis.cross(Vector3.UP).normalized()
	if yan.dot(p.camera.global_basis.x) < 0.0:
		yan = -yan
	var kb := SagTut.kutu(esya)
	var yerel := (esya.global_basis.orthonormalized().inverse() * dis).abs()
	var r := (kb.size * 0.5 * _olc).dot(yerel)
	var c := esya.global_transform * kb.get_center() + dis * (r + 0.03)
	var ay := minf(0.05, (kb.size * _olc)[kb.get_shortest_axis_index()] * 0.4 + 0.01)
	p.dayan(esya.to_local(c - yan * ay), esya.to_local(c + yan * ay), esya)


func _it() -> void:
	var k := minf(_t / float(a["it_sn"]), 1.0)
	var u := k * k * (3.0 - 2.0 * k)
	var yer := _p0.lerp(a["it"], u)
	esya.global_position = yer
	if float(a["it_olcek"]) != 1.0:
		esya.global_basis = esya.global_basis.orthonormalized() * Basis.from_scale(_olc * float(a["olcek"]) * lerpf(1.0, float(a["it_olcek"]), u))
	if yer.distance_to(_p0) > float(a["el_it"]):
		_birak()
	if k >= 1.0:
		_son(a["it"])


func _son(yer: Vector3) -> void:
	_oldu = true
	_birak()
	_dogrul()
	p.hiz_al("yerine_koy")
	esya.global_position = yer
	if bool(a["sil"]):
		esya.visible = false
		esya.queue_free()
	else:
		queue_free()
	bitti.emit()
