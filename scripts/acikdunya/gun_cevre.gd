extends RefCounted
## AÇIK DÜNYA · GÜNÜN ÇEVRESİ: gun_akisi.gd kurar ve sürer. Meşaleler ve kandiller güneş batarken teker teker yanar, sabah teker teker
## söner (yerdeki ocak gündüz de tüter, ışığı kısılır); pencereler, uzak ateşler, duman, su, sokaktaki kişi sayısı ve herkesin işi saate uyar.
##   topla(n) sahne taranırken · kur(akis) · adim(akis, dt, zorla) çeyrek saniyede bir · mesale_ekle(ışık, alevler) · gece_dugumu_ekle(n)
##   gunduz_dugumu_ekle(n) · kalabalik_ekle(kişiler, {gece, uyur, gunduz}) · pay(saat) kalabalığın payı (0–1)

## Sokağın ve ordugâhın saate göre kalabalığı: sabah işi, öğle molası, ikindi canlılığı, yatsıdan sonra yalnız nöbetçiler
const PAY := [[0.0, 0.16], [4.0, 0.14], [5.0, 0.35], [6.5, 0.8], [9.0, 1.0], [12.0, 0.92], [13.0, 0.78], [15.0, 0.95], [17.5, 1.0], [19.5, 0.72], [21.0, 0.42], [22.5, 0.24], [24.0, 0.16]]
## Gece uyanık kalanın işi (Person.set_activity adları); uyuyanlar çadırına, evine çekilir
const GECE_IS := ["sit_ground", "doze", "sohbet_dinle", "sit_ground", "whittle"]
const TARA := 6                # adım başına bakılan yeni ışık

enum { ISIK, ALEV, TABAN, TUR, K, ESIK_A, ESIK_S, OLCEK }

var mesaleler: Array = []
var _yeni: Array = []          # daha türü bilinmeyen ışıklar
var _alevler: Array = []
var _diller: Array = []        # alevin yanındaki ek dil ve haleler (Flame.tongue / glow)
var _coklu: Array = []         # çoklu ağ kandil alevleri: [düğüm, sayı]
var _fener: Array = []         # ışıyan fener ve kandil gövdeleri: [malzeme, güç]
var _parca: Array = []         # [düğüm, gece mi, eşik, üst düğüm]
var _gm: Array = []            # "gece" değişkenli malzemeler: [malzeme, gece değeri]
var _gm_var := {}
var su: Array = []
var _su_koyu: Array = []       # [malzeme, gündüz sığ rengi, gündüz derin rengi]
var _hayat: Array = []         # CityLife / IstHayatYakin: [düğüm, tür, çarpan]
var _sokak: Array = []         # CityStream
var _duman: Array = []
var _uzak: Array = []
var kisiler: Array = []        # kalabalik_ekle: {n, gunduz, gece, uyur, hal}
var _kisi_i := 0
var _gk := -1.0                # gece payı (son yazılan)
var _pay := -1.0
var _t := 0.0
var _etkin := false            # rampada meşale var
var _dolgu := false            # kişiler gece dolgusuyla mı kuruldu
var _dolgu_k := -1
var _dolgu_is: Array = []
var _bakilan := {}
var _deri: GDScript


# ------------------------------------------------------------------ toplama

func topla(n: Node) -> void:
	if n is OmniLight3D or n is SpotLight3D:
		_yeni.append(n)
	elif n.has_meta("flame"):
		_alevler.append(n)
	elif n is SiegeField or n is HornWorld:
		for a: Array in [[n.get("_night"), true], [n.get("_day"), false]]:
			for d in (a[0] as Array):
				if is_instance_valid(d):
					_dugum(d, a[1])
		var kok = n.get("_smoke_root")
		if kok is Node:
			for p in (kok as Node).find_children("*", "CPUParticles3D", true, false):
				var m := (p as CPUParticles3D).mesh as PrimitiveMesh
				if m and m.material is StandardMaterial3D and not _duman.has(m.material):
					_duman.append(m.material)
	elif n is CityLife:
		var d0 := CityLife.density_for(n.era, n.night)
		_hayat.append([n, 0, clampf(n.density / maxf(d0, 0.01), 0.3, 1.5)])
	elif n is IstHayatYakin:
		_hayat.append([n, 1, 1.0])
	elif n is CityStream:
		_sokak.append(n)
	elif n.name == "UzakIsiklar":
		_uzak.append(n)
	if n is MultiMeshInstance3D:
		_coklu_bak(n)
	elif n is MeshInstance3D and (n.mesh == Flame._flame_mesh or n.mesh == Flame._glow_mesh) and n.mesh != null and not n.get_parent().has_meta("flame"):
		_diller.append(n)
	if n is GeometryInstance3D:
		_malzeme(n)


## Direklerdeki, iplerdeki küçük alevler ve haleler (Flame.scatter_*): akşam sıra sıra yanar. Boylu ateşler (ordugâh ocakları) gündüz de sürer
func _coklu_bak(n: MultiMeshInstance3D) -> void:
	var mm := n.multimesh
	if mm == null or mm.instance_count == 0 or mm.mesh == null or (mm.mesh != Flame._flame_mesh and mm.mesh != Flame._glow_mesh) or not n.visible:
		return
	var xf: Array = n.get_meta("xforms", [])      # ağın kendisinden okumak ekran kartını bekletir
	if xf.is_empty():
		return
	var boy := 0.0
	var k := mini(xf.size(), 8)
	for i in k:
		boy += (xf[i] as Transform3D).basis.y.length() / k
	if boy < (0.6 if mm.mesh == Flame._flame_mesh else 2.0):
		_coklu.append([n, mm.instance_count])


func _malzeme(g: GeometryInstance3D) -> void:
	_malz(g.material_override)
	var me: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else ((g as MultiMeshInstance3D).multimesh.mesh if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh else null)
	if me:
		for i in me.get_surface_count():
			_malz(me.surface_get_material(i))
			if g is MeshInstance3D and i < (g as MeshInstance3D).get_surface_override_material_count():
				_malz((g as MeshInstance3D).get_surface_override_material(i))


func _malz(m: Material) -> void:
	if m is StandardMaterial3D and m.emission_enabled and not _gm_var.has(m.get_instance_id()):
		_gm_var[m.get_instance_id()] = true
		# Kâğıt fener, kandil: dokusuz, mum sarısı ışıma
		if m.emission_texture == null and m.emission.r > m.emission.b * 1.6 and m.emission.g > 0.45 and m.emission_energy_multiplier > 0.5:
			_fener.append([m, m.emission_energy_multiplier])
	if not m is ShaderMaterial or _gm_var.has(m.get_instance_id()):
		return
	_gm_var[m.get_instance_id()] = true
	var s := (m as ShaderMaterial).shader
	if s == null:
		return
	var ad := s.resource_path.get_file()
	if ad == "water.gdshader" or (ad == "" and (m as ShaderMaterial).get_shader_parameter("sky_tint") != null):
		su.append(m)
		if ad == "":      # v2 denizi (IstDunya._deniz): gece suyun kendi rengi de koyulur
			_su_koyu.append([m, _varsay(m, "shallow_color", Color(0.05, 0.13, 0.2)), _varsay(m, "deep_color", Color(0.02, 0.05, 0.1))])
	elif ad.begins_with("ist_") or ad == "hayvan_boya.gdshader":
		if (m as ShaderMaterial).get_shader_parameter("gece") != null:
			_gm.append([m, 0.32 if "hayvan" in ad else 1.0])


## Gündüz rengi: malzemeye yazılmış değer; gece kurulmuşsa gölgelendiricinin varsayılanı
static func _varsay(m: ShaderMaterial, ad: String, gece: Color) -> Color:
	var v = m.get_shader_parameter(ad)
	if v is Color and not (v as Color).is_equal_approx(gece):
		return v
	var d = RenderingServer.shader_get_parameter_default(m.shader.get_rid(), ad)
	return d if d is Color else Color(0.12, 0.34, 0.42)


func _dugum(d: Node3D, gece: bool) -> void:
	var i := 0
	for c in d.get_children():
		if c is VisualInstance3D:
			_parca.append([c, gece, _dag(i, 7.31), d])
			i += 1
	if i == 0:
		_parca.append([d, gece, _dag(_parca.size(), 7.31), d])


static func _dag(i: int, c: float) -> float:      # 0–1 dağılım
	return fposmod(float(i) * 0.6180339 + c, 1.0)


func gece_dugumu_ekle(n: Node3D) -> void:
	_parca.append([n, true, _dag(_parca.size(), 0.0), n])


func gunduz_dugumu_ekle(n: Node3D) -> void:
	_parca.append([n, false, _dag(_parca.size(), 0.0), n])


func mesale_ekle(l: Light3D, alevler: Array = [], tur := 0) -> void:
	var i := mesaleler.size()
	var taban := float(l.get_meta("base", l.light_energy)) if l else 0.0
	var ol: Array = []
	for f: Node3D in alevler:
		ol.append(f.scale)
	# her birinin kendi vakti: akşam güneş +0,5° ile −4,5° arasında, sabah −5° ile −0,5° arasında
	mesaleler.append([l, alevler, taban, tur, 1.0 if (l == null or l.visible) else 0.0, lerpf(0.5, -4.5, _dag(i, 0.13)), lerpf(-5.0, -0.5, _dag(i, 0.57)), ol])


## Yakındaki alevle ışığı eşler. Tür (-1): meşale mi ocak mı, ilk gerektiğinde ışınla bakılır
func _esle(l: Light3D) -> void:
	if not is_instance_valid(l) or not l.is_inside_tree() or not l.visible or l.has_meta("gun_disi"):
		return
	var a: Array = []
	var p := l.global_position
	for i in range(_alevler.size() - 1, -1, -1):
		var f = _alevler[i]
		if not is_instance_valid(f):
			_alevler.remove_at(i)
		elif (f as Node3D).is_inside_tree() and (f as Node3D).global_position.distance_squared_to(p) < 2.6:
			a.append(f)
			_alevler.remove_at(i)
	if a.is_empty() and l.get_parent():      # sonradan gelen (akan şehir) meşalenin alevi yanındadır
		for f in l.get_parent().get_children():
			if f.has_meta("flame") and (f as Node3D).global_position.distance_squared_to(p) < 2.6:
				a.append(f)
	if not a.is_empty():
		var m: Vector3 = (a[0] as Node3D).global_position
		for d in _diller:
			if is_instance_valid(d) and (d as Node3D).global_position.distance_squared_to(m) < 0.8:
				a.append(d)
	if a.is_empty() and not l.has_meta("base"):
		return      # ateş değil (patlama, telefon, olay ışığı): dokunulmaz
	mesale_ekle(l, a, -1)


static func _tur(m: Array, w: World3D) -> int:
	var l = m[ISIK]
	var f: Node3D = m[ALEV][0] if not (m[ALEV] as Array).is_empty() and is_instance_valid(m[ALEV][0]) else (l if is_instance_valid(l) else null)
	if f == null or not f.is_inside_tree() or w == null or w.direct_space_state == null:
		return 0
	var p := f.global_position + Vector3(0, 0.15, 0)
	var u := w.direct_space_state
	var ust := 0
	for d: Vector3 in [Vector3.UP, Vector3(0.6, 0.8, 0), Vector3(-0.6, 0.8, 0), Vector3(0, 0.8, 0.6), Vector3(0, 0.8, -0.6)]:
		if not u.intersect_ray(PhysicsRayQueryParameters3D.create(p + d * 0.4, p + d * 14.0, 1)).is_empty():
			ust += 1
	if ust >= 4:
		return 2      # çatı altı: kandil gündüz de yanar
	var alt := 0      # dört yandan bakılır: meşalenin kendi direği yer sanılmasın
	for d: Vector3 in [Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 0.6), Vector3(0, 0, -0.6)]:
		if not u.intersect_ray(PhysicsRayQueryParameters3D.create(p + d, p + d + Vector3(0, -1.25, 0), 1)).is_empty():
			alt += 1
	return 1 if alt >= 3 else 0


# ------------------------------------------------------------------ kurulum

func kur(akis: Node) -> void:
	var t := akis.get_tree()
	t.node_added.connect(_eklendi)
	for l in _yeni:
		_esle(l)
	_yeni.clear()
	for f in _alevler:      # ışıksız alev (yalnız görüntü)
		if is_instance_valid(f) and (f as Node3D).is_visible_in_tree():
			mesale_ekle(null, [f], -1)
	_alevler.clear()
	_diller.clear()
	# Kişilerin gece dolgusu (GDeri._gece) sahne başına bir kez bakılıp saklanır: akşam olunca yeni gelenlerle eskiler ayrışmasın
	_deri = load("res://scripts/npc/g_deri.gd")
	var sc := t.current_scene
	var sid := sc.get_instance_id() if sc else 0
	_dolgu = akis.y < -4.0
	for s in [_deri, load("res://scripts/npc/hayvan_model.gd")]:
		var d: Dictionary = s._gece_s
		if d.has(sid):
			_dolgu = d[sid]
		else:
			d[sid] = _dolgu


func birak(t: SceneTree) -> void:
	if t and t.node_added.is_connected(_eklendi):
		t.node_added.disconnect(_eklendi)


func _eklendi(n: Node) -> void:
	if n is OmniLight3D:
		_yeni.append(n)


# ------------------------------------------------------------------ yürütme

static func pay(saat: float) -> float:
	for i in range(1, PAY.size()):
		if saat <= PAY[i][0]:
			return lerpf(PAY[i - 1][1], PAY[i][1], (saat - PAY[i - 1][0]) / (PAY[i][0] - PAY[i - 1][0]))
	return PAY[0][1]


## zorla: hızlı geçiş ya da ilk kurulum — rampalar kısalır, görünen yerdeki değişim beklemez
func adim(akis: Node, dt: float, zorla := false) -> void:
	var y: float = akis.y
	var sabah: bool = akis.saat < 12.0
	_t += dt
	for i in mini(_yeni.size(), TARA):
		var l = _yeni.pop_back()
		if is_instance_valid(l):
			_esle(l)
	if zorla or _etkin or (y > -7.0 and y < 2.5) or _t > 6.0:
		_mesale_adim(akis, y, sabah, dt * (6.0 if zorla else 0.9))
		_parca_adim(akis, y, zorla)
	if _t > 6.0:
		_t = 0.0
	var gk := 1.0 - smoothstep(-7.0, 0.5, y)
	if absf(gk - _gk) > 0.03 or (gk != _gk and (gk == 0.0 or gk == 1.0)):
		_gece_yaz(gk)
	var p := pay(akis.saat)
	if absf(p - _pay) > 0.02:
		_pay = p
		for h: Array in _hayat:
			var n = h[0]
			if not is_instance_valid(n):
				continue
			var ge := gk > 0.6
			if h[1] == 1:
				if n.gece != ge:
					n.gece = ge
			else:
				n.night = ge
				n.density = clampf(lerpf(CityLife.density_for(n.era, true) * 0.7, CityLife.density_for(n.era, false), clampf((p - 0.16) / 0.84, 0.0, 1.0)) * h[2], 0.0, 1.0)
	_kisi_adim(akis, zorla)
	_dolgu_adim(gk, 400 if zorla else 40)


func _mesale_adim(akis: Node, y: float, sabah: bool, adim_k: float) -> void:
	_etkin = false
	var yp := clampf((-0.5 - y) / 4.5 if sabah else (0.5 - y) / 5.0, 0.0, 1.0)      # yanan kandillerin payı
	for c: Array in _coklu:
		if is_instance_valid(c[0]):
			var s := -1 if yp >= 1.0 else int(yp * float(c[1]))
			if (c[0] as MultiMeshInstance3D).multimesh.visible_instance_count != s:
				(c[0] as MultiMeshInstance3D).multimesh.visible_instance_count = s
	var isin := 0
	for i in range(mesaleler.size() - 1, -1, -1):
		var m: Array = mesaleler[i]
		var l = m[ISIK]
		if (l != null and not is_instance_valid(l)) or (l == null and not is_instance_valid(m[ALEV][0])):
			mesaleler.remove_at(i)
			continue
		var h := 1.0
		var yanik := y < (float(m[ESIK_S]) if sabah else float(m[ESIK_A]))
		if m[TUR] == -1 and (not yanik or y > -7.0):
			if isin >= 8:
				_etkin = true
				continue
			isin += 1
			m[TUR] = _tur(m, akis.get_viewport().find_world_3d())
		if m[TUR] == 0:
			h = 1.0 if yanik else 0.0
		elif m[TUR] == 1:
			h = lerpf(1.0, 0.45, smoothstep(-5.0, 4.0, y))
		if absf(h - float(m[K])) < 0.004:
			continue
		m[K] = move_toward(m[K], h, adim_k)
		_etkin = true
		var k: float = m[K]
		if l != null:
			if l.has_meta("base"):
				l.set_meta("base", float(m[TABAN]) * k)      # titreme (Night.flicker) bu tabandan yürür
			l.light_energy = float(m[TABAN]) * k
			l.visible = k > 0.01
		if m[TUR] == 0:
			for j in (m[ALEV] as Array).size():
				var f = m[ALEV][j]
				if is_instance_valid(f):
					f.visible = k > 0.02
					f.scale = (m[OLCEK][j] as Vector3) * lerpf(0.3, 1.0, k)


## Uzak ateşler ve ışıklar öbek öbek yanar; gündüzün bölükleri oyuncunun gözü önünde belirmez
func _parca_adim(akis: Node, y: float, zorla: bool) -> void:
	var cam: Camera3D = null
	for p: Array in _parca:
		var n = p[0]
		if not is_instance_valid(n):
			continue
		var h: bool = y < lerpf(0.5, -4.0, p[2]) if p[1] else y > lerpf(-5.0, -1.0, p[2])
		if n.visible == h and (not h or p[3].visible):
			continue
		if not p[1] and not zorla:
			if cam == null:
				cam = akis.get_viewport().get_camera_3d()
			if cam and goruyor(cam, n):
				continue
		n.visible = h
		if h:
			p[3].visible = true


static func goruyor(cam: Camera3D, n: Node3D, uzak := 260.0) -> bool:
	var ab := n.global_transform * (n as VisualInstance3D).get_aabb() if n is VisualInstance3D else AABB(n.global_position - Vector3(0.8, 0, 0.8), Vector3(1.6, 2.2, 1.6))
	var m := ab.get_center()
	var r := ab.size.length() * 0.5
	if m.distance_to(cam.global_position) - r > uzak:
		return false
	for pl: Plane in cam.get_frustum():
		if pl.distance_to(m) > r:
			return false
	return true


func _gece_yaz(gk: float) -> void:
	_gk = gk
	for a: Array in _gm:
		(a[0] as ShaderMaterial).set_shader_parameter("gece", float(a[1]) * gk)
	CityHouses._gece = gk
	for m in [CityHouses._far_mat, CityHouses._mid_mat]:
		if m:
			(m as ShaderMaterial).set_shader_parameter("gece", gk)
	for a: Array in _fener:
		(a[0] as StandardMaterial3D).emission_energy_multiplier = float(a[1]) * lerpf(0.04, 1.0, smoothstep(0.1, 0.9, gk))
	for a: Array in _su_koyu:
		(a[0] as ShaderMaterial).set_shader_parameter("shallow_color", (a[1] as Color).lerp(Color(0.05, 0.13, 0.2), gk))
		(a[0] as ShaderMaterial).set_shader_parameter("deep_color", (a[2] as Color).lerp(Color(0.02, 0.05, 0.1), gk))
	for m: StandardMaterial3D in _duman:
		m.albedo_color = Color(0.85, 0.83, 0.8, 0.45).lerp(Color(0.16, 0.17, 0.22, 0.35), gk)
	for s in _sokak:
		if is_instance_valid(s):
			if s.night != (gk > 0.02):
				s.set_night(gk > 0.02)
			if s._glass:
				s._glass.emission_energy_multiplier = 2.4 * smoothstep(0.15, 0.95, gk)
	for u in _uzak:
		if is_instance_valid(u):
			u.visible = gk > 0.3


# ------------------------------------------------------------------ kişiler

## o: gunduz (işi; yoksa şimdiki), gece (işi; yoksa GECE_IS'ten), uyur (gece çekilenlerin payı, 0–1)
func kalabalik_ekle(liste: Array, o := {}) -> void:
	for n: Node3D in liste:
		if n == null or n.has_meta("spk"):
			continue      # sözü olan kişi görevini bekler
		var i := kisiler.size()
		var iste: String = str(n.get("activity")) if n.get("activity") != null else ""
		kisiler.append({"n": n, "gunduz": str(o.get("gunduz", iste)), "gece": str(o.get("gece", GECE_IS[i % GECE_IS.size()])),
			"cekil": 0.16 + 0.84 * _dag(i, 0.31) if _dag(i, 0.77) < float(o.get("uyur", 0.6)) else 0.0, "hal": ""})


## Her adımda en çok üç kişi; yalnız oyuncunun görmediği anda (arkası dönük, uzak ya da göğe bakarken)
func _kisi_adim(akis: Node, zorla: bool) -> void:
	if kisiler.is_empty():
		return
	var cam: Camera3D = akis.get_viewport().get_camera_3d()
	var p := pay(akis.saat)
	var is_adi := "gece" if akis.y < -5.0 else "gunduz"
	var hak := kisiler.size() if zorla else 3
	for _i in mini(kisiler.size(), 400 if zorla else 12):
		_kisi_i = (_kisi_i + 1) % kisiler.size()
		var k: Dictionary = kisiler[_kisi_i]
		var n = k["n"]
		if not is_instance_valid(n):
			kisiler.remove_at(_kisi_i)
			if kisiler.is_empty():
				return
			continue
		var var_mi: bool = p >= float(k["cekil"])
		if k["hal"] == is_adi and n.visible == var_mi:
			continue
		if cam and not zorla and goruyor(cam, n, 90.0):
			continue
		n.visible = var_mi
		n.process_mode = Node.PROCESS_MODE_INHERIT if var_mi else Node.PROCESS_MODE_DISABLED      # çekilenin gövdesi yolu kesmez
		if k["hal"] != is_adi:
			if (k["hal"] != "" or is_adi == "gece") and n.has_method("set_activity"):
				n.set_activity(k[is_adi])
			k["hal"] = is_adi
		hak -= 1
		if hak <= 0:
			return


## Gece kurulan sahnede kişilerin kendi hafif ışıması gündüz söner (yüz ve gövde birlikte)
func _dolgu_adim(gk: float, hak: int) -> void:
	if not _dolgu:
		return
	var k := roundi(gk * 8.0)
	if k != _dolgu_k:
		_dolgu_k = k
		_dolgu_is.clear()
		_bakilan.clear()
		for m in (_deri._malz as Dictionary).values():
			if m is BaseMaterial3D and m.emission_enabled and m.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY:
				_dolgu_is.append(m)
		if Engine.get_main_loop() is SceneTree:
			_dolgu_is.append_array((Engine.get_main_loop() as SceneTree).get_nodes_in_group("persons"))
	var e := 0.32 * k / 8.0
	while hak > 0 and not _dolgu_is.is_empty():
		var x = _dolgu_is.pop_back()
		if not is_instance_valid(x):
			continue
		hak -= 1
		if x is BaseMaterial3D:
			x.emission_energy_multiplier = e
		elif x is Node:
			hak -= 9
			for mi: MeshInstance3D in (x as Node).find_children("*", "MeshInstance3D", true, false):
				if not mi.has_meta("gderi") and not mi.has_meta("yuz"):
					continue
				for i in mi.get_surface_override_material_count():
					var m := mi.get_active_material(i) as ShaderMaterial
					if m and not _bakilan.has(m.get_instance_id()):
						_bakilan[m.get_instance_id()] = true
						var e0 = m.get_shader_parameter("emission_energy")
						if e0 != null and (float(e0) > 0.0 or m.has_meta("gun_dolgu")):
							m.set_meta("gun_dolgu", true)
							m.set_shader_parameter("emission_energy", e)


func durum() -> String:
	var ya := 0
	for m: Array in mesaleler:
		ya += 1 if float(m[K]) > 0.5 else 0
	return "mesale=%d yanan=%d coklu=%d fener=%d parca=%d malzeme=%d su=%d hayat=%d kisi=%d" % [mesaleler.size(), ya, _coklu.size(), _fener.size(), _parca.size(), _gm.size(), su.size(), _hayat.size(), kisiler.size()]
