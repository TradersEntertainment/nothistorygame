extends RefCounted
## SIRTTAKİ SADAK (ortak parça): `Sadak.tak(kisi)` okçunun sırtına oklu deri sadağı takar. Sadak giydirilmiş modelin göğüs
## kemiğine bağlıdır: koşarken, eğilirken, dönerken sırtla birlikte gider. (2. bölümün okçularında sadak kişinin kökünde duran bir
## silindirle dört kutuydu: öne eğilip koşan erin göğsünün önünde ayrı bir tahta gibi kalıyordu.)
## Modelinde sadak işli olana (osm_okcu, biz_okcu) ikinci sadak takılmaz. Model giyilene dek bekler; hiç giyilmezse bebeğin gövdesine takar.

const EsyaModel := preload("res://scripts/player/esya_model.gd")
const Durus := preload("res://scripts/npc/g_deri_durus.gd")
const AD := "silah/silah_sadak"
const ISLI := ["osm_okcu", "biz_okcu", "biz_okcu2"]
const BOY := 0.56               # m: dipten tüylere
const KALIN := 0.17             # m: ağzının eni
const YER := 0.78              # sadağın ortası (baş kemiğinin yüksekliğine oranla)
const YANA := 0.026             # sağa kayıklığı (aynı oran)
const YATIK := 24.0             # derece: ağzı sağ omuza yatar


static func tak(kisi: Node3D) -> void:
	if kisi == null or kisi.has_meta("sadak") or not EsyaModel.var_mi(AD):
		return
	kisi.set_meta("sadak", true)
	var gd := kisi.get_node_or_null("GDeri")
	while gd != null and not gd.giyili():
		if not kisi.is_inside_tree():
			return
		await kisi.get_tree().process_frame
		if not is_instance_valid(kisi):
			return
		if not is_instance_valid(gd) or gd.is_queued_for_deletion():
			gd = null
	if gd == null:
		var rg = kisi.get("rig")
		if rg != null and rg.body != null:
			rg.body.add_child(_kur(1.0, Vector3(0.04, 1.2, -0.3), Vector3.BACK))
		return
	if String(gd.ad) in ISLI:
		return
	var sk: Skeleton3D = gd.skel
	var b := sk.find_bone("Spine02")
	var k := sk.find_bone("Hip")
	if b < 0 or k < 0:
		return
	var on := Vector3.ZERO
	for y: String in ["L_", "R_"]:
		on += sk.get_bone_global_rest(sk.find_bone(y + "ToeBase")).origin - sk.get_bone_global_rest(sk.find_bone(y + "Foot")).origin
	on.y = 0.0
	on = on.normalized()
	var olcek := maxf(0.01, sk.global_basis.get_scale().y)      # iskelet birimi → m
	var kalca := sk.get_bone_global_rest(k).origin
	var bas := sk.get_bone_global_rest(sk.find_bone("Head")).origin.y
	var derin := Durus.derin(sk, String(gd.ad)).x
	if derin <= 0.0:
		derin = 0.095 * bas
	var orta := Vector3(kalca.x, 0.0, kalca.z) - on * (derin + KALIN * 0.36 / olcek) + on.cross(Vector3.UP) * YANA * bas + Vector3(0, YER * bas, 0)
	var ba := BoneAttachment3D.new()
	ba.name = "Sadak"
	ba.bone_name = "Spine02"
	sk.add_child(ba)
	var ic := Node3D.new()
	ic.transform = sk.get_bone_global_rest(b).affine_inverse()
	ba.add_child(ic)
	ic.add_child(_kur(olcek, orta, on))


## on: kişinin baktığı yön; sadak sırtına paralel, ağzı sağ omza yatık
static func _kur(olcek: float, orta: Vector3, on: Vector3) -> Node3D:
	var s := Vector3(KALIN, BOY, KALIN * 0.85) / olcek
	var n := EsyaModel.kur(AD, AABB(-s * 0.5, s), {"ana": "y"})
	n.transform = Transform3D(Basis(on, deg_to_rad(YATIK)) * Basis(Vector3.UP.cross(on), Vector3.UP, on), orta)
	return n
