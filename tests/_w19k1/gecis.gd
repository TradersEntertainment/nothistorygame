extends Node3D
## W19-K1 stüdyo: katman 1<->2 geçişi, yürürken konuşan ve kıpırdanma ölçüsü (sabit kare adımı: --fixed-fps 15 ya da 30).
## Kişiler rollerine göre yan yana; her karede her kişinin göğse (iki omuz kemiğinin ortası) göre el/dirsek konumu (kişinin
## kendi uzayı, m), ayak bileği dünya konumu, katman ağırlığı, bebek kol açıları ve elde eşya-baş uzaklığı CSV'ye yazılır.
## Çözümleme: tools/w19k1/gecis_olc.py <csv>.
##   godot --path . --fixed-fps 15 res://tests/_w19k1/gecis.tscn -- csv=<yol> senaryo=konus|yuru|kipir|salinim [kim=..]
##   [kareler=<dizin>] (kareler verilirse kişi başına on34 karesi yazılır; odak_y=<m> kamera odağının yerden yüksekliği,
##   varsayılan 1,1 göğüs, 0,35 ayaklar) [jest=0: satırda jest yok, yalnız katman geçişi]
## Senaryolar (kare = 1/fps sn; zamanlar sn):
##   konus   : 2,0-5,0 satır | 9,0-11,5 satır, 0,35 sn boşluk, 11,85-14,0 satır | 17,0 stamp | 20,0 wave | 24,0 son
##             buro_riza'ya satır başından 0,4 sn önce "başını kaşır" kıpırdanması (C5: katman 1'de gizli kıpırdanma)
##   yuru    : 1,0 yürür (1,25 m/sn) | 3,0 konuşur (yürürken) | 6,0 durur (konuşarak) | 8,0 susar | 8,3 yeniden yürür
##             (konuşma -> yürüme; bosluk=<sn> ile satır sonundan bu kadar sonra, 0: 10a N_03 gibi bir sonraki kare) |
##             11,0 durur | 13,0 son. sessiz=1: konuşma yok (aynı duruşların konuşmasız başvurusu)
##   kipir   : eşyalı figüranlar (dio sağ elde fener, sok sol elde asa, shk sağ elde tüy) + eşyasız katman 2 (armed yok,
##             hold yok: "shoulder_load" metasıyla katman 2'de); her birine 1,0 ve 6,0'da zorla "başını kaşır" (tür 0)
##             isteği (bayrak açıkken Rig._fid_sec kişinin izinli türüne çevirir; GDERI_KIPIR0=1 ile tür 0 oynar)
##   salinim : 5 asker (armed metası, katman 2) 24 sn boşta: kol x açısı dizisi (korelasyon)
##   gorun   : 1,0 gizlenir | 2,0 konuşur (gizliyken) | 2,2 (goster=<sn>) görünür | 4,0 son. Seyreltme zorlanmaz (görünmeyen seyrek 0):
##             görünür olduktan sonra iskeletin ilk yazıldığı kare (günlükte W19K1GORUN)
const GD := preload("res://scripts/npc/g_deri.gd")
var _kisi: Array = []
var _rol: Dictionary = {}
var _f: FileAccess
var _kare := 0
var _son := 150
var _fps := 15.0
var _olay: Array = []
var _dir := ""
var _svs: Array = []
var _yuru: Dictionary = {}
var _sn := ""


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	seed(int(_arg("tohum", "7")))
	KumOva.kur(self)
	_fps = float(_arg("fps", "15"))
	_dir = _arg("kareler", "")
	_f = FileAccess.open(_arg("csv", "user://w19k1_gecis.csv"), FileAccess.WRITE)
	_f.store_line("k,t,rol,model,w2,w2k,lock,talk,jr,jl,anim,v,fidl,fidk,ra_x,la_x,hLx,hLy,hLz,hRx,hRy,hRz,eLx,eLy,eLz,eRx,eRy,eRz,sLx,sLy,sLz,sRx,sRy,sRz,fLx,fLy,fLz,fRx,fRy,fRz,esb,elbas,by,lgx")
	var sn := _arg("senaryo", "konus")
	_sn = sn
	var adlar: Array = []
	match sn:
		"konus", "gorun":
			adlar = _arg("kim", "fatih,nihat2,biz_erkek4,asker_yeniceri,buro_riza").split(",")
		"yuru":
			adlar = _arg("kim", "biz_erkek4,nihat2,fatih").split(",")
		"kipir":
			adlar = ["diyojen:dio", "sokrates:sok", "shakespeare:shk", "nihat2:-"]
		"salinim":
			adlar = ["asker_yeniceri", "asker_yeniceri", "asker_yeniceri", "asker_yeniceri", "asker_yeniceri"]
	var x := 0.0
	for a in adlar:
		var pr := String(a).split(":")
		var s := Person.new({"coat": Color("6a5a4a"), "pants": Color("3a3a3a"), "hat": "none"})
		s.set_meta("gderi_model", pr[0])
		s.set_meta("no_chat", true)
		s.set_meta("no_talk", true)
		if sn == "salinim":
			s.set_meta("armed", true)
		s.name = "K%d_%s" % [_kisi.size(), pr[0]]
		add_child(s)
		s.position = Vector3(x, 0, 0)
		_kisi.append(s)
		_rol[s] = pr[1] if pr.size() > 1 else sn
		x += 2.4
	var ana := Camera3D.new()
	add_child(ana)
	ana.position = Vector3(x * 0.5 - 1.2, 1.6, 7.0)
	ana.look_at(Vector3(x * 0.5 - 1.2, 1.0, 0))
	ana.current = true
	if _dir != "":
		DirAccess.make_dir_recursive_absolute(_dir)
		for s: Person in _kisi:
			var sv := SubViewport.new()
			sv.size = Vector2i(360, 400)
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			var kam := Camera3D.new()
			kam.fov = 40.0
			sv.add_child(kam)
			add_child(sv)
			kam.current = true
			_svs.append([s, sv, kam])
	_senaryo(sn)
	print("W19K1 basla senaryo=%s kisi=%d son=%d fps=%.0f" % [sn, _kisi.size(), _son, _fps])


func _k(sn: float) -> int:
	return int(round(sn * _fps))


func _senaryo(sn: String) -> void:
	match sn:
		"konus":
			_olay.append([_k(1.6), _kipir_zorla.bind("buro_riza", 0, 1.4)])
			_olay.append([_k(2.0), _konus.bind(true)])
			_olay.append([_k(5.0), _konus.bind(false)])
			_olay.append([_k(9.0), _konus.bind(true)])
			_olay.append([_k(11.5), _konus.bind(false)])
			_olay.append([_k(11.85), _konus.bind(true)])
			_olay.append([_k(14.0), _konus.bind(false)])
			_olay.append([_k(17.0), _stamp])
			_olay.append([_k(20.0), _emote.bind("wave")])
			_son = _k(24.0)
		"yuru":
			_olay.append([_k(1.0), _yuru_bas.bind(1.25)])
			# sessiz=1: aynı yürüyüş ve duruşlar konuşmasız (konuşarak duruşun başvurusu: aynı boşta klip kesiti)
			if _arg("sessiz") != "1":
				_olay.append([_k(3.0), _konus.bind(true)])
				_olay.append([_k(8.0), _konus.bind(false)])
			_olay.append([_k(6.0), _yuru_bas.bind(0.0)])
			# bosluk=<sn>: satır sonu ile yürüme arası (0: 10a N_03 sonrası gibi, satır biter bitmez yürür)
			_olay.append([_k(8.0 + float(_arg("bosluk", "0.3"))) + (1 if _arg("bosluk", "0.3") == "0" else 0), _yuru_bas.bind(1.25)])
			_olay.append([_k(11.0), _yuru_bas.bind(0.0)])
			_son = _k(13.0)
		"kipir":
			_olay.append([2, _esya_ver])
			for t0 in [1.0, 6.0]:
				_olay.append([_k(t0), _kipir_hepsi.bind(0, 2.0)])
			_son = _k(10.0)
		"salinim":
			_son = _k(24.0)
		"gorun":
			_olay.append([_k(1.0), _gorun.bind(false)])
			_olay.append([_k(2.0), _konus.bind(true)])
			_olay.append([_k(float(_arg("goster", "2.2"))), _gorun.bind(true)])
			_son = _k(4.0)


func _gorun(v: bool) -> void:
	for s: Person in _kisi:
		s.visible = v


func _konus(v: bool) -> void:
	for s: Person in _kisi:
		s.talking = v
		if v and _arg("jest") == "0":
			# Yalnız katman geçişi: bebeğin kolu satır boyunca dinlenme pozunda (adım 4'ün satır başı dinlenmesine benzer)
			var r: Rig = s.rig
			r._gesture_t = 99.0
			r._gesture = Vector4(0.0, r.arm_rest_z, 0.0, -r.arm_rest_z)
			r._gesture_el = Vector2(-0.14, -0.14)
			r._gesture_ek = Vector4.ZERO


func _stamp() -> void:
	for s: Person in _kisi:
		s.stamp()


func _emote(t: String) -> void:
	for s: Person in _kisi:
		s.emote(t)


func _yuru_bas(v: float) -> void:
	for s: Person in _kisi:
		_yuru[s] = v


func _esya_ver() -> void:
	for s: Person in _kisi:
		var id := String(_rol[s])
		if id != "-":
			FigCostume._el_esyasi(id, s)
		else:
			# Eşyasız ama katman 2'de (bebeğin kıpırdanması görünür): omuz yükü metası katman 1'i kapatır
			s.set_meta("shoulder_load", true)


## Kıpırdanmayı zorlar (Rig._fid_sec varsa elin doluluğuna göre seçilir)
func _kipir_zorla(ad: String, tur: int, sure: float) -> void:
	for s: Person in _kisi:
		if String(s.get_meta("gderi_model")) == ad:
			_kipir(s, tur, sure)


func _kipir_hepsi(tur: int, sure: float) -> void:
	for s: Person in _kisi:
		_kipir(s, tur, sure)


func _kipir(s: Person, tur: int, sure: float) -> void:
	var r: Rig = s.rig
	r._hold_check = 0
	r._fid_kind = r._fid_sec(tur) if r.has_method("_fid_sec") and not OS.has_environment("GDERI_KIPIR0") else tur
	r._fid_left = sure
	if r.get("_fid_top") != null:
		r._fid_top = sure
	r._fid_t = 30.0
	print("W19K1 kipir %s tur=%d holding=%s" % [s.name, r._fid_kind, str(r._holding)])


func _process(delta: float) -> void:
	for o in _olay:
		if int(o[0]) == _kare:
			(o[1] as Callable).call()
	for s: Person in _yuru:
		s.position.z += float(_yuru[s]) * delta
	for g in GD._hepsi:
		if is_instance_valid(g):
			if _kare == 1:
				# Boşta klibinin başlangıç evresi koşudan koşuya aynı olsun (önce/sonra karşılaştırması)
				(g.get("_rng") as RandomNumberGenerator).seed = hash(str(g.get("ad")) + str(_kisi.find(g.get("kisi"))))
			if _sn == "gorun":
				if _kare >= _k(2.0) and _kare <= _k(3.0):
					print("W19K1GORUN %s t=%.3f gorunur=%s seyrek=%d w2=%.2f" % [g.get("ad"), float(_kare) / _fps,
						str((g.get("kisi") as Node3D).is_visible_in_tree()), int(g.get("_seyrek")), float(g.get("_w2"))])
				continue
			g.set("_seyrek", 1)
			g.set("_seyrek_t", 0.5)
	for e in _svs:
		var s: Person = e[0]
		var kam: Camera3D = e[2]
		var gb := s.global_basis.orthonormalized()
		var odak := s.global_position + Vector3(0, float(_arg("odak_y", "1.1")), 0)
		kam.global_position = odak + gb.x * 0.9 + Vector3.UP * 0.3 + gb.z * 2.2
		kam.look_at(odak, Vector3.UP)
	_kare += 1
	if _kare > _son:
		_f.close()
		get_tree().quit()
		return
	await RenderingServer.frame_post_draw
	var k := _kare - 1
	for s: Person in _kisi:
		_yaz(k, s)
	if _dir != "":
		for e in _svs:
			var s: Person = e[0]
			var img := (e[1] as SubViewport).get_texture().get_image()
			if img != null and not img.is_empty():
				img.save_jpg(_dir.path_join("%s_%03d.jpg" % [s.name, k]), 0.88)


func _yaz(k: int, s: Person) -> void:
	var g = s.get_node_or_null("GDeri")
	if g == null or g.get("model") == null:
		return
	var sk := g.get("skel") as Skeleton3D
	var r: Rig = s.rig
	var inv := s.global_basis.orthonormalized().inverse()
	var gx := sk.global_transform
	var el := {}
	for z: Dictionary in g.get("_zincir"):
		var kem: Array = z["kem"]
		var y: String = String(z["yan"]).to_upper()
		if z["tur"] == "kol":
			el["s" + y] = inv * (gx * sk.get_bone_global_pose(kem[0]).origin - s.global_position)
			el["e" + y] = inv * (gx * sk.get_bone_global_pose(kem[1]).origin - s.global_position)
			el["h" + y] = inv * (gx * sk.get_bone_global_pose(kem[2]).origin - s.global_position)
		elif z["tur"] == "bacak":
			el["f" + y] = gx * sk.get_bone_global_pose(kem[2]).origin
	if el.size() < 8:
		return
	var c: Vector3 = (el["sL"] + el["sR"]) * 0.5
	# Elde eşya ile baş arası en kısa uzaklık (eşya: bebeğin dirseğindeki görünür ağlar; baş: modelin Head kemiği)
	var esb := -1.0
	var hi := sk.find_bone("Head")
	var bas := gx * sk.get_bone_global_pose(hi).origin if hi >= 0 else Vector3.INF
	for e: Node3D in [r.elbow_l, r.elbow_r]:
		if e == null:
			continue
		for m in e.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.get_parent().name == "Wrist":
				continue
			var d := mi.global_transform * mi.get_aabb().get_center()
			esb = d.distance_to(bas) if esb < 0.0 else minf(esb, d.distance_to(bas))
	var sat := "%d,%.4f,%s,%s,%.3f,%.3f,%d,%d,%.3f,%.3f,%s,%.3f,%.3f,%d,%.4f,%.4f" % [k, float(k) / _fps, str(_rol[s]),
		str(s.get_meta("gderi_model")), float(g.get("_w2")), float(g.get("_w2k")) if g.get("_w2k") != null else float(g.get("_w2")), r.lock, 1 if s.talking else 0, r.jest_agirlik("r"),
		r.jest_agirlik("l"), str(g.get("_anim")), r.speed, r._fid_left, r._fid_kind, r.arm_r.rotation.x, r.arm_l.rotation.x]
	for a in ["hL", "hR", "eL", "eR"]:
		var p: Vector3 = el[a] - c
		sat += ",%.4f,%.4f,%.4f" % [p.x, p.y, p.z]
	for a in ["sL", "sR"]:
		var p: Vector3 = el[a]
		sat += ",%.4f,%.4f,%.4f" % [p.x, p.y, p.z]
	for a in ["fL", "fR"]:
		var p: Vector3 = el[a]
		sat += ",%.4f,%.4f,%.4f" % [p.x, p.y, p.z]
	var elbas := 9.0
	if hi >= 0:
		for y in ["l", "r"]:
			elbas = minf(elbas, g.el_konumu(y).distance_to(bas))
	sat += ",%.4f,%.4f" % [esb, elbas]
	# Bebeğin gövde yüksekliği ve bacak açısı (GDeri bacak IK'sının açılma koşulu: |body y| > 0,01, |bacak x| > 0,12)
	sat += ",%.4f,%.4f" % [r.body.position.y, maxf(absf(r.leg_l.rotation.x), absf(r.leg_r.rotation.x)) if r.leg_l and r.leg_r else 0.0]
	_f.store_line(sat)
