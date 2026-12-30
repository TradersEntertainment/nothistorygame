extends Node3D
## SUR KARŞILAMASI: ordugâhtan sura koşan oyuncu yaklaşınca (dünya z < 110) dış surun üstüne beş savunan çıkar, hendeğin iki yakasına
## merdiven dayanır (hendek 6 m: rampalar yetişmiyordu, düşen çıkamıyordu). Yükseklikler dünyanın çarpışmasından ölçülür. Uzaktaki
## oyuncuya hiçbir maliyeti yoktur. Kuran: CampDay.oyuncu_geldi. Uyarı ve oklar: yer_kurali.gd + sur_onu.gd
## Koordinat: ordugâh yereli; sur +z yönünde (dünya z = 418 - z).

const YAKLAS := 308.0
const OVA_Z := 382.6            # hendeğin ovaya bakan duvarı
const ARALIK := 26.0
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const SUSMA := 7.0              # oyuncu çekilince ya da düşünce okçular bu kadar sonra susar / yeniden başlar (sn)
var oyuncu: Player
var _t := 0.0
var _kurulu := {}               # merdiven yeri (sıra) -> true
var _deneme := {}
var _adamlar := false
var _okcular: Array = []        # Nisanci'ler: "Dur!"dan sonra gerçek ok atarlar (kalkan tutar, yana atılan kurtulur)
var _atiyor := false
var _sus := 0.0


## HendekMerdiveni'nin beklediği ölçüler, ordugâh yerelinde (ova -z yanında olduğu için çerçeve ters çevrilir)
class Olcu:
	func hendek_dip_y() -> float: return -6.0
	var sur_z := 392.8              # sura bakan duvarı (kapının önünde hendek yarım metre dar): _kenar ölçer
	func hendek_z0() -> float: return -sur_z
	func hendek_z1() -> float: return -OVA_Z
	func ova_y() -> float: return 0.0
	func teras_y() -> float: return 0.0


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or not is_instance_valid(oyuncu) or not oyuncu.is_inside_tree():
		return
	_t = 0.5
	var p := oyuncu.global_position
	_okcu_bak()
	if p.z < YAKLAS or p.z > 430.0 or p.y > 14.0:
		return
	if not _adamlar:
		_savunanlar(p.x)
	var orta := roundi(p.x / ARALIK)
	for i in range(orta - 2, orta + 3):
		if not _kurulu.has(i):
			_merdiven(i)


func _okcu_bak() -> void:
	if _okcular.is_empty():
		return
	if not oyuncu.downed.is_connected(_dustu):
		oyuncu.downed.connect(_dustu)
	var kizgin := false
	for y in get_tree().get_nodes_in_group("yer_kurali"):
		if y.player == oyuncu and y.enabled and String(y.bolge.get("id", "")) == "sur_onu" and int(y.kademe) >= 2:
			kizgin = true
	_ceza -= 0.5      # önce bu: payın bittiği anda okçular aynı adımda başlar, araya eski yaylım girmez
	_sus = SUSMA if kizgin and not oyuncu.is_down and _ceza <= 0.0 else _sus - 0.5
	var at := _sus > 0.0 and _ceza <= 0.0
	if at or _ceza > 0.0:      # düşenin soluk payında eski yaylım da gelmez (sur_onu.gd)
		oyuncu.set_meta("sur_okculari", true)
	elif oyuncu.has_meta("sur_okculari"):
		oyuncu.remove_meta("sur_okculari")
	_tas_bak(at)
	if at == _atiyor:
		return
	_atiyor = at
	for o: Node in _okcular:
		if is_instance_valid(o):
			if at:
				o.oyuncu = oyuncu
				o.surdur()
			else:
				o.dur()


## Sur dibi okun ölü açısı, mazgalın ardındaki de aşağıyı görmez: en yakın mızraklı sarkıp taşı oyuncunun o anki yerine bırakır
## (kıpırdayan kurtulur). Saçağın altındakine atılmaz
var _tas_t := 2.0

func _tas_bak(at: bool) -> void:
	var p := oyuncu.global_position
	if not at or p.z < 390.5 or p.y < -1.5:
		return
	_tas_t -= 0.5
	if _tas_t > 0.0:
		return
	var r := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.9, 0), p + Vector3(0, 7.5, 0), 1)
	r.exclude = [oyuncu.get_rid()]
	if not get_world_3d().direct_space_state.intersect_ray(r).is_empty():
		return
	var en: Node = null
	var u := 13.0
	for o: Node in _okcular:
		if is_instance_valid(o) and o.silah == "tas" and o.saglam():
			var d := Vector2(o.kisi.global_position.x - p.x, o.kisi.global_position.z - p.z).length()
			if d < u:
				u = d
				en = o
	if en != null and en.at_simdi(p, true):
		_tas_t = 3.5


## Vurulup düştü: kalkıp çekilmesine yetecek kadar ok kesilir
var _ceza := 0.0

func _dustu() -> void:
	_ceza = 12.0


func _zemin(x: float, z: float, ust: float) -> float:
	var r := PhysicsRayQueryParameters3D.create(Vector3(x, ust, z), Vector3(x, -9.0, z), 1)
	r.exclude = [oyuncu.get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(r)
	return NAN if h.is_empty() else (h["position"] as Vector3).y


## Dibi boş (moloz yamacı, sehpa yok) ilk yere
func _merdiven(i: int) -> void:
	if is_nan(_zemin(i * ARALIK, 387.0, 4.0)):      # çarpışma daha kurulmadı: sonra
		return
	# Çarpışma parça parça kuruluyor: uygun yer bulunmazsa birkaç kez daha bakılır
	if oyuncu.global_position.z > 365.0:
		_deneme[i] = int(_deneme.get(i, 0)) + 1
	if int(_deneme.get(i, 0)) >= 8:
		_kurulu[i] = true
	for k: float in [0.0, 2.0, -2.0, 4.0, -4.0, 6.0, -6.0, 8.0, -8.0, 10.0, -10.0]:
		var x := i * ARALIK + 6.0 + k
		var kenar := minf(_kenar(x - 0.6), _kenar(x + 0.6))
		var bos := kenar < 393.5
		for dx: float in [-0.6, 0.6]:
			for z: float in [383.4, 385.0, 387.0, 390.0, kenar - 0.4]:
				bos = bos and absf(_zemin(x + dx, z, 4.0) + 6.0) < 0.15
			bos = bos and absf(_zemin(x + dx, 381.6, 4.0)) < 0.3 and absf(_zemin(x + dx, 394.4, 4.0)) < 0.8
		if bos:
			var ters := Node3D.new()
			ters.rotation.y = PI
			add_child(ters)
			_kurulu[i] = true
			var olcu := Olcu.new()
			olcu.sur_z = kenar
			for yaka in ["ova", "sur"]:
				load("res://scripts/level/hendek_merdiveni.gd").kur(ters, olcu, [-x], yaka)
			if GameState.autotest or OS.has_feature("editor"):
				print("SURKARSILA merdiven x=%.1f" % x)
			return


## Hendeğin sur yanındaki duvarı: zeminin yukarı sıçradığı yer
func _kenar(x: float) -> float:
	for a in 25:
		if _zemin(x, 391.2 + a * 0.1, 4.0) > -1.0:
			return 391.2 + a * 0.1 - 0.05
	return INF


## Dış surun yürüyüş yolu: mazgalın ardındaki ilk düz yer
func _savunanlar(x0: float) -> void:
	var n := 0
	for i in 5:
		var x := x0 + (i - 2) * 6.5 + (1.3 if i % 2 == 0 else -0.9)
		var once := NAN
		for a in 40:
			var z := 397.0 + a * 0.35
			var h := _zemin(x, z, 13.0)
			if not is_nan(h) and h > 5.0 and h < 11.5 and not is_nan(once) and absf(h - once) < 0.05 \
					and absf(_zemin(x, z + 0.35, 13.0) - h) < 0.05 and _zemin(x, z - 1.05, 13.0) > h + 0.5:
				var m := Garrison.man(self, Vector3(x, h, z), PI, 610 + i, "bow" if i % 2 == 0 else "spear")
				# Okçu uzağa ok atar; mızraklı sur dibine sokulana taş bırakır (orası okun ölü açısı)
				var ok := Nisanci.tak(m, oyuncu, {"silah": "yay", "dost": [], "pay": 1.0, "hasar": 9.0, "yurur": false,
					"bekle": Vector2(2.4, 4.6), "menzil": 48.0} if i % 2 == 0 else {"silah": "tas", "dost": [], "pay": 1.0,
					"hasar": 9.0, "yurur": false, "bekle": Vector2(2.6, 4.8), "menzil": 13.0})
				ok.dur()
				_okcular.append(ok)
				n += 1
				print("SURKARSILA savunan x=%.1f y=%.2f z=%.2f" % [x, h, z])
				break
			once = h
	if n > 0:
		_adamlar = true
		Garrison.sakin_yap(self)
