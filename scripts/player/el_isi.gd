extends Node
## EL İŞİ: oyuncunun iki eliyle, sırayla yaptığı ağır işler (makine sökmek, top tekerleği takmak, sandık indirmek, örtü çekmek).
## Her iş: önce cıvata E ile ritimle gevşer (Civata), sonra E basılı tutulur ve f(k) parçayı yürütür. Ayak işin başına kayar, göz
## parçayı izler, iki el üstündedir; E bırakılınca parça olduğu yerde kalır, oyuncu yürüyünce elini çeker, dönünce sürer.
## Kurulum: var w := ElIsi.kur(host, player, hud, isler, ayar); await w.hepsi()   (işaretler: adim(ad, önce, şimdi), is_bitti(iş))
## iş (yerler host'un yerelinde): ad, sure, f(k); isteğe bağlı: kutu [orta, boy], civata Transform3D, dur(k) ayak, bak(k) göz,
##   el(k) [sol, sağ, sapın yönü, sağ elin yönü (isteğe bağlı)], egil(k) çömelme (m), comel (cıvatada çömelme), istem (yazı anahtarı)
## Eller hep parçadadır: dur/bak/egil yalnız istektir; nokta kolun erişeceği yerde değilse ayak yanaşır, diz kırılır, göz ellere iner.
## ayar: kimlik (etkileşim adı), kutu (hazır etkileşim gövdesi), izin() -> bool, istem_civata, istem_tut, cubuk (yazı anahtarları),
##   civata (Civata ayarları)

signal adim(ad: String, once: float, simdi: float)
signal is_bitti(isi: Dictionary)

const Civata := preload("res://scripts/level/civata.gd")
const KOL := 0.98              # elin gözden en uzak yeri (m)
const ERIM := 0.68             # iki elin ortası gözden en çok bu kadar uzakta (Player.IKI_EL_KUTU'nun içinde kalsın: dışında kalan el havayı tutuyordu)
const BEKLE_SN := 1.4
const KUTU := AABB(Vector3(-0.45, -0.42, -0.78), Vector3(0.9, 0.50, 0.50))      # elin uzanabildiği yer (kameranın yerelinde; Player.IKI_EL_KUTU)
const GOZ_EN_AZ := 0.72        # çömelince gözün yerden yüksekliği (m)
const EL_ACI := Vector2(0.06, 0.30)      # eller bakışın bu kadar altında durur (radyan: en az, en çok)
const ADIM_HIZ := 2.4          # işin başına kayış (m/sn)
const BIRAK_SN := 2.5          # E'ye bu kadar basılmazsa eller iner

var host: Node3D
var player: Node
var hud: Node
var isler: Array = []
var ayar: Dictionary = {}
var sira := 0
var k := 0.0                   # süren işin yolu (0..1)
var basinda := false           # iki eli işte
var civata: Node3D
var _gevsek := true
var _bos := 0.0
var _basparmak := Vector2.ONE  # sol ve sağ başparmağın sap boyunca yönü: dik sapta yukarı, yatay sapta içeri (iki avuç da üstten tutar)
var _hazir := 1.0              # 0: daha işin başına varmadı, parça kımıldamaz (uzaktan kendi kendine iniyordu); 1: eller üstünde
var _geri := 0.0
var _son_sap := Vector3.ZERO   # sap dönerken yön değişmez; yalnız başka bir şey tutulunca yeniden seçilir
var _kutu: Node3D


static func kur(h: Node3D, p: Node, ekran: Node, liste: Array, a := {}) -> Node:
	var w := new()
	w.host = h
	w.player = p
	w.hud = ekran
	w.isler = liste
	w.ayar = a
	w._kutu = a.get("kutu")
	h.add_child(w)
	w._basla()
	return w


func hepsi() -> void:
	while sira < isler.size():
		await get_tree().process_frame


## Beklemeden sona götürür (bot)
func bitir() -> void:
	while sira < isler.size():
		var g: Dictionary = isler[sira]
		(g["f"] as Callable).call(1.0)
		is_bitti.emit(g)
		sira += 1
	_kapat()


func kimlik() -> String:
	return ayar.get("kimlik", "el_isi")


func civatada() -> bool:
	return civata != null and not _gevsek


func istem() -> String:
	if sira >= isler.size():
		return ""
	var g: Dictionary = isler[sira]
	return GameState.tr_pad(ayar.get("istem_civata", "UI_QTE5_BOLT") if civatada() else g.get("istem", ayar.get("istem_tut", "UI_QTE5_UNSCREW")))


## Bir şey ürküttü: anahtar kayar, o cıvataya baştan başlanır; inen parça olduğu yerde kalır
func elini_cek() -> void:
	if civatada():
		civata.don = 0
	cekil()


func cekil() -> void:
	if not basinda:
		return
	basinda = false
	player.release_both()
	player.sit_view(false)


func _basla() -> void:
	if sira >= isler.size():
		return
	var g: Dictionary = isler[sira]
	k = 0.0
	_son_sap = Vector3.ZERO
	if g.has("kutu"):      # bakılacak yer sıradaki işe taşınır (işaret de onunla)
		if _kutu == null:
			_kutu = Props.interactable(host, kimlik(), g["kutu"][1], g["kutu"][0])
		_kutu.position = g["kutu"][0]
		var bs := BoxShape3D.new()
		bs.size = g["kutu"][1]
		(_kutu.get_child(0) as CollisionShape3D).shape = bs
	_gevsek = g.get("civata") == null
	civata = null if _gevsek else Civata.kur(host, g["civata"], ayar.get("civata", {}))
	player.odak_yenile()
	_yaz()


func _kapat() -> void:
	cekil()
	hud.set_red_progress(0.0)
	if _kutu:      # görünmez kutu parçaların önünü kapatmasın
		(_kutu as CollisionObject3D).collision_layer = 0
	set_process(false)


func _yaz() -> void:
	if sira < isler.size() and (basinda or player.focus_id == kimlik()):
		hud.set_prompt(istem())


static func _yuruyor() -> bool:
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.3


func _process(delta: float) -> void:
	if GameState.autotest or sira >= isler.size():
		return
	var g: Dictionary = isler[sira]
	var tut := Input.is_action_pressed("interact")
	var yeni := Input.is_action_just_pressed("interact")
	# Tutarken yürüme tuşu işi bölmez, bırakınca hemen yürür (ikisine birden basan saniyede on kez tutup bırakıyor, parça hiç inmiyordu)
	var serbest: bool = not player.frozen and (tut or not _yuruyor()) and (not ayar.has("izin") or (ayar["izin"] as Callable).call())
	_bos = 0.0 if tut else _bos + delta
	if basinda and (not serbest or _bos > BIRAK_SN):
		cekil()
	elif not basinda and serbest and tut and player.focus_id == kimlik():
		basinda = true
	if not basinda:
		if civata != null:
			civata.adim(delta, false, false)
		hud.set_red_progress(0.0)
		return
	_dur(g, delta)
	var vida: float = 1.0 if civata == null else float(civata.don) / civata.tur
	hud.set_red_progress((sira + 0.4 * vida + 0.6 * k) / isler.size() + 0.01, tr(ayar.get("cubuk", "UI_QTE5_BAR")))
	if civata != null:
		if civata.adim(delta, tut, yeni) > 0:
			player.shake(0.05)
			_gevsek = civata.gevsek()
		if civata.hazir():
			civata.birak()
			civata = null
			Audio.sfx("kapi_demir", -3.0, 0.87)      # ağır demir gıcırdayıp ayrılır
			Audio.sfx("door_metal", -17.0, 0.7)
		_yaz()
		return
	if not tut:
		return
	var once := k
	k = minf(1.0, k + delta * _hazir / float(g["sure"]))
	(g["f"] as Callable).call(k)
	adim.emit(str(g.get("ad", "")), once, k)
	if k >= 1.0:
		is_bitti.emit(g)
		sira += 1
		if sira < isler.size():
			_basla()
		else:
			_kapat()


## Ayaklar işin başına kayar, göz parçayı izler (fareyi oynatan kendi bakar), iki el parçada
func _dur(g: Dictionary, delta: float) -> void:
	var t := host.global_transform
	var p: Vector3 = player.global_position
	var e: Array = (g["el"] as Callable).call(k) if civata == null and g.has("el") else []
	var egil: float = g.get("comel", 0.0)
	if civata == null and g.has("egil"):      # yere inen parçayla birlikte çömelir
		egil = (g["egil"] as Callable).call(k)
	elif civata == null and g.get("civata") != null:
		egil = 0.0
	var ayak := p
	_hazir = 1.0
	if g.has("dur"):
		ayak = t * ((g["dur"] as Callable).call(k) as Vector3)
	var goz_h: float = player.eye_rest - egil
	if not e.is_empty():
		var y := _yanas(Vector3(ayak.x, p.y + goz_h, ayak.z), t * (((e[0] as Vector3) + (e[1] as Vector3)) * 0.5), p.y)
		ayak = y
		goz_h = y.y - p.y
	if g.has("dur") or not e.is_empty():
		var y := Vector2(p.x, p.z).move_toward(Vector2(ayak.x, ayak.z), delta * ADIM_HIZ)
		player.global_position = Vector3(y.x, p.y, y.y)
		player.velocity = Vector3(0, player.velocity.y, 0)
		_hazir = smoothstep(0.50, 0.15, y.distance_to(Vector2(ayak.x, ayak.z)))
	player.eye_height = lerpf(player.eye_height, goz_h, clampf(delta * 6.0, 0.0, 1.0))
	var cam: Camera3D = player.camera
	var fare := Input.get_last_mouse_velocity().length() > 25.0 or Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)).length() > 0.25
	if not fare and (civata != null or g.has("bak")):
		var bak: Vector3 = (g["civata"] as Transform3D).origin if civata != null else (g["bak"] as Callable).call(k)
		var to := t * bak - cam.global_position
		var yat := atan2(-to.x, -to.z)
		var dik := atan2(to.y, Vector2(to.x, to.z).length())
		if not e.is_empty():      # eller bakışın altında ve ortasında: kadrajdan (ve kolun kutusundan) çıkmasın
			var o := t * (((e[0] as Vector3) + (e[1] as Vector3)) * 0.5) - cam.global_position
			var el_dik := atan2(o.y, Vector2(o.x, o.z).length())
			dik = clampf(dik, el_dik + EL_ACI.x, el_dik + EL_ACI.y)
			if Vector2(o.x, o.z).length() > 0.25:
				yat = atan2(-o.x, -o.z) + clampf(angle_difference(atan2(-o.x, -o.z), yat), -0.22, 0.22)
		var w := clampf(delta * (4.5 if e.is_empty() else 8.0), 0.0, 1.0)
		player.rotation.y = lerp_angle(player.rotation.y, yat, w)
		cam.rotation.x = lerpf(cam.rotation.x, clampf(dik, -1.2, 1.1), w)
	var by := cam.global_basis.inverse()
	if civata != null:
		var s: Array = civata.sap()
		_el_ver(cam.to_local(civata.global_position + cam.global_basis * Vector3(-0.17, -0.05, 0.02)), Vector3.RIGHT, cam.to_local(s[0]), by * (s[1] as Vector3))
	elif not e.is_empty():
		var sol: Vector3 = (by * (t.basis * (e[2] as Vector3))).normalized()
		var sag := sol
		if e.size() > 3:
			sag = (by * (t.basis * (e[3] as Vector3))).normalized()
		else:      # tek sap: sağ avuç alttan tutuyordu
			var sap: Vector3 = (e[2] as Vector3).normalized()
			if sap.dot(_son_sap) < 0.7:
				_basparmak = Vector2(1.0 if sol.dot(Vector3(0.7, 1.0, 0.0)) >= 0.0 else -1.0, 1.0 if sol.dot(Vector3(-0.7, 1.0, 0.0)) >= 0.0 else -1.0)
			_son_sap = sap
			sag = sol * _basparmak.y
			sol *= _basparmak.x
		var l := cam.to_local(t * (e[0] as Vector3))
		var r := cam.to_local(t * (e[1] as Vector3))
		var acik := maxf(l.distance_to(l.clamp(KUTU.position, KUTU.end)), r.distance_to(r.clamp(KUTU.position, KUTU.end)))
		# Göz ellere yetişene dek parça ağırdan alır; yetişemediği yerde iş takılı kalmaz (en çok BEKLE_SN)
		_geri = minf(BEKLE_SN, _geri + delta) if acik > 0.15 else maxf(0.0, _geri - delta)
		_hazir *= lerpf(1.0, 0.1, smoothstep(0.12, 0.45, acik) * smoothstep(BEKLE_SN, BEKLE_SN * 0.5, _geri))
		_el_ver(l, sol, r, sag)


## Gözün yeri: istenen yerden ellerin ortasına ERIM'den uzaksa oraya yanaşır; göz yukarı çıkamadığında ayak daha çok sokulur
func _yanas(goz: Vector3, el: Vector3, yer: float) -> Vector3:
	var v := el - goz
	if v.length() <= ERIM:
		return goz
	var en_ust := maxf(goz.y, yer + player.eye_rest)
	var s := goz + v.normalized() * (v.length() - ERIM)
	s.y = clampf(s.y, yer + GOZ_EN_AZ, en_ust)
	var dy := el.y - s.y
	var uzak := sqrt(maxf(ERIM * ERIM - dy * dy, 0.09))      # en az 30 cm: parçanın içine girilmez
	var yon := Vector3(v.x, 0, v.z)
	yon = yon.normalized() if yon.length() > 0.05 else -(player as Node3D).global_basis.z
	return Vector3(el.x, s.y, el.z) - yon * uzak


## Eller sapın üstünde, onunla gider (Player.tutan_el). Kol boyundan öteye uzanmaz
func _el_ver(l: Vector3, l_ek: Vector3, r: Vector3, r_ek: Vector3) -> void:
	player.iki_tut(l.limit_length(KOL), l_ek, r.limit_length(KOL), r_ek)
