extends Node3D
## Oyuncu iki elle ipe tutunup iner ya da tırmanır: eller ipi sırayla bırakıp kavrar; kavrayan yumruk ipin aynı yerinde kalır, gövde kayar.
## Kurmak: const IpElleri := preload("res://scripts/player/ip_elleri.gd")
##         var el := IpElleri.kur(player, ipin_ustu, ipin_alti)      # dünya noktaları; gövdeyi bölüm indirir, eller kendiliğinden yürür
##         el.birak()                                                 # ip koptu ya da oyuncu bıraktı
## Ayarlar (isteğe bağlı): adim (bir elin iki kavrayışı arası, m) · ekran_y (yumrukların bakışa göre yüksekliği, m)

const TUT := 0.7            # adımın bu payında el ipte, kalanında yeni yerine gider
const YANA := 0.055         # giden el ipten bu kadar açılır (m)

var adim := 0.5
var ekran_y := -0.13
var kalin := 0.017           # ipin yarıçapı (m)

var _p: Player
var _alt := Vector3.ZERO
var _u := Vector3.UP


static func kur(oyuncu: Player, ust: Vector3, alt: Vector3) -> Node3D:
	var n: Node3D = new()
	n.name = "IpElleri"
	n.top_level = true
	oyuncu.get_parent().add_child(n)
	n.global_transform = Transform3D.IDENTITY
	n._p = oyuncu
	n._alt = alt
	n._u = (ust - alt).normalized()
	return n


func birak() -> void:
	set_process(false)
	if is_instance_valid(_p):
		_p.release_both()
	queue_free()


func _process(_d: float) -> void:
	if not is_instance_valid(_p) or not is_instance_valid(_p.camera):
		queue_free()
		return
	var c := _p.camera
	var yol := (c.global_position - _alt).dot(_u)
	# Bakış yukarı ya da aşağı dönse de yumruklar ekranda aynı yükseklikte kalır
	var yakin := c.to_local(_alt + _u * yol)
	var yon := c.global_basis.inverse() * _u
	var kay := clampf((ekran_y - yakin.y) / yon.y, -0.42, 0.66) if yon.y > 0.2 else 0.66
	var sag := c.global_basis.x
	var el: Array[Vector3] = []
	for k in 2:
		var f := fposmod(-yol / adim + 0.5 * k, 1.0)
		var pay := adim * TUT * 0.5
		var ote := 0.0
		var ac := 0.0
		if f < TUT:
			ote = lerpf(-pay, pay, f / TUT)
		else:
			var g := (f - TUT) / (1.0 - TUT)
			ote = lerpf(pay, -pay, smoothstep(0.0, 1.0, g))
			ac = sin(g * PI) * YANA
		el.append(_alt + _u * (yol + kay + ote) + sag * ac * (-1.0 if k == 0 else 1.0))
	_p.hold_both(el[0], el[1], self, _u, _u, kalin)
