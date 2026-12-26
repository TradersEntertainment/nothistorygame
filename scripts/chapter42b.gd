extends Node3D
## Bölüm 42 (yalnız Bizans tarafı) — Talim (Tolga · 7 Nisan 1453, surların içi, Mesoteichion'un ardındaki meydan, sabah).
##
## Sultan'ın ordusu bir gün önce surların önüne geldi. Giustiniani (Ocak'ta yedi yüz adamla gelip kara surlarının
## savunmasını üstlenen Cenevizli) şehrin gönüllülerini ve tercümanını iç surun ardındaki meydanda talim ettirir.
## Bizans kayıtlarının ilk sayfası: iki gün sonra huruç (36b) var.
## Kullanıcı: "biri bize savaşmayı öğretsin osmanlı kampında ve surların içinde farklı bölümler".
##   1-5 Kılıç dersleri (Drill): yön, siper, karşılama, tekme, bitirici (adı olmayan saman kukla ve okçu Leon)
##   6 Merdiven itme: ahşap iskeleye arkadaki rampadan çık, merdivenin başına geç. Leon'un adamları tırmanır; tepeye
##     varmadan E basılı merdiveni it (merdiven devrilir, tırmanan samana düşer). İki kez; ikincisi daha hızlı. Alt üçte
##     birde itilirse merdiven oynar, yerine oturur (E bırakılıp yeniden basılır). Geç kalınırsa adam iskeleye çıkar,
##     tahta kılıçla dürter: yeniden.
##   7 Serbest talim: Leon gerçekten dövüşür (dört temiz darbe). Tespit karesi: talimi izleyen Giustiniani.
##   42.1 Talimi geçti (Leon'u yendi) · 42.2 Leon onu dövdü
## Dallanma: Bölüm 36 (Huruç) Leon'un ilk sözü talimi hatırlar.
##   Leon esir düşmediyse (36.2 değilse) sonraki çarpışmalarda unutulan tekmeyi/bitiriciyi hatırlatır (Mentor);
##   Bölüm 15 İnsanların Akıbeti'nde yazılır.
##   --autotest[=lose]   (varsayılan: 42.1; lose: serbest talimde bot savunmasız durur)

const YARD_AT := Vector3(-16.0, 0.0, -20.0)
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const Zemin := preload("res://scripts/level/zemin.gd")
const Kir := preload("res://scripts/level/kir_esya.gd")
const Cephe := preload("res://scripts/level/cephe.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Kosk := preload("res://scripts/level/saray_kosk.gd")
const GIUST_AT := Vector3(3.4, 0.0, 6.2)
const LEON_LOOK := {"coat": Color("5a6a7a"), "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": false}
const GIUST_LOOK := {"face": "giustiniani", "coat": Color("8a8e96"), "pants": Color("3a3a40"), "hat": "condottiero",
	"beard": true, "skin": Color("e0b08a")}
const MEN := [
	{"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "mustache": true},
	{"coat": Color("8a8e96"), "pants": Color("2a2a30"), "hat": "helm", "beard": true},
	{"coat": Color("4a3a2e"), "pants": Color("4a3a2a"), "hat": "", "mustache": true, "beard": true},
	{"coat": Color("3a4a6a"), "pants": Color("3a2a22"), "hat": "helm"},
	{"coat": Color("6a5a48"), "pants": Color("2a2a30"), "hat": "", "beard": true},
	{"coat": Color("d8d0c0"), "pants": Color("4a3a2a"), "hat": "helm", "mustache": true},
]
const PUSH_HOLD := 0.8
const ITIS_ESIK := 0.34             # tırmanan merdivenin bu oranından aşağıdayken itilen merdiven oynar, geri oturur
const YATIK := 63.0                 # itilen merdiven saman yığınının üstüne yatar (76° iken içinden geçiyordu)

var walls: LandWalls
## TAŞIMA-12: sur seti ve şehir yanı kaydırması (eski: 0; yeni: SurSet.sehir_ofs — iç surun şehir yüzüne göre aynı yer)
var sur: SurSet
var S := Vector3.ZERO
var yard: TrainingYard
var player: Player
var hud: Hud
var drill: Drill
var giust: Person
var leon: Duelist
var kukla: Duelist
var cam: TespitCam
var climber: Person
var yardimci: Person                # devrilen merdiveni tırmananla birlikte kaldıran gönüllü
var siradaki: Person                # balyada sırasını bekleyen: oyuncudan sonra halkaya o girer
var _erken_t := 0.0                 # "erken ittin" yazısının kalan süresi
var _kuruldu := true                # merdiven dayalı, tırmanan dibinde
var phase := "intro"
var _outcome := ""
var _photo := ""
var pushed := 0
var late := 0
var _hold := 0.0
var _climb_t := -1.0                # tırmananın merdivendeki yüksekliği (m); < 0 merdivende değil


func _ready() -> void:
	GameState.snapshot(42)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(false)
	hud.set_signal(0)
	# TAŞIMA-12: sur fonda yeni surun Mesoteikhion kesimi, SAĞLAM kip (7 Nisan; 28o kalıbı); `--eskisur=42b` eski set.
	# Meydan şehir yanında: iç surun şehir yüzüne göre aynı uzaklıkta (SurSet.sehir_ofs)
	sur = SurSet.sec("42b", false, "mesoteikhion", true)
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		ss.dolgu = 0.0           # 7 Nisan: hendek boş, köprü yok (iki gün sonra 36b'de adamlar sokar); dolu hendekle kuruluyordu
		ss.kalas = false
		walls = ss
		S = sur.sehir_ofs(0.0)
	walls.intact = true                 # 7 Nisan: bombardıman başlamadı
	add_child(walls)
	walls.set_repair(LandWalls.STAGES)
	walls.make_day()
	_build()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


# ================================================================ kurulum

func _build() -> void:
	yard = TrainingYard.new("B")
	add_child(yard)
	yard.global_position = YARD_AT + S
	if GameState.autotest and not sur.eski_mi:
		_t12_engel()
	yard.rotation.y = PI                # iskele iç sura dönük (yerel -z = dünya +z), giriş şehir tarafında
	if TrainingYard.Talim.acik():
		_mahalle()
	# Sultan'ın ordusu dün geldi: sur yolunda ve kulelerde nöbet var (surun üstü bomboştu, talimin acelesi anlaşılmıyordu)
	Garrison.land_walls(self, [], [], [Vector2(YARD_AT.x - 9.0, YARD_AT.x + 9.0)], 4207, 47.0, true, false, false, null if sur.eski_mi else sur)
	Garrison.sakin_yap(self)      # daha hücum yok: bakınırlar
	_sur_isi()
	giust = Person.new(GIUST_LOOK)
	giust.set_meta("spk", "SPK_GIUST")
	giust.set_meta("no_yield", true)
	add_child(giust)
	giust.global_position = yard.at(GIUST_AT)
	giust.face_toward(yard.at(TrainingYard.RING))
	kukla = yard.make_kukla("B")
	kukla.npc_killed = true
	leon = Duelist.new(LEON_LOOK, "spathion", 0.4, true)
	leon.name_key = "SPK_LEON"
	leon.body.set_meta("spk", "SPK_LEON")
	leon.drill = true
	leon.max_hp = 99999.0
	leon.hp = leon.max_hp
	leon.damage = 6.0
	leon.set_meta("no_finish", true)
	add_child(leon)
	leon.global_position = yard.at(TrainingYard.PARTNER)
	TrainingYard.woodify(leon.sword)
	# Meydanın canlısı: iki çift talimde, iki okçu hedefe atar, iki gönüllü balyada sırasını bekler
	yard.add_sparring_pair(Vector3(7.6, 0, -2.0), [MEN[0], MEN[1]], "spathion")
	yard.add_sparring_pair(Vector3(-7.4, 0, 8.6), [MEN[2], MEN[3]], "spathion")
	for k in 2:
		var a := Person.new(MEN[4 + k])
		a.set_meta("gderi_tip", "biz_sivil")      # G25b: kadro modeli tipi
		a.set_meta("no_talk", true)
		add_child(a)
		a.global_position = yard.at(Vector3(-8.5 + k * 1.2, 0, 4.5 + k * 0.6))
		var hf: Vector3 = [Vector3(-8.75, 1.1, -3.8), Vector3(-7.05, 1.1, -4.1)][k]      # karşısındaki saman hedefin yüzü
		a.face_toward(yard.at(Vector3(hf.x, 0, hf.z)))
		a.equip("bow")
		var loop := preload("res://scripts/npc/archer_loop.gd").new()
		loop.reach = Vector2(7.0, 9.5)
		if TrainingYard.Talim.acik():
			loop.hedef = yard.at(hf)      # hedefe atar (oklar iki yana saçılıp toprağa düşüyordu)
		a.add_child(loop)
	for k in 2:
		var s := Person.new(MEN[(k + 2) % MEN.size()])
		s.set_meta("gderi_tip", "biz_sivil")      # G25b: kadro modeli tipi
		s.set_meta("no_talk", true)
		add_child(s)
		s.global_position = yard.at(TrainingYard.RING + Vector3(-TrainingYard.RING_R - 1.6, 0.0 if TrainingYard.Talim.acik() else 0.7, -1.0 + k * 1.0))
		s.face_toward(yard.at(TrainingYard.RING))
		s.set_activity("sit")
		siradaki = s
	# Merdivene tırmanacak gönüllü (Leon'un adamı): merdivenin dibinde bekler
	climber = Person.new(MEN[5])
	climber.set_meta("no_talk", true)
	climber.set_meta("spk", "SPK_VOLUNTEER")      # gönüllünün kendi sesi (Leon'un gövdesi değil)
	climber.set_meta("climber", true)
	add_child(climber)
	_climber_home()
	yardimci = Person.new(MEN[4].merged({"coat": Color("5a4a5e"), "mustache": true}, true))
	yardimci.set_meta("gderi_tip", "biz_sivil")
	yardimci.set_meta("no_talk", true)
	add_child(yardimci)
	yardimci.global_position = yard.at(YARDIM_AT)
	yardimci.face_toward(yard.ladder.global_position)
	drill = Drill.new()
	add_child(drill)
	drill.setup(self, hud, player, yard, "D42B", "spathion")
	drill.teacher = giust
	drill.teacher_spk = "SPK_GIUST"
	drill.partner = leon
	drill.partner_spk = "SPK_LEON"
	drill.kukla = kukla


## Meydanın şehir yanı: sur dibindeki boş ovaydı; surların içinde olduğumuz okunsun diye evler, bahçe ağaçları, ev önleri
func _mahalle() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4253
	var l: Array = []
	var koy := func(p: Vector3, don: Vector3, v: int) -> void:      # p, don: meydanın yerelinde; don evin arkasına doğru
		var c := yard.at(p)
		var a := (yard.global_basis * don).normalized()
		l.append({"c": Vector2(c.x, c.z), "away": Vector2(a.x, a.z), "v": v, "yaw": 0.0, "s": Vector3(8, 8, 8), "col": Color.WHITE})
	for k in 11:
		koy.call(Vector3(-54.0 + k * 10.8 + r.randf_range(-0.8, 0.8), 0, 33.0 + r.randf_range(-1.2, 1.2) + 5.0 * float(k % 4 == 1)), Vector3(r.randf_range(-0.10, 0.10), 0, 1), k * 5 + 2)
		koy.call(Vector3(-60.0 + k * 11.6, 0, 52.0 + r.randf_range(-2.0, 2.0)), Vector3(0, 0, 1 if k % 3 else -1), k * 7 + 1)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			koy.call(Vector3(s * (36.0 + r.randf_range(-1.0, 1.5)), 0, 20.0 - k * 11.0), Vector3(s, 0, r.randf_range(-0.12, 0.12)), 4 + k * 3 + int(s))
	# Yanlarda arka sıra: mahallenin iki ucunda ufka kadar boş ova görünüyordu
	var r2 := RandomNumberGenerator.new()
	r2.seed = 4259
	for s: float in [-1.0, 1.0]:
		for k in 4:
			koy.call(Vector3(s * (54.0 + r2.randf_range(-1.5, 1.5)), 0, 21.0 - k * 12.0), Vector3(s, 0, r2.randf_range(-0.1, 0.1)), 6 + k * 4 + int(s))
	var y := yard.global_position.y - 0.05
	# Şehrin kendi ev kiti (IstEvler): yakın sıra ayrıntılı, arka sıra sade
	var eski_v2 := IstSehir.v2
	IstSehir.v2 = true
	var liste := IstEvler.ornekler(2) + IstEvler.ornekler(3)
	var dipler: Array = []      # [ev, yarım ölçü, arka mı]
	for h: Dictionary in l:
		var v: int = liste[int(h["v"]) % liste.size()]
		var yl := yard.to_local(Vector3((h["c"] as Vector2).x, 0, (h["c"] as Vector2).y))
		var arka: bool = yl.z > 45.0 or absf(yl.x) > 50.0 and yl.z < 26.0
		var m := MeshInstance3D.new()
		m.name = "SurDibiEvi"
		m.mesh = IstEvler.mesh(v, "dukkan" if int(h["v"]) % 5 == 0 else "sira", 1 if arka else 0)
		var a: Vector2 = h["away"]
		m.transform = Transform3D(Basis(Vector3.UP, atan2(-a.x, -a.y)), Vector3((h["c"] as Vector2).x, y, (h["c"] as Vector2).y))
		add_child(m)
		var kb := m.mesh.get_aabb()
		dipler.append([m.transform * Vector3(kb.get_center().x, 0, kb.get_center().z), Vector2(kb.size.x, kb.size.z) * 0.5, m.transform.basis, arka, v, "dukkan" if int(h["v"]) % 5 == 0 else "sira", m.transform])
	_yan_duvarlar(dipler)
	IstSehir.v2 = eski_v2
	_sokak(dipler)
	_sokak_hayati(dipler)
	var xf := [[], [], []]
	var rk := [[], [], []]
	for k in 34:
		var t := 0 if k % 3 else 1
		var q := Vector3(r.randf_range(-58.0, 58.0), 0, r.randf_range(24.0, 27.0) if k % 2 else r.randf_range(43.0, 47.0))
		if k % 5 == 0:
			q = Vector3((1.0 if k % 2 else -1.0) * r.randf_range(26.0, 29.0), 0, r.randf_range(-14.0, 24.0))
		if absf(q.x) < 5.0 and q.z < 30.0:
			continue      # meydana gelen yol açık
		if k % 4 == 1:
			t = 2
		var c := yard.at(q)
		(xf[t] as Array).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.75, 1.15)), Vector3(c.x, y - 0.05, c.z)))
		(rk[t] as Array).append(Color.WHITE.darkened(r.randf() * 0.18))
	for k in 44:      # mahallenin dış kenarı: ağaçlar ufkun boş çizgisini örter
		var q := Vector3((1.0 if k % 2 else -1.0) * r2.randf_range(63.0, 74.0), 0, -18.0 + k * 1.9 + r2.randf_range(-1.5, 1.5))
		if k >= 34:
			q = Vector3(-66.0 + (k - 34) * 14.0 + r2.randf_range(-4.0, 4.0), 0, r2.randf_range(64.0, 72.0))
		var t: int = [0, 1, 2, 1, 0][k % 5]
		var c := yard.at(q)
		(xf[t] as Array).append(Transform3D(Basis(Vector3.UP, r2.randf() * TAU).scaled(Vector3.ONE * r2.randf_range(0.85, 1.25)), Vector3(c.x, y - 0.1, c.z)))
		(rk[t] as Array).append(Color.WHITE.darkened(r2.randf() * 0.2))
	for t in 3:
		if not (xf[t] as Array).is_empty():
			Scenery.scatter(self, Scenery.AgacKume.ag(["servi", "cinar", "cali"][t], [7.5, 6.5, 1.6][t]), xf[t], rk[t]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Evlerin açıkta kalan yan duvarları (kitte dümdüz boş): pencere, çatkı, dökülmüş sıva, çatlak, saçak altı akıntı lekesi,
## üç duvarda sarmaşık. Tek ağ; bitişikteki evin kapattığı yan atlanır
func _yan_duvarlar(dipler: Array) -> void:
	var d := Dressing.new(4261)
	var r := RandomNumberGenerator.new()
	r.seed = 4261
	var leke: Array = []
	var sarma := 0
	for i in dipler.size():
		var e: Array = dipler[i]
		if bool(e[3]):
			continue
		var bo: Vector3 = IstEvler.dims(e[4])      # cephe, saçak, derinlik
		var p := IstEvler.plan(bo.x, bo.z, bo.y, IstEvler._tohum(e[4], e[5]), e[5])
		var t: Transform3D = e[6]
		for s: float in [-1.0, 1.0]:
			if s > 0.0 and bool(p["merdiven"]):
				continue
			# Duvarın komşu evin örtmediği en uzun parçası (geride duran komşu yalnız arka yarıyı kapatıyor)
			var acik := Vector2.ZERO      # [başı, boyu]
			var bas := 0.0
			var ADIM := bo.z / 24.0
			for q in 25:
				var z := -bo.z * 0.5 + (q + 0.5) * ADIM
				var w := t * Vector3(s * (bo.x * 0.5 + 0.7), 0, z)
				var kapali := q == 24
				for j in dipler.size():
					if j != i and not kapali:
						var b2: Vector3 = IstEvler.dims(dipler[j][4])
						var u := (dipler[j][6] as Transform3D).affine_inverse() * w
						kapali = absf(u.x) < b2.x * 0.5 + 0.1 and absf(u.z) < b2.z * 0.5 + (0.8 if u.z > 0.0 else 0.1)
				if kapali:
					if q * ADIM - bas > acik.y:
						acik = Vector2(bas, q * ADIM - bas)
					bas = (q + 1) * ADIM
			if acik.y < 2.4:
				continue
			var en := acik.y
			var n := (t.basis.x * s).normalized()
			var yuz := t * Vector3(s * bo.x * 0.5, 0, -bo.z * 0.5 + acik.x + en * 0.5)
			d.at(yuz, atan2(n.x, n.z))
			Cephe.yan_duvar(d, r, en, bo.y, float(p["gf"]), p["ahsap"], p["kepenk"], p["ust"], int(p["bicim"]) == 3)
			var yb := Basis(Vector3.UP, atan2(n.x, n.z))
			leke.append(Transform3D(yb * Basis.from_scale(Vector3(en - 0.06, 1.5, 1)), yuz + n * 0.006 + Vector3(0, bo.y - 0.76, 0)))
			leke.append(Transform3D(yb * Basis(Vector3.BACK, PI) * Basis.from_scale(Vector3(en - 0.06, 1.1, 1)), yuz + n * 0.007 + Vector3(0, 0.55, 0)))
			var uz := yard.to_local(yuz)
			if sarma < 3 and uz.z < 42.0 and absf(uz.x) < 26.0 and r.randf() < 0.55:
				sarma += 1
				Kosk.sarmasik(self, yuz + yb * Vector3(en * (0.3 if sarma % 2 else -0.3), 0, 0) + n * 0.03, n, 2.6, bo.y - 1.1, 40 + sarma)
	d.at(Vector3.ZERO)
	d.build(self)
	Cephe.is_lekeleri(self, "is_ust", leke, 0.4)


## Yan yana evlerin arası bahçe duvarıyla kapanır, ardında bir meyve ağacı durur (evler çayıra tek tek bırakılmış kutular gibiydi)
func _bahce_duvarlari(dipler: Array, yer: Callable) -> void:
	var on: Array = []      # sokağa bakan sıra, soldan sağa
	for e: Array in dipler:
		var yl := yard.to_local((e[6] as Transform3D).origin)
		if yl.z > 30.0 and yl.z < 42.0:
			on.append([yl.x, e])
	on.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var r := RandomNumberGenerator.new()
	r.seed = 4273
	var dv: Array = []
	var ag := {"incir": [], "nar": []}
	var asili := 0
	_baca_dumani(dipler)
	for i in on.size() - 1:
		var uc: Array = []
		for k in 2:
			var e: Array = on[i + k][1]
			var t: Transform3D = e[6]
			var bo: Vector3 = IstEvler.dims(e[4])
			var oteki: Vector3 = ((on[i + 1 - k][1] as Array)[6] as Transform3D).origin
			uc.append(t * Vector3(signf((t.affine_inverse() * oteki).x) * (bo.x * 0.5 - 0.1), 0, 0))
		var a := Vector2(uc[0].x, uc[0].z)
		var b := Vector2(uc[1].x, uc[1].z)
		var L := a.distance_to(b)
		if L < 0.9 or L > 9.0:
			continue
		var yon := rad_to_deg(atan2(b.x - a.x, b.y - a.y))
		var o := a.lerp(b, 0.5)
		var zem: float = (yer.call(0.0, 33.0) as Vector3).y
		var boy := r.randf_range(1.65, 2.15)
		var n := maxi(1, roundi(L / 0.9))
		for q in n:
			var m := a.lerp(b, (q + 0.5) / n)
			dv.append([Vector3(m.x, 0, m.y), yon, 0.4, L / n + 0.03, zem - 0.4, zem + boy + r.randf_range(-0.09, 0.09) - (0.55 * r.randf() if q % 4 == 2 else 0.0), zem])
		Mutfak.kati(self, Vector3(0.44, boy, L), Vector3(o.x, zem + boy * 0.5, o.y), yon)
		if L > 2.4 and asili < 2:      # iki evin arasına gerilmiş ipte çamaşır (evler boş kabuk gibiydi)
			asili += 1
			var ona := (yard.at(Vector3(0, 0, -0.75)) - yard.at(Vector3.ZERO)) as Vector3
			var i0 := Vector3(a.x, zem + 2.35, a.y) + ona
			var i1 := Vector3(b.x, zem + 2.45, b.y) + ona
			load("res://scripts/level/talim_model.gd").ip(i0, i1, self, 0.09)
			var nc := clampi(int((L - 0.5) / 1.05), 1, 4)
			for q in nc:
				var tt := (q + 0.5) / nc
				Dressing.CAMASIR.asili(self, i0.lerp(i1, tt) - Vector3(0, 0.09 * 4.0 * tt * (1.0 - tt), 0), 0.76, 0.82, [Color("e6dfd0"), Color("8a94a0"), Color("c0a074"), Color("9a6a58")][(q + asili) % 4], (q + i) % 3,
					rad_to_deg(atan2(-(i1.z - i0.z), i1.x - i0.x)))
		var geri := yard.at(Vector3(0, 0, 3.4)) - yard.at(Vector3.ZERO)
		(ag[["incir", "nar"][i % 2]] as Array).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.85, 1.1)), Vector3(o.x + geri.x, zem - 0.05, o.y + geri.z)))
	if not dv.is_empty():
		load("res://scripts/level/karadan_kit.gd").orgu_duvar(self, dv, Color("a08f74"), 4274, 0.0)
	for t: String in ag:
		if not (ag[t] as Array).is_empty():
			var renk: Array = []
			for k in (ag[t] as Array).size():
				renk.append(Color.WHITE.darkened(0.06 * (k % 3)))
			Scenery.scatter(self, load("res://scripts/level/bitki_kit.gd").agac(t, 1), ag[t], renk).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Birkaç evin bacası tüter (bacalar soğuktu: mahalle terk edilmiş gibi duruyordu). Tek çoklu ağ
func _baca_dumani(dipler: Array) -> void:
	var xf: Array = []
	for i in dipler.size():
		var e: Array = dipler[i]
		var bo: Vector3 = IstEvler.dims(e[4])
		var th: int = IstEvler._tohum(e[4], e[5])
		var p := IstEvler.plan(bo.x, bo.z, bo.y, th, e[5])
		if not bool(p["baca"]) or String(p["cati"]) != "kiremit" or i % 2:
			continue
		var bx := (float(int(p["tohum"]) % 5) / 4.0 - 0.5) * bo.x * 0.6
		xf.append(Transform3D(Basis(), (e[6] as Transform3D) * Vector3(bx, bo.y + IstEvler.RISE + 1.15, -bo.z * 0.22)))
	xf = xf.slice(0, 5)
	if xf.is_empty():
		return
	var qm := QuadMesh.new()
	qm.subdivide_depth = 9
	var sh := Shader.new()
	sh.code = load("res://scripts/world/horn_world.gd").DUMAN_SH
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = qm
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var di := MultiMeshInstance3D.new()
	di.name = "BacaDumani"
	di.multimesh = mm
	di.material_override = sm
	di.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	di.extra_cull_margin = 20.0
	di.set_meta("no_walk", true)
	di.set_meta("soft", true)
	add_child(di)


## Sokağın gündelik hâli (yol geniş ve bomboştu): çuvallı kağnı, el arabası, kapı önlerinde testiler, tavuklar, gölgelik altında
## küpler; eşiğini süpüren kadın, laflayan iki komşu, sepet taşıyan adam
func _sokak_hayati(dipler: Array) -> void:
	var yer := func(x: float, z: float) -> Vector3:
		return yard.at(Vector3(x, 0.012 + 0.05 * smoothstep(20.0, 34.0, z) + 0.05 * smoothstep(2.0, 12.0, maxf(absf(x) - 12.0, maxf(z - 13.0, 0.0))), z))
	var k := Node3D.new()
	k.name = "SokakKagnisi"
	add_child(k)
	k.global_position = yer.call(4.2, 22.4)
	k.rotation.y = 1.32
	if GModel.var_mi("kagni2"):
		GModel.koy(k, "kagni2", Vector3(0, 0, 0.85), 0.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.85}))
		Mutfak.kati(k, Vector3(1.8, 1.2, 2.1), Vector3(0, 0.6, 0))
		Mutfak.kati(k, Vector3(0.3, 0.8, 1.7), Vector3(0, 0.4, 1.85))
		for i in 4:
			Mutfak.esya(k, "esya_barut_torbasi", Vector3([-0.28, 0.3, -0.26, 0.05][i], [0.76, 0.76, 0.76, 1.14][i], [-0.6, -0.55, 0.1, -0.4][i]),
				Vector3(0.52, 0.44, 0.46), i * 73.0, {"doygunluk": 0.45, "ton": [Color(0.95, 0.88, 0.74), Color(0.84, 0.76, 0.62)][i % 2]})
	if GModel.koy(self, "el_arabasi", yer.call(-13.4, 26.3), 64.0, {"uyum": "boy", "boy": 0.82, "kat": "ahsap", "doygunluk": 0.5, "ton": Color(0.9, 0.84, 0.76)}) != null:
		Mutfak.kati(self, Vector3(1.3, 0.8, 1.3), (yer.call(-13.4, 26.3) as Vector3) + Vector3(0, 0.4, 0))
	# Kapı önlerinde ikişer üçer testi, küp ve sepet (tür başına tek çoklu ağ)
	var testi: Array = []
	var comlek: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 4267
	var ev := -1
	for i in dipler.size():
		var e: Array = dipler[i]
		if bool(e[3]):
			continue
		var bo: Vector3 = IstEvler.dims(e[4])
		var t: Transform3D = e[6]
		var yl := yard.to_local(t.origin)
		if absf(yl.x) > 30.0:
			continue
		if ev < 0 and yl.x > 6.0:
			ev = i
		var sx := -1.0 if i % 2 else 1.0
		for q in 2 + i % 3:
			var c := t * Vector3(sx * (bo.x * 0.5 - 0.35 - q * 0.42), 0, bo.z * 0.5 + 0.32 + 0.1 * (q % 2))
			var h := r.randf_range(0.36, 0.52)
			c.y = (yer.call(0.0, yard.to_local(c).z) as Vector3).y + h * 0.5 - 0.012
			(testi if (q + i) % 3 else comlek).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(Vector3(h * 0.66, h, h * 0.66) if (q + i) % 3 else Vector3(h * 0.84, h * 0.78, h * 0.84)), c - Vector3(0, 0.0 if (q + i) % 3 else h * 0.11, 0)))
	Mutfak.coklu(self, "esya/el/esya_testi", testi, {"duz": true, "doygunluk": 0.62, "ton": Color(0.86, 0.8, 0.74)})
	Mutfak.coklu(self, "esya/esya_toprak_comlek", comlek, {"duz": true, "doygunluk": 0.68, "ton": Color(0.88, 0.83, 0.77)})
	# Bir evin yan duvarına kurulmuş gölgelik: altında küpler ve sepet
	if ev >= 0:
		var bo: Vector3 = IstEvler.dims(dipler[ev][4])
		var t: Transform3D = dipler[ev][6]
		var ic := t.affine_inverse() * (yer.call(0.0, 24.0) as Vector3)
		var s := signf(ic.x)
		var c := t * Vector3(s * (bo.x * 0.5 + 1.1), 0, bo.z * 0.5 - 1.9)
		c.y = (yer.call(0.0, yard.to_local(c).z) as Vector3).y
		var g := Mutfak.golgelik(self, c, Vector2(2.5, 1.8), Color("a8906a"), 1.0, 7)
		var n := t.basis.x * s
		g.rotation.y = atan2(n.x, n.z)
		for q: Array in [["esya_fici", -0.75, -0.35, Vector3(0.52, 0.72, 0.52)], ["esya_sepet", -0.1, -0.45, Vector3(0.46, 0.34, 0.46)], ["esya_sepet", 0.45, -0.3, Vector3(0.4, 0.3, 0.4)], ["esya_toprak_comlek", 0.92, -0.4, Vector3(0.36, 0.4, 0.36)]]:
			Mutfak.esya(g, q[0], Vector3(q[1], 0.0, q[2]), q[3], float(q[1]) * 190.0)
	_bahce_duvarlari(dipler, yer)
	# Tavuklar (yaklaşınca kaçışır; yakalanmaz)
	for i in 5:
		var hen := Chicken.new()
		var m: Vector3 = yer.call(-3.5 + 1.1 * (i % 3), 22.6 + 0.9 * (i / 3))
		var a: Vector3 = yer.call(-7.0, 20.6)
		var b: Vector3 = yer.call(1.2, 26.4)
		hen.yard = Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(a.x - b.x), absf(a.z - b.z))
		hen._catch_cd = 1.0e9
		add_child(hen)
		hen.global_position = m
	# Komşular
	var kisi := func(renk: Color, p: Vector3, bak: Vector3, ek: Dictionary) -> Person:
		var o := {"coat": renk, "pants": Color("3a3230"), "skin": Color("d8b090")}
		o.merge(ek, true)
		var q := Person.new(o)
		q.set_meta("no_talk", true)
		q.set_meta("gderi_tip", "biz_sivil")
		add_child(q)
		q.global_position = p
		q.face_toward(bak)
		return q
	var kadin: Person = kisi.call(Color("6a5a7a"), yer.call(-7.6, 26.6), yer.call(-6.4, 25.4), {"skirt": true, "hat": "bun", "hair": Color("3a2a1e")})
	kadin.set_activity("sweep")
	kadin.give_tool("broom")
	var k1: Vector3 = yer.call(6.6, 21.6)
	var k2: Vector3 = yer.call(7.5, 22.3)
	(kisi.call(Color("5a6a4a"), k1, k2, {"beard": true}) as Person).set_activity("sohbet_el")
	(kisi.call(Color("7a4a3a"), k2, k1, {"mustache": true, "beard": false, "hair": Color("4a3626")}) as Person).set_activity("sohbet_dinle")
	var yol: Array[Vector3] = []
	for i in 7:
		yol.append(yer.call(-22.0 + i * 6.4, 24.6 if i % 2 else 26.0))
	var tas: Person = kisi.call(Color("4a5a6a"), yol[1], yol[2], {"beard": true, "hair": Color("6a5a4a")})
	tas.set_meta("walker", true)
	tas.carry("basket")
	var w := Walker.new()
	w.nodes = yol
	w.seed_value = 4271
	w.space_owner = self
	w.person = tas
	add_child(w)


## Sur dibi mahallesinin yeri: evlerin önünden geçen toprak sokak, meydana inen yol, kapı patikaları, duvar diplerinde
## toprak, aralarda ot ve çiçek (meydanla evlerin arası dümdüz tek renk yeşil levhaydı)
func _sokak(dipler: Array) -> void:
	var mat := Zemin.kopya("sehir")
	mat.set_shader_parameter("ipucu", Color("7f8857"))
	var c0 := yard.global_position
	var alan := Rect2(c0.x - 78.0, c0.z - 78.0, 156.0, 156.0)
	var a := Zemin.asinma_baslat(null, alan, 0.4, mat)
	var w := func(x: float, z: float) -> Vector2:
		var v := yard.at(Vector3(x, 0, z))
		return Vector2(v.x, v.z)
	var cadde := PackedVector2Array()
	for k in 14:
		cadde.append(w.call(-65.0 + k * 10.0, 25.4 + 1.1 * sin(k * 1.7)))
	Zemin.asinma_yol(a, cadde, 11.0, Zemin.YOL, 0.42)      # çakıl çayıra birden dönmesin: iki yanda seyrelen kenar
	Zemin.asinma_yol(a, cadde, 7.6, Zemin.YOL, 0.7)
	Zemin.asinma_yol(a, cadde, 5.4)
	Zemin.asinma_yol(a, cadde, 2.0, Zemin.CAMUR, 0.45)
	Zemin.asinma_yol(a, PackedVector2Array([w.call(0.4, 11.0), w.call(-0.5, 17.0), w.call(0.6, 25.0)]), 4.4)
	for s: float in [-1.0, 1.0]:
		Zemin.asinma_yol(a, PackedVector2Array([w.call(s * 30.0, 25.0), w.call(s * 31.0, 8.0), w.call(s * 30.4, -6.0), w.call(s * 22.0, -12.0), w.call(s * 9.0, -9.0)]), 3.0, Zemin.YOL, 0.85)
	for d: Array in dipler:
		var o := Vector2((d[0] as Vector3).x, (d[0] as Vector3).z)
		var b: Basis = d[2]
		var y: Vector2 = d[1]
		var on := Vector2(b.z.x, b.z.z).normalized()
		Zemin.asinma_kutu(a, o, y, atan2(b.x.z, b.x.x), 1.1)
		if not bool(d[3]):
			Zemin.asinma_cizgi(a, o + on * y.y, o + on * (y.y + 5.0), 2.6, Zemin.YOL, 0.9)      # kapıdan sokağa
			Zemin.asinma_daire(a, o + on * (y.y + 0.8), 2.4, Zemin.YOL, 0.8)
	mat.set_shader_parameter("asinma", ImageTexture.create_from_image(a["img"]))
	mat.set_shader_parameter("asinma_alan", Vector4(alan.position.x, alan.position.y, alan.size.x, alan.size.y))
	mat.set_shader_parameter("asinma_acik", 1.0)
	# Yer ağı: meydanın toprağının altından başlar, uzakta hafif yükselir, dış kenarda yere iner
	const N := 78
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in N + 1:
		for i in N + 1:
			var x := lerpf(-76.0, 76.0, float(i) / N)
			var z := lerpf(-21.0, 74.0, float(j) / N)
			var u := maxf(absf(x) - 12.0, maxf(z - 13.0, 0.0))
			var ken := minf(76.0 - absf(x), minf(z + 21.0, 74.0 - z))
			st.set_color(Color.WHITE)
			st.set_normal(Vector3.UP)
			st.add_vertex(yard.at(Vector3(x, 0.008 + 0.05 * smoothstep(2.0, 12.0, u) + 0.05 * smoothstep(20.0, 34.0, z) - 0.5 * (1.0 - smoothstep(0.0, 2.0, ken)), z)))
	for j in N:
		for i in N:
			var q := j * (N + 1) + i
			for k: int in [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]:
				st.add_index(k)
	var mi := MeshInstance3D.new()
	mi.name = "MahalleYeri"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("zemin", true)
	add_child(mi)
	var im: Image = a["img"]
	var bos := func(x: float, z: float) -> bool:
		var l := yard.to_local(Vector3(x, 0, z))
		if absf(l.x) < 14.0 and l.z < 15.5:
			return false
		var p := im.get_pixel(clampi(int((x - alan.position.x) / 0.4), 0, im.get_width() - 1), clampi(int((z - alan.position.y) / 0.4), 0, im.get_height() - 1))
		return maxf(p.r, p.a) < 0.35
	var u0: Vector2 = w.call(-40.0, -10.0)
	var u1: Vector2 = w.call(40.0, 32.0)
	Kir.ortu(self, Rect2(Vector2(minf(u0.x, u1.x), minf(u0.y, u1.y)), (u1 - u0).abs()), yard.global_position.y + 0.03, 4255, bos, 3.2)


const YARDIM_AT := Vector3(-1.7, 0.0, -5.3)

## Surun şehir yanı da boş durmaz (nöbetçiler ovaya bakıyor, meydandan görünmüyordu): siperin ardında iki mızraklı gezer,
## sur merdiveninden üç kişi çuval ve fıçı çıkarır
const MERDIVEN_Z := -7.15
const MERDIVEN_X := Vector2(9.6, 32.0)

func _sur_isi() -> void:
	if sur.eski_mi:
		return
	for i in 3:
		await get_tree().physics_frame
	for k in 2:
		var m := Garrison.man(self, Vector3([-30.0, -4.0][k], sur.ic_yol_y(), -5.3), 0.0, 71 + k, "spear")
		_devriye(m, [Vector2(-34.0, -19.0), Vector2(-13.0, 1.0)][k], 2.0 + k * 3.0)
	# Basamakların yüksekliği (her çeyrek metrede)
	var boy: Array[float] = []
	var uz := get_world_3d().direct_space_state
	var x := MERDIVEN_X.x
	while x < MERDIVEN_X.y:
		var v := uz.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 16.0, MERDIVEN_Z), Vector3(x, -3.0, MERDIVEN_Z)))
		var h: float = v["position"].y if v.has("position") else NAN
		if is_nan(h) or (not boy.is_empty() and absf(h - boy[-1]) > 0.9):
			break
		boy.append(h)
		if h > sur.ic_yol_y() - 0.15:
			break
		x += 0.25
	if boy.size() < 20 or boy[-1] - boy[0] < 6.0:
		return
	preload("res://scripts/level/mutfak.gd").cuval(self, Vector3(MERDIVEN_X.x - 1.5, boy[0], MERDIVEN_Z - 0.2), Vector3(0.5, 0.62, 0.42), 0.4)
	preload("res://scripts/level/mutfak.gd").cuval(self, Vector3(MERDIVEN_X.x - 1.9, boy[0], MERDIVEN_Z + 0.35), Vector3(0.46, 0.56, 0.4), 1.7)
	preload("res://scripts/level/mutfak.gd").cuval(self, Vector3(MERDIVEN_X.x - 1.2, boy[0], MERDIVEN_Z - 0.75), Vector3(0.48, 0.5, 0.4), 2.6)
	for k in 3:
		_tasiyici(Garrison.man(self, Vector3(MERDIVEN_X.x, boy[0], MERDIVEN_Z), PI * 0.5, 81 + k, ""), boy, k)


func _basamak_y(boy: Array[float], x: float) -> float:
	var u := clampf((x - MERDIVEN_X.x) / 0.25, 0.0, boy.size() - 1.001)
	var i := int(u)
	return lerpf(boy[i], boy[i + 1], u - i)


func _surda_yuru(p: Person, hedef: Vector3, hiz: float, boy: Array[float] = []) -> void:
	while is_instance_valid(p):
		await get_tree().process_frame
		if get_tree().paused or not is_instance_valid(p):
			continue
		var dt := get_process_delta_time()
		var d := hedef - p.global_position
		d.y = 0.0
		var n := p.global_position + d.normalized() * minf(hiz * dt, d.length())
		if not boy.is_empty():
			n.y = _basamak_y(boy, n.x)
		p.global_position = n
		if d.length() <= hiz * dt:
			return
		p.rotation.y = lerp_angle(p.rotation.y, atan2(d.x, d.z), 1.0 - exp(-9.0 * dt))


func _devriye(p: Person, ara: Vector2, gec: float) -> void:
	await get_tree().create_timer(gec, false).timeout
	var ucta := false
	while is_instance_valid(p):
		ucta = not ucta
		await _surda_yuru(p, Vector3(ara.y if ucta else ara.x, p.global_position.y, p.global_position.z), 0.95)
		if not is_instance_valid(p):
			return
		p.create_tween().tween_property(p, "rotation:y", PI + (0.35 if ucta else -0.35), 0.6)      # siperden meydana bakar
		await get_tree().create_timer(4.5, false).timeout


func _tasiyici(p: Person, boy: Array[float], k: int) -> void:
	var alt := Vector3(MERDIVEN_X.x, 0, MERDIVEN_Z)
	var ust := Vector3(MERDIVEN_X.x + (boy.size() - 1) * 0.25, 0, MERDIVEN_Z)
	var yuklu := k != 1      # biri inerken, ikisi çıkarken başlar
	p.global_position = Vector3(lerpf(alt.x, ust.x, [0.18, 0.72, 0.6][k]), 0, MERDIVEN_Z - (0.28 if k == 1 else -0.22))
	p.global_position.y = _basamak_y(boy, p.global_position.x)
	if yuklu:
		p.carry(["sack", "", "barrel"][k])
	while is_instance_valid(p):
		if yuklu:
			await _surda_yuru(p, ust + Vector3(0, 0, 0.22), 0.6, boy)
			if not is_instance_valid(p):
				return
			await _surda_yuru(p, Vector3(ust.x + 0.3, 0, -4.2), 0.8)      # sur yoluna girer, siperin ardında kalır
			await get_tree().create_timer(1.0, false).timeout
			if not is_instance_valid(p):
				return
			var c := p.drop_carry()
			if c:
				c.queue_free()
			await get_tree().create_timer(2.5 + k, false).timeout
			await _surda_yuru(p, ust + Vector3(0, 0, -0.28), 0.9)
		yuklu = true
		await _surda_yuru(p, alt + Vector3(0, 0, -0.28), 0.85, boy)
		await _surda_yuru(p, alt + Vector3(-0.8, 0, -0.1), 0.85)
		if not is_instance_valid(p):
			return
		p.set_activity("lean_down")
		await get_tree().create_timer(1.1, false).timeout
		if not is_instance_valid(p):
			return
		p.set_activity("")
		p.carry(["sack", "sack", "barrel"][k])


func _climber_home() -> void:
	_unplace_climber("")
	if climber.get_parent() != self:
		climber.reparent(self)
	climber.rotation = Vector3.ZERO
	climber.global_position = yard.at(yard.ladder_foot() + Vector3(0.9, 0, 0.4))
	climber.face_toward(yard.ladder.global_position)
	if climber.rig:
		climber.rig.activity = ""
	_climb_t = -1.0


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH42B_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH42B_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	# Oyuncu sur dibi mahallesinin sokağından meydana kendisi yürür; Nihat'ın sözü yolda sürer (yetmiş altı saniye
	# kıpırdamadan dokuz söz dinliyordu)
	player.global_position = yard.at(Vector3(-8.0, 0.0, 23.4)) + Vector3(0, 0.15, 0)
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)        # el açık: elde eşya (düelloda kapanır, bitince geri açılır)
	leon.sword.visible = false      # "Leon! Tahta kılıçlar.": sehpadan alıp getirecek
	_capture_mouse()
	await hud.fade_to(0.0, 1.2)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ_TALIM_HOCA_B"), giust, 1.9)
	hud.say_chain([["SPK_NIHAT", "D42B_N_01"]])
	# Varınca hedef biter, Giustiniani selam verir (Nihat'ın sözü bitene dek "yanına git" yazıyor, o susup bakıyordu)
	await drill.yaklas(giust, 4.6, func() -> void:
		giust.look_target = player
		hud.set_objective("")
		giust.emote("nod"))
	player.frozen = true
	await drill.teacher_near()      # selamı yanına gelip verir (SAYDIST)
	await hud.say("SPK_GIUST", "D42B_H_HELLO")
	await _halkaya_yuru()
	await drill.directions()
	await drill.blocking()
	await drill.parrying()
	await drill.kicking()
	await drill.finishing()
	await _push_drill()
	var won := await drill.spar(GameState.autotest_variant == "lose")
	_outcome = "42.1" if won else "42.2"
	await _after_spar(won)
	await _photo_phase()
	await _end_talk(won)
	await _end_chapter()


## Selamdan sonra oyuncu serbest: Giustiniani önden halkaya girer, Leon sehpadan tahta kılıcı getirip tanışır (E ile
## alınır); ders, oyuncu kılıcıyla kuklanın karşısına geçince başlar
func _halkaya_yuru() -> void:
	phase = "walk"
	player.frozen = false
	hud.set_objective(tr("UI_OBJ_TALIM_HALKA"), giust, 1.9)      # kılıç daha yok: önce halkaya
	if GameState.autotest:
		player.global_position = yard.at(Vector3(-0.6, 0.05, 7.0))
	_giust_onden()
	await hud.say_chain([["SPK_TOLGA", "D42B_T_01"], ["SPK_GIUST", "D42B_H_02"]])
	_leon_isi()
	await hud.say_chain([["SPK_LEON", "D42B_P_HELLO"], ["SPK_TOLGA", "D42B_T_02"]])
	giust.emote("point")
	await hud.say_chain([["SPK_GIUST", "D42B_H_03"]])
	if not drill.kilic_elde:
		await drill.kilic_alindi
	await drill.varinca(TrainingYard.DRILL_AT, 1.9)
	phase = "drill"
	player.frozen = true
	hud.set_objective("")
	await Stage.settle(giust)


func _leon_isi() -> void:
	await drill.kilic_getir()
	hud.set_objective(tr("UI_OBJ_TALIM_KUKLA"), yard.at(TrainingYard.DRILL_AT), 1.4)
	await get_tree().create_timer(0.8, false).timeout
	await drill.kendi_kilici()


func _giust_onden() -> void:
	for p: Vector3 in [Vector3(0.6, 0.0, 8.2), Vector3(0.5, 0.0, 5.0)]:
		await Stage.approach(giust, yard.at(p), 0.0, 1.5)
		Stage.face(giust, player.global_position)
		while phase == "walk" and player.global_position.distance_to(giust.global_position) > 3.6:
			await get_tree().process_frame
		if phase != "walk":
			return


func _after_spar(won: bool) -> void:
	phase = "after"
	if won:
		leon.body.emote("laugh")
		await hud.say("SPK_LEON", "D42B_P_SPAR_WIN")
		await hud.say("SPK_GIUST", "D42B_H_SPAR_WIN")
	else:
		await hud.say("SPK_GIUST", "D42B_H_SPAR_STOP")
		await hud.say("SPK_LEON", "D42B_P_SPAR_LOSE")
		await hud.say("SPK_TOLGA", "D42B_T_SPAR_LOSE")


# ================================================================ merdiven itme

func _head() -> Vector3:
	return yard.at(yard.ladder_head())


## İskeleye çık, merdivenin başına geç; gönüllü tırmanırken E basılı merdiveni it. İki tur.
func _push_drill() -> void:
	phase = "push"
	drill.phase = "push"
	# "Yukarı çık": oyuncu halkadan iskeleye kendisi yürür, söz yolda sürer; Giustiniani samanın yanına geçer (iki kararma
	# ve on altı saniyelik duruş vardı, hoca on beş metre öteden konuşuyordu)
	var saman := yard.at(Vector3(3.0, 0.0, -4.2))
	drill._teacher_home = Vector3.INF
	giust.look_target = player
	if GameState.autotest:
		giust.global_position = saman
		player.frozen = true
		await drill.place_player(TrainingYard.START + Vector3(2.2, 0, -10.0), giust)
		await hud.say("SPK_GIUST", "D42B_H_LADDER_1")
		await hud.say("SPK_GIUST", "D42B_H_LADDER_2")
	player.frozen = false
	hud.set_objective(tr("UI_OBJ42_UP"), _head())
	if GameState.autotest:
		player.global_position = _head() + Vector3(0, 0.05, 0)
	else:
		Stage.approach(giust, saman, 0.0, 2.0)
		await hud.say_chain([["SPK_GIUST", "D42B_H_LADDER_1"], ["SPK_GIUST", "D42B_H_LADDER_2"]])
	while not _on_head():
		await get_tree().process_frame
	hud.set_objective(GameState.tr_pad("UI_OBJ42_PUSH"), _head() + Vector3(0, 1.2, 0))
	if GameState.autotest:
		player.face(yard.ladder.point_at(1.0))
	for round_i in 2:
		var spd := 0.55 if round_i == 0 else 0.85
		var ok := false
		var tries := 0
		while not ok and tries < 4:
			tries += 1
			while not _on_head():      # merdivenin başında kimse yokken gönüllü tırmanmaz (oyuncu samana, halkaya inmiş olabilir)
				await get_tree().process_frame
			ok = await _climb_round(spd)
			if not ok:
				late += 1
				hud.bark("SPK_GIUST", "D42B_H_PUSH_LATE", 2.8)
				await get_tree().create_timer(1.8, false).timeout
				await _geri_in()
				await get_tree().create_timer(0.5, false).timeout
		if ok:
			_kur_yeniden()      # samandan kalkan gönüllüyle arkadaşı merdiveni yeniden dayar
		if round_i == 0:
			hud.set_objective("")
			await hud.soz_bitsin()      # önce samandaki cevap versin
			if ok:      # başaramayana "işte böyle" denmez; "geçelim" de denmez, çünkü ardından "bir kez daha" geliyor
				await hud.say("SPK_GIUST", "D42B_H_PUSH_OK")
			await hud.say("SPK_GIUST", "D42B_H_PUSH_TWO")
			while not _kuruldu:
				await get_tree().process_frame
			hud.set_objective(GameState.tr_pad("UI_OBJ42_PUSH"), _head() + Vector3(0, 1.2, 0))
		elif not ok:
			hud.say_chain([["SPK_GIUST", "D42B_H_FIN_SKIP"]])
	hud.set_objective("")
	if GameState.autotest:
		drill._teacher_home = yard.at(GIUST_AT)
		return
	# Son iş halkada: oyuncu iskeleden kendisi iner
	hud.set_objective(tr("UI_OBJ_TALIM_DON"), leon, 1.9)
	Stage.approach(giust, yard.at(GIUST_AT), 0.0, 1.9)
	await drill.varinca(TrainingYard.PARTNER + Vector3(0, 0, 2.9), 2.6)
	hud.set_objective("")
	await Stage.settle(giust)


func _on_head() -> bool:
	var h := _head()
	var p := player.global_position
	return player.ladder == null and Vector2(p.x - h.x, p.z - h.z).length() < 1.6 and p.y > h.y - 0.6      # basamaktaki sayılmaz


## Oyuncu iskelenin döşemesinde mi (merdivenin başından uzak uç da sayılır, yer ve basamak sayılmaz)
func _iskelede() -> bool:
	var p := yard.to_local(player.global_position)
	return player.ladder == null and p.y > TrainingYard.TOWER_H - 0.6 and absf(p.x) < 3.1 and absf(p.z - TrainingYard.TOWER.z) < TrainingYard.TOWER_D * 0.5 + 0.2


## Bir tur: gönüllü merdivene tutunur, tırmanır. Tepeye varmadan itilirse true. Oyuncu merdivenin başında E basılı.
func _climb_round(speed: float) -> bool:
	var l := yard.ladder
	_kuruldu = false
	climber.reparent(l)
	_climb_t = 0.0
	hud.bark("SPK_VOLUNTEER", "D42B_P_CLIMB_%d" % (pushed % 2 + 1), 2.2)
	_hold = 0.0
	_erken_t = 0.0
	var birakti := true      # erken itişten sonra yeniden basmak gerekir: basılı tutup beklemek itmek değil
	var step_acc := 0.0
	while _climb_t < l.height - 0.4:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		_climb_t += speed * dt
		step_acc += speed * dt
		_place_climber()
		if step_acc > 0.42:
			step_acc = 0.0
		var near := _on_head()
		var press := Input.is_action_pressed("interact")
		if GameState.autotest:
			press = _climb_t > l.height * 0.45
		if not press:
			birakti = true
		_erken_t = maxf(0.0, _erken_t - dt)
		if near:
			hud.set_prompt(GameState.tr_pad("UI_PROMPT42_ERKEN" if _erken_t > 0.0 else "UI_PROMPT42_PUSH"))
		else:
			hud.set_prompt("")
		if near and press and birakti:
			_hold += dt
			l.rotation.x = deg_to_rad(3.0) * minf(1.0, _hold / PUSH_HOLD)      # ittikçe merdiven iskeleden ayrılır
			hud.set_chase(tr("UI_CH42_PUSH"), _hold / PUSH_HOLD, false, false)      # iş çubuğu: kovalama müziği değil
			if _hold >= PUSH_HOLD:
				hud.set_chase("", 0.0)
				# Adam daha dipteyken bütün ağırlık aşağıda: merdiven oynar, yerine oturur; tur sürer
				if _climb_t < l.height * ITIS_ESIK:
					birakti = false
					_hold = 0.0
					_erken_t = 2.2
					await _oynat()
					continue
				hud.set_prompt("")
				await _push()
				return true
		else:
			_hold = 0.0
			l.rotation.x = move_toward(l.rotation.x, 0.0, dt * 0.35)
			hud.set_chase("", 0.0)
	# Geç kalındı: gönüllü iskeleye çıkar, tahta kılıçla oyuncuyu dürter
	hud.set_prompt("")
	hud.set_chase("", 0.0)
	l.rotation.x = 0.0
	_unplace_climber("")
	climber.reparent(self)
	climber.rotation = Vector3.ZERO
	if climber.rig:
		climber.rig.activity = ""
	# Oyuncunun yanındaki boş yere basar (merdivenin başına, oyuncunun gövdesinin içine ve döşemenin 30 cm üstüne konuyordu)
	var pl := yard.to_local(player.global_position)
	var dos := TrainingYard.TOWER_H + 0.14
	var yer := Vector3.INF
	for x: float in [1.25, -1.25, 1.7, -1.7, 2.3, -2.3]:
		var q := Vector3(x, dos, TrainingYard.TOWER.z + 0.45)
		if absf(Vector2(q.x - pl.x, q.z - pl.z).length() - 1.45) < (absf(Vector2(yer.x - pl.x, yer.z - pl.z).length() - 1.45) if yer != Vector3.INF else INF) - 0.05:
			yer = q
	var bas := climber.global_position
	var esik := yard.at(Vector3(signf(yer.x) * 0.45, dos + 0.12, TrainingYard.TOWER.z + TrainingYard.TOWER_D * 0.5 - 0.1))
	climber.face_toward(yard.at(Vector3(yer.x, 0, yer.z)))
	var tw := climber.create_tween()
	tw.tween_property(climber, "global_position", esik, 0.35).from(bas)
	tw.tween_property(climber, "global_position", yard.at(yer), 0.45)
	await tw.finished
	climber.face_toward(player.global_position)
	if _iskelede():      # inmiş oyuncuya dokunulmaz (iskelenin gövdesine çekiliyordu)
		await _durt()
	return false


## Merdivenin başına çıkan gönüllü belindeki tahta kılıcı çeker, oyuncunun omzuna dokunur; oyuncu bir adım geriler
func _durt() -> void:
	if climber.rig == null:
		return
	if climber.rig.elbow_r and climber.rig.elbow_r.get_node_or_null("Kilic") == null:
		preload("res://scripts/level/battle_extras.gd").kilic_ver(climber)
		var k: Node3D = climber.rig.elbow_r.get_node("Kilic")
		if EsyaModel.k38_el(k, "tahta_kilic_duz") != null:
			k.set_meta("gderi_silah", "tahta")
		k.visible = false
	var kl := climber.rig.elbow_r.get_node_or_null("Kilic") as Node3D if climber.rig.elbow_r else null
	await Stage.reach(climber, climber.to_global(Vector3(0.18, 0.95, 0.12)), 0.05, false)      # eli beline gider
	if kl:
		kl.visible = true
	# Kılıcı çekerken yana döndü: yüzünü yeniden oyuncuya verir (sırtı dönük kalıyordu)
	var by := climber.rotation.y
	climber.face_toward(player.global_position)
	var hy := climber.rotation.y
	climber.rotation.y = by
	climber.create_tween().tween_method(func(u: float) -> void: climber.rotation.y = lerp_angle(by, hy, u), 0.0, 1.0, 0.2)
	await get_tree().create_timer(0.03 if GameState.autotest else 0.22, false).timeout
	var omuz := Stage.player_arm(player, climber.global_position.distance_to(player.camera.global_transform * Vector3(-0.3, 0, 0)) < climber.global_position.distance_to(player.camera.global_transform * Vector3(0.3, 0, 0)))
	get_tree().create_timer(0.03 if GameState.autotest else 0.3, false).timeout.connect(func() -> void:
		if not _iskelede() or player.global_position.distance_to(climber.global_position) > 2.4:      # bu arada uzaklaştı
			return
		player.shake(0.3)
		Audio.sfx("kick_metal", -8.0, 1.2)
		var it := player.global_position - climber.global_position
		it.y = 0.0
		var h := yard.to_local(player.global_position + it.normalized() * 0.4)
		h.x = clampf(h.x, -2.5, 2.5)
		h.z = clampf(h.z, TrainingYard.TOWER.z - 0.8, TrainingYard.TOWER.z + 0.75)
		var hd := yard.at(h)
		player.create_tween().tween_property(player, "global_position", Vector3(hd.x, player.global_position.y, hd.z), 0.22).set_ease(Tween.EASE_OUT))
	await Stage.reach(climber, omuz, 0.35, false)
	if kl:
		kl.visible = false      # yine beline sokar, merdivenden iner


## Erken itiş: merdiven bir karış ayrılır, tırmanan tutunup bekler, merdiven yerine oturur
func _oynat() -> void:
	var l := yard.ladder
	Audio.sfx_at("wood_creak", l, -2.0)
	var tw := l.create_tween()
	tw.tween_property(l, "rotation:x", deg_to_rad(8.0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	Audio.sfx_at("land_thud", l, -8.0)
	Vfx.dust(self, l.point_at(l.height), 0.15)


## Gönüllü merdivenin üstünde (ortak tırmanma animasyonu): gövde merdivene paralel, eller ve ayaklar basamaklarda;
## merdiven itilip yatınca onunla birlikte yatar. _climb_t: kökün merdiven metresi (+0,15)
func _place_climber() -> void:
	var l := yard.ladder
	var ca: Node = CLIMB.of(climber)
	if ca == null:
		ca = CLIMB.attach(climber, l, _climb_t - 0.15, "42b")
		ca.blend_from(climber.global_position, 0.4)
	ca.follow(_climb_t - 0.15)


func _unplace_climber(act: String) -> void:
	var ca: Node = CLIMB.of(climber)
	if ca:
		ca.release(true, act)


## Merdiven devrilir; üstündeki samana düşer; balyada bir an yatar, kalkıp güler. Sonra iki gönüllü merdiveni yeniden dayar.
func _push() -> void:
	pushed += 1
	var l := yard.ladder
	Audio.sfx_at("wood_creak", l, 0.0)
	Audio.sfx("whoosh_fly", -4.0, 0.6)
	var ilk := pushed == 1
	if ilk:      # ikinci merdivende aynı şaka yinelenmez
		hud.say_chain([["SPK_TOLGA", "D42B_T_PUSH"]])
	var tw := l.create_tween()
	tw.tween_property(l, "rotation:x", deg_to_rad(YATIK), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(0.55, false).timeout
	# Gönüllü merdivenden kopar, samana düşer
	_unplace_climber("fall")
	climber.reparent(self)
	if climber.rig:
		climber.rig.activity = "fall"
	# Merdivenin yanına savrulur (merdiven tam üstüne yatıyordu)
	var hay := yard.at(TrainingYard.TOWER + Vector3(1.05, 0.66, TrainingYard.TOWER_D * 0.5 + 4.1))
	var from := climber.global_position
	var fall := climber.create_tween()
	fall.tween_method(func(u: float):
		var p := from.lerp(hay, u)
		p.y += sin(u * PI) * 0.8 - u * 0.2
		climber.global_position = p, 0.0, 1.0, 0.7)
	await fall.finished
	Audio.sfx("land_thud", -6.0, 0.9)
	Vfx.dust(self, hay + Vector3(0, 0.2, 0), 0.5)
	climber.global_rotation = Vector3(-1.4, climber.global_rotation.y, 0)
	if tw.is_running():
		await tw.finished
	Audio.sfx_at("land_thud", l, 0.0)
	await get_tree().create_timer(0.8, false).timeout
	if ilk:      # "Samana inşallah" bitene dek samanda yatar, sonra kalkıp cevap verir (söz, adam kalktıktan sonra bitiyordu)
		await hud.soz_bitsin()
		hud.say_chain([["SPK_VOLUNTEER", "D42B_P_HAY"]])
	climber.global_rotation = Vector3(0, climber.global_rotation.y, 0)
	climber.set_activity("")      # düşme duruşu biter: merdivene kolları havada çırpınarak, adım atmadan kayıyordu
	climber.emote("laugh")
	await get_tree().create_timer(1.0, false).timeout


## Samandan kalkan gönüllü yere iner, arkadaşıyla merdivenin iki yanına geçer; dikmelerinden tutup kaldırır, dayarlar.
## (Gönüllü merdivenin dibine sıçrıyor, merdiven kimse dokunmadan kendi kendine kalkıyordu)
func _kur_yeniden() -> void:
	var l := yard.ladder
	if GameState.autotest:
		_climber_home()
		l.rotation.x = 0.0
		_kuruldu = true
		return
	var in_ := yard.at(Vector3(2.15, 0, TrainingYard.TOWER.z + TrainingYard.TOWER_D * 0.5 + 3.2))
	var bas := climber.global_position
	climber.face_toward(in_)
	var tw := climber.create_tween()
	tw.tween_method(func(u: float) -> void:
		climber.global_position = bas.lerp(in_, u) + Vector3(0, sin(u * PI) * 0.22, 0), 0.0, 1.0, 0.6)
	await tw.finished
	const TUTUS := 1.5      # dikmeyi tuttukları yer (dibinden metre)
	var kisiler := [climber, yardimci]
	var dip := yard.to_local(l.point_at(TUTUS))
	Stage.approach(yardimci, yard.at(Vector3(-0.62, 0, dip.z + 0.2)), 0.0, 1.5)
	await Stage.approach(climber, yard.at(Vector3(0.62, 0, dip.z + 0.2)), 0.0, 1.5)
	await Stage.settle(yardimci)
	var tut := Node3D.new()
	add_child(tut)
	var r0 := l.rotation.x
	var kur := func(u: float) -> void:
		l.rotation.x = r0 * (1.0 - u)
		var y := l.up_dir()
		var x := l.global_basis.x.normalized()
		tut.global_transform = Transform3D(Basis(x, y, x.cross(y)), l.point_at(TUTUS))
		var p := yard.to_local(tut.global_position)
		for i in 2:
			var k: Person = kisiler[i]
			k.global_position = yard.at(Vector3(0.62 if i == 0 else -0.62, 0, p.z + 0.2))
			k.face_toward(Vector3(tut.global_position.x, 0, tut.global_position.z))
			if k.rig and k.rig.body:
				k.rig.body.rotation.x = clampf((1.2 - p.y) * 0.95, 0.0, 0.95)      # eğilip dikmeyi alır, kalktıkça doğrulur
	Audio.sfx_at("wood_creak", l, -4.0)
	var kt := create_tween()
	kt.tween_method(kur, 0.0, 0.0, 0.45)
	kt.tween_method(kur, 0.0, 1.0, 2.1).set_trans(Tween.TRANS_SINE)
	for i in 2:
		var sx := 0.25 if i == 0 else -0.25
		Stage.grip_hold(kisiler[i], tut, [Vector3(sx, -0.14, 0), Vector3(sx, 0.2, 0)])
	await kt.finished
	Audio.sfx_at("land_thud", l, -6.0)
	Vfx.dust(self, l.point_at(l.height), 0.25)
	for k: Person in kisiler:
		Stage.grip_release(k)
	tut.queue_free()
	l.rotation.x = 0.0
	Stage.approach(yardimci, yard.at(YARDIM_AT), 0.0, 1.4)
	await Stage.approach(climber, yard.at(yard.ladder_foot() + Vector3(0.9, 0, 0.4)), 0.0, 1.4)
	_climber_home()
	yardimci.face_toward(l.global_position)
	_kuruldu = true


## Geç kalındı: iskeleye çıkan gönüllü merdivenden geri iner (kararmada dibe ışınlanıyordu)
func _geri_in() -> void:
	if GameState.autotest:
		_climber_home()
		_kuruldu = true
		return
	var l := yard.ladder
	# Döşemeden merdivenin başına yürür, sonra tutunur
	var kenar := yard.at(Vector3(0.45 * signf(yard.to_local(climber.global_position).x), TrainingYard.TOWER_H + 0.14, TrainingYard.TOWER.z + TrainingYard.TOWER_D * 0.5 - 0.15))
	if climber.global_position.distance_to(kenar) < 3.5:
		climber.face_toward(kenar)
		var yt := climber.create_tween()
		yt.tween_property(climber, "global_position", kenar, climber.global_position.distance_to(kenar) / 1.7)
		await yt.finished
	climber.reparent(l)
	_climb_t = l.height - 0.4
	while _climb_t > 0.3:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		_climb_t -= 1.7 * get_process_delta_time()
		_place_climber()
	_climber_home()
	_kuruldu = true


# ================================================================ tespit, son

func _photo_phase() -> void:
	phase = "photo"
	player.frozen = false
	_talim_surer()
	await hud.say_chain([["SPK_NIHAT", "D42B_N_PHOTO"]])      # dinlerken yürür
	while giust.get_meta("stage_walk", false):
		await get_tree().process_frame
	var target := Node3D.new()
	giust.add_child(target)
	target.position = Vector3(0, 1.5, 0)
	hud.set_objective(tr("UI_OBJ42_PHOTO"), giust, 1.9)
	cam = TespitCam.new(player, hud, target, "siege42")
	hud.add_child(cam)
	cam.max_dist = 25.0
	cam.cone_deg = 20.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (süre dolunca görev kendiliğinden kapanıyordu)
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	hud.set_objective("")


## Kare için talim sürer: sıradaki gönüllü balyadan kalkar, halkada Leon'la karşılaşır. Giustiniani halkanın sur yanına geçip
## onları izler: halkadan bakınca arkasında surlar durur (gövdesiyle oyuncuya dönük bekliyor, halka boş kalıyordu)
const IZLE_AT := Vector3(3.3, 0.0, -1.6)
var rakip: Duelist

func _talim_surer() -> void:
	giust.look_target = null
	drill._teacher_home = Vector3.INF
	var orta := TrainingYard.RING + Vector3(0.6, 0, 0.9)
	rakip = Duelist.new({}, "spathion", 0.45, true, siradaki)      # balyadan kalkan gönüllünün kendisi (Devir)
	rakip.practice = true
	rakip.max_hp = 99999.0
	rakip.hp = rakip.max_hp
	rakip.damage = 0.0
	rakip.set_meta("no_talk", true)
	var at := siradaki.global_transform
	preload("res://scripts/combat/devir.gd").al(rakip, siradaki, self)
	rakip.position = at.origin
	add_child(rakip)
	rakip.global_position = at.origin
	rakip.rotation.y = at.basis.get_euler().y
	rakip.rise_from("sit")
	TrainingYard.woodify(rakip.sword)
	leon.drill = false
	leon.drill_guard = -1
	leon.practice = true
	leon.damage = 0.0
	leon.set_meta("home", yard.at(orta + Vector3(1.1, 0, 0)))
	rakip.set_meta("home", yard.at(orta - Vector3(1.1, 0, 0)))
	if GameState.autotest:
		rakip.global_position = yard.at(orta - Vector3(1.1, 0, 0))
		giust.global_position = yard.at(IZLE_AT)
	else:
		var yol: Array[Vector3] = [yard.at(Vector3(-5.2, 0, 6.9)), yard.at(Vector3(-2.4, 0, 9.0)), yard.at(Vector3(-0.4, 0, 7.6)), yard.at(orta - Vector3(1.1, 0, -0.8))]
		rakip.run_speed = 2.6
		rakip.path = yol
		(func() -> void:
			await Stage.approach(giust, yard.at(Vector3(5.2, 0, 0.4)), 0.0, 1.9)
			await Stage.approach(giust, yard.at(IZLE_AT), 0.0, 1.9)
			Stage.face(giust, yard.at(orta))
			giust.look_target = leon.body).call()
		var t := 0.0
		while is_instance_valid(rakip) and not rakip.path.is_empty() and t < 14.0:
			await get_tree().process_frame
			t += get_process_delta_time()
	if not is_instance_valid(rakip) or phase != "photo":
		return
	for d: Duelist in [leon, rakip]:      # halkanın dışına kaymazlar
		if not d in yard.sparrers:
			yard.sparrers.append(d)
	rakip.target = leon
	leon.target = rakip
	Stage.face(giust, yard.at(orta))


func _end_talk(won: bool) -> void:
	giust.look_target = player
	if is_instance_valid(rakip):
		phase = "end"
		rakip.target = null
		leon.target = null
	# Kare için uzaklaşan oyuncu Giustiniani'nin yanına döner (25 metre öteden vedalaşıyordu)
	if player.global_position.distance_to(giust.global_position) > 8.0 or absf(player.global_position.y - giust.global_position.y) > 1.0:
		hud.set_objective(tr("UI_OBJ_TALIM_HOCA_B"), giust, 1.9)
		await drill.yaklas(giust, 4.0)
		hud.set_objective("")
	player.frozen = true
	await drill.teacher_near()
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	await hud.say("SPK_GIUST", "D42B_H_END_1" if won else "D42B_H_END_2")
	player.frozen = false      # hocanın sözü bitti: gerisi meydanda yürürken
	await hud.say_chain([["SPK_TOLGA", "D42B_T_END"], ["SPK_NIHAT", "D42B_N_END"]])


func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(42, _outcome)
	Siege.record(42, _photo, "SIEGE_NOTE_42_%s" % _outcome.split(".")[1])
	await Siege.show_page(hud, 42)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	drill.cleanup()
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(42)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW42_TITLE")
	c.nodes = [
		{"id": "call", "key": "FLOW42_CALL", "pos": Vector2(0.5, 0.1)},
		{"id": "sword", "key": "FLOW42_SWORD", "pos": Vector2(0.5, 0.26)},
		{"id": "ladder", "key": "FLOW42_LADDER", "pos": Vector2(0.5, 0.42)},
		{"id": "42.1", "key": "FLOW_42_1", "pos": Vector2(0.3, 0.62), "outcome": true},
		{"id": "42.2", "key": "FLOW_42_2", "pos": Vector2(0.7, 0.62), "outcome": true},
	]
	c.edges = [["call", "sword"], ["sword", "ladder"], ["ladder", "42.1"], ["ladder", "42.2"]]
	for k in ["call", "sword", "ladder"]:
		c.taken[k] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	var s := drill.summary()
	c.footer_lines = [
		tr("UI_CH42_STATS") % [int(s["parries"]), pushed, int(s["spar_hits"]), Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "42.1", "lose": "42.2"}.get(v, "42.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("42", {})
	var s := drill.summary()
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done
	ok = ok and int(s["dir"]) >= 3 and int(s["blocks"]) >= 3 and bool(s["kick"]) and bool(s["kick_down"]) and int(s["finishers"]) >= 3 and pushed >= 2
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s foto=%s ders=%s itilen=%d)" % [expected, _outcome, not page.is_empty(),
			cam != null and cam.done, s, pushed])
	print("AUTOTEST %s chapter=42 variant=%s outcome=%s dir=%d bumps=%d blocks=%d parries=%d kick=%s down=%s fins=%s spar=%d/%d pushed=%d late=%d" % [
		"PASS" if ok else "FAIL", v, _outcome, int(s["dir"]), int(s["bumps"]), int(s["blocks"]), int(s["parries"]), s["kick"],
		s["kick_down"], s["fin_kinds"], int(s["spar_hits"]), int(s["spar_taken"]), pushed, late])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.show_remote(false)
	await get_tree().create_timer(2.5, false).timeout
	player.global_position = yard.at(TrainingYard.START) + Vector3(0, 0.05, 0)
	player.face(yard.at(TrainingYard.RING) + Vector3(0, 1.2, 0))
	await _shot("c42b_01_yard.png")
	player.global_position = yard.at(TrainingYard.DRILL_AT) + Vector3(0, 0.05, 0)
	player.face(kukla.global_position + Vector3(0, 1.45, 0))
	drill._start_duel([kukla] as Array[Duelist])
	kukla.drill_guard = Duelist.DIR_RIGHT
	yard.set_guard_visual(Duelist.DIR_RIGHT)
	await get_tree().create_timer(0.6, false).timeout
	await _shot("c42b_02_kukla.png")
	drill.duel.stop()
	player.global_position = yard.at(drill._partner_front()) + Vector3(0, 0.05, 0)
	player.face(leon.global_position + Vector3(0, 1.45, 0))
	drill._start_duel([leon] as Array[Duelist])
	leon.drill_attack(Duelist.DIR_LEFT, 1.6)
	await get_tree().create_timer(1.1, false).timeout
	await _shot("c42b_03_block.png")
	drill.duel.stop()
	player.global_position = _head() + Vector3(0, 0.05, 0)
	player.face(yard.ladder.point_at(0.5))
	climber.reparent(yard.ladder)
	_climb_t = 2.4
	_place_climber()
	if climber.rig:
		climber.rig.activity = "climb_a"
	await get_tree().create_timer(0.5, false).timeout
	await _shot("c42b_04_push.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = yard.at(Vector3(9.0, 6.0, 14.0))
	cv.look_at(yard.at(Vector3(-1.0, 1.0, -2.0)), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await _shot("c42b_cover.png")
	get_tree().quit()


## TAŞIMA-12 ölçümü: meydanın (±13 × ±15 m) kesimin kişi konamaz alanlarıyla (kule, etek, merdiven) çakışması ve şehir
## yanındaki zeminin yüksekliği (meydanın köşelerinde aşağı ışın)
func _t12_engel() -> void:
	var m := Rect2(YARD_AT.x + S.x - 13.0, YARD_AT.z + S.z - 15.0, 26.0, 30.0)
	var n := 0
	for r: Rect2 in sur._engel:
		if r.intersects(m):
			n += 1
			print("T12_42B engel_cakisma %s" % r)
	print("T12_42B meydan=%s cakisma=%d sehir_ofs=%s ic_yuz_z=%.2f" % [m, n, S, float(sur.d["zi0"]) + sur.ofs.z])
