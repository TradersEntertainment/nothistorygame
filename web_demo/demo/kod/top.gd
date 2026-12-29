class_name Top
extends Node3D
## BÜYÜK TOP: namlunun nişanı, siperlik, geri tepme, kor, çatlak, bant ve gülle hesabı. Sayılar tanımdan ("top"), hesap oyunun
## combat/cannon_crew.gd'siyle aynı: hız, tasarım açısında (5°) tam hedefe düşecek biçimde seçilir.

const AGIZ := Vector3(0, 0, -4.62)
const GOLGE_INCE := 0.965
const INCE := "res://pismis/namlu_ince.res"      # yuvarlatılmış ağ ve ölçülmüş kesit (alet/namlu_ince.gd); yoksa pişmiş ağ kullanılır
const ADIM := 1.0 / 120.0
const DILIM := 12                       # namlu boyunca ısı dilimi (golge/namlu.gdshader: islak)
const ISI_Z := Vector2(-0.2, -4.65)
const BANT := {"z0": -1.77, "z1": -2.93, "dolam": 10, "parca": 40, "en": 0.128}      # koli bandı: arkadan ağza doğru kesintisiz sarmal

var a: Dictionary
var saha: Saha
var yon := 0.0                 # derece, + sola
var aci := 0.0                 # derece, + yukarı
var barut := 1.0               # 1 tam, 0,62 yarım
var pivot: Node3D              # namlunun mili (pişmiş setin "Namlu" düğümü)
var mil := Vector3.ZERO        # milin topun yerelindeki yeri
var geri := 0.0                # geri tepme (m)
var tep_aci := 0.0
var mal: ShaderMaterial
var islak := PackedFloat32Array()
var _kesit: Array = [Vector2(-4.6, 1.10), Vector2(0.0, 1.0)]      # namlunun yarıçapı (z, r)
var _bant: MultiMesh
var _bant_t: Array[Transform3D] = []
var _bant_d: Node3D
var _bant_n := 0
var gulle: MeshInstance3D
var _tw: Tween
var _kor := 0.0
var _siper := 0.0


## Namlu, siperlik ve kızak pişmiş setin "batarya" parçasındadır; bu düğüm onları oynatır, namluya kor/çatlak/yağ gölgelendiricisi giydirir
func kur(ayar: Dictionary, s: Saha) -> void:
	a = ayar
	saha = s
	position = s.top_yeri
	pivot = s.set_.parca["batarya"].get_node("Namlu")
	mil = pivot.position - position
	var ince: Resource = load(INCE) if ResourceLoader.exists(INCE) else null
	if ince:
		_kesit = ince.get_meta("kesit")
	for mi: MeshInstance3D in pivot.find_children("*", "MeshInstance3D", false, false):
		var es := mi.get_active_material(0) as ShaderMaterial
		if ince:
			mi.mesh = ince.get_meta("golge" if es == null else "ag")
		if es == null:      # gölge ağı biraz incedir: namlunun kendi üstüne düşen gölgesi leke yapmasın
			mi.scale = Vector3(GOLGE_INCE, GOLGE_INCE, 1.0)
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mal = ShaderMaterial.new()
		mal.shader = load("res://golge/namlu.gdshader")
		mal.set_shader_parameter("dizi", es.get_shader_parameter("dizi"))
		mi.set_surface_override_material(0, mal)
	islak.resize(DILIM)
	mal.set_shader_parameter("islak", islak)
	_bant_kur()
	gulle = MeshInstance3D.new()
	var g := Malzeme.esya("gulle", Vector3.ONE)
	var gm: MeshInstance3D = g.find_children("*", "MeshInstance3D", true, false)[0]
	gulle.mesh = gm.mesh
	gulle.material_override = gm.get_surface_override_material(0)
	gulle.scale = Vector3.ONE * 0.76
	gulle.visible = false
	gulle.top_level = true
	add_child(gulle)
	g.free()
	yaz()


## Namlunun o yerdeki yarıçapı (topun ağından ölçülmüş)
func yaricap(z: float) -> float:
	for i in range(1, _kesit.size()):
		var q: Vector2 = _kesit[i]
		if z <= q.x or i == _kesit.size() - 1:
			var p: Vector2 = _kesit[i - 1]
			return lerpf(p.y, q.y, clampf((z - p.x) / maxf(0.001, q.x - p.x), 0.0, 1.0))
	return 1.0


## Namlunun yüzeyinde nokta (yerel): aci 0 tepe, + sağ yan (radyan)
func yuzey(ac: float, z: float, pay := 0.0) -> Vector3:
	var r := yaricap(z) + pay
	return Vector3(sin(ac) * r, cos(ac) * r, z)


func _bant_kur() -> void:
	var n: int = BANT["dolam"] * BANT["parca"]
	var o := Orgu.new()
	# birim parça: x çevre boyunca, y namlu boyunca (−0,5 … 0,5), z dışarı; kenarında ince koyu çizgi (üst üste binen kat okunur)
	for q: Array in [[-0.5, -0.43, 0.62], [-0.43, 0.36, 1.0], [0.36, 0.5, 1.12]]:
		o.dort(Vector3(-0.5, q[0], 0), Vector3(0.5, q[0], 0), Vector3(0.5, q[1], 0), Vector3(-0.5, q[1], 0), Orgu.ton(q[2]))
	_bant = MultiMesh.new()
	_bant.transform_format = MultiMesh.TRANSFORM_3D
	_bant.use_colors = true
	_bant.mesh = o.ag(Malzeme.duz(Color(0.98, 1.00, 1.05)))
	_bant.instance_count = n + 1
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for i in n + 1:
		var t := _bant_duz(bant_yeri(i / float(n)), bant_yeri((i + 1) / float(n)), 0.004 + 0.003 * (i / float(n)))
		_bant_t.append(t)
		_bant.set_instance_transform(i, t)
		var k := 0.94 + 0.10 * r.randf() + 0.05 * sin(i * 0.31)
		_bant.set_instance_color(i, Color(k, k, k))
	_bant.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.visible = false
	_bant_d = mi
	mi.multimesh = _bant
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1.6, -1.6, -5.0), Vector3(3.2, 3.2, 5.0))
	pivot.add_child(mi)


## Bant sarmalının x payındaki (0..1) açı ve z'si: tepeden başlar, oyuncudan yana iner
func bant_yeri(x: float) -> Vector2:
	var ac := 0.35 + x * TAU * float(BANT["dolam"])
	return Vector2(ac, lerpf(BANT["z0"], BANT["z1"], x) + 0.016 * sin(ac + x * 9.0) + 0.008 * sin(x * 47.0))      # elle sarıldı: cetvel gibi değil


## İki sarmal yeri arasını kaplayan parça; eni boyunca namlunun kabarığına yatar
func _bant_duz(a0: Vector2, a1: Vector2, pay: float) -> Transform3D:
	var e: float = BANT["en"]
	var p := yuzey(a0.x, a0.y, pay)
	var q := yuzey(a1.x, a1.y, pay)
	var on := yuzey((a0.x + a1.x) * 0.5, (a0.y + a1.y) * 0.5 - e * 0.5, pay)
	var ar := yuzey((a0.x + a1.x) * 0.5, (a0.y + a1.y) * 0.5 + e * 0.5, pay)
	var x := (q - p) * 1.06
	var y := (on - ar).normalized() * e      # x × y dışarı bakar
	var z := x.cross(y).normalized()
	var o := (on + ar) * 0.5
	return Transform3D(Basis(x, y, z), o)


## Bandın x payı (0..1) sarılı; ucu verilirse (namlunun yerelinde) son parçadan oraya gergin şerit uzanır
func bant_oran(x: float, ucu := Vector3.INF) -> void:
	var n := _bant_t.size() - 1
	_bant.set_instance_transform(_bant_n, _bant_t[_bant_n])
	_bant_n = clampi(int(x * n), 0, n)
	if ucu != Vector3.INF and _bant_n < n:
		var b := bant_yeri(_bant_n / float(n))
		var p := yuzey(b.x, b.y, 0.006)
		var sx := ucu - p
		var y := Vector3(0, 0, -float(BANT["en"]))
		var z := sx.cross(y).normalized()
		_bant.set_instance_transform(_bant_n, Transform3D(Basis(sx, y, z), (p + ucu) * 0.5))
	_bant.visible_instance_count = _bant_n + (1 if ucu != Vector3.INF else 0)
	_bant_d.visible = _bant.visible_instance_count > 0      # boş topluluk da çiziliyor: gizlenir


func yaz() -> void:
	var y := Basis(Vector3.UP, deg_to_rad(yon))
	pivot.transform = Transform3D(y * Basis(Vector3.RIGHT, deg_to_rad(aci + tep_aci)), position + mil + y * Vector3(0, 0, geri))


func agiz() -> Transform3D:
	return pivot.global_transform * Transform3D(Basis.IDENTITY, AGIZ)


## Topun yerelindeki nokta (dönmeden bağımsız: malzeme yerleri kaymaz)
func dunya(p: Vector3) -> Vector3:
	return saha.yer(p)


# ------------------------------------------------------------------ atış hesabı
func _p0(y: float, e: float) -> Vector3:
	var b := Basis(Vector3.UP, deg_to_rad(y)) * Basis(Vector3.RIGHT, deg_to_rad(e))
	return position + mil + b * (AGIZ + Vector3(0, 0, -0.7))


func yon_vek(y: float, e: float) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(y)) * (Basis(Vector3.RIGHT, deg_to_rad(e)) * Vector3.FORWARD)


func hedef_yon() -> float:
	var d := saha.hedef - position
	return rad_to_deg(atan2(-d.x, -d.z))


## Tam barutla, tasarım açısında hedefe düşen hız; yarım barutta oranı kadar
func hiz() -> float:
	var g: float = a["yercekimi"]
	var th := deg_to_rad(float(a["tasarim_acisi"]))
	var p := _p0(hedef_yon(), a["tasarim_acisi"])
	var d := Vector2(saha.hedef.x - p.x, saha.hedef.z - p.z).length()
	var dy := saha.hedef.y - p.y
	return sqrt(g * d * d / (2.0 * cos(th) * cos(th) * maxf(0.05, d * tan(th) - dy))) * barut


## Bu barutla hedefe düşüren açı (bot ve ustanın yardımı bunu kullanır)
func cozum() -> Vector2:
	var y := hedef_yon()
	var v := hiz()
	var g: float = a["yercekimi"]
	var en := Vector2(y, a["tasarim_acisi"])
	var iyi := INF
	var e := float(a["aci"][0])
	while e <= float(a["aci"][1]):
		var p := _p0(y, e)
		var d := Vector2(saha.hedef.x - p.x, saha.hedef.z - p.z).length()
		var vx := v * cos(deg_to_rad(e))
		var t := d / vx
		var h := absf(p.y + v * sin(deg_to_rad(e)) * t - 0.5 * g * t * t - saha.hedef.y)
		if h < iyi:
			iyi = h
			en.y = e
		e += 0.05
	return en


func konum(p: Vector3, v: Vector3, t: float) -> Vector3:
	return p + v * t + Vector3(0, -0.5 * float(a["yercekimi"]) * t * t, 0)


## Şu anki nişanın yolu: {"p", "v", "t", "yer", "tur", "sapma", "isabet"}
func yol(kalan: Callable) -> Dictionary:      # tur: sur · ic · yer · hendek · asti (surların üstünden)
	var p := _p0(yon, aci)
	var v := yon_vek(yon, aci) * hiz()
	var t := 0.0
	var on := p
	var dz: float = float(saha.sur["dis_z"][1])      # dış surun yüzü
	var gec := {}      # dış surun hizasını geçtiği an (aşan güllede halka orada durur)
	while t < 9.0:
		t += ADIM * 2.0
		var b := konum(p, v, t)
		if on.z >= dz and b.z < dz:      # hedef halkasından geçen gülle isabettir; gedik yarı açık olsa da duvar orada büyür
			var q := on.lerp(b, (on.z - dz) / maxf(0.0001, on.z - b.z))
			var r: float = a["yaricap"]
			if absf(q.x - saha.hedef.x) <= r and q.y > saha.ova_y + 0.5 and q.y < saha.hedef.y + r:
				return {"p": p, "v": v, "t": t, "yer": q, "tur": "sur", "sapma": q.x - saha.hedef.x, "isabet": true}
		if on.z >= dz and b.z < dz:
			gec = {"halka": b, "t_halka": t}
		if b.z < float(saha.sur["ic_z"][0]) - 26.0 and b.y > saha.ova_y:      # iki surun da üstünden aştı: şehrin içi kurulu değil, orada düştüğü görülmez
			var s := t
			var q := b
			while q.y > saha.ova_y and s < 12.0:
				s += ADIM * 4.0
				q = konum(p, v, s)
			return {"p": p, "v": v, "t": t, "yer": b, "tur": "asti", "sapma": b.x - saha.hedef.x, "isabet": false, "fazla": dz - q.z}.merged(gec)
		var c := saha.carp(on, b, kalan)
		if not c.is_empty():
			return {"p": p, "v": v, "t": t, "yer": c["yer"], "tur": c["tur"], "sapma": c["yer"].x - saha.hedef.x, "isabet": false}
		on = b
	return {"p": p, "v": v, "t": 9.0, "yer": on, "tur": "yer", "sapma": 99.0, "isabet": false}


# ------------------------------------------------------------------ hareketler
func siperlik(acik: bool, sn := 1.1) -> void:
	var t := create_tween()
	t.tween_method(func(x: float) -> void:
		_siper = x
		saha.set_.siperlik(x), _siper, float(a.get("siper_ac", 1.0)) if acik else 0.0, sn).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT if acik else Tween.EASE_IN)


func tep() -> void:
	if _tw:
		_tw.kill()
	var g := 0.62 * maxf(0.7, barut)
	var gy := func(x: float) -> void:
		geri = x
		yaz()
	var ay := func(x: float) -> void:
		tep_aci = x
		yaz()
	_tw = create_tween()
	_tw.tween_method(gy, 0.0, g, 0.07).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_method(ay, 0.0, 1.6, 0.06)
	_tw.tween_method(ay, 1.6, 0.0, 0.35)
	_tw.tween_interval(0.5)
	_tw.tween_method(gy, g, 0.0, 1.6).set_trans(Tween.TRANS_SINE)


## Kendi kendine soğur (sn saniyede)
func sogu(sn: float) -> void:
	if _kor > 0.01:
		create_tween().tween_method(kor, _kor, 0.0, sn)


func kor(v: float) -> void:
	_kor = v
	mal.set_shader_parameter("kor", v)


## Yağ o yere değer: oradaki dilimler çabuk soğur (yalnız görüntü; ibreyi adım tutar). z: namlunun yereli
func islat(z: float, miktar: float) -> void:
	var q := (z - ISI_Z.x) / (ISI_Z.y - ISI_Z.x) * (DILIM - 1)
	for i in DILIM:
		islak[i] = clampf(islak[i] + miktar * exp(-(i - q) * (i - q) * 0.55), 0.0, 1.0)
	mal.set_shader_parameter("islak", islak)


## Bütün namlu ağır ağır yeniden ısınır (x: bu karede silinen pay); 1: hepsi kurur
func kuru(x: float) -> void:
	for i in DILIM:
		islak[i] = maxf(0.0, islak[i] - x)
	mal.set_shader_parameter("islak", islak)


func catlak(v: float) -> void:
	mal.set_shader_parameter("catlak", v)


func yagli(v: float) -> void:
	mal.set_shader_parameter("yag", v)


## Çatlağa bakış: ağız yanından geriye doğru; çatlak ortada, namlu boydan boya, arkada koşup gelen usta. x: 0 yakın … 1 biraz geri
func catlak_bakis(x: float) -> Transform3D:
	var c := catlak_yeri()
	return Transform3D(Basis.IDENTITY, c + Vector3(2.05, 0.10, -1.55).lerp(Vector3(2.30, 0.14, -1.85), smoothstep(0.0, 1.0, x))).looking_at(c + Vector3(0.10, -0.26, 0.25), Vector3.UP)


## Çatlağın dünyadaki yeri (yağ, bant ve kart kamerası buraya bakar)
func catlak_yeri() -> Vector3:
	return pivot.global_transform * Vector3(0.68, 0.84, -2.4)


func bant_sar(n: int) -> void:
	bant_oran(clampf(n / 3.0, 0.0, 1.0))
