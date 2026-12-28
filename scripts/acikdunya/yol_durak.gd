extends Node3D
## AÇIK DÜNYA · DİNLENME YERİ: iki görev arasında vaktin geçtiği çadır ya da ateş başı. yol.gd kurar ve çağırır (E alanı onundur).
##   static kur(sahne, durak, vakit) -> Node3D    görünen durak; M'de oyuncu yaklaşınca çadırın içini / göğü önceden hazırlar
##   dinlen(n_yol, ek) -> Node    (await) E'ye basıldı. Ateş: kütüğe oturur, ellerini ısıtır, güneş gözünün önünde yürür, duman
##       gözüne gelir. Çadır: kapıya döner, bezin ardında uyur (yol_oda.gd), direğe her gün bir çentik. Sonra N'ye ortulu_gecis
##       ile geçer ve onun düğümünü döndürür (null: geçilemedi ya da ek "perde": ekran karardı, çağıran olağan yoldan geçsin)
## durak: tur "cadir" | "ates" | "lagim" (kuyunun ağzı; "agiz": lagim_agzi YER kimliği, yeri yerler() verir) (öbür türlerde kurulmaz) · "hazir": true → çadır/ateş sahnede zaten var; ateşin başına yalnız
##   oturacak kütük konur ("oturak": false istemez)
##   cadir: "yer" kapının önü, "yon" kapının baktığı yaw      ates: "yer" ateşin ortası, "yon" oturanın baktığı yaw; ateşten OTUR_UZ
##   geride oturur (satırın "cikis"i de orasıdır)
## vakit: {"evre": yol.gd Evre, "bas": [ay günü, ay, saat] M'nin bittiği, "son": N'nin açıldığı an}

const ODA := preload("res://scripts/acikdunya/yol_oda.gd")
const Takvim := preload("res://scripts/acikdunya/gok_takvimi.gd")
const GECIS := preload("res://scripts/acikdunya/ortulu_gecis.gd")
const Akis := preload("res://scripts/acikdunya/gun_akisi.gd")
const Gecis := preload("res://scripts/acikdunya/gun_gecis.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const N_YOLU := 3                  # yol.gd Evre.N_YOLU
const OTUR_UZ := 1.62              # m: ateşin ortasından oturağa
const OTUR_GOZ := 1.06             # m: kütükte oturanın gözü (kütük 0,31 + gövde 0,75)
const CADIR_GOZ := 1.14            # m: kapıdan eğilerek çıkan
const HAZIR_M := 11.0              # oyuncu bu kadar yaklaşınca hazırlık başlar
const ATES_SN := 4.4               # oturma ve güneşin yürümesi
const DUMAN := Color(1.02, 0.97, 0.90)
const DUMAN_GECE := Color(0.24, 0.17, 0.12)      # geceleyin dumanı ateş aydınlatır

var _oda: Node                     # hazırlanmış çadır içi
var _agiz: Node3D                  # "lagim": kuyunun ağzı (lagim_agzi.gd), satırın "agiz" kimliğiyle
var _durak := {}
var _vakit := {}
var _hazirladi := false
var _t := 0.0
var _el: Player                    # ellerini ısıtan


static func kur(sahne: Node3D, durak: Dictionary, vakit := {}) -> Node3D:
	var tur := String(durak.get("tur", "cadir"))
	if sahne == null or not tur in ["cadir", "ates", "lagim"] or not durak.has("yer") or tur == "lagim" and int(vakit.get("evre", 0)) == N_YOLU:
		return null
	var n: Node3D = (load("res://scripts/acikdunya/yol_durak.gd") as GDScript).new()
	n.name = "YolDurak"
	n._vakit = vakit
	n._durak = durak.duplicate()
	if int(vakit.get("evre", 0)) == N_YOLU:
		n._hazirladi = true
		if tur == "ates":      # yol.gd burada kalktığı yeri verir: ateş onun önünde
			n._durak["yer"] = (durak["yer"] as Vector3) + _ileri(float(durak.get("yon", 0.0))) * OTUR_UZ
	n.process_priority = 90      # oyuncunun kendi el adımından sonra, HandRig'in kemik eşlemesinden (100) önce
	sahne.add_child(n)
	n._gorunen()
	return n


static func _ileri(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


static func _oturak_yeri(d: Dictionary) -> Vector3:
	return (d["yer"] as Vector3) - _ileri(float(d.get("yon", 0.0))) * OTUR_UZ


## Kurulan şeyin gerçek yeri satırdakinden farklıysa (lağımın ağzı boş yere kayar): {"yer", "yon", "yoldas_yer"}
func yerler() -> Dictionary:
	if not is_instance_valid(_agiz):
		return {}
	var i: Vector3 = _agiz.call("inis")
	var b: Vector3 = _agiz.call("bakis")
	return {"yer": i, "yon": atan2(b.x - i.x, b.z - i.z), "yoldas_yer": _agiz.call("durak", "dragan")}


func _gorunen() -> void:
	var yer: Vector3 = _durak.get("yer", Vector3.ZERO)
	var yon := float(_durak.get("yon", 0.0))
	var hazir := bool(_durak.get("hazir", false))
	if String(_durak["tur"]) == "lagim":
		_hazirladi = true
		var l := get_parent().find_children("*", "SiegeField", true, false)
		if not l.is_empty():
			_agiz = load("res://scripts/acikdunya/lagim_agzi.gd").alanda(self, l[0], String(_durak.get("agiz", "")), {"gece": bool(_durak.get("gece", false))})
		return
	if String(_durak["tur"]) == "cadir":
		if not hazir:
			var c := Night.tent(self, Vector3.ZERO, 1.9, Color("d8cbb0"), Color("8a2b22"))
			c.global_position = _yerde(yer - _ileri(yon) * 2.55) - Vector3(0, 0.05, 0)
			c.global_rotation = Vector3(0, yon + PI, 0)      # Night.tent'in kapısı +Z
		return
	if int(_vakit.get("evre", 0)) != N_YOLU:
		_eski_e_kapat(yer)
	if not hazir:
		Night.campfire(self, to_local(yer), 0.72)
		Mutfak.ates_basi(self, to_local(yer), atan2(-_ileri(yon).z, -_ileri(yon).x), 3, 2)
	if bool(_durak.get("oturak", true)):
		# Oturacağı kütük: ateşe yan, tabanı yerde
		var o := _yerde(_oturak_yeri(_durak))
		var yan := _ileri(yon).cross(Vector3.UP)
		var k := Node3D.new()
		k.name = "Oturak"
		add_child(k)
		k.global_position = o - _ileri(yon) * 0.10
		preload("res://scripts/level/kutuk.gd").kur(k, [[-yan * 0.52 + Vector3(0, 0.145, 0), yan * 0.52 + Vector3(0, 0.145, 0), 0.158]], 7)      # uzatılan hazır modelin kabuğu sünüyordu


## Biten bölümün aynı ateşe koyduğu E noktası (24o'da askerle konuşma) artık boş: bakışı tutup "ateşin başına otur"u örtmesin
func _eski_e_kapat(yer: Vector3) -> void:
	for b in get_tree().get_nodes_in_group("interact_govde"):
		var g := b as CollisionObject3D
		if g and get_parent().is_ancestor_of(g) and Vector2(g.global_position.x - yer.x, g.global_position.z - yer.z).length() < 1.0:
			g.collision_layer = 0


func _yerde(p: Vector3) -> Vector3:
	var u := get_world_3d().direct_space_state
	if u == null:
		return p
	var r := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.2, 0), p - Vector3(0, 2.5, 0), 1)
	var h := u.intersect_ray(r)
	return h["position"] if not h.is_empty() and absf((h["position"] as Vector3).y - p.y) < 0.8 else p


## Oyuncu yaklaşırken: çadırın içi kurulur ya da gök devralınır; E'ye basınca bekleme olmaz
func _process(dt: float) -> void:
	_t += dt
	if is_instance_valid(_el):
		_avuc()
		return
	if _hazirladi or _t < 0.5:
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null or pl.global_position.distance_to(_durak.get("yer", Vector3.INF)) > HAZIR_M:
		return
	_hazirladi = true
	if String(_durak["tur"]) == "cadir":
		_oda_kur()
	elif not GameState.autotest:
		_akis_kur()


# ------------------------------------------------------------------ vakit

## [[takvim günü, saat] M'nin bittiği an, [takvim günü, saat] N'nin açıldığı an]
static func an(vakit: Dictionary) -> Array:
	var l: Array = []
	for ad: String in ["bas", "son"]:
		var b: Array = vakit.get(ad, [])
		l.append([Takvim.gun(int(b[0]), int(b[1])), float(b[2])] if b.size() == 3 else [])
	if (l[0] as Array).is_empty():
		l[0] = [int(l[1][0]) - 1, 20.0] if not (l[1] as Array).is_empty() else [Takvim.gun(24, 4), 20.0]
	if (l[1] as Array).is_empty() or (int(l[1][0]) - int(l[0][0])) * 24.0 + float(l[1][1]) - float(l[0][1]) < 0.25:
		l[1] = [int(l[0][0]) + 1, 8.0]      # sıradaki bölüm takvimde geride: bir gece
	return l


## Kuzeyin sahnedeki yönü: gök kurulduysa onunki, v2 (−Z), eski dünya (SiegeField'ın −X'i)
static func kuzey(sahne: Node) -> Basis:
	if is_instance_valid(Akis.ornek):
		return Akis.ornek.kuzey
	var d := Vector3.FORWARD
	if is_instance_valid(IstBaglama.dunya) and IstBaglama.dunya.is_inside_tree():
		d = -IstBaglama.dunya.global_basis.z
	else:
		var l := sahne.find_children("*", "SiegeField", true, false)
		if not l.is_empty():
			d = -(l[0] as Node3D).global_basis.x
	d = Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.01 else Vector3.FORWARD
	return Basis(d.cross(Vector3.UP), Vector3.UP, -d)


func _oda_kur() -> void:
	if is_instance_valid(_oda):
		return
	var a := an(_vakit)
	_oda = ODA.new()
	add_child(_oda)
	_oda.kur({"bas": a[0], "son": a[1], "yon": float(_durak.get("yon", 0.0)), "kuzey": kuzey(get_parent())})


func _akis_kur() -> Node:
	var b: Array = an(_vakit)[0]
	return Akis.kur(get_parent(), {"gun": int(b[0]), "saat": float(b[1])})


# ------------------------------------------------------------------ E

func dinlen(n_yol: String, ek := {}) -> Node:
	var pl := get_tree().get_first_node_in_group("player") as Player
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	var o := {}
	if pl != null and hud != null and not GameState.autotest:
		if String(_durak["tur"]) == "cadir":
			o = await _cadir(pl)
		elif String(_durak["tur"]) == "lagim":
			o = await _don(pl, _agiz.call("bakis") if is_instance_valid(_agiz) else _durak["yer"])
		else:
			o = await _ates(pl, hud)
	if not is_inside_tree():
		return null
	if bool(ek.get("perde", false)):
		await perdele(pl, hud, o)
		return null
	var e := ek.duplicate()
	e.merge(o, true)
	return GECIS.gec(n_yol, e)


## Sıradaki bölüm örtünün sınırından (30 sn) uzun kuruluyor: gözler kapanır, ardından olağan yükleme ekranı gelir (satırın "ortu": "perde"si).
## Çadırda eğilip iki adım girer; ateş başında ve yolda olduğu yerde
static func perdele(pl: Player, hud: Hud, o := {}) -> void:
	if not is_instance_valid(pl) or not pl.is_inside_tree() or not is_instance_valid(hud) or GameState.autotest:
		return
	pl.frozen = true
	pl.velocity = Vector3.ZERO
	if bool(o.get("yuru", false)):
		var tw := pl.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		tw.tween_property(pl, "global_position", pl.global_position + _ileri(float(o.get("yon", pl.rotation.y))) * 1.0, 0.95)
		tw.tween_property(pl, "eye_height", float(o.get("varis_boy", pl.eye_height)), 0.8)
	Audio.sfx("cloth", -16.0, 0.85)
	await hud.fade_to(1.0, 0.95)


func _var(pl: Variant) -> bool:
	return is_inside_tree() and is_instance_valid(pl) and (pl as Node).is_inside_tree()


## İneceği yere döner ve aşağı bakar (kuyunun içi); eğilmek ortulu_gecis'in işi
func _don(pl: Player, nokta: Vector3) -> Dictionary:
	pl.frozen = true
	pl.velocity = Vector3.ZERO
	var v := nokta - pl.camera.global_position
	var y0 := pl.rotation.y
	var e0 := pl.camera.rotation.x
	var y1 := atan2(-v.x, -v.z)
	var e1 := clampf(atan2(v.y, Vector2(v.x, v.z).length()), -0.95, 0.2)
	var t := 0.0
	while t < 0.6:
		await get_tree().process_frame
		if not _var(pl):
			return {}
		if get_tree().paused:
			continue
		t += minf(pl.get_process_delta_time(), 0.05)
		var k := smoothstep(0.0, 1.0, t / 0.6)
		pl.rotation.y = lerp_angle(y0, y1, k)
		pl.camera.rotation.x = lerpf(e0, e1, k)
	return {"yon": y1, "yuru": false, "oyala": "yok"}


## Kapıya döner; perdeyi aralayıp girmek ortulu_gecis'in işi
func _cadir(pl: Player) -> Dictionary:
	var d := _durak
	pl.frozen = true
	pl.velocity = Vector3.ZERO
	var yon := float(d.get("yon", 0.0)) + PI
	var kapi := (d["yer"] as Vector3) + _ileri(yon) * 1.0 + Vector3(0, 1.0, 0)
	_oda_kur()
	var y0 := pl.rotation.y
	var e0 := pl.camera.rotation.x
	var v := kapi - pl.camera.global_position
	var y1 := yon if Vector2(v.x, v.z).length() < 0.4 else atan2(-v.x, -v.z)
	var e1 := clampf(atan2(v.y, Vector2(v.x, v.z).length()), -0.5, 0.2)
	var t := 0.0
	while t < 0.4:
		await get_tree().process_frame
		if not _var(pl):
			return {}
		if get_tree().paused:
			continue
		t += minf(pl.get_process_delta_time(), 0.05)
		var k := smoothstep(0.0, 1.0, t / 0.4)
		pl.rotation.y = lerp_angle(y0, y1, k)
		pl.camera.rotation.x = lerpf(e0, e1, k)
	return {"tur": "cadir", "yon": y1, "oda": _oda, "oyala": "yok", "sure": [0.85, 0.95], "varis_boy": CADIR_GOZ, "yuru": true}


## Kütüğe oturur, ellerini ateşe uzatır; güneş gözünün önünde yürür. Sonra ateşin dumanı gözüne gelir (örtü)
func _ates(pl: Player, hud: Hud) -> Dictionary:
	var d := _durak
	var tree := get_tree()
	pl.frozen = true
	pl.velocity = Vector3.ZERO
	pl.look_lock = false
	var yon := float(d.get("yon", pl.rotation.y))
	var ates: Vector3 = d["yer"]
	var p0 := pl.global_position
	var p1 := _oturak_yeri(d)
	p1.y = p0.y if absf(p0.y - ates.y) < 0.6 else ates.y + 0.05
	# Ateşin çevresinden dolaşır, üstünden geçmez
	var v0 := Vector2(p0.x - ates.x, p0.z - ates.z)
	var v1 := Vector2(p1.x - ates.x, p1.z - ates.z)
	var a0 := v0.angle() if v0.length() > 0.3 else v1.angle()
	var fark := wrapf(v1.angle() - a0, -PI, PI)
	var gec := 0.6 + 0.35 * absf(fark)      # sn: yerine geçme
	var y0 := pl.rotation.y
	var e0 := pl.camera.rotation.x
	var g0 := pl.eye_height
	hud.set_cinematic(true)
	Audio.sfx("cloth", -16.0, 0.85)
	var akis := _akis_kur()
	var a := an(_vakit)
	var s0: float = a[0][1]
	var egri := Gecis.egri(int(a[0][0]), s0, int(a[1][0]), float(a[1][1]))
	var golge: float = akis.isik.shadow_opacity if akis.isik else 1.0
	akis.gecisde = true
	var t := 0.0
	var son := 0.0
	var elde := false
	var ses := 1.2
	var sure := ATES_SN + gec - 0.6
	while t < sure:
		await tree.process_frame
		if not _var(pl) or not is_instance_valid(akis):
			return {}
		if tree.paused:
			continue
		var dt := minf(pl.get_process_delta_time(), 0.12)
		if t > 0.9 and (Input.is_action_pressed("interact") or Input.is_action_pressed("advance")):
			dt *= 3.0
		t += dt
		# Oturma: önce ateşe döner, geri geri çöker
		var o := smoothstep(0.0, 1.0, (t - gec + 0.45) / 0.85)
		var u := smoothstep(0.0, 1.0, t / gec)
		var w := Vector2.from_angle(a0 + fark * u) * lerpf(maxf(v0.length(), 0.9), v1.length(), u)
		pl.global_position = Vector3(ates.x + w.x, lerpf(p0.y, p1.y, u), ates.z + w.y).lerp(p0, 1.0 - smoothstep(0.0, 0.25, u))
		pl.velocity = Vector3.ZERO
		pl.eye_height = lerpf(g0, OTUR_GOZ, o) - 0.05 * sin(clampf((t - gec - 0.15) / 0.6, 0.0, 1.0) * PI)
		pl.rotation.y = lerp_angle(y0, yon + 0.05 * sin(t * 0.5), smoothstep(0.0, 1.0, t / (gec + 0.1)))
		# Bakış: alev alt üçte birde, ordugâh ve gök üstte; vakit yürürken göz hafifçe göğe kalkar
		var egim := lerpf(-0.30, -0.10, smoothstep(gec + 0.6, gec + 2.0, t)) + 0.006 * sin(t * 1.6)
		pl.camera.rotation.x = lerpf(e0, egim, smoothstep(0.0, 1.0, t / (gec + 0.3)))
		if not elde and t > gec:
			elde = true
			_eller(pl, 0.0)
		elif elde:
			_eller(pl, t)
		if t > ses:
			ses += randf_range(0.9, 1.6)
			Audio.sfx("cit", -17.0 + randf_range(-3.0, 0.0) + 1.0)
		var k := clampf((t - gec - 0.1) / (sure - gec - 0.45), 0.0, 1.0)
		var h := Gecis.saatte(egri, lerpf(k, smoothstep(0.0, 1.0, k), 0.75))
		if h > son or k >= 1.0:
			son = h
			var atla: int = egri["gun"] if h >= float(egri["atla"]) else 0
			akis.ay_perde = 1.0 if int(egri["gun"]) == 0 else 1.0 - exp(-pow((h - float(egri["atla"])) / 1.3, 2.0))
			akis.ayarla(int(a[0][0]) + atla, s0 + h)
			akis._uygula(dt, true, false)
		if akis.isik:      # hızlı dönen gölge yere sert çizgiler süpürmesin
			akis.isik.shadow_opacity = golge * lerpf(1.0, 0.55, smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.86, 1.0, k)))
	akis.ayarla(int(a[1][0]), float(a[1][1]))
	akis.gecisde = false
	var gun := clampf(float(akis.gunduz_payi()), 0.0, 1.0)
	var duman := DUMAN_GECE.lerp(DUMAN, gun)
	var ek := {"tur": "duman", "kor": lerpf(0.95, 0.42, gun), "yon": yon, "yuru": false, "oyala": "yok", "golge": false, "isik": duman, "isik_yeni": duman,
		"sure": [1.1, 1.35], "varis_boy": OTUR_GOZ}
	if akis.isik and String(akis._kaynak) == "gunes":
		ek["isik_yon"] = akis.isik.global_basis.z.normalized()
	return ek


## Eller ateşe uzanmış, ısındıkça hafifçe oynar
func _eller(pl: Player, t: float) -> void:
	var s := 0.010 * sin(t * 1.9)
	pl.hold_both(Vector3(-0.190, -0.225 + s, -0.56), Vector3(0.200, -0.235 - s * 0.6, -0.55 + s))
	_el = pl


## hold_both parmakları kapatır (bir şeyi tutar gibi): burada bilek kalkar, avuç ateşe döner, parmaklar açılır
func _avuc() -> void:
	for r: HandRig in [_el.rig, _el.free_rig]:
		if r and r.palm:
			r.curl(-15.0 - 5.0 * sin(_t * 1.3 + (0.0 if r == _el.rig else 1.4)))
			r.palm.rotation_degrees = Vector3(46.0 + 3.0 * sin(_t * 0.9), 0, 0)
