extends Node3D
## Yüzme (tek yer): oyuncu suda yüzerken (Player.floating) kollar, baş, su, ekran ve ses. Player kendisi kurar; Bölüm 2, 17,
## 18, 44b, açık dünyanın kayığı (kayik_yol) aynısını kullanır. Hız, nefes, süre ve yön bölümündür: burası yalnız gösterir.
##   dururken   su çırpma: iki el suyun altında açılıp kapanır, beden dalgayla iner çıkar
##   ilerlerken kulaç: el sudan çıkar, uzanır, suya girer, çeker; hızlıyken (hiz > esik) sık ve sıçratan stil
##   dalışta    kurbağalama; eller ve ağızdan kabarcık
## Bölümün verdiği: Player.su_y (su yüzü, dünya; yoksa gözün 22 cm altı) · nefes (0..1) · esik (hızlı stil sınırı, m/sn).
## kuru_el: bu eşya eldeyse ("phone" gibi) sağ el onu suyun üstünde tutar, yalnız sol kol çeker (44b: sarnıçta telefon feneri).
## Yüzen kişiler (17, 17O, 33O, 38O denizcileri) için: Yuzme.yuzucu(kisi, su_y).

const SES_K := "kurek"
const PUSULA := Vector3(1, 0, 1)

## Kulacın noktaları (sağ kol): [an, el(x dışa, y sudan yukarı, z öne −), dirsek, yuvarlanma, bilek, parmak]
const KULAC := [
	[0.00, Vector3(0.15, 0.03, -0.58), Vector3(0.31, 0.13, -0.32), -12.0, -7.0, -7.0],
	[0.07, Vector3(0.14, -0.05, -0.65), Vector3(0.28, 0.03, -0.36), -6.0, -4.0, -9.0],
	[0.20, Vector3(0.17, -0.10, -0.64), Vector3(0.27, -0.03, -0.32), 0.0, -10.0, -10.0],
	[0.34, Vector3(0.22, -0.25, -0.50), Vector3(0.34, -0.07, -0.30), 6.0, -16.0, -12.0],
	[0.48, Vector3(0.22, -0.36, -0.20), Vector3(0.42, -0.14, -0.08), 8.0, -8.0, -12.0],
	[0.60, Vector3(0.32, -0.22, 0.10), Vector3(0.47, -0.02, 0.12), 4.0, 6.0, -16.0],
	[0.69, Vector3(0.43, 0.03, 0.06), Vector3(0.51, 0.22, 0.08), 0.0, -20.0, -26.0],
	[0.80, Vector3(0.46, 0.11, -0.18), Vector3(0.55, 0.30, -0.02), 0.0, -26.0, -30.0],
	[0.91, Vector3(0.31, 0.13, -0.43), Vector3(0.47, 0.25, -0.20), -8.0, -13.0, -14.0],
]
## Dalışta kurbağalama (iki kol birlikte; kameranın yerelinde)
const KURBAGA := [
	[0.00, Vector3(0.07, -0.15, -0.64), Vector3(0.19, -0.25, -0.38), -14.0, 0.0, -8.0],
	[0.20, Vector3(0.09, -0.15, -0.63), Vector3(0.21, -0.25, -0.37), 10.0, 0.0, -8.0],
	[0.42, Vector3(0.33, -0.14, -0.50), Vector3(0.36, -0.26, -0.24), 34.0, -6.0, -10.0],
	[0.58, Vector3(0.36, -0.25, -0.32), Vector3(0.45, -0.23, -0.10), 20.0, -14.0, -12.0],
	[0.74, Vector3(0.13, -0.29, -0.31), Vector3(0.31, -0.36, -0.13), -38.0, -6.0, -14.0],
	[0.88, Vector3(0.06, -0.21, -0.46), Vector3(0.21, -0.32, -0.24), -30.0, 0.0, -10.0],
]
const MERCEK := 0.16          # su çizgisi: ekranın yarı boyu bu kadar metreye karşılık gelir (göz suya bu kadar yaklaşınca görünür)
const IZ_N := 72              # su yüzündeki köpük, halka ve V dalgası parçaları (tek çizim)
const IZ_TUR := 16.0          # izlerin saati (yarım duyarlıklı veride kalsın diye döner)

var p: Player
var nefes := 1.0
var esik := 2.6
var su_y := 0.0
var kuru_el := ""

const KURU_Y := 0.13          # kuru elin sudan yüksekliği (m)

var _acik := false
var _el_k := 0.0              # kollar bizde mi (0: oyuncunun kendi duruşu)
var _w := Vector3(1, 0, 0)    # su çırpma, kulaç, kurbağalama payı
var _faz := 0.0
var _kfaz := 0.0
var _cirp := 0.0
var _t := 0.0
var _hiz := 0.0
var _ham := 0.2               # gözün sudan yüksekliği (oynatmasız)
var _hiz_v := Vector3.ZERO
var _once := Vector3.INF
var _altta := false
var _islak := 0.0
var _dal := 0.0               # göz bir an suya iner
var _dal_t := 3.0
var _tut := ""                # sağ elin yüzmeden önceki tutuşu
var _sag_gizli := false
var _bitis := 0.0
var _kabar := 0.0
var _iz_yol := 0.0
var _halka_t := 0.0
var _cal_t := 0.0
var _suda := [false, false]
var _kollar: Array = []       # [{node, rig, yan, kap: [], kabuk, alt}]
var _yenile := 0.0
var _iz: MultiMeshInstance3D
var _iz_m: ShaderMaterial
var _iz_i := 0
var _iz_son: PackedFloat32Array
var _saat := 0.0
var _ekran: ColorRect
var _ekran_m: ShaderMaterial
var _damla := 0.0
var _zar := 0.0
var _altta_k := 0.0
var _sicra: Array = []        # iki elin damla demeti
var _sizan: Array = []        # iki koldan sızan su
var _ayak: CPUParticles3D
var _solunum: AudioStreamPlayer
var _solunum_t := 0.0
var _parlak := 1.0
static var _egri := {}


func _init(oyuncu: Player) -> void:
	p = oyuncu
	name = "Yuzme"
	top_level = true
	process_priority = 50        # oyuncudan sonra, kol iskeletinden (HandRig: 100) önce


func _ready() -> void:
	_kur()


## Hareket ayarları kısıksa: baş az oynar, su çizgisi ekrana çıkmaz, damla az
func _hareket() -> float:
	return 1.0 if HareketHis.acik() and GameState.settings.get("sway", true) else 0.0


func _sessiz() -> bool:
	return GameState.autotest and not GameState.pace


# ================================================================ açılış, kapanış

func _basla() -> void:
	_acik = true
	_once = Vector3.INF
	_bitis = 0.0
	_faz = 0.92
	su_y = p.su_y if p.su_y != INF else p.global_position.y + p.eye_height - 0.22
	_islak = 1.0
	_dal_t = randf_range(2.0, 3.5)
	_suda = [false, false]
	if p.rig and p.rig.palm:
		_tut = p.rig.grip
	_kol_bul()
	_elde_yazisi(false)


## Yüzerken iki el boştur: sağ üstteki "Elde: Telsiz-Kumanda" yazısı kalkar, çıkınca gelir
func _elde_yazisi(gor: bool) -> void:
	var h := get_tree().get_first_node_in_group("hud") as Hud
	if h and h._held_label:
		h._held_label.visible = gor and h._bag_strip.visible


func _bitti() -> void:
	_acik = false
	_elde_yazisi(true)
	_bitis = 24.0
	nefes = 1.0
	p.his.ek_y = 0.0
	p.his.ek_yatis = 0.0
	if p.rig and p.rig.palm and _tut != "":
		p.rig.pose(_tut)
	if p.free_rig and p.free_rig.palm:
		p.free_rig.palm.rotation_degrees = Vector3.ZERO
	if _sag_gizli and p.hand and not p._hand_shown:
		p.hand.visible = false
	_sag_gizli = false
	_el_k = 0.0
	for s: CPUParticles3D in _sizan:
		s.emitting = false
	if _solunum:
		_solunum.stop()


func _process(delta: float) -> void:
	if p == null or p.camera == null or not p.is_inside_tree():
		return
	if p.floating != _acik:
		if p.floating:
			_basla()
		else:
			_bitti()
	if not _acik and _bitis <= 0.0:
		return
	var d := minf(delta, 0.1)
	_t += d
	_saat = fmod(_saat + d, IZ_TUR)
	_iz_m.set_shader_parameter("simdi", _saat)
	_iz_sil()
	_yenile -= d
	if _yenile <= 0.0:
		_yenile = 0.5
		_kol_bul()
		_parlak = lerpf(0.34, 1.0, Flame._day)
		_iz_m.set_shader_parameter("gun", _parlak)
		if _acik:
			_elde_yazisi(false)
	if not _acik:
		_bitis -= d
		_islak = clampf(_bitis / 16.0, 0.0, 1.0)
		_damla = move_toward(_damla, 0.0, d * 0.4)
		_zar = move_toward(_zar, 0.0, d * 1.5)
		_ekran_yaz(9.0, 0.0)
		_malzeme_yaz()
		if _bitis <= 0.0:
			_kaplama_kaldir()
			_ekran.visible = false
		return
	if p.su_y != INF:
		su_y = p.su_y
	_yuz(d)


# ================================================================ yüzüş

func _yuz(d: float) -> void:
	var cam := p.camera
	var hk := _hareket()
	# Hız: oyuncuyu bölüm (tween), Player ya da kayik_yol taşır; konumdan ölçülür
	var gp := p.global_position
	if _once != Vector3.INF:
		var v := (gp - _once) * PUSULA / maxf(d, 0.001)
		if v.length() > 20.0:
			v = Vector3.ZERO      # ışınlanma
		_hiz_v = _hiz_v.lerp(v, clampf(d * 7.0, 0.0, 1.0))
	_once = gp
	_hiz = _hiz_v.length()
	var ileri := -cam.global_basis.z * PUSULA
	ileri = ileri.normalized() if ileri.length() > 0.05 else -p.global_basis.z
	var on := _hiz_v.dot(ileri)
	# Göz suyun ne kadar üstünde (kendi oynatmamız hariç)
	var ham := gp.y + p.eye_height - su_y
	_ham = ham
	var dalista := ham < -0.12
	var yuzuyor := on > 0.55 and not dalista
	var hizli := _hiz > esik and yuzuyor
	var hedef := Vector3(0, 0, 1) if dalista else (Vector3(0, 1, 0) if yuzuyor else Vector3(1, 0, 0))
	_w = _w.lerp(hedef, 1.0 - exp(-d * 6.5))
	var tempo := 0.0
	if yuzuyor:
		tempo = 0.34 + 0.18 * _hiz + (0.16 if hizli else 0.0)
	var eski := _faz
	_faz = fmod(_faz + tempo * d, 1.0)
	_cirp += d * (2.5 + minf(_hiz, 2.0) * 0.9 + (1.0 - nefes) * 1.2)
	var kesk := _kfaz
	if dalista:
		_kfaz = fmod(_kfaz + d * 0.78, 1.0)
	else:
		_kfaz = 0.1
	# Baş: dalgayla iner çıkar, her kulaçta yükselir ve çeken kola yatar; arada bir dalga gözü yalar
	_dal_t -= d
	if _dal_t <= 0.0 and not dalista:
		_dal_t = randf_range(2.4, 4.2) if hizli else (randf_range(4.0, 6.5) if yuzuyor else randf_range(6.0, 10.0))
		_dal = 1.0
	_dal = maxf(0.0, _dal - d / (0.75 if hizli else 1.05))
	var yuk := 0.2 * _w.x + 0.165 * _w.y + 0.2 * _w.z
	var salin := 0.03 * sin(_t * 1.35) + 0.016 * sin(_t * 2.3 + 1.0)
	salin += (0.016 * _w.y * sin(TAU * (_faz * 2.0 + 0.1)) + 0.012 * _w.x * sin(_cirp * 2.0)) * hk
	salin -= 0.1 * sin(PI * _dal) * hk
	var goz := clampf(yuk + salin * lerpf(0.5, 1.0, hk), 0.06, 0.32)
	var su_ustu := smoothstep(0.02, 0.18, ham)
	p.his.ek_y = lerpf(p.his.ek_y, clampf(goz - ham, -0.24, 0.1) * su_ustu * (1.0 - smoothstep(0.45, 0.7, ham)), clampf(d * 9.0, 0.0, 1.0))
	var yat := (0.012 + 0.018 * hk) * sin(_t * 1.1) * (1.0 - _w.y) + 0.042 * hk * _w.y * (1.3 if hizli else 1.0) * sin(TAU * _faz)
	p.his.ek_yatis = lerpf(p.his.ek_yatis, yat, clampf(d * 8.0, 0.0, 1.0))
	var h := cam.global_position.y - su_y
	_su_gecis(h, d, ileri)
	_kol_sur(d, ileri, hizli)
	# Olaylar: el suya girer, sudan çıkar
	if yuzuyor:
		for i in 2:
			var a := fmod(eski + 0.5 * i, 1.0)
			var b := fmod(_faz + 0.5 * i, 1.0)
			if b < a - 0.5:
				_el_girdi(1 - i, ileri, hizli)
			elif a < 0.66 and b >= 0.66:
				_el_cikti(1 - i)
	elif dalista:
		if kesk < 0.3 and _kfaz >= 0.3:
			_ses(-25.0, 0.55)
			for k: Dictionary in _kollar:
				_kabarcik((k["node"] as Node3D).global_position, 0.25, 7)
	_izler(d, ileri, dalista, hizli)
	_nefes_ses(d, hizli)
	_damla = move_toward(_damla, 0.16 if not dalista else 0.0, d * 0.22)
	_zar = move_toward(_zar, 0.0, d * 1.3)
	_ekran_yaz(h, float(p.his.ek_yatis))
	_malzeme_yaz()


## Göz suyun altına ya da üstüne geçti: çıkışta ekrandan su süzülür, damlalar kalır; altta ağızdan kabarcık çıkar
func _su_gecis(h: float, d: float, ileri: Vector3) -> void:
	var alt := h < -0.02
	if alt != _altta:
		_altta = alt
		if alt:
			_kabar = 0.0
			_kabarcik(p.camera.global_position + ileri * 0.35 + Vector3(0, -0.12, 0), 0.5, 18)
		else:
			_zar = 1.0
			_damla = 1.0
	if _altta:
		_kabar -= d
		if _kabar <= 0.0:
			_kabar = randf_range(0.7, 1.1)
			_kabarcik(p.camera.global_position + p.camera.global_basis * Vector3(0.05, -0.16, -0.32), 0.3, 9)
	elif h < 0.1:
		_damla = maxf(_damla, 0.55)
	_altta_k = move_toward(_altta_k, 1.0 if _altta else 0.0, d * 5.0)


# ================================================================ kollar

## Kollar bizde mi: oyuncu bir şeye tutunurken, savrulurken, eşya gösterirken kendi duruşunda kalır
func _serbest() -> bool:
	return _ham < 0.6 and not p._grab and p._flail_t <= 0.0 and p.free_hold == Vector3.INF and p._both_r == Vector3.INF \
			and not is_instance_valid(p._prop_item) and p.ladder == null and p._balance == INF \
			and not (p._hand_tween and p._hand_tween.is_running())


## Sağ elde ıslanmaması gereken eşya var mı. Player bunu sorar: yüzerken eli dolu eşya cebe giriyor, bu tutuş hiç çalışmıyordu
func kuru_elde() -> bool:
	return kuru_el != "" and p._hand_shown and p.held_item() == kuru_el


func _kuru() -> bool:
	return kuru_elde() and p._stow_n == 0


## Kuru el oyuncunun her günkü tutuşunda kalır (eşya düzgün durur), yalnız suyun üstüne kaldırılır; dalışta göz hizasında
func _kuru_tut(nd: Node3D, k: float) -> void:
	_tut = p.rig.grip
	var g := nd.global_position
	var y := su_y + KURU_Y + 0.02 * sin(_t * 1.35)
	if _altta or g.y >= y:
		return
	nd.global_position = g + Vector3(0, (y - g.y) * k, 0)
	# Yalnız el kalkınca kol gövdesiyle göz hizasına çıkıyor, kolluğun içi kapkara bir yuvarlak görünüyordu: kol omuzdan kalkar
	var omuz := Vector3(-p.FREE_SHOULDER.x, p.FREE_SHOULDER.y, p.FREE_SHOULDER.z)
	var q := Quaternion((p._hand_base - omuz).normalized(), (nd.position - omuz).normalized()) * Quaternion.from_euler(p._hand_rot_base * (PI / 180.0))
	nd.quaternion = nd.quaternion.slerp(q, k)


func _kol_sur(d: float, ileri: Vector3, hizli: bool) -> void:
	var on_k := _el_k
	_el_k = move_toward(_el_k, 1.0 if _serbest() else 0.0, d * 4.0)
	if _el_k <= 0.0:
		if on_k > 0.0 and p.rig and p.rig.palm and _tut != "":
			p.rig.pose(_tut)
		return
	if p.hand and not p.hand.visible:
		p.hand.visible = true
		_sag_gizli = true
	var cam := p.camera
	var cx := cam.global_transform
	var yan := ileri.cross(Vector3.UP).normalized()
	var govde := Basis(yan, Vector3.UP, -ileri)
	var taban := Vector3(cx.origin.x, minf(su_y, cx.origin.y + 0.05), cx.origin.z)      # dalarken kollar yüzde kalmasın
	var k := _el_k * _el_k * (3.0 - 2.0 * _el_k)
	var kuru := _kuru()
	for kol: Dictionary in _kollar:
		var s: float = kol["yan"]
		if kuru and s > 0.0:
			_kuru_tut(kol["node"], k)
			(_sizan[1] as CPUParticles3D).emitting = false
			continue
		var ku := _ornek("kulac", KULAC, fmod(_faz + (0.0 if s > 0.0 else 0.5), 1.0))
		var kb := _ornek("kurbaga", KURBAGA, _kfaz)
		# Su çırpma: avuçlar suyun hemen altında dışa ve içe süpürür (sekiz çizer)
		var a := _cirp + (0.35 if s > 0.0 else 0.0)
		var g := 1.0 + minf(_hiz, 1.6) * 0.25
		var cb := [Vector3(0.235 + 0.105 * g * sin(a), -0.04 + 0.028 * cos(a * 2.0), -0.60 + 0.05 * g * cos(a)),
			Vector3(0.34 + 0.03 * sin(a), -0.13, -0.30), 26.0 * cos(a), 2.0 + 8.0 * sin(a * 2.0), -11.0]
		var el := Vector3.ZERO
		var dir := Vector3.ZERO
		for q: Array in [[cb, _w.x, false], [ku, _w.y, false], [kb, _w.z, true]]:
			var w: float = q[1]
			if w < 0.001:
				continue
			var e: Vector3 = q[0][0]
			var dr: Vector3 = q[0][1]
			e.x *= s
			dr.x *= s
			if q[2]:
				el += (cx * e) * w
				dir += (cx * dr) * w
			else:
				el += (taban + govde * e) * w
				dir += (taban + govde * dr) * w
		var roll: float = (cb[2] * _w.x + ku[2] * _w.y + kb[2] * _w.z)
		var bilek: float = (cb[3] * _w.x + ku[3] * _w.y + kb[3] * _w.z)
		var parmak: float = (cb[4] * _w.x + ku[4] * _w.y + kb[4] * _w.z)
		var yon := (el - dir).normalized()
		var ust := (Vector3.UP + ileri * 0.55 * _w.y).normalized() if _w.z < 0.5 else cx.basis.y
		if absf(yon.dot(ust)) > 0.985:
			ust = ileri
		var bs := Basis.looking_at(yon, ust) * Basis(Vector3(0, 0, 1), deg_to_rad(roll * s))
		var nd: Node3D = kol["node"]
		var rg: HandRig = kol["rig"]
		var ofs := rg.position if s < 0.0 else Vector3.ZERO
		var yerel := cx.affine_inverse() * Transform3D(bs, el - bs * ofs)
		nd.position = nd.position.lerp(yerel.origin, k)
		nd.quaternion = nd.quaternion.slerp(yerel.basis.get_rotation_quaternion(), k)
		if rg.palm:
			if s > 0.0:
				rg.position = Vector3.ZERO
				rg.rotation = Vector3.ZERO
			rg.curl(parmak)
			rg.palm.rotation_degrees = Vector3(bilek * k, 0, 0)
		var i := 0 if s < 0.0 else 1
		var kur := nd.global_position.y > su_y + 0.015
		var sz: CPUParticles3D = _sizan[i]
		sz.global_position = nd.global_position - yon * 0.08
		var aksin: bool = kur and _w.y > 0.4 and not _altta
		if sz.emitting != aksin:
			sz.emitting = aksin


## Kapalı eğride (an 0..1) yumuşak ara nokta (Hermite)
static func _ornek(ad: String, yol: Array, t: float) -> Array:
	var n := yol.size()
	var i := n - 1
	for k in n:
		if float(yol[k][0]) > t:
			i = k - 1
			break
	i = posmod(i, n)
	var id: Array = _egri.get(ad, [])
	if id.is_empty():
		for k in n:
			var a: Array = yol[posmod(k - 1, n)]
			var b: Array = yol[(k + 1) % n]
			var dt := fposmod(float(b[0]) - float(a[0]), 1.0)
			var m: Array = []
			for c in range(1, 6):
				m.append((b[c] - a[c]) / dt)
			id.append(m)
		_egri[ad] = id
	var p0: Array = yol[i]
	var p1: Array = yol[(i + 1) % n]
	var h := fposmod(float(p1[0]) - float(p0[0]), 1.0)
	var u := fposmod(t - float(p0[0]), 1.0) / h
	var u2 := u * u
	var u3 := u2 * u
	var o: Array = []
	for c in 5:
		o.append(p0[c + 1] * (2.0 * u3 - 3.0 * u2 + 1.0) + id[i][c] * (h * (u3 - 2.0 * u2 + u)) + p1[c + 1] * (3.0 * u2 - 2.0 * u3) + id[(i + 1) % n][c] * (h * (u3 - u2)))
	return o


func _kol_bul() -> void:
	var yeni: Array = []
	for q: Array in [[p.free_hand, p.free_rig, -1.0], [p.hand, p.rig, 1.0]]:
		var nd := q[0] as Node3D
		var rg := q[1] as HandRig
		if nd == null or rg == null:
			continue
		var kol := {"node": nd, "rig": rg, "yan": q[2], "kap": []}
		for e: Dictionary in _kollar:
			if e["yan"] == q[2] and e["rig"] == rg:
				kol = e
		for m in rg.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.has_meta("yuzme_kap") or not mi.is_visible_in_tree() or not mi.has_meta("birlik_yok"):
				continue
			mi.set_meta("yuzme_kap", true)
			var kum := ShaderMaterial.new()
			kum.shader = _golge("islak")
			kum.render_priority = -1
			var su := ShaderMaterial.new()
			su.shader = _golge("alt")
			var asil := mi.get_active_material(0) as BaseMaterial3D
			if asil:
				su.set_shader_parameter("renk", asil.albedo_color)
				if asil.albedo_texture:
					su.set_shader_parameter("doku", asil.albedo_texture)
			var on := ShaderMaterial.new()
			on.shader = _golge("on")
			su.render_priority = 1
			on.next_pass = su
			kum.next_pass = on
			mi.material_overlay = kum
			(kol["kap"] as Array).append([mi, kum, su, on])
		yeni.append(kol)
	_kollar = yeni


func _malzeme_yaz() -> void:
	for kol: Dictionary in _kollar:
		var nd: Node3D = kol["node"]
		var g := nd.global_transform
		for k: Array in kol["kap"]:
			if not is_instance_valid(k[0]):
				continue
			var kum: ShaderMaterial = k[1]
			kum.set_shader_parameter("islak", _islak * (1.0 - 0.85 * _altta_k))      # suyun altında ıslak parıltı olmaz
			kum.set_shader_parameter("el", g.origin)
			kum.set_shader_parameter("yon", g.basis.z)
			kum.set_shader_parameter("gun", _parlak)
			var su: ShaderMaterial = k[2]
			su.set_shader_parameter("su_y", su_y if _acik and not _altta else -1.0e6)
			(k[3] as ShaderMaterial).set_shader_parameter("su_y", su_y if _acik and not _altta else -1.0e6)
			su.set_shader_parameter("gun", _parlak)


func _kaplama_kaldir() -> void:
	for kol: Dictionary in _kollar:
		for k: Array in kol["kap"]:
			if is_instance_valid(k[0]):
				(k[0] as MeshInstance3D).material_overlay = null
				(k[0] as MeshInstance3D).remove_meta("yuzme_kap")
	_kollar.clear()


# ================================================================ su: sıçrama, köpük, iz, V dalgası

func _el_yeri(i: int) -> Vector3:
	var nd: Node3D = p.free_hand if i == 0 else p.hand
	return nd.to_global(Vector3(0, 0, -0.12)) if nd else p.camera.global_position


func _el_girdi(i: int, ileri: Vector3, hizli: bool) -> void:
	if _el_k < 0.5 or (i == 1 and _kuru()):
		return
	var e := _el_yeri(i)
	e.y = su_y
	var s: CPUParticles3D = _sicra[i]
	s.global_position = e + Vector3(0, 0.015, 0)
	s.amount = 54 if hizli else 30
	s.initial_velocity_max = 2.1 if hizli else 1.35
	s.direction = Vector3(ileri.x * 0.35, 1.0, ileri.z * 0.35)
	s.restart()
	_iz_ekle(e, 1.0, 0.09, 0.34 if hizli else 0.26, 1.5, 0.95 if hizli else 0.8)
	_iz_ekle(e, 0.0, 0.07, 0.62, 1.1, 0.75)
	_ses(-17.5 if hizli else -21.0, randf_range(1.45, 1.75) if hizli else randf_range(1.7, 2.05))
	if hizli:
		_damla = maxf(_damla, 0.42)


func _el_cikti(i: int) -> void:
	if _el_k < 0.5 or (i == 1 and _kuru()):
		return
	var nd: Node3D = p.free_hand if i == 0 else p.hand
	var e := nd.global_position
	e.y = su_y
	_iz_ekle(e, 0.0, 0.08, 0.45, 0.9, 0.5)


func _izler(d: float, ileri: Vector3, dalista: bool, hizli: bool) -> void:
	if dalista or _ham > 0.6:      # suyun altında ya da sudan çekiliyor
		return
	var g := p.global_position
	var at := Vector3(g.x, su_y, g.z)
	var yan := ileri.cross(Vector3.UP).normalized()
	if _hiz > 0.45:
		var yon := _hiz_v.normalized()
		var ys := yon.cross(Vector3.UP).normalized()
		_iz_yol += _hiz * d
		while _iz_yol > 0.3:
			_iz_yol -= 0.3
			# V dalgası: göğsün önünden iki yana açılan sırtlar; art arda gelen parçalar tek çizgi olur
			var ac := atan2(-yon.x, -yon.z)
			for s: float in [-1.0, 1.0]:
				_iz_ekle(at + yon * 0.42 + ys * s * 0.16, 2.0, 0.34, 0.34, 2.4, 0.5 if hizli else 0.38, ac + s * 0.33, s * 0.30 * minf(_hiz, 3.0) * 0.5, ys)
			# Arkada köpüklü iz (ayak çırpışı)
			var bk := at - yon * randf_range(0.7, 1.0) + ys * randf_range(-0.16, 0.16)
			_iz_ekle(bk, 1.0, 0.16, 0.52, 2.6, 0.7 if hizli else 0.42)
		_cal_t -= d
		if _cal_t <= 0.0:
			_cal_t = 0.24 if hizli else 0.5
			_ayak.global_position = at - yon * 0.95
			_ayak.amount = 26 if hizli else 9
			_ayak.restart()
	else:
		_halka_t -= d
		if _halka_t <= 0.0:
			_halka_t = randf_range(0.55, 0.85)
			var s := 1.0 if randf() < 0.5 else -1.0
			_iz_ekle(at + ileri * 0.45 + yan * s * 0.3, 0.0, 0.12, 0.7, 1.7, 0.42)
			_iz_ekle(at + ileri * 0.1, 0.0, 0.3, 1.5, 2.4, 0.34)
			_cal_t -= 1.0
			if _cal_t <= 0.0:
				_cal_t = randf_range(1.0, 3.0)
				_ses(-29.0, randf_range(0.95, 1.3))


## Su yüzüne bir parça koyar. tur: 0 halka, 1 köpük, 2 V sırtı. r0 → r1 boyu, omur sn, guc saydamlık, aci yatay dönüş,
## kay: parçanın yana (yk) kayma hızı
func _iz_ekle(yer: Vector3, tur: float, r0: float, r1: float, omur: float, guc: float, aci := INF, kay := 0.0, yk := Vector3.ZERO) -> void:
	var mm := _iz.multimesh
	var i := _iz_i
	_iz_i = (_iz_i + 1) % IZ_N
	var b := Basis(Vector3.UP, aci if aci != INF else randf() * TAU)
	mm.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(r0, 1.0, r0)), Vector3(yer.x, su_y, yer.z)))
	var yl := b.inverse() * yk
	mm.set_instance_color(i, Color(r1 / r0 / 16.0, guc, yl.x * kay * 0.1 + 0.5, yl.z * kay * 0.1 + 0.5))
	mm.set_instance_custom_data(i, Color(_saat, omur, randf(), tur))
	_iz_son[i] = omur


func _iz_sil() -> void:
	var d := get_process_delta_time()
	for i in IZ_N:
		if _iz_son[i] > 0.0:
			_iz_son[i] -= d
			if _iz_son[i] <= 0.0:
				_iz.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


func _kabarcik(yer: Vector3, sure: float, n: int) -> void:
	Vfx.bubbles(self, yer, sure, clampf(su_y - yer.y, 0.4, 2.0), n)


# ================================================================ ses

func _ses(db: float, perde: float) -> void:
	if not _sessiz():
		Audio.sfx(SES_K, db + 5.0, lerpf(1.0, perde, 0.35))


## Soluk: ıslık gibi değil, kısık rüzgâr sesi (var olan whoosh_fly) alıp verme biçiminde açılıp kapanır. Nefes azaldıkça sık
## ve belirgin; dinlenmişken yalnız hızlı stilde duyulur.
func _nefes_ses(d: float, hizli: bool) -> void:
	if _sessiz():
		return
	var yorgun := clampf(1.0 - nefes, 0.0, 1.0)
	_solunum_t = fmod(_solunum_t + d * (0.42 + 0.85 * yorgun + (0.2 if hizli else 0.0)), 1.0)
	var guc := clampf(yorgun * 1.35 + (0.25 if hizli else 0.0), 0.0, 1.0)
	if _altta or guc < 0.12:
		if _solunum and _solunum.playing:
			_solunum.stop()
		return
	if _solunum == null:
		var s := load("res://assets/audio/sfx/whoosh_fly.ogg") as AudioStream
		if s == null:
			return
		s = s.duplicate()
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		_solunum = AudioStreamPlayer.new()
		_solunum.stream = s
		_solunum.bus = "SFX"
		add_child(_solunum)
	if not _solunum.playing:
		_solunum.play(randf())
	var al := _solunum_t < 0.42
	var z := sin(PI * (_solunum_t / 0.42 if al else clampf((_solunum_t - 0.48) / 0.44, 0.0, 1.0)))
	_solunum.pitch_scale = 1.75 if al else 1.25
	_solunum.volume_db = linear_to_db(maxf(0.0005, z * z * guc)) - 23.0


# ================================================================ ekran

func _ekran_yaz(h: float, yatis: float) -> void:
	var hk := _hareket()
	# Su çizgisi ekranın alt kenarından kaç pay yukarıda (0: yok)
	var cz := clampf((MERCEK - h) / (2.0 * MERCEK), 0.0, 1.0) if hk > 0.0 and not _altta and h < MERCEK else 0.0
	var dm := _damla * lerpf(0.3, 1.0, hk)
	var kn := smoothstep(0.42, 0.05, nefes) * (0.75 + 0.25 * sin(_solunum_t * TAU)) if _acik else 0.0
	var gor := cz > 0.004 or dm > 0.02 or _zar > 0.02 or kn > 0.02 or _altta_k > 0.02
	if _sessiz() and GameState.autotest:
		gor = false
	_ekran.visible = gor
	if not gor:
		return
	_ekran_m.set_shader_parameter("zaman", _t)
	_ekran_m.set_shader_parameter("cizgi", cz)
	_ekran_m.set_shader_parameter("egim", -yatis)
	_ekran_m.set_shader_parameter("damla", dm)
	_ekran_m.set_shader_parameter("zar", _zar * lerpf(0.4, 1.0, hk))
	_ekran_m.set_shader_parameter("kenar", kn)
	_ekran_m.set_shader_parameter("altta", _altta_k)
	_ekran_m.set_shader_parameter("gun", _parlak)


# ================================================================ kuruluş

func _kur() -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	q.subdivide_width = 3
	q.subdivide_depth = 3
	_iz_m = ShaderMaterial.new()
	_iz_m.shader = _golge("iz")
	_iz_m.render_priority = -1      # suyun altındaki kol (0 derinlik, 1 renk) bunun üstüne biner
	q.material = _iz_m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = IZ_N
	_iz_son.resize(IZ_N)
	for i in IZ_N:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_iz = MultiMeshInstance3D.new()
	_iz.multimesh = mm
	_iz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_iz.custom_aabb = AABB(Vector3.ONE * -1.0e5, Vector3.ONE * 2.0e5)      # parçalar suyun yüzünde her yere konur
	_iz.set_meta("no_walk", true)
	add_child(_iz)
	for i in 2:
		_sicra.append(_demet(30, 0.5, 0.0105, 1.35, 52.0, true))
		var s := _demet(14, 0.42, 0.0055, 0.12, 25.0, false)
		s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		s.emission_sphere_radius = 0.06
		_sizan.append(s)
	_ayak = _demet(8, 0.6, 0.016, 1.9, 38.0, true)
	var kat := CanvasLayer.new()
	kat.layer = 1                 # arayüzün (10) ve fesin altında
	add_child(kat)
	_ekran = ColorRect.new()
	_ekran.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ekran.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ekran_m = ShaderMaterial.new()
	_ekran_m.shader = _golge("ekran")
	_ekran.material = _ekran_m
	_ekran.visible = false
	kat.add_child(_ekran)


static var _nokta: Texture2D

## Su damlası demeti: yumuşak kenarlı küçük noktalar
func _demet(n: int, omur: float, boy: float, hiz: float, acilim: float, tek: bool) -> CPUParticles3D:
	if _nokta == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
		var tx := GradientTexture2D.new()
		tx.gradient = g
		tx.fill = GradientTexture2D.FILL_RADIAL
		tx.fill_from = Vector2(0.5, 0.5)
		tx.fill_to = Vector2(0.5, 0.0)
		tx.width = 32
		tx.height = 32
		_nokta = tx
	var qm := QuadMesh.new()
	qm.size = Vector2(boy, boy)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _nokta
	m.albedo_color = Color(0.93, 0.97, 1.0, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = -1
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # göze yapışan damla iri, bulanık top olmasın
	m.distance_fade_min_distance = 0.12
	m.distance_fade_max_distance = 0.42
	qm.material = m
	var c := CPUParticles3D.new()
	c.mesh = qm
	c.amount = n
	c.lifetime = omur
	c.one_shot = tek
	c.explosiveness = 0.93 if tek else 0.0
	c.local_coords = false
	c.direction = Vector3.UP
	c.spread = acilim
	c.gravity = Vector3(0, -9.8, 0)
	c.initial_velocity_min = hiz * 0.35
	c.initial_velocity_max = hiz
	c.scale_amount_min = 0.35
	c.scale_amount_max = 1.25
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 0.045
	c.emitting = false
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.set_meta("transient", true)
	add_child(c)
	return c


# ================================================================ gölgelendiriciler

static var _gol := {}

static func _golge(ad: String) -> Shader:
	if not _gol.has(ad):
		var s := Shader.new()
		s.code = {"iz": IZ_KOD, "ekran": EKRAN_KOD, "islak": ISLAK_KOD, "alt": ALT_KOD,
				"on": ALT_KOD.split("void fragment()")[0].replace("depth_draw_never", "depth_draw_always") + ALT_ON}[ad]
		_gol[ad] = s
	return _gol[ad]


## Su yüzündeki parçalar. Dalga, su gölgelendiricisiyle (water.gdshader waves) aynı: parça suyun yüzüne oturur
const IZ_KOD := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float simdi;
uniform float gun = 1.0;
uniform float dalga = 0.35;
varying vec2 yer;
varying vec2 yl;
varying float yas;
varying float tohum;
varying float tur;
varying float guc;
float waves(vec2 p, float t) {
	return sin(p.x * 0.13 + t * 1.1) * 0.5 + sin(p.y * 0.19 - t * 0.8) * 0.35 + sin((p.x + p.y) * 0.06 + t * 0.5) * 0.6 + sin((p.x - p.y) * 0.31 + t * 1.7) * 0.15;
}
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float gur(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	tur = INSTANCE_CUSTOM.w;
	tohum = INSTANCE_CUSTOM.z;
	float gec = mod(simdi - INSTANCE_CUSTOM.x + 16.0, 16.0);
	yas = clamp(gec / INSTANCE_CUSTOM.y, 0.0, 1.0);
	guc = COLOR.g;
	yl = VERTEX.xz;
	float b = mix(1.0, COLOR.r * 16.0, 1.0 - (1.0 - yas) * (1.0 - yas));
	VERTEX.xz *= tur > 1.5 ? vec2(0.55 + yas * 0.5, 1.0) : vec2(b);
	vec3 olc = vec3(length(MODEL_MATRIX[0].xyz), 1.0, length(MODEL_MATRIX[2].xyz));
	VERTEX.xz += (COLOR.ba - 0.5) * 10.0 * gec / max(olc.xz, vec2(0.001));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float uz = length(w.xz - cam.xz);
	VERTEX.y += waves(w.xz, TIME) * dalga * mix(0.12, 1.0, smoothstep(5.0, 28.0, uz)) + 0.002 + 0.005 * uz;
	yer = w.xz;
}
void fragment() {
	float r = length(yl);
	float a = 0.0;
	vec3 c = vec3(0.93, 0.97, 1.0);
	float n = gur(yer * 9.0 + tohum * 31.0) * 0.55 + gur(yer * 23.0 - tohum * 17.0) * 0.3 + gur(yer * 55.0) * 0.15;
	if (tur < 0.5) {
		float aci = atan(yl.y, yl.x);
		float g = 0.13 + 0.08 * yas;
		float x = (r - 0.82 - 0.03 * sin(aci * 3.0 + tohum * 20.0)) / g;
		a = exp(-x * x * 3.0) * smoothstep(0.34, 0.74, n + 0.1 - yas * 0.12) * 0.62;
		float ic = (r - 0.66) / g;
		float golge = exp(-ic * ic * 3.0) * 0.3;
		c = mix(vec3(0.03, 0.12, 0.2), vec3(0.78, 0.9, 0.96), a / max(a + golge, 0.001));
		a = a + golge * (1.0 - a);
		a *= (1.0 - yas) * (1.0 - yas * 0.3);
	} else if (tur < 1.5) {
		// dantel: sönen köpük delinir, iplik iplik kalır
		vec2 kq = yer * 7.0 + vec2(gur(yer * 4.0), gur(yer * 4.0 + 7.0)) * 1.6 + tohum * 13.0;
		float ag = 1.0 - abs(gur(kq) * 2.0 - 1.0);
		float ag2 = 1.0 - abs(gur(kq * 2.7 + 5.0) * 2.0 - 1.0);
		float dan = max(ag * ag, ag2 * ag2 * 0.8) * 0.75 + n * 0.35;
		float es = mix(0.38, 0.86, pow(yas, 0.6)) + r * r * 0.26;
		a = smoothstep(es, es + 0.26, dan) * (1.0 - smoothstep(0.5, 1.0, r)) * (1.0 - yas * yas);
		c = mix(vec3(0.5, 0.7, 0.78), c, a);
		a *= 0.85;
	} else {
		float x = yl.x;
		float uc = 1.0 - smoothstep(0.55, 1.0, abs(yl.y));
		float tepe = exp(-pow((x - 0.05) * 4.2, 2.0));
		float cuk = exp(-pow((x + 0.38) * 3.4, 2.0));
		float kop = tepe * smoothstep(0.35, 0.75, n + 0.12 * (1.0 - yas));
		c = mix(vec3(0.02, 0.1, 0.17), mix(vec3(0.42, 0.63, 0.74), c, kop), tepe / max(tepe + cuk, 0.001));
		a = (max(tepe * (0.45 + 0.55 * kop), cuk * 0.5)) * uc * smoothstep(0.0, 0.08, yas) * (1.0 - yas) * 0.9;
	}
	ALBEDO = c * gun;
	ALPHA = clamp(a * guc, 0.0, 1.0);
}
"""

## Islak kol: kumaş koyulaşır, ten biraz; üstünde göğün ıslak parıltısı ve su boncukları
const ISLAK_KOD := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform float islak = 0.0;
uniform vec3 el;
uniform vec3 yon;
uniform float gun = 1.0;
varying vec3 dn;
varying vec3 nw;
varying vec3 yr;
float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float g3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nw = normalize(mat3(MODEL_MATRIX) * NORMAL);
	yr = VERTEX;
}
void fragment() {
	float kumas = smoothstep(0.0, 0.035, dot(dn - el, yon));
	vec3 bak = normalize(CAMERA_POSITION_WORLD - dn);
	vec3 n = normalize(nw + (vec3(g3(yr * 150.0), g3(yr * 150.0 + 9.0), g3(yr * 150.0 + 21.0)) - 0.5) * mix(0.3, 0.34, kumas));
	float fr = pow(1.0 - clamp(dot(n, bak), 0.0, 1.0), 3.0);
	vec3 yans = reflect(-bak, n);
	float gok = smoothstep(0.1, 0.95, yans.y);
	float par = pow(clamp(dot(yans, normalize(vec3(0.45, 0.75, -0.48))), 0.0, 1.0), 64.0);
	float bon = smoothstep(0.8, 0.88, g3(yr * 430.0)) * gok;
	float koyu = mix(0.12, 0.45, kumas);
	float isik = clamp(fr * gok * mix(0.42, 0.22, kumas) + par * mix(0.4, 0.14, kumas) + bon * mix(0.3, 0.13, kumas), 0.0, 0.85);
	vec3 c = mix(vec3(0.015, 0.03, 0.05), vec3(0.86, 0.94, 1.0) * gun, isik / max(isik + koyu * (1.0 - isik), 0.001));
	ALBEDO = c;
	ALPHA = clamp((isik + koyu * (1.0 - isik)) * islak, 0.0, 1.0);
}
"""

## Suyun altında kalan kol: su saydam çizilmediği için kolun yüzün altındaki parçası ayrıca, suyun rengine gömülüp dalgayla
## kırılarak gösterilir (yüz çizgisi kolu keser)
const ALT_KOD := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform float su_y = -1.0e6;
uniform float dalga = 0.35;
uniform float gun = 1.0;
uniform vec4 renk : source_color = vec4(1.0);
uniform sampler2D doku : source_color, hint_default_white;
varying float der;
float waves(vec2 p, float t) {
	return sin(p.x * 0.13 + t * 1.1) * 0.5 + sin(p.y * 0.19 - t * 0.8) * 0.35 + sin((p.x + p.y) * 0.06 + t * 0.5) * 0.6 + sin((p.x - p.y) * 0.31 + t * 1.7) * 0.15;
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	der = su_y + waves(w.xz, TIME) * dalga * 0.12 - w.y;
	float k = smoothstep(0.0, 0.12, der) * 0.013;
	vec3 o = vec3(sin(w.z * 34.0 + TIME * 5.0) * k, 0.0, sin(w.x * 29.0 - TIME * 4.3) * k);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(o, 0.0)).xyz;
}
void fragment() {
	if (der <= 0.0) {
		discard;
	}
	vec3 c = texture(doku, UV).rgb * renk.rgb;
	float bat = 1.0 - exp(-der * 6.5);
	float yuz = 0.62 + 0.38 * clamp(dot(NORMAL, normalize((VIEW_MATRIX * vec4(0.2, 1.0, 0.1, 0.0)).xyz)), 0.0, 1.0);
	c = mix(c * vec3(0.62, 0.86, 0.9) * yuz * 0.85, vec3(0.025, 0.17, 0.27), bat);
	float kenar = 1.0 - smoothstep(0.0, 0.004, der);
	ALBEDO = mix(c, vec3(0.8, 0.92, 0.97), kenar * 0.4) * gun;
	ALPHA = 0.72 * exp(-der * 4.2);
	DEPTH = mix(0.5, 1.0, FRAGCOORD.z) + 0.00002;
}
"""
## Önce yalnız derinlik: kolun iç içe geçen parçaları (kol ağzı, manşet, bilek) suyun altında üst üste görünmesin. Derinlik
## yakına sıkıştırılır: suyun önünde kalır, kendi içindeki sırası bozulmaz. Kuru parça da yazar: suyun altında kalan
## yer, önündeki kuru kolun içinden görünmesin
const ALT_ON := """void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
	DEPTH = mix(0.5, 1.0, FRAGCOORD.z);
}
"""

## Ekran: gözün önüne gelen su çizgisi, süzülen damlalar, sudan çıkınca kayan su zarı, azalan nefeste kararan kenar
const EKRAN_KOD := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D ekran : hint_screen_texture, repeat_disable, filter_linear;
uniform float zaman;
uniform float cizgi = 0.0;
uniform float egim = 0.0;
uniform float damla = 0.0;
uniform float zar = 0.0;
uniform float kenar = 0.0;
uniform float altta = 0.0;
uniform float gun = 1.0;
vec3 h3(vec2 p) {
	vec3 q = vec3(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)), dot(p, vec2(419.2, 371.9)));
	return fract(sin(q) * 43758.5453);
}
float gur(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h3(i).x, h3(i + vec2(1.0, 0.0)).x, f.x), mix(h3(i + vec2(0.0, 1.0)).x, h3(i + vec2(1.0, 1.0)).x, f.x), f.y);
}
void fragment() {
	vec2 uv = SCREEN_UV;
	float en = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 k = vec2(uv.x * en, uv.y);
	vec2 kay = vec2(0.0);
	float parla = 0.0;
	float koyu = 0.0;
	if (damla > 0.01) {
		float dis = smoothstep(0.18, 0.62, length((uv - 0.5) * vec2(1.0, 0.9)));      // ortası temiz kalır
		// duran boncuklar
		vec2 g = k * 17.0;
		vec2 id = floor(g);
		vec3 n = h3(id);
		vec2 q = fract(g) - 0.5 - (n.xy - 0.5) * 0.62;
		q.y *= 0.82;
		float om = fract(zaman * (0.05 + 0.05 * n.z) + n.x * 7.0);
		float r = (0.05 + 0.13 * n.y * n.y) * (1.0 - 0.5 * om);
		float var = step(n.z, damla * 0.55 * dis);
		float m = smoothstep(r, r * 0.55, length(q)) * var;
		kay += q * m * 0.34;
		parla += m * smoothstep(0.35, 0.0, length(q / max(r, 0.01) + vec2(0.32, 0.38)));
		koyu += m * smoothstep(0.5, 1.0, length(q) / max(r, 0.01)) * 0.35;
		// süzülenler
		vec2 g2 = k * vec2(9.0, 1.15);
		float s = floor(g2.x);
		vec3 n2 = h3(vec2(s, 4.0));
		g2.y -= zaman * (0.16 + 0.3 * n2.x) + n2.y * 9.0;
		vec2 id2 = vec2(s, floor(g2.y));
		vec3 n3 = h3(id2 + 11.0);
		vec2 f2 = fract(g2) - 0.5;
		float bukum = (n3.x - 0.5) * 0.5 + sin(k.y * 21.0 + n3.y * 9.0) * 0.07;
		vec2 q2 = vec2(f2.x - bukum, (f2.y - 0.3) * 7.8);
		float var2 = step(n3.z, damla * 0.75) * dis;
		float bas = smoothstep(0.16, 0.08, length(q2 * vec2(1.0, 0.8))) * var2;
		float iz = smoothstep(0.075, 0.02, abs(q2.x)) * smoothstep(0.3, 0.24, f2.y) * smoothstep(-0.45, 0.25, f2.y) * var2 * 0.6;
		kay += vec2(q2.x, q2.y) * bas * 0.34 + vec2(q2.x * iz * 0.42, 0.0);
		parla += bas * smoothstep(0.09, 0.0, length(q2 + vec2(0.04, 0.05)));
		koyu += bas * smoothstep(0.05, 0.14, length(q2)) * 0.3;
	}
	if (zar > 0.01) {
		vec2 z = vec2(k.x * 5.0, k.y * 1.6 - zaman * 2.6);
		float a = gur(z) * 0.65 + gur(z * 2.7 + 5.0) * 0.35;
		float ust = smoothstep(1.0 - zar * 1.25, 1.35 - zar * 1.25, 1.0 - uv.y + a * 0.25);
		kay += vec2(a - 0.5, (gur(z + vec2(0.0, 0.2)) - a) * 1.5) * 0.055 * zar * max(ust, 0.25);
		parla += smoothstep(0.66, 0.8, a) * zar * 0.16;
	}
	if (altta > 0.01) {
		kay += vec2(sin(k.y * 9.0 + zaman * 1.7), cos(k.x * 8.0 + zaman * 1.4)) * 0.0045 * altta;
	}
	float icte = 0.0;
	float hat = 0.0;
	if (cizgi > 0.0) {
		float y = 1.0 - uv.y;
		float su = cizgi * 1.0 + egim * (uv.x - 0.5) * en
			+ (sin(k.x * 3.7 + zaman * 1.9) * 0.018 + sin(k.x * 8.3 - zaman * 2.7) * 0.009 + sin(k.x * 19.0 + zaman * 4.1) * 0.003) * smoothstep(0.0, 0.08, cizgi);
		float u = su - y;
		icte = smoothstep(-0.0015, 0.0025, u);
		hat = exp(-pow((u - 0.004) / 0.0065, 2.0));
		float bant = exp(-pow((u + 0.012) / 0.016, 2.0));
		kay += icte * vec2(sin(k.y * 26.0 + zaman * 3.0) * 0.004, -0.045 * smoothstep(0.0, 0.05, u) + 0.004 * sin(k.x * 30.0 + zaman * 2.2));
		kay.y += bant * 0.03;
		koyu += hat * 0.25;
	}
	vec3 c = texture(ekran, clamp(uv - kay, vec2(0.001), vec2(0.999))).rgb;
	c *= 1.0 - clamp(koyu, 0.0, 0.6);
	c += vec3(0.9, 0.96, 1.0) * clamp(parla, 0.0, 1.0) * 0.5 * gun;
	if (icte > 0.0) {
		float y = 1.0 - uv.y;
		vec3 al = mix(c * vec3(0.52, 0.86, 0.9), vec3(0.05, 0.27, 0.33) * gun, 0.48 + 0.3 * (1.0 - y / max(cizgi, 0.01)));
		c = mix(c, al, icte);
	}
	c = mix(c, vec3(0.8, 0.93, 0.97) * gun, hat * 0.34);
	if (kenar > 0.01) {
		float v = smoothstep(0.32, 0.86, length((uv - 0.5) * vec2(1.15, 1.0)));
		c *= 1.0 - v * kenar * 0.72;
	}
	COLOR = vec4(c, 1.0);
}
"""


## Suyun altı: yoğun yeşil-mavi sis (18'de suya düşünce dip, güneşli kuru kumsal gibi görünüyordu). Kendi sualtı sisi
## olan sahneye (level.set_underwater, Bölüm 2) dokunmaz. Gece suyu karanlıktır: renk havanın kendi sisine göre kısılır.
static func sis(n: Node, on: bool) -> void:
	if n == null or not n.is_inside_tree():
		return
	var ust := n      # bölüm açık dünyada ya da denemede current_scene olmayabilir: arayüzün üstündeki düğümlere sorulur
	while ust != null:
		var lv = ust.get("level")
		if lv is Node and (lv as Node).has_method("set_underwater"):
			return
		ust = ust.get_parent()
	var cam := n.get_viewport().get_camera_3d()
	var env: Environment = null
	if cam:
		env = cam.environment if cam.environment else cam.get_world_3d().environment
	if not on:
		if _sis_env != null and is_instance_valid(_sis_env):
			for a: String in _sis_eski:
				_sis_env.set(a, _sis_eski[a])
			(load("res://scripts/level/isik.gd") as GDScript).call("hemen")
		_sis_env = null
		return
	if env == null or _sis_env == env:
		return
	_sis_env = env
	_sis_eski = {}
	for a: String in ["fog_enabled", "fog_mode", "fog_density", "fog_light_color", "fog_light_energy", "fog_sun_scatter", "fog_sky_affect", "fog_height_density"]:
		_sis_eski[a] = env.get(a)
	var par := env.fog_light_color.get_luminance() * env.fog_light_energy if env.fog_enabled else 0.6
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.16
	env.fog_height_density = 0.0
	env.fog_sun_scatter = 0.0
	env.fog_sky_affect = 1.0
	env.fog_light_energy = 1.0
	env.fog_light_color = Color("2f8a86") * clampf(par / 0.5, 0.12, 1.0)
	(load("res://scripts/level/isik.gd") as GDScript).call("hemen")


static var _sis_env: Environment = null
static var _sis_eski: Dictionary = {}


# ================================================================ yüzen kişiler

## Sudaki kişi (Person "swim"): kulaç attıkça eli suya girer, sıçratır, çevresinde halka ve köpük; ses uzaktan. Kişiyle silinir.
static func yuzucu(kisi: Node3D, su := 0.0) -> Node:
	if kisi == null or kisi.get_node_or_null("Yuzucu") != null:
		return null
	var y := Yuzucu.new()
	y.name = "Yuzucu"
	y.kisi = kisi
	y.su = su
	kisi.add_child(y)
	return y


class Yuzucu extends Node:
	var kisi: Node3D
	var su := 0.0
	var _rig: Rig
	var _el := [null, null]
	var _ust := [true, true]
	var _h := 0.0
	var _d := 0.0
	var _sn := 0.0
	var _yuk := 0.0

	func _ready() -> void:
		process_priority = 60
		_h = randf()

	func _process(delta: float) -> void:
		if not is_instance_valid(kisi) or not kisi.is_visible_in_tree():
			return
		if kisi.get("activity") != "swim" or absf(kisi.global_position.y + 1.25 - su) > 0.8:
			return
		_sn -= delta
		var cam := get_viewport().get_camera_3d()
		if cam == null or cam.global_position.distance_to(kisi.global_position) > 45.0:
			return
		if _rig == null:
			_rig = Handover.rig_of(kisi)
			if _rig == null:
				return
			_el = [_rig.get("elbow_l"), _rig.get("elbow_r")]
		# Boyu kısa olanın gözü, uzunun göğsü suda kalıyordu: çene suyun hemen üstünde (sallanma sürer, düzeltme yavaş)
		if _rig.head and _rig.body:
			_yuk = clampf(_yuk + clampf(su + 0.2 - _rig.head.global_position.y, -0.3, 0.3) * minf(delta * 1.5, 1.0), -0.35, 0.45)
			_rig.body.position.y = _yuk
		for i in 2:
			var e := _el[i] as Node3D
			if e == null:
				continue
			var y := e.to_global(Vector3(0, -0.3, 0))
			if _ust[i] and y.y < su:
				_ust[i] = false
				Vfx.water_drops(kisi.get_parent(), y, su, 7, 1.9, 0.02)
				Vfx.water_ring(kisi.get_parent(), y, su, 0.12, 0.7, 0.9, 0.6)
				if _sn <= 0.0:
					_sn = 0.9
					Audio.sfx_at("kurek", kisi, -14.0, randf_range(1.12, 1.24))
			elif not _ust[i] and y.y > su + 0.06:
				_ust[i] = true
		_h -= delta
		if _h <= 0.0:
			_h = randf_range(0.9, 1.3)
			Vfx.water_ring(kisi.get_parent(), kisi.global_position, su, 0.4, 1.5, 1.8, 0.42)
