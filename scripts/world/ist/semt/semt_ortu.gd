extends "res://scripts/level/zemin.gd".Ortu
## Kameranın çevresine akan yer örtüsünün semt hâli (şehir dalgası, yazan S1). class_name YOK.
##
## Yerleşim (hücre, tohum, seyrelme, "tut" süzgeci) zemin.gd Ortu'nun kendisidir; yalnız ağlar P9 otuna ve P5 taşına döner, G-model
## örtü ve su birikintisi kurulmaz. Arazi gibi bütün v2 dünyasında geçerlidir (semt_zemin.gd ile aynı kural).
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
## Eski tür → [parça, pay]; boy oranı kurulurken ölçülür
const ESLEME := {
	"ot": [["ot_a_a", 0.32], ["ot_b_a", 0.24], ["ot_c_a", 0.20], ["ot_d_a", 0.16], ["balliba_a", 0.08]],
	"papatya": [["papatya_a", 1.0]],
	"gelincik": [["gelincik_a", 1.0]],
	"dal": [["ot_kuru_a", 1.0]],
	"tas": [["esya_tas_d", 0.4], ["esya_tas_e", 0.3], ["esya_tas_f", 0.3]],
}
const BOY := {"ot": 0.30, "papatya": 0.30, "gelincik": 0.36, "dal": 0.30, "tas": 0.16}      # örnek ölçeği 1 iken istenen boy (m)

var _oran := {}                 # parça → ağın boyunu BOY'a getiren çarpan


static func acik() -> bool:
	if not Bayrak.var_mi():
		return false
	for t: String in ESLEME:
		for e: Array in ESLEME[t]:
			if not Kit.var_mi(e[0]):
				return false
	return true


## zemin.gd ortu_ekle ile aynı imza
static func ortu_ekle(ebeveyn: Node3D, a: Rect2, yuk: Callable, rnk := Callable(), ay := {}) -> Node3D:
	var o: Node3D = load("res://scripts/world/ist/semt/semt_ortu.gd").new()
	o.name = "ZeminOrtu"
	o.set("alan", a)
	o.set("yukseklik", yuk)
	o.set("renk", rnk)
	o.set("ayar", ay)
	ebeveyn.add_child(o)
	return o


func _ready() -> void:
	ayar["model"] = 0.0
	super()
	for c in get_children():
		(c as VisualInstance3D).layers = 0            # eski ağlar boş durur (_doldur onları da yazar)
	for t: String in ESLEME:
		for e: Array in ESLEME[t]:
			var ad: String = e[0]
			var m := Kit.ag(ad, 0)
			_oran[ad] = float(BOY[t]) / maxf(m.get_aabb().size.y, 0.02)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = m
			var mi := MultiMeshInstance3D.new()
			mi.name = "Ortu_" + ad
			mi.multimesh = mm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for a: String in ["no_walk", "no_bake", "birlik_yok"]:
				mi.set_meta(a, true)
			add_child(mi)
			_mmm[ad] = [mm]
			_mtur.append(ad)


func _hucre_kur(k: Vector2i) -> Dictionary:
	var h: Dictionary = super(k)
	for t: String in ESLEME:
		var a: PackedFloat32Array = h.get(t, PackedFloat32Array())
		h[t] = PackedFloat32Array()
		for i in a.size() / 17:
			var o := i * 17
			var z := float(posmod(hash(Vector2(a[o + 3], a[o + 11])), 1000)) / 1000.0
			var ad := ""
			for e: Array in ESLEME[t]:
				ad = e[0]
				z -= float(e[1])
				if z < 0.0:
					break
			var r: float = _oran[ad]
			for j: int in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
				a[o + j] *= r
			for j in 4:
				a[o + 12 + j] = 1.0                        # köşe rengi kitte ışık verisidir: örnek rengi beyaz
			var b: PackedFloat32Array = h.get(ad, PackedFloat32Array())
			b.append_array(a.slice(o, o + 17))
			h[ad] = b
	h["birikinti"] = PackedFloat32Array()
	return h
