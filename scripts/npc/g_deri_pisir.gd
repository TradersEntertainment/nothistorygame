extends RefCounted
## G25b KALABALIK PİŞİRİCİ: Crowd._bake'in modelli yolu. Donmuş kalabalık kişisi (Soldier / Person) kurulup pozu verilince
## GDeri modeli EŞZAMANLI giydirilir (GDeri.hemen), Rig pozu kemiklere aktarılır (poz_aktar: görünürlüğe bakmaz) ve
## modelin ağı iskeletsiz tek ağa ELLE derilenir: köşe = Σ ağırlık × (kemik küresel pozu × Skin bağ pozu) × köşe.
## (bake_mesh_from_current_skeleton_pose başsızda T-poz verebilir; testler başsız pişirip user://crowd_cache'e yazar,
## pencereli oyun aynı dosyayı okur: ikisi aynı ağı üretmeli.) ARRAY_BONES Skin bağ sırasıdır, kemik indeksi değil.
##
## Malzeme: modelin 1024² dokusu altına 16 satır eklenir (4 satır kenar tekrarı + 12 beyaz). Modelin UV'si v × 1024/1040;
## bebekten kalan eşyalar (mızrak, yay, kalkan, meşale) köşe renkli: UV beyaz şeritte. Tek yüzey, tek malzeme
## (albedo = doku × köşe rengi): çizim çağrısı eski kalabalıkla aynı. Malzeme önbelleğe YAZILMAZ: ağ "gderi" metasıyla
## kaydedilir, malzeme her açılışta modelden kurulur (Crowd.mat_for).

const Bekle := preload("res://scripts/veri/bekle.gd")

const Isik := preload("res://scripts/npc/kisi_isik.gd")
const GDeri := preload("res://scripts/npc/g_deri.gd")
const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
const Kumas43 := preload("res://scripts/npc/g_deri_kumas.gd")
const Kucak := preload("res://scripts/npc/g_deri_kucak.gd")
const IceIz := preload("res://scripts/npc/ice_iz.gd")
const KodImza := preload("res://scripts/veri/kod_imza.gd")
const ModelVeriIz := preload("res://scripts/npc/model_veri_iz.gd")
const HazirResim := preload("res://scripts/veri/hazir_resim.gd")
const DOKU := 1024
const PAD := 16
const V_OLCEK := float(DOKU) / float(DOKU + PAD)
const BEYAZ_UV := Vector2(0.5, (DOKU + 10.0) / float(DOKU + PAD))

## KUCAK ÖRTÜSÜ (g_deri_kucak.gd): bağdaş kuranın kucağındaki kumaşın dokusu ayrı bir resim. Pişmiş kişide tek doku olduğundan
## örtü modelin dokusunu kendi UV'siyle okuyor, kucakta zikzak renkli lekeler çıkıyordu (ateş başındaki yeşil ve mavi yeniçeri).
## Örtüsü olan modelde pişmiş dokunun ÜSTÜNE örtünün dokusu eklenir (KUC_UST satır); beyaz şerit yine en altta
const KUC_UST := 264
const KUC_EN := 768
const KUC_BOY := 256

static func _kucak_adi(ad: String) -> String:
	return ad if Kucak.var_mi(ad) else (ad + "_isk" if Kucak.var_mi(ad + "_isk") else "")


static func ust(ad: String) -> int:
	return KUC_UST if _kucak_adi(ad) != "" else 0


static func beyaz_uv(ad: String) -> Vector2:
	var u := ust(ad)
	return Vector2(0.5, float(u + DOKU + 10) / float(u + DOKU + PAD))


static var _malz := {}
static var _doku := {}
static var _tuz := ""


## Kalabalık önbelleğinin tuzuna eklenen GDeri izi (Crowd._cache_path): model açıkken katman kodu, sürüm ve modellerin
## bayt değerleri; kapalıyken boş (eski önbellek geçerli kalır, --gderi=0 koşusu modelli ağı okumaz)
static func tuz() -> String:
	if not GDeri.acik():
		return ""
	if _tuz == "":
		var s := tuz_kod()
		var k := Esleme.katalog()
		var adlar := k.keys()
		adlar.sort()
		for a in adlar:
			s += "%s%d" % [a, int((k[a] as Dictionary).get("bayt", 0))]
		s += IceIz.klasor("kadro")
		_tuz = s.md5_text()
	return _tuz


static var _tuz_kod := {}            # imza adı → tuz
static var _model_iz := {}

## HIZ (28 Aralık): tuzun kişi modellerinden bağımsız bölümü. Tek model yenilenince bütün kalabalık (bölüm başına 200+ ağ, ~30 sn)
## baştan pişiyordu. Pişen ağ hangi modelden çıktığını ("gderi") ve o modelin izini ("gderi_iz", model_izi) üst veride taşır;
## diskten okuyan (Crowd._from_disk) izi karşılaştırır: yalnız yenilenen modelin kişileri yeniden pişer
## imza: dosyaların tam özetleri yerine o verinin kod imzası (veri/kod_imza.gd); "" ya da imza yoksa tam özetler
static func tuz_kod(imza := "") -> String:
	if not GDeri.acik():
		return ""
	if not _tuz_kod.has(imza):
		var s := "G%d" % GDeri.SURUM
		# G27: kavrama (parmak pozu, kalibrasyon, eşya modelleri) ve eşya kataloğu da (DÜZELTME 25)
		s += KodImza.al(imza, ["res://scripts/npc/g_deri.gd", "res://scripts/npc/g_deri_esleme.gd", "res://scripts/npc/g_deri_kadro_1453.gd", "res://scripts/npc/g_deri_pisir.gd",
				"res://scripts/npc/konus_govde.gd", "res://scripts/npc/klip_duzelt.gd",
				"res://scripts/npc/kavrama.gd", "res://scripts/npc/kol_kalkan.gd", "res://scripts/npc/g_ayak.gd", "res://scripts/npc/g_deri_kumas.gd",
				"res://scripts/npc/g_deri_durus.gd", "res://scripts/npc/g_deri_durus_veri.gd", "res://scripts/npc/g_deri_kucak.gd",
				"res://scripts/npc/kat_esitle.gd"])
		s += GDeri.g37_anahtar()
		var ek: Dictionary = {}
		if FileAccess.file_exists("res://assets/models/g/esya/esya_katalog.json"):
			var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/g/esya/esya_katalog.json"))
			if d is Dictionary:
				ek = d
		for a in ek.keys():
			s += "%s%d" % [a, int((ek[a] as Dictionary).get("bayt", 0))]
		var k := Esleme.katalog()
		var adlar := k.keys()
		adlar.sort()
		for a in adlar:
			s += "%s%s" % [a, (k[a] as Dictionary).get("beden", "")]
		# 26 Aralık: katalog baytı kaynak dosyanındır; pişen ağ içe aktarılmış dosyadan gelir (ice_iz.gd)
		for kl in ["esya", "silah"]:
			s += IceIz.klasor(kl)
		s += Kumas43.hepsi_imza()           # KUMAŞ 43: giysi verisi değişince kalabalık yeniden pişer
		_tuz_kod[imza] = s.md5_text()
	return _tuz_kod[imza]


## Kişi modelinin izi: katalogdaki baytı + içe aktarılmış dosyasının yazılış zamanı (pakette 0). Oturuşu ayrı modelden alanlarda
## (<ad>_isk) onun izi de
static func model_izi(ad: String) -> String:
	if not _model_iz.has(ad):
		var s := ""
		for a: String in [ad, ad + "_isk"]:
			if Esleme.katalog().has(a):
				var h := IceIz.hedef("res://assets/models/g/kadro/%s.glb" % a)
				s += "%d_%d," % [int((Esleme.katalog()[a] as Dictionary).get("bayt", 0)), FileAccess.get_modified_time(h) if h != "" else 0]
		_model_iz[ad] = s + ModelVeriIz.iz(ad)      # yüz, göz, duruş tablolarında bu modelin satırı
	return _model_iz[ad]


## ad'dan pişen ağ diske yazılmasın mı: o model (ya da eşyalardan, hayvanlardan biri) oyun açıldıktan sonra yenilendi
static func taze_model(ad: String) -> bool:
	if IceIz.biri_yeni(["esya", "silah", "hayvan"]):
		return true
	for a: String in [ad, ad + "_isk"]:
		if ad != "" and Esleme.katalog().has(a) and IceIz.yeni("res://assets/models/g/kadro/%s.glb" % a):
			return true
	return false


## Pişen ağ diske yazılmasın mı: modellerden biri oyun açıldıktan sonra yeniden içe aktarılmış
static func taze() -> bool:
	return IceIz.biri_yeni(["kadro", "esya", "silah", "hayvan"])


## Pişirilecek kişiye modeli hemen giydirir ve pozunu aktarır. Model yoksa null (eski pişirme).
static func hazirla(n: Node3D) -> Node3D:
	if not GDeri.acik():
		return null
	var g = GDeri.hemen(n)
	if g == null:
		return null
	g.poz_aktar()
	return g


## Modelin ağlarını (derilenmiş) dizilere ekler. inv: pişirilen kişinin kökünün tersi (kök uzayına). ton: köşe rengi.
static func deri_ekle(g: Node3D, inv: Transform3D, ton: Color, verts: PackedVector3Array, norms: PackedVector3Array,
		cols: PackedColorArray, uvs: PackedVector2Array, idx: PackedInt32Array) -> void:
	for p: Dictionary in deri_topla(g, inv, ton):
		deri_hesap(p, verts, norms, cols, uvs, idx)


## deri_ekle'nin ana iş parçacığı bölümü: iskeletin bu andaki pozu ve ağların dizileri (hesap sonra, istenirse başka çekirdekte)
static func deri_topla(g: Node3D, inv: Transform3D, ton: Color) -> Array:
	var out: Array = []
	var skel: Skeleton3D = g.skel
	skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
	var sk_xf := inv * skel.global_transform
	var ust_ := float(ust(str(g.ad)))
	var byz := beyaz_uv(str(g.ad))
	for c in g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var ortu := mi.has_meta("kucak_ortusu")
		if ortu and not mi.visible:
			continue
		var skin := mi.skin
		var bx: Array[Transform3D] = []
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = skel.find_bone(skin.get_bind_name(b))
			bx.append(sk_xf * skel.get_bone_global_pose(maxi(bi, 0)) * skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			out.append({"arr": mi.mesh.surface_get_arrays(si), "bx": bx, "sk_xf": sk_xf, "ust": ust_, "byz": byz, "ton": ton, "ortu": ortu})
	return out


## Saf hesap (düğüme ve ortak duruma dokunmaz: WorkerThreadPool'da koşabilir). p: deri_topla'nın bir öğesi
static func deri_hesap(p_: Dictionary, verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray,
		uvs: PackedVector2Array, idx: PackedInt32Array) -> void:
	var arr: Array = p_["arr"]
	# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
	if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
		return
	var bx: Array[Transform3D] = p_["bx"]
	var sk_xf: Transform3D = p_["sk_xf"]
	var ust_: float = p_["ust"]
	var boy_ := ust_ + float(DOKU + PAD)
	var byz: Vector2 = p_["byz"]
	var ton: Color = p_["ton"]
	var ortu: bool = p_["ortu"]
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var kc: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var n := v.size()
	var bpv := bo.size() / maxi(n, 1)
	var base := verts.size()
	var nvar := nr.size() >= n
	for k in n:
		var p := Vector3.ZERO
		var nn := Vector3.ZERO
		var top := 0.0
		var vk := v[k]
		var nk := nr[k] if nvar else Vector3.UP
		for j in range(k * bpv, k * bpv + bpv):
			var w := we[j]
			if w <= 0.0:
				continue
			var t := bx[bo[j]]
			p += (t * vk) * w
			if nvar:
				nn += (t.basis * nk) * w
			top += w
		if top <= 0.0:
			p = sk_xf * vk
			nn = sk_xf.basis * nk
		elif absf(top - 1.0) > 0.001:
			p /= top
		verts.append(p)
		norms.append(nn.normalized() if nn.length_squared() > 1e-12 else Vector3.UP)
		var ka := roundi(kc[k].a * 255.0) if kc.size() > k else 255
		cols.append(ton if ka < 237 or ka > 254 else Color(ton.r, ton.g, ton.b, ka / 255.0))      # KUMAŞ 43: bacak işareti
		if uv.size() <= k:
			uvs.append(byz)
		elif ortu:
			uvs.append(Vector2(uv[k].x * float(KUC_EN) / float(DOKU), (4.0 + uv[k].y * float(KUC_BOY)) / boy_))
		else:
			uvs.append(Vector2(uv[k].x, (ust_ + uv[k].y * float(DOKU)) / boy_))
	if ix.is_empty():
		for k in n:
			idx.append(base + k)
	else:
		for k in ix:
			idx.append(base + k)


## Kalabalık kopyasının ton rengi (köşe rengi): kaftan renginden deterministik, Esleme.TONLAR'dan
static func ton_rengi(kisi: Node3D) -> Color:
	var c = kisi.get("coat")
	var h := hash((c as Color).to_html()) if c is Color else 0
	return Esleme.TONLAR[Esleme.ton(h)]


## Modelli kalabalık ağının malzemesi: modelin dokusu (beyaz şeritli) × köşe rengi, karakter malzemesi gibi toon, gölge
## almaz, kenar ışığı, dış çizgi. Model başına bir kez.
static func malzeme(ad: String) -> Material:
	var key := "%s|%s" % [ad, Props.outlines] + Isik.ek()
	if _malz.has(key):
		return _malz[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _doku_al(ad)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.9
	m.metallic = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.5
	Isik.uygula(m)
	if Props.outlines:
		m.next_pass = CharKit._outline()
	_malz[key] = m
	return m


static func _doku_al(ad: String) -> Texture2D:
	if _doku.has(ad):
		return _doku[ad]
	_doku[ad] = ImageTexture.create_from_image(_doku_oku(ad))
	return _doku[ad]


## Doku diskte saklanır: her bölümde model başına 180 ms (modelin tamamı yüklenir, dokusu ekran kartından geri okunur, küçültülür) ana iş
## parçacığını tutuyordu (26'da 17 model, 3,0 sn; diskten 3-5 ms). Girdisi: modelin izi + kucak örtüsünün dosyası
static func _doku_oku(ad: String) -> Image:
	var iz := model_izi(ad)
	if iz == "":
		return _doku_resmi(ad)
	for a: String in [ad, ad + "_isk"]:
		if Esleme.katalog().has(a) and IceIz.yeni("res://assets/models/g/kadro/%s.glb" % a):      # oyun açıldıktan sonra yenilenmiş
			return _doku_resmi(ad)
		var kj := Kumas43.DIZIN + a + "_kucak.json"
		iz += FileAccess.get_md5(kj) if FileAccess.file_exists(kj) else "-"
	return HazirResim.al(HazirResim.yol("kisi_" + ad, ["res://scripts/npc/g_deri_pisir.gd", "res://scripts/npc/g_deri_kucak.gd"], iz + str(Kucak.ACIK), "kisi"), _doku_resmi.bind(ad))


static func _doku_resmi(ad: String) -> Image:
	var ps := load("res://assets/models/g/kadro/%s.glb" % ad) as PackedScene
	var im: Image = null
	if ps:
		var m := ps.instantiate() as Node3D
		for c in m.find_children("*", "MeshInstance3D", true, false):
			var mat := (c as MeshInstance3D).get_active_material(0) as BaseMaterial3D
			if mat and mat.albedo_texture:
				im = mat.albedo_texture.get_image()
				break
		m.free()
	if im == null or im.is_empty():
		im = Image.create(DOKU, DOKU, false, Image.FORMAT_RGB8)
		im.fill(Color(0.6, 0.6, 0.6))
	im = im.duplicate()
	if im.is_compressed():
		im.decompress()
	im.clear_mipmaps()
	im.convert(Image.FORMAT_RGB8)
	if im.get_width() != DOKU or im.get_height() != DOKU:
		im.resize(DOKU, DOKU, Image.INTERPOLATE_BILINEAR)
	var u := ust(ad)
	var yeni := Image.create(DOKU, u + DOKU + PAD, false, Image.FORMAT_RGB8)
	yeni.fill(Color.WHITE)
	yeni.blit_rect(im, Rect2i(0, 0, DOKU, DOKU), Vector2i(0, u))
	for r in 4:
		yeni.blit_rect(im, Rect2i(0, DOKU - 1, DOKU, 1), Vector2i(0, u + DOKU + r))
	if u > 0:
		var ko := Kucak._resim(str(Kucak._oku(_kucak_adi(ad)).get("doku", "")))
		if ko != null:
			ko.clear_mipmaps()
			ko.convert(Image.FORMAT_RGB8)
			if ko.get_width() != KUC_EN or ko.get_height() != KUC_BOY:
				ko.resize(KUC_EN, KUC_BOY, Image.INTERPOLATE_BILINEAR)
			for r in 4:      # kenar tekrarı: uzak basamakta komşu dokudan renk sızmasın
				yeni.blit_rect(ko, Rect2i(0, 0, KUC_EN, 1), Vector2i(0, r))
				yeni.blit_rect(ko, Rect2i(0, KUC_BOY - 1, KUC_EN, 1), Vector2i(0, 4 + KUC_BOY + r))
			yeni.blit_rect(ko, Rect2i(0, 0, KUC_EN, KUC_BOY), Vector2i(0, 4))
			for r in 8:
				yeni.blit_rect(yeni, Rect2i(KUC_EN - 1, 0, 1, KUC_UST), Vector2i(KUC_EN + r, 0))
	yeni.generate_mipmaps()
	return yeni


## LOD'lu ağ: Godot'nun LOD üretimi (meshoptimizer) UV dikişlerinde köşeleri kilitliyor; dokulu model ağında yalnız bir basamak
## çıkıyordu (uzaktaki kalabalıkta 3,6 bin üçgen; eski bebeğin pişmiş ağı 37'ye iniyordu). LOD dizinleri UV'siz (ve köşe
## rengi/ağırlıksız) kopyada üretilir, köşe sırası aynı olduğu için asıl (dokulu) ağa verilir.
static func lodlu_ag(arr: Array, mat: Material = null, ad := "") -> ArrayMesh:
	var out := ArrayMesh.new()
	# Dokulu ağda basamaklar kişi ağındaki gibi dikişleri korur: UV'siz basamak kumaşı komşu adaya geriyordu (10–20 m'deki
	# yeniçerinin sırtında beyaz zikzak lekeler; kör oylama 3, tests/_cevre/lod_leke.gd)
	var uvlu: bool = arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array and not (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array).is_empty()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lod_dizinleri_kisi(arr) if uvlu else lod_dizinleri(arr))
	if mat:
		out.surface_set_material(0, mat)
	if ad != "":
		out.surface_set_name(0, ad)
	return out


## Yüzey dizilerinin LOD dizinleri {kenar boyu: dizin} (UV'siz kopyada üretilir)
static func lod_dizinleri(arr: Array) -> Dictionary:
	var kopya := []
	kopya.resize(Mesh.ARRAY_MAX)
	kopya[Mesh.ARRAY_VERTEX] = arr[Mesh.ARRAY_VERTEX]
	kopya[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
	kopya[Mesh.ARRAY_INDEX] = arr[Mesh.ARRAY_INDEX]
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, kopya)
	im.generate_lods(25.0, 60.0, [])
	var lods := {}
	for l in im.get_surface_lod_count(0):
		lods[im.get_surface_lod_size(0, l)] = im.get_surface_lod_indices(0, l)
	return lods


## G30c: LOD basamakları UV'yi de taşıyarak (lod_dizinleri yalnız köşe/normal veriyor: sadeleştirme UV dikişlerini
## kaynaştırıyor, dokulu ağda doku kayıyor). Aynı ayarlar (25°, 60). HayvanPisir de bunu kullanır.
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


## 0.99.144 (yeni Fatih uzakta bronz): GDeri kişi ağının LOD'ları UV'siz kopyada üretiliyordu; Tripo atlası çok parçalı
## olduğundan sadeleştirme dikişleri kaynaştırıp üçgenleri komşu adalara geriyor, ağ 3–9 m'de (UV'siz hata eşiği küçük
## modelde: Fatih ilk basamak 0,0026, Nihat2 0,0131) yüz/sarık/eller atlasın kahverengi dolgusunu alıyordu. Kişi ağında
## basamaklar UV'li üretilir (dikişler korunur, daha az basamak); UV'siz basamaklardan yalnız UV'li en kaba basamaktan hem
## daha kaba hem daha az üçgenli olanlar eklenir (kişi ekranda birkaç on piksel; doku ayrıntısı görünmez).
## GDERI_LODUV0=1: eskisi (yalnız UV'siz).
static func lod_dizinleri_kisi(arr: Array) -> Dictionary:
	if OS.has_environment("GDERI_LODUV0"):
		return lod_dizinleri(arr)
	var lods := {}
	var uvsiz := {}
	if OS.get_thread_caller_id() == OS.get_main_thread_id():
		# HIZ (28 Aralık): iki sadeleştirme (ağ başına 45 + 30 ms) yan yana koşar
		var s := [{}]
		var is_ := WorkerThreadPool.add_task(func() -> void: s[0] = lod_dizinleri_uv(arr), true, "lod")
		uvsiz = lod_dizinleri(arr)
		Bekle.gorev(is_)
		lods = s[0]
	else:
		lods = lod_dizinleri_uv(arr)
		uvsiz = lod_dizinleri(arr)
	var esik := 0.0
	var en_az: int = (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	for k in lods:
		esik = maxf(esik, float(k))
		en_az = mini(en_az, (lods[k] as PackedInt32Array).size())
	for k in uvsiz:
		if float(k) > esik and (uvsiz[k] as PackedInt32Array).size() < en_az:
			lods[k] = uvsiz[k]
	return lods
