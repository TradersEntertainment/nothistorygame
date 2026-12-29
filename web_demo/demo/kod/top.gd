class_name Top
extends Node3D
## BÜYÜK TOP: namlunun nişanı, siperlik, geri tepme, kor, çatlak, bant ve gülle hesabı. Sayılar tanımdan ("top"), hesap oyunun
## combat/cannon_crew.gd'siyle aynı: hız, tasarım açısında (5°) tam hedefe düşecek biçimde seçilir.

const AGIZ := Vector3(0, 0, -4.62)
const GOLGE_INCE := 0.93
const ADIM := 1.0 / 120.0
const KAT := [-2.85, -2.40, -1.97]      # koli bandı katlarının namlu boyunca yeri
const KESIT := [[-3.20, 1.066], [-2.42, 1.047], [-2.34, 1.092], [-2.16, 1.092], [-2.08, 1.037], [-1.70, 1.024]]      # namlunun yarıçapı [z, r] (ağdan ölçüldü; ortadaki kabarık bilezik): bant buna yapışır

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
var bantlar: Array[MeshInstance3D] = []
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
	for mi: MeshInstance3D in pivot.find_children("*", "MeshInstance3D", false, false):
		var es := mi.get_active_material(0) as ShaderMaterial
		if es == null:      # pişmiş gölge ağı: biraz daha inceltilir ki on iki köşeli namlunun kendi üstüne düşen gölgesi üçgen üçgen durmasın
			mi.scale = Vector3(GOLGE_INCE, GOLGE_INCE, 1.0)
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mal = ShaderMaterial.new()
		mal.shader = load("res://golge/namlu.gdshader")
		mal.set_shader_parameter("dizi", es.get_shader_parameter("dizi"))
		mi.set_surface_override_material(0, mal)
	for k in KAT.size():
		var o := Orgu.new()
		for dl in 4:      # her kat, üst üste binen dört dolam (bant eni 14 cm, hafif sarmal)
			for i in 44:
				var u := i / 44.0 * TAU
				var w := (i + 1) / 44.0 * TAU
				var z: float = KAT[k] + 0.19 - dl * 0.125
				var r := _yaricap(z + 0.07) + 0.007 + dl * 0.003
				var r1 := _yaricap(z - 0.07) + 0.007 + dl * 0.003
				var a0 := Vector3(0, 0, sin(u) * 0.022)
				var a1 := Vector3(0, 0, sin(w) * 0.022)
				var tn := Orgu.ton([0.97, 1.03, 0.99, 1.05][(dl + k) % 4])
				o.dort(Vector3(sin(u) * r, cos(u) * r, z + 0.07) + a0, Vector3(sin(w) * r, cos(w) * r, z + 0.07) + a1, Vector3(sin(w) * r1, cos(w) * r1, z - 0.07) + a1, Vector3(sin(u) * r1, cos(u) * r1, z - 0.07) + a0, tn)
		var b := o.dugum(Malzeme.duz(Color(0.80, 0.81, 0.83)))
		b.visible = false
		pivot.add_child(b)
		bantlar.append(b)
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


func _yaricap(z: float) -> float:
	for i in range(1, KESIT.size()):
		if z <= float(KESIT[i][0]) or i == KESIT.size() - 1:
			return lerpf(KESIT[i - 1][1], KESIT[i][1], clampf((z - float(KESIT[i - 1][0])) / (float(KESIT[i][0]) - float(KESIT[i - 1][0])), 0.0, 1.0))
	return 1.0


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
func yol(kalan: Callable) -> Dictionary:
	var p := _p0(yon, aci)
	var v := yon_vek(yon, aci) * hiz()
	var t := 0.0
	var on := p
	var dz: float = float(saha.sur["dis_z"][1])      # dış surun yüzü
	while t < 9.0:
		t += ADIM * 2.0
		var b := konum(p, v, t)
		if on.z >= dz and b.z < dz:      # hedef halkasından geçen gülle isabettir; gedik yarı açık olsa da duvar orada büyür
			var q := on.lerp(b, (on.z - dz) / maxf(0.0001, on.z - b.z))
			var r: float = a["yaricap"]
			if absf(q.x - saha.hedef.x) <= r and q.y > saha.ova_y + 0.5 and q.y < saha.hedef.y + r:
				return {"p": p, "v": v, "t": t, "yer": q, "tur": "sur", "sapma": q.x - saha.hedef.x, "isabet": true}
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
		saha.set_.siperlik(x), _siper, 1.0 if acik else 0.0, sn).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT if acik else Tween.EASE_IN)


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


func catlak(v: float) -> void:
	mal.set_shader_parameter("catlak", v)


func yagli(v: float) -> void:
	mal.set_shader_parameter("yag", v)


## Çatlağın dünyadaki yeri (yağ, bant ve kart kamerası buraya bakar)
func catlak_yeri() -> Vector3:
	return pivot.global_transform * Vector3(0.68, 0.84, -2.4)


func bant_sar(n: int) -> void:
	for i in bantlar.size():
		bantlar[i].visible = i < n
