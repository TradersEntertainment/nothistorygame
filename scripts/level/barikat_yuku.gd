extends Node3D
## Gedik barikatında aşamalar arasında konan yükler (fıçı, toprak, kalas) yerinde görünür: on yükten yalnız üçünde (3, 6, 9) bir şey
## değişiyordu, öbürleri elden çıkınca yok oluyordu. Kazık, set, çuval GedikOnarim'in; buradakiler onun boş bıraktığı yerlere girer.
## Kur:  const BarikatYuku := preload("res://scripts/level/barikat_yuku.gd");  BarikatYuku.kur(walls, n, gecik)   # Gecit.kur'dan sonra
##       BarikatYuku.yer(walls, n) → n. yükün konacağı Transform3D (Yuk.indir "oturt")  |  BarikatYuku.orta_ac(walls)   # dövüş: geçit açılır
## Ayar: YERLER satırı = [yük, x, y (fıçı dibinden), göründüğü aşamalar]; yeni düzen için yalnız tablo değişir. SurSetSahne dışındaki sette susar.

const Yuk := preload("res://scripts/level/elde_yuk.gd")
const MOLOZ := preload("res://scripts/level/moloz.gd")
const AG := preload("res://scripts/world/ist/sur_oyun_ag.gd")
const YERLER := [
	["barrel", -1.6, 0.0, [1]], ["barrel", 1.25, 0.0, [1]], ["barrel", -2.55, 0.0, []],      # 3. fıçıda sıra kurulur
	["barrel", -0.65, 0.0, [2]], ["earth", 0.3, 0.0, [2]], ["earth", 0.3, 0.95, []],          # 6. yükte toprak set
	["plank", -2.2, 0.3, [3, 4]], ["plank", 0.5, 0.34, [3, 4]], ["plank", -0.9, 0.72, [3, 4]], ["plank", 1.9, 0.68, [3, 4]]]
const FICI_Z := -1.4          # fıçı sırası, dış surun iç yüzünden (GedikOnarim.asama ile aynı)
const KALAS_Z := -1.82        # kalaslar fıçıların şehre bakan yüzünde
const GECIT := 1.75           # dövüşte bu yarı enin içi boşalır

var _n := 0


static func _dugum(walls: Node3D, yap := true) -> Node3D:
	var g = walls.get("gedik_onarim") if walls else null
	if not (g is Node3D) or g.get("a_ref") == null:
		return null
	var k: Node3D = g.get_node_or_null("BarikatYuku")
	if k == null and yap:
		k = load("res://scripts/level/barikat_yuku.gd").new()
		k.name = "BarikatYuku"
		g.add_child(k)
	return k


## n. yükün (1'den) yerindeki duruşu, onarım düğümünün yerelinde
static func _yerel(walls: Node3D, n: int) -> Transform3D:
	var a = walls.get("gedik_onarim").get("a_ref")
	var s: Array = YERLER[clampi(n, 1, YERLER.size()) - 1]
	var zs := float(a.d["zo0"]) + FICI_Z
	var dip: float = AG._profil_y(AG.moloz_profil(a)["pts"], zs) - 0.06 - absf(float(s[1])) * 0.03
	if s[0] == "plank":      # boyu sur boyunca, eni dik: çakılmış kuşak tahtası
		var b := Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT) * Basis(Vector3.UP, [0.03, -0.025, 0.035, -0.03][n % 4])
		return Transform3D(b, Vector3(a.gx + float(s[1]), dip + float(s[2]), float(a.d["zo0"]) + KALAS_Z - (0.05 if float(s[2]) > 0.5 else 0.0)))
	return Transform3D(Basis(Vector3.UP, n * 1.3), Vector3(a.gx + float(s[1]), dip + float(s[2]), zs))


static func yer(walls: Node3D, n: int) -> Transform3D:
	var k := _dugum(walls)
	if k == null:
		return Transform3D(Basis(), Vector3.INF)
	var t := _yerel(walls, n)
	match YERLER[clampi(n, 1, YERLER.size()) - 1][0]:      # elde taşınan modelin orta noktası: fıçı yatık taşınır, dikilir
		"barrel":
			t = t * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.46, 0))
		"earth":
			t.origin.y += 0.25
	return k.global_transform * t


## Sayaç n iken görünmesi gerekenleri kurar. gecik: yeni eklenen bu kadar sn sonra belirir (elden çıkan yük yerine varınca)
static func kur(walls: Node3D, n: int, gecik := 0.0) -> void:
	var k := _dugum(walls)
	if k == null:
		return
	var asama := int(walls.get("gedik_onarim").get("asama_n"))
	for i in YERLER.size():
		var s: Array = YERLER[i]
		var var_mi: Node3D = k.get_node_or_null("y%d" % (i + 1))
		var olsun: bool = i < n and asama in s[3]
		if var_mi != null and not olsun:
			k.remove_child(var_mi)
			var_mi.queue_free()
		elif var_mi == null and olsun:
			var y := _koy(k, walls, i + 1, String(s[0]))
			if gecik > 0.0 and i + 1 == n:
				y.visible = false
				y.create_tween().tween_callback(y.show).set_delay(gecik)
	k.set("_n", n)


static func _koy(k: Node3D, walls: Node3D, n: int, tur: String) -> Node3D:
	var d := Node3D.new()
	d.name = "y%d" % n
	d.set_meta("tur", tur)
	d.transform = _yerel(walls, n)
	k.add_child(d)
	match tur:
		"barrel":      # setin kendi fıçısıyla aynı ağ: aşama kurulunca sıra değişmiş gibi durmaz
			var m := MeshInstance3D.new()
			m.mesh = IstSurlarAyrinti._fici_ag()
			m.material_override = IstSurlarAyrinti._fici_mat()
			m.position.y = 0.475
			d.add_child(m)
			_kati(d, Vector3(0.62, 0.95, 0.62), 0.475)
		"earth":
			MOLOZ.topak(d, Vector3(0, 0.02, 0.1), 0.62, Color("5a4630"), 40 + n)
			MOLOZ.topak(d, Vector3(0.08, 0.2, 0.14), 0.4, Color("644e36"), 50 + n)
			_kati(d, Vector3(0.8, 0.6, 0.7), 0.3)
		_:
			Yuk.model(d, tur)
	Props.strip_outlines(d)
	return d


## Yalnız oyuncuya katı: dövüşün yol araması ve ekip eskisi gibi
static func _kati(d: Node3D, boy: Vector3, y: float) -> void:
	var b := StaticBody3D.new()
	b.add_to_group("player_only")
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = boy
	c.shape = s
	c.position.y = y
	b.add_child(c)
	d.add_child(b)


## Dövüş başlıyor: geçidin içindeki yükler kalkar (gülle yardı); sonraki kur onları geri koyar
static func orta_ac(walls: Node3D) -> void:
	var k := _dugum(walls, false)
	if k == null:
		return
	for c in k.get_children():
		var yari := 1.3 if c.get_meta("tur", "") == "plank" else 0.0      # kalas geçide uzanıyorsa o da gider
		if absf((c as Node3D).position.x - float(walls.get("gedik_onarim").get("a_ref").gx)) - yari < GECIT - yari * 0.35:
			k.remove_child(c)
			c.queue_free()
