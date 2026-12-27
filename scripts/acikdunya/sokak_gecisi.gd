extends Node
## BÖLÜNMÜŞ ŞEHRİN SOKAĞI (6b, 7b): iç mahalle ile kara surlarının arası 450 m. Oyuncu sokağın ağzına kendisi yürür, orada E ile
## sokağa girer: birkaç adımı yürürken ekran kararır, öbür uçta yürüyerek çıkar. Hedefi görmeden uzakta "uyanan" oyuncu yok; iki
## yöne de istediği zaman gidilir. (Eskiden 6'da üç yerde kendiliğinden kararıp 430 m ötede açılıyordu.)
##   const SokakGecisi := preload("res://scripts/acikdunya/sokak_gecisi.gd")
##   var g := SokakGecisi.kur(self, city, player, hud, func() -> bool: return phase == "free" and not _busy)     bölünmemiş şehirde
##       kendini kapatır (acik() yanlış, hedef(p) → p). Fonksiyon: istem şu an çıkabilir mi
##   g.yokla()                 her karede: oyuncu ağızdaysa player.zone_focus = "gecis:sur" | "gecis:ic"
##   g.istem(id)               _on_focus'ta istemin yazısı ("" → bu geçişin değil)
##   await g.gec(sura, ayar)   E'de. ayar: "yer" (varılan yer, sahne), "bak" (sahne), "ortada" Callable(yer): karanlıkta (yol arkadaşı,
##       tırmanma sınırı). Biterken `gecti(sura)`
##   g.hedef(p)                hedefin yeri: öbür yakadaysa oyuncunun yakasındaki ağız (p: Vector3, Node3D ya da Callable; sonuç canlıdır)
##   g.agizda(sura)            oyuncu o geçişin ağzında mı (kovalamaca E beklemez)
## Yerler: IC iç mahallenin doğu ucu (iç yerel), SUR sur parçasının iç kenarı (hub yereli).

signal gecti(sura: bool)

const IC := Rect2(14.0, -18.5, 4.0, 8.5)
const SUR := Rect2(18.0, -18.5, 2.6, 40.0)
const IC_VARIS := Vector3(12.6, 0.05, -14.3)
const SUR_VARIS := Vector3(21.9, 0.05, -15.4)
const HIZ := 1.7
const SURE := 0.6

var city: Node3D
var player: Player
var hud: Hud
var serbest := Callable()
var geciyor := false


static func kur(bolum: Node, p_city: Node3D, p_player: Player, p_hud: Hud, p_serbest: Callable) -> Node:
	var n: Node = (load("res://scripts/acikdunya/sokak_gecisi.gd") as GDScript).new()
	n.name = "SokakGecisi"
	n.city = p_city
	n.player = p_player
	n.hud = p_hud
	n.serbest = p_serbest
	bolum.add_child(n)
	return n


func acik() -> bool:
	return is_instance_valid(city) and city.saray_kok != null and is_instance_valid(player)


## Bu nokta iç mahallede mi (bölünmemişte her zaman)
func icte(p: Vector3) -> bool:
	if not acik():
		return true
	var q: Vector3 = city.saray_kok.to_local(p)
	return ByzCity.IC_RECT.grow(40.0).has_point(Vector2(q.x, q.z))


func agizda(sura: bool) -> bool:
	if not acik() or (player.powers != null and player.powers.flying):
		return false
	var q: Vector3 = city.saray_kok.to_local(player.global_position) if sura else city.to_local(player.global_position)
	return (IC if sura else SUR).has_point(Vector2(q.x, q.z)) and q.y < 2.5


## Oyuncunun yakasındaki ağzın işaret yeri (surda kenar uzun: oyuncunun hizası)
func agiz(sura: bool) -> Vector3:
	if sura:
		return city.ic_global(Vector3(IC.get_center().x, 1.4, IC.get_center().y))
	var z := clampf(city.to_local(player.global_position).z, SUR.position.y + 1.0, SUR.end.y - 1.0)
	return city.sur_global(Vector3(SUR.get_center().x, 1.4, z))


func hedef(p: Variant) -> Variant:
	if not acik() or p == null:
		return p
	return func() -> Variant: return _yakada((p as Callable).call() if p is Callable else p)


func _yakada(p: Variant) -> Variant:
	if not acik() or not (p is Vector3 or p is Node3D and is_instance_valid(p) and (p as Node3D).is_inside_tree()):
		return p
	var v: Vector3 = p if p is Vector3 else (p as Node3D).global_position
	var burada := icte(player.global_position)
	return p if icte(v) == burada else agiz(burada)


## İstem player.zone_focus iledir: bakılan yere bağlı değil
func yokla() -> void:
	if not acik():
		return
	var g := ""
	if not geciyor and not player.frozen and serbest.call():
		g = "gecis:sur" if agizda(true) else "gecis:ic" if agizda(false) else ""
	if g != "" or player.zone_focus.begins_with("gecis:"):
		player.zone_focus = g


func istem(id: String, ic_ad := "LOC7_CHANCERY") -> String:
	return "" if not id.begins_with("gecis:") else "E · " + tr("LOC7_WALLS" if id == "gecis:sur" else ic_ad)


func gec(sura: bool, ayar := {}) -> void:
	if geciyor or not acik():
		return
	geciyor = true
	var bot := GameState.autotest and not GameState.pace
	player.zone_focus = ""
	hud.set_prompt("")
	var dogu := city.global_basis.x.normalized()
	_yuru(dogu if sura else -dogu, bot, clampf(player.horizontal_speed(), HIZ, 4.5))      # koşarak giren koşarak girer
	await hud.fade_to(1.0, SURE)
	_dur()
	var yer: Vector3 = ayar.get("yer", city.sur_global(SUR_VARIS) if sura else city.ic_global(IC_VARIS))
	var bak: Vector3 = ayar.get("bak", yer + dogu * (6.0 if sura else -6.0))
	player.global_position = yer
	player.face(Vector3(bak.x, yer.y + 1.55, bak.z))
	if ayar.has("ortada"):
		(ayar["ortada"] as Callable).call(yer)
	await city.alan_gecis(yer)
	if not is_inside_tree():
		return
	_yuru(((bak - yer) * Vector3(1, 0, 1)).normalized(), bot)
	await hud.fade_to(0.0, SURE)
	_dur()
	player.frozen = false
	geciyor = false
	gecti.emit(sura)


## Sokağa yürüyerek girilir, yürüyerek çıkılır (gövde katıdan geçmez: duvara gelirse orada durur)
func _yuru(yon: Vector3, bot: bool, hiz := HIZ) -> void:
	player.velocity = Vector3.ZERO
	if bot or yon.length() < 0.5:
		player.frozen = true
		return
	player.frozen = false
	player.move_mode = "script"
	player.script_velocity = yon * hiz


func _dur() -> void:
	player.script_velocity = Vector3.ZERO
	if player.move_mode == "script":
		player.move_mode = "walk"
	player.frozen = true
