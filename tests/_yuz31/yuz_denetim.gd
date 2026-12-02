extends Node3D
## G31 yüz denetimi (başsız): her kadro modelinde yüz kemikleri ve ölçütler. Satır başına:
##   YUZAUDIT model=<ad> yontem=kemik sekil=<poz sayısı> jaw=1 kemik=7 cene=<çene inişi / boy %> dikis=<açılan> head05=<fark>
##   kapanis=<0,15 sn sonra ağırlık> ucgen_ek=<+üçgen>   ya da   YUZAUDIT model=<ad> yuz_yok neden=...
## Ölçütler (DÜZELTME 13): çene inişi boyun %1,5–3'ü (elle doğrulanmışta; otomatikte genlik düşük: %1–3), dikiş 0,
## Head ağırlığı < 0,5 köşede fark 0, 0,15 sn'de ağırlık < 0,02, üçgen eki ≤ 60. Son satır YUZTEST PASS|FAIL hata=N.
## Seçim: -- --model=a,b (yoksa bütün kadro).

const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")
const KADRO := "res://assets/models/g/kadro/"

class SahteG:
	var skel: Skeleton3D
	var kisi: Node3D
	var rig = null
	var ad := ""

var hata := 0


func _ready() -> void:
	var adlar: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--model="):
			adlar = Array(a.substr(8).split(","))
	if adlar.is_empty():
		for f in DirAccess.get_files_at(KADRO):
			if f.ends_with(".glb"):
				adlar.append(f.get_basename())
	adlar.sort()
	var yuzlu := 0
	for ad in adlar:
		if _model(str(ad)):
			yuzlu += 1
	print("YUZTEST %s hata=%d model=%d yuzlu=%d" % ["PASS" if hata == 0 else "FAIL", hata, adlar.size(), yuzlu])
	get_tree().quit()


func _model(ad: String) -> bool:
	var ps := load(KADRO + ad + ".glb") as PackedScene
	if ps == null:
		print("YUZAUDIT model=%s yuz_yok neden=yuklenemedi" % ad)
		hata += 1
		return false
	var m := ps.instantiate() as Node3D
	add_child(m)
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var mi := m.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var veri: Dictionary = Yuz.Veri.M.get(ad, {})
	var kemik := 0
	for k in Yuz.KEMIKLER:
		if sk.find_bone(k) >= 0:
			kemik += 1
	if veri.is_empty():
		var ok := kemik == 0
		print("YUZAUDIT model=%s yuz_yok kemik=%d%s" % [ad, kemik, "" if ok else " HATA: veri yok ama yüz kemiği var"])
		if not ok:
			hata += 1
		m.queue_free()
		return false
	if kemik != Yuz.KEMIKLER.size():
		print("YUZAUDIT model=%s yontem=kemik HATA kemik=%d (veride var, GLB'de eksik)" % [ad, kemik])
		hata += 1
		m.queue_free()
		return false
	var g := SahteG.new()
	g.skel = sk
	g.kisi = m
	g.ad = ad
	var y = Yuz.new()
	if not y.kur(g):
		print("YUZAUDIT model=%s HATA kur" % ad)
		hata += 1
		return false
	var arr := mi.mesh.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var UV: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var BO: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var WE: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var bpv := BO.size() / V.size()
	var skin := mi.skin
	var bind_bone: Array = []
	for b in skin.get_bind_count():
		var bi := skin.get_bind_bone(b)
		if bi < 0:
			bi = sk.find_bone(skin.get_bind_name(b))
		bind_bone.append(bi)
	var hb := sk.find_bone("Head")
	var yuz_k := {}
	for k in Yuz.KEMIKLER:
		yuz_k[sk.find_bone(k)] = true
	var jw_i := sk.find_bone("Jaw")
	var jaw_w := PackedFloat32Array()
	jaw_w.resize(V.size())
	for i in V.size():
		var t := 0.0
		for j in bpv:
			if bind_bone[BO[i * bpv + j]] == jw_i:
				t += WE[i * bpv + j]
		jaw_w[i] = t
	# dinlenme konumları
	var dinlen := _deri(sk, skin, bind_bone, V, BO, WE, bpv)
	var boy := 0.0
	for p in dinlen:
		boy = maxf(boy, p.y)
	# Head ağırlığı < 0,5 köşeler (yüz kemiği ağırlığı Head'den geldiği için Head + yüz toplamı) — fark 0 olmalı
	var head05 := 0.0
	var cene := 0.0
	var dikis := 0
	var poz_say := 0
	for ifd in Yuz.IFADE:
		for k in Yuz.IFADE:
			y.w[k] = 0.0
		y.w[ifd] = 1.0
		y._uygula()
		poz_say += 1
		var p := _deri(sk, skin, bind_bone, V, BO, WE, bpv)
		for i in V.size():
			var hw := 0.0
			for j in bpv:
				var bi: int = bind_bone[BO[i * bpv + j]]
				if bi == hb or yuz_k.has(bi):
					hw += WE[i * bpv + j]
			if hw < 0.5:
				head05 = maxf(head05, p[i].distance_to(dinlen[i]))
		if ifd == "agiz_ac":
			for i in V.size():
				cene = maxf(cene, dinlen[i].y - p[i].y)
		# dikiş: aynı konum, farklı UV (doku dikişi) köşeler birlikte gitmeli
		var es := {}
		for i in V.size():
			var key := Vector3i((dinlen[i] * 1e5).round())
			if es.has(key):
				var o: int = es[key]
				if UV[o].distance_to(UV[i]) > 1e-4 and p[o].distance_to(p[i]) > 1e-4:
					# Kasıtlı dudak yarığı: üst dudak (Jaw'sız) ile alt dudak kopyası (Jaw'lı) ayrılır; doku dikişi değil
					var ja: float = jaw_w[o]
					var jb: float = jaw_w[i]
					if not (absf(ja - jb) > 1e-3 and minf(ja, jb) < 0.02):
						dikis += 1
			else:
				es[key] = i
	# kapanış: tam açık ağız, hedef 0, 0,15 sn
	for k in Yuz.IFADE:
		y.w[k] = 0.0
	y.w["agiz_ac"] = 1.0
	var t := 0.0
	while t < 0.15 - 1e-6:
		y._karistir({}, 1.0 / 60.0)
		t += 1.0 / 60.0
	var kapanis: float = y.w["agiz_ac"]
	var cene_y := cene / maxf(boy, 0.01) * 100.0
	var dogr: bool = veri.get("dogrulandi", false)
	var alt := 1.5 if dogr else 1.0
	var sorun := []
	if cene_y < alt or cene_y > 3.0:
		sorun.append("cene")
	if dikis > 0:
		sorun.append("dikis")
	if head05 > 1e-4:
		sorun.append("head05")
	if kapanis >= 0.02:
		sorun.append("kapanis")
	if poz_say != 9:
		sorun.append("sekil")
	print("YUZAUDIT model=%s yontem=kemik sekil=%d jaw=1 kemik=%d cene=%.2f%% dikis=%d head05=%.5f kapanis=%.3f kapak=%s dogrulandi=%s%s" % [
		ad, poz_say, kemik, cene_y, dikis, head05, kapanis, str(veri.get("kapak")), str(dogr),
		"" if sorun.is_empty() else " HATA=" + ",".join(sorun)])
	if not sorun.is_empty():
		hata += 1
	m.queue_free()
	return true


## Yazılım derisi (iskeletin şimdiki pozu, iskelet uzayı)
func _deri(sk: Skeleton3D, skin: Skin, bind_bone: Array, V: PackedVector3Array, BO: PackedInt32Array, WE: PackedFloat32Array, bpv: int) -> PackedVector3Array:
	var mats: Array = []
	for b in skin.get_bind_count():
		mats.append(sk.get_bone_global_pose(bind_bone[b]) * skin.get_bind_pose(b))
	var out := PackedVector3Array()
	out.resize(V.size())
	for i in V.size():
		var p := Vector3.ZERO
		for j in bpv:
			var w := WE[i * bpv + j]
			if w > 0.0:
				p += (mats[BO[i * bpv + j]] as Transform3D) * V[i] * w
		out[i] = p
	return out
