extends RefCounted
## Eli dolacak kişinin uzun silahı (mızrak, sancak, sırık) yanına, yere saplanır; iş bitince eline döner. Bakanla kişinin arasına
## girmez: boş elin yanında ve kişinin biraz gerisinde durur (kişi sonradan bakana dönse de yüzünü ve uzattığı eşyayı kesmez).
## Kurulum: m = MizrakDik.kur(kisi, bakan, ayar) (silah yoksa null) · iş bitince m.al(). Ayarlar: VARSAYILAN.

const VARSAYILAN := {
	"ad": "Spear",               # silahın dirsek altındaki düğüm adı (Soldier/Person.equip)
	"yer": Vector3.INF,          # verilirse dünyada tam bu nokta (y: zemin); verilmezse bakana göre bulunur
	"yan": 0.58,                 # kişiden yana (m), boş elin tarafına
	"geri": 0.22,                # bakandan uzağa (m)
	"egim": 3.0,                 # derece (yer verilince: + batıya, − doğuya yatar)
	"dip": 0.4,                  # silah düğümünün alt ucuna uzaklığı (m)
	"gom": 0.05,                 # toprağa giren uç (m); taş zeminde 0
	"sure": 0.3,
}

var silah: Node3D
var _kisi: Node3D
var _el: Node3D                  # silahın eldeki ebeveyni
var _elde: Transform3D           # eldeki yeri
var _sure := 0.3


static func kur(kisi: Node3D, bakan: Node3D, a := {}) -> RefCounted:
	var el := kisi.get("_elbow_r") as Node3D
	var o := VARSAYILAN.merged(a, true)
	var sp := el.get_node_or_null(str(o["ad"])) as Node3D if el != null else null
	if sp == null:
		return null
	var m: RefCounted = (load("res://scripts/npc/mizrak_dik.gd") as GDScript).new()
	m._dik(kisi, bakan, el, sp, o)
	return m


func _dik(kisi: Node3D, bakan: Node3D, el: Node3D, sp: Node3D, o: Dictionary) -> void:
	silah = sp
	_kisi = kisi
	_el = el
	_elde = sp.transform
	_sure = o["sure"]
	var yer: Vector3 = o["yer"]
	var sag := Vector3.RIGHT
	var egim := float(o["egim"])
	if yer == Vector3.INF:
		var on := (bakan.global_position - kisi.global_position) if bakan != null else kisi.global_basis.z
		on.y = 0.0
		on = on.normalized() if on.length() > 0.01 else kisi.global_basis.z
		sag = Vector3.UP.cross(on)
		var kol: Node3D = kisi.rig.get("arm_r") if kisi.get("rig") != null else null
		var dolu := signf(kol.position.x) if kol != null and absf(kol.position.x) > 0.01 else 1.0      # eşyayı tutacak elin yanı
		egim *= dolu      # üst uç kişiden dışa yatar
		yer = kisi.global_position - sag * dolu * float(o["yan"]) - on * float(o["geri"])
	sp.reparent(kisi.get_parent(), true)
	var aci := Vector3(0.0, atan2(-sag.z, sag.x), deg_to_rad(egim))
	var tw := sp.create_tween().set_parallel()
	tw.tween_property(sp, "global_position", yer + Vector3(0, float(o["dip"]) - float(o["gom"]), 0), _sure).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sp, "quaternion", (sp.get_parent() as Node3D).global_basis.get_rotation_quaternion().inverse() * Quaternion.from_euler(aci), _sure)


## Silah yerden ele döner (tek karede ışınlanmaz)
func al() -> void:
	if not is_instance_valid(silah) or not is_instance_valid(_el):
		return
	silah.reparent(_el, true)
	var tw := silah.create_tween().set_parallel()
	tw.tween_property(silah, "position", _elde.origin, _sure).set_trans(Tween.TRANS_SINE)
	tw.tween_property(silah, "quaternion", _elde.basis.get_rotation_quaternion(), _sure)
