extends Ladder
## İÇ MERDİVEN: savunanların, surun ovadan görünmeyen iç yüzünden sur yoluna çıktığı merdiven (26 ve 20; yeni set).
## Oyuncu W ile çıkar, tepede E ile yeniden tutunup iner (Ladder.inilir); dibinde yandan gelen E ile tutunur.
##   const IcMerdiven := preload("res://scripts/level/ic_merdiven.gd")
##   var m := await IcMerdiven.kur(self, sur, x, _visible_floor)      # fizik kurulduktan sonra
##   IcMerdiven.tutun(m, player)

const PATH := "res://scripts/level/ic_merdiven.gd"
const Mutfak := preload("res://scripts/level/mutfak.gd")

## Tepe çıkışı sur yolunun zemini (Ladder.top_exit iç korkuluğun üstünü verirdi)
var cikis := Vector3.INF


func _init(p_height := 6.0, p_tilt := 15.0, p_color := Color("6a4a2c")) -> void:
	super(p_height, p_tilt, p_color)


func top_exit() -> Vector3:
	return cikis if cikis != Vector3.INF else super()


## zemin: Callable(Vector3) -> float (NAN: bulunamadı); ayak eteğin üstüne basar. Etkileşimler: "ic_merdiven" (tepe),
## "ic_merdiven_alt" (dip).
static func kur(sahne: Node3D, sur: SurSet, ix: float, zemin: Callable) -> Ladder:
	for i in 3:
		await sahne.get_tree().physics_frame
	var egim := 13.0
	var tepe_y := sur.dis_yol_y() + 1.55
	var z0 := sur.dis_sur_z0() - 0.14
	var ayak := Vector3(ix, 0.0, z0 - tepe_y * tan(deg_to_rad(egim)))
	var fy: float = zemin.call(ayak + Vector3(0, 0.6, 0))
	ayak.y = fy if not is_nan(fy) else 0.0
	ayak.z = z0 - (tepe_y - ayak.y) * tan(deg_to_rad(egim))
	var m: Ladder = load(PATH).new((tepe_y - ayak.y) / cos(deg_to_rad(egim)), egim, Color("7a5634"))
	m.set("cikis", Vector3(ix, sur.dis_yol_y() + 0.05, sur.dis_yol_z()))
	m.inilir = true
	m.position = ayak
	m.rotation.y = PI
	sahne.add_child(m)
	# Kutuların tepesi göz hizasının altında: dibine kadar gelenin gözü kutunun İÇİNDE kalıyor, ışın değmiyor, istem çıkmıyordu
	Props.interactable(sahne, "ic_merdiven", Vector3(1.7, 1.25, 1.2), Vector3(ix, sur.dis_yol_y() + 0.64, sur.dis_yol_ic_z()))
	Props.interactable(sahne, "ic_merdiven_alt", Vector3(1.1, 1.35, 0.9), ayak + Vector3(0, 0.7, 0.1))
	return m


## İki eli dolu (fıçı, kalas, yaralı) kişi merdivene tutunmaz: yük varken kapalı
static func elde_yuk(l: Ladder, dolu: bool) -> void:
	if l == null or dolu != l.is_in_group("ladder"):
		return
	if dolu:
		l.remove_from_group("ladder")
	else:
		l.add_to_group("ladder")


## İnişin işareti: tepedeyken tutunulan yer, merdivendeyken dip (tutunduktan sonra işaret yukarıda kalıyordu)
static func inis_yeri(l: Ladder, sur: SurSet, player: Player) -> Vector3:
	if player.ladder != null:
		return l.point_at(0.4)
	return Vector3(l.global_position.x, sur.dis_yol_y() + 0.75, sur.dis_yol_ic_z())


## Mazgal açıklığının dibine tahta basamak (tüfekle ovaya bakan dişin ardında kalmasın); meta "ust": basılan nokta
## h: yüksekliği; 0,6'dan yüksekse önüne yarı boyda bir ön basamak gelir (sur dibine dik bakılan yer)
static func basamak(sahne: Node3D, sur: SurSet, at: Vector3, h := 0.45) -> Node3D:
	var n := Node3D.new()
	sahne.add_child(n)
	var on_z := sur.dis_yol_on_z()
	var c := Vector3(at.x, sur.dis_yol_y(), on_z - 0.12)
	var body := Props.solid(n, Vector3(1.3, h, 0.9), c + Vector3(0, h * 0.5, 0), Color("8a6a44"))
	body.get_child(0).visible = false
	var wood := Color("8a6a44")
	var dark := Color("6a4a2c")
	var kl: Array = []      # damarlı kalaslar, tek çizim (on ayrı düz kutuydu)
	for k in 4:
		kl.append([Mutfak.kalas_xf(Vector3(1.3 - 0.04 * (k % 3), 0.045, 0.2), c + Vector3(0.01 * (k % 2), h - 0.0225, -0.33 + k * 0.22)), wood.darkened(0.08 * ((k * 3) % 4))])
	for sx: float in [-0.5, 0.5]:
		kl.append([Mutfak.kalas_xf(Vector3(0.09, 0.08, 0.86), c + Vector3(sx, h - 0.085, 0)), dark])
		for sz: float in [-0.36, 0.36]:
			kl.append([Mutfak.kalas_xf(Vector3(0.08, h - 0.12, 0.08), c + Vector3(sx, (h - 0.12) * 0.5, sz)), dark])
	if h > 0.6:
		var on := c + Vector3(0, 0, -0.63)
		Props.solid(n, Vector3(1.1, h * 0.5, 0.32), on + Vector3(0, h * 0.25, 0), wood).get_child(0).visible = false
		for k in 2:
			kl.append([Mutfak.kalas_xf(Vector3(1.12 - 0.05 * k, 0.045, 0.16), on + Vector3(0, h * 0.5 - 0.0225, -0.08 + k * 0.165)), wood.darkened(0.05 + 0.1 * k)])
		for sx: float in [-0.46, 0.46]:
			kl.append([Mutfak.kalas_xf(Vector3(0.07, h * 0.5 - 0.045, 0.26), on + Vector3(sx, h * 0.25 - 0.02, 0)), dark])
	Mutfak.kalaslar(n, kl)
	n.set_meta("ust", Vector3(at.x, sur.dis_yol_y() + h + 0.05, on_z - 0.05))
	return n


## Dibinde E: yandan gelen oyuncu da tutunur (yalnız önünden yürüyünce tutunuyordu). W çıkarır.
static func tutun(l: Ladder, player: Player) -> void:
	var goz := player.camera.global_position
	player.ladder = l
	player.ladder_side = 0.0
	player._ladder_t = 0.3
	player.velocity = Vector3.ZERO
	player.global_position = l.point_at(0.3) + l.front_dir() * 0.42
	player.his.kamera_yetis(goz)
	player.face(l.point_at(2.4))
