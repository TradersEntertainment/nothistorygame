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
		(c as VisualInstance3D).layers = 0            # eski ağlar boş durur
	for t: String in ESLEME:
		for e: Array in ESLEME[t]:
			var ad: String = e[0]
			_oran[ad] = float(BOY[t]) / maxf(Kit.ag(ad, 0).get_aabb().size.y, 0.02)
			_tur[ad] = t
			var l: Array = []
			for k in 2:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = true                       # kit: örnek rengi BEYAZ, ton örnek verisinde; ikisinden biri eksikse yaprak kapkara çıkar
				mm.use_custom_data = true
				mm.mesh = Kit.ag(ad, k)
				var mi := MultiMeshInstance3D.new()
				mi.name = "Ortu_%s_k%d" % [ad, k]
				mi.multimesh = mm
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for a: String in ["no_walk", "no_bake", "birlik_yok"]:
					mi.set_meta(a, true)
				add_child(mi)
				l.append(mm)
			_agl[ad] = l


var _tur := {}                  # parça → eski tür
var _agl := {}                  # parça → [MultiMesh k0, k1]
const K0_M := 12.0
const ADIM := 20                # örnek başına sayı: 12 dönüşüm + 4 renk + 4 veri


## Hücre: parça → [örnekler (ADIM'lık, sıraya dizili), sıra]. Sıra < pay olan örnek çizilir (seyrelme), dizili olduğu için tek dilim
func _hucre_kur(k: Vector2i) -> Dictionary:
	var h: Dictionary = super(k)
	var o := {}
	for t: String in ESLEME:
		var a: PackedFloat32Array = h.get(t, PackedFloat32Array())
		var no: Array = range(a.size() / 17)
		no.sort_custom(func(x: int, y: int) -> bool: return a[x * 17 + 16] < a[y * 17 + 16])
		for i: int in no:
			var b := i * 17
			var hs := posmod(hash(Vector2(a[b + 3], a[b + 11])), 1000)
			var z := float(hs) / 1000.0
			var ad := ""
			for e: Array in ESLEME[t]:
				ad = e[0]
				z -= float(e[1])
				if z < 0.0:
					break
			var r: float = _oran[ad]
			for j: int in [0, 1, 2, 4, 5, 6, 8, 9, 10]:
				a[b + j] *= r
			if not o.has(ad):
				o[ad] = [PackedFloat32Array(), PackedFloat32Array()]
			o[ad][0].append_array(a.slice(b, b + 12))
			o[ad][0].append_array(PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 0.36 + 0.28 * float(hs * 7 % 1000) / 1000.0, 0.0, 0.0, 0.0]))
			o[ad][1].append(a[b + 16])
	return o


func _doldur(m: Vector2i) -> void:
	var buf := {}
	for ad: String in _agl:
		buf[ad] = [PackedFloat32Array(), PackedFloat32Array()]
	for k: Vector2i in _etkin:
		var h: Dictionary = _hucre.get(k, {})
		var dd := (Vector2(k - m)).length() * HUCRE
		var pay := 1.0 if dd < 13.0 else lerpf(0.3, 0.08, clampf((dd - 13.0) / 35.0, 0.0, 1.0))
		for ad: String in h:
			var c: int = (h[ad][1] as PackedFloat32Array).bsearch(pay if _tur[ad] == "ot" else minf(1.0, pay * 2.5))
			if c > 0:
				buf[ad][0 if dd < K0_M else 1].append_array((h[ad][0] as PackedFloat32Array).slice(0, c * ADIM))
	for ad: String in _agl:
		for i in 2:
			var mm: MultiMesh = _agl[ad][i]
			var b: PackedFloat32Array = buf[ad][i]
			mm.instance_count = 0
			mm.instance_count = b.size() / ADIM
			if not b.is_empty():
				mm.buffer = b
