extends Node
## AÇIK DÜNYA · HIZLI GEÇİŞ (ertesi sabah): kararma yerine, oyuncunun oturduğu ya da uzandığı yerden 8–12 saniyede dönen gök. gun_akisi.gecir çağırır.
##   await yurut(akis, gün, saat, {oyuncu, ates, yatak, saniye, boy, bak}) · egri(...) saf hesap: zamanın payı → oyun saati
## Alaca ağır, gece yarısı hızlı akar. Birkaç gün geçecekse tek gece görünür, gün gece karanlığında (ay gizliyken) atlar. E / Boşluk hızlandırır.

const Takvim := preload("res://scripts/acikdunya/gok_takvimi.gd")
const Palet := preload("res://scripts/acikdunya/gun_palet.gd")
const N := 96
const GIRIS := 1.5      # sn: oturma, ateşe bakış
const CIKIS := 1.5      # sn: kalkış

var _kam: Camera3D
var _pl: Player
var _donuk := false
var _sinema := false
var _gosterge: CanvasLayer
var _gosterge_vardi := false
static var kare := 0      # son geçişin kare sayısı (deneme okur)


## {saat: toplam saat (gün atlaması hariç), c: birikimli pay, atla: [saat, gün]}
static func egri(gun: int, saat: float, hg: int, hs: float) -> Dictionary:
	var t := (hg - gun) * 24.0 + hs - saat
	var j := maxi(floori((t - 14.0) / 24.0), 0)
	t -= j * 24.0
	var ys := PackedFloat32Array()
	var c := PackedFloat32Array([0.0])
	var enaz := 0
	for i in N + 1:
		var z := saat + t * i / N
		ys.append(Takvim.gunes_y(gun + floori(z / 24.0), fposmod(z, 24.0)))
		if ys[i] < ys[enaz]:
			enaz = i
	for i in N:
		var h := (ys[i] + ys[i + 1]) * 0.5
		c.append(c[i] + (0.42 if h < -18.0 else 1.0) + 2.6 * exp(-(h + 4.0) * (h + 4.0) / 80.0))
	return {"t": t, "c": c, "atla": t * enaz / N, "gun": j, "y": ys}


static func saatte(e: Dictionary, u: float) -> float:
	var c: PackedFloat32Array = e["c"]
	var h := clampf(u, 0.0, 1.0) * c[N]
	var i := clampi(c.bsearch(h) - 1, 0, N - 1)
	return float(e["t"]) * (i + clampf((h - c[i]) / maxf(c[i + 1] - c[i], 1e-5), 0.0, 1.0)) / N


func yurut(akis: Node, hg: int, hs: float, o: Dictionary) -> void:
	var sure := clampf(float(o.get("saniye", 10.0)), 8.0, 12.0)
	if GameState.autotest or bool(o.get("test_hizli", false)):
		sure = 3.6
	var e := egri(akis.gun, akis.saat, hg, hs)
	var g0: int = akis.gun
	var s0: float = akis.saat
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	_pl = (o.get("oyuncu") if o.get("oyuncu") is Player else get_tree().get_first_node_in_group("player")) as Player
	var bas := {}
	if _pl and _pl.camera:
		_donuk = _pl.frozen
		_pl.frozen = true
		_pl.velocity = Vector3.ZERO
		bas = _duruslar(akis, e, g0, s0, o)
		_kam = Camera3D.new()
		_kam.name = "GecisKamera"
		_kam.fov = _pl.camera.fov
		_kam.near = _pl.camera.near
		_kam.far = _pl.camera.far
		_kam.cull_mask = _pl.camera.cull_mask
		_kam.environment = _pl.camera.environment
		add_child(_kam)
		_kam.global_transform = _pl.camera.global_transform
		_kam.current = true
	if _pl and _pl.powers and _pl.powers.get("_layer") is CanvasLayer:      # Nihat'ın güç göstergesi
		_gosterge = _pl.powers.get("_layer")
		_gosterge_vardi = _gosterge.visible
		_gosterge.visible = false
	if hud:
		_sinema = hud.cinematic
		hud.set_cinematic(true)
	var golge: float = akis.isik.shadow_opacity if akis.isik else 1.0
	var t := 0.0
	var son := 0.0
	kare = 0
	while t < sure:
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(akis):
			return
		if get_tree().paused:      # duraklatma menüsü açıkken gök de göz de durur (process_frame duraklamada da gelir)
			continue
		var dt := minf(get_process_delta_time(), 0.15)
		if t > 0.6 and (Input.is_action_pressed("interact") or Input.is_action_pressed("advance") or Input.is_action_pressed("jump")):
			dt *= 4.0
		t += dt
		# Saat, oturma bitmeden yumuşakça hızlanır; kalkarken durmuştur
		var k := clampf((t - GIRIS * 0.5) / (sure - GIRIS * 0.5 - CIKIS * 0.8), 0.0, 1.0)
		var u := lerpf(k, smoothstep(0.0, 1.0, k), 0.75)
		var h := saatte(e, u)
		if h > son or k >= 1.0:
			son = h
			var atla: int = e["gun"] if h >= float(e["atla"]) else 0
			akis.ay_perde = 1.0 if int(e["gun"]) == 0 else 1.0 - exp(-pow((h - float(e["atla"])) / 1.3, 2.0))
			akis.ayarla(g0 + atla, s0 + h)
			akis._uygula(dt, true, false)
		if akis.isik:      # hızlı dönen gölge yere sert çizgiler süpürmesin
			akis.isik.shadow_opacity = golge * lerpf(1.0, 0.55, smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.88, 1.0, k)))
		kare += 1
		if _kam:
			_kamera(bas, t, sure, h / maxf(float(e["t"]), 0.01), akis.y)
	akis.ayarla(hg, hs)
	if akis.isik:
		akis.isik.shadow_opacity = golge
	if hud:
		hud.set_cinematic(_sinema)
	_geri_ver()


func _exit_tree() -> void:
	_geri_ver()


func _geri_ver() -> void:
	if is_instance_valid(_gosterge):
		_gosterge.visible = _gosterge_vardi
	_gosterge = null
	if _kam and is_instance_valid(_pl):
		if _pl.is_inside_tree():
			_pl.camera.current = true
		_pl.frozen = _donuk
	_kam = null


# ------------------------------------------------------------------ göz

static func _aci(d: Vector3) -> Vector2:      # yön → (yaw, pitch)
	return Vector2(atan2(-d.x, -d.z), asin(clampf(d.normalized().y, -1.0, 1.0)))


## Oturulan yer, ateş yönü ve göğün açık yanı (gün batımında batı, gün doğumunda doğu)
func _duruslar(akis: Node, e: Dictionary, g0: int, s0: float, o: Dictionary) -> Dictionary:
	var c := _pl.camera.global_transform
	var yer := _pl.global_position
	var yatak: bool = o.get("yatak") != null
	var goz := yer + Vector3(0, float(o.get("boy", 0.62 if yatak else 1.08)), 0)
	if yatak:
		goz = _nokta(o["yatak"]) + Vector3(0, float(o.get("boy", 0.62)), 0)
	var once := _aci(-c.basis.z)
	if o.get("ates") != null:
		var a := _nokta(o["ates"])
		var d := a - goz
		if Vector2(d.x, d.z).length() < 1.5:      # ateşin içine oturulmaz
			var it := Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else c.basis.z * Vector3(-1, 0, -1)
			goz -= it.normalized() * (1.6 - Vector2(d.x, d.z).length())
		once = _aci(a + Vector3(0, 0.35, 0) - goz)
	var batis := -1.0
	var dogus := -1.0
	var ys: PackedFloat32Array = e["y"]
	for i in N:
		if ys[i] > -0.8 and ys[i + 1] <= -0.8 and batis < 0.0:
			batis = float(i) / N
		if ys[i] <= -0.8 and ys[i + 1] > -0.8:
			dogus = float(i) / N
	var yonler: Array = []
	if o.get("bak") is Vector3:
		yonler = [_aci(o["bak"]), _aci(o["bak"])]
	else:
		for p: float in [batis, dogus]:
			var z := s0 + float(e["t"]) * (p if p >= 0.0 else 0.5)
			var gg := Takvim.gok(g0 + floori(z / 24.0), fposmod(z, 24.0))
			var d: Vector3 = akis.kuzey * (gg["gunes"] as Vector3)
			var a := _aci(Vector3(d.x, 0.0, d.z))
			if p < 0.0 and batis < 0.0 and dogus < 0.0:
				a.x += 0.9      # yalnız gündüz geçiyor: güneşe değil yanına bakılır
			yonler.append(_acik(goz, a.x))
		if batis < 0.0:
			yonler[0] = yonler[1]
		elif dogus < 0.0:
			yonler[1] = yonler[0]
	return {"goz0": c.origin, "bas0": _aci(-c.basis.z), "goz": goz, "once": once, "a": yonler[0], "b": yonler[1], "don0": batis, "don1": dogus}


static func _nokta(v: Variant) -> Vector3:
	return v if v is Vector3 else (v as Node3D).global_position


## İstenen yönün yakınında göğü ve ufku en açık yer: (yaw, pitch)
func _acik(goz: Vector3, yaw: float) -> Vector2:
	var u := _pl.get_world_3d().direct_space_state
	var en := Vector2(yaw, deg_to_rad(22.0))
	var puan := 1e9
	for i in 13:
		var a := yaw + deg_to_rad(15.0) * ceilf(i * 0.5) * (1.0 if i % 2 == 0 else -1.0)
		for y: float in [7.0, 15.0, 26.0, 40.0]:
			var d := Basis.from_euler(Vector3(deg_to_rad(y), a, 0)) * Vector3.FORWARD
			var r := PhysicsRayQueryParameters3D.create(goz, goz + d * 140.0, 1)
			r.exclude = [_pl.get_rid()]
			if u != null and not u.intersect_ray(r).is_empty():
				continue
			var p := ceilf(i * 0.5) * 0.5 + y * 0.09
			if p < puan:
				puan = p
				en = Vector2(a, deg_to_rad(maxf(y + 11.0, 19.0)))
			break
	return en


func _kamera(b: Dictionary, t: float, sure: float, h: float, y: float) -> void:
	var otur := smoothstep(0.0, GIRIS, t) * (1.0 - smoothstep(sure - CIKIS, sure, t))
	var gok := smoothstep(GIRIS * 0.55, GIRIS + 1.5, t) * (1.0 - smoothstep(sure - CIKIS - 0.9, sure - 0.25, t))
	# Batıdan doğuya dönüş gecenin en karanlık yerinde, güneyden (ayın yolundan)
	var d := 0.0
	if b["don0"] >= 0.0 and b["don1"] >= 0.0:
		d = smoothstep(float(b["don0"]) + 0.08, maxf(float(b["don1"]) - 0.08, float(b["don0"]) + 0.2), h)
	var a: Vector2 = b["a"]
	var z: Vector2 = b["b"]
	var fark := wrapf(z.x - a.x, -PI, PI)
	var bak := Vector2(a.x + fark * d, lerpf(a.y, z.y, d) + 0.3 * smoothstep(-5.0, -15.0, y))      # karanlıkta baş yıldızlara kalkar
	var once: Vector2 = b["once"]
	var ilk: Vector2 = b["bas0"]
	var yer := Vector2(lerp_angle(ilk.x, once.x, otur), lerpf(ilk.y, once.y, otur))
	var s := Vector2(lerp_angle(yer.x, bak.x, gok), lerpf(yer.y, bak.y, gok))
	s.y += 0.006 * sin(t * 1.7) * gok      # soluk
	_kam.global_position = (b["goz0"] as Vector3).lerp(b["goz"], otur)
	_kam.global_basis = Basis.from_euler(Vector3(s.y, s.x, 0.004 * sin(t * 1.1) * gok))
