class_name EdirneInterlude
extends Node
## Ara bölüm "ARIZA · Edirne Sarayı, 1444 yazı" (v0.99.6, v0.99.8'de hareket ve hikâye elden geçti; docs/SIEGE.md §8).
## Bölüm 17'nin Büro önsözünde, sözleşme ve kameradan sonra, taraf seçiminden önce: Büro'dan geçen her oyun bir kez görür.
##   0 Kalibrasyon: Nihat makineyi kameraya alıştırmak için beş dakikalık bir atlama ister. Asansörde kadran 1453'e
##     kurulur; çantada leblebi varsa biri kadranın dişlisine kaçar (kıvılcım), yoksa Tolga'nın telefonu çalar. Kadran
##     1444'e kayar: kırmızı arıza girdabı.
##   1 Havuz: Tolga sarayın havuzuna düşer (fes suda yüzer), sudan çıkar. Çınarın altında İskendernâme okuyan on iki
##     yaşındaki Mehmed kitabı kapatır, kalkar, havuza yürür: "Sen Hızır mısın?" (edirne_who). Babası tahtı ona bırakıp
##     Manisa'ya çekilmiştir; Halil Paşa kapıdan yürüyüp eğilir, divana çağırır: tahtta çocuk, işi yürüten vezir.
##   2 Ders: yerde yürünür, basamakta pabuçlar çıkar; Gürânî duvardan değneği alır, herkes minderine oturur (Tolga
##     da: göz hizası iner). "Âlem kadîm mi, hâdis mi?"; Tolga'ya "Dünya nasıldır?" (edirne_answer; "düz"de değnek
##     kalkar, eğilme QTE'si)
##   3 Kütüphane: şehzade raftan İskendernâme'yi alır, açar; usturlabın halkalarını çevirir (Uluğ Bey, Ali Kuşçu);
##     ilk Kayser (edirne_caesar; "Brütüs"te Halil yürüyerek gelir); defterini Tolga'ya uzatır (tuğra, surlu şehir);
##     gelecek (edirne_future); çantada küp (elinde çözer) ya da selfie çubuğu (flaş, karikatür) varsa
##   4 Rehine prensler: Vlad taburesinde gerçekten yontar (çakı, sopa, talaş), Radu nişan tahtasına ok atar; tarihi
##     değiştiren seçim (edirne_vlad: kebab: Radu matbahtan siniyle et getirir, şişler ızgarada E ile çevrilip kızarır /
##     policy: poliçe elden ele, Vlad yüzüğüyle mühürler / legend: duvara yarasa gölgesi, Vlad not alır / none)
##   5 Kaçış: Halil ve muhafızlar kapıdan koşarak gelir; havuza dalış (yakalanan sallanıp havuza atılır). Çocuklar
##     havuz kenarına koşup el sallar. Nihat geri çeker.
##   6 Büro: asansörden sırılsıklam inilir, Nihat peştemal uzatır; Vikipedi farkı; "Bu oyunun adı 'Gerçek Tarih Bu
##     Değil'… Ne yaptın sen?!"; düzeltme damgası, dipnot kalır.
## İzleri: 33o ve 26 (Fatih tanır), 14 (sicil), 15 (İnsanların Akıbeti), 12 (sonraki oyunlarda).
## Yürüyüşler yerdedir (_walk: basamak ve döşeme yüksekliğinde ara noktalar); otomatik testte de hızlı yürünür ve
## Unclip.walk_audit havada yürüyeni "VISAUDIT float walking" diye yakalar.
## Otomatik test (Bölüm 17 varyantı → seçimler):
##   "" (varsayılan)   hizir, dunno, veni, told, kebab
##   osm              time, round, brutus, silent, none
##   edirne_policy    greek, flat (eğilir), salad, told, policy
##   edirne_legend    hizir, flat (yer), brutus, book, legend   (--bag=phone,book,selfie,cube)
##   edirne_none      time, dunno, veni, silent, none

const ORIGIN := Vector3(3000.0, 0.0, 0.0)
const PICKS := {
	"": {"who": "hizir", "answer": "dunno", "caesar": "veni", "future": "told", "vlad": "kebab"},
	"osm": {"who": "time", "answer": "round", "caesar": "brutus", "future": "silent", "vlad": "none"},
	"edirne_policy": {"who": "greek", "answer": "flat", "caesar": "salad", "future": "told", "vlad": "policy"},
	"edirne_legend": {"who": "hizir", "answer": "flat", "caesar": "brutus", "future": "book", "vlad": "legend"},
	"edirne_none": {"who": "time", "answer": "dunno", "caesar": "veni", "future": "silent", "vlad": "none"},
}
const WHO := ["hizir", "time", "greek"]
## Seçime göre değişen replikler [konuşmacı, anahtar] çiftleriyle açıkça yazılır: tools/voice_map.py konuşmacıyı
## buradan okur (anahtar adındaki "M" kısaltması Saniye'ye gidiyordu, şehzadenin satırı onun sesiyle üretiliyordu).
const RUN_LINE := {"hizir": ["SPK_SEHZADE", "D17E_M_RUN_HIZIR"], "time": ["SPK_SEHZADE", "D17E_M_RUN_TIME"],
	"greek": ["SPK_SEHZADE", "D17E_M_RUN_GREEK"]}
const BYE_LINE := {"hizir": ["SPK_SEHZADE", "D17E_M_BYE_HIZIR"], "time": ["SPK_SEHZADE", "D17E_M_BYE_TIME"],
	"greek": ["SPK_SEHZADE", "D17E_M_BYE_GREEK"]}
const WHAT_LINE := {
	"kebab": [["SPK_TOLGA", "D17E_T_WHAT_KEBAB"], ["SPK_NIHAT", "D17E_N_WHAT_KEBAB"]],
	"policy": [["SPK_TOLGA", "D17E_T_WHAT_POLICY"], ["SPK_NIHAT", "D17E_N_WHAT_POLICY"]],
	"legend": [["SPK_TOLGA", "D17E_T_WHAT_LEGEND"], ["SPK_NIHAT", "D17E_N_WHAT_LEGEND"]],
	"none": [["SPK_TOLGA", "D17E_T_WHAT_NONE"], ["SPK_NIHAT", "D17E_N_WHAT_NONE"]]}
## Ofiste Vikipedi ekranının önü (ekran sol duvarda, x -2.9)
const BOARD_VIEW := Vector3(-1.3, 0.0, 1.2)

## Yollar (saray yerel; her nokta zemin yüksekliğinde: çimen 0, taş basamak 0,15, köşk döşemesi 0,3). Basamaklar
## kenarın iki yanındaki nokta çiftleriyle verilir (kenardan 8 cm önce, 8 cm sonra): _walk onları adım adım çıkar.
const POOL_MEET := Vector3(0.4, 0.0, 3.7)          # şehzade havuzun kuzey kenarında Tolga'yı karşılar
const TOLGA_OUT := Vector3(-1.2, 0.0, 2.75)        # Tolga havuzdan buraya çıkar
const PATH_TO_DERS := [Vector3(0.6, 0.0, 7.0), Vector3(0.6, 0.0, 10.92), Vector3(0.6, 0.15, 11.08), Vector3(0.6, 0.15, 11.42),
	Vector3(0.6, 0.3, 11.58), EdirnePalace.MEHMED_DERS]
## Kütüphanede masanın güneyinden dolaşılır (masa pencerenin önünde, şehzade masa ile pencere arasında durur)
const LIB_AROUND := Vector3(17.4, 0.3, -0.5)
const PATH_TO_LIB := [Vector3(0.6, 0.3, 11.58), Vector3(0.6, 0.15, 11.42), Vector3(0.6, 0.15, 11.08), Vector3(0.6, 0.0, 10.92),
	Vector3(5.5, 0.0, 9.8), Vector3(10.8, 0.0, 6.0), Vector3(12.42, 0.0, 1.0), Vector3(12.58, 0.15, 1.0), Vector3(12.92, 0.15, 1.0),
	Vector3(13.08, 0.3, 1.0), Vector3(14.6, 0.3, -0.5), LIB_AROUND, EdirnePalace.MEHMED_LIB]
const PATH_TO_AVLU := [LIB_AROUND, Vector3(14.6, 0.3, -0.5), Vector3(13.08, 0.3, 1.0), Vector3(12.92, 0.15, 1.0), Vector3(12.58, 0.15, 1.0),
	Vector3(12.42, 0.0, 1.0), Vector3(6.5, 0.0, -3.8), Vector3(-5.0, 0.0, -3.8), Vector3(-10.0, 0.0, -3.2), EdirnePalace.MEHMED_AVLU]
const HAVUZ_GUNEY := Vector3(1.2, 0.0, -3.8)       # havuzun güneyindeki yol
const SHELF_STAND := EdirnePalace.SHELF_STAND       # güney rafının önü (İskendernâme'ye uzanılır)
const ASTRO_TOLGA := Vector3(17.6, 0.3, -0.35)       # oyuncu usturlabı buradan çevirir
const ROD_STAND := Vector3(2.0, 0.3, 16.55)        # Gürânî değneğe uzanır
const RADU_ARCH := Vector3(-15.6, 0.0, -8.4)       # Radu'nun ok attığı yer (güneydeki nişan tahtasına bakar)
const RADU_TO_DOOR := [Vector3(-14.4, 0.0, -1.5), Vector3(-18.1, 0.0, -3.0)]   # Vlad'ın kuzeyinden rehine odasının kapısına
const RADU_TRAY := Vector3(-15.9, 0.0, -3.9)       # Radu siniyle mangalın yanına gelir
const RADU_WATCH := Vector3(-17.3, 0.0, -3.4)      # Radu mangalın kuzeybatısından izler (Tolga'nın görüşünün solunda, geride)
## W19M onarım 2: Radu siniyi kütüğe koyarken durduğu yer (sininin yerinin 0,5 m güneyi: yük gövdenin 0,5 önünde, Person.carry;
## kütük z ± 0,25, gövde yarıçapı 0,25)
const RADU_SINI := Vector3(-14.78, 0.0, -3.92)
const VLAD_UP := Vector3(-14.4, 0.0, -2.7)         # Vlad taburesinden kalkınca durduğu yer (kütüğün doğu ucu)
const GURANI_TO_TOLGA := [Vector3(-0.7, 0.3, 15.9), Vector3(-0.45, 0.3, 13.8)]   # hocanın rahlesinin yanından Tolga'nın başına
const GURANI_BACK := [Vector3(-0.7, 0.3, 15.9), EdirnePalace.HOCA_SPOT]
const COOK_SPOT := Vector3(-15.25, 0.0, -4.75)     # Tolga mangalın başında
const HALIL_POOL := Vector3(4.4, 0.0, 1.0)         # Halil havuzun doğu kenarında eğilir
const GATE_IN := Vector3(0.0, 0.0, -15.5)

var host: Node3D
var hud: Hud
var player: Player
var bureau: Bureau
var nihat: Person
var board: Node3D
var palace: EdirnePalace
var mehmed: Person
var gurani: Person
var vlad: Person
var radu: Person
var halil: Person
var guards: Array[Person] = []
var _bureau_env: Environment
var _picks: Dictionary = {}
var _rod_done := false
var _archery := false
var _arrows: Array[Node3D] = []
## Canlı çekim (--flag=shots17:edirne_live): sahne gerçekten oynanır, ana anlarda kare alınır (_snap)
var _shot := Callable()


func run(h: Node3D, hd: Hud, pl: Player, bu: Bureau, ni: Person, bo: Node3D) -> void:
	# G32: sarayın modelleri kalibrasyon sırasında iş parçacıklarında önden yüklenir (sarayın kurulumu beklemesin)
	GModel.on_yukle(EdirnePalace.modeller())
	host = h
	hud = hd
	player = pl
	bureau = bu
	nihat = ni
	board = bo
	host.add_child(self)
	_picks = PICKS.get(GameState.autotest_variant, PICKS[""])
	hud.set_objective("")
	await _calibration()
	await _arrive()
	await _lesson()
	await _library()
	await _hostages()
	await _escape()
	await _aftermath()
	# Sonraki oyunlarda Bölüm 12'de Fatih bir an durur (oyunlar arasında kalır)
	GameState.bump_stat("edirne_seen", 1, true)
	queue_free()


# ================================================================ yardımcılar

func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


## Sahne arası nefes: oyunda s saniye, otomatik testte bir an.
## Biri bir şeyi almak için yanına yürür (kol boyuna kadar), ya da yerine döner. near: hedefin kol boyu önünde durur.
func _step_to(p: Person, target: Vector3, near := true) -> void:
	var to := target
	to.y = p.global_position.y
	if near:
		to = to + (p.global_position - to).normalized() * 0.75
	if GameState.autotest and not GameState.pace:
		p.global_position = to
		return
	var d := p.global_position.distance_to(to)
	if d < 0.1:
		return
	p.face_toward(to)
	var tw := create_tween()
	tw.tween_property(p, "global_position", to, d / 1.4)
	await tw.finished
	if not near:
		p.face_toward(player.global_position)

func _beat(s: float) -> void:
	await get_tree().create_timer(0.05 if GameState.autotest else s, false).timeout


## Söz oyuncu serbestken akar (ara bölümün altı buçuk dakikası neredeyse kıpırdamadan dinleniyordu): sıra ve ses aynı.
## Yalnız derste oturuş, değnek anı, kısa devir teslimler ve seçimler donuk. Test botunda eski sıra.
const SerbestSoz := preload("res://scripts/ui/serbest_soz.gd")

func _serbest(kim: Node3D, sozler: Array, menzil := 5.5) -> void:
	await SerbestSoz.soyle(self, kim, sozler, menzil)


## Söz yokken de (biri yürürken, bir şey getirirken) oyuncu serbest
func _birak() -> void:
	if not GameState.autotest:
		player.frozen = false
		player.odak_yenile()


## Oyuncu yerine kendisi gelir: uzaktaysa hedef gösterilir, yaklaşınca yerleşir
func _gel(local: Vector3, hedef: String, look: Node3D = null, yakin := 1.3) -> void:
	if not GameState.autotest:
		var uzak := func() -> bool:
			var d := player.global_position - _p(local)
			return Vector2(d.x, d.z).length() > yakin
		if uzak.call():
			player.frozen = false
			hud.set_objective(tr(hedef), _p(local) + Vector3(0, 1.0, 0))
			while uzak.call():
				await get_tree().process_frame
			hud.set_objective("")
		player.frozen = true
	await _settle_player(local, look)


## Elden ele geçecek şey için oyuncu kişinin yanında olsun (serbest sözde uzaklaşmış olabilir)
func _yanina(kim: Person, spk: String, m := 2.6) -> void:
	if GameState.autotest:
		return
	if player.global_position.distance_to(kim.global_position) > m:
		player.frozen = false
		hud.set_objective(tr("UI_OBJ_SOZ_BITMEDI") % tr(spk), kim, 1.9)
		while player.global_position.distance_to(kim.global_position) > m:
			await get_tree().process_frame
		hud.set_objective("")
	player.frozen = true


## Oyuncunun işi: hedef gösterilir, oyuncu yanına gidip E'ye basar. Testte işin durulacak yerine konur.
func _is_yap(ad: String, yer: Vector3, boy: Vector3, hedef: String, istem: String, dur: Vector3) -> void:
	if GameState.autotest:
		player.global_position = _p(dur) + Vector3(0, 0.05, 0)
		await _wait(0.1)
		return
	var id := "ed_" + ad
	var kutu := Props.interactable(palace, id, boy, yer)
	var oldu := [false]
	var odak := func(o: String) -> void: hud.set_prompt(tr(istem) if o == id else "")
	var bas := func(o: String) -> void:
		if o == id:
			oldu[0] = true
	player.focus_changed.connect(odak)
	player.interacted.connect(bas)
	player.frozen = false
	hud.set_objective(tr(hedef), _p(yer))
	player.odak_yenile()
	while not oldu[0]:
		await get_tree().process_frame
	player.focus_changed.disconnect(odak)
	player.interacted.disconnect(bas)
	kutu.queue_free()
	hud.set_prompt("")
	hud.set_objective("")
	player.frozen = true


func _p(local: Vector3) -> Vector3:
	return palace.to_global(local)


func _pick(kind: String) -> String:
	return String(_picks.get(kind, ""))


## Seçim: anahtarlar ve kimlikleri sırayla; otomatik testte varyantın kimliği seçilir.
func _choose(keys: Array, ids: Array, kind: String, kim: Node3D = null) -> String:
	if kim:      # serbest sözde başka yere bakan oyuncu, seçerken soranı görür
		player.frozen = true
		await _turn_to(kim, 0.35)
	var want := ids.find(_pick(kind))
	var c := await hud.choose(keys, 0.0, maxi(want, 0))
	return String(ids[clampi(c, 0, ids.size() - 1)])


## Ekranın ortasında kırmızı "[kaynak belirtilmeli]" damgası (rivayet, ya da Tolga tarihe salata soktu).
func _cn() -> void:
	Audio.sfx("stamp", -6.0, 1.3)
	var l := Label.new()
	l.text = tr("PROP17_WIKI_CN")
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", Color("e0302a"))
	l.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.9))
	l.add_theme_constant_override("outline_size", 8)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	l.position.y += 150.0
	l.rotation = -0.06
	hud.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(0.4 if GameState.autotest else 1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


const MINDER_GERI := 0.12


## Derste minderine (hocada postuna) bağdaş kurar: kişi minderin üstüne kalkar. Minder kutusu kişinin zemininin 5 cm
## üstünde; zeminde oturan modelin bacakları minderin içinde kalıyor, bel altı görünmüyordu (17e 06_seated).
func _minderde_otur(p: Person, geri := MINDER_GERI) -> void:
	p.set_activity("sit_ground")
	# 0.99.140 (G32 minderleri): bağdaşta modelin kalçası bebeğinkinin önünde (Halil 16 cm, şehzade 6 cm): kişi minderin
	# ön kenarına ilişip rahleye giriyordu. Kişi bakış yönünün tersine kendi payı kadar alınır (şehzade 6 cm: 12 cm'de
	# Tolga'nın oturuş karesinde kameraya yaklaşıp yüzü kadrajın kenarında kesiliyordu, c28 06_seated).
	var ileri := p.transform.basis.z
	ileri.y = 0.0
	if ileri.length() > 0.01:
		p.position -= ileri.normalized() * geri
		p.set_meta("minder_geri", ileri.normalized() * geri)
	var y0 := p.position.y
	if absf(y0 - EdirnePalace.FLOOR_H) < 0.02:
		p.position.y = EdirnePalace.FLOOR_H + EdirnePalace.MINDER_UST


## Minderden kalkar: oturuşta geri alınan pay geri verilir (ayaklar minderin ön kenarında). Geri alınmış yerde kalkan
## şehzadenin sağ ayağı minderin kabarık ortasına gömülüyordu (Fable c28, 10_ders_down)
func _minderden_kalk(p: Person) -> void:
	p.set_activity("")
	if p.has_meta("minder_geri"):
		p.position += p.get_meta("minder_geri") as Vector3
		p.remove_meta("minder_geri")


func _person(look: Dictionary, spk: String, at: Vector3, face: Vector3) -> Person:
	var p := Person.new(look)
	if spk != "":
		p.set_meta("spk", spk)
	else:
		p.set_meta("no_talk", true)
	p.set_meta("no_chat", true)
	p.set_meta("walk_float_audit", true)
	palace.add_child(p)
	p.position = at
	p.face_toward(_p(face))
	return p


## Bir kişi bir yol boyunca yürür (yerel noktalar, her biri zemin yüksekliğinde). Düz parçalar Walker.go ile (kimsenin
## içinden geçmez, engelin yanından dolanır); basamaklar ve kısa parçalar _step ile: kenarda ayak kalkar, öbür
## basamağa iner. Kimse havada yürümez: Walker yerde yürür (ground), yüksekliği her adımda ayağın altındaki zeminden
## alır. Otomatik testte de yürünür (üç kat hızlı): denetim yürüyüşü görür.
func _walk(who: Person, path: Array, spd := 1.3, direct := false) -> void:
	var s := spd * (3.0 if GameState.autotest and not GameState.pace else 1.0)
	# Sevinçle sıçrayan ("cheer") yere inince yürür: sıçrayışın tween'i yüksekliği yürüyüşle aynı anda yazıyordu
	# (Radu kebaba havada koşuyordu). En çok 1,5 sn: iz kalırsa yürüyüş sonsuza dek beklemesin.
	var at := 0.0
	while is_instance_valid(who) and who.has_meta("airborne") and at < 1.5:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		at += get_process_delta_time()
	if not is_instance_valid(who):
		return
	who.remove_meta("airborne")
	var gen := int(_walk_gen.get(who, 0))
	var prev := who.position
	for pt: Vector3 in path:
		if not is_instance_valid(who) or int(_walk_gen.get(who, 0)) != gen:
			return
		var flat := Vector2(pt.x - prev.x, pt.z - prev.z).length()
		if direct or absf(pt.y - prev.y) > 0.02 or flat < 0.6:
			await _step(who, prev, pt, s, gen)
		else:
			var w := Walker.go(who, _p(pt), s)
			w.ground = true
			await w.arrived
		prev = pt
	if is_instance_valid(who) and int(_walk_gen.get(who, 0)) == gen:
		who.position = path[-1]


## Süren yürüyüşü keser (yol arkadaşı kapıda takıldı, oyuncu çoktan vardı): bekleyen betik sürer, kişiyi çağıran yerine koyar.
var _walk_gen := {}
var _shoes: Array[Node3D] = []
const FLOOR_STEP := 0.15


func _cancel_walk(who: Person) -> void:
	if not is_instance_valid(who):
		return
	_walk_gen[who] = int(_walk_gen.get(who, 0)) + 1
	for n in who.get_parent().get_children():
		var w := n as Walker
		if w and w.person == who:
			w.set_physics_process(false)
			w.arrived.emit()
			w.queue_free()


## Basamak adımı: a'dan b'ye (yerel) kısa yürüyüş; yükseklik parçanın ortasında (kenarın üstünde) değişir, adım biraz
## yavaşlar. Bacaklar Rig'de hızdan kendiliğinden yürür.
func _step(who: Person, a: Vector3, b: Vector3, spd: float, gen := -1) -> void:
	var d := Vector2(b.x - a.x, b.z - a.z)
	if d.length() > 0.01:
		who.rotation.y = atan2(d.x, d.y)
	var secs := maxf(0.12, (d.length() + absf(b.y - a.y) * 2.0) / maxf(spd * 0.7, 0.1))
	var go := func(v: float) -> void:
		if not is_instance_valid(who) or (gen >= 0 and int(_walk_gen.get(who, 0)) != gen):
			return
		var p := a.lerp(b, v)
		p.y = lerpf(a.y, b.y, smoothstep(0.3, 0.7, v))
		who.position = p
	var tw := create_tween()
	tw.tween_method(go, 0.0, 1.0, secs)
	await tw.finished


## Biri yol boyunca yürür, oyuncu ardından gelir (hedefi işaretli). Oyuncu gelene dek beklenir; yol arkadaşı takılırsa yerine konur: sahne
## beklemesin. Otomatik testte kişi yürür, oyuncu ışınlanır.
func _go_together(who: Person, path: Array, player_to: Vector3, obj_key: String) -> void:
	if GameState.autotest and GameState.pace:      # gerçek hızda film: bot da ardından yürür
		hud.set_objective(tr(obj_key), _p(player_to) + Vector3(0, 1.0, 0))
		await _bot_izle(who, _walk_bg(who, path, 1.4))
		var son := 0.0
		while son < 4.0 and _bot_adim(_p(player_to), 0.15):
			await get_tree().process_frame
			son += get_process_delta_time()
		hud.set_objective("")
		return
	if GameState.autotest:
		await _walk(who, path, 1.4)
		player.global_position = _p(player_to) + Vector3(0, 0.05, 0)
		await _wait(0.1)
		return
	var runner := _walk_bg(who, path, 1.4)
	player.frozen = false
	hud.set_objective(tr(obj_key), _p(player_to) + Vector3(0, 1.0, 0))
	var t := 0.0
	while player.global_position.distance_to(_p(player_to)) > 2.2 and (t < 25.0 or not GameState.autotest):      # oyuncu gelene dek beklenir (25 sn dolunca ışınlanıyordu)
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()
	hud.set_objective("")
	player.frozen = true
	# Oyuncu vardı: yol arkadaşı birkaç saniye beklenir. Kapıda ya da basamakta takıldıysa (kütüphanede "Fatih'i beklerken
	# kilitlendi") perde arkasında yerine konur; eskiden yürüyüş bitene dek sınırsız beklenirdi.
	var w := 0.0
	while not runner.done and w < 6.0:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		w += get_process_delta_time()
	var far := player.global_position.distance_to(_p(player_to)) > 2.2
	if not runner.done or far:
		await hud.fade_to(1.0, 0.3)
		if not runner.done:
			_cancel_walk(who)
			who.position = path[-1]
		if far:
			player.global_position = _p(player_to) + Vector3(0, 0.05, 0)
		await hud.fade_to(0.0, 0.3)


## Sözün bir kısmı yürürken geçer: kişi önden gider, oyuncu beş metreden geride kalırsa durup bekler. Sözler bitip ikisi yan yana
## gelince sürer; oyuncu donuktur (seçim gelebilir). bacaklar: her biri nokta dizisi, aralarında oyuncu beklenir
func _yolda(kim: Person, bacaklar: Array, sozler: Array, hiz := 1.3) -> void:
	var r := Run.new()
	_yolda_yuru(kim, bacaklar, hiz, r)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ17E_FOLLOW"), kim, 1.4)
	if GameState.autotest:
		_bot_izle(kim, r)
	await hud.soz_akisi(sozler, {"konusan": kim, "menzil": 7.0})
	while not r.done or (not GameState.autotest and player.global_position.distance_to(kim.global_position) > 3.0):
		await get_tree().process_frame
	hud.set_objective("")
	player.frozen = true
	if not GameState.pace and GameState.autotest:
		player.global_position = kim.global_position + Vector3(1.4, 0.05, 0.3)
	kim.look_target = player


func _yolda_yuru(kim: Person, bacaklar: Array, hiz: float, r: Run) -> void:
	kim.look_target = null
	for b: Array in bacaklar:
		while not GameState.autotest and player.global_position.distance_to(kim.global_position) > 5.0:
			kim.look_target = player
			await get_tree().process_frame
		kim.look_target = null
		await _walk(kim, b, hiz)
	r.done = true


## Film botu: birinin ardından yürür (ışınlanan bot yürüyüşü hiç göstermiyordu)
func _bot_izle(kim: Person, r: Run) -> void:
	while GameState.pace and not r.done:
		await get_tree().process_frame
		_bot_adim(kim.global_position, 2.1)


func _bot_adim(hedef: Vector3, dur: float, hiz := 2.3) -> bool:
	var d := (hedef - player.global_position) * Vector3(1, 0, 1)
	if d.length() > 0.3:
		player.face(hedef + Vector3(0, 1.35, 0))
	if d.length() <= dur:
		return false
	var q := player.global_position + d.normalized() * minf(d.length() - dur, hiz * get_process_delta_time())
	q.y = lerpf(q.y, hedef.y + 0.05, 0.15)
	player.global_position = q
	return true


## Arka planda süren yürüyüş (sahne beklemeden sürer): done, varınca true olur.
class Run:
	var done := false


func _walk_bg(who: Person, path: Array, spd := 1.3, direct := false) -> Run:
	var r := Run.new()
	_walk_mark(who, path, spd, r, direct)
	return r


func _walk_mark(who: Person, path: Array, spd: float, r: Run, direct := false) -> void:
	await _walk(who, path, spd, direct)
	r.done = true


func _until(r: Run, limit := 20.0) -> void:
	var t := 0.0
	while not r.done and t < limit:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()


func _look(at: Node3D) -> void:
	if at:
		player.face(at.global_position + Vector3(0, 1.25 * at.scale.y if at is Person and (at as Person).child else 1.5, 0))


## Kamera yumuşakça bir noktaya döner (konuşan değişince, bir şey gösterilince).
func _turn(point: Vector3, secs := 0.45) -> void:
	if GameState.autotest:
		player.face(point)
		return
	var y0 := player.rotation.y
	var p0 := player.camera.rotation.x
	var to := point - player.global_position
	var y1 := atan2(-to.x, -to.z)
	var p1 := atan2(to.y - player.eye_height, Vector2(to.x, to.z).length())
	var step := func(v: float) -> void:
		player.rotation.y = lerp_angle(y0, y1, v)
		player.camera.rotation.x = lerpf(p0, p1, v)
	var tw := create_tween()
	tw.tween_method(step, 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _turn_to(who: Node3D, secs := 0.45) -> void:
	if who:
		await _turn(who.global_position + Vector3(0, 1.25 * who.scale.y if who is Person and (who as Person).child else 1.5, 0), secs)


## Canlı çekimde bir kare: kısa bir bekleyişten sonra (hareket otursun), istenirse kamera birine döner. Oyunda hiçbir şey yapmaz.
func _snap(name: String, settle := 0.35, look: Node3D = null, look_y := -1.0, fov := 0.0) -> void:
	if not _shot.is_valid():
		return
	await get_tree().create_timer(settle, false).timeout
	if look and is_instance_valid(look):
		if look_y >= 0.0:
			player.face(look.global_position + Vector3(0, look_y, 0))
		else:
			_look(look)
	# Yalnız çekimde (shots17): küçük eşyanın karesi dar açıyla (küp 4 m'de 25 piksel kalıyordu); oyunda kamera değişmez
	var cam := get_viewport().get_camera_3d()
	var fov0 := cam.fov if cam else 0.0
	if fov > 0.0 and cam:
		cam.fov = fov
	# Çekim süresince oyun zamanı durur: kare 4 kare sonra alınıyor, yazılımla çizimde (kap, xvfb) o 4 kare 0,4–0,8 sn
	# oyun zamanı ediyor; kısa hareketler (değnek savurma, el sallama) karede çoktan bitmiş oluyordu (0.99.140)
	var ts := Engine.time_scale
	Engine.time_scale = 0.0
	await _shot.call("c17L_" + GameState.autotest_variant + "_" + name + ".png")
	Engine.time_scale = ts
	if fov > 0.0 and cam and is_instance_valid(cam):
		cam.fov = fov0


# ================================================================ 0 kalibrasyon

func _calibration() -> void:
	await hud.say("SPK_NIHAT", "D17E_N_CAL_1")
	await hud.say("SPK_TOLGA", "D17E_T_CAL_1")
	await bureau.lift_board(player, hud, nihat, "D17E_N_LIFT_1")
	await bureau.lift_spin("1453", 1.2, nihat)
	if GameState.has_item("chickpeas"):
		player.show_prop("chickpeas", 1.2)
		await hud.say("SPK_TOLGA", "D17E_T_LEB")
		# Leblebi kadranın dişlisine kaçar: tık, kıvılcım, çark sarsılır
		Audio.sfx("timer_tick", -2.0, 1.7)
		Vfx.sparks(bureau, Bureau.PANEL_POS + Vector3(0.05, 0.0, -0.05), 0.4)
		var wt := bureau.panel_wheel.create_tween()
		wt.tween_property(bureau.panel_wheel, "rotation:x", bureau.panel_wheel.rotation.x + 1.4, 0.15)
		wt.tween_property(bureau.panel_wheel, "rotation:x", bureau.panel_wheel.rotation.x + 1.1, 0.1)
		nihat.emote("surprise")
		await hud.say("SPK_NIHAT", "D17E_N_LEB")
	else:
		for k in 2:
			Audio.sfx("radio_beep", -4.0, 1.5)
			await _wait(0.3)
		# Telefon çantada yoksa çalan, Hikmet'in telsizi (Telsiz-Kumanda cepten çıkar)
		if GameState.has_item("phone"):
			player.show_prop("phone", 2.2)
			await hud.say("SPK_TOLGA", "D17E_T_PHONE")
		else:
			player.radio_listen(2.6)
			await hud.say("SPK_TOLGA", "D17E_T_RADIO")
		nihat.emote("facepalm")
		await hud.say("SPK_NIHAT", "D17E_N_PHONE")
	# Kadran kayar: 1453 → 1444 (Nihat kolu tutmaya çalışır)
	nihat.reach_to(bureau.to_global(Bureau.PANEL_POS), 0.9)
	await _snap("01_cal", 0.2, nihat)
	for y in ["1452", "1450", "1449", "1447", "1446", "1444"]:
		bureau.set_dial(y)
		bureau.panel_wheel.rotation.x -= 0.6
		Audio.sfx("timer_tick", -6.0, 0.7)
		await _wait(0.16)
	hud.bark("SPK_NIHAT", "D17E_N_NO", 3.0)
	await bureau.lift_close(player)
	await bureau.lift_go(hud, "1453", "1444", true, tr("D17E_CAP_GLITCH"), 3.0)


# ================================================================ 1 havuz

func _enter_palace() -> void:
	_bat_hazirla()
	palace = EdirnePalace.new()
	palace.position = ORIGIN
	host.add_child(palace)
	# 0.99.140: köşklerin içi çatı altı: oradaki karakterlere doğrudan güneş vurmaz (avuçlar beyaza patlıyordu)
	var gd := preload("res://scripts/npc/g_deri.gd")
	gd.cati_ekle(palace, AABB(palace.to_global(EdirnePalace.DERS + Vector3(-EdirnePalace.DERS_SIZE.x * 0.5, 0.0,
		-EdirnePalace.DERS_SIZE.y * 0.5)), Vector3(EdirnePalace.DERS_SIZE.x, 3.4, EdirnePalace.DERS_SIZE.y)), palace.sun)
	gd.cati_ekle(palace, AABB(palace.to_global(EdirnePalace.LIB + Vector3(-EdirnePalace.LIB_SIZE.x * 0.5, 0.0,
		-EdirnePalace.LIB_SIZE.y * 0.5)), Vector3(EdirnePalace.LIB_SIZE.x, EdirnePalace.LIB_H, EdirnePalace.LIB_SIZE.y)), palace.sun)
	# Tek WorldEnvironment kalsın: Büro'nun ortamı 1444 yazıyla değişir (Büro gizlenir, sahnede kalır)
	_bureau_env = bureau.env_node.environment
	bureau.env_node.environment = EdirnePalace.make_env()
	bureau.visible = false
	Audio.voice_space("outdoor")
	Audio.ambience("amb_city_day")
	Audio.music("tender")
	mehmed = _person({"face": "fatih", "child": true, "coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "turban",
		"robe": Color("c8323a"), "hair": Color("2a1e14"), "skin": Color("e0b08a")}, "SPK_SEHZADE",
		EdirnePalace.READ_SPOT, EdirnePalace.POOL)
	mehmed.set_meta("okuma_kitabi", "kirmizi")      # 0.99.139: İskendernâme kırmızı meşin (açık kitap modeli)
	mehmed.set_activity("read_ground")    # çınarın altında bağdaş kurmuş, kucağında İskendernâme
	gurani = _person({"face": {"nose": "long", "nose_s": 1.1, "eye_s": 0.85, "lid": 0.35, "brow": 1.5, "brow_tilt": 10.0,
		"wrinkles": true, "beard": "full", "mustache": "walrus", "head": Vector3(1.0, 1.1, 1.0)}, "coat": Color("2e2a36"),
		"pants": Color("23202a"), "hat": "turban", "robe": Color("3a3442"), "beard": true, "mustache": true,
		"hair": Color("4a4038"), "skin": Color("c8946a")}, "SPK_GURANI", EdirnePalace.HOCA_SPOT,
		EdirnePalace.HOCA_SPOT + Vector3(0, 0, -3))
	_minderde_otur(gurani)
	# Vlad taburesinde, kütüğün başında: elinde çakı ve sopa, talaş düşer
	vlad = _person({"face": {"nose": "long", "nose_s": 1.2, "eye_s": 1.2, "eye_gap": 0.36, "brow": 1.6, "brow_tilt": 20.0,
		"head": Vector3(0.95, 1.12, 0.98), "blush": false}, "child": true, "coat": Color("5a1820"), "pants": Color("2a2026"),
		"hat": "kalpak", "hair": Color("1a1412"), "hair_style": "long", "skin": Color("e6c0a0")}, "SPK_VLAD",
		EdirnePalace.VLAD_SPOT, EdirnePalace.LOG)
	vlad.scale = Vector3.ONE * 1.12
	vlad.set_meta("no_unclip", true)      # taburede oturur
	# Sopayı kütüğün üstünde yontar (GDeri: eller kütük üstünün biraz üstünde; kütük üstü döşemeden 0,66)
	vlad.set_meta("yont_yuzey", palace.to_global(EdirnePalace.LOG + Vector3(0, 0.66, 0)).y)
	vlad.set_activity("whittle")
	# Radu nişan tahtasına ok atar (yaylı; okları tahtaya saplanır)
	radu = _person({"face": {"nose": "button", "eye_s": 1.3, "brow_tilt": -12.0, "blush": true, "mouth_w": 1.2},
		"child": true, "coat": Color("3a6a9a"), "pants": Color("2a3040"), "hat": "kalpak", "hair": Color("6a4a2a"), "hair_style": "curly",
		"skin": Color("f0caa8")}, "SPK_RADU", RADU_ARCH, EdirnePalace.BUTT)
	radu.scale = Vector3.ONE * 0.86   # yedi yaşında: ağabeyinden ve şehzadeden küçük
	radu.equip("bow")
	# Halil Paşa kapıda: divana çağırmaya yürüyerek gelir, sonra çekilir (kütüphanede ve kaçışta yeniden gelir)
	halil = _person({"face": "candarli", "coat": Color("3a4a3a"), "pants": Color("2a2a24"), "hat": "vizier", "beard": true,
		"mustache": true, "hair": Color("6a6a6a"), "robe": Color("3a4a3a"), "skin": Color("d9a07a")}, "SPK_HALIL",
		GATE_IN, EdirnePalace.POOL)
	# Kapının iki yanında nöbetçiler (kovalamacada Halil'in muhafızları olur)
	for s in [-1.0, 1.0]:
		var g := _person({"coat": Color("b3262d"), "pants": Color("3a2a20"), "hat": "bork", "mustache": true, "skin": Color("d8a888")},
			"", EdirnePalace.GATE + Vector3(s * 2.4, 0, 1.2), EdirnePalace.POOL)
		g.equip("spear")
		guards.append(g)
	_archery = true
	_radu_archery()


## Radu ok atar: yay kalkar, ok yay çizip nişan tahtasına saplanır (tahtada en çok altı ok kalır). _archery sönünce durur.
func _radu_archery() -> void:
	while _archery and is_instance_valid(radu):
		await _wait(0.6 if GameState.autotest else randf_range(2.2, 3.4))
		if not _archery or not is_instance_valid(radu) or palace == null:
			return
		radu.face_toward(_p(EdirnePalace.BUTT))
		# 0.99.140: yayı gerer (Rig "aim", surdaki okçu archer_loop kalıbı: yay kalkar, bir an nişan) sonra bırakır. Eskiden
		# yalnız işaret ediyordu: yay elde aşağı sarkık, ok kendiliğinden uçuyordu (17e 20_archery)
		radu.rig.activity = "aim"
		var yay := radu.find_child("Bow", true, false) as Node3D
		if yay:
			yay.create_tween().tween_property(yay, "rotation:x", 1.45, 0.25).set_trans(Tween.TRANS_SINE)
		await _wait(0.45 if GameState.autotest else 0.8)
		if not is_instance_valid(radu):
			return
		radu.rig.activity = ""
		if yay and is_instance_valid(yay):
			yay.create_tween().tween_property(yay, "rotation:x", 0.0, 0.3).set_delay(0.2)
		var arrow := Node3D.new()
		palace.add_child(arrow)
		Props.cyl(arrow, 0.008, 0.6, Vector3.ZERO, Color("c8a878"), Vector3(90, 0, 0), 5)
		Props.box(arrow, Vector3(0.002, 0.04, 0.08), Vector3(0, 0, -0.27), Color("f0ece4"))
		Props.cyl(arrow, 0.012, 0.05, Vector3(0, 0, 0.3), Color("6a6a70"), Vector3(90, 0, 0), 5, 0.0)
		# G38: gerçek ok (tüyler geride, temren önde: +Z)
		EsyaModel.alet(arrow, "esya_ok", 0.0, -90.0, AABB(Vector3(-0.03, -0.325, -0.03), Vector3(0.06, 0.65, 0.06)))
		var from := palace.to_local(radu.global_position) + Vector3(0, 1.05 * radu.scale.y, 0)
		var hit := EdirnePalace.BUTT + Vector3(randf_range(-0.3, 0.3), 1.0 + randf_range(-0.25, 0.25), 0.17)
		arrow.position = from
		arrow.look_at_from_position(_p(from), _p(hit), Vector3.UP)
		arrow.rotate_object_local(Vector3.UP, PI)
		Audio.sfx("whoosh_fly", -14.0, 1.8)
		var mid := (from + hit) * 0.5 + Vector3(0, 0.6, 0)
		var tw := arrow.create_tween()
		tw.tween_method(func(v: float):
			arrow.position = from.lerp(mid, v).lerp(mid.lerp(hit, v), v), 0.0, 1.0, 0.45)
		await tw.finished
		Audio.sfx("land_thud", -12.0, 1.6)
		_arrows.append(arrow)
		if _arrows.size() > 6:
			var old: Node3D = _arrows.pop_front()
			if is_instance_valid(old):
				old.queue_free()


func _arrive() -> void:
	GameState.kurulum_perdesi_ac(host.scene_file_path, "edirne", false)      # beyaz kararma altında: yalnız nabız
	_enter_palace()
	GameState.kurulum_perdesi_kapat()
	# Çarpışmalar bir sonraki fizik karesinde gelir: önce bekle, sonra havuzun üstüne
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.global_position = _p(Vector3(-1.9, 2.4, -1.0))
	player.face(_p(EdirnePalace.READ_SPOT) + Vector3(0, 0.8, 0))
	hud.cover_override = "ch17e"
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH17E_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH17E_SUB"), 20, Color(1, 1, 1, 0.75)]], 2.8)
	hud.clear_card()
	hud.cover_override = ""
	await hud.fade_to(0.0, 0.4, Color.WHITE)
	var t := 0.0
	while not player.is_on_floor() and t < 1.5:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Audio.sfx("splash", 0.0)
	Vfx.splash(palace, Vector3(-1.9, EdirnePalace.WATER_Y, -1.0), 1.6)
	player.shake(0.5)
	hud.wet(3.5)
	# Fes suda yüzer (takılıysa): biraz sürüklenir, Tolga kapar
	var fez: Node3D = null
	if GameState.flags.get("fez", true):
		fez = Node3D.new()
		palace.add_child(fez)
		fez.position = Vector3(-1.4, EdirnePalace.WATER_Y + 0.05, -0.4)
		fez.rotation_degrees = Vector3(0, 0, 160)
		# 0.99.140: suda yüzen fes Tolga'nın elindekiyle aynı model (yedek fes): düz kırmızı sekizgen silindir değil
		var fm := Items.build("spare_fez")
		fez.add_child(fm)
		fm.position = Vector3(0, -0.07, 0)
		var ft := fez.create_tween().set_loops(4)
		ft.tween_property(fez, "position:y", EdirnePalace.WATER_Y + 0.08, 0.5).set_trans(Tween.TRANS_SINE)
		ft.tween_property(fez, "position:y", EdirnePalace.WATER_Y + 0.03, 0.5).set_trans(Tween.TRANS_SINE)
		fez.create_tween().tween_property(fez, "position:x", -0.9, 3.0)
	await _snap("02_splash", 0.4, fez, 0.0)      # suya düşen fes kadrajın ortasında (düşüş anlaşılsın)
	# Şehzade sesi duyar: başını kaldırır, kitabını kapatır, kalkar ve havuza yürür
	mehmed.look_target = player
	await _beat(0.6)
	await hud.say("SPK_TOLGA", "D17E_T_SPLASH")
	# Kitabı kapatır, koltuğunun altına alır, kalkar
	Audio.sfx("paper_tear", -18.0, 0.6)
	mehmed.set_activity("")
	mehmed.tuck(_closed_book())
	await _beat(0.5)
	mehmed.look_target = null
	var meet := _walk_bg(mehmed, [Vector3(4.6, 0.0, 4.4), POOL_MEET], 1.1)
	_snap("03_mehmed_walk", 1.3, mehmed, 0.9)      # adım ortasında (0,5 sn'de yürüyüş henüz başlamamıştı, ayaklar bitişik)
	if fez:
		await hud.say("SPK_TOLGA", "D17E_T_FEZ")
		Audio.sfx("splash", -14.0, 1.6)
		fez.queue_free()
		player.show_prop("spare_fez", 1.0)
	# Tolga havuzdan çıkar: suda iki adım, kenara basar, çimene iner
	await _wade_out()
	await _until(meet)
	mehmed.face_toward(player.global_position)
	mehmed.look_target = player
	_look(mehmed)
	await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_01"], ["SPK_SEHZADE", "D17E_M_02"]])
	var who := await _choose(["UI_C17E_WHO_HIZIR", "UI_C17E_WHO_TIME", "UI_C17E_WHO_GREEK"], WHO, "who", mehmed)
	GameState.flags["edirne_who"] = who
	# Halil Paşa konuşma sürerken kapıdan çıkıp yürür (eskiden konuşma bitince 17 m'lik yolu donmuş oyuncu sessizce
	# izliyordu: "Çandarlı gelirken bekleme"); nöbetçiler önünden geçerken selam durur
	var halil_come := _walk_bg(halil, [Vector3(4.6, 0.0, -6.0), HALIL_POOL], 1.5)
	for g in guards:
		g.emote("bow")
	var dusun := func() -> void: mehmed.emote("think")
	var soz: Array = []
	match who:
		"hizir":
			soz = [["SPK_TOLGA", "D17E_T_HIZIR"], ["SPK_SEHZADE", "D17E_M_HIZIR", dusun]]
		"time":
			soz = [["SPK_TOLGA", "D17E_T_TIME"], ["SPK_SEHZADE", "D17E_M_TIME", dusun], ["SPK_TOLGA", "D17E_T_TIME_2"],
				["SPK_SEHZADE", "D17E_M_TIME_2", func() -> void: mehmed.emote("nod")]]
		_:
			soz = [["SPK_TOLGA", "D17E_T_GREEK"], ["SPK_SEHZADE", "D17E_M_GREEK"], ["SPK_TOLGA", "D17E_T_GREEK_2"],
				["SPK_SEHZADE", "D17E_M_GREEK_2", func() -> void: mehmed.emote("laugh")]]
	soz.append(["SPK_SEHZADE", "D17E_M_NAME"])
	await _serbest(mehmed, soz)
	_birak()
	# Kapıdan gelen Halil Paşa eğilir: tahtta çocuk, divanı yürüten vezir
	await _until(halil_come, 10.0)
	if not halil_come.done:
		_cancel_walk(halil)
		halil.position = HALIL_POOL
	halil.face_toward(mehmed.global_position)
	halil.look_target = mehmed
	halil.emote("bow")
	await _snap("04_halil_bow", 0.25, halil, 1.2)
	await _beat(0.5)
	await _serbest(mehmed, [["SPK_HALIL", "D17E_H_DIVAN"],
		["SPK_SEHZADE", "D17E_M_DIVAN", func() -> void: mehmed.look_target = halil],
		["SPK_HALIL", "D17E_H_DIVAN_2", func() -> void: halil.emote("bow")],
		["SPK_SEHZADE", "D17E_M_COME", func() -> void:
			_halil_suz()
			mehmed.look_target = player]], 6.5)
	mehmed.look_target = null
	await _beat(0.3)
	_snap("05_walk_ders", 0.7, mehmed, 0.8)
	_snap("05_walk_step", 1.0, mehmed, 0.8)
	await _go_together(mehmed, PATH_TO_DERS, EdirnePalace.TOLGA_DERS, "UI_OBJ17E_FOLLOW")


## Kapalı kitap (kırmızı meşin cilt, sırtı altın şeritli): koltuk altında taşınır.
## 0.99.139: şehzade defteri modeli (kırmızı meşin, altın bezek, kayışlı). Üç kutudan yapılmış eski kitabın sayfa kutusu
## kitabın ucunda ayrı bir beyaz kare gibi görünüyordu (17e yürüyüş karesi). Model yoksa eski kitap.
func _closed_book() -> Node3D:
	if EsyaModel.acik() and EsyaModel.var_mi("esya_sehzade_defteri"):
		# Modelde uzun kenar X, en Z, kalınlık Y: eşyanın en'i X'e, kalınlığı Y'ye, boyu Z'ye (eski kitapla aynı eksenler)
		var m := EsyaModel.kur("esya_sehzade_defteri", AABB(Vector3(-0.095, -0.03, -0.135), Vector3(0.19, 0.06, 0.27)),
			{"e": [Vector3(0, 0, 1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez"})
		m.name = "Iskendername"
		return m
	var b := Node3D.new()
	Props.box(b, Vector3(0.2, 0.05, 0.27), Vector3.ZERO, Color("8a1c24"))
	Props.box(b, Vector3(0.19, 0.04, 0.005), Vector3(0, 0, 0.136), Color("efe6cf"))
	Props.box(b, Vector3(0.01, 0.052, 0.27), Vector3(-0.1, 0, 0), Color("c49a45"))
	return b


## Basamakta bir çift ayakkabı (eşya modeli; modelde boy Z, en X, taban y=0): boyut (en, yükseklik, boy), konum sarayın
## yerelinde (taban), dönüş derece. Model yoksa null.
func _cift(ad: String, boy: Vector3, at: Vector3, yaw: float) -> Node3D:
	if not EsyaModel.acik() or not EsyaModel.var_mi(ad):
		return null
	var m := EsyaModel.kur(ad, AABB(Vector3(-boy.x * 0.5, 0.0, -boy.z * 0.5), boy), {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1)})
	palace.add_child(m)
	m.position = at
	m.rotation_degrees = Vector3(0, yaw, 0)
	return m


## Halil ayrılırken sırılsıklam yabancıyı baştan aşağı süzer; yarı yolda durup kapıdaki nöbetçilere onu gösterir, sonra
## çekilir. Kaçıştaki baskın bunun sonucudur (altı metre ötedeki yabancıya hiç tepki vermiyor, sonra "casus!" diye geliyordu)
func _halil_suz() -> void:
	halil.look_target = player
	await _wait(0.1 if GameState.autotest else 1.8)
	if palace == null or not is_instance_valid(halil):
		return
	halil.look_target = null
	await _walk(halil, [Vector3(4.6, 0.0, -6.0)], 1.5)
	if palace == null or not is_instance_valid(halil):
		return
	for g in guards:
		g.look_target = player
	halil.look_target = player
	await _wait(0.1 if GameState.autotest else 0.5)
	halil.emote("point")
	await _wait(0.1 if GameState.autotest else 1.6)
	if palace == null or not is_instance_valid(halil):
		return
	halil.look_target = null
	_hide_when(halil, _walk_bg(halil, [GATE_IN], 1.4))
	await _wait(0.1 if GameState.autotest else 4.0)
	for g in guards:
		if is_instance_valid(g):
			g.look_target = null


## Halil kapıya varınca görünmez olur (kütüphanede ve kaçışta yeniden gelir).
func _hide_when(who: Person, r: Run) -> void:
	await _until(r, 30.0)
	if is_instance_valid(who):
		who.visible = false


## Tolga havuzdan çıkar: suda yürür (dalgacıklar), kenarın taşına basar, çimene iner.
func _wade_out() -> void:
	var a := player.global_position
	var rim := _p(Vector3(TOLGA_OUT.x, EdirnePalace.RIM_H + 0.05, 2.17))
	var out := _p(TOLGA_OUT + Vector3(0, 0.05, 0))
	if GameState.autotest:
		player.global_position = out
		return
	var tw := create_tween()
	tw.tween_property(player, "global_position", Vector3(rim.x, a.y, _p(Vector3(0, 0, 1.6)).z), 1.3).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(Audio.sfx.bind("splash", -12.0, 1.4))
	tw.tween_property(player, "global_position", rim, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(Audio.sfx.bind("footstep_stone_2", -6.0, 1.0))
	tw.tween_property(player, "global_position", out, 0.4).set_trans(Tween.TRANS_SINE)
	await tw.finished
	Vfx.splash(palace, Vector3(TOLGA_OUT.x, EdirnePalace.WATER_Y, 1.8), 0.5)
	hud.wet(2.5)


# ================================================================ 2 ders

func _lesson() -> void:
	# Pabuçlar basamakta kalır: şehzadenin kırmızı pabuçları ve Tolga'nın ıslak ayakkabıları (çıkarken giyilir)
	_shoes.clear()
	# 0.99.139: çift modeller (şehzadenin kırmızı meşin pabuçları, Tolga'nın ıslak ayakkabıları); liste sırası aynı (çift
	# sıra şehzadenin, tek sıra Tolga'nın). Kutu pabuçlar "düz kırmızı kutu, altında kara kutular" görünüyordu (17e)
	var pab := _cift("esya_kirmizi_pabuc", Vector3(0.15, 0.06, 0.22), Vector3(0.4, 0.15, 11.15), 188.0)
	var ayk := _cift("esya_tolga_islak_ayakkabi", Vector3(0.24, 0.1, 0.29), Vector3(-0.9, 0.15, 11.12), 168.0)
	if pab and ayk:
		_shoes.append(pab)
		_shoes.append(ayk)
	else:
		for n in [pab, ayk]:
			if n:
				n.queue_free()
		for sx in [-0.09, 0.09]:
			_shoes.append(Props.box(palace, Vector3(0.09, 0.05, 0.2), Vector3(0.4 + sx, 0.175, 11.15), Color("a8262f"), Vector3(0, 8, 0)))
			_shoes.append(Props.box(palace, Vector3(0.11, 0.07, 0.27), Vector3(-0.9 + sx * 1.2, 0.185, 11.12), Color("2a2622"), Vector3(0, -12, 0)))
	mehmed.set_activity("")
	mehmed.face_toward(gurani.global_position)
	gurani.look_target = player
	await _settle_player(EdirnePalace.TOLGA_DERS, gurani)
	await _serbest(gurani, [["SPK_GURANI", "D17E_G_SHOES"], ["SPK_TOLGA", "D17E_T_SHOES"]], 6.5)
	# Gürânî kalkar, duvardaki değneği alır, postuna döner; şehzade bu arada değneğin hikâyesini anlatır
	_rod_done = false
	_fetch_rod()
	mehmed.face_toward(player.global_position)
	mehmed.look_target = player
	await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_ROD"], ["SPK_TOLGA", "D17E_T_ROD"], ["SPK_SEHZADE", "D17E_M_ROD_2"]], 5.0)
	_cn()
	_birak()
	var t := 0.0
	while not _rod_done and t < 12.0:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()
	mehmed.look_target = null
	mehmed.face_toward(gurani.global_position)
	gurani.look_target = mehmed
	await _serbest(gurani, [["SPK_GURANI", "D17E_G_01"]], 7.0)
	# İkisi de minderine oturur: şehzade kitabını rahlesine bırakıp bağdaş kurar; Tolga minderine kendisi gelir, göz hizası iner
	mehmed.untuck_free()
	_minderde_otur(mehmed, 0.06)
	await _gel(EdirnePalace.TOLGA_DERS, "UI_OBJ17E_MINDER", null, 0.9)
	player.sit_view(true)
	await _beat(0.5)
	_turn_to(gurani)
	await _snap("06_seated", 0.8, gurani, 1.0)
	gurani.emote("stamp")
	Audio.sfx("chop", -8.0, 1.5)       # değnek rahleye vurur
	mehmed.set_activity("write")         # defter dizinde, kalem elinde: ders başlar
	await _snap("08_write", 0.6, mehmed, 0.6)
	await hud.say("SPK_GURANI", "D17E_G_02")
	mehmed.emote("think")
	await hud.say("SPK_SEHZADE", "D17E_M_03")
	await hud.say("SPK_GURANI", "D17E_G_03")
	gurani.look_target = player
	await hud.say("SPK_GURANI", "D17E_G_04")
	var ans := await _choose(["UI_C17E_ANS_ROUND", "UI_C17E_ANS_FLAT", "UI_C17E_ANS_DUNNO"], ["round", "flat", "dunno"], "answer", gurani)
	GameState.flags["edirne_answer"] = ans
	match ans:
		"round":
			await hud.say("SPK_TOLGA", "D17E_T_ROUND")
			await hud.say("SPK_GURANI", "D17E_G_ROUND")
			mehmed.look_target = gurani
			await hud.say("SPK_SEHZADE", "D17E_M_ROUND")
			await hud.say("SPK_GURANI", "D17E_G_ROUND_2")
		"flat":
			await hud.say("SPK_TOLGA", "D17E_T_FLAT")
			mehmed.look_target = player
			mehmed.emote("laugh")
			await hud.say("SPK_SEHZADE", "D17E_M_FLAT")
			# Gürânî postundan kalkar, rahlelerin arasından Tolga'nın başına gelir
			gurani.set_activity("")
			var come := _walk_bg(gurani, GURANI_TO_TOLGA, 1.0)
			await hud.say("SPK_GURANI", "D17E_G_FLAT")
			await hud.say("SPK_TOLGA", "D17E_T_FLAT_2")
			await _until(come, 8.0)
			gurani.face_toward(player.global_position)
			gurani.look_target = player
			if await _rod_qte():
				await hud.say("SPK_GURANI", "D17E_G_DODGE")
			else:
				await hud.say("SPK_TOLGA", "D17E_T_HIT")
			var back := _walk_bg(gurani, GURANI_BACK, 1.0)
			await _until(back, 8.0)
			gurani.face_toward(_p(EdirnePalace.HOCA_SPOT + Vector3(0, 0, -3)))
			_minderde_otur(gurani)
		_:
			await hud.say("SPK_TOLGA", "D17E_T_DUNNO")
			await hud.say("SPK_GURANI", "D17E_G_DUNNO")
			mehmed.emote("nod")
			await hud.say("SPK_SEHZADE", "D17E_M_DUNNO")
	await hud.say("SPK_GURANI", "D17E_G_END")
	gurani.look_target = null
	mehmed.look_target = null
	_minderden_kalk(mehmed)
	player.sit_view(false)
	await _beat(0.4)
	await _snap("10_ders_down", 0.5, mehmed, 0.9)
	# Çıkarken basamakta pabuçlar giyilir (eskiden basamakta kalıyordu): şehzade eğilip giyer, Tolga da kendininkini
	await _walk(mehmed, PATH_TO_LIB.slice(0, 2), 1.0)
	await _settle_player(Vector3(-0.9, FLOOR_STEP, 11.4), null)
	player.face(_p(Vector3(-0.25, FLOOR_STEP, 10.9)))      # basamağa, iki çift pabuca bakar (pabuçlar kadrajın ortasında)
	mehmed.emote("lean")
	player.sit_view(false, -0.3)
	await _snap("10_shoes", 0.35)
	await _wait(0.2 if GameState.autotest else 0.5)
	# Pabuçlar ayağa: şehzadeninki onun ayaklarına, Tolga'nınki kendi ayaklarına (görüşün altına) kayar
	player.hand_gesture("reach")
	var tw := create_tween().set_parallel()
	for i in _shoes.size():
		var sh := _shoes[i]
		if not is_instance_valid(sh):
			continue
		var side := (-0.1 if i < 2 else 0.1) if _shoes.size() > 2 else 0.0
		var feet := mehmed.global_position + Vector3(side, 0.03, 0) if i % 2 == 0 else player.global_position + Vector3(side, 0.04, 0.1)
		tw.tween_property(sh, "global_position", feet, 0.45).set_trans(Tween.TRANS_SINE)
	await tw.finished
	for sh in _shoes:
		if is_instance_valid(sh):
			sh.queue_free()
	_shoes.clear()
	# 0.99.140: şehzadenin ayaklarında kırmızı pabuç (sarı mestin üstüne): pabuç ayağa kayıp kayboluyordu, ayak sarı kalıyordu
	var gd_m = mehmed.get_node_or_null("GDeri")
	if gd_m and gd_m.has_method("pabuc_giy"):
		gd_m.pabuc_giy(Color("a8262f"))
	Audio.sfx("cloth", -12.0)
	await _snap("10_shoes_on", 0.2, mehmed, 0.9)
	player.sit_view(false)
	await _go_together(mehmed, PATH_TO_LIB.slice(2), EdirnePalace.TOLGA_LIB, "UI_OBJ17E_FOLLOW")


## Oyuncu yerine (minder, rafın önü) yerleşir ve birine döner: yumuşak kayış, sonra dönüş.
func _settle_player(local: Vector3, look: Node3D) -> void:
	var to := _p(local) + Vector3(0, 0.05, 0)
	if GameState.autotest:
		player.global_position = to
		if look:
			_look(look)
		return
	var tw := create_tween()
	tw.tween_property(player, "global_position", to, 0.5).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if look:
		await _turn_to(look)


## Gürânî kalkar, duvardaki değneğe yürür, uzanıp alır (duvardaki kaybolur, eline geçer), minderine döner, oturur.
func _fetch_rod() -> void:
	gurani.look_target = null
	gurani.set_activity("")
	await _beat(0.4)
	# 0.99.140: hoca duvara dönük, değnek sağ omzunun üstünde (değneğin 0,4 m solunda, duvardan 0,38 m önde): eli değneğe
	# yandan uzanır, arkadan (Tolga'nın yerinden) kol ve el görünür. Önceki duruşta değnek tam önündeydi; uzanan el sarığın
	# arkasında kalıyor, değnek başına saplı gibi görünüyordu (c21 07_rod_reach). Değnek nerede asılıysa orası.
	var rl := palace.to_local(palace.rod.global_position)
	var oda := Vector3(0, 0, signf(EdirnePalace.DERS.z - rl.z))       # duvardan odaya
	var bak := -oda                                                   # duvara dönük
	var sag := bak.cross(Vector3.UP)
	var dur := Vector3(rl.x, ROD_STAND.y, rl.z) - sag * 0.4 + oda * 0.38
	await _walk(gurani, [dur], 0.9)
	gurani.face_toward(_p(dur + bak))
	gurani.reach_to(palace.rod.global_position, 0.9)
	# Kare uzanma tamamlanınca (önce hocanın değneğe dönüşü sürer; sabit 0,75 sn'de el yolun ortasındaydı)
	var tu := 0.0
	while float(gurani.get("_uzan_w")) < 0.97 and tu < 2.5:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		tu += get_process_delta_time()
	var gdu = gurani.get_node_or_null("GDeri")
	if gdu and gdu.has_method("el_konumu"):
		print("UZANMA degnek el_mesafe=%.3f w=%.2f" % [(gdu.el_konumu("r") as Vector3).distance_to(palace.rod.global_position), float(gurani.get("_uzan_w"))])
	await _snap("07_rod_reach", 0.05, gurani, 1.5)
	await _wait(0.2 if GameState.autotest else 0.35)
	palace.rod.visible = false
	gurani.equip("rod")
	Audio.sfx("cloth", -10.0, 1.2)
	await _walk(gurani, [EdirnePalace.HOCA_SPOT], 0.9)
	gurani.face_toward(_p(EdirnePalace.HOCA_SPOT + Vector3(0, 0, -3)))
	_minderde_otur(gurani)
	_rod_done = true


## Değnek iner: Ctrl (ya da boşluk) ile eğil. Gürânî Tolga'nın başında; değnek havaya kalkar ve iner.
## Döner: eğildi mi.
func _rod_qte() -> bool:
	hud.set_qte(tr("UI_QTE17E_ROD"))
	var ok := false
	var swung := false
	if GameState.autotest:
		gurani.emote("swing")
		# Kare kol başın üstündeyken (0,28–0,46 sn tepede bekler): sabit beklemede kare ya kalkıştan önce ya inişten sonraydı
		var tq := 0.0
		while _shot.is_valid() and gurani.rig.arm_r.rotation.x > -2.3 and tq < 0.8:
			await get_tree().process_frame
			while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
				await get_tree().process_frame
			tq += get_process_delta_time()
		await _snap("09_swing", 0.0, gurani, 1.3)
		await _wait(0.2)
		ok = GameState.autotest_variant == "edirne_policy"
	else:
		var t := 0.0
		while t < 1.1:
			await get_tree().process_frame
			while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
				await get_tree().process_frame
			t += get_process_delta_time()
			if not swung and t > 0.3:
				swung = true
				gurani.emote("swing")      # değnek ~0,9 sn'de iner
			hud.set_red_progress(t / 1.1, tr("UI_BAR17E_ROD"))
			if not ok and (Input.is_action_just_pressed("dive") or Input.is_action_just_pressed("jump")):
				ok = true
				player.duck(0.45, 0.7)
	hud.set_red_progress(0.0)
	hud.set_qte("")
	if ok:
		Audio.sfx("whoosh_fly", -6.0, 1.3)     # değnek başın üstünden geçer
	else:
		Audio.sfx("chop", -4.0, 1.4)
		player.shake(0.6)
		# Sersemleyen oyuncunun kendisi: yıldızlar gözünün önünde döner (ayağından 1,2 m yukarısı görüşün altında kalıyordu)
		var goz := get_viewport().get_camera_3d()
		if goz:
			Vfx.stars(palace, palace.to_local(goz.global_position - goz.global_basis.z * 1.5 + Vector3(0, 0.25, 0)))
	mehmed.emote("laugh")
	await _beat(0.6)
	return ok


# ================================================================ 3 İskender ve Kayser

func _library() -> void:
	# Şehzade güney rafını gösterir; İskendernâme'yi raftan oyuncu alır, masaya getirip verir
	await _settle_player(EdirnePalace.TOLGA_LIB, mehmed)
	mehmed.look_target = null
	mehmed.face_toward(palace.shelf_book.global_position)
	mehmed.emote("point")
	_turn(palace.shelf_book.global_position, 0.6)
	await _wait(0.2 if GameState.autotest else 0.7)
	await _is_yap("kitap", palace.shelf_book.position, Vector3(0.5, 0.4, 0.5), "UI_OBJ17E_KITAP", "UI_PROMPT17E_KITAP", SHELF_STAND)
	player.reach_grab(palace.shelf_book.global_position)
	await _snap("11_shelf", 0.02, palace.shelf_book, 0.0)
	await _wait(0.3)
	palace.shelf_book.visible = false
	player.release_grab()
	Audio.sfx("paper_tear", -16.0, 0.7)
	var kapali := _closed_book()
	player.hold_model(kapali)
	kapali.position = Vector3(0.13, -0.2, -0.46)
	kapali.rotation_degrees = Vector3(52, 0, 82)      # cildi oyuncuya dönük, elde
	mehmed.look_target = player
	await _is_yap("ver", EdirnePalace.MEHMED_LIB + Vector3(0, 0.75, 0), Vector3(1.0, 1.5, 1.0), "UI_OBJ17E_VER", "UI_PROMPT17E_VER", EdirnePalace.TOLGA_LIB)
	await Handover.pass_to(palace, player, mehmed, _closed_book())
	mehmed.release_item()
	# Masada açar: sayfalar açılır
	var book := Items.open_book("kirmizi")
	mehmed.hold_item(book, true)
	mehmed.face_toward(player.global_position)
	mehmed.look_target = player
	_turn_to(mehmed)
	Items.flip_pages(book, 3)
	await _snap("12_read", 0.3, mehmed, 0.8)
	await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_ISK"], ["SPK_TOLGA", "D17E_T_ISK"], ["SPK_SEHZADE", "D17E_M_ISK_2"]])
	# Usturlap: şehzade pencerenin yanındaki askıyı gösterir, halkalarını oyuncu çevirir (Uluğ Bey'in göğü; ileride Ali Kuşçu)
	mehmed.release_item()
	book.queue_free()
	mehmed.look_target = null
	_birak()
	await _walk(mehmed, [EdirnePalace.ASTRO_SPOT], 0.9)
	mehmed.face_toward(palace.astro.global_position)
	mehmed.reach_to(palace.astro.global_position, 1.2)
	await _is_yap("usturlap", palace.to_local(palace.astro.global_position), Vector3(0.8, 0.9, 0.8), "UI_OBJ17E_USTURLAP", "UI_PROMPT17E_CEVIR", ASTRO_TOLGA)
	player.reach_grab(palace.astro.global_position)
	_spin_astro()
	_turn(palace.astro.global_position)
	await _snap("13_astro", 0.5)
	await _wait(0.1 if GameState.autotest else 0.7)
	player.release_grab()
	await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_STARS"], ["SPK_TOLGA", "D17E_T_STARS"],
		["SPK_SEHZADE", "D17E_M_STARS_2", func() -> void: mehmed.look_target = player]])
	_birak()
	await hud.think("SPK_TOLGA", "D17E_T_STARS_2")
	mehmed.look_target = null
	await _walk(mehmed, [EdirnePalace.MEHMED_LIB], 0.9)
	mehmed.look_target = player
	await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_KAYSER"]])
	var cae := await _choose(["UI_C17E_CAE_VENI", "UI_C17E_CAE_SALAD", "UI_C17E_CAE_BRUTUS"], ["veni", "salad", "brutus"], "caesar", mehmed)
	GameState.flags["edirne_caesar"] = cae
	match cae:
		"veni":
			await _serbest(mehmed, [["SPK_TOLGA", "D17E_T_VENI"], ["SPK_SEHZADE", "D17E_M_VENI", func() -> void: mehmed.emote("think")]])
		"salad":
			await _serbest(mehmed, [["SPK_TOLGA", "D17E_T_SALAD"], ["SPK_SEHZADE", "D17E_M_SALAD", func() -> void: mehmed.emote("shrug")]])
			_cn()
			hud.bark("SPK_NIHAT", "D17E_N_SALAD", 2.5)
			await _wait(0.8)
		_:
			await _serbest(mehmed, [["SPK_TOLGA", "D17E_T_BRUTUS"]])
			_birak()
			# O an Halil Paşa yürüyerek köşkün önüne gelir; şehzade ona uzun uzun bakar
			halil.visible = true
			halil.position = Vector3(8.5, 0.0, 1.0)
			await _walk(halil, [Vector3(11.4, 0.0, 0.2)], 1.5)
			halil.face_toward(mehmed.global_position)
			halil.emote("bow")
			await _snap("19_brutus", 0.25, halil, 1.3)
			await _serbest(mehmed, [["SPK_HALIL", "D17E_H_LIB"]])
			mehmed.look_target = halil
			_turn_to(halil, 0.6)
			await _beat(1.0)
			await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_BRUTUS"], ["SPK_HALIL", "D17E_H_BRUTUS"], ["SPK_SEHZADE", "D17E_M_BRUTUS_2"]])
			mehmed.look_target = player
			var gone := _walk_bg(halil, [Vector3(8.5, 0.0, 1.0), Vector3(4.6, 0.0, -6.0), GATE_IN], 1.3)
			_hide_when(halil, gone)
			_birak()
			await hud.think("SPK_TOLGA", "D17E_T_BRUTUS_2")
	player.frozen = true
	# Defter: şehzade masadaki defterini alıp Tolga'ya uzatır (tuğra denemeleri, surlu şehir, zincir)
	await mehmed.reach_to(palace.notebook.global_position, 0.2)
	palace.notebook.visible = false
	mehmed.emote("offer")
	player.show_prop("sehzade_notebook", 4.2)
	await _snap("14_notebook", 0.45)
	await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_NOTE"]])
	palace.notebook.visible = true
	# Bahçeye çıkarken anlatır: şiiri yolda, "bu şehri sen alacaksın" ağaçların altında, sonrası havuzun yanından yürürken (bütün
	# konuşma kütüphanede dikilerek dinleniyordu; sözler ve sıraları aynı)
	await _yolda(mehmed, [PATH_TO_AVLU.slice(0, 6), [PATH_TO_AVLU[6]]], [["SPK_SEHZADE", "D17E_M_NOTE_2"]])
	var keys := ["UI_C17E_FUT_TELL"]
	var ids := ["told"]
	if GameState.has_item("book"):
		keys.append("UI_C17E_FUT_BOOK")
		ids.append("book")
	keys.append("UI_C17E_FUT_SILENT")
	ids.append("silent")
	var fut := await _choose(keys, ids, "future", mehmed)
	GameState.flags["edirne_future"] = fut
	match fut:
		"told":
			await _serbest(mehmed, [["SPK_TOLGA", "D17E_T_TELL"], ["SPK_SEHZADE", "D17E_M_TELL"], ["SPK_TOLGA", "D17E_T_TELL_2"]])
			await _yolda(mehmed, [[HAVUZ_GUNEY]], [["SPK_SEHZADE", "D17E_M_TELL_2"]], 1.0)
		"book":
			player.drop_prop()             # 0.99.139: şehzadenin defteri iner, sonra tarih kitabı (defter önde kalıyordu)
			await _yanina(mehmed, "SPK_SEHZADE")
			player.show_prop("book", 1.0)
			await hud.say("SPK_TOLGA", "D17E_T_BOOK")
			var b := Items.build("book")
			await Handover.pass_to(palace, player, mehmed, b, true)      # elden ele (kitap havada uçuyordu)
			await _snap("15_book", 0.2, mehmed, 0.9)
			await _beat(1.2)
			await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_BOOK"]])
			await _yanina(mehmed, "SPK_SEHZADE")
			mehmed.release_item()
			b.queue_free()
			mehmed.reach_to(player.global_position + Vector3(0, 1.1, 0), 0.4)
			player.show_prop("book", 0.8)
			GameState.note_use("book", "book_sehzade")
			hud.bark("SPK_NIHAT", "D17E_N_BOOK", 3.0)
			await _wait(1.0)
		_:
			_birak()
			await hud.think("SPK_TOLGA", "D17E_T_SILENT")
			await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_SILENT", func() -> void: mehmed.emote("nod")]])
	# Çantadakiler: Rubik küpü (şehzade elinde çevirir, köşelerden çözer) ve selfie çubuğu (flaş, sonra karikatür)
	if GameState.has_item("cube"):
		await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_CUBE"], ["SPK_TOLGA", "D17E_T_CUBE", func() -> void: player.show_prop("cube", 1.0)]])
		await _yanina(mehmed, "SPK_SEHZADE")
		var c := _cube(false)
		await Handover.pass_to(palace, player, mehmed, c)
		await _snap("16_cube", 4.4, mehmed, 0.9, 30.0)
		_birak()
		await _beat(1.6)
		mehmed.release_item()
		c.queue_free()
		var solved := _cube(true)
		mehmed.hold_item(solved)
		await _snap("17_cube_solved", 0.3, mehmed, 0.9, 30.0)
		Audio.sfx("ui_confirm", -10.0, 1.2)
		await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_CUBE_2"]])
		mehmed.release_item()
		solved.queue_free()
		await _serbest(mehmed, [["SPK_TOLGA", "D17E_T_CUBE_2"]])
		GameState.note_use("cube", "cube_sehzade")
		GameState.flags["cube_one_face"] = true      # Tolga cebinde yine çevirir, bir yüzü kalır (2026'daki küp öyle)
		GameState.flags["edirne_cube"] = true
	if GameState.has_item("selfie"):
		await _serbest(mehmed, [["SPK_TOLGA", "D17E_T_SELFIE"], ["SPK_SEHZADE", "D17E_M_SELFIE", func() -> void: player.show_prop("selfie_up", 2.2)]])
		mehmed.emote("cheer")
		await _beat(0.4)
		Audio.sfx("camera", -2.0)
		mehmed.shut_eyes(0.5)
		await hud.fade_to(0.85, 0.05, Color.WHITE)
		await hud.fade_to(0.0, 0.3, Color.WHITE)
		mehmed.emote("write")
		_birak()
		await _beat(1.2)
		await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_SELFIE_2"]])
		player.drop_prop()             # 0.99.139: selfie çubuğu iner, sonra defter (ikisi aynı anda ekrandaydı)
		player.show_prop("sehzade_notebook_tolga", 2.6)
		await _snap("18_selfie_note", 0.45)
		await _beat(1.0)
		GameState.note_use("selfie", "selfie_sehzade")
		GameState.flags["edirne_selfie"] = true
	await _serbest(mehmed, [["SPK_SEHZADE", "D17E_M_TO_AVLU"]])
	mehmed.look_target = null
	# Yolda anlatır: "arkadaşları" aslında rehine (eskiden "rehinelerimizi göstereyim" diyordu)
	get_tree().create_timer(0.3, false).timeout.connect(func():
		if is_instance_valid(hud) and hud.is_inside_tree():
			hud.bark("SPK_SEHZADE", "D17E_M_WAY_HOST", 8.0))
	await _go_together(mehmed, PATH_TO_AVLU.slice(7), EdirnePalace.TOLGA_AVLU, "UI_OBJ17E_FOLLOW")


## Usturlabın üç halkası ayrı hızlarla döner, yavaşlayıp durur.
func _spin_astro() -> void:
	# Ağı ve cetveli çevirir: yıldızlar levhanın kemerleri üstünde döner (Uluğ Bey'in göğü)
	for spec: Array in [["Rete", TAU * 1.25, 2.6], ["Rule", -TAU * 0.6, 2.0]]:
		var n := palace.astro.find_child(spec[0], true, false) as Node3D
		if n:
			var tw := n.create_tween()
			tw.tween_property(n, "rotation:x", n.rotation.x + float(spec[1]), float(spec[2])).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	Audio.sfx("wood_creak", -16.0, 2.4)


## Rubik küpü (7 cm): çantadaki küp o anki hâliyle ya da çözülmüş (her yüz tek renk).
func _cube(solved: bool) -> Node3D:
	var n := Node3D.new()
	var kp := EsyaModel.kup(EsyaModel.KUP_COZUK if solved else EsyaModel.kup_hali()) if EsyaModel.K38 else null
	if kp != null:
		kp.scale = Vector3.ONE * 0.38      # Tolga'nın gösterdiğiyle aynı model
		kp.position = Vector3(0, -0.047, 0)
		n.add_child(kp)
		return n
	var cols := [Color("c8323a"), Color("2f5fa8"), Color("3a8a4a"), Color("f2d040"), Color("f4f1ea"), Color("e8803a")]
	Props.box(n, Vector3(0.07, 0.07, 0.07), Vector3.ZERO, Color("1a1a1a"))
	var faces := [[Vector3(0, 0, 1), Vector3.ZERO], [Vector3(0, 0, -1), Vector3(0, 180, 0)], [Vector3(1, 0, 0), Vector3(0, 90, 0)],
		[Vector3(-1, 0, 0), Vector3(0, -90, 0)], [Vector3(0, 1, 0), Vector3(-90, 0, 0)], [Vector3(0, -1, 0), Vector3(90, 0, 0)]]
	for f in 6:
		var nrm: Vector3 = faces[f][0]
		var rot: Vector3 = faces[f][1]
		var face := Node3D.new()
		n.add_child(face)
		face.position = nrm * 0.0355
		face.rotation_degrees = rot
		for i in 9:
			var c: Color = cols[f] if solved else cols[(f * 7 + i * 5) % 6]
			Props.box(face, Vector3(0.02, 0.02, 0.002), Vector3(-0.023 + (i % 3) * 0.023, -0.023 + (i / 3) * 0.023, 0), c)
	return n


# ================================================================ 4 rehine prensler

func _hostages() -> void:
	# Radu oku bırakıp koşa koşa gelir; Vlad başını kaldırmadan yontmayı sürdürür
	mehmed.face_toward(vlad.global_position)
	await _settle_player(EdirnePalace.TOLGA_AVLU, vlad)
	if _shot.is_valid():
		player.face(_p(EdirnePalace.BUTT + Vector3(0, 1.0, 0)))
		# Kare Radu yayı gerince (ok döngüsünün nişan anı)
		var ta := 0.0
		while is_instance_valid(radu) and radu.rig.activity != "aim" and ta < 3.0:
			await get_tree().process_frame
			while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
				await get_tree().process_frame
			ta += get_process_delta_time()
		await _snap("20_archery", 0.3, radu, 1.0, 38.0)      # dar açı: Radu 9 m'de 150 piksel kalıyordu
		await _snap("21_vlad_whittle", 0.1, vlad, 0.55)
	_archery = false
	# Radu yayını çimene bırakıp koşar
	radu.unequip("Bow")
	var bow := Node3D.new()
	palace.add_child(bow)
	bow.position = RADU_ARCH + Vector3(0.3, 0.02, 0.2)
	bow.rotation_degrees = Vector3(0, 35, 90)
	Blades.bow_parts(bow)
	var run := _walk_bg(radu, [EdirnePalace.RADU_SPOT], 2.6)
	await _serbest(vlad, [["SPK_SEHZADE", "D17E_M_AVLU"]], 6.5)
	_birak()
	await _until(run, 6.0)
	radu.face_toward(player.global_position)
	radu.look_target = player
	radu.emote("wave")
	await _serbest(vlad, [["SPK_RADU", "D17E_R_01"],
		["SPK_SEHZADE", "D17E_M_DRACUL", func() -> void: mehmed.look_target = player],
		["SPK_TOLGA", "D17E_T_DRAC", func() -> void: player.shake(0.2)],
		["SPK_SEHZADE", "D17E_M_VAMP"],
		["SPK_VLAD", "D17E_V_01", func() -> void: vlad.look_target = player],      # Vlad ilk kez başını kaldırır
		["SPK_VLAD", "D17E_V_02"],
		["SPK_SEHZADE", "D17E_M_VLAD", func() -> void: mehmed.look_target = vlad],
		["SPK_VLAD", "D17E_V_03", func() -> void: vlad.look_target = null],        # yontmaya döner
		["SPK_RADU", "D17E_R_02", func() -> void: radu.emote("laugh")],
		["SPK_RADU", "D17E_R_03"],
		["SPK_VLAD", "D17E_V_04", func() -> void: vlad.look_target = radu]], 6.5)
	_vlad_brood()
	vlad.look_target = player
	mehmed.look_target = player
	_birak()
	await hud.think("SPK_TOLGA", "D17E_T_PANIC")
	player.frozen = true
	var v := await _choose(["UI_C17E_VLAD_KEBAB", "UI_C17E_VLAD_POLICY", "UI_C17E_VLAD_LEGEND", "UI_C17E_VLAD_NONE"],
		["kebab", "policy", "legend", "none"], "vlad", vlad)
	GameState.flags["edirne_vlad"] = v
	match v:
		"kebab":
			await _kebab()
		"policy":
			await _policy()
		"legend":
			await _legend()
		_:
			# Tolga bir adım geri çekilir; Vlad yontmayı sürdürür, sonra uzun uzun bakar
			if not GameState.autotest:
				var away := player.global_position - vlad.global_position
				away.y = 0.0
				var tw := create_tween()
				tw.tween_property(player, "global_position", player.global_position + away.normalized() * 0.7, 0.6).set_trans(Tween.TRANS_SINE)
				await tw.finished
			await _serbest(vlad, [["SPK_TOLGA", "D17E_T_NONE"]], 6.5)
			vlad.look_target = null
			vlad.set_activity("whittle")
			_birak()
			await _beat(1.4)
			await _serbest(vlad, [["SPK_VLAD", "D17E_V_NONE", func() -> void: vlad.look_target = player], ["SPK_TOLGA", "D17E_T_NONE_2"]], 6.5)
			_vlad_brood()
			await _snap("30_none", 0.4, vlad, 0.9)
			await _beat(1.2)


## Vlad çakıyla sopayı kucağına bırakır, kollarını kavuşturur (taburede oturur).
func _vlad_brood() -> void:
	vlad.set_activity("sit")
	vlad.emote("arms_cross")


## Vlad taburesinden kalkar, kütüğün yanına bir adım atar (taburenin içinde dikilmesin).
func _vlad_up() -> void:
	vlad.set_activity("")
	vlad.remove_meta("no_unclip")
	await _beat(0.3)
	await _walk(vlad, [VLAD_UP], 0.8)
	vlad.face_toward(player.global_position)


## Kebap: Radu matbaha koşar, Vlad yonttuğu sopaları uzatır, Radu siniyle et ve soğan getirir; Tolga şişleri
## mangalın ızgarasına dizer, ateş yanar; E basılı tutuldukça şişler döner, et kızarır (rengi çiğden kahveye), duman
## ve cızırtı artar. Sonra Vlad şişi alır, koklar, ısırır; Radu sevinir, şehzade tadar.
func _kebab() -> void:
	await _serbest(vlad, [["SPK_TOLGA", "D17E_T_KEB"], ["SPK_RADU", "D17E_R_KEB", func() -> void: radu.emote("cheer")]], 6.5)
	_birak()
	radu.look_target = null
	var fetch := _walk_bg(radu, RADU_TO_DOOR, 2.8)
	# Vlad kalkar, yonttuğu dört sopayı bir demet hâlinde uzatır
	await _vlad_up()
	vlad.look_target = player
	var bundle := Node3D.new()
	for k in 4:
		# Yelpaze gibi açılmış dört sivri sopa (uçları öne)
		var st := Node3D.new()
		bundle.add_child(st)
		# Dik demet, sivri uçlar aşağıda (Rig.hold_item gövdeye göre dik, 0.99.142)
		st.rotation_degrees = Vector3(0, 0, -9 + k * 6)
		st.position = Vector3(-0.02 + k * 0.014, 0, k * 0.006)
		Props.cyl(st, 0.011, 0.55, Vector3.ZERO, Color("c8a878"), Vector3.ZERO, 5)
		Props.cyl(st, 0.011, 0.07, Vector3(0, -0.31, 0), Color("e8d8b0"), Vector3(180, 0, 0), 5, 0.002)
		EsyaModel.k38_el(st, "kazik", Transform3D(Basis(Vector3.UP, k * 1.9), Vector3.ZERO))
	vlad.hold_item(bundle, false, false)
	await _snap("22_bundle", 0.3, vlad, 0.9)
	await _serbest(vlad, [["SPK_VLAD", "D17E_V_KEB_0"]], 6.5)
	await _yanina(vlad, "SPK_VLAD")
	await vlad.reach_to(player.global_position + Vector3(0, 1.1, 0), 0.3)
	vlad.release_item()
	bundle.queue_free()
	player.hand_gesture("reach")
	_birak()
	await _until(fetch, 8.0)
	radu.visible = false             # matbaha girdi
	await _beat(1.6)
	# Radu bakır siniyle döner
	radu.visible = true
	radu.carry("tray")
	await _walk(radu, [RADU_TRAY], 2.0)
	radu.face_toward(player.global_position)
	radu.look_target = player
	await _snap("23_tray", 0.25, radu, 0.8)
	await _serbest(radu, [["SPK_RADU", "D17E_R_KEB_BACK"]], 6.5)
	_birak()
	# Sini kütüğün üstüne konur; Radu mangalın öbür yanına çekilir, Tolga mangalın başına geçer
	if Person.YUK_ELLE:
		# W19M onarım 2 (plan adım 16): Radu siniyi elleriyle koyar (Person.put_carry): kütüğün güneyinde, sininin konacağı
		# yerin önünde durur. Eskiden sini RADU_TRAY'den 1,23 m uçuyordu
		radu.look_target = null
		await _walk(radu, [RADU_SINI], 1.2)
		await radu.put_carry(_p(EdirnePalace.LOG + Vector3(0.22, 0.68, 0.0)))
	else:
		var tray := radu.drop_carry()
		if tray:
			var tt := tray.create_tween()
			tt.tween_property(tray, "global_position", _p(EdirnePalace.LOG + Vector3(0.22, 0.68, 0.0)), 0.05 if GameState.autotest else 0.4)
			tt.parallel().tween_property(tray, "global_rotation", Vector3.ZERO, 0.05 if GameState.autotest else 0.4)
	# Kısa ve engelsiz bir çekiliş: Walker oyuncunun dibinde beklemesin diye doğrudan adımlarla
	var aside := _walk_bg(radu, [RADU_WATCH], 1.4, true)
	await _gel(COOK_SPOT, "UI_OBJ17E_MANGAL")
	await _turn(_p(EdirnePalace.BRAZIER + Vector3(0, 0.62, 0)))
	await _until(aside, 4.0)
	# (eskiden burada radu.face_toward(BRAZIER): look_target oyuncuyken anlık dönüp ~1 sn'de geri dönüyordu)
	palace.light_brazier(0.08)
	Audio.sfx("fire_crackle", -6.0)
	# Izgara: beş demir çubuk (doğu-batı); dört şiş (kuzu, soğan, kuzu, soğan, kuzu) çubukların üstüne, Tolga'ya enlemesine
	var grill := Node3D.new()
	palace.add_child(grill)
	grill.position = EdirnePalace.BRAZIER + Vector3(0, 0.64, 0)
	for k in 5:
		Props.cyl(grill, 0.006, 0.7, Vector3(0, 0, -0.24 + k * 0.12), Color("3a3634"), Vector3(0, 0, 90), 4)
	var meat := Props.mat(Color("b4363a")).duplicate() as StandardMaterial3D
	var onion := Props.mat(Color("f0e6d0")).duplicate() as StandardMaterial3D
	var skewers: Array[Node3D] = []
	var pisen: Array[ShaderMaterial] = []
	for k in 4:
		var sk := Node3D.new()
		grill.add_child(sk)
		sk.position = Vector3(-0.15 + k * 0.1, 0.035, 0)
		Props.cyl(sk, 0.007, 0.8, Vector3.ZERO, Color("c8a878"), Vector3(90, 0, 0), 5)
		for j in 5:
			var piece := Props.box(sk, Vector3(0.045, 0.045, 0.05), Vector3(0, 0, -0.2 + j * 0.1), Color("b4363a"), Vector3(0, 0, j * 17.0))
			piece.material_override = meat if j % 2 == 0 else onion
		var sm := EsyaModel.k38_el(sk, "et_sisi", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))      # G38
		if sm != null:
			_sis_malz(sm, pisen)
			# Şiş, Vlad'ın yonttuğu sopanın kendisi (halka saplı demir şişti)
			var cop := Node3D.new()
			sk.add_child(cop)
			var tahta := Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.4, 1.1, 0.4)), Vector3(0, 0, 0.05))
			if EsyaModel.k38_el(cop, "kazik", tahta) == null:
				Props.cyl(cop, 0.007, 0.8, Vector3.ZERO, Color("c8a878"), Vector3(90, 0, 0), 5)
		sk.visible = false
		skewers.append(sk)
	for sk in skewers:
		player.hand_gesture("reach")
		await _beat(0.2)
		sk.visible = true
		Audio.sfx("fire_crackle", -10.0, 1.8)
		await _beat(0.25)
	var smoke := Vfx.steam(palace, EdirnePalace.BRAZIER + Vector3(0, 0.75, 0))
	smoke.scale_amount_min = 0.3
	smoke.scale_amount_max = 0.7
	await _cook(skewers, meat, onion, smoke, pisen)
	# Vlad bir şiş alır: koklar, ısırır
	var mine := skewers[1]
	var held := mine.duplicate() as Node3D
	mine.visible = false
	held.rotation = Vector3.ZERO
	var vlad_home := vlad.global_position
	await _step_to(vlad, mine.global_position)          # mangalın başına gelip alır (şiş 2,7 m uçuyordu)
	await vlad.receive_item(held, mine.global_position, false, false)
	_step_to(vlad, vlad_home, false)
	_birak()
	vlad.emote("sniff")
	await _beat(1.0)
	vlad.emote("eat")
	Audio.sfx("chop", -18.0, 2.2)
	await _snap("25_vlad_eat", 0.3, vlad, 1.0)
	await _serbest(vlad, [["SPK_VLAD", "D17E_V_KEB"], ["SPK_RADU", "D17E_R_KEB_2", func() -> void: radu.emote("cheer")]], 6.5)
	_birak()
	# Şehzade de bir şiş alır, tadar
	var his := skewers[2].duplicate() as Node3D
	skewers[2].visible = false
	his.rotation = Vector3.ZERO
	var mehmed_home := mehmed.global_position
	await _step_to(mehmed, skewers[2].global_position)   # Şehzade de mangala gelir (4,3 m uçuyordu)
	await mehmed.receive_item(his, skewers[2].global_position, false, false)
	_step_to(mehmed, mehmed_home, false)
	mehmed.emote("eat")
	await _serbest(vlad, [["SPK_SEHZADE", "D17E_M_KEB"], ["SPK_VLAD", "D17E_V_KEB_2", func() -> void: vlad.look_target = player], ["SPK_TOLGA", "D17E_T_KEB_2"]], 6.5)
	smoke.emitting = false


## Hazır şiş modeli 1444'e uydurulur: halka sap ve demir çubuk çizilmez (yerine tahta sopa gelir), yeşil biber halkaları soğana
## döner (biber Amerika'dan geldi; konuşmada da et ve soğan geçiyor). renk: pişme çarpanı
const SIS_SH := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap;
uniform vec4 renk : source_color = vec4(1.0);
varying float boyu;
void vertex() {
	boyu = VERTEX.y;
}
void fragment() {
	if (boyu < -0.168 || boyu > 0.119) {
		discard;
	}
	vec3 c = texture(doku, UV).rgb;
	float yesil = smoothstep(0.98, 1.12, c.g / max(c.r, 0.001));
	float isik = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(0.80, 0.69, 0.50) * (0.62 + 2.6 * isik), yesil);
	ALBEDO = c * renk.rgb;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
}
"""


## Modelli şişlerin ortak malzemesi: pişerken birlikte kızarır (dokunun üstüne renk çarpanı)
func _sis_malz(kok: Node3D, liste: Array[ShaderMaterial]) -> void:
	var j := 0
	for mi: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if liste.size() <= j:
				var m := ShaderMaterial.new()
				m.shader = Shader.new()
				m.shader.code = SIS_SH
				var eski := mi.get_active_material(i) as BaseMaterial3D
				if eski:
					m.set_shader_parameter("doku", eski.albedo_texture)
				liste.append(m)
			mi.set_surface_override_material(i, liste[j])
			j += 1


## Yanık payı: etin o anki rengi beklenen pişme renginden koyuysa oranı (1 = beklenen)
static func meat_oran(simdi: Color, beklenen: Color) -> Color:
	var k := clampf(simdi.get_luminance() / maxf(beklenen.get_luminance(), 0.001), 0.5, 1.0)
	return Color(k, k, k)


## Şişleri çevir (E basılı): basılı tutuldukça şişler kendi ekseninde döner, et kızarır (çiğ kırmızıdan kahveye),
## duman koyulaşır, cızırdar; Tolga'nın eli her çevirişte uzanır. Bırakınca durur; uzun süre çevrilmezse bir yüz
## kararır, alev parlar ve Vlad uyarır. Otomatik testte kendiliğinden çevrilir.
func _cook(skewers: Array[Node3D], meat: StandardMaterial3D, onion: StandardMaterial3D, smoke: CPUParticles3D,
		pisen: Array[ShaderMaterial] = []) -> void:
	var raw := Color("b4363a")
	var done := Color("5e3418")
	onion.albedo_color = Color("f0e6d0")
	var seconds := 2.6
	hud.set_qte(tr("UI_QTE17E_TURN"))
	var h := 0.0
	var gest := 0.0
	var idle := 0.0
	var warned := false
	var snaps := [0.0, 0.5, 0.95]
	while h < seconds:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		var dt := get_process_delta_time()
		var turning := Input.is_action_pressed("interact") or GameState.autotest
		if turning:
			idle = 0.0
			h += dt * (6.0 if GameState.autotest else 1.0)
			for sk in skewers:
				if sk.visible:
					sk.rotation.z += dt * 4.5
			gest -= dt
			if gest <= 0.0:
				gest = 0.5
				player.hand_gesture("reach")
				Audio.sfx("fire_crackle", -12.0, randf_range(1.6, 2.0))     # cızırtı
		else:
			idle += dt
			if idle > 4.0 and not warned:
				# Çevrilmeyen yüz kararır, alev parlar
				warned = true
				meat.albedo_color = meat.albedo_color.darkened(0.35)
				Vfx.sparks(palace, EdirnePalace.BRAZIER + Vector3(0, 0.7, 0), 0.6)
				Audio.sfx("fire_crackle", -4.0, 0.8)
				hud.bark("SPK_VLAD", "D17E_V_BURN", 2.5)
		var p := clampf(h / seconds, 0.0, 1.0)
		if _shot.is_valid() and snaps.size() > 0 and p >= snaps[0]:
			await _snap("24_grill_%02d" % int(snaps.pop_front() * 100.0), 0.05)
		if not warned or turning:
			meat.albedo_color = meat.albedo_color.lerp(raw.lerp(done, p), clampf(dt * 6.0, 0.0, 1.0))
			onion.albedo_color = Color("f0e6d0").lerp(Color("c8904a"), p)
		for m in pisen:
			m.set_shader_parameter("renk", Color(1.0, 0.66, 0.62).lerp(Color(0.86, 0.78, 0.7), p) * meat_oran(meat.albedo_color, raw.lerp(done, p)))
		smoke.scale_amount_min = lerpf(0.3, 1.0, p)
		smoke.scale_amount_max = lerpf(0.7, 2.0, p)
		hud.set_red_progress(p, tr("UI_BAR17E_COOK"))
	meat.albedo_color = done
	onion.albedo_color = Color("c8904a")
	hud.set_red_progress(0.0)
	hud.set_qte("")
	Audio.sfx("ui_confirm", -12.0, 1.3)


## Poliçe: Tolga poliçeyi uzatır (Vlad'ın eline geçer, okur); "kazık" dendiğinde Vlad sivri sopasını kaldırıp ona bakar;
## sonra poliçeyi kütüğe koyup mühür yüzüğünü basar.
func _policy() -> void:
	await _serbest(vlad, [["SPK_TOLGA", "D17E_T_POL"]], 6.5)
	_birak()
	await _vlad_up()
	await _yanina(vlad, "SPK_VLAD")
	player.show_prop("policy", 1.4)
	await _beat(1.0)
	var paper := Node3D.new()
	Props.box(paper, Vector3(0.2, 0.004, 0.27), Vector3.ZERO, Color("f7f3ea"))
	Props.box(paper, Vector3(0.2, 0.0045, 0.035), Vector3(0, 0.001, -0.11), Color("2a4a8a"))
	EsyaModel.k38_el(paper, "police", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))
	await Handover.pass_to(palace, player, vlad, paper, true)
	await _snap("26_policy_read", 0.2, vlad, 1.0)
	await _serbest(vlad, [["SPK_VLAD", "D17E_V_POL"], ["SPK_TOLGA", "D17E_T_POL_2"]], 6.5)
	# Poliçe kütüğe; elde sivri sopa: ucuna uzun uzun bakar
	vlad.release_item()
	paper.queue_free()
	# Elden ele geçen poliçenin kendisi (beyaz levha ve mavi şeritti)
	var sheet := Node3D.new()
	palace.add_child(sheet)
	sheet.position = EdirnePalace.LOG + Vector3(0.12, 0.665, 0.0)
	sheet.rotation_degrees = Vector3(0, 20, 0)
	Props.box(sheet, Vector3(0.2, 0.004, 0.27), Vector3.ZERO, Color("f7f3ea"))
	Props.box(sheet, Vector3(0.2, 0.005, 0.035), Vector3(0, 0.001, -0.11), Color("2a4a8a"))
	EsyaModel.k38_el(sheet, "police", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO))
	var stake := Node3D.new()
	# Gösterilen eşya gövdeye göre dik (Rig.hold_item, 0.99.142): kazık dik, sivri ucu aşağıda (eskiden ön kolun açısıyla)
	Props.cyl(stake, 0.016, 0.62, Vector3.ZERO, Color("b89a6a"), Vector3.ZERO, 6)
	Props.cyl(stake, 0.016, 0.1, Vector3(0, -0.36, 0), Color("e8d8b0"), Vector3(180, 0, 0), 6, 0.002)
	EsyaModel.k38_el(stake, "kazik")
	stake.set_meta("kavra", "sopa")      # yumruk sapı sarar (açık avucun üstünde dik duruyordu)
	vlad.hold_item(stake, false, false)
	await _snap("27_stake", 0.3, vlad, 1.0)
	await _beat(0.6)
	await _serbest(vlad, [["SPK_VLAD", "D17E_V_POL_2"], ["SPK_TOLGA", "D17E_T_POL_3"]], 6.5)
	vlad.release_item()
	stake.queue_free()
	# Mühür yüzüğü: Vlad kütüğün başında durup yüzüğü basar, kırmızı mühür kalır. Yüzünü Tolga'dan ÇEVİRMEZ:
	# eskiden burada face_toward(sheet) anlık dönüyor, look_target (oyuncu) onu ~8 kare boyunca geri çeviriyordu
	# ("Vlad bir an arkasını dönüp geri dönüyor"). Bakış hedefi sabit kalır; dönüş yumuşak ve konuştuğu kişiye.
	vlad.look_target = player
	vlad.emote("stamp")
	await _wait(0.25)
	Audio.sfx("stamp", -4.0, 0.9)
	Props.ball(palace, 0.028, EdirnePalace.LOG + Vector3(0.14, 0.667, 0.05), Color("a8182a"), Vector3(1.0, 0.16, 0.9), 14)
	await _serbest(vlad, [["SPK_VLAD", "D17E_V_POL_3"], ["SPK_SEHZADE", "D17E_M_POL", func() -> void: mehmed.emote("facepalm")]], 6.5)


## Efsane: mangal yanar, Tolga ellerini ateşin önünde birleştirir; duvara kanat çırpan bir yarasa gölgesi düşer. Radu
## korkup ağabeyinin arkasına saklanır; Vlad gölgeye bakar, sonra not alır.
func _legend() -> void:
	await _serbest(vlad, [["SPK_TOLGA", "D17E_T_LEG"]], 6.5)
	palace.light_brazier()
	Audio.sfx("fire_crackle", -8.0)
	player.hand_gesture("show")
	var bat := _bat_shadow()
	# Gölge ile Vlad arası: ikisi de kadrajda (G32: gölge odaların duvarında, Vlad kütükte; yalnız gölgeye dönünce Vlad dışarıda)
	# Vlad kadrajın köşesinde belden kesiliyordu (Fable c28): bakış Vlad'a biraz daha yakın ve alçak
	_turn(bat.global_position.lerp(vlad.global_position + Vector3(0, 0.8, 0), 0.58), 0.6)
	radu.emote("surprise")
	await _snap("28_bat", 0.7)
	await _serbest(vlad, [["SPK_RADU", "D17E_R_LEG_0"]], 6.5)
	var hide := _walk_bg(radu, [EdirnePalace.VLAD_SPOT + Vector3(0.55, 0, 0.6)], 2.2)
	vlad.look_target = bat
	await _serbest(vlad, [["SPK_VLAD", "D17E_V_LEG"], ["SPK_TOLGA", "D17E_T_LEG_2", func() -> void: vlad.look_target = player]], 6.5)
	_birak()
	await _until(hide, 4.0)
	# Radu ağabeyinin arkasına çömelir (eskiden açık alanda dik duruyordu: "saklanmıyor")
	radu.face_toward(vlad.global_position)
	radu.set_activity("crouch")
	await _snap("29_radu_hide", 0.6, vlad, 0.8)
	radu.face_toward(player.global_position)
	radu.look_target = bat if is_instance_valid(bat) else player
	# Vlad not alır: çakısıyla kütüğe kazır (pelerin, yarasa, sarımsak); kütükte üç çentik kalır
	vlad.look_target = null
	vlad.set_activity("whittle")
	for k in 3:
		Audio.sfx("chop", -16.0, 1.9 + k * 0.1)
		Props.box(palace, Vector3(0.006, 0.05, 0.004), EdirnePalace.LOG + Vector3(-0.12 + k * 0.05, 0.5, 0.245), Color("3a2a1a"),
			Vector3(0, 0, -12 + k * 10))
		await _beat(0.35)
	await _serbest(vlad, [["SPK_VLAD", "D17E_V_LEG_2"]], 6.5)
	radu.look_target = vlad
	radu.set_activity("")         # saklandığı yerden kalkar, sevinçle sıçrar
	radu.emote("cheer")
	await _serbest(vlad, [["SPK_RADU", "D17E_R_LEG"]], 6.5)


## Rehine odalarının duvarına düşen yarasa gölgesi: mangalın ışığında kanat çırpar (Tolga'nın el gölgesi).
## Yarasa silueti (256×128, alfa): gövde, kulaklı baş, üç tırtıllı kanat kenarı; kenarlar 3×3 örneklemeyle yumuşak.
static var _bat_tex: ImageTexture
static var _bat_is := -1
static var _bat_kutu: Array[Image] = []


## HIZ: resim (32.768 nokta, noktada 9 örnek) saraya girilirken işçi iş parçacığında hazırlanır (blades.gd _sap_dokusu
## gibi); gölge oyununun başladığı karede üretiliyor, oyun takılıyordu.
static func _bat_hazirla() -> void:
	if _bat_tex or _bat_is >= 0:
		return
	_bat_is = WorkerThreadPool.add_task(func() -> void: _bat_kutu.append(_bat_resmi()), false, "yarasa")
	(Engine.get_main_loop() as SceneTree).root.tree_exiting.connect(func() -> void: _bat_bekle(), CONNECT_ONE_SHOT)      # iş sürerken çıkılırsa


static func _bat_bekle() -> void:
	if _bat_is >= 0:
		WorkerThreadPool.wait_for_task_completion(_bat_is)
		_bat_is = -1


static func _bat_doku() -> ImageTexture:
	if _bat_tex:
		return _bat_tex
	_bat_bekle()
	_bat_tex = ImageTexture.create_from_image(_bat_resmi() if _bat_kutu.is_empty() else _bat_kutu[0])
	_bat_kutu.clear()
	return _bat_tex


static func _bat_resmi() -> Image:
	var W := 256
	var H := 128
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	for py in H:
		for px in W:
			var kap := 0
			for sy in 3:
				for sx in 3:
					var u := ((px + (sx + 0.5) / 3.0) / W) * 2.0 - 1.0
					var v := 1.0 - ((py + (sy + 0.5) / 3.0) / H) * 2.0
					var au := absf(u)
					var ic := false
					if (u / 0.07) * (u / 0.07) + ((v + 0.05) / 0.42) * ((v + 0.05) / 0.42) <= 1.0:
						ic = true          # gövde
					elif u * u / 0.0036 + (v - 0.42) * (v - 0.42) / 0.0081 <= 1.0:
						ic = true          # baş
					elif au < 0.075 and au > 0.02 and v > 0.42 and v < 0.62 - (au - 0.02) * 2.0:
						ic = true          # kulaklar
					elif au >= 0.05 and au <= 1.0:
						var t := (au - 0.05) / 0.95
						var ust := 0.28 + 0.38 * sin(t * PI * 0.8) - 0.3 * t * t
						var alt := -0.35 + 0.55 * t + 0.16 * absf(sin(t * PI * 3.0))
						ic = v <= ust and v >= alt
					if ic:
						kap += 1
			img.set_pixel(px, py, Color(1, 1, 1, kap / 9.0))
	img.generate_mipmaps()
	return img


func _bat_shadow() -> Node3D:
	var bat := Node3D.new()
	palace.add_child(bat)
	var wall_x := -EdirnePalace.WALL_X + 2.39      # G32: rehine odaları modelinin ön duvarı (sundurmanın ardında)
	bat.position = Vector3(wall_x, 1.45, -6.7)      # G32: ön duvarın düz yüzü (orta direk ile güney kapısı arası, çitin üstü)
	bat.rotation_degrees = Vector3(0, 90, 0)
	# 0.99.140: duvardaki el gölgesi düz bir yarasa silueti (yumuşak kenarlı, saydam koyu): kutulardan kurulmuş kanatlar
	# duvarın önünde havada duran 3B parçalar gibi görünüyordu (17e karesi). Kanat çırpışı silüetin dikey basılmasıyla.
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.8, 0.4)
	q.mesh = qm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.05, 0.04, 0.06, 0.62)
	mt.albedo_texture = _bat_doku()
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material_override = mt
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bat.add_child(q)
	bat.scale = Vector3.ONE * 0.01
	var grow := bat.create_tween()
	grow.tween_property(bat, "scale", Vector3.ONE * 2.2, 0.6).set_trans(Tween.TRANS_BACK)
	var tw := q.create_tween().set_loops(14)
	tw.tween_property(q, "scale", Vector3(1.0, 0.45, 1.0), 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_property(q, "scale", Vector3(0.92, 1.0, 1.0), 0.22).set_trans(Tween.TRANS_SINE)
	var drift := bat.create_tween()
	drift.tween_property(bat, "position:z", -4.2, 5.0).set_trans(Tween.TRANS_SINE)
	drift.tween_property(bat, "scale", Vector3.ONE * 0.01, 0.8)
	drift.tween_callback(bat.queue_free)
	return bat


# ================================================================ 5 kaçış

func _escape() -> void:
	# Halil Paşa ve muhafızlar kapıdan koşarak gelir; Halil parmağıyla gösterir
	_birak()
	halil.visible = true
	halil.position = GATE_IN
	# 0.99.140: muhafızlar Halil'in iki yanında, biraz geride (Tolga'nın bakış çizgisine dik): ikincisi tam arkasındaydı, kavuğu
	# Halil'in sarığıyla birleşiyor, mızrağı omzundan çıkıyordu (17e karesi)
	var spots := [EdirnePalace.TOLGA_AVLU + Vector3(1.85, 0, -5.45), EdirnePalace.TOLGA_AVLU + Vector3(3.75, 0, -3.65)]
	var runs: Array[Run] = []
	for i in guards.size():
		guards[i].set_meta("no_audit", true)
		# Önce kuzeye (gül tarhlarının arasından değil, yanından), sonra avluya
		var gp := palace.to_local(guards[i].global_position)
		runs.append(_walk_bg(guards[i], [Vector3(gp.x, 0.0, -12.6), spots[i]], 3.4))
	await _walk(halil, [EdirnePalace.TOLGA_AVLU + Vector3(2.2, 0, -3.9)], 3.0)      # G32 çınarı (-8, -6): bir metre batıda
	for r in runs:
		await _until(r, 8.0)
	player.frozen = true
	halil.face_toward(player.global_position)
	for g in guards:
		g.face_toward(player.global_position)
	_turn_to(halil)
	halil.emote("point")
	await _snap("31_halil_point", 0.3, halil, 1.3)
	await hud.say("SPK_HALIL", "D17E_H_SPY")
	var who := String(GameState.flags.get("edirne_who", "hizir"))
	mehmed.look_target = player
	var run_line: Array = RUN_LINE.get(who, RUN_LINE["hizir"])
	# Havuza koş: muhafızlar peşinde. Yakalanan da havuza atılır (yenilgi yok)
	Audio.music("chase")
	var pool_at := _p(EdirnePalace.POOL)
	var caught := false
	var suda := [false]
	if GameState.autotest and not GameState.pace:
		await hud.say("SPK_TOLGA", "D17E_T_SPY")
		mehmed.emote("point")
		await hud.say(run_line[0], run_line[1])
		player.global_position = pool_at + Vector3(0.6, 0.6, 0.2)
		await _wait(0.2)
	else:
		# "Tutun şunu!" der demez atılırlar; Tolga'nın sözü ve "Havuza!" koşarken duyulur (iki söz boyunca kimse kıpırdamıyordu)
		player.frozen = false
		hud.set_chase(tr("UI_CHASE17E"), 0.0)
		hud.say_chain([["SPK_TOLGA", "D17E_T_SPY"], [run_line[0], run_line[1], func() -> void:
			mehmed.emote("point")
			if not suda[0]:
				hud.set_objective(tr("UI_OBJ17E_POOL"), pool_at + Vector3(0, 0.8, 0))]])
		var bot: Array = [Vector3(-10.0, 0, -4.0), Vector3(-5.0, 0, -3.6), Vector3(-3.0, 0, -2.0)]
		var atil := [0.0, 0.0]      # hamle süresi
		var sendele := [0.0, 0.5]      # hamleyi kaçıran soluklanır; ikincisi yarım saniye sonra fırlar
		var yon := [Vector3.ZERO, Vector3.ZERO]
		var t := 0.0
		while t < 40.0:
			await get_tree().process_frame
			while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
				await get_tree().process_frame
			var dt := get_process_delta_time()
			t += dt
			var lp := palace.to_local(player.global_position)
			if absf(lp.x) < EdirnePalace.POOL_SIZE.x * 0.5 + 0.6 and absf(lp.z) < EdirnePalace.POOL_SIZE.y * 0.5 + 0.6:
				break
			if GameState.autotest and not bot.is_empty() and not _bot_adim(_p(bot[0]), 0.4, 4.6):
				bot.pop_front()
			# Biri peşinden koşar, öteki havuzla arasına girmeye çalışır; yaklaşınca atılırlar, yana kaçan kurtulur
			var near := 99.0
			for i in guards.size():
				var g := guards[i]
				var to := (player.global_position - g.global_position) * Vector3(1, 0, 1)
				var uzak := to.length()
				near = minf(near, uzak)
				if atil[i] > 0.0:
					atil[i] -= dt
					g.global_position += (yon[i] as Vector3) * 6.0 * dt
					if atil[i] <= 0.0:
						sendele[i] = 0.9
					continue
				if sendele[i] > 0.0:
					sendele[i] -= dt
					continue
				if uzak < 1.9:
					atil[i] = 0.3
					yon[i] = to.normalized()
					Audio.sfx_at("cloth", g, -4.0, 0.8)
					continue
				var on := ((pool_at - player.global_position) * Vector3(1, 0, 1)).normalized() * minf(3.0, uzak * 0.6) if i == 1 else Vector3.ZERO
				var git := to + on
				g.global_position += git.normalized() * minf(git.length(), (3.9 if i == 0 else 4.2) * dt)
				g.face_toward(g.global_position + git)
			var ara := (guards[1].global_position - guards[0].global_position) * Vector3(1, 0, 1)
			if ara.length() < 0.9 and ara.length() > 0.01:      # iç içe koşmazlar
				guards[1].global_position += ara.normalized() * minf(0.9 - ara.length(), 2.0 * dt)
			hud.set_chase(tr("UI_CHASE17E"), clampf(1.0 - near / 8.0, 0.0, 1.0))
			if near < 0.85:
				caught = true
				break
		suda[0] = true
		hud.set_objective("")
		hud.set_chase("", 0.0)
		player.frozen = true
		if caught or t >= 40.0:
			# İki muhafız Tolga'yı kollarından tutar, sallar, havuza fırlatır
			var here := player.global_position
			var kos := 0.1
			for i in guards.size():      # uzaktaki de koşup yetişir (birden yanında beliriyordu)
				var yer := here + player.global_transform.basis.x * (0.75 if i == 0 else -0.75)
				var sure := clampf(guards[i].global_position.distance_to(yer) / 5.0, 0.1, 1.2)
				kos = maxf(kos, sure)
				guards[i].face_toward(yer)
				var tw := create_tween()
				tw.tween_property(guards[i], "global_position", yer, sure)
				tw.tween_callback(guards[i].face_toward.bind(here))
			await _wait(kos)
			while hud.chain_busy():
				await get_tree().process_frame
			await hud.say("SPK_HALIL", "D17E_H_TOSS")
			await _toss(here, pool_at + Vector3(0.6, EdirnePalace.WATER_Y, 0.2))
		else:
			await _dive(pool_at + Vector3(0.6, EdirnePalace.WATER_Y, 0.2))
	# Çocuklar havuz kenarına koşar
	var kid_runs: Array[Run] = []
	for spec in [[mehmed, Vector3(-1.6, 0.0, 2.95)], [radu, Vector3(-0.4, 0.0, 3.1)], [vlad, Vector3(0.9, 0.0, 2.95)]]:
		var k: Person = spec[0]
		# Eldekini bırakır (şiş, poliçe): elde bir şey tutan Rig kilitli kalır, bacaklar yürümez
		k.release_item()
		k.untuck_free()
		k.set_activity("")
		k.remove_meta("no_unclip")
		k.look_target = null
		kid_runs.append(_walk_bg(k, [Vector3((spec[1] as Vector3).x, 0.0, 5.5), spec[1]], 2.8))
	Audio.sfx("splash", 0.0)
	Vfx.splash(palace, EdirnePalace.POOL + Vector3(0.6, EdirnePalace.WATER_Y, 0.2), 1.4)
	hud.wet(3.0)
	while hud.chain_busy():      # koşarken başlayan söz suda biter
		await get_tree().process_frame
	hud.bark("SPK_NIHAT", "D17E_N_PULL", 3.0)
	for r in kid_runs:
		await _until(r, 7.0)
	for k in [mehmed, radu, vlad]:
		(k as Person).look_target = player
	_turn_to(mehmed)
	mehmed.emote("wave")
	radu.emote("wave")
	vlad.emote("arms_cross")      # Vlad el sallamaz: kollarını kavuşturup somurtur (A-pozunda öylece duruyordu)
	# Kare koşudan duruşa geçiş bitince (0,3 sn'de Vlad'ın kolları koşunun açıklığında yakalanıyordu, c19)
	await _snap("32_kids_wave", 0.5, mehmed, 0.6)      # el sallama 0,2–1,05 sn arası
	var bye_line: Array = BYE_LINE.get(who, BYE_LINE["hizir"])
	await hud.say(bye_line[0], bye_line[1])
	vlad.emote("arms_cross")
	await hud.say("SPK_TOLGA", "D17E_T_BYE")
	# Ters girdap: 1444 → zamanın dışı
	var v := TimeVortex.new()
	host.add_child(v)
	await v.play_text("1444", tr("UI_JUMP_BUREAU"), 0.5 if GameState.autotest else 2.4, false, tr("D17E_CAP_BACK"))
	Audio.sfx("machine_jump", -4.0)
	hud.set_fade(1.0, Color.WHITE)
	v.queue_free()
	_leave_palace()


## Havuza dalış: kısa bir sıçrayış, kamera suya döner, su altı mavisi.
func _dive(into: Vector3) -> void:
	var a := player.global_position
	var top := (a + into) * 0.5 + Vector3(0, 1.4, 0)
	var tw := create_tween()
	tw.tween_method(func(v: float):
		player.global_position = a.lerp(top, v).lerp(top.lerp(into, v), v), 0.0, 1.0, 0.8)
	tw.parallel().tween_property(player.camera, "rotation:x", -1.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	await hud.fade_to(0.55, 0.12, Color("2a6a9a"))
	await _wait(0.5)
	await hud.fade_to(0.0, 0.35, Color("2a6a9a"))
	player.camera.rotation.x = 0.0


## Muhafızlar sallar ve fırlatır: oyuncu iki salınımdan sonra yay çizerek havuza düşer.
func _toss(from: Vector3, into: Vector3) -> void:
	for i in 2:
		player.shake(0.25)
		Audio.sfx("heave_shout", -10.0, 1.1 + i * 0.1)
		await _wait(0.35)
	var top := (from + into) * 0.5 + Vector3(0, 2.4, 0)
	var tw := create_tween()
	tw.tween_method(func(v: float):
		player.global_position = from.lerp(top, v).lerp(top.lerp(into, v), v), 0.0, 1.0, 1.0)
	tw.parallel().tween_property(player, "rotation:y", player.rotation.y + TAU, 1.0)
	await tw.finished
	Audio.sfx("fall_scream", -10.0, 1.2)


func _leave_palace() -> void:
	_archery = false
	bureau.env_node.environment = _bureau_env
	bureau.visible = true
	palace.queue_free()
	palace = null
	Audio.voice_space("room")
	Audio.ambience("")
	Audio.music("bureau")


# ================================================================ 6 Büro'da sonrası

func _aftermath() -> void:
	await get_tree().physics_frame
	player.global_position = bureau.to_global(Bureau.LIFT_IN) + Vector3(0, 0.05, 0)
	player.face(bureau.to_global(Vector3(Bureau.COR_W / 2, 1.45, Bureau.LIFT_Z)))
	nihat.position = Bureau.NIHAT_PANEL_POS
	nihat.look_target = player
	await hud.fade_to(0.0, 0.6, Color.WHITE)
	hud.wet(3.5)
	Audio.sfx("door_open", -6.0)
	await bureau.open_lift()
	if GameState.autotest:
		await _wait(0.4)
		await hud.fade_to(1.0, 0.2)
		# 0.99.139: asansör kapısının 60 cm önünde (kapı kasası kadrajın sağ üçte birini kapatıyordu: havlu karesi)
		player.global_position = bureau.to_global(Bureau.LIFT_OUT + Vector3(0.6, 0, 0)) + Vector3(0, 0.05, 0)
		player.face(nihat.global_position + Vector3(0, 1.5, 0))
		await hud.fade_to(0.0, 0.3)
	_birak()      # kabinden kendi yürüyüp çıkar (kararmayla kapının önüne konuyordu)
	# Damlar: sırılsıklam Tolga'nın ayağının dibine su damlar
	for i in 3:
		Audio.sfx("splash", -24.0, 2.6 + i * 0.2)
		await _beat(0.25)
	await _serbest(nihat, [["SPK_NIHAT", "D17E_N_BACK_1"], ["SPK_TOLGA", "D17E_T_BACK_1"]], 7.0)
	await _yanina(nihat, "SPK_NIHAT", 2.4)
	nihat.emote("offer2")
	player.show_prop("towel", 2.2)
	await _snap("33_towel", 1.3)      # Nihat uzatmayı bitirmiş, havlu Tolga'nın elinde (0,45 sn'de iki elin arasında yüzüyordu)
	await _serbest(nihat, [["SPK_NIHAT", "D17E_N_TOWEL"]], 7.0)
	_birak()
	# Saniye masasından koşar
	var mu := bureau.mufide
	var mu_home := mu.position
	# Masanın güney ucundan dolanır, oda açıklığının ortasından koridora çıkar, sonra asansöre iner. Tek hedefe düz
	# yürüyünce Walker engelden kaçarken güney duvarına yapışıp saksının içinden geçiyor, açıklığın köşesindeki duvar
	# parçasını kesiyordu (otomatik testte hızlı adımda ara sıra WALKTHRU).
	for pt: Vector3 in [Vector3(5.4, 0, -27.75), Vector3(3.3, 0, -27.75), Vector3(1.4, 0, -27.6),
			Vector3(0.7, 0, Bureau.LIFT_Z + 2.1)]:
		await _bureau_walk(mu, pt, 3.0)
	mu.face_toward(nihat.global_position)
	await _snap("34_mufide", 0.7, mu, 1.4)      # yürüyüşten duruşa geçiş bitince (0,1 sn'de kollar salınımın açıklığındaydı)
	await _serbest(nihat, [["SPK_MUFIDE", "D17E_MU_01"], ["SPK_NIHAT", "D17E_N_OFFICE"]], 7.0)
	# Ofise: Vikipedi ekranında değişiklik farkı
	var vlad_pick := String(GameState.flags.get("edirne_vlad", "none"))
	var diff: Node3D
	if GameState.autotest:
		await hud.fade_to(1.0, 0.4)
		mu.position = mu_home
		nihat.position = Bureau.NIHAT_OFFICE_POS
		player.global_position = bureau.to_global(BOARD_VIEW) + Vector3(0, 0.05, 0)
		diff = wiki_diff(board, vlad_pick)
		player.face(board.global_position)
		await hud.fade_to(0.0, 0.5)
	else:
		diff = wiki_diff(board, vlad_pick)
		await _ofise_don(mu, mu_home)
	Audio.sfx("typewriter_bell", -6.0)
	nihat.look_target = board
	await _wait(0.6 if GameState.autotest else 1.0)
	nihat.emote("point")
	var soz: Array = [["SPK_NIHAT", "D17E_N_META", func() -> void: nihat.look_target = player], ["SPK_TOLGA", "D17E_T_META"], ["SPK_NIHAT", "D17E_N_META_2"]]
	soz.append_array(WHAT_LINE.get(vlad_pick, WHAT_LINE["none"]))
	# Düzeltme damgası: asıl tarih geri gelir, dipnot kalır
	soz.append(["SPK_NIHAT", "D17E_N_FIX", func() -> void:
		nihat.stamp()
		Audio.sfx("stamp", -2.0)])
	await _serbest(nihat, soz, 8.0)
	_wiki_fix(diff, vlad_pick)
	await _wait(0.4)
	await _snap("35_wiki_fixed", 0.2)
	await _serbest(nihat, [["SPK_TOLGA", "D17E_T_FIX"], ["SPK_NIHAT", "D17E_N_FIX_2"]], 8.0)


## "Ofisime. Hemen.": Nihat hızlı adımla ofisine yürür, oyuncu ardından gelir; Saniye de masasına döner (kararmayla konuyorlardı)
func _ofise_don(mu: Person, mu_home: Vector3) -> void:
	_birak()
	hud.set_objective(tr("UI_OBJ17_DON"), nihat, 1.9)
	_saniye_don(mu, mu_home)
	nihat.look_target = null
	for p: Vector3 in [Vector3(-0.9, 0, -30.5), Vector3(-0.7, 0, -25.0), Vector3(-0.7, 0, -17.0), Vector3(-0.7, 0, -9.0),
			Vector3(-0.35, 0, -2.0), Vector3(0.0, 0, 0.3), Vector3(0.35, 0, 1.7), Bureau.NIHAT_OFFICE_POS]:
		await Walker.go(nihat, bureau.to_global(p), 2.6).arrived
	nihat.position = Bureau.NIHAT_OFFICE_POS
	nihat.look_target = player
	while bureau.to_local(player.global_position).z < 0.15 or player.global_position.distance_to(nihat.global_position) > 5.0:
		await get_tree().process_frame
	hud.set_objective("")
	await _turn(board.global_position, 0.6)


func _saniye_don(mu: Person, yer: Vector3) -> void:
	await _wait(1.2)
	for pt: Vector3 in [Vector3(0.7, 0, Bureau.LIFT_Z + 3.4), Vector3(1.4, 0, -27.6), Vector3(3.3, 0, -27.75), Vector3(5.4, 0, -27.75), yer]:
		await _bureau_walk(mu, pt, 1.8)


## Büro'da yürüyüş (Saniye): Büro yerel noktasına Walker ile.
func _bureau_walk(who: Person, local: Vector3, spd: float) -> void:
	var w := Walker.go(who, bureau.to_global(local), spd * (2.0 if GameState.autotest else 1.0))
	await w.arrived
	who.position = local



# ================================================================ Vikipedi

## Vikipedi ekranı: değişiklik farkı (kırmızı üstü çizili eski satır, yeşil yeni satır, [kaynak belirtilmeli]).
## Döner: eklenen düğüm (düzeltmede dipnota döner).
static func wiki_diff(b: Node3D, vlad_pick: String) -> Node3D:
	for c in b.get_children():
		if c is Label3D or (c is MeshInstance3D and c.position.z > 0.02):
			c.visible = false
	var n := Node3D.new()
	n.name = "WikiDiff"
	b.add_child(n)
	var k := vlad_pick.to_upper()
	Props.label(n, TranslationServer.translate("PROP17E_DIFF_HEAD"), Vector3(0, 0.47, 0.036), 22, Color("202122"), Vector3.ZERO, 1.5)
	Props.box(n, Vector3(1.56, 0.26, 0.004), Vector3(0, 0.25, 0.034), Color("ffe0de"))
	Props.box(n, Vector3(1.56, 0.62, 0.004), Vector3(0, -0.22, 0.034), Color("dcf5dc"))
	var ol := _wrap(n, "− " + TranslationServer.translate("PROP17E_DIFF_OLD_" + k), Vector3(0, 0.25, 0.038), 17, Color("a01818"), 1.44)
	Props.box(n, Vector3(minf(1.4, Props.text_width(ol.text, ol.font_size, ol.pixel_size)), 0.008, 0.002), Vector3(0, 0.25, 0.04), Color("a01818"))
	_wrap(n, "+ " + TranslationServer.translate("PROP17E_DIFF_NEW_" + k), Vector3(0, -0.2, 0.038), 15, Color("146014"), 1.44)
	Props.label(n, TranslationServer.translate("PROP17_WIKI_CN"), Vector3(0.45, -0.49, 0.038), 13, Color("cc2a2a"), Vector3.ZERO)
	return n


## Ekranda satırlara sarılan yazı (width_m metre genişliğinde).
static func _wrap(parent: Node3D, text: String, pos: Vector3, size: int, color: Color, width_m: float) -> Label3D:
	var l := Props.label(parent, text, pos, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = width_m / l.pixel_size
	return l


## Düzeltme damgası: fark kalkar, asıl satır geri gelir, yanında dipnot (tarih inatçıdır; dipnotlar daha inatçı).
func _wiki_fix(diff: Node3D, vlad_pick: String) -> void:
	if is_instance_valid(diff):
		diff.queue_free()
	var n := Node3D.new()
	n.name = "WikiFixed"
	board.add_child(n)
	var k := vlad_pick.to_upper()
	Props.label(n, tr("PROP17E_DIFF_HEAD"), Vector3(0, 0.47, 0.036), 22, Color("202122"), Vector3.ZERO, 1.5)
	_wrap(n, tr("PROP17E_DIFF_OLD_" + k), Vector3(0, 0.2, 0.038), 18, Color("202122"), 1.44)
	_wrap(n, tr("PROP17E_FOOT_" + k) + " " + tr("PROP17_WIKI_CN"), Vector3(0, -0.06, 0.038), 16, Color("8a4a1a"), 1.44)
	Props.box(n, Vector3(0.5, 0.16, 0.01), Vector3(0.42, -0.36, 0.04), Color("c8262f"), Vector3(0, 0, -8))
	Props.label(n, tr("PROP17E_FIXED"), Vector3(0.42, -0.36, 0.046), 16, Color("fff0e0"), Vector3(0, 0, -8), 0.48)




# ================================================================ çekimler (--flag=shots17:edirne / edirne_live)

## Görsel tur. "edirne": durağan kareler (kapak, asansör, arıza, ıslaklık, Vikipedi, gönderiş). "edirne_live": ara bölüm
## gerçekten oynanır (otomatik test hızında, seçimler --flag=shots_variant:<varyant> ile), ana anlarda _snap kare alır:
## yürüyüşler, oturuş, uzanışlar, eldeki eşyalar, ızgara üç aşamada. Bölüm 17'nin _run_shots'ından çağrılır.
func shots(h: Node3D, hd: Hud, pl: Player, bu: Bureau, ni: Person, bo: Node3D, shot: Callable) -> void:
	if str(GameState.flags.get("shots17", "")) == "edirne_live":
		GameState.autotest = true
		GameState.autotest_variant = str(GameState.flags.get("shots_variant", ""))
		_shot = shot
		await run(h, hd, pl, bu, ni, bo)
		return
	host = h
	hud = hd
	player = pl
	bureau = bu
	nihat = ni
	board = bo
	host.add_child(self)
	hud.set_fade(0.0)
	# Asansör: Nihat panelde, kadran 1453
	# Oyundaki biniş noktası (lift_board): eski kenar açısı bekleyen Süleyman'ın yüzünün içindeydi
	player.global_position = bureau.to_global(Bureau.LIFT_FRONT) + Vector3(0, 0.05, 0)
	nihat.position = Bureau.NIHAT_PANEL_POS
	nihat.face_toward(player.global_position)
	player.face(bureau.to_global(Vector3(-2.0, 1.5, Bureau.LIFT_Z + 0.25)))
	bureau.set_dial("1453")
	await bureau.open_lift()
	await _wait(0.4)
	await shot.call("c17e_01_lift.png")
	# Arıza girdabı (ortasında)
	var v := TimeVortex.new()
	host.add_child(v)
	v._fit(4)
	v._year.text = "HATA"
	v._year.modulate.a = 1.0
	v._mat.set_shader_parameter("prog", 0.55)
	v._mat.set_shader_parameter("glitch", 1.0)
	v._caption.text = tr("D17E_CAP_GLITCH")
	v._caption.modulate.a = 1.0
	await _wait(0.2)
	await shot.call("c17e_02_glitch.png")
	v.queue_free()
	_enter_palace()
	_archery = false
	await _wait(1.0)
	# Havuzdan çıkış: ıslak ekran, çınar altında okuyan şehzade
	player.global_position = _p(Vector3(-1.2, 0.05, 2.75))
	_look(mehmed)
	hud.wet(3.0)
	await _wait(0.5)
	await shot.call("c17e_03_pool.png")
	await _wait(3.0)
	# Kapak (assets/art/covers/ch17e.jpg): üç çocuk çınarın önünde; arkada Dershâne'de Gürânî, surun ardında
	# yapımdaki Üç Şerefeli
	var cam := _p(Vector3(2.6, 0.05, 3.4))
	var kids: Array[Person] = [vlad, mehmed, radu]
	var spots: Array[Vector3] = [Vector3(1.6, 0, 6.6), Vector3(2.75, 0, 6.2), Vector3(3.85, 0, 6.5)]
	var homes: Array[Vector3] = []
	for i in kids.size():
		homes.append(kids[i].position)
		kids[i].set_activity("")
		kids[i].position = spots[i]
		kids[i].face_toward(cam)
		kids[i].look_target = player
	mehmed.release_item()
	player.global_position = cam
	player.face(_p(Vector3(2.75, 1.45, 6.4)))
	radu.emote("wave")
	hud.visible = false
	await _wait(0.7)
	await shot.call("c17e_00_cover.png")
	hud.visible = true
	for i in kids.size():
		kids[i].position = homes[i]
		kids[i].look_target = null
	vlad.set_activity("whittle")
	# Avlu: Vlad taburesinde yontar (çakı, sopa, talaş), mangal yanar
	mehmed.position = EdirnePalace.MEHMED_AVLU
	mehmed.face_toward(vlad.global_position)
	palace.light_brazier()
	player.global_position = _p(EdirnePalace.TOLGA_AVLU + Vector3(0.4, 0.05, 0.2))
	player.face(vlad.global_position + Vector3(0, 0.6, 0))
	await _wait(2.5)
	await shot.call("c17e_06_hostages.png")
	_leave_palace()
	# Büro: Vikipedi farkı
	await _wait(0.3)
	var pick := str(GameState.flags.get("shots_vlad", "kebab"))
	wiki_diff(board, pick)
	player.global_position = bureau.to_global(BOARD_VIEW) + Vector3(0, 0.05, 0)
	player.face(board.global_position)
	await _wait(0.5)
	await shot.call("c17e_08_wiki.png")
	# Gerçek gönderiş: Büro'dan kuşatmanın ilk sayfasına giden girdap (ortasında)
	var j := TimeVortex.new()
	host.add_child(j)
	var to := Siege.date_label(36)
	j._fit(to.length())
	j._year.text = to
	j._year.modulate.a = 1.0
	j._mat.set_shader_parameter("prog", 0.5)
	j._caption.text = tr("UI_JUMP_CAP_FIRST")
	j._caption.modulate.a = 1.0
	await _wait(0.2)
	await shot.call("c17e_09_jump.png")
	j.queue_free()
