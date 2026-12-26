extends Node3D
## Küçük topun ağaç yatağı (15. yüzyıl): iki kızak kirişi, üstünde kalın yanaklar, muylu iki dayak arasındaki yuvada ve iple bağlı,
## kuyruğun altında takoz; namlu kalkıp indikçe takoz kendiliğinden sürülür.
## Kur: TopYatagi.kur(top, namlu, {"muylu_z": 0.475}) — namlu, muylunun ekseninde dönen düğüm (top'un çocuğu, yatağın tabanı y = 0)
## Ayar: muylu_z (milin namlu yerelindeki z'si) · kuyruk (namlu kuyruğunun altı, namlu yerelinde) · renk, koyu, ip (renkler) ·
##      olcek (namlu 1,84 m'den büyükse yatak da o oranda büyür ve muylunun altına kendisi oturur; EsyaModel.top_kucuk bunu verir) ·
##      namluya "Falya" düğümü de konur: fitilin değdiği deliğin ağzı (CannonCrew.falya, FitilCubugu "aim") ·
##      eskiyi_kaldir (top'un namludan başka çocukları silinir) · MUYLU_Y dışında duran namlu için yatak o kadar yükselir

const Mutfak := preload("res://scripts/level/mutfak.gd")
const MUYLU_Z0 := -0.275      # milin yatağın ortasına göre yeri
const MUYLU_Y := 0.7           # milin tabandan yüksekliği: ölçüler buna göre
const FALYA := Vector3(0, 0.178, 0.745)      # fitil deliğinin ağzı, muylu ekseninden (olcek 1; esya_top_namlu_kucuk'tan ölçüldü)
const MESE := Color("5e4630")
const KOYU := Color("4c3826")
const IP_RENK := Color("9a8052")
const TAKOZ_ARKA := Vector3(0, 0.468, 0.84)      # takozun oturduğu arka kiriş
const IP_YOLU := [Vector2(0.224, 0.42), Vector2(0.222, 0.66), Vector2(0.236, 0.752), Vector2(0.287, 0.764), Vector2(0.342, 0.75),
	Vector2(0.353, 0.64), Vector2(0.353, 0.42), Vector2(0.346, 0.212), Vector2(0.23, 0.212)]      # yanağı saran ipin kesiti

var namlu: Node3D
var kuyruk := Vector3(0, -0.186, 0.745)
var _takoz: Node3D


static func kur(top: Node3D, p_namlu: Node3D, ayar := {}) -> Node3D:
	var n: Node3D = load("res://scripts/level/top_yatagi.gd").new()
	n.name = "TopYatagi"
	n.namlu = p_namlu
	n.kuyruk = ayar.get("kuyruk", Vector3(0, -0.186, float(ayar.get("muylu_z", 0.475)) + 0.27))
	if ayar.get("eskiyi_kaldir", false):
		for c in top.get_children():
			if c != p_namlu:
				c.queue_free()
	top.add_child(n)
	if ayar.has("olcek"):
		var o: float = ayar["olcek"]
		n.scale = Vector3.ONE * o
		n.kuyruk = Vector3(0, -0.186, 0.745) * o
		if not p_namlu.has_node("Falya"):
			var f := Node3D.new()
			f.name = "Falya"
			f.position = FALYA * o
			p_namlu.add_child(f)
		n.position = p_namlu.position - Vector3(0, MUYLU_Y, MUYLU_Z0) * o
		n._yap(MUYLU_Z0, ayar.get("renk", MESE), ayar.get("koyu", KOYU), ayar.get("ip", IP_RENK))
		return n
	n.position.y = p_namlu.position.y - MUYLU_Y
	n._yap(p_namlu.position.z, ayar.get("renk", MESE), ayar.get("koyu", KOYU), ayar.get("ip", IP_RENK))
	return n


func _yap(z: float, mese: Color, koyu: Color, ip_renk: Color) -> void:
	var l: Array = []
	for s: float in [-1.0, 1.0]:
		l.append([Vector3(0.17, 0.2, 2.1), Vector3(s * 0.295, 0.1, -0.03), koyu, Vector3(0, s * 0.4, 0)])
		l.append([Vector3(0.105, 0.25, 1.74), Vector3(s * 0.288, 0.32, -0.03), mese, Vector3(0, 0, s * 0.6)])
		l.append([Vector3(0.1, 0.205, 1.4), Vector3(s * 0.287, 0.538, -0.1), mese.lightened(0.05), Vector3.ZERO])
		# Muylu yuvası: önünde ve ardında dayak
		l.append([Vector3(0.1, 0.14, 0.32), Vector3(s * 0.287, 0.709, z - 0.055 - 0.16), mese.darkened(0.06), Vector3(0, 0, 0)])
		l.append([Vector3(0.1, 0.15, 0.4), Vector3(s * 0.287, 0.713, z + 0.055 + 0.2), mese, Vector3(0, 0, 0)])
	for q: Array in [[-0.84, 0.0], [-0.1, 1.0], [0.72, -1.0]]:
		l.append([Vector3(0.94, 0.12, 0.17), Vector3(0, 0.165, q[0]), koyu.lightened(0.04), Vector3(0, q[1], 0)])
	l.append([Vector3(0.52, 0.12, 0.17), Vector3(0, 0.36, 0.78), koyu, Vector3.ZERO])
	Mutfak.kalaslar(self, l)
	# Mil yuvasına iple bağlı: ip milin üstünden geçer, yanağı sarar
	for s: float in [-1.0, 1.0]:
		var ip: Array = []
		for t in 3:
			var zz := z - 0.028 + t * 0.026
			for n: Vector2 in IP_YOLU:
				ip.append(Vector3(s * n.x, n.y, zz))
		Stage.rope_to(Stage.rope(self, Vector3.ZERO, Vector3.UP, 0.0, 0.012, ip_renk), ip)
	_takoz = Node3D.new()
	add_child(_takoz)
	Mutfak.kalaslar(_takoz, [[Vector3(0.19, 0.085, 0.5), Vector3(0, 0, 0), mese.lightened(0.1), Vector3.ZERO]])
	takoz_yerles()


func _process(_dt: float) -> void:
	takoz_yerles()


## Takozun ucu namlu kuyruğunun altında, gerisi arka kirişte
func takoz_yerles() -> void:
	if not is_instance_valid(_takoz) or not is_instance_valid(namlu):
		return
	var uc := to_local(namlu.to_global(kuyruk))
	uc = Vector3(0, uc.y - 0.05, uc.z)
	_takoz.transform = Transform3D(Basis.looking_at((uc - TAKOZ_ARKA).normalized(), Vector3.UP), uc + (TAKOZ_ARKA - uc).normalized() * 0.2)
