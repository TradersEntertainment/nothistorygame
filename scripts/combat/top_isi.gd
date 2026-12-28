extends Node3D
## Top işi: bir top, malzemeleri, topçuları ve ustasıyla; oyuncu barut, tapa, gülle, tokmak sırasıyla elle doldurur, nişan alıp ateşler.
## Kurulur: `var t := TopIsi.kur(self, yer, {"yon": 180.0, "hedef": sur_noktasi})`, sonra `var isabet: float = await t.atis()` (0..1).
## Ayarlar aşağıdaki AYAR tablosunda (hazır top düğümü, hedef, malzeme yerleri, topçular, usta, siperlik, yazılar, CannonCrew değerleri).
##
## Kendi başına yaşayan kısmı: nişana geçilince topçular namlunun önünden çekilir, fitil yanınca geriye kaçar, patlayınca
## yakındakiler gürültüyle çöker; doldururken oyuncunun yürüyeceği çizgide duran topçu kenara çekilir (level/onunu_ac.gd); usta nişan alıyorsa ("usta_nisan") topa yürür, oyuncu namlu ağzından çekilene dek bekler.
## Doldurma, nişan, gülle uçuşu CannonCrew'da; ekrandaki liste GunDrill'de. Bütün yerler topun yerelinde (namlu -Z'ye bakar).

const PATH := "res://scripts/combat/top_isi.gd"
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const OnunuAc := preload("res://scripts/level/onunu_ac.gd")
const YerSor := preload("res://scripts/level/yer_sor.gd")
const YamakYukle := preload("res://scripts/combat/yamak_yukle.gd")

signal atildi(isabet: float)

const AYAR := {
	"yon": 0.0,                # derece (hazır top verilmediyse): 0 iken namlu -Z'ye bakar
	"top": null,               # Node3D: "Pivot" ve "Pivot/Muzzle" düğümleri olan hazır top; yoksa küçük top kurulur
	"liste": null,             # GunDrill: hazır adım listesi; yoksa kurulur
	"hedef": Vector3.INF,      # Vector3, Node3D ya da Callable() -> Vector3; yoksa namlunun 40 m önü
	"zemin": Callable(),       # (x, z) -> y; verilirse düşen gülle toprak savurur, topçular zemine basar
	"yerler": {"powder": Vector3(-2.2, 0, 1.8), "ball": Vector3(1.3, 0, 1.2), "wad": Vector3(2.4, 0, 1.8), "rammer": Vector3(3.6, 0, 1.6)},
	"modelle": ["powder", "wad", "ball"],      # topun yanında hazır duranı yoksa modeli konur
	"nisan_yeri": Vector3(0, 0, 2.3),
	# CannonCrew alanları (adıyla yazılır): küçük topun değerleri
	"ekip": {"aim_back": 2.6, "hit_radius": 3.0, "tolerance": 12.0, "load_radius": 2.4, "design_elev": 6.0,
		"pitch_min": -15.0, "pitch_max": 25.0, "yaw_limit": 30.0},
	# Topçular: yer, bak (baktığı nokta), alet ("" yok), cekil (nişanda), kac (fitil yanınca). Kılık: renk, baslik ("turban"),
	# model (kadro modeli adı) ya da yap: Callable() -> Person (başka ordu, başka yüzyıl)
	"topcu": [{"yer": Vector3(-2.6, 0, 3.0), "bak": Vector3(-1.0, 0, 0), "renk": Color("6a4a3a"), "alet": "powder_ladle", "kac": Vector3(-3.6, 0, 4.4)},
		{"yer": Vector3(3.0, 0, 3.2), "bak": Vector3(1.0, 0, 0), "renk": Color("7a5232"), "alet": "handspike", "kac": Vector3(3.9, 0, 4.8)}],
	"usta": null,              # Person
	"usta_nisan": false,       # nişanı usta alır, oyuncu yalnız doldurur
	"usta_yeri": Vector3(1.5, 0, 2.6),
	"cekil_yeri": Vector3(2.8, 0, 4.2),        # usta ateşlerken oyuncunun duracağı yer
	"cekil_siniri": 2.6,       # topun yerelinde z bundan küçükse oyuncu namluya yakındır
	"siper": Callable(),       # (sure: float) -> float: topun önündeki siperliği açar, süresini döndürür
	"alev": Callable(),        # namlu patladığı anda (sahnenin kendi parlaması)
	"yazi": {"hedef": "", "cekil": "UI_TOP_CEKIL"},
	# Doldururken açık tutulan yürüme yolu (level/onunu_ac.gd ayarları); kutu: topun yarım eni ve boyu, çekilen kişi içine girmez (ZERO: namludan ölçülür)
	"yol": {"en": 0.8, "en_cok": 0.8, "menzil": 6.0, "arka": 0.6, "sik": 0.2, "hiz": 2.2, "yuruyus": 2.6},
	"kutu": Vector2.ZERO,
}
const CEKIL_SN := 12.0         # usta oyuncuyu en çok bu kadar bekler
const UZAK_M := 12.0           # toptan bundan uzaktaki oyuncu işi bırakmıştır
const SIPER_SN := 0.7

var a := {}
var top: Node3D
var crew: CannonCrew
var drill: GunDrill
var player: Player
var hud: Hud
var usta: Person
var topcular: Array[Person] = []
var isabet := 0.0
var _liste_benim := false
var _kutu := Vector2.ONE
var _yf := func(x: float, z: float) -> float: return zemin(x, z)


static func kur(host: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var n: Node3D = load(PATH).new()
	var d := AYAR.duplicate()
	for k in ayar:
		if AYAR.get(k) is Dictionary and k != "yerler":
			var ic: Dictionary = (AYAR[k] as Dictionary).duplicate()
			ic.merge(ayar[k], true)
			d[k] = ic
		else:
			d[k] = ayar[k]
	n.set("a", d)
	n.name = "TopIsi"
	n.position = host.to_local(yer) if host.is_inside_tree() else yer
	host.add_child(n)
	return n


## Tokmak sehpası nişan bakışının önünde durmaz: gözün önündeki açıya düşüyorsa toptan uzağa, yana kayar (28o: tokmağın sapı
## nişangâhın tam ortasındaydı)
func _sehpa_acikta(yerler: Dictionary) -> void:
	if not yerler.has("rammer") or a["usta_nisan"]:
		return
	var ileri := crew.muzzle.global_position - crew.pivot.global_position
	ileri = Vector3(ileri.x, 0, ileri.z).normalized()
	var yan := ileri.cross(Vector3.UP)
	var goz := crew.muzzle.global_position - ileri * crew.aim_back - yan * crew.aim_side
	var d: Vector3 = yerler["rammer"] - goz
	var on := d.dot(ileri)
	var ger := 1.0 + on * 0.75
	if on > 0.2 and on < 8.0 and absf(d.dot(yan)) < ger:
		yerler["rammer"] += yan * ((-ger if crew.aim_side >= 0.0 else ger) - d.dot(yan))


const KUCUK_ALEV := Vector2(0.9, 0.05)      # ağız alevi küçük namlunun hemen önünde (CannonCrew.alev_pay)

## Kundaklı küçük top (namlu -Z): "Pivot" muylu ekseni, "Muzzle" ağız; kati: kendi çarpışmasıyla
static func kucuk_top(host: Node3D, yer: Vector3, yon := 0.0, kati := true) -> Node3D:
	var g := Node3D.new()
	g.name = "Top"
	g.position = yer
	g.rotation.y = deg_to_rad(yon)
	host.add_child(g)
	Props.box(g, Vector3(0.9, 0.35, 1.8), Vector3(0, 0.3, 0.2), Color("5a3e26"))
	for sx: float in [-0.5, 0.5]:
		Props.cyl(g, 0.3, 0.1, Vector3(sx, 0.3, 0.6), Color("3a2a1c"), Vector3(0, 0, 90), 10)
	var pv := Node3D.new()
	pv.name = "Pivot"
	pv.position = Vector3(0, 0.7, 0.2)
	g.add_child(pv)
	Props.cyl(pv, 0.2, 1.8, Vector3(0, 0, -0.4), Color("7a5020"), Vector3(90, 0, 0), 10)
	Props.cyl(pv, 0.25, 0.18, Vector3(0, 0, -1.25), Color("6a4418"), Vector3(90, 0, 0), 10)
	var mz := Node3D.new()
	mz.name = "Muzzle"
	mz.set_meta("alev_pay", KUCUK_ALEV)
	mz.position = Vector3(0, 0, -1.36)
	pv.add_child(mz)
	EsyaModel.top_kucuk(g, pv)
	if not kati:
		return g
	var govde := StaticBody3D.new()
	g.add_child(govde)
	for q: Array in [[Vector3(1.1, 0.9, 1.8), Vector3(0, 0.45, 0.2)], [Vector3(0.5, 0.5, 1.9), Vector3(0, 0.7, -0.4)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = q[0]
		cs.shape = bs
		cs.position = q[1]
		govde.add_child(cs)
	return g


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	hud = get_tree().get_first_node_in_group("hud") as Hud
	usta = a["usta"] as Person
	top = a["top"] as Node3D
	if top == null:
		top = kucuk_top(self, Vector3.ZERO, float(a["yon"]))
	crew = CannonCrew.new()
	add_child(crew)
	crew.player = player
	crew.hud = hud
	crew.pivot = top.get_node("Pivot")
	crew.muzzle = top.get_node("Pivot/Muzzle")
	crew.recoil_node = top
	crew.aim_spot = top.to_global(a["nisan_yeri"])
	var yerler := {}
	for k: String in a["yerler"]:
		yerler[k] = top.to_global(a["yerler"][k])
	crew.supplies = yerler
	crew.spawn = (a["modelle"] as Array).duplicate()
	crew.target = hedef
	crew.ground_y = hedef().y - 1.0
	if (a["zemin"] as Callable).is_valid():
		crew.zemin = a["zemin"]
	for k: String in a["ekip"]:
		crew.set(k, a["ekip"][k])
	_sehpa_acikta(yerler)
	crew.master_aims = a["usta_nisan"]
	crew.usta_bekle = _usta_atisi
	crew.on_aim = _nisana_gecildi
	crew.before_fire = _fitil_yandi
	crew.on_blast = _patladi
	crew.setup()
	drill = a["liste"] as GunDrill
	if drill == null:
		drill = GunDrill.new()
		_liste_benim = true
		if hud:
			hud.add_child(drill)
		else:
			var kat := CanvasLayer.new()
			add_child(kat)
			kat.add_child(drill)
	drill.bind(crew)
	drill.fired.connect(func(acc: float) -> void: isabet = acc)
	_kutu = a["kutu"] if a["kutu"] != Vector2.ZERO else _olc()
	for q: Dictionary in a["topcu"]:
		_topcu(q)
	if not GameState.autotest:
		var yolda: Array = topcular.duplicate()
		if usta and not a["usta_nisan"]:
			yolda.append(usta)
		OnunuAc.kur(self, player, _yurunen, yolda, (a["yol"] as Dictionary).merged({"zemin": _yf, "uygun": _bos_mu, "bak": top.global_position}))


## Topun yarım eni ve boyu: namlunun ağları topun yerelinde ölçülür, kundağa ve oyuncuya pay eklenir
func _olc() -> Vector2:
	var k := Vector2(0.3, 0.8)
	for mi: MeshInstance3D in top.get_node("Pivot").find_children("*", "MeshInstance3D", true, false):
		var kutu := top.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		k.x = maxf(k.x, maxf(absf(kutu.position.x), absf(kutu.end.x)))
		k.y = maxf(k.y, maxf(absf(kutu.position.z), absf(kutu.end.z)))
	return k + Vector2(0.6, 0.6)


## Doldururken oyuncunun gideceği yer (malzeme ya da namlu ağzı); başka zaman yok
func _yurunen() -> Vector3:
	return crew._spot() if drill.active and crew.state in ["powder", "wad", "ball", "ram"] and not crew._aiming else Vector3.INF


func _bos_mu(p: Vector3) -> bool:
	var y := top.to_local(p)
	if absf(y.x) < _kutu.x and absf(y.z) < _kutu.y:
		return false
	for k: String in a["yerler"]:
		if Vector2(y.x - a["yerler"][k].x, y.z - a["yerler"][k].z).length() < 1.1:
			return false
	return true


func _exit_tree() -> void:
	if _liste_benim and is_instance_valid(drill):
		drill.queue_free()


func _topcu(q: Dictionary) -> void:
	var f: Callable = q.get("yap", Callable())
	var t: Person
	if f.is_valid():
		t = f.call()
		if t.get_parent() == null:
			add_child(t)
	elif String(q.get("model", "")) != "":
		t = Person.new({"coat": q.get("renk", Color("6a4a3a")), "pants": Color("3a3028"), "hat": q.get("baslik", "none"), "mustache": true, "skin": Color("d9a07a")})
		t.set_meta("gderi_model", q["model"])      # kadro modeli ağaca girerken kurulur
		t.set_meta("no_talk", true)
		add_child(t)
	else:
		t = Stage._st_person(self, q.get("renk", Color("6a4a3a")), q.get("baslik", "turban"), Vector3.ZERO)
	t.global_position = _yerde(q["yer"])
	t.face_toward(top.to_global(q["bak"]))
	if String(q.get("alet", "")) != "":
		t.give_tool(q["alet"], {"activity": "", "aim": Vector3(0.25, 3.0, 0.6), "aim_world": false})
	DostTepki.tak(t, player, {"kalkan": false, "izle": false})
	topcular.append(t)


func hedef() -> Vector3:
	var h = a["hedef"]
	if h is Callable:
		return (h as Callable).call()
	if h is Node3D and is_instance_valid(h):
		return (h as Node3D).global_position
	if h is Vector3 and h != Vector3.INF:
		return h
	return top.to_global(Vector3(0, 1.0, -40.0))


func zemin(x: float, z: float) -> float:
	var f := YerSor.bic(a["zemin"])      # ayar, yoksa bölümün zemini
	return float(f.call(x, z)) if f.is_valid() else top.global_position.y


func _yerde(yerel: Vector3) -> Vector3:
	var p := top.to_global(yerel)
	p.y = zemin(p.x, p.z)
	return p


## Bir atış: doldurma, nişan, ateş, güllenin düşmesi. İsabeti (0..1) döndürür; düştüğü yer drill.last_impact'te
func atis(suruklenme := 0.35, bant := 0.18) -> float:
	var ad: String = a["yazi"]["hedef"]
	if ad != "":
		crew.objective_head = tr(ad)
	drill.start(suruklenme, bant)
	while drill.active:
		if crew.state == "fly" and crew.objective_head != "":      # gülle uçarken "doldur ve nişan al" kalmasın
			crew.objective_head = ""
			_hedef_yaz("")
		await get_tree().process_frame
	_hedef_yaz("")
	atildi.emit(isabet)
	return isabet


func _hedef_yaz(yazi: String, at: Variant = null) -> void:
	if hud:
		hud.set_objective(yazi, at)


func _siper() -> float:
	var f: Callable = a["siper"]
	return float(f.call(SIPER_SN if not GameState.autotest else 0.02)) if f.is_valid() else 0.0


## Nişana geçerken siperlik kalkar (oyuncu hedefini görür), topçular nişancının önünden çekilir
func _nisana_gecildi() -> void:
	_siper()
	if not GameState.autotest:
		_topcular_git("cekil", 2.6)


func _fitil_yandi() -> void:
	if crew.master_aims:      # nişanı usta alıyorsa siperlik daha kapalı
		var sn := _siper()
		if sn > 0.0:
			await get_tree().create_timer(sn, false).timeout
	for t in topcular:
		t.drop_tools()
	_topcular_git("kac", 3.0)


func _topcular_git(yer: String, hiz: float) -> void:
	var liste: Array = a["topcu"]
	for i in topcular.size():
		if (liste[i] as Dictionary).has(yer):
			_topcu_git(topcular[i], top.to_global(liste[i][yer]), hiz)


func _topcu_git(t: Person, yer: Vector3, hiz: float) -> void:
	while is_instance_valid(t) and t.has_meta("cekiliyor"):      # oyuncunun yolundan çekilmesi bitsin
		await get_tree().process_frame
	if is_instance_valid(t):
		Stage.walk_on_ground(t, yer, _yf, hiz, top.to_global(Vector3(0, 0, -4)))


## Parlama ve duman topun sesiyle aynı anda; yanındakiler gürültüyle çöker
func _patladi() -> void:
	var f: Callable = a["alev"]
	if f.is_valid():
		f.call()
	DostTepki.tehdit(get_tree(), crew.muzzle.global_position, "top")


# ---------------------------------------------------------------- oyuncu topu bırakırsa

var _yamak: Node               # malzemeyi getiren topçu (YamakYukle)
var _kamera_ilk := false

## Doldurma sürüyor mu (nişana ya da ateşe geçilmediyse): iş bu arada bırakılabilir, geri alınabilir
func surer() -> bool:
	return drill != null and drill.active and not crew._aiming and crew.state in ["powder", "wad", "ball", "ram", "aim"]


## Oyuncunun işe el sürdüğünü gösteren değerler (değişmiyorsa boş duruyor)
func iz() -> Array:
	return [crew.state, crew.carrying, crew.ram_good]


## Oyuncu topu bıraktı: barutu, tapayı, gülleyi bir topçu yürüyerek getirir, tokmağı öbürü vurur, nişanı ve ateşi usta alır.
## yazi: hedef satırı (çevrilmiş). Döner: iş el değiştirdi mi
func sensiz(yazi := "") -> bool:
	if not surer() or not crew.devret(["ram"], yazi):
		return false
	_kamera_ilk = crew.ball_cam
	crew.ball_cam = false      # oyuncu başka yerde: kamera onu güllenin peşine takmasın
	while is_instance_valid(_yamak):      # iş kısa süre önce geri alındıysa topçu daha yerine yürüyor
		await get_tree().process_frame
	if crew.devredildi and crew.state in ["powder", "wad", "ball"] and not topcular.is_empty():
		var adam: Node3D = topcular[0]
		for i in topcular.size():      # eli boş olan taşır
			if String((a["topcu"][i] as Dictionary).get("alet", "")) == "":
				adam = topcular[i]
		_yamak = YamakYukle.kur(self, crew, adam, {"adimlar": ["powder", "wad", "ball"], "zemin": _yf, "surer": func() -> bool: return crew.devredildi and drill.active})
	return true


## Oyuncu topun başına döndü: iş hangi adımdaysa oradan yine onun
func geri_geldi() -> bool:
	if not surer() or not crew.geri_al():
		return false
	crew.ball_cam = _kamera_ilk
	return true


func _otede() -> bool:
	return player.global_position.distance_to(top.global_position) > UZAK_M and not _atis_yolunda()


## Namlunun önünde, atış yolunda duran oyuncu
func _atis_yolunda() -> bool:
	var p := top.to_local(player.global_position)
	return p.z < 0.0 and absf(p.x) < _kutu.x + 1.5


## Nişan ustanın: topa yürür, oyuncunun namlu ağzından çekilmesini bekler (seslenir), sonra ateşler. Oyuncu topu bırakıp
## uzaklaştıysa (UZAK_M) beklenmez, yürütülmez, başı çevrilmez
func _usta_atisi() -> void:
	if usta == null:
		return
	var yazi := tr(String(a["yazi"]["cekil"]))
	var kenar: Vector3 = a["cekil_yeri"]
	var sinir: float = a["cekil_siniri"]
	crew.objective_head = yazi
	_hedef_yaz(yazi, top.to_global(kenar + Vector3(0, 1.0, 0)))
	var yer := _yerde(a["usta_yeri"])
	Stage.walk_on_ground(usta, yer, _yf, 2.4, top.to_global(Vector3(0, 1.2, 0)))
	var t := 0.0
	var ses := 4.0
	while t < CEKIL_SN:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		ses -= dt
		var uzak := top.to_local(player.global_position).z > sinir or _otede()
		if uzak and Vector2(usta.global_position.x - yer.x, usta.global_position.z - yer.z).length() < 0.4:
			break
		if not uzak and ses <= 0.0:
			ses = 4.5
			IsDurumu.seslen([usta], player)
			usta.emote("wave")
	var otede := _otede()
	if not otede and top.to_local(player.global_position).z <= sinir:
		var py := top.to_local(player.global_position)
		if _atis_yolunda() and py.z < -UZAK_M:      # ovada, namlunun önünde: topun yanına kadar değil, yana çekilir
			kenar = Vector3((_kutu.x + 3.0) * (1.0 if py.x >= 0.0 else -1.0), 0.0, py.z)
		await Stage.walk_player(player, top.to_global(kenar), 0.4, hedef(), 4.0)
	crew.objective_head = ""
	_hedef_yaz("")
	usta.look_target = null
	usta.face_toward(top.to_global(Vector3(0, 0, 1.0)))
	usta.emote("point")
	if not GameState.autotest and not otede:      # atış kadrajda
		Stage.oyuncu_don(player, top.to_global(Vector3(1.0, 1.4, 1.5)), 0.7)
