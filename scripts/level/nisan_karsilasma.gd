extends Node
## NİŞAN KARŞILAŞMASI: silahlı bir hat oyuncuyu durdurur, sorguya çeker, ateş emri gelir. Oyuncu donmaz: dar bir alanda yürür, namlular onu izler;
##   son anda bir karşılık seçer. Kimin ne dediğini bölüm söyler.
## Kurulum: var k := Karsilasma.kur(host, oyuncu, hud, hat, komutan, {"yaricap": 1.6})      (hat: kum/birlik_hat.gd, komutan: Person)
##   await k.ihtar()                    süngüler iner, namlular oyuncuyu izler · k.sinirla(true) alan başlar
##   await k.nisan()                    tüfekler omuza
##   var s: int = await k.sec(["YAZI_A", …], 3.0)     -1: süre doldu
##   await k.arkasina(kisi)             oyuncuyu o kişinin arkasına, namluların ters yanına alır
##   await k.ates()                     emir ve ateş · k.birak() alan kalkar, hat izlemeyi bırakır
## Ayarlar: AYAR tablosu. Sinyal: sinirda() oyuncu alanın kıyısına dayandı.

signal sinirda

const AYAR := {"yaricap": 1.6,      # serbest gezinti (m)
	"sinir": 2.5,                    # bundan öteye gidilmez
	"zemin": Callable(),             # (x, z) -> y; yoksa oyuncunun yüksekliği
	"arka": 0.72, "yan": 0.16,       # siper alınca: kişinin bu kadar gerisi, omzundan bakacak kadar yanı (m)
	"emir_sn": 0.35, "ihtar_jest": "point", "nisan_jest": "cheer", "emir_jest": "point"}

var a := {}
var oyuncu: Player
var hud: Hud
var hat: Node3D
var komutan: Person
var merkez := Vector3.INF
var _acik := false
var _dayandi := false


static func kur(host: Node, o: Player, h: Hud, p_hat: Node3D, k: Person, ayar := {}) -> Node:
	var n: Node = (load("res://scripts/level/nisan_karsilasma.gd") as GDScript).new()
	n.name = "NisanKarsilasma"
	n.a = AYAR.merged(ayar, true)
	n.oyuncu = o
	n.hud = h
	n.hat = p_hat
	n.komutan = k
	host.add_child(n)
	return n


func _exit_tree() -> void:
	if is_instance_valid(oyuncu):
		oyuncu.hiz_al("nisan")


func ihtar() -> void:
	komutan.look_target = oyuncu
	komutan.emote(a["ihtar_jest"])
	hat.izle = oyuncu
	await hat.sungu()


func nisan() -> void:
	komutan.emote(a["nisan_jest"])
	await hat.nisan()


func ates() -> void:
	komutan.emote(a["emir_jest"])
	await get_tree().create_timer(float(a["emir_sn"]), false).timeout
	await hat.ates()


func birak() -> void:
	sinirla(false)
	hat.izle = null
	queue_free()


func sinirla(ac: bool) -> void:
	_acik = ac
	merkez = oyuncu.global_position
	oyuncu.hiz_al("nisan")


func sec(yazilar: Array, sn := 3.0) -> int:
	oyuncu.frozen = true
	var s: int = await hud.choose(yazilar, sn, 0)
	oyuncu.frozen = false
	return s


func arkasina(kisi: Node3D, sn := 0.6) -> void:
	var g := (kisi.global_position - hat.global_position) * Vector3(1, 0, 1)
	g = g.normalized() if g.length() > 0.1 else hat.global_basis.z
	var p: Vector3 = kisi.global_position + g * float(a["arka"]) + g.cross(Vector3.UP) * float(a["yan"])
	var z: Callable = a["zemin"]
	p.y = (float(z.call(p.x, p.z)) if z.is_valid() else oyuncu.global_position.y) + 0.03
	oyuncu.frozen = true
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(oyuncu, "global_position", p, sn)
	var b := hat.global_position - p
	tw.tween_property(oyuncu, "rotation:y", oyuncu.rotation.y + angle_difference(oyuncu.rotation.y, atan2(-b.x, -b.z)), sn)
	await tw.finished
	if is_instance_valid(oyuncu):
		oyuncu.velocity = Vector3.ZERO
		oyuncu.frozen = false
		merkez = oyuncu.global_position


## Alan: ortasında rahat, kıyısına doğru dışarı adımlar ağırlaşır, kıyıda durur
func _physics_process(_d: float) -> void:
	if not _acik or not is_instance_valid(oyuncu):
		return
	var f := (oyuncu.global_position - merkez) * Vector3(1, 0, 1)
	var u := f.length()
	var ic := float(a["yaricap"])
	var dis := float(a["sinir"])
	var disari := f.dot(oyuncu.velocity) > 0.0
	oyuncu.hiz_ver("nisan", lerpf(1.0, 0.12, clampf((u - ic) / (dis - ic), 0.0, 1.0)) if disari else 1.0)
	if u > dis:
		var p := merkez + f.normalized() * dis
		oyuncu.global_position = Vector3(p.x, oyuncu.global_position.y, p.z)
	var dayandi := u > dis - 0.12
	if dayandi and not _dayandi:
		sinirda.emit()
	_dayandi = dayandi
