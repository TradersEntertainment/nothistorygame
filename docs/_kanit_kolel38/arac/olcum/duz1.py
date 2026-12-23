import re
R='/home/user/nothistorygame/scripts/'
def ed(f,pairs):
    s=open(R+f).read()
    for a,b in pairs:
        assert s.count(a)==1,(f,s.count(a),a[:90]); s=s.replace(a,b)
    open(R+f,'w').write(s)

ed('level/stage.gd',[
('''## tut (G38, modelin eli): {"eksen": tutulan çubuğun yönü, "eksenler": nokta başına yön, "r": yarıçap, "normal": elden çubuğa yön,
## "top": true (iki avuç arasında küre)}; hepsi çerçevenin yerelinde. Verilmezse iki yakın nokta aynı çubuğun üstünde sayılır.
''','''## tut (G38, modelin eli; yönler ve kaydırma çerçevenin yerelinde, yarıçap metre): "eksen" tutulan çubuğun yönü ("eksenler":
## nokta başına), "r" yarıçapı, "kay" noktadan çubuğun ortasına, "normal" elden çubuğa yön, "it" (çubuğu itiyor: bilek geriye bükük,
## parmaklar üstten sarar), "top" (iki avucun arasında yuvarlak yük). Verilmezse iki yakın nokta aynı çubuğun üstünde sayılır.
'''),
('''## Tutulan noktalar modelin eline de verilir (Rig.temas → GDeri._temas_el)
''','''const TEMAS_R := 0.022      # verilmeyen yarıçap: ip, ince sap (m)

## Tutulan noktalar modelin eline de verilir (Rig.temas → GDeri._temas_el)
'''),
('''			r = nr.length() * 0.5
			p += nr * 0.5
''','''			r = (w[0] as Vector3).distance_to(w[1]) * 0.5
			p += nr * 0.5
'''),
('''		rg.temas[0 if pr[0] == rg.arm_l else 1] = [frame, p, ek, r, nr, kare]
''','''		rg.temas[0 if pr[0] == rg.arm_l else 1] = [frame, p + (tut.get("kay", Vector3.ZERO) as Vector3), ek, r, nr, kare, bool(tut.get("it", false))]
'''),
('''[Vector3(sx - 0.2, 0.02, 0.05), Vector3(sx + 0.2, 0.02, 0.05)], -1.0, 0.08, {"r": 0.15, "normal": Vector3.UP})''',
 '''[Vector3(sx - 0.2, 0.02, 0.05), Vector3(sx + 0.2, 0.02, 0.05)], -1.0, 0.08, {"r": 0.15, "normal": Vector3.UP, "kay": Vector3(0, -0.02, -0.05)})'''),
])
ed('npc/rig.gd',[
('''## G38 TEMAS: elin değdiği yer, kol başına (0 sol, 1 sağ): [çerçeve düğümü ya da null, nokta, eksen, yarıçap, normal, kare]. Stage.grip yazar,
## GDeri modelin elini oraya götürür (eskiden yalnız bebeğin kolları gidiyordu; modelin kolu açıları taklit edip noktayı tutmuyordu)
''','''## G38 TEMAS: elin değdiği yer, kol başına (0 sol, 1 sağ): [çerçeve düğümü ya da null, nokta, eksen, yarıçap, normal, kare, itiyor mu].
## Stage.grip yazar, GDeri modelin elini oraya götürür (eskiden yalnız bebeğin kolu gidiyordu; modelin kolu onun açılarını taklit
## ediyor, omzu ve boyu başka olduğundan el tutulan şeyin bir karış yanında kalıyordu)
'''),
])
ed('npc/g_deri.gd',[
('''"BILEKGOZ", "HALATGOVDE", "OMUZDUZ", "DISYEN"]:''','''"BILEKGOZ", "HALATGOVDE", "OMUZDUZ", "DISYEN", "TEMAS", "SANDIKALT"]:'''),
('''					if FX3E_KUCAK and ie.size() > 2:
						pole = ie[2]      # W20 FX-E: kucakta dirsek kutbu hiç okunmuyordu (dirsek klibin düzleminde kalıyordu)
''','''					if FX3E_KUCAK and ie.size() > 2:
						pole = ie[2]      # W20 FX-E: kucakta dirsek kutbu hiç okunmuyordu (dirsek klibin düzleminde kalıyordu)
			if TEMAS and not esya and not tutun:
				var te := _temas_el(z, skel_inv)
				if not te.is_empty():
					esya = true
					hdf = te[0]
					pole = te[1]
					if te.size() > 2:
						g2 = te[2]
					elif not z.get("kv_poz", "") in ["rahat", "sabit"]:
						_rahat(z)
'''),
('''## G38 HALAT (Soldier "haul": 28o''','''## G38 TEMAS (Stage.grip, Stage.grip_hold): iten, çeken, kapı açan, bilek yakalayan, gülle taşıyan. Bebeğin eli noktaya IK ile gidiyor,
## modelin kolu yalnız bebeğin açılarını alıyordu: 2'de kadırgayı itenlerin elleri kirişin 20 cm üstünde havadaydı. Tutulan çubuk
## (Rig.temas) avuca oturur, parmaklar kalınlığına kapanır. İten elde bilek geriye bükük, avuç çubuğun arkasında; çekende avuç üstte.
## Dirsek aşağıda, biraz dışta. Kol yetmiyorsa el noktaya doğru uzanır, kavramaz. GDERI_TEMAS0=1: eskisi
static var TEMAS := not OS.has_environment("GDERI_TEMAS0")
const TEMAS_ERIM := 1.0      # kol boyunun bu katından uzaktaki nokta kavranmaz
const TEMAS_IT := Vector2(0.72, 0.7)      # iten elin parmak yönü: ön kol, yukarı

## [hedef, dirsek kutbu] ya da [hedef, dirsek kutbu, el dönüşü] (iskelet uzayı); tutmuyorsa boş
func _temas_el(z: Dictionary, skel_inv: Transform3D) -> Array:
	var b: Dictionary = z.get("kv_b", {})
	var t: Array = rig.temas[0 if z["yan"] == "l" else 1]
	if b.is_empty() or t.is_empty() or Engine.get_process_frames() - int(t[5]) > 1:
		return []
	var P: Vector3 = t[1]
	var A: Vector3 = t[2]
	var N: Vector3 = t[4]
	if t[0] != null:
		if not is_instance_valid(t[0]) or not (t[0] as Node3D).is_inside_tree():
			return []
		var fx := (t[0] as Node3D).global_transform
		P = fx * P
		A = fx.basis * A
		N = fx.basis * N
	var gx := skel.global_transform
	var olc := gx.basis.get_scale().x
	var kx := kisi.global_basis.orthonormalized()
	var omuz: Vector3 = gx * (z["s"] as Vector3)
	var dis := kx.x * signf((omuz - kisi.global_position).dot(kx.x))
	var pole := skel_inv.basis * (dis * 0.45 - Vector3.UP)
	var r: float = t[3]
	var kol := (float(z["a"]) + float(z["b"])) * olc
	var uz := P.distance_to(omuz)
	if uz - r > kol * TEMAS_ERIM:
		return [skel_inv * (omuz + (P - omuz).normalized() * kol * 0.98), pole]
	var Ps := skel_inv * P
	var fd := (gx.basis * (Ps - _oku_dirsek(z, Ps, pole))).normalized()
	if t[6]:
		fd = (fd * TEMAS_IT.x + Vector3.UP * TEMAS_IT.y).normalized()
		if N == Vector3.ZERO:
			N = kx.z
	if N == Vector3.ZERO:
		N = -Vector3.UP * 0.8 - dis * 0.6
	N = N.normalized()
	if A.length() < 0.001:
		A = (fd - N * fd.dot(N)).cross(N)
		if A.length() < 0.05:
			A = kx.x
	A = A.normalized()
	z["kv_tur"] = "temas"
	var h := _kavra_son(z, b, Ps, (skel_inv.basis * A).normalized(), (skel_inv.basis * fd).normalized(), r / olc, olc,
			(skel_inv.basis * N).normalized(), pole)
	return [h[0], pole, h[1]]


## G38 HALAT (Soldier "haul": 28o'''),
])
ed('level/slipway.gd',[
('Vector3(px + 0.21, ey, ITME_Z + 0.075)]})','Vector3(px + 0.21, ey, ITME_Z + 0.075)],\n\t\t\t\t\t"tut": {"r": ITME_R, "kay": Vector3(0, -0.03, -0.075), "it": true}})'),
('Vector3(px + 0.2, gy, 7.75)]})','Vector3(px + 0.2, gy, 7.75)], "tut": {"it": true}})'),
('d * 1.58 + Vector3(0, 1.0, 0)]})','d * 1.58 + Vector3(0, 1.0, 0)], "tut": {"r": 0.045, "it": true}})'),
('"pts": [Vector3(1.28, 1.12, -0.5)]})','"pts": [Vector3(1.28, 1.12, -0.5)], "tut": {"r": 0.35, "normal": Vector3(-1.0, -0.4, 0.0), "kay": Vector3(-0.33, -0.13, 0.0)}})'),
('		Stage.grip(who, g["frame"], g["pts"])\n','		Stage.grip(who, g["frame"], g["pts"], g.get("tut", {}))\n'),
('	kutuk(gemi, 0.075, 2.7, Vector3(0, ITME_Y, ITME_Z)','	kutuk(gemi, ITME_R, 2.7, Vector3(0, ITME_Y, ITME_Z)'),
])
ed('chapter34o.gd',[('Vector3(0.14, 0.0, 0.58)])','Vector3(0.14, 0.0, 0.58)], -1.0, 0.0,\n\t\t\t{"eksenler": [Vector3.UP, Vector3.BACK], "r": 0.045, "kay": Vector3(-0.14, 0, 0)})')])
ed('combat/cannon_crew.gd',[('Vector3(0.13, 0.0, 0.0)], -1.0, 0.05)','Vector3(0.13, 0.0, 0.0)], -1.0, 0.05, {"top": true})')])
ed('chapter29.gd',[('Vector3(0.15, 1.1, 0.34)])','Vector3(0.15, 1.1, 0.34)], -1.0, 0.0, {"top": true})'),
 ('[hl, hr], -1.0, -0.12)','[hl, hr], -1.0, -0.12, {"r": 0.024})')])
ed('chapter18.gd',[('Vector3(gx + 0.22, 0.98, -1.97)], -1.0, 0.25))','Vector3(gx + 0.22, 0.98, -1.97)], -1.0, 0.25,\n\t\t\t\t\t\t{"r": 0.055, "kay": Vector3(0, 0, 0.02), "it": true}))')])
ed('chapter17.gd',[('[Vector3(0, 0.035, 0.07)], 0.8)','[Vector3(0, 0.035, 0.07)], 0.8, 0.0, {"eksen": Vector3.BACK, "r": 0.032})')])
ed('chapter2.gd',[('Stage.grip_hold(g, hand, GRIP_PTS, hold + 4.0, lean)','Stage.grip_hold(g, hand, GRIP_PTS, hold + 4.0, lean, GRIP_TUT)'),
 ('Stage.grip(guards[gi], hands[gi], GRIP_PTS))','Stage.grip(guards[gi], hands[gi], GRIP_PTS, GRIP_TUT))'),
 ('const GRIP_PTS := [Vector3(0, 0.035, 0.07)]      # oyuncunun görünen bileğinde tutuş noktası (el çerçevesinde)\n',
  'const GRIP_PTS := [Vector3(0, 0.035, 0.07)]      # oyuncunun görünen bileğinde tutuş noktası (el çerçevesinde)\nconst GRIP_TUT := {"eksen": Vector3.BACK, "r": 0.032}      # bilek: el çerçevesinin z ekseninde\n')])
ed('chapter10b.gd',[('Vector3(side * 0.3, 0.06, 0.16)], -1.0, 0.12)','Vector3(side * 0.3, 0.06, 0.16)], -1.0, 0.12, {"r": 0.03})')])
ed('chapter8y.gd',[('Vector3(-0.55, 0.0, -0.1)], -1.0, 0.1)','Vector3(-0.55, 0.0, -0.1)], -1.0, 0.1,\n\t\t\t{"r": 0.1, "normal": Vector3.UP, "kay": Vector3(0, 0, 0.1)})')])
ed('chapter4.gd',[('			Stage.grip(n, null, pts), 0.0, 1.0, t)','			Stage.grip(n, null, pts, {"eksen": Vector3.RIGHT, "r": 0.02, "kay": Vector3(0, -0.085, 0)}), 0.0, 1.0, t)')])
