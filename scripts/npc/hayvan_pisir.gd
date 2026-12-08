extends RefCounted
## G30 HAYVAN PİŞİRİCİ: uzak ve çoklu hayvanların ağları gerçek modelden pişer (g_deri_pisir kalıbı; o dosya dokunulmaz,
## derileme buraya kopyalandı — DÜZELTME 14).
##  - HayvanModel bir poza konur (dur / otla / yat / yürüyüşün iki karesi), kemik pozu iskeletsiz tek ağa ELLE derilenir:
##    köşe = Σ ağırlık × (kemik küresel pozu × Skin bağ pozu) × köşe; host uzayı (+Z ileri, ayak y = 0, gerçek boy).
##  - Katman (LOD) başına üçgen tavanı (DÜZELTME 13): 0 ≤ 1500, 1 ≤ 400, 2 ≤ 120. Basamaklar Godot'nun LOD üretiminden
##    (meshoptimizer; UV'siz kopyada, g_deri_pisir.lod_dizinleri gibi) tavanın altındaki en ayrıntılı basamak seçilir.
##  - ag(): dokulu (UV) ağ, malzeme her açılışta modelden (malzeme()) — örnek rengi (MultiMesh) post'u boyar.
##  - renkli(): doku köşe rengine pişer (CanliKit.Acc biçimi): köşe renkli birleşik ağlara (ordugâh Bld) katılır.
##  - Önbellek: user://crowd_cache (Crowd düzeni), anahtar tuzu: bu dosya + hayvan_model.gd + gölgelendirici + model baytı.

const KATMAN_TAVAN := [1500, 400, 120]
const CK := preload("res://scripts/world/ist/canli_kit.gd")
const GDeriPisir := preload("res://scripts/npc/g_deri_pisir.gd")

static var _tuz := ""
static var _malz := {}
static var _acc := {}


static func tuz() -> String:
	if _tuz == "":
		var s := ""
		for f in ["res://scripts/npc/hayvan_pisir.gd", "res://scripts/npc/hayvan_model.gd", "res://assets/shaders/hayvan_boya.gdshader",
				"res://assets/shaders/ist_hayvan.gdshader", "res://scripts/world/ist/canli_kit.gd"]:
			s += FileAccess.get_md5(f)
		var k := GModel.katalog()
		var adlar := HayvanModel.MODEL.values()
		adlar.sort()
		for a: String in adlar:
			s += "%s%d" % [a, int((k.get(a, {}) as Dictionary).get("bayt", 0))]
		_tuz = s.md5_text()
	return _tuz


static func _anahtar(tur: String, H: float, poz: String, katman: int) -> String:
	return "HV|%s|%d|%s|%d|%s" % [tur, roundi(H * 100.0), poz, katman, tuz()]


## Dokulu pişmiş ağ (tek yüzey, malzemesiz). poz: "dur" | "otla" | "yat" | "yuru0" | "yuru1"; katman 0..2.
static func ag(tur: String, H: float, poz := "dur", katman := 1) -> ArrayMesh:
	var key := _anahtar(tur, H, poz, katman)
	if Crowd._meshes.has(key) or Crowd._from_disk(key):
		return Crowd._meshes[key]
	var arr := _derile(tur, H, poz)
	var m := _katman_ag(arr, katman, true)
	Crowd._meshes[key] = m
	Crowd._to_disk(key)
	return m


## İki kareli ağ (İstanbul yaşam katmanı, ist_hayvan gölgelendiricisi): VERTEX = kare0, CUSTOM0.xyz = kare1 (aynı köşe
## sırası ve aynı LOD dizini: iki karede aynı üçgenler). kare: "dur" | "otla" | "yuru0" | "yuru1".
static func ag_kareli(tur: String, H: float, kare0: String, kare1: String, katman := 1) -> ArrayMesh:
	var key := _anahtar(tur, H, kare0 + "+" + kare1, katman)
	if Crowd._meshes.has(key) or Crowd._from_disk(key):
		return Crowd._meshes[key]
	var a0 := _derile(tur, H, kare0)
	var a1 := _derile(tur, H, kare1)
	var sec := _katman_dizin(a0, katman, true)
	var v0: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
	var v1: PackedVector3Array = a1[Mesh.ARRAY_VERTEX]
	var n0: PackedVector3Array = a0[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a0[Mesh.ARRAY_TEX_UV]
	var esle := {}
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var uu := PackedVector2Array()
	var cc := PackedFloat32Array()
	var ix := PackedInt32Array()
	for i in sec:
		var j: int = esle.get(i, -1)
		if j < 0:
			j = vv.size()
			esle[i] = j
			vv.append(v0[i])
			nn.append(n0[i])
			uu.append(uv[i])
			cc.append(v1[i].x)
			cc.append(v1[i].y)
			cc.append(v1[i].z)
		ix.append(j)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vv
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_TEX_UV] = uu
	a[Mesh.ARRAY_CUSTOM0] = cc
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	print("HAYVANPISIR kareli tur=%s katman=%d ucgen=%d" % [tur, katman, ix.size() / 3])
	Crowd._meshes[key] = m
	Crowd._to_disk(key)
	return m


## Köşe renkli birikim (doku köşe rengine): Bld'ye (ordugâh) katılır. ton: örnek rengi çarpanı.
static func renkli(tur: String, H: float, poz: String, katman: int) -> CK.Acc:
	var key := _anahtar(tur, H, poz, katman) + "|r"
	if _acc.has(key):
		return _acc[key]
	var m: ArrayMesh
	var mk := key
	if Crowd._meshes.has(mk) or Crowd._from_disk(mk):
		m = Crowd._meshes[mk]
	else:
		var arr := _derile(tur, H, poz)
		var tam := _katman_ag(arr, katman)
		m = _renge_pisir(tam, tur)
		Crowd._meshes[mk] = m
		Crowd._to_disk(mk)
	var acc := CK.Acc.new()
	if m.get_surface_count() == 0:
		return acc
	var a := m.surface_get_arrays(0)
	# yarım yüklenmiş önbellek ağı (yük altında): boş birikim, önbelleğe alınmaz
	if a.size() <= Mesh.ARRAY_INDEX or not (a[Mesh.ARRAY_VERTEX] is PackedVector3Array) or not (a[Mesh.ARRAY_COLOR] is PackedColorArray) \
			or not (a[Mesh.ARRAY_INDEX] is PackedInt32Array):
		return acc
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in ix:
		acc.v.append(v[i])
		acc.n.append(n[i])
		acc.c.append(c[i])
	_acc[key] = acc
	return acc


## Pişmiş ağın malzemesi: modelin dokusu × örnek/köşe rengi, toon, gölge almaz değil (sahne ışığı), dış hat (katman 0)
static func malzeme(tur: String, dis_hat := false) -> Material:
	var ad: String = HayvanModel.MODEL.get(tur, tur)
	var key := "%s|%s|%s" % [ad, dis_hat, Props.outlines]
	if _malz.has(key):
		return _malz[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _doku(ad)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.9
	m.metallic = 0.0
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.rim_enabled = true
	m.rim = 0.18
	m.rim_tint = 0.5
	if dis_hat and Props.outlines:
		m.next_pass = CharKit._outline()
	_malz[key] = m
	return m


static func _doku(ad: String) -> Texture2D:
	var ps := load(HayvanModel.DIZIN % ad) as PackedScene
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	var t: Texture2D = null
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mat := (c as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		if mat and mat.albedo_texture:
			t = mat.albedo_texture
			break
	inst.free()
	return t


## Çöken (devenin göğüs üstü yatışı) türler: ağ dinlenme pozundan çöktürülür (_cok)
const COKER := ["deve"]
## G30c: karın çizgisinin iniş payı (m; karnın kendisi 2-3 cm, çizginin altına sarkan yük ve gövde yerde); dizin bacak boyundaki yeri (0 karın çizgisi, 1 zemin)
const COK_KARIN := -0.015
const COK_DIZ := 0.5


## DEVE ÇÖKMESİ (G30b; G30c yeniden): bacaklar ezilmez, KATLANIR. Karın çizgisinin (OLC karin, host metresi kb) altındaki
## köşeler dört bacağa ayrılır (x işareti × ön/arka), her bacağın ekseni yükseklik dilimlerinde köşelerin ortalaması. Bacak
## dizden iki parça: üst parça yere yatırılır (aşağı → ileri, 90°; ön yüz yukarı bakar), alt parça dizden geriye katlanır
## (üst parçanın altında, yerde). Kesit korunur (yarıçap kalınlığında): diz göğsün önünde ve yanlarda görünür, taban yerde.
## Gövde karnı COK_KARIN'a iner. G30b'de bacak katmanı yüksekliğin %14'üne eziliyor (ince, sıfır kalınlığa yakın yüzeyler:
## sivri köşegen, patlamış yük, kara üçgenler) ve gövde karnı 14 cm havada kalıyordu.
static func _cok(v: PackedVector3Array, n: PackedVector3Array, kb: float, on_z := 0.3, arka_z := -0.3) -> void:
	if kb <= 0.05:
		return
	var orta := (on_z + arka_z) * 0.5
	const DIL := 8
	# bacak sütunları: karın çizgisinin %30'unun altındaki köşeler (yalnız bacaklar) dört kümeye; sütunun yatay merkezi ve
	# yarıçapı. Karın çizgisinin altındaki köşe yalnız bir sütunun içindeyse bacaktır (yük torbaları ve semer saçağı da
	# karın çizgisinin altına sarkıyor: G30b onları da bacak sayıp ezip "patlamış yük" yapıyordu)
	var cm := {}
	var cn := {}
	for p in v:
		if p.y < kb * 0.3:
			var g := (1 if p.x > 0.0 else 0) + (2 if p.z > orta else 0)
			cm[g] = (cm.get(g, Vector2.ZERO) as Vector2) + Vector2(p.x, p.z)
			cn[g] = int(cn.get(g, 0)) + 1
	for g in cm:
		cm[g] = (cm[g] as Vector2) / float(cn[g])
	var cr := {}
	for p in v:
		if p.y < kb * 0.3:
			var g := (1 if p.x > 0.0 else 0) + (2 if p.z > orta else 0)
			cr[g] = maxf(float(cr.get(g, 0.0)), Vector2(p.x, p.z).distance_to(cm[g]))
	var bacak := PackedByteArray()
	bacak.resize(v.size())
	for i in v.size():
		var p := v[i]
		if p.y >= kb:
			continue
		var g := (1 if p.x > 0.0 else 0) + (2 if p.z > orta else 0)
		if cm.has(g) and Vector2(p.x, p.z).distance_to(cm[g]) < float(cr[g]) * 1.6 + 0.03:
			bacak[i] = 1
	# G30c: bacak sütunundan kesitte 14 cm'den uzak köşe bacak değildir (göğüs, yük saçağı; katlanınca sivri yaprak oluyordu)
	const BACAK_R := 0.14
	# bacak ekseni (z ortalaması) dilim başına
	var top := {}
	var say := {}
	for i in v.size():
		if bacak[i] == 0:
			continue
		var p := v[i]
		var g := (1 if p.x > 0.0 else 0) + (2 if p.z > orta else 0)
		var k := g * DIL + clampi(int(p.y / kb * DIL), 0, DIL - 1)
		top[k] = float(top.get(k, 0.0)) + p.z
		say[k] = int(say.get(k, 0)) + 1
	var za := {}
	for k in top:
		za[k] = float(top[k]) / float(say[k])
	# eksen dilimler arasında doğrusal (dilim sınırında kesme olmasın)
	var eksen := func(g: int, y: float) -> float:
		var f := clampf(y / kb * DIL - 0.5, 0.0, DIL - 1.0)
		var a := int(f)
		var b := mini(a + 1, DIL - 1)
		var za_a := float(za.get(g * DIL + a, za.get(g * DIL + b, (cm.get(g, Vector2.ZERO) as Vector2).y)))
		var za_b := float(za.get(g * DIL + b, za_a))
		return lerpf(za_a, za_b, f - a)
	for i in v.size():
		if bacak[i] == 1:
			var p := v[i]
			var g := (1 if p.x > 0.0 else 0) + (2 if p.z > orta else 0)
			if absf(p.z - float(eksen.call(g, p.y))) > BACAK_R:
				bacak[i] = 0
	# yarıçap dilim başına (yerel; yere değen yüz her dilimde zeminde) ve alt parçanın en büyüğü (üst parça onun üstünde)
	var rd := {}
	for i in v.size():
		if bacak[i] == 0:
			continue
		var p := v[i]
		var g := (1 if p.x > 0.0 else 0) + (2 if p.z > orta else 0)
		var k := g * DIL + clampi(int(p.y / kb * DIL), 0, DIL - 1)
		rd[k] = maxf(float(rd.get(k, 0.0)), absf(p.z - float(eksen.call(g, p.y))))
	var rr := {}
	var ru := {}
	for k in rd:
		var g: int = k / DIL
		if (k % DIL) < int(DIL * (1.0 - COK_DIZ)):
			rr[g] = maxf(float(rr.get(g, 0.0)), float(rd[k]))
		else:
			ru[g] = maxf(float(ru.get(g, 0.0)), float(rd[k]))
	if COK_YAY and not OS.has_environment("COK_YAY0"):
		_cok_yay(v, n, kb, bacak, eksen, cm, cr, rr, ru, DIL, orta)
		return
	for i in v.size():
		var p := v[i]
		var nn := n[i] if i < n.size() else Vector3.UP
		if bacak[i] == 0:
			# gövde, boyun, baş, yük: karın COK_KARIN'a iner; karın çizgisinin altına sarkan yük yere oturur
			v[i] = Vector3(p.x, maxf(p.y - kb + COK_KARIN, 0.003) if p.y >= kb else 0.003 + maxf(p.y, 0.0) * 0.04, p.z)
			continue
		var g := (1 if p.x > 0.0 else 0) + (2 if p.z > orta else 0)
		var r: float = float(rd.get(g * DIL + clampi(int(p.y / kb * DIL), 0, DIL - 1), 0.06))
		var r_alt: float = float(rr.get(g, 0.08))
		var zh := float(eksen.call(g, kb))                       # menteşe: karın çizgisindeki eksen
		var dz := p.z - float(eksen.call(g, p.y))
		var s := kb - p.y                                        # bacak boyunca uzaklık (menteşeden)
		var sk := kb * COK_DIZ
		var q := Vector3(p.x + signf(p.x) * 0.03, 0, 0)
		if s <= sk:
			# üst parça: yatık, alt parçanın üstünde (ön yüz yukarı)
			q.y = 2.0 * r_alt + r + dz
			q.z = zh + s
			nn = Vector3(nn.x, nn.z, -nn.y)
		else:
			# alt parça: dizden geriye, yerde (ön yüz aşağı)
			q.y = r - dz
			q.z = zh + sk - (s - sk)
			nn = Vector3(nn.x, -nn.z, nn.y)
		v[i] = q
		if i < n.size():
			n[i] = nn.normalized()


## G30d (madde 6; DÜZELTME 15): sürekli katlama. G30c'de menteşede (karın çizgisi) bacak köşesi 2·r_alt + r yükseğe,
## komşu gövde köşesi yere iniyordu: arada dik gerilmiş üçgenler (göğsün önünde kara yüzlü "levha", gövdede kara üçgen
## boşluk), bacak x'te 3 cm itiliyordu (yırtık), karın çizgisinin altındaki bacak dışı köşeler %4'e eziliyordu (sıfır
## kalınlık, "sivri üçgen"). Şimdi her bacak bir eğri boyunca bükülür (deri tüp gibi; kesit korunur):
##  - kalça/omuz: karın çizgisinden (menteşe) yarıçapı R1 olan çeyrek yayla aşağıdan öne döner; üst parça yerde öne yatar
##    (ekseni r yükseklikte: alt yüzü zeminde)
##  - diz: yarıçapı R2 olan yatay U dönüşüyle dışa ve geriye; alt parça üst parçanın yanında, yerde geriye yatar (diz öne,
##    ayak geride, ikisi ayrı okunur)
##  - menteşede gövde eşlemesi ile bacak eşlemesi aynı noktayı verir: karın çizgisinin üstündeki BANT içinde, bacak
##    sütununun yakınındaki gövde köşeleri yayın başının yüksekliğine yumuşakça kalkar (dirsek/diz çıkıntısı)
##  - karın çizgisinin altına sarkan bacak dışı köşeler (yük torbaları, semer saçağı) gövdeyle iner, zeminin altına
##    düşecek olanlar yumuşak tabana oturur (ezme değil: kesit kalınlığı ≥ 1 cm)
const COK_YAY := true
const COK_BANT := 0.14
const COK_TABAN := 0.05

static func _cok_yay(v: PackedVector3Array, n: PackedVector3Array, kb: float, bacak: PackedByteArray, eksen: Callable, cm: Dictionary,
		cr: Dictionary, rr: Dictionary, ru: Dictionary, DIL: int, orta: float) -> void:
	# sütun başına eksenin x'i (dilim ortalaması; bacak eğik olabilir) ve üst/alt yarıçap
	var xt := {}
	var xs := {}
	for i in v.size():
		if bacak[i] == 0:
			continue
		var p := v[i]
		var g := (1 if p.x > 0.0 else 0) + (2 if p.z > orta else 0)
		var k := g * DIL + clampi(int(p.y / kb * DIL), 0, DIL - 1)
		xt[k] = float(xt.get(k, 0.0)) + p.x
		xs[k] = int(xs.get(k, 0)) + 1
	var eksen_x := func(g: int, y: float) -> float:
		var f := clampf(y / kb * DIL - 0.5, 0.0, DIL - 1.0)
		var a := int(f)
		var b := mini(a + 1, DIL - 1)
		var c0 := (cm.get(g, Vector2.ZERO) as Vector2).x
		var xa_ := float(xt.get(g * DIL + a, c0)) / float(xs.get(g * DIL + a, 1)) if xs.has(g * DIL + a) else c0
		var xb_ := float(xt.get(g * DIL + b, c0)) / float(xs.get(g * DIL + b, 1)) if xs.has(g * DIL + b) else xa_
		return lerpf(xa_, xb_, f - a)
	var sk := kb * COK_DIZ
	var drop := kb - COK_KARIN
	# karın çizgisinin altında bacak sütununun hemen yanındaki (sütun yarıçapı + 10 cm) bacak sayılmamış köşeler de bacakla
	# katlanır: yerinde kalınca katlanan komşularına doğru uzun sivri üçgenler geriliyordu (kenar uzaması 9×)
	for i in v.size():
		var p := v[i]
		if bacak[i] == 1 or p.y >= kb:
			continue
		var g0 := (1 if p.x > 0.0 else 0) + (2 if p.z > orta else 0)
		if cm.has(g0) and Vector2(p.x, p.z).distance_to(cm[g0]) < float(cr.get(g0, 0.1)) * 1.6 + 0.13:
			bacak[i] = 1
	for i in v.size():
		var p := v[i]
		var nn := n[i] if i < n.size() else Vector3.UP
		var g := _cok_g(p, cm) if bacak[i] == 0 else (1 if p.x > 0.0 else 0) + (2 if p.z > orta else 0)
		var r_u: float = maxf(float(ru.get(g, 0.06)), 0.03)
		var r_a: float = maxf(float(rr.get(g, 0.06)), 0.03)
		var R1 := r_u * 1.3
		var y_s := r_u + R1                                    # yayın başı (menteşe) yüksekliği, çöküşten sonra
		if bacak[i] == 0:
			var y := p.y - drop
			# menteşe bandı: bacak sütununun yakınındaki gövde köşesi yayın başına doğru kalkar
			if p.y >= kb and p.y < kb + COK_BANT and cm.has(g):
				var yat := Vector2(p.x, p.z).distance_to(cm[g])
				var ic := float(cr.get(g, 0.1)) * 1.6 + 0.03
				var wy := 1.0 - smoothstep(0.0, COK_BANT, p.y - kb)
				var wr := 1.0 - smoothstep(ic, ic + 0.12, yat)
				y += (y_s - COK_KARIN) * wy * wr
			elif p.y < kb and y < 0.003:
				# sarkan yük: zemine değdiği çizgiden DIŞA yatar (torba yere oturup yana yığılır): zeminin altındaki kısmı
				# x'te dışa döner (kenar boyu ve kesit korunur; ezme/ters üçgen yok)
				var dis := 0.003 - y
				v[i] = Vector3(p.x + signf(p.x if absf(p.x) > 0.001 else 1.0) * dis, 0.003 + dis * 0.08, p.z)
				if i < n.size():
					# normal de aynı 90° dönüşle (aşağı → dışa)
					var sx := signf(p.x if absf(p.x) > 0.001 else 1.0)
					n[i] = Vector3(-sx * nn.y, sx * nn.x, nn.z).normalized()
				continue
			v[i] = Vector3(p.x, maxf(y, 0.003), p.z)
			continue
		var zh := float(eksen.call(g, kb))
		var xa := float(eksen_x.call(g, p.y))
		# kesit yayın iç yarıçapını aşmaz (yay içinde ters dönme olmasın)
		var dz := clampf(p.z - float(eksen.call(g, p.y)), -R1 * 0.9, R1 * 0.9)
		var dx := p.x - xa
		var s := kb - p.y
		var sg := signf(xa) if absf(xa) > 0.001 else 1.0
		var sA := PI * 0.5 * R1
		var R2 := maxf(r_u, r_a) + 0.012
		var C: Vector3
		var T: Vector3
		var N: Vector3
		var L := Vector3.RIGHT
		if s <= sA and s <= sk:
			var f := s / R1
			C = Vector3(xa, y_s - R1 * sin(f), zh + R1 - R1 * cos(f))
			T = Vector3(0, -cos(f), sin(f))
			N = Vector3(0, sin(f), cos(f))
		elif s <= sk:
			C = Vector3(xa, r_u, zh + R1 + (s - sA))
			T = Vector3.BACK
			N = Vector3.UP
		else:
			var sA2 := minf(sA, sk)
			var zk := zh + (R1 - R1 * cos(sA2 / R1) if sk < sA else R1 + (sk - sA))
			var yk := (y_s - R1 * sin(sA2 / R1)) if sk < sA else r_u
			var u := s - sk
			if u <= PI * R2:
				var ps := u / R2
				var yy := lerpf(yk, r_a, ps / PI)
				C = Vector3(xa + sg * R2 * (1.0 - cos(ps)), yy, zk + R2 * sin(ps))
				T = Vector3(sg * sin(ps), 0, cos(ps))
				L = Vector3(cos(ps), 0, -sg * sin(ps))
			else:
				C = Vector3(xa + 2.0 * sg * R2, r_a, zk - (u - PI * R2))
				T = Vector3.FORWARD
				L = Vector3.LEFT
			N = Vector3.UP
		var q := C + L * dx + N * dz
		v[i] = Vector3(q.x, maxf(q.y, 0.003), q.z)        # zemin altı yok
		if i < n.size():
			n[i] = (L * nn.x - T * nn.y + N * nn.z).normalized()


static func _cok_g(p: Vector3, cm: Dictionary) -> int:
	# en yakın bacak sütunu (dört küme: x işareti × ön/arka); küme yoksa x işaretine göre
	var en := -1
	var ed := INF
	for g in cm:
		var d := Vector2(p.x, p.z).distance_to(cm[g])
		if d < ed:
			ed = d
			en = g
	return en


## G30c: sarımı köşe normallerine ters düşen üçgenler çevrilir (Godot önyüzü saat yönü). Modelin kendisinde de (dinlenmede
## 39) var; arka yüz ayıklamasında delik olup dış hattın karası görünüyordu ("kara üçgen delikler").
static func sarim_duzelt(v: PackedVector3Array, n: PackedVector3Array, ix: PackedInt32Array) -> int:
	var say := 0
	for t in range(0, ix.size() - 2, 3):
		var a := v[ix[t]]
		var fn := (v[ix[t + 1]] - a).cross(v[ix[t + 2]] - a)
		if fn.length_squared() < 1e-14:
			continue
		var nn := n[ix[t]] + n[ix[t + 1]] + n[ix[t + 2]]
		if nn.length() > 0.5 and fn.normalized().dot(nn.normalized()) > 0.3:
			var k := ix[t + 1]
			ix[t + 1] = ix[t + 2]
			ix[t + 2] = k
			say += 1
	return say


## Modeli poza koyup host uzayında derilenmiş yüzey dizileri (köşe, normal, uv, dizin)
static func _derile(tur: String, H: float, poz: String) -> Array:
	# ağaç dışında (sahne kurulurken kök meşgul olabilir): poz ve derileme ata dönüşümlerinin çarpımıyla
	var hm := HayvanModel.yeni(tur, H, {})
	# G30b: devenin bacak zincirleri karışık (kemikle yatırılamaz): yatışı dinlenme pozundan ağ üstünde (aşağıda) çöktürülür
	var cok := tur in COKER and poz == "yat"
	if cok:
		poz = "dur"
	match poz:
		"yuru0":
			hm.poz_hemen("yuru", 0.25)
		"yuru1":
			hm.poz_hemen("yuru", 0.75)
		_:
			hm.poz_hemen(poz)
	var skel := hm.skel
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	if skel:
		var sk_xf := HayvanModel.zincir_xf(skel, hm)
		var G := HayvanModel.kuresel(skel)
		for c in hm.model.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null:
				continue
			var skin := mi.skin
			var bx: Array[Transform3D] = []
			if skin:
				for b in skin.get_bind_count():
					var bi := skin.get_bind_bone(b)
					if bi < 0:
						bi = skel.find_bone(skin.get_bind_name(b))
					bx.append(sk_xf * G[maxi(bi, 0)] * skin.get_bind_pose(b))
			var mi_xf := HayvanModel.zincir_xf(mi, hm)
			for si in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(si)
				if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
					continue
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
				var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
				var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES] if arr[Mesh.ARRAY_BONES] != null else PackedInt32Array()
				var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS] if arr[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
				var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var bpv := bo.size() / maxi(v.size(), 1)
				var base := verts.size()
				for k in v.size():
					var p := Vector3.ZERO
					var nn := Vector3.ZERO
					var top := 0.0
					if skin and bpv > 0:
						for j in bpv:
							var w := we[k * bpv + j]
							if w <= 0.0 or bo[k * bpv + j] >= bx.size():
								continue
							var t: Transform3D = bx[bo[k * bpv + j]]
							p += (t * v[k]) * w
							if nr.size() > k:
								nn += (t.basis * nr[k]) * w
							top += w
					if top <= 0.0:
						p = mi_xf * v[k]
						nn = mi_xf.basis * (nr[k] if nr.size() > k else Vector3.UP)
					elif absf(top - 1.0) > 0.001:
						p /= top
					verts.append(p)
					norms.append(nn.normalized() if nn.length_squared() > 1e-12 else Vector3.UP)
					uvs.append(uv[k] if uv.size() > k else Vector2.ZERO)
				if ix.is_empty():
					for k in v.size():
						idx.append(base + k)
				else:
					for k in ix:
						idx.append(base + k)
	var dur_v := PackedVector3Array()
	var dur_n := PackedVector3Array()
	if cok:
		dur_v = verts.duplicate()
		dur_n = norms.duplicate()
		var ileri := signf(float(hm.O["ileri"]))
		_cok(verts, norms, float(hm.O.get("karin", 0.3)) * hm.olcek, float(hm.O["on_z"]) * hm.olcek * ileri, float(hm.O["arka_z"]) * hm.olcek * ileri)
	hm.free()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = norms
	out[Mesh.ARRAY_TEX_UV] = uvs
	out[Mesh.ARRAY_INDEX] = idx
	# G30c: çöken ağın LOD basamakları dinlenme (ayakta) köşelerinden seçilir (ezik ağda sadeleştirme bacak/yük
	# katmanını buruşturuyordu): ek öğe
	if not dur_v.is_empty():
		out.append(dur_v)
		out.append(dur_n)
	return out


## Katmanın ağı: LOD basamaklarından tavanın altındaki en ayrıntılısı (ilk basamak tavanın altındaysa tam ağ);
## kullanılmayan köşeler atılır. Köşe rengi beyaz (MultiMesh örnek rengi çarpar).
static func _katman_ag(arr: Array, katman: int, uv_lod := false) -> ArrayMesh:
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var sec := _katman_dizin(arr, katman, uv_lod)
	var tavan: int = KATMAN_TAVAN[clampi(katman, 0, 2)]
	# sıkıştır
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var esle := {}
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var c2 := PackedColorArray()
	var ix2 := PackedInt32Array()
	for i in sec:
		var j: int = esle.get(i, -1)
		if j < 0:
			j = v2.size()
			esle[i] = j
			v2.append(v[i])
			n2.append(n[i])
			uv2.append(uv[i])
			c2.append(Color.WHITE)
		ix2.append(j)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v2
	a[Mesh.ARRAY_NORMAL] = n2
	a[Mesh.ARRAY_TEX_UV] = uv2
	a[Mesh.ARRAY_COLOR] = c2
	a[Mesh.ARRAY_INDEX] = ix2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	print("HAYVANPISIR katman=%d ucgen=%d tavan=%d tam=%d" % [katman, ix2.size() / 3, tavan, ix.size() / 3])
	return m


## Katmanın dizini: LOD basamaklarından tavanın altındaki en ayrıntılısı (ilk basamak tavanın altındaysa tam ağ)
static func _katman_dizin(arr: Array, katman: int, uv := false) -> PackedInt32Array:
	var tavan: int = KATMAN_TAVAN[clampi(katman, 0, 2)]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var sec := ix
	if ix.size() / 3 > tavan:
		var kay := arr
		if arr.size() > Mesh.ARRAY_MAX:
			kay = arr.slice(0, Mesh.ARRAY_MAX)
			kay[Mesh.ARRAY_VERTEX] = arr[Mesh.ARRAY_MAX]
			kay[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_MAX + 1]
		# G30c: dokulu ağda UV dikişlerini koruyan basamaklar (tavanı tutturan varsa); köşe renkli ağda ve UV'li basamak tavana
		# inmezse (at, deve: dikiş çok) UV'siz basamaklar (G30 yolu; üçgen tavanı korunur)
		var lods := {}
		if uv:
			lods = lod_dizinleri_uv(kay)
			var tutar := false
			for k in lods:
				if (lods[k] as PackedInt32Array).size() / 3 <= tavan:
					tutar = true
					break
			if not tutar:
				lods = {}
		if lods.is_empty():
			lods = GDeriPisir.lod_dizinleri(kay)
		var en_iyi := -1
		for k in lods:
			var n: int = (lods[k] as PackedInt32Array).size() / 3
			if n <= tavan and n > en_iyi:
				en_iyi = n
				sec = lods[k]
		if en_iyi < 0:
			# basamaklar tavana inmedi: en küçük basamak (rapor: HAYVANPISIR satırı)
			var en_az := ix.size()
			for k in lods:
				if (lods[k] as PackedInt32Array).size() < en_az:
					en_az = (lods[k] as PackedInt32Array).size()
					sec = lods[k]
	# G30c: çöken ağda sarım çöken köşelere göre düzeltilir (seçilen basamağın kopyasında)
	if arr.size() > Mesh.ARRAY_MAX:
		sec = sec.duplicate()
		sarim_duzelt(arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_NORMAL], sec)
	return sec


## G30c: LOD basamakları UV'yi de taşıyarak (GDeriPisir.lod_dizinleri yalnız köşe/normal veriyordu: sadeleştirme UV
## dikişlerini kaynaştırıyor, dokulu pişmiş ağda doku kayıyordu — 28o sürüsü, katman 0/1). Aynı ayarlar (25°, 60).
static func lod_dizinleri_uv(arr: Array) -> Dictionary:
	var kopya := []
	kopya.resize(Mesh.ARRAY_MAX)
	kopya[Mesh.ARRAY_VERTEX] = arr[Mesh.ARRAY_VERTEX]
	kopya[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
	if arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array and (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size() == (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		kopya[Mesh.ARRAY_TEX_UV] = arr[Mesh.ARRAY_TEX_UV]
	kopya[Mesh.ARRAY_INDEX] = arr[Mesh.ARRAY_INDEX]
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, kopya)
	im.generate_lods(25.0, 60.0, [])
	var lods := {}
	for l in im.get_surface_lod_count(0):
		lods[im.get_surface_lod_size(0, l)] = im.get_surface_lod_indices(0, l)
	return lods


## Dokuyu köşe rengine örnekler (UV'deki piksel; küçük üçgende doku ortalaması yeter). Yüzey: köşe, normal, renk, dizin.
static func _renge_pisir(m: ArrayMesh, tur: String) -> ArrayMesh:
	var ad: String = HayvanModel.MODEL.get(tur, tur)
	var t := _doku(ad)
	var im: Image = t.get_image().duplicate() if t else null
	if im:
		if im.is_compressed():
			im.decompress()
		im.resize(256, 256, Image.INTERPOLATE_BILINEAR)
	var a := m.surface_get_arrays(0)
	if not (a[Mesh.ARRAY_TEX_UV] is PackedVector2Array):
		return m
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var c := PackedColorArray()
	for u in uv:
		if im:
			var px := im.get_pixel(clampi(int(fposmod(u.x, 1.0) * 256.0), 0, 255), clampi(int(fposmod(u.y, 1.0) * 256.0), 0, 255))
			c.append(px)
		else:
			c.append(Color(0.6, 0.55, 0.5))
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]
	b[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
	b[Mesh.ARRAY_COLOR] = c
	b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	return out
