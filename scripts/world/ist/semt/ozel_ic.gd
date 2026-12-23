extends RefCounted
## İç semtlerin yer örtüsü (S3): bostan tarhı, omca sırası, çayır, ıslak toprak. Yalnız çizim, düz yama; çarpışma ve yürünen yüzey aynı.
const DUNYA := "yok"                  # kurucu; oyunda ozel_ic_<semt>.gd dosyaları çağırır
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")
const Veri := preload("res://scripts/world/ist/semt/ozel_ic_veri.gd")
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")


## Köy çerçevesinin düz hâli: u = x, v = z, kıyı aranmaz
class Duz extends Koy.Cerceve:
	func _init() -> void:
		o = Vector2.ZERO
		u = Vector2(1, 0)
		v = Vector2(0, 1)
		hucre = 6.0

	func kiyi(_a: float) -> float:
		return 0.0


static func tek(ana: Node3D, ad: String) -> void:
	var t0 := Time.get_ticks_usec()
	var d: Dictionary = (Veri.IC[ad] as Dictionary).duplicate()
	var al := Rect2(d["alan"][0], d["v0"], d["alan"][1] - d["alan"][0], d["alan"][2] - d["v0"])
	d["yol_bos"] = _sokaklar(al)
	d["kalk"] = 0.03
	Koy._zemin(ana, Duz.new(), d)
	S3.isaretle(ana)
	for z in ana.find_children("*", "MeshInstance3D", true, false):       # zemin toplu renk işleyicisinden geçer (ozel_koy.gd'deki gibi)
		z.remove_meta("birlik_yok")
	print("S3IC %s sokak=%d ms=%.1f" % [ad, (d["yol_bos"] as Array).size(), (Time.get_ticks_usec() - t0) / 1000.0])


## Alana değen sokaklar: [[noktalar, genişlik]]; boşsa bile dizi dolu döner (gölgeli malzeme seçilsin)
static func _sokaklar(al: Rect2) -> Array:
	var o: Array = []
	if IstSehir.active != null and is_instance_valid(IstSehir.active) and IstSehir.active.sokak != null:
		for s: Dictionary in IstSehir.active.sokak.streets:
			for n in (s["pts"] as PackedVector2Array).size() - 1:
				if al.grow(4.0).intersects(Rect2(s["pts"][n], Vector2.ZERO).expand(s["pts"][n + 1]).grow(0.01)):
					o.append([s["pts"], float(s["w"])])
					break
	if o.is_empty():
		o.append([PackedVector2Array([Vector2(1e6, 1e6), Vector2(1e6, 1e6 + 1.0)]), 1.0])
	return o
