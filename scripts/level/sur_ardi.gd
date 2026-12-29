extends Node3D
## SUR ARDI: savunulan surun iç dibindeki yaşam. Surdan içeri inen (ya da şehirden sura yaklaşan) boş bir avlu yerine kuşatma gecesinin
## ardını görür: bez gölgelik altında yatan yaralılar ve onlara bakanlar, ateş başı, taş yığını ile onu merdivene taşıyanlar, sırasını
## bekleyen yedek bölük ve başındaki komutan. Yaralı olmayan herkes gorevli() listesindedir: içeri giren oyuncuya döner, bağırır, saldırır.
##
##   const SurArdi := preload("res://scripts/level/sur_ardi.gd")
##   var a := SurArdi.kur(host, {"yarali": Vector3(-32, 0, -3), "ates": Vector3(-26, 0, -9), "tas": Vector3(-22.8, 0, -5.4), "yuz": 0.0})
##   liste.append_array(SurArdi.gorevli({"tas": …, "yedek": Vector3(23.5, 0, -7.8), "yuz": 0.0}))      # npc/sur_gorevi.gd kişileri
##   var g := SurGorevi.kur(host, liste, …); a.isleri_ver(g, liste)      # kendi iş sırası ("adim") olanlar
##
## Yer verilmeyen öbek kurulmaz. yuz: sura bakış (rad; 0 = +z). gorunur: () -> bool verilirse sahne yalnız o doğruyken çizilir ve işler
## (surun dışındaki oyuncu ardını göremez: kare süresine binmesin); saniyede dört kez sorulur.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const SavasAlani := preload("res://scripts/level/savas_alani.gd")

## İş sıraları (npc/sur_gorevi.gd adımları). Ateş başında ısınan ellerini ateşe uzatıp ovuşturur, çömelir, yanındakine anlatır; yaralıya bakan
## yanına diz çöker, üstüne eğilip sargısını düzeltir. Uzun çömelme taş kesilmiş gibi duruyordu: en çok üç saniye
const ISINAN := [{"k": "kar", "sn": [3.0, 7.0], "h": 0.8}, {"k": "comel", "h": 0.4}, {"k": "kar", "sn": [2.0, 5.0], "h": 0.7}, {"k": "goster", "p": 0.35}, {"k": "dur", "sn": [0.8, 2.4]}]
const BAKAN := [{"k": "comel", "h": 0.4}, {"k": "istif", "h": 0.75, "p": 0.7}, {"k": "comel", "h": 0.45, "p": 0.6}, {"k": "bak", "p": 0.5}, {"k": "dur", "sn": [0.5, 1.5]}]
const KONUSAN := [{"k": "dur", "sn": [1.5, 4.0]}, {"k": "goster", "p": 0.5}, {"k": "dur", "sn": [1.0, 3.0]}, {"k": "bak", "p": 0.3}]

var _gor := Callable()
var _t := 0.0
var _gorev: Node                # npc/sur_gorevi.gd
var _es: Array = []             # avluyla birlikte çizilen, başka parçanın kurduğu düğümler (esle)
var _bakan: Array = []          # nefes arasında gözünü oyuncudan ayırmayanlar


static func kur(host: Node3D, ayar: Dictionary) -> Node3D:
	var k: Node3D = load("res://scripts/level/sur_ardi.gd").new()
	k.name = "SurArdi"
	k.set_meta("no_bake", true)
	host.add_child(k)
	k._gor = ayar.get("gorunur", Callable())
	var yuz := float(ayar.get("yuz", 0.0))
	var tohum := int(ayar.get("tohum", 7))
	for ad: String in ["yarali", "ates", "tas"]:
		if ayar.has(ad):
			var o := Node3D.new()
			o.name = ad.capitalize()
			k.add_child(o)
			o.position = ayar[ad]
			o.rotation.y = yuz
			k.call("_" + ad, o, tohum)
	k.set_process(k._gor.is_valid())
	return k


## Sura yakın işlerin kişileri (npc/sur_gorevi.gd tanımı): yedek mızraklılar iki sıra, komutanları önde; taşı yığından alıp istifleyenler
static func gorevli(ayar: Dictionary) -> Array:
	var renk: Array = load("res://scripts/level/garrison.gd").COATS
	var yuz := float(ayar.get("yuz", 0.0))
	var b := Basis(Vector3.UP, yuz)
	var l: Array = []
	if ayar.has("yedek"):
		var o: Vector3 = ayar["yedek"]
		var n := int(ayar.get("sira", 5))
		for i in n * 2:
			var x := (float(i % n) - (n - 1) * 0.5) * 1.45 + (0.35 if i >= n else 0.0) + 0.16 * sin(i * 4.7)
			l.append({"yer": o + b * Vector3(x, 0, -1.6 * float(i >= n) + 0.14 * sin(i * 2.9)), "yon": yuz + 0.12 * sin(i * 3.1), "is": "yedek", "taraf": "B", "coat": renk[i % renk.size()]})
		l.append({"yer": o + b * Vector3(0.4, 0, 2.6), "yon": yuz + PI - 0.25, "is": "komutan", "taraf": "B", "coat": renk[3]})
	if ayar.has("tas"):
		var o: Vector3 = ayar["tas"]
		for i in 3:
			var a := yuz + [0.3, 2.3, 4.4][i] as float
			l.append({"yer": o + Vector3(sin(a), 0, cos(a)) * 1.55, "yon": a + PI, "is": "istif", "taraf": "B", "coat": renk[(i * 2 + 1) % renk.size()]})
	# Isınanlar ve yaralılara bakanlar donuk kalabalıktı: avluda dövüşen oyuncunun yanı başında gökyüzüne bakıyor, ateş başında oturuyorlardı
	for m: Array in [["ates", Vector3(0.55, 0, 1.6), PI + 0.3, ISINAN, 1], ["ates", Vector3(-0.72, 0, 1.55), PI - 0.4, ISINAN, 3], ["ates", Vector3(-1.85, 0, -0.9), 1.1, KONUSAN, 5],
			["yarali", Vector3(-1.2, 0, -0.75), -PI * 0.5 + 0.2, BAKAN, 1], ["yarali", Vector3(2.95, 0, 0.55), -PI * 0.5 - 0.2, BAKAN, 3],
			["yarali", Vector3(0.95, 0, -2.4), -1.1, KONUSAN, 5], ["yarali", Vector3(-0.35, 0, -2.6), 1.35, KONUSAN, 1]]:
		if ayar.has(m[0]):
			l.append({"yer": (ayar[m[0]] as Vector3) + b * (m[1] as Vector3), "yon": yuz + float(m[2]), "is": "kazan", "adim": m[3], "taraf": "B", "coat": renk[int(m[4]) % renk.size()]})
	return l


## Kendi iş sırası olan kişilere verir (g: SurGorevi, liste: kurulduğu liste); avlu da kişilerini tanır
func isleri_ver(g: Node, liste: Array) -> void:
	_gorev = g
	for i in liste.size():
		if (liste[i] as Dictionary).has("adim"):
			g.kisiler[i].adimlar = liste[i]["adim"]
			g.kisiler[i].adim = i % (liste[i]["adim"] as Array).size() - 1


## Avludaki başka bir düğüm de (saray önünün eşyası, patikası) yalnız avlu görülebilirken çizilir; çarpışması ve işi sürer
func esle(n: Node3D) -> void:
	if n and _gor.is_valid():
		_es.append(n)
		n.visible = visible


func _process(d: float) -> void:
	_t -= d
	if _t > 0.0:
		return
	_t = 0.25
	var a: bool = _gor.call()
	if a != visible:
		visible = a
		for c in get_children():
			c.process_mode = Node.PROCESS_MODE_INHERIT if a else Node.PROCESS_MODE_DISABLED
		for n: Variant in _es:
			if is_instance_valid(n):
				n.visible = a
	if a:
		_goz()


## Avluda dövüş ya da iki dövüş arasındaki nefes (SurNobeti "dovus", "nefes") sürerken yakındakiler arkasını dönüp işine dalmaz: ateşin
## başındaki ayağa kalkar, döner, gözünü oyuncudan ayırmaz (ilk karşılık başka yerde başladıysa SurNobeti avludakileri tanımıyordu);
## uzaklaşınca, ortalık yatışınca işine döner
func _goz() -> void:
	var n := get_tree().get_first_node_in_group("sur_nobeti")
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if n == null or p == null or not is_instance_valid(_gorev):
		return
	var h := str(n.get("hal"))
	if not h in ["dovus", "nefes"] or p.global_position.y - global_position.y > 3.0:
		if h != "fark":
			for i: int in _bakan:
				_gorev.ise_don(i)
		_bakan.clear()
		return
	var y := p.global_position
	for i: int in _bakan.duplicate():
		if not _gorev.saglam(i) or _gorev.yer(i).distance_to(y) > 13.0:
			_gorev.ise_don(i)
			_bakan.erase(i)
		else:
			_gorev.bak(i, y)
	for i: int in _gorev.yakin(y, 10.0, "B"):
		if not _bakan.has(i):
			_gorev.dikkat(i, y, _bakan.size() % 3 == 0)
			_bakan.append(i)


## Gölgeliğin altında üç yatan yaralı, direğe yaslanan; su testisi, bez, kan izi. Yerel +z sura bakar
func _yarali(o: Node3D, tohum: int) -> void:
	Mutfak.golgelik(o, Vector3.ZERO, Vector2(6.6, 3.4), Color("b9ab8c"), -1.0, tohum)
	var renk: Array = Crowd.BYZ_COATS
	var l: Array = []
	for i in 3:
		var x := -2.2 + i * 2.05
		GModel.koy(o, "ordugah_kilim_yatak", Vector3(x, 0.012, 0.15), 90.0 + [4.0, -6.0, 3.0][i], {"ayak": Vector2(2.05, 0.95), "kat": "kumas"})
		l.append([Transform3D(Basis(Vector3.UP, [0.07, PI - 0.1, 0.05][i]), Vector3(x, 0.05, 0.15)), {"side": "B", "coat": renk[(tohum + i * 2) % renk.size()], "arm": "", "pose": "sirt_uzan"}])
	l.append([Transform3D(Basis(Vector3.UP, PI * 0.8), Vector3(-3.7, 0, 1.0)), {"side": "B", "coat": renk[(tohum + 9) % renk.size()], "arm": "", "pose": "sit_ground"}])
	Crowd.idle_vary(Crowd.place(o, l, false, false), {"max_mm": 2, "turn": 0.15})
	Crowd.yumusak(o, l)
	Mutfak.esya(o, "esya/el/esya_testi", Vector3(1.05, 0, -0.95), Vector3(0.26, 0.44, 0.26), 40.0)
	Mutfak.esya(o, "esya/el/esya_testi", Vector3(1.36, 0, -1.2), Vector3(0.22, 0.38, 0.22), 200.0)
	Mutfak.kova(o, Vector3(-0.55, 0, -1.05), 0.17, 0.28, Color("4a2a26"))
	Mutfak.kalkan(o, Vector3(3.55, 0, 1.35), Vector3(0, 0, -1), 0.35)
	SavasAlani.lekeler(o, [[Vector3(-2.0, 0, -1.3), 0.42], [Vector3(0.2, 0, -1.5), 0.3], [Vector3(2.3, 0, -1.2), 0.36], [Vector3(0.6, 0, -3.4), 0.26]], Color(0.17, 0.07, 0.05, 0.7), tohum)


## Yer ocağı (ısınanlar gorevli()'de). Mutfak.ates_basi'nin kişileri Osmanlı ordugâhınındır (saray avlusunda börklü yeniçeri oturuyordu):
## oradan yalnız eşya gelir
func _ates(o: Node3D, tohum: int) -> void:
	Mutfak.yer_ocagi(o, 0.5, tohum)
	Mutfak.ates_kume(o, 0.12, 0.3, 0.62, 1.3)
	Mutfak.ates_basi(o, Vector3.ZERO, PI * 0.5, tohum, 0)


## Sura çıkacak taşın yığını: katı, tepesi basık
func _tas(o: Node3D, tohum: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum * 91
	var ts: Array = []
	for i in 74:
		var r := 1.05 * sqrt(rng.randf())
		var a := rng.randf() * TAU
		ts.append([Vector3(cos(a) * r, 0.62 * maxf(0.0, 1.0 - r / 0.95) * rng.randf_range(0.5, 1.0), sin(a) * r), rng.randf_range(0.14, 0.27), false])
	Moloz.serp(o, ts, rng, "Tas_Sura", Color(0.62, 0.54, 0.45))
	Mutfak.kati(o, Vector3(1.5, 0.6, 1.5), Vector3(0, 0.3, 0))
