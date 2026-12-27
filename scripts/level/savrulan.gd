extends Node
## SAVRULAN: kopan taş, sepet, kalas, silah: verilen hızla savrulur, düşer, seker, yerde kalır (ya da suya batar). Hafif hesaptır, çarpışması
## yoktur: çok sayıda küçük parça içindir. Oyuncunun tekmeleyeceği tek iri eşya için level/esya_fizik.gd dusur.
##   const Savrulan := preload("res://scripts/level/savrulan.gd")
##   Savrulan.at(dugum, Vector3(1, 4, 3), {"zemin": yer_y, "yuk": 0.1})      # düğüm sahnede, çıkacağı yerde; hız m/sn (dünya)

const YERCEKIMI := 9.8
const AYAR := {
	"zemin": Callable(),            # (x, z) -> y (dünya); boşsa bölümün zemini, o da yoksa ışın (level/yer_sor.gd)
	"yuk": 0.1,                     # ortasının yerden yüksekliği: yarı kalınlığı (m)
	"eksen": Vector3.INF,           # dönme ekseni (boş: rastgele)
	"don": 6.0,                     # dönme hızı (radyan/sn)
	"sekme": Vector2(0.4, 0.25),    # yere değince kalan hız payı (yatay, dikey)
	"don_sekme": 0.4,               # her sekişte kalan dönme payı
	"dur": 2.5,                     # bundan yavaş inerken (m/sn) değerse durur
	"yatis": Vector2.INF,           # durunca (rotation.x, rotation.z); boşsa düştüğü gibi kalır
	"ses": "", "ses_db": -10.0, "ses_ton": 1.1,      # her sekişin sesi
	"bekle": 0.0,                   # kopmadan önce beklediği süre (sn)
	"su": -INF,                     # su yüzü (m): değince sıçratır, batar (silinir)
	"degdi": Callable(),            # (düğüm) -> void: durunca bir kez
}
const AD := "Savrulan"

var _liste: Array = []      # [düğüm, hız, eksen, dönme, ayar, bekle]


static func at(n: Node3D, hiz: Vector3, ayar := {}) -> void:
	var a := AYAR.merged(ayar, true)
	a["zemin"] = preload("res://scripts/level/yer_sor.gd").bic(a["zemin"])
	var ata := n.get_parent()
	var s := ata.get_node_or_null(AD)
	if s == null:
		s = new()
		s.name = AD
		ata.add_child(s)
	var eks: Vector3 = a["eksen"]
	if not eks.is_finite():
		eks = Vector3(randf(), randf(), randf() + 0.01)
	(s.get("_liste") as Array).append([n, hiz, eks.normalized(), float(a["don"]), a, float(a["bekle"])])
	s.set_process(true)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	for i in range(_liste.size() - 1, -1, -1):
		if not is_instance_valid(_liste[i][0]) or not _adim(_liste[i], dt):
			_liste.remove_at(i)
	if _liste.is_empty():
		set_process(false)


## Bir parçanın bir karesi; durduysa yanlış
func _adim(p: Array, dt: float) -> bool:
	if p[5] > 0.0:
		p[5] -= dt
		return true
	var n: Node3D = p[0]
	var a: Dictionary = p[4]
	if not n.is_inside_tree():
		return false
	p[1].y -= YERCEKIMI * dt
	var v: Vector3 = p[1]
	n.global_position += v * dt
	n.rotate(p[2], float(p[3]) * dt)
	if v.y >= 0.0:
		return true
	var yer := n.global_position
	if yer.y <= float(a["su"]):
		Vfx.splash(get_parent(), Vector3(yer.x, float(a["su"]) + 0.05, yer.z), 1.0)
		n.queue_free()
		return false
	var f: Callable = a["zemin"]
	var y := float(f.call(yer.x, yer.z)) if f.is_valid() else Unclip.floor_y(n, yer, 1.0, 60.0, true)
	if is_nan(y):
		return yer.y > -200.0      # altı boş: düşmeyi sürdürür
	y += float(a["yuk"])
	if yer.y > y:
		return true
	n.global_position.y = y
	if v.y > -float(a["dur"]):
		if (a["yatis"] as Vector2).is_finite():
			n.rotation = Vector3(a["yatis"].x, n.rotation.y, a["yatis"].y)
		if (a["degdi"] as Callable).is_valid():
			(a["degdi"] as Callable).call(n)
		return false
	if a["ses"] != "":
		Audio.sfx_at(a["ses"], n, float(a["ses_db"]), float(a["ses_ton"]))
	var pay: Vector2 = a["sekme"]
	p[1] = Vector3(v.x * pay.x, -v.y * pay.y, v.z * pay.x)
	p[3] *= float(a["don_sekme"])
	return true
