extends RefCounted
## GÖZ ÖNÜ: sahnenin anlattığı kişi (vurulacak asker, haberci, düşen) olaydan önce oyuncunun kadrajına yürür; olay oyuncunun
##   arkasında ya da yanında olup gitmez.
## Kurulum: GozOnu.getir(kisi, player, {"bak": nokta, "zemin": f})   (await isteğe bağlı: varınca döner); bitince GozOnu.birak(kisi)
## Ayarlar: AYAR tablosu. "goz_onu" metası durdukça kişiyi başka bir döngü yürütmesin (iki yürüyüş bir gövdeyi çekiştirir).

const YerSor := preload("res://scripts/level/yer_sor.gd")
const AYAR := {
	"bak": Vector3.INF,       # oyuncunun o sırada bakacağı yer; boşsa şimdi baktığı yön
	"onde": 2.1, "yan": 0.95,      # oyuncudan öne ve yana (m); kişi hangi yandaysa o yana
	"hiz": 4.0,
	"zemin": Callable(),      # (x, z) -> y; boşsa bölümün zemini
	"sinir": Callable(),      # (Vector3) -> Vector3: varılacak yeri kırpar (düşman hattı, uçurum)
	"yuz": Vector3.INF,       # varınca bakacağı yer; boşsa "bak"
}
const BEKLE := 0.8            # süren yürüyüşünün bitmesi en çok bu kadar beklenir (sn)


static func getir(kisi: Node3D, p: Player, degis := {}) -> bool:
	var a := AYAR.merged(degis, true)
	kisi.set_meta("goz_onu", true)
	var t := 0.0
	while (kisi.has_meta("stage_walk") or kisi.has_meta("geri_yuru")) and t < BEKLE:
		await kisi.get_tree().process_frame
		if not is_instance_valid(kisi) or not kisi.is_inside_tree():
			return false
		t += kisi.get_process_delta_time()
	var q := yer(kisi, p, a)
	var f := YerSor.bic(a["zemin"])
	if not f.is_valid():
		var y := kisi.global_position.y
		f = func(_x: float, _z: float) -> float: return y
	var yuz: Vector3 = a["yuz"] if a["yuz"] != Vector3.INF else a["bak"]
	await Stage.walk_on_ground(kisi, q, f, float(a["hiz"]), yuz)
	return is_instance_valid(kisi) and gorunur(p, kisi)


static func birak(kisi: Node3D) -> void:
	if is_instance_valid(kisi):
		kisi.remove_meta("goz_onu")


## Kişinin duracağı yer: oyuncunun bakacağı yönde, önünde ve kişinin geldiği yanda
static func yer(kisi: Node3D, p: Player, a: Dictionary) -> Vector3:
	var o := p.global_position
	var d: Vector3 = (a["bak"] - o) if a["bak"] != Vector3.INF else -p.global_basis.z
	d.y = 0.0
	d = d.normalized() if d.length() > 0.05 else -p.global_basis.z
	var sag := d.cross(Vector3.UP).normalized()
	var s := 1.0 if (kisi.global_position - o).dot(sag) >= 0.0 else -1.0
	var q := o + d * float(a["onde"]) + sag * s * float(a["yan"])
	var k: Callable = a["sinir"]
	return k.call(q) if k.is_valid() else q


static func gorunur(p: Player, kisi: Node3D, boy := 1.0) -> bool:
	return p.camera != null and p.camera.is_position_in_frustum(kisi.global_position + Vector3(0, boy, 0))
