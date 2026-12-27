extends Node3D
## G31 yüz denetimi (başsız): her kadro modelinde yüz kemikleri ve ölçütler. Satır başına:
##   YUZAUDIT model=<ad> yontem=kemik sekil=<poz sayısı> jaw=1 kemik=7 cene=<çene inişi / boy %> dikis=<açılan> head05=<fark>
##   kapanis=<0,15 sn sonra ağırlık> ucgen_ek=<+üçgen> perde=<köşe> perde_kayma=<ipd> renk=<0|1>
##   ya da   YUZAUDIT model=<ad> yuz_yok neden=...
## Ölçütler (G31b, bilinçli değişiklik DÜZELTME 7/13): tam açık çene inişi boyun %1,2–1,6'sı (elle doğrulanmışta; otomatikte
## ≥ %0,8; dar ağızda — dudak sınırı 0,45 × dudak genişliği bağlayıcı — alt sınır %0,6), dikiş 0, Head ağırlığı < 0,5
## köşede fark 0, 0,15 sn'de ağırlık < 0,02, üçgen eki ≤ 600 (G31b: ağız içi cebi, diş, kavisli kapak; G33c: dudak rulosu, diş yayı, şablon dudak halkası).
## Perde (DÜZELTME 2): COLOR_0 alfasıyla etiketli perde kenar köşesi kaynak dudak köşesine (aynı ağırlık, dinlenmede en
## yakın) göre 9 pozda en çok 0,08 ipd kayar. COLOR_0 var ve malzeme köşe rengini kullanıyor (renk=1).
## Verisi olmayan model hata (Veri.YUZ_YOK'taki bilinçli yüzsüzler hariç). POZ tablosu = tools/yuz/sayfa.py POZ.
## G31c: UV2 (gece emisyonu, TEXCOORD_1) korunmuş (uv2=1) ve kontur maskesi (COLOR_0 alfası 0–200) var (maske > 0);
## perde kaynağı "etiketsiz" = alfa 250–254 dışı.
## Son satır YUZTEST PASS|FAIL hata=N.
## Seçim: -- --model=a,b (yoksa bütün kadro).
## G35 (ek dal, ölçüt aynı): ağzı yamalı modelde (GLB'de "Agiz35" ağı) eski cep ve alfa-254 perdesi yoktur; aynı soru yamada
## sorulur: ağız boşluğunun ilk halkası dudağın iç kenarından 13 karışım şeklinin hepsinde (şekil 1 + kendi çenesi) en çok
## 0,08 ipd açılır. Karışım şekli dizilerini --headless çizicisi tutmaz: orada aynı ağ doğrudan kaynak GLB'den okunur (CI
## başsız koşar). İki yoldan da okunamayan yama ölçülmemiş sayılır ve GEÇMEZ (perde_yama hatası).

const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")
const KADRO := "res://assets/models/g/kadro/"
const Yama := preload("res://scripts/npc/g_deri_yuz_yama.gd")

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
	# POZ tablosu iki yerde (g_deri_yuz.gd ve tools/yuz/sayfa.py): eşit olmalı (DÜZELTME 18)
	if str(Yuz.POZ) != str(Yuz.Veri.POZ_PY):
		print("YUZAUDIT HATA POZ tablosu tools/yuz/sayfa.py ile farklı")
		hata += 1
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
		var ok := kemik == 0 and Yuz.Veri.YUZ_YOK.has(ad)
		print("YUZAUDIT model=%s yuz_yok kemik=%d neden=%s%s" % [ad, kemik, str(Yuz.Veri.YUZ_YOK.get(ad, "")),
			"" if ok else (" HATA: veri yok ama yüz kemiği var" if kemik > 0 else " HATA: yüz verisi yok (araçtan geçmemiş)")])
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
	# 0.99.138: oyundaki konuşma sınırı (Yuz.AGIZ_SINIR) dışında: verinin tam açıklığı ölçülür; sınır aşağıda ayrıca
	y.sinirsiz = true
	var arr := mi.mesh.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var UV: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var BO: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var WE: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var CO = arr[Mesh.ARRAY_COLOR]
	var bpv := BO.size() / V.size()
	# köşe rengi: dizi var mı, malzeme kullanıyor mu (GDeri malzemesi gibi: içe aktarıcı ya da g_deri.gd açar)
	var renk := 0
	if CO is PackedColorArray and (CO as PackedColorArray).size() == V.size():
		renk = 1
	# G31c (DÜZELTME 5): gece emisyonu UV2'den — içe aktarmada TEXCOORD_1 korunmalı; kontur maskesi (alfa 0–200) ön yüzde
	var UV2 = arr[Mesh.ARRAY_TEX_UV2]
	var uv2 := 1 if (UV2 is PackedVector2Array and (UV2 as PackedVector2Array).size() == V.size()) else 0
	var maske := 0
	if renk == 1:
		for c: Color in (CO as PackedColorArray):
			if roundi(c.a * 255.0) <= 200:
				maske += 1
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
	# perde kenar köşeleri (alfa 254) ve kaynakları (aynı kemik/ağırlık, etiketsiz, dinlenmede en yakın)
	var perde: Array = []
	var kaynak: Array = []
	if renk == 1:
		var C: PackedColorArray = CO
		for i in V.size():
			if absi(roundi(C[i].a * 255.0) - 254) == 0:
				var en := -1
				var ed := 1e9
				for j in V.size():
					var aj := roundi(C[j].a * 255.0)
					if aj >= 250 and aj <= 254:       # G31c: etiketsiz = deri (255 ya da 0–200 kontur maskesi)
						continue
					var esit := true
					for k in bpv:
						if BO[i * bpv + k] != BO[j * bpv + k] or absf(WE[i * bpv + k] - WE[j * bpv + k]) > 2e-3:
							esit = false
							break
					if not esit:
						continue
					var d := dinlen_on(V, i, j)
					if d < ed:
						ed = d
						en = j
				perde.append(i)
				kaynak.append(en)
	var ipd_s: float = float(veri.get("ipd", 0.03))
	var kayma := 0.0
	var head05 := 0.0
	var cene := 0.0
	var cene_s := 0.0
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
			# Oyundaki sınırla (konuşma): çene inişi sınır oranında (Fable: tam açık ağız iri; dar ağızda köşe temiz)
			y.sinirsiz = false
			y._uygula()
			var p_s := _deri(sk, skin, bind_bone, V, BO, WE, bpv)
			for i in V.size():
				cene_s = maxf(cene_s, dinlen[i].y - p_s[i].y)
			y.sinirsiz = true
		for n in perde.size():
			var src: int = kaynak[n]
			if src < 0:
				kayma = 9.0
				continue
			var d0: Vector3 = dinlen[perde[n]] - dinlen[src]
			var d1: Vector3 = p[perde[n]] - p[src]
			# iskelet uzayı → ağ uzayı ölçeği (ipd ağ biriminde)
			var olc := dinlen[src].distance_to(dinlen[perde[n]]) / maxf(V[src].distance_to(V[perde[n]]), 1e-9)
			kayma = maxf(kayma, d1.distance_to(d0) / maxf(olc, 1e-6) / ipd_s)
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
	var alt := 1.2 if dogr else 0.8
	if veri.get("dar", false):
		alt = 0.6
	var sorun := []
	if cene_y < alt or cene_y > 1.6:
		sorun.append("cene")
	var ucg: int = int(veri.get("ucgen_ek", 0))
	if ucg > 600 or ucg <= 0:
		sorun.append("ucgen_ek")
	var yama := Yama.dugum(m)
	var gecis := 0
	if yama != null:
		var yp := _perde_yama(yama, sk, ad, ipd_s)
		gecis = yp.x
		kayma = maxf(kayma, yp.y)
		if gecis < 40:
			sorun.append("perde_yama")
	if renk == 0 or (perde.is_empty() and yama == null):
		sorun.append("renk/perde")
	if uv2 == 0:
		sorun.append("uv2")
	if maske == 0:
		sorun.append("kontur_maske")
	if kayma > 0.08:
		sorun.append("perde_kayma")
	if dikis > 0:
		sorun.append("dikis")
	if head05 > 1e-4:
		sorun.append("head05")
	if kapanis >= 0.02:
		sorun.append("kapanis")
	var sinir := Yuz.agiz_sinir(ad)
	var oran := cene_s / maxf(cene, 1e-9)
	# iniş açıyla tam orantılı değil (çene ucu yay çizer: yarım açıda inişin ~%55'i)
	if oran < sinir * 0.85 or oran > sinir * 1.15:
		sorun.append("sinir")
	if poz_say != 9:
		sorun.append("sekil")
	print("YUZAUDIT model=%s yontem=kemik sekil=%d jaw=1 kemik=%d cene=%.2f%% dar=%s dikis=%d head05=%.5f kapanis=%.3f kapak=%s dogrulandi=%s ucgen_ek=%d perde=%d perde_kayma=%.3f renk=%d uv2=%d maske=%d sinir=%.2f oran=%.2f%s%s" % [
		ad, poz_say, kemik, cene_y, str(veri.get("dar", false)), dikis, head05, kapanis, str(veri.get("kapak")), str(dogr), ucg,
		perde.size(), kayma, renk, uv2, maske, sinir, oran,
		"" if yama == null else " yama=1 perde_yama=%d" % gecis,
		"" if sorun.is_empty() else " HATA=" + ",".join(sorun)])
	if not sorun.is_empty():
		hata += 1
	m.queue_free()
	return true


func dinlen_on(V: PackedVector3Array, i: int, j: int) -> float:
	return V[i].distance_to(V[j])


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


## Yamalı ağız: (geçiş kenarı sayısı, en büyük açılma / ipd). Geçiş kenarı: UV2.x 0,5 (dudak iç kenarı) ↔ 0 (boşluğun ilk
## halkası). Okunamayan ya da sırası bozuk şekil listesi 0 kenar döner, çağıran hata yazar.
func _perde_yama(ya: MeshInstance3D, sk: Skeleton3D, ad: String, ipd: float) -> Vector2:
	var am := ya.mesh as ArrayMesh
	var S: Array = Yama.Veri.SIRA
	if am == null or am.get_blend_shape_count() != S.size():
		return Vector2(0, 9)
	var ar := am.surface_get_arrays(0)
	var bl: Array = am.surface_get_blend_shape_arrays(0)
	var goreli := am.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
	if bl.size() != S.size():        # --headless: kukla çizici karışım şekli dizisini tutmaz → aynı ağ doğrudan GLB'den
		var im := _glb_yama(ad, S.size())
		if im == null:
			return Vector2(0, 9)
		ar = im.get_surface_arrays(0)
		goreli = im.get_blend_shape_mode() == Mesh.BLEND_SHAPE_MODE_RELATIVE
		bl = []
		for s in S.size():
			bl.append(im.get_surface_blend_shape_arrays(0, s))
	var V: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var I: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
	var U2: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV2]
	var gor := {}
	for t in range(0, I.size(), 3):
		for e in 3:
			var a := I[t + e]
			var b := I[t + (e + 1) % 3]
			var x1 := maxf(U2[a].x, U2[b].x)
			if minf(U2[a].x, U2[b].x) < 0.05 and x1 > 0.4 and x1 < 0.6:
				gor[Vector2i(mini(a, b), maxi(a, b))] = true
	var BO: PackedInt32Array = ar[Mesh.ARRAY_BONES]
	var WE: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
	var bb: Array = []
	for b in ya.skin.get_bind_count():
		var bi := ya.skin.get_bind_bone(b)
		bb.append(bi if bi >= 0 else sk.find_bone(ya.skin.get_bind_name(b)))
	var bpv := BO.size() / V.size()
	for k in Yuz.KEMIKLER:
		sk.reset_bone_pose(sk.find_bone(k))
	var d0 := _deri(sk, ya.skin, bb, V, BO, WE, bpv)
	var hinv := sk.get_bone_global_rest(sk.find_bone("Head")).basis.orthonormalized().inverse()
	var en := 0.0
	for s in S.size():
		var P: PackedVector3Array = bl[s][Mesh.ARRAY_VERTEX]
		if P.size() != V.size():
			return Vector2(0, 9)
		if goreli:
			P = P.duplicate()
			for i in P.size():
				P[i] += V[i]
		var q := Quaternion(hinv * Basis(Quaternion(Vector3(0, 0, 1), -float(Yama.Veri.ACI.get(ad, 0.2)) * float(Yama.Veri.CENE[s]))) * hinv.inverse())
		var r0 := sk.get_bone_rest(sk.find_bone("Jaw"))
		for k in ["Jaw", "DudakAlt"]:            # Yuz._uygula ile aynı: DudakAlt çenenin menteşesinde döner
			var bi := sk.find_bone(k)
			var rb := sk.get_bone_rest(bi)
			sk.set_bone_pose_rotation(bi, rb.basis.get_rotation_quaternion() * q)
			sk.set_bone_pose_position(bi, r0.origin + q * (rb.origin - r0.origin))
		var p := _deri(sk, ya.skin, bb, P, BO, WE, bpv)
		for kk: Vector2i in gor:
			en = maxf(en, absf(p[kk.x].distance_to(p[kk.y]) - d0[kk.x].distance_to(d0[kk.y])) / ipd)
	for k in Yuz.KEMIKLER:
		sk.reset_bone_pose(sk.find_bone(k))
	return Vector2(gor.size(), en)


## Kaynak GLB'deki yama ağı (n karışım şekilli); yoksa null.
func _glb_yama(ad: String, n: int) -> ImporterMesh:
	var d := GLTFDocument.new()
	var st := GLTFState.new()
	if d.append_from_file(KADRO + ad + ".glb", st) != OK:
		return null
	for gm: GLTFMesh in st.get_meshes():
		if gm.mesh != null and gm.mesh.get_blend_shape_count() == n:
			return gm.mesh
	return null
