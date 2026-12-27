class_name KumOva
extends RefCounted
## KUM HAVUZU: ortak düz ova (D0 ölçüm sahnesinden çıkarıldı; asker_olcum.gd ve kum editörü kullanır).
##   KumOva.kur(sahne) -> {"gunes": DirectionalLight3D, "zemin": StaticBody3D, "ortam": WorldEnvironment}
## Gök (ProceduralSky), güneş (gölgeli, 160 m), 900 m levha "Ova" (oyunun ortak zemin malzemesi, ordugâh yöresi; köşe
## rengi olmayan levhada ipucu rengi 5f6e36), çarpışma WorldBoundaryShape3D. Zemin.yore("ordugah", sahne): sahne ağaçtan
## çıkınca yöre geri alınır. Sahneye eklenen WorldEnvironment/DirectionalLight3D'ye ortak görünüm (Look) kendiliğinden
## uygulanır (ertelenmiş: kare almadan önce en az 2 kare beklenir).

## Ayarlar (kur'un ikinci bağımsız değişkeni; hepsi isteğe bağlı): "ortam": false → gök, güneş, WorldEnvironment eklenmez ve ortak
## zemin paleti değişmez (başka bir sahnenin içine kurulurken: Büro); "sinir": Vector2(en, boy) → levha ve çarpışması yalnız bu
## dikdörtgen (sınırsız düzlem yerine kutu); "yore", "ipucu": zemin görünüşü.

const Zemin := preload("res://scripts/level/zemin.gd")
const BOYUT := 900.0
const IPUCU := Color("5f6e36")


static func kur(sahne: Node3D, ayar := {}) -> Dictionary:
	var out := {"gunes": null, "ortam": null, "zemin": null}
	if ayar.get("ortam", true):
		out.merge(gok(sahne), true)
	out["zemin"] = levha(sahne, ayar)
	return out


## Gök ve güneş
static func gok(sahne: Node3D) -> Dictionary:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4f86c6")
	sm.sky_horizon_color = Color("cfd6d8")
	sm.ground_horizon_color = Color("a99f80")
	sm.ground_bottom_color = Color("6e6650")
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	var we := WorldEnvironment.new()
	we.environment = env
	sahne.add_child(we)
	var gunes := DirectionalLight3D.new()
	gunes.light_color = Color("ffe6bd")
	gunes.light_energy = 1.2
	gunes.rotation_degrees = Vector3(-46, -38, 0)
	gunes.shadow_enabled = true
	gunes.directional_shadow_max_distance = 160.0
	sahne.add_child(gunes)
	return {"gunes": gunes, "ortam": we}


## Ova: oyunun ortak zemin malzemesi (ordugâh yöresi); çarpışmalı (Unclip ve yere oturma buradan okur)
static func levha(sahne: Node3D, ayar := {}) -> StaticBody3D:
	var yore := String(ayar.get("yore", "ordugah"))
	var sinir: Vector2 = ayar.get("sinir", Vector2.ZERO)
	if ayar.get("ortam", true):
		Zemin.yore(yore, sahne)
	var g := StaticBody3D.new()
	g.name = "Ova"
	var gm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = sinir if sinir != Vector2.ZERO else Vector2(BOYUT, BOYUT)
	pm.subdivide_width = 24
	pm.subdivide_depth = 24
	gm.mesh = pm
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(gm)
	# Köşe rengi olmayan levhada gölgelendirici ipucu rengiyle çalışır (yoksa beyaz: kum/çakıl tonuna kaçıyordu)
	Zemin.kutu_zemin(gm, ayar.get("ipucu", IPUCU), yore, {"cignenme": 0.25})
	var cs := CollisionShape3D.new()
	if sinir != Vector2.ZERO:
		var bs := BoxShape3D.new()
		bs.size = Vector3(sinir.x, 2.0, sinir.y)
		cs.shape = bs
		cs.position.y = -1.0
	else:
		cs.shape = WorldBoundaryShape3D.new()
	g.add_child(cs)
	sahne.add_child(g)
	return g
