extends Node
## SUR NÖBETİ: düşmanın yerine (sur yolu, avlu, kule) görev dışında giren oyuncuya savunanların karşılığı.
## Sahibi, 28 Aralık (30o): "sınırları zorlayayım dedim … kılıcım yok bir kere ve sura tırmandım yandaki başka merdivenden, hiç
## tepki yok, bu askerlerin zekâsı yok mu, karşılık vermiyorlar".
##
##   const SurNobeti := preload("res://scripts/combat/sur_nobeti.gd")
##   SurNobeti.tak(self, player, hud, {
##       "icerde": func(p: Vector3) -> bool: …          # düşmanın yeri (zorunlu)
##       "musait": func() -> bool: …                    # bölümün kendi dövüşü/konuşması yoksa true
##       "gorev": walls.gorev,                          # npc/sur_gorevi.gd (surdaki figürler); yoksa null
##       "canli": func() -> Array: return guards,       # gerçek nöbetçiler (WallGuard) ve askerler (Soldier); yoksa boş
##       "izler": func() -> Array: return …,            # dövüşmeyip dönen, bağıran askerler (bölümün saydığı kişiler)
##       "dus": func(p: Vector3) -> Vector3: …          # surdan atılınca düşeceği yer (INF: dövülüp dışarı bırakılır)
##       "disari": func() -> Vector3: …                 # dışarı bırakılacağı yer (INF: oyuncunun dışarıdaki son yeri)
##       "kazandi": func(p: Vector3, kacinci: int): …}) # yaptığının bölümdeki karşılığı (dost asker açtığı yerden çıkar)
##
## Akış: TIRMANIR → tepedekiler döner, bağırır, dost peşinden seslenir · ÇIKAR → yakındakiler işi bırakıp üstüne yürür, uzaktakiler
## haber verir, oyuncu kılıcını çeker · SALDIRIR ya da 2–3 sn durur → StoryDuel (aynı düello, aynı zorluk) · KAZANIR → çevredekiler
## kaçışır, kısa nefes, sonra daha kalabalık karşılık · YENİLİR → tekmeyle surdan aşağı ya da sürüklenip dışarı; hedef yazısı geri
## gelir, bölüm baştan başlamaz, hikâyenin sayıları değişmez. Hikâyenin kendi sahnesi sürerken susar.
## Bölüm de onu duyar: SurNobeti.mesgul(self) doğruyken (oyuncu düşmanın içinde) bölümün ok yağmuru, "sipere gir" uyarısı, iş sayacı
## bekler; dövüş boyunca bölümün yazdığı hedef saklanır, bitince o konur (Hud.hedef_tut). Dövüşe girmeyenler vurmaz: "2 saldırgan"
## yazıyorsa iki kişi vurur; nefeste kimse vurmaz.

const YOL := "res://scripts/combat/sur_nobeti.gd"
const Devir := preload("res://scripts/combat/devir.gd")
const AyniKisi := preload("res://scripts/npc/ayni_kisi.gd")

const AYAR := {
	"icerde": Callable(), "musait": Callable(), "gorev": null, "canli": Callable(), "izler": Callable(), "dus": Callable(), "disari": Callable(), "kazandi": Callable(),
	"taraf": "B",              # düşmanın tarafı: "B" savunanlar, "O" kuşatanlar (Bizans tarafındaki bölümde ovaya çıkan oyuncu)
	"kilic": "kilij",          # oyuncunun kılıcı
	"dusman_kilic": "spathion",
	"ad": "SPK_DEFENDER",
	"esir_yazi": "UI_TRESPASS_CAUGHT",      # yenilip yere serileni dışarı bırakanlar kim ("O": Osmanlı askerleri)
	"zorluk": 0.42,            # bölümün kendi dalgalarıyla aynı aralık
	"ilk": 2, "en_cok": 4,     # ilk karşılık, en kalabalık karşılık
	"gor": 15.0,               # işini bırakıp dönenler (m)
	"haber": 36.0,             # başını çeviren, haykıranlar (m)
	"sabir": 3.0,              # oyuncu saldırmazsa onlar başlar (sn)
	"nefes": 5.5,              # kazanınca bir sonraki karşılığa dek (sn)
	"dost": 1,                 # dövüş sürerken aynı merdivenden çıkan dost
}

var player: Player
var hud: Hud
var a := {}
var dalga := 0                 # kazanılan karşılık sayısı
var yenildi := 0
var hal := "dis"               # dis | fark | dovus | nefes
var enabled := true
var _t := 0.0
var _merdiven: Ladder          # oyuncunun çıktığı merdiven
var _tirmandi := false
var _acildi := false           # tepedekiler bir adım geri açıldı
var _onculer: Array = []       # [["f", sıra] | ["c", WallGuard]] üstüne yürüyenler
var _donenler: Array = []      # işini bırakıp dönen figürler
var _cagri: Array = []         # [sn, figür]: uzaktakilerin sırası
var _dis_yer := Vector3.INF
var _orn := 0.0
var _yeni_oncu := 0.8
var _kilic_verdi := false
var _nefes_can := 0.0
var _izler_t := 0.0
var _izleyen: Array = []       # başını oyuncuya çeviren askerler
var _dostlar: Array = []       # açtığı yerden çıkıp yanında kalan dostlar (Duelist)


static func tak(sahne: Node3D, p: Player, h: Hud, opts: Dictionary) -> Node:
	var n: Node = (load(YOL) as GDScript).new()
	n.name = "SurNobeti"
	n.player = p
	n.hud = h
	var o := opts.duplicate()
	if str(o.get("taraf", "B")) == "O":
		o.merge({"kilic": "spathion", "dusman_kilic": "kilij", "ad": "SPK_AZAP", "dost": 0, "esir_yazi": "UI_TRESPASS_CAUGHT_O"})
	n.a = AYAR.merged(o, true)
	sahne.add_child(n)
	return n


func _ready() -> void:
	add_to_group("sur_nobeti")


## Oyuncu şu an düşmanın içinde mi (fark edildi, dövüşüyor, nefesleniyor): bölümün ona seslenen, onu vuran, sayacını yürüten işi bekler
static func mesgul(sahne: Node) -> bool:
	if sahne == null or not sahne.is_inside_tree():
		return false
	for n in sahne.get_tree().get_nodes_in_group("sur_nobeti"):
		if n.hal != "dis":
			return true
	return false


## Nöbetçileri şu an bu mu yönetiyor (WallGuard sorar). Merdivenin başına gelen oyuncuyu da kimse kendi başına dürtmez
func yonetir() -> bool:
	return hal != "dis" or _acildi


## Karşılık şu an verilebilir ya da sürüyor (bölümün "dışarı çıkma" sınırı bu sürede bekler)
func acik() -> bool:
	return hal != "dis" or _musait()


func iceride(p: Vector3) -> bool:
	return bool((a["icerde"] as Callable).call(p))


func _musait() -> bool:
	var f: Callable = a["musait"]
	return enabled and is_instance_valid(player) and not player.frozen and not player.pinned and not player.is_down and not hud.is_faded() \
		and (not f.is_valid() or bool(f.call())) and get_tree().get_nodes_in_group("active_duel").is_empty()


func _gorev() -> Node:
	var g = a["gorev"]
	return g if g != null and is_instance_valid(g) else null


func _process(dt: float) -> void:
	if hal != "dis" and is_instance_valid(player):
		_izler(dt)
	if hal == "dovus":
		return
	_orn -= dt
	if _orn <= 0.0 and is_instance_valid(player):      # dışarıdaki son yeri (yenilince oraya bırakılır); söz ve sahne sürerken de tutulur
		_orn = 0.4
		if player.ladder == null and player.is_on_floor() and not bool((a["icerde"] as Callable).call(player.global_position)):
			_dis_yer = player.global_position + Vector3(0, 0.05, 0)
	if not _musait():
		if hal != "dis":
			_dagil()
		_tirmandi = false
		_acildi = false      # hikâye devraldı: nöbetçiler yeniden bölümün (30o kaçışında kimse dürtmüyordu)
		return
	var p := player.global_position
	var ic: bool = (a["icerde"] as Callable).call(p)
	if player.ladder != null:
		_merdiven = player.ladder
		if not ic and hal == "dis":
			_tirman()
			_tepe_ac()
		return
	if not ic:
		_tirmandi = false
		_acildi = false
		if hal != "dis":
			_t += dt
			if _t > 1.2 or hal == "fark":
				_dagil()
				if _kilic_verdi:
					_kilic_verdi = false
					player.sheathe_blade()
		return
	_t += dt
	for q: Array in _cagri:
		q[0] = float(q[0]) - dt
	while not _cagri.is_empty() and float(_cagri[0][0]) <= 0.0:
		_haber(_cagri.pop_front())
	match hal:
		"dis":
			_fark()
		"fark":
			_yeni_oncu -= dt
			if _yeni_oncu <= 0.0:
				_yeni_oncu = 0.8
				if not _yakin_var(9.0) and _oncu_sec():      # oyuncu ilerledi (merdivenden avluya indi): önündekiler karşılar
					_t = minf(_t, 1.0)
			_yaklas()
			var b := Input.is_action_just_pressed("sword_attack") and _yakin_var(8.0)
			if hud.line_open and not b and _t < float(a["sabir"]) + 5.0:      # bölümün sözü yarıda kesilmesin: çevresini alırlar, söz bitince saldırırlar
				return
			if b or (_t > 0.9 and _yakin_var(2.7 if _t < float(a["sabir"]) else 4.5)) or _t > (float(a["sabir"]) + 6.0 if not _onculer.is_empty() else 1.2):
				_dovus()
		"nefes":
			if player.hp < _nefes_can:
				_nefes_can = player.hp
			if _t > float(a["nefes"]) or (_t > 1.5 and Input.is_action_just_pressed("sword_attack") and _yakin_var(5.0)):
				_fark()


# ------------------------------------------------------------------ fark etme

## Merdivende: tepedeki ikisi üçü döner, biri bağırır; dipteki dostlar seslenir
func _tirman() -> void:
	if _tirmandi or player._ladder_t < player.ladder.height * 0.35:
		return
	_tirmandi = true
	var tepe := player.ladder.point_at(player.ladder.height)
	var g := _gorev()
	if g:
		var k := 0
		for i: int in g.yakin(tepe, 7.0, a["taraf"], 4.0):
			g.dikkat(i, player.ladder.point_at(player.ladder.height * 0.6), k == 0)
			_donenler.append(i)
			k += 1
			if k >= 3:
				break
	Audio.sfx_at("bagir", tepe + Vector3(0, 0.6, -0.8), 1.0, 1.04)
	get_tree().create_timer(0.9, false).timeout.connect(func() -> void:
		if is_instance_valid(player) and player.ladder != null:      # sura tek başına çıkanı gören dostlar aşağıdan coşar
			Audio.sfx_at("nara", player.ladder.point_at(0.0) + Vector3(0, 1.5, 2.5), -2.0, 1.0))


## Tepeye üç dört basamak kala: başında dikilenler bir adım geri açılır. Çıkan oyuncu burun buruna kalıyor, dövüşün bakışı yere
## dönüyordu; savunan da kılıç boyu bırakır
func _tepe_ac() -> void:
	if _acildi or player._ladder_t < player.ladder.height - 1.9:
		return
	_acildi = true
	var c := player.ladder.top_exit()
	var ic := -player.ladder.front_dir()
	# Mazgal önü dar: açılan yana gider (yolun boyunca), dışarı değil
	var yan := ic.cross(Vector3.UP).normalized()
	var ac := func(y: Vector3) -> Vector3:
		var d := Vector3(y.x - c.x, 0, y.z - c.z)
		var h := c + yan * (2.35 if d.dot(yan) >= 0.0 else -2.35) + ic * clampf(d.dot(ic), 0.0, 0.8)
		h.y = y.y
		return h
	var g := _gorev()
	if g:
		for i: int in g.yakin(c, 1.9, a["taraf"], 2.0):
			g.bak(i, c)
			g.git(i, ac.call(g.yer(i)), 2.4)
			if not _donenler.has(i):
				_donenler.append(i)
	for n: Node3D in _canlilar():
		var y := n.global_position
		if not n is WallGuard or absf(y.y - c.y) > 2.0 or Vector2(y.x - c.x, y.z - c.z).length() > 1.9:
			continue
		n.is_birak()
		n.yuru(ac.call(y), 2.6, true)      # yüzü bizde, geri geri


## Oyuncu içeride göründü: yakındakiler işini bırakır, öne çıkanlar üstüne yürür; uzaktakiler sırayla haber verir
func _fark() -> void:
	if hal == "nefes" and (GameState.autotest or OS.has_feature("editor")):
		print("SURNOBETI nefes bitti sn=%.1f en az can=%.0f simdi=%.0f" % [_t, _nefes_can, player.hp])
	hal = "fark"
	_t = 0.0
	_onculer.clear()
	_cagri.clear()
	var p := player.global_position
	var n := mini(int(a["ilk"]) + dalga, int(a["en_cok"]))
	var aday: Array = []
	for c in _canlilar():
		var u := Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length()
		if u < 20.0 and absf(c.global_position.y - p.y) < 2.6:
			aday.append([u, "c", c])
	var g := _gorev()
	if g:
		for i: int in g.yakin(p, float(a["haber"]), a["taraf"]):
			var u: float = g.yer(i).distance_to(p)
			aday.append([u, "f", i])
			if u > float(a["gor"]):
				_cagri.append([0.5 + (u - float(a["gor"])) * 0.09, i])
	aday.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for q: Array in aday:
		if _onculer.size() < n and float(q[0]) < 26.0:
			_onculer.append([q[1], q[2]])
			if q[1] == "c" and q[2] is WallGuard:
				q[2].onde = true
		elif q[1] == "f" and float(q[0]) <= float(a["gor"]):
			g.dikkat(q[2], p, float(q[0]) < 5.0)
			_donenler.append(q[2])
	for q: Array in _onculer:
		if q[0] == "f":
			_donenler.append(q[1])
	Audio.sfx_at("bagir", _yeri(_onculer[0]) + Vector3(0, 1.6, 0) if not _onculer.is_empty() else p + Vector3(0, 1.6, -7.0), 4.0, 1.0)
	_kilic_cek()
	_izler_t = 0.0


## Bölümün kendi işi olan askerleri (saldıran sıra, mazgaldaki takviye) dövüşe girmez; dönüp bakar, haykırırlar
func _izler(dt: float) -> void:
	_izler_t -= dt
	if _izler_t > 0.0:
		return
	_izler_t = randf_range(0.7, 1.4)
	var l: Array = []
	var f: Callable = a["izler"]
	if f.is_valid():
		l.append_array(f.call())
	for c in _canlilar():
		if not c is WallGuard and not _onculer.any(func(q: Array) -> bool: return q[1] is Object and q[1] == c):
			l.append(c)
	var p := player.global_position
	for s in l:
		if not is_instance_valid(s) or not s is Soldier or not (s as Soldier).is_visible_in_tree() or s.has_meta("corpse") or s.global_position.distance_to(p) > float(a["gor"]):
			continue
		if not _izleyen.has(s):
			_izleyen.append(s)
			if s.look_target == null:
				s.look_target = player
				s.set_meta("sn_bakti", true)
	_izleyen = _izleyen.filter(func(s) -> bool: return is_instance_valid(s))
	if not _izleyen.is_empty() and randf() < 0.6:
		var s: Soldier = _izleyen[randi() % _izleyen.size()]
		if s.is_visible_in_tree() and s.get_parent() != null and not s.get_parent() is Duelist:
			if s.pose == "stand" and s.rig and s.rig.activity == "":
				s.emote("cheer")
			Audio.sfx_at("bagir", s, -6.0, randf_range(0.92, 1.08))


func _izler_birak() -> void:
	for s in _izleyen:
		if is_instance_valid(s) and s.has_meta("sn_bakti"):
			s.remove_meta("sn_bakti")
			if s.look_target == player:
				s.look_target = null
	_izleyen.clear()


func _haber(q: Array) -> void:
	var g := _gorev()
	if g == null:
		return
	g.haykir(q[1], player.global_position)
	if randf() < 0.4:
		Audio.sfx_at("bagir", g.yer(q[1]) + Vector3(0, 1.6, 0), -5.0, randf_range(0.92, 1.08))


## Üstüne yürüyenler geride kaldıysa aynı kattaki en yakınlar öne çıkar; eskiler işine döner. Kimse yoksa eskiler sürer
func _oncu_sec() -> bool:
	var p := player.global_position
	var n := mini(int(a["ilk"]) + dalga, int(a["en_cok"]))
	var aday: Array = []
	for c in _canlilar():
		if absf(c.global_position.y - p.y) < 1.6 and c.global_position.distance_to(p) < 14.0:
			aday.append([c.global_position.distance_to(p), "c", c])
	var g := _gorev()
	if g:
		for i: int in g.yakin(p, 18.0, a["taraf"], 1.6):
			aday.append([g.yer(i).distance_to(p), "f", i])
	if aday.is_empty():
		return false
	aday.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var yeni: Array = []
	for q: Array in aday.slice(0, n):
		yeni.append([q[1], q[2]])
	if not _onculer.is_empty() and yeni[0] == _onculer[0]:
		return false
	for q: Array in _onculer:
		if q[0] == "f" and g and not yeni.has(q):
			g.ise_don(q[1])
			_donenler.erase(q[1])
		elif q[0] == "c" and is_instance_valid(q[1]) and q[1] is WallGuard:
			q[1].onde = false
	_onculer = yeni
	for q: Array in _onculer:
		if q[0] == "f" and not _donenler.has(q[1]):
			_donenler.append(q[1])
		elif q[0] == "c" and q[1] is WallGuard:
			q[1].onde = true
	Audio.sfx_at("bagir", _yeri(_onculer[0]) + Vector3(0, 1.6, 0), 3.0, 1.03)
	return true


## Öne çıkanlar oyuncunun iki yanına, kılıç boyu uzağa yürür
func _yaklas() -> void:
	var g := _gorev()
	var p := player.global_position
	for j in _onculer.size():
		var q: Array = _onculer[j]
		if q[0] == "c":
			if is_instance_valid(q[1]) and q[1] is WallGuard:
				var c: WallGuard = q[1]
				var cd := Vector3(p.x - c.global_position.x, 0, p.z - c.global_position.z)
				if cd.length() < 2.3:
					if c.yolda() and not c._geri_geri:
						c.dur()
				else:
					c.yuru(p - cd.normalized() * 2.0 + cd.cross(Vector3.UP).normalized() * (0.45 if j % 2 == 0 else -0.45), 3.4)
			continue
		if q[0] != "f" or g == null or not g.saglam(q[1]) and not g.yolda(q[1]):
			continue
		var y: Vector3 = g.yer(q[1])
		var d := Vector3(p.x - y.x, 0, p.z - y.z)
		var u := d.length()
		if u < 2.5:
			g.dikkat(q[1], p)
			g.bak(q[1], p)
			continue
		var yan := d.cross(Vector3.UP).normalized() * (0.55 if j % 2 == 0 else -0.55)
		var h := p - d / u * 2.2 + yan
		h.y = p.y
		g.bak(q[1], p)
		g.git(q[1], h, 3.6)


func _yakin_var(r: float) -> bool:
	for q: Array in _onculer:
		var y := _yeri(q)
		if y != Vector3.INF and Vector2(y.x - player.global_position.x, y.z - player.global_position.z).length() < r:
			return true
	return false


func _yeri(q: Array) -> Vector3:
	if q[0] == "f":
		return _gorev().yer(q[1]) if _gorev() else Vector3.INF
	return (q[1] as Node3D).global_position if is_instance_valid(q[1]) else Vector3.INF


func _canlilar() -> Array:
	var f: Callable = a["canli"]
	if not f.is_valid():
		return []
	return (f.call() as Array).filter(func(c) -> bool:
		if not is_instance_valid(c) or not (c as Node3D).is_inside_tree():
			return false
		if c is WallGuard:
			c.nobet = self
			return c.visible and c.saglam() and c.soldier.is_visible_in_tree()
		return c is Soldier and c.is_visible_in_tree() and not c.has_meta("corpse") and not c.has_meta("stage_walk") and not c.get_parent() is Duelist)


## Oyuncu çekildi (indi, sahne başladı): herkes işine döner
func _dagil() -> void:
	hal = "dis"
	_t = 0.0
	_cagri.clear()
	_onculer.clear()
	_izler_birak()
	for c in _canlilar():      # nöbetçi kendi mazgalına yürür (WallGuard)
		if c is WallGuard:
			c.onde = false
			if c.yolda():
				c.dur()
	var g := _gorev()
	if g:
		for i: int in _donenler:
			g.ise_don(i)
	_donenler.clear()


# ------------------------------------------------------------------ kılıç

## Belindeki kılıcı çeker; dövüş bitince de elinde kalır (Player.keep_drawn_blade), dışarı inince kınına girer
func _kilic_cek() -> void:
	if player.has_kept_blade() or player.combat or player.free_hold != Vector3.INF:
		return
	_kilic_verdi = true
	var d := Duel.new()
	d.link_player = true
	hud.add_child(d)
	d.draw_blade(player, a["kilic"])
	d.stop()
	d.queue_free()
	Audio.sfx("kilic_cek", -7.0, 1.0)


# ------------------------------------------------------------------ dövüş

func _dovus() -> void:
	hal = "dovus"
	_cagri.clear()
	var sahne := get_parent() as Node3D
	hud.hedef_tut(self)      # dövüş boyunca hedef satırı burada; bölümün yazdığı saklanır
	var specs: Array = []
	var alinan: Array = []
	var gorevler: Array = []
	var p := player.global_position
	for q: Array in _onculer:
		var y := _yeri(q)
		if y == Vector3.INF or y.distance_to(p) > 16.0:      # yolda takılan, uzakta kalan dövüşe sonradan koşmaz
			continue
		var d := _duellocu(q, sahne)
		if d == null:
			continue
		specs.append({"duelist": d})
		if q[0] == "f":
			alinan.append(q[1])
		else:
			gorevler.append(q[1])
	# Yakında kimse yoksa (avlu, boş sur yolu) gözden uzak bir yerden koşup gelirler
	var n := mini(int(a["ilk"]) + dalga, int(a["en_cok"]))
	if specs.is_empty():
		var c := _cikis(p)
		for k in n:
			specs.append({"pos": _yanina(c, p, k), "blade": a["dusman_kilic"], "shield": k % 2 == 0, "name": _adi(gorunus(k, a["taraf"])), "look": gorunus(k, a["taraf"])})
	if int(a["dost"]) > 0 and not GameState.autotest_variant.ends_with("lose"):
		_dost_cik.call_deferred(sahne)
	var inmez := player.merdiven_yok
	player.merdiven_yok = true      # dövüşürken E merdivene bindirmez, "merdivenden in" yazısı vuruş yönünü örtmez
	_goze_bak()
	_izleyenler(p)
	var r: Dictionary = await StoryDuel.fight(sahne, hud, player, specs, a["kilic"], float(a["zorluk"]), 90.0,
		{"max_active": 2, "allies": 0, "rally": 9.0, "yenik": _yenik, "hedef": _hedef_yaz})
	if not is_inside_tree() or not is_instance_valid(player):
		return
	hud.hedef_birak(self)
	player.merdiven_yok = inmez
	var g := _gorev()
	if g:
		for i: int in alinan:
			g.sonra_geri(i, 45.0)
	for c in gorevler:
		if is_instance_valid(c):
			c.set_process(true)
			if c is WallGuard:
				c.onde = false
	_t = 0.0
	if GameState.autotest or OS.has_feature("editor"):
		print("SURNOBETI dalga=%d won=%s kisi=%d hedef=%s" % [dalga, r["won"], specs.size(), hud._hedef_ham.left(30)])
	if r["won"]:
		dalga += 1
		_kazandi()
	else:
		yenildi += 1
		player.frozen = false
		_dagil()


## Düellonun hedef satırı. Boş yazı: düello bitti, bölümün o anki hedefi hemen geri gelir (yenilgide: yere inip kalkınca)
func _hedef_yaz(t: String) -> void:
	if t == "" and not player.frozen and not player.is_down:
		hud.hedef_birak(self)
	else:
		hud.hedef_tutan_yaz(self, t)


## Kimsenin durmadığı yerde savunanların çıkacağı nokta: düşman tarafında, zemini olan, arada duvar bulunmayan yer. Önce gözün
## görmediği (arka, yan) ve uzak; hiçbiri yoksa oyuncunun iki adım ötesi
func _cikis(p: Vector3) -> Vector3:
	var ark := player.global_rotation.y
	for r: float in [8.0, 6.0, 4.5]:
		for y: float in [0.0, 0.7, -0.7, 1.3, -1.3, 2.0, -2.0, 2.6, -2.6, PI]:
			var c := p + Vector3(sin(ark + y), 0, cos(ark + y)) * r
			var fy := Unclip.floor_y(player, c, 1.6, 2.6)
			if is_nan(fy) or not bool((a["icerde"] as Callable).call(Vector3(c.x, fy, c.z))) or Unclip.in_solid(player, Vector3(c.x, fy + 0.9, c.z), 0.35):
				continue
			var q := PhysicsRayQueryParameters3D.create(Vector3(c.x, fy + 1.1, c.z), p + Vector3(0, 1.1, 0), 1, [player.get_rid()])
			var h := player.get_world_3d().direct_space_state.intersect_ray(q)
			if h.is_empty() or (h["collider"] as Node).get_parent() is Person:
				return Vector3(c.x, fy, c.z)
	return p + Vector3(sin(ark), 0, cos(ark)) * -2.4


## Koşup gelenlerin k'ıncısı: ilkinin yanında ya da ardında, içeride ve boş bir yerde (ikincisi surun öbür yüzüne, hendeğe düşüyordu)
func _yanina(c: Vector3, p: Vector3, k: int) -> Vector3:
	if k == 0:
		return c
	var geri := Vector3(c.x - p.x, 0, c.z - p.z).normalized()
	var yan := geri.cross(Vector3.UP)
	for d: Vector3 in [yan, -yan, geri, geri + yan, geri - yan]:
		var h := c + d * 1.0 * k
		var fy := Unclip.floor_y(player, h, 1.2, 1.6)
		if not is_nan(fy) and bool((a["icerde"] as Callable).call(Vector3(h.x, fy, h.z))) and not Unclip.in_solid(player, Vector3(h.x, fy + 0.9, h.z), 0.35):
			return Vector3(h.x, fy, h.z)
	return c


static func gorunus(k: int, taraf := "B") -> Dictionary:
	if taraf == "O":
		return {"coat": [Color("b3262d"), Color("2f5fa8"), Color("6a4a3a"), Color("4a6a3a")][k % 4], "pants": Color("e8e0d0"), "hat": ["azap", "turban", "bork"][k % 3], "mustache": true, "beard": k % 2 == 1}
	return {"coat": [Color("7a2a24"), Color("5a6a7a"), Color("6a5a3a"), Color("2e4a6a")][k % 4], "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": k % 2 == 0}


## Can çubuğundaki ad kılığa uyar: börklü yeniçerinin üstünde "Azap" yazıyordu
func _adi(look: Dictionary) -> String:
	return "SPK_JANISSARY" if str(look.get("hat", "")) == "bork" else str(a["ad"])


## Üstüne yürüyenin kendisi düellocu olur: figürse aynı yüz, aynı giysi, aynı yer; gerçek askerse kendi gövdesi (Devir)
func _duellocu(q: Array, sahne: Node3D) -> Duelist:
	var sk := clampf(float(a["zorluk"]) + GameState.diff("foe_skill"), 0.1, 0.95)
	var d: Duelist
	var kalkan := false
	if q[0] == "f":
		var g := _gorev()
		if g == null or (not g.saglam(q[1]) and not g.yolda(q[1])):
			return null
		var o: Dictionary = g.al(q[1])
		var lk := gorunus(int(q[1]), a["taraf"])
		lk["coat"] = o["coat"]
		kalkan = int(q[1]) % 2 == 0
		d = Duelist.new(lk, a["dusman_kilic"], sk, kalkan)
		AyniKisi.kopya_giysisi(d.body, o["model"], o["coat"])
		_ayarla(d)
		d.name_key = _adi(lk)
		d.position = sahne.to_local(o["yer"])
		sahne.add_child(d)
		d.global_position = o["yer"]
		d.global_rotation.y = o["yon"]
		_silah_dusur(sahne, o)
	else:
		var c: Node3D = q[1]
		if not is_instance_valid(c) or (c is WallGuard and not c.saglam()):
			return null
		var s: Soldier = c.soldier if c is WallGuard else c as Soldier
		if c is WallGuard:
			c.dur()
		var yer := s.global_position
		var yon := s.global_rotation.y
		kalkan = true
		if c.has_method("is_birak"):
			c.call("is_birak")
		d = Duelist.new(Melee.look_of(s), a["dusman_kilic"], sk, kalkan, s)
		_ayarla(d)
		Devir.al(d, s, sahne)
		d.position = sahne.to_local(yer)
		sahne.add_child(d)
		d.global_position = yer
		d.global_rotation.y = yon
		if c is WallGuard:
			c.set_process(false)
	return d


func _ayarla(d: Duelist) -> void:
	d.name_key = a["ad"]
	d.damage = 18.0 * GameState.diff("foe_dmg")
	d.max_hp = 80.0 * GameState.diff("foe_hp")
	d.hp = d.max_hp


## Mızrağını ya da yayını bırakıp kılıca davranır: eski silah yere düşer
func _silah_dusur(sahne: Node3D, o: Dictionary) -> void:
	Audio.sfx_at("kilic_cek", o["yer"] + Vector3(0, 1.2, 0), -6.0, randf_range(0.95, 1.1))
	if str(o["silah"]) != "mizrak":
		return
	var m := MeshInstance3D.new()
	m.mesh = _sap_agi()
	m.material_override = Crowd.material()
	sahne.add_child(m)
	var y0: float = o["yon"]
	var b := Basis(Vector3.UP, y0)
	var bas := Transform3D(b, (o["yer"] as Vector3) + b * Vector3(-0.3, 1.1, 0.2))
	var son := Transform3D(b * Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI * 0.5), (o["yer"] as Vector3) + b * Vector3(-0.75, 0.05, 0.1))
	m.global_transform = bas
	var tw := m.create_tween()
	tw.tween_method(func(t: float) -> void: m.global_transform = bas.interpolate_with(son, t), 0.0, 1.0, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: Audio.sfx_at("kick_metal", m, -16.0))


static var _sap: ArrayMesh

static func _sap_agi() -> ArrayMesh:
	if _sap != null:
		return _sap
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in [[0.016, 0.016, 2.2, 0.0, Color("6a4a2c")], [0.035, 0.002, 0.24, 1.22, Color("9aa0a8")]]:
		var c := CylinderMesh.new()
		c.bottom_radius = q[0]
		c.top_radius = q[1]
		c.height = q[2]
		c.radial_segments = 6
		c.rings = 1
		var ar := c.get_mesh_arrays()
		var rk := PackedColorArray()
		rk.resize((ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		rk.fill(q[4])
		ar[Mesh.ARRAY_COLOR] = rk
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		st.append_from(am, 0, Transform3D(Basis.IDENTITY, Vector3(0, q[3], 0)))
	_sap = st.commit()
	return _sap


## Dövüş sürerken aynı merdivenden dost çıkar, yanına atlar; önceki dövüşten yanında kalanlar da kılıca davranır
func _dost_cik(sahne: Node3D) -> void:
	var m := _melee(sahne)
	var n := 0
	for d in _dost_var():
		if m and d.global_position.distance_to(player.global_position) < 14.0:
			d.path.clear()
			m.add_ally(d)
			n += 1
	if n >= 2 or not is_instance_valid(_merdiven):
		return
	await get_tree().create_timer(3.5, false).timeout
	if hal != "dovus" or not is_instance_valid(_merdiven) or not is_instance_valid(player):
		return
	if player.global_position.distance_to(_merdiven.point_at(_merdiven.height)) > 24.0:
		return
	m = _melee(sahne)
	if m == null:
		return
	var on := _merdiven.front_dir()
	_yer_ac(_merdiven.top_exit(), 1.6)      # ineceği yerde dikilen açılır (tırmanan yeniçeri bir savunanın içinden geçiyordu)
	m.reinforce_climb(int(a["dost"]), _merdiven.point_at(0.0) + on * 0.35, _merdiven.point_at(_merdiven.height - 0.3) + on * 0.3, _merdiven.top_exit() - Vector3(0, 0.1, 0))
	for r: Dictionary in m._risen:
		if r["src"] == null and not _dostlar.has(r["d"]):
			_dostlar.append(r["d"])
			_inis_ac(r["d"], _merdiven.top_exit())


## Dost basamakları çıkarken ineceği yer boş tutulur
func _inis_ac(d: Duelist, yer: Vector3) -> void:
	var t := 0.0
	while is_instance_valid(d) and d.climbing() and t < 14.0 and is_inside_tree():
		await get_tree().create_timer(0.35, false).timeout
		t += 0.35
		if is_instance_valid(d) and d.global_position.y > yer.y - 3.0:
			_yer_ac(yer, 1.5)


## c'nin çevresindeki savunanlar r uzağa açılır (dövüşenler değil)
func _yer_ac(c: Vector3, r: float) -> void:
	var g := _gorev()
	if g:
		g.yer_ac(c, r)
	for n in _canlilar():
		if n is WallGuard and not n.yolda() and absf(n.global_position.y - c.y) < 1.6 and Vector2(n.global_position.x - c.x, n.global_position.z - c.z).length() < r:
			var h: Vector3 = n._kenara(c, r + 0.35)
			if h != Vector3.INF:
				n.is_birak()
				n.yuru(h, 2.6, true)


func _melee(sahne: Node3D) -> Melee:
	for n in sahne.get_children():
		if n is Melee and not n.is_queued_for_deletion() and is_instance_valid(n.duel) and n.duel.active:
			return n
	return null


func _dost_var() -> Array:
	_dostlar = _dostlar.filter(func(d) -> bool: return is_instance_valid(d) and d.is_inside_tree() and d.alive())
	return _dostlar


## Nefes molası: yanındaki dostlar oyuncunun burnunda ve merdivenin ağzında durmaz, iki yana açılıp sur yolunu tutar
func _dost_ac() -> void:
	var p := player.global_position
	var orta := _merdiven.top_exit() if is_instance_valid(_merdiven) else p
	var yan := (_merdiven.front_dir() if is_instance_valid(_merdiven) else Vector3.BACK).cross(Vector3.UP).normalized()
	var k := 0
	for d in _dost_var():
		if d.global_position.distance_to(p) > 16.0 or d.climbing():
			continue
		var h := orta + yan * ([3.4, -3.4, 5.0, -5.0][k % 4] as float)
		h.y = d.global_position.y
		d.target = null
		d.run_speed = 2.8
		d.path.assign([h])
		k += 1


## Dövüşe girmeyen yakındakiler donup izlemez: sırayla haykırır, el eder; kimi açılıp yer verir
func _izleyenler(p: Vector3) -> void:
	while is_inside_tree() and hal == "dovus":
		await get_tree().create_timer(randf_range(1.1, 2.4), false).timeout
		var g := _gorev()
		if g == null or not is_inside_tree() or hal != "dovus":
			return
		var l: Array[int] = g.yakin(p, 11.0, a["taraf"], 1.6)
		if l.is_empty():
			continue
		var i: int = l[randi() % l.size()]
		var y: Vector3 = g.yer(i)
		var d := Vector3(y.x - p.x, 0, 0)
		if y.distance_to(p) < 3.2 and absf(d.x) > 0.3:
			g.bak(i, p)
			g.git(i, y + d.normalized() * 1.6, 1.8)
		else:
			g.haykir(i, player.global_position)
			if randf() < 0.5:
				Audio.sfx_at("bagir" if randf() < 0.7 else "zorlan", y + Vector3(0, 1.6, 0), -5.0, randf_range(0.92, 1.08))
		if not _donenler.has(i):
			_donenler.append(i)


## Dövüş başladığında bakış yerdeyse (merdivenden yeni çıktı, rakip burnunun dibinde) göz hizasına kalkar
func _goze_bak() -> void:
	var t := 0.0
	while t < 1.0 and is_instance_valid(player) and _melee(get_parent() as Node3D) == null:      # Duel başta en yakın rakibe döner: ondan sonra
		await get_tree().process_frame
		t += get_process_delta_time()
	await get_tree().process_frame
	if not is_instance_valid(player) or hal != "dovus" or absf(player.camera.rotation.x) < 0.3:
		return
	create_tween().tween_property(player.camera, "rotation:x", -0.12, 0.3).set_trans(Tween.TRANS_SINE)


## Kazandı: çevredeki savunanlar kaçışır, aşağıdan nara yükselir; bölüm karşılığını verir
func _kazandi() -> void:
	hal = "nefes"
	player.set_meta("ok_izni", Time.get_ticks_msec() + int(float(a["nefes"]) * 1000.0))      # kısa nefes: o arada okçular ona atmaz (Nisanci)
	_nefes_can = player.hp
	var p := player.global_position
	var g := _gorev()
	if g:
		for i: int in _donenler:      # uzakta kalan işine döner; yakındakiler aşağıda kaçışır
			if g.yer(i).distance_to(p) >= 12.0:
				g.ise_don(i)
	_donenler.clear()
	_onculer.clear()
	if g:
		for i: int in g.yakin(p, 13.0, a["taraf"]):
			var y: Vector3 = g.yer(i)
			var s := 1.0 if y.x >= p.x else -1.0
			g.git(i, Vector3(y.x + s * randf_range(11.0, 16.0), y.y, minf(y.z, p.z + 0.4)), randf_range(4.2, 5.0), true)
	var kacan := 0
	for c in _canlilar():      # gerçek nöbetçiler de: yalnız uzaktaki figürler kaçıyordu, yanı başındaki olduğu yerde kalıyordu
		if c is WallGuard and absf(c.global_position.y - p.y) < 2.6 and c.global_position.distance_to(p) < 14.0:
			c.kac(p)
			if kacan < 2:
				Audio.sfx_at("zorlan", c, -4.0, randf_range(0.95, 1.1))
			kacan += 1
	Audio.sfx_at("nara", (_merdiven.point_at(0.0) if is_instance_valid(_merdiven) else p + Vector3(0, -8, 8)) + Vector3(0, 1.5, 3.0), 3.0, 1.0)
	_dost_ac()
	var f: Callable = a["kazandi"]
	if f.is_valid():
		f.call(p, dalga)


# ------------------------------------------------------------------ yenilgi

## Yenildi (ya da süre doldu): surdaysa tekmeyle aşağı, değilse yere yığılır, kollarından tutup dışarı bırakırlar
func _yenik(ayakta: Array) -> void:
	player.frozen = true
	player.velocity = Vector3.ZERO
	hud.hedef_tutan_yaz(self, "")
	hud.set_qte("")
	_kilic_verdi = false
	player.sheathe_blade(true)
	var p := player.global_position
	var f: Callable = a["dus"]
	var yer: Vector3 = f.call(p) if f.is_valid() else Vector3.INF
	if yer != Vector3.INF and yer.y > p.y - 2.0:
		yer = Vector3.INF      # düşecek yükseklik yok (avluda yenildi): sürüklenip dışarı bırakılır
	var en: Duelist = null
	for d in ayakta:
		if is_instance_valid(d) and d.visible and not d.climbing() and absf(d.global_position.y - p.y) < 1.5 \
				and (en == null or d.global_position.distance_to(p) < en.global_position.distance_to(p)):
			en = d
	if yer == Vector3.INF:
		player.down(false)
		var dis: Callable = a["disari"]
		var h: Vector3 = dis.call() if dis.is_valid() else _dis_yer
		await get_tree().create_timer(0.7, false).timeout
		await hud.fade_to(1.0, 0.4)
		if h != Vector3.INF:
			player.global_position = h
			player.velocity = Vector3.ZERO
		while player.is_down:
			await get_tree().process_frame
		await hud.card([[tr(a["esir_yazi"]), 24, Color("f2e6c9")]], 2.0 if not GameState.autotest else 0.3)
		hud.clear_card()
		await hud.fade_to(0.0, 0.4)
		player.frozen = false
		return
	_yer_ac(p, 2.0)
	await surdan_at(player, en, yer)
	player.down(false)
	while is_instance_valid(player) and player.is_down:
		await get_tree().process_frame
	player.frozen = false


## Diz çökeni tekmeyle dışarı atar: rakip iç yana geçer, tekmeler; oyuncu mazgalın üstünden aşağı düşer. Kamera atanı izler.
static func surdan_at(pl: Player, en: Duelist, yer: Vector3) -> void:
	var tree := pl.get_tree()
	var p := pl.global_position
	var dis := Vector3(yer.x - p.x, 0, yer.z - p.z).normalized()
	Audio.stinger("heart")
	pl.shake(0.3)
	pl.create_tween().tween_property(pl, "eye_height", 0.95, 0.3).set_ease(Tween.EASE_IN)
	var yan := dis.cross(Vector3.UP)
	# Öbürleri iki adım açılır; atan, oyuncunun içinden değil yanından dolaşır (kamera bir askerin parmaklarının, bacağının içinde kalıyordu)
	for n in tree.get_nodes_in_group("duellolar"):
		var d2 := n as Duelist
		if d2 == null or d2 == en or not d2.alive() or not d2.visible or d2.climbing() or absf(d2.global_position.y - p.y) > 1.5:
			continue
		var ac := Vector3(d2.global_position.x - p.x, 0, d2.global_position.z - p.z)
		if ac.length() < 2.3:
			d2.target = null
			d2.run_speed = 3.0
			d2.path.assign([p + yan * (2.6 if ac.dot(yan) >= 0.0 else -2.6) - dis * clampf(-ac.dot(dis), 0.0, 0.8)])
	if is_instance_valid(en):
		en.target = null
		en.run_speed = 4.2
		var o0 := Vector3(en.global_position.x - p.x, 0, en.global_position.z - p.z)
		var yol: Array[Vector3] = [p - dis * 1.35]
		if o0.dot(dis) > -0.5:
			yol.push_front(p + yan * (1.35 if o0.dot(yan) >= 0.0 else -1.35) - dis * 0.5)
		en.path.assign(yol)
		var t := 0.0
		while is_instance_valid(en) and t < 1.9 and Vector2(en.global_position.x - p.x + dis.x * 1.35, en.global_position.z - p.z + dis.z * 1.35).length() > 0.45:
			await tree.process_frame
			t += pl.get_process_delta_time()
			_bak(pl, en.global_position + Vector3(0, 1.3, 0), 7.0)
		if is_instance_valid(en):
			en.path.clear()
			en.target = pl
			t = 0.0
			while is_instance_valid(en) and t < 0.32:
				await tree.process_frame
				t += pl.get_process_delta_time()
				var o := pl.global_position - en.global_position
				en.global_rotation.y = lerp_angle(en.global_rotation.y, atan2(o.x, o.z), clampf(pl.get_process_delta_time() * 14.0, 0.0, 1.0))
				_bak(pl, en.global_position + Vector3(0, 1.4, 0), 10.0)
			if is_instance_valid(en):
				en.kick_player()
				await tree.create_timer(LimbAnim.KICK_HIT, false).timeout
	Audio.sfx("darbe", -7.5, 0.96)
	Audio.sfx("fall_scream", -3.0, 1.0)
	Audio.sfx("whoosh_fly", -4.0, 0.6)
	Fx.hitstop(0.05)
	pl.shake(0.6)
	var bak: Vector3 = en.global_position + Vector3(0, 1.4, 0) if is_instance_valid(en) else p - dis * 1.5 + Vector3(0, 1.4, 0)
	# Önce korkuluğun üstünden dışarı, sonra aşağı
	var on := maxf(0.6, Vector2(yer.x - p.x, yer.z - p.z).length() * 0.55)
	var kenar := p + dis * on + Vector3(0, 1.0, 0)
	var uc := func(q: Vector3) -> void:
		if is_instance_valid(pl):
			pl.global_position = q
			pl.velocity = Vector3.ZERO
			_bak(pl, bak, 14.0)
	var tw := pl.create_tween()
	tw.tween_method(uc, p, kenar, 0.36).set_ease(Tween.EASE_OUT)
	tw.tween_method(uc, kenar, yer + Vector3(0, 0.1, 0), clampf(sqrt(maxf(kenar.y - yer.y, 0.5) * 2.0 / 14.0), 0.3, 1.1)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	if not is_instance_valid(pl):
		return
	Audio.sfx("dus_govde", -5.5, 0.93)
	pl.shake(0.8)
	pl.global_position = yer + Vector3(0, 0.05, 0)
	if is_instance_valid(en):
		en.target = null


static func _bak(pl: Player, h: Vector3, hiz: float) -> void:
	var k := clampf(pl.get_process_delta_time() * hiz, 0.0, 1.0)
	var d := h - pl.camera.global_position
	pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-d.x, -d.z), k)
	pl.camera.rotation.x = lerpf(pl.camera.rotation.x, clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.3, 1.3), k)
