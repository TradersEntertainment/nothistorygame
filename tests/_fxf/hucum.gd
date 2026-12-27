extends Node3D
## W20 FX-F onarım: 26 hücum merdiveni (assault.gd _climber_step) stüdyoda. Asker (Soldier, "climber" imi) önce yaklaşmada
## koşu pozuyla (rig.activity run_a/run_b, fmod(t * 2,6)) v m/sn merdivenin dibine koşar, sonra ClimbAnim'le (set_line,
## follow_frac doğrusal) tırmanır. Ölçü:
##   KOSU: basılı ayağın (GAyak) kilitliyken en çok kayışı (cm), 2 cm'den çok kayan kare, adım sayısı, bacak kaynağı (_wa)
##   TIRMAN: bebeğin avucu basamağı tutarken (eksene 7 cm'den yakın) modelin avucunun (GDeri.avuc ortası) basamak eksenine
##     uzaklığı (cm): ortalama / en çok / 5 cm'yi aşan kare oranı; CLIMBAUDIT satırı
## png=1: kare/sn 15'te ön34 açıdan kare (xvfb). Merdiven assault.gd'deki gibi (iki dikme, 0,45 m'de bir basamak).
## godot --headless --fixed-fps 60 --path . res://tests/_fxf/hucum.tscn -- cikti=<dizin> [etiket=x] [sapka=helmet,bork,turban]
##   [v=1.1] [kos=3] [hiz=0.17] [tirman=4] [png=0] [kam=arka|on]
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
var _cikti := "user://hucum"
var _etiket := "x"
var _sapkalar: Array = ["helmet", "bork"]
var _v := 1.1
var _kos := 3.0
var _hiz := 0.17
var _tirman := 4.0
var _png := false
var _kam := "arka"      # arka: arkadan 3/4 (koşu ve tırmanma); on: koşu yandan, tırmanma merdivenin öbür yanından önden 3/4 (eller basamakta)


const TabanOlc := preload("res://tests/_fxf/taban_olc.gd")


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"cikti": _cikti = kv[1]
			"etiket": _etiket = kv[1]
			"sapka": _sapkalar = Array(kv[1].split(","))
			"v": _v = float(kv[1])
			"kos": _kos = float(kv[1])
			"hiz": _hiz = float(kv[1])
			"tirman": _tirman = float(kv[1])
			"png": _png = kv[1] == "1"
			"kam": _kam = kv[1]
	DirAccess.make_dir_recursive_absolute(_cikti)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	var sira := 0
	for sp in _sapkalar:
		await _olc(str(sp), sira, kam)
		sira += 1
	print("HUCUM BITTI climbaudit_satir=%d" % int(CLIMB.audit_lines))
	get_tree().quit(0)


func _kare(kam: Camera3D, ad: String, k: int) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s_%s_%03d.png" % [_cikti, _etiket, ad, k])


func _olc(sp: String, sira: int, kam: Camera3D) -> void:
	var x := sira * 8.0
	var base := Vector3(x, 0.0, 18.35)
	var top := Vector3(x, 7.7, 16.25)
	var lad := Node3D.new()
	add_child(lad)
	var yv := (top - base).normalized()
	lad.transform = Transform3D(Basis(Vector3.RIGHT, yv, Vector3.RIGHT.cross(yv)), base)
	var ll := base.distance_to(top)
	for sx: float in [-0.34, 0.34]:
		Props.cyl(lad, 0.075, ll, Vector3(sx, ll * 0.5, 0), Color("8a6440"), Vector3.ZERO, 6)
	for k in int(ll / 0.45):
		Props.box(lad, Vector3(0.7, 0.07, 0.07), Vector3(0, 0.3 + k * 0.45, 0), Color("8a6440"))
	var s := Soldier.new(Color("3e4c68"), "stand", sp)
	s.set_meta("no_talk", true)
	s.set_meta("climber", true)
	add_child(s)
	s.rotation.y = PI
	var b2 := base + Vector3(0, 0, 0.22)
	var t2 := top + Vector3(0, 0, 0.3)
	var from := b2 + Vector3(0.8, 0, _kos * _v)
	s.position = from
	for i in 40:
		await get_tree().process_frame
	var g = s.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("HUCUM %s model yok" % sp)
		return
	var ad := str(g.get("ad"))
	var sk: Skeleton3D = g.skel
	var ayak_k := [-1, -1]
	var parmak_k := [-1, -1]
	for z: Dictionary in g._zincir:
		if z["tur"] == "bacak":
			var si := 0 if z["yan"] == "l" else 1
			ayak_k[si] = int(z["kem"][2])
			var cc := sk.get_bone_children(ayak_k[si])
			parmak_k[si] = int(cc[0]) if cc.size() > 0 else ayak_k[si]
	var f := FileAccess.open("%s/%s_%s.csv" % [_cikti, _etiket, ad], FileAccess.WRITE)
	f.store_line("t,faz,act,anim,wa,v,A0x,A0z,A1x,A1z,bas0,bas1,elL_cm,elR_cm,tutL,tutR,T0,T1")
	var dt := 1.0 / 60.0
	var t := 0.0
	var png_t := 1.0
	var png_k := 0
	var kay := [0.0, 0.0]
	var kay_en := [0.0, 0.0]
	var kayan := 0
	var adim := 0
	var onceki_bas := [true, true]
	var son_ayak: Array = [Vector3.INF, Vector3.INF]
	var son_parmak: Array = [Vector3.INF, Vector3.INF]
	var wa_min := 9.0
	var to = TabanOlc.new()      # oyundaki AYAKKAYMA'nın taban ölçüsü (bebek bacaklarında da: modelin çizilen pozu)
	var el_top := 0.0
	var el_say := 0
	var el_en := 0.0
	var el_5 := 0
	var tirman_t := 0.0
	var ca: Node = null
	# KAVRAMAAUDIT'in ölçüsü (GDeri.kavrama_olc) tırmanmanın her karesinde, ilk kavramadan başlayarak: basamağı kavrayan
	# (kv_tur basamak, kavrama bu karede yazılmış) elde avuç > 1,5 cm ya da parmak ucu > 1 cm olan kare (oyun saniyede bir
	# kare örnekler; burada hepsi)
	var kv_say := 0
	var kv_kotu := 0
	var kv_av_en := 0.0
	var kv_uc_en := 0.0
	var kv_ilk_t := -1.0
	var kv_kotu_t := -1.0
	# yaklaşma: from -> b2 doğrusal (assault: a += delta * 0,45; burada sabit v), sonra tırmanma
	var yol := from.distance_to(b2)
	while true:
		var faz := "kos"
		if t * _v < yol:
			s.position = from.lerp(b2, t * _v / yol)
			s.rig.activity = "run_a" if fmod(t * 2.6, 1.0) < 0.5 else "run_b"
		else:
			faz = "tirman"
			tirman_t += dt * _hiz
			var rung := tirman_t * b2.distance_to(t2) / 0.45
			var ph := fmod(rung, 1.0)
			s.position = b2.lerp(t2, (floor(rung) + smoothstep(0.1, 0.85, ph)) * 0.45 / b2.distance_to(t2))
			if ca == null:
				ca = CLIMB.attach(s, null, 0.0, "hucum")
				ca.set_line(Vector3.ZERO, Vector3(0, ll, 0), Vector3(0, 0, 1), 0.3, 0.45, 0.68, lad)
				ca.blend_from(s.global_position, 0.4)
			ca.follow_frac(rung * 0.45 / b2.distance_to(t2), true)
			if t > yol / _v + _tirman:
				break
		var gp := s.global_position
		kam.global_position = gp + Vector3(2.2, 1.6, 2.6) if faz == "kos" else gp + Vector3(1.6, 1.4, 2.4)
		if _kam == "on":
			kam.global_position = gp + Vector3(2.6, 0.9, 0.4) if faz == "kos" else gp + Vector3(1.3, 1.5, -1.9)
		kam.look_at(gp + Vector3(0, 0.9 if faz == "kos" else 1.2, 0))
		await get_tree().process_frame
		if _png:
			await RenderingServer.frame_post_draw      # çizilen kare ölçülür (çizimde aktarım frame_pre_draw'da)
		t += dt
		var gx := sk.global_transform
		var ayak := []
		var parmak := []
		for i in 2:
			ayak.append(gx * sk.get_bone_global_pose(ayak_k[i]).origin)
			parmak.append(gx * sk.get_bone_global_pose(parmak_k[i]).origin)
		var ga = g._ga
		var bs := [false, false]
		if ga != null:
			bs = [bool(ga.bas[0]), bool(ga.bas[1])]
		to.kare(s, g._ga, dt, faz == "kos" and t > 0.4)
		var elcm := [-1.0, -1.0]
		var tut := [0, 0]
		if faz == "kos":
			if t > 0.4:
				wa_min = minf(wa_min, float(g._wa))
				for i in 2:
					if bs[i] and not onceki_bas[i]:
						adim += 1
					if bs[i] and son_ayak[i] != Vector3.INF:
						var d := minf(Vector2((ayak[i] as Vector3).x - (son_ayak[i] as Vector3).x, (ayak[i] as Vector3).z - (son_ayak[i] as Vector3).z).length(),
							Vector2((parmak[i] as Vector3).x - (son_parmak[i] as Vector3).x, (parmak[i] as Vector3).z - (son_parmak[i] as Vector3).z).length())
						kay[i] = float(kay[i]) + d
						if d > 0.02 / 4.0:
							kayan += 1
					else:
						kay[i] = 0.0
					kay_en[i] = maxf(float(kay_en[i]), float(kay[i]))
					son_ayak[i] = ayak[i] if bs[i] else Vector3.INF
					son_parmak[i] = parmak[i]
					onceki_bas[i] = bs[i]
		if faz == "tirman" and int(g._seyrek) == 1:
			for z: Dictionary in g._zincir:
				if z["tur"] != "kol" or str(z.get("kv_tur", "")) != "basamak" or not z.has("kv_P") or int(z.get("kv_t", -9)) != int(g._son_kare):
					continue
				var o: Array = g.kavrama_olc(z, z.get("kv_gx", sk.global_transform))
				kv_say += 1
				if kv_ilk_t < 0.0:
					kv_ilk_t = t - yol / _v
				kv_av_en = maxf(kv_av_en, float(o[0]))
				kv_uc_en = maxf(kv_uc_en, float(o[1]))
				if float(o[0]) > 0.015 or float(o[1]) > 0.01:
					kv_kotu += 1
					if kv_kotu_t < 0.0:
						kv_kotu_t = t - yol / _v
		if faz != "kos" and ca != null and t > yol / _v + 0.6:
			# bebeğin avucu basamakta mı; modelin avucu basamak eksenine ne kadar
			var o: Vector3 = ca.get("_o")
			var u: Vector3 = ca.get("_u")
			var r: Vector3 = ca.get("_r")
			var yi := 0
			for el: Node3D in [s.rig.elbow_l, s.rig.elbow_r]:
				var yan := "l" if yi == 0 else "r"
				if el != null and el.has_meta("hand"):
					var pw: Vector3 = el.global_transform * (el.get_meta("hand") as Vector3)
					var c := o + u * (0.3 + roundf(((pw - o).dot(u) - 0.3) / 0.45) * 0.45)
					var P := c + r * (pw - c).dot(r)
					if pw.distance_to(P) < 0.07:
						tut[yi] = 1
						var av: Array = g.avuc(yan)
						var m: Vector3 = ((av[0] as Vector3) + (av[1] as Vector3)) * 0.5
						var cm := m.distance_to(c + r * (m - c).dot(r))
						# eksene uzaklıktan basamağın yarı kalınlığı ve avucun yarı kalınlığı (~2 cm) düşülmez: ham
						elcm[yi] = cm * 100.0
						el_top += cm
						el_say += 1
						el_en = maxf(el_en, cm)
						if cm > 0.07:
							el_5 += 1
				yi += 1
		if _png:
			png_t += dt
			if png_t >= 1.0 / 15.0 - 0.0001:
				png_t = 0.0
				_kare(kam, ad, png_k)
				png_k += 1
		f.store_line("%.3f,%s,%s,%s,%.2f,%.2f,%.3f,%.3f,%.3f,%.3f,%d,%d,%.1f,%.1f,%d,%d,%.2f,%.2f" % [t, faz, s.rig.activity, g._anim,
			float(g._wa), float(s.rig.speed), ayak[0].x, ayak[0].z, ayak[1].x, ayak[1].z, 1 if bs[0] else 0, 1 if bs[1] else 0,
			elcm[0], elcm[1], tut[0], tut[1], float(to.son[0]) * 100.0, float(to.son[1]) * 100.0])
	f.close()
	print("HUCUM %s KOSU basili_kayis_cm 0=%.1f 1=%.1f kayan_kare=%d adim=%d wa_min=%.2f taban_kayis_cm 0=%.1f 1=%.1f kayma_sn=%.2f | TIRMAN el_basamak_cm ort=%.1f en=%.1f gt7=%d/%d" % [
		ad, float(kay_en[0]) * 100.0, float(kay_en[1]) * 100.0, kayan, adim, wa_min,
		float(to.kayis_en[0]) * 100.0, float(to.kayis_en[1]) * 100.0, float(to.sure_en),
		el_top / maxf(el_say, 1) * 100.0, el_en * 100.0, el_5, el_say])
	print("HUCUM %s KAVRAMA basamak_kare=%d kotu=%d avuc_en_cm=%.1f uc_en_cm=%.1f ilk_kavrama_sn=%.2f ilk_kotu_sn=%.2f" % [ad, kv_say,
		kv_kotu, kv_av_en * 100.0, kv_uc_en * 100.0, kv_ilk_t, kv_kotu_t])
	if ca != null:
		ca.release(true, "")
	s.queue_free()
	await get_tree().process_frame
