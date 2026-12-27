extends RefCounted
## KUMAŞ 43: giysinin içinden bacak, pantolon ve astar çıkmasın (Urban'ın önlüğü, kaftanlar, cüppeler).
## Kök: giysi köşesi ile altındaki bacak ayrı kemiklere bağlıydı; bacak öne gidince kumaş geride kalıyor, altındaki pantolon ya da
## giysiyle pantolonu birleştiren iç yüz kumaşın önüne geçiyordu. GLB'ler değişmez: tools/model/kumas43.py oyunun kendi pozlarında
## (tests/_kumas43/poz_dok.gd) çözer, tools/model/kumas43_paketle.py modelin yanına veri yazar (assets/models/g/kadro/kumas/<ad>.json):
##  - kumaş köşelerinin yeni ağırlıkları (dinlenme duruşu aynı kalır),
##  - kumaşın altında görünmeyen bacak yüzünün eksenine çekilmesi (görünen paçada sıfır),
##  - dinlenmede görünmeyen, pozda ancak delerek görünen iç üçgenlerin listesi (atılır),
##  - yanlış renkte kalmış astar üçgenleri ve komşu kumaşın rengi,
##  - bacak yüzünün köşeleri: köşe renginin alfasında ISARET + sınıf (kontur maskesi ve yüz etiketleri bu değerleri kullanmaz).
##    Gölgelendirici (scripts/level/isik.gd KOSE) işaretli köşeyi bakış doğrultusunda birkaç santim geride sınar: bacak
##    kumaşı birkaç santim geçse de önde kumaş çizilir. Ekrandaki yer, siluet ve ışık değişmez.
##  - ETEK BALDIRI: diz ekleminde iki ek kemik (L_CalfEtek, R_CalfEtek; etek_iskelet, etek_guncelle). Eteğin diz altı gerçek baldıra değil
##    buna bağlıdır: yürürken kumaş topukla havaya kalkmaz, sarkar; otururken ve çömelirken baldırla iner.
##  - PELERİN: arkada sarkan pelerin tek kemikle (PelerinEtek) kalçadan salınır; en geride kalan topuk pelerini arkaya iter, içinden geçmez.
## Köşe kimliği konumdur (ağ uzayı, 0,1 mm): içe aktarım köşe sırasını değiştirse de, yüz ekibi GLB'nin ağzını değiştirse de tutar.
## GDERI_KUMAS0=1: eski giysi.

const DIZIN := "res://assets/models/g/kadro/kumas/"
const SURUM := 5
## Derinlik payı işareti, köşe alfası (0-255) = ISARET + 0 bacak yüzü, 1 ayak, 2 dinlenmede hiç görünmeyen bacak, 3 giysinin iç yüzü (yalnız
## kameraya sırtı dönükken), 4 küçük pay (dinlenme görüntüsü bozulmasın), 5 uzun cüppenin ayağı (kalktıkça geri), 6 aynısının dinlenmede örtülü yüzü, 7-14 kısa eteklinin
## bacağı (durma yüksekliği 10 cm adımla; kalkınca geri). Paylar: isik.gd KOSE
const ISARET := 240.0
const KAT := 10000.0           # konum anahtarı: 0,1 mm
const KAY := 100000.0          # köşe kayması: 0,01 mm

## Sınıfın köşe alfası. 252-254 yüzün etiketleridir (diş, ağız içi, dudak: tools/yuz/agiz3.py): 12-14. sınıflar 237-239'a yazılır
static func isaret(sinif: int) -> float:
	return ISARET + sinif - (15.0 if sinif >= 12 else 0.0)


static var _katalog := {}
static var _okundu := false


static func acik() -> bool:
	return not OS.has_environment("GDERI_KUMAS0")


## Ağ önbelleği (g_deri) anahtarı: verinin özeti (kumas_katalog.json); veri yoksa ya da kapalıysa boş
static func imza(ad: String) -> String:
	if not acik():
		return ""
	return "%d%s" % [SURUM, _kat()[ad]] if _kat().has(ad) else ""


## Kalabalık tuzu (g_deri_pisir): bütün verinin özeti
static func hepsi_imza() -> String:
	return "K%d%s" % [SURUM, str(_kat()).md5_text()] if acik() and not _kat().is_empty() else ""


static func _kat() -> Dictionary:
	if not _okundu:
		_okundu = true
		if FileAccess.file_exists(DIZIN + "kumas_katalog.json"):
			var d = JSON.parse_string(FileAccess.get_file_as_string(DIZIN + "kumas_katalog.json"))
			if d is Dictionary:
				_katalog = d
	return _katalog


static func _anahtar(p: Vector3) -> int:
	return ((roundi(p.x * KAT) + 32768) << 32) | ((roundi(p.y * KAT) + 32768) << 16) | (roundi(p.z * KAT) + 32768)


static var IZ := false      # deneme: ilk yerinden bulunan köşe sayısını yazar
static var DOK := ""        # deneme (IZ ile): köşelerin arandığı andaki yerleri bu klasöre yazılır (arac/kadro/kumas_esle.py yenile bununla anahtarları tazeler)

## Yüzey dizilerini yerinde düzeltir. bag: bağ sırası → kemik adı. Döner: uygulandı mı
## ilk: köşelerin GLB'deki yeri. El küçültme, omuz ve genişlik düzeltmesi köşeyi önceden oynatıyor; veri özgün yerden tanıdığı için
## manşet, bilek ve omuz köşelerinin boyası/ağırlığı oyunda hiç uygulanmıyordu (Lütfi'nin bileğindeki lekeler). Sonradan eklenen köşe
## (astar kopyası) şimdiki yerinden aranır
static func uygula(arr: Array, ad: String, bag: PackedStringArray, bpv: int, ilk := PackedVector3Array()) -> bool:
	if imza(ad) == "" or bpv < 4 or not arr[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(DIZIN + ad + ".json"))
	if not d is Dictionary or int(d.get("surum", 0)) != SURUM:
		return false
	var h := Marshalls.base64_to_raw(str(d["veri"])).decompress(int(d["boy"]), FileAccess.COMPRESSION_DEFLATE)
	if h.size() != int(d["boy"]):
		push_warning("KUMAS43 %s: veri okunamadı" % ad)
		return false
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var n := int(d["n"])
	var o := 0
	var sira := {}                    # konum anahtarı → düğüm sırası
	for i in n:
		sira[((h.decode_s16(o) + 32768) << 32) | ((h.decode_s16(o + 2) + 32768) << 16) | (h.decode_s16(o + 4) + 32768)] = i
		o += 6
	# köşe → düğüm (yuvarlama sınırındaki köşe için komşu anahtarlara da bakılır)
	var dug := PackedInt32Array()
	dug.resize(v.size())
	dug.fill(-1)
	var bulunan := {}
	var kac := 0
	for k in v.size():
		var p := ilk[k] if k < ilk.size() else v[k]
		var i: int = sira.get(_anahtar(p), -1)
		if i < 0:
			i = _komsu(sira, p)
		if IZ and i >= 0 and k < ilk.size() and sira.get(_anahtar(v[k]), -1) < 0 and _komsu(sira, v[k]) < 0:
			kac += 1
		dug[k] = i
		if i >= 0:
			bulunan[i] = true
	if IZ:
		print("KUMAS43IZ %s dugum=%d/%d ilk_yerinden=%d kose" % [ad, bulunan.size(), n, kac])
		if DOK != "":
			var f := FileAccess.open(DOK.path_join(ad + ".bin"), FileAccess.WRITE)
			f.store_32(v.size())
			f.store_32(ilk.size())
			f.store_32(ix.size())
			f.store_buffer(ilk.to_byte_array())
			f.store_buffer(v.to_byte_array())
			f.store_buffer((arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array).to_byte_array())
			f.store_buffer(ix.to_byte_array())
			f.close()
	if bulunan.size() < n * 0.9:
		push_warning("KUMAS43 %s: model değişmiş (%d/%d köşe tuttu), giysi düzeltmesi uygulanmadı" % [ad, bulunan.size(), n])
		return false
	var ozg := _ozgun_yer(v, ilk) if d.has("ge") else PackedInt64Array()      # köşelerin GLB'deki yeri, daha hiçbiri oynamadan
	# UÇ DÜZELTME ("uc"): modele işlenmiş testere dişi şal ucu ve sivri pelerin köşesi düzgün eğriye çekilir. Kayma konuma bağlıdır,
	# GLB değişmez (değişse yukarıdaki köşe eşleşmesi kopar). Üreten: arac/kadro/etek_duz.py
	if d.has("uc"):
		var un := int(d["uc"]["n"])
		var uh := Marshalls.base64_to_raw(str(d["uc"]["veri"])).decompress(un * 12, FileAccess.COMPRESSION_DEFLATE)
		var us := {}
		for i in (un if uh.size() == un * 12 else 0):
			us[((uh.decode_s16(i * 12) + 32768) << 32) | ((uh.decode_s16(i * 12 + 2) + 32768) << 16) | (uh.decode_s16(i * 12 + 4) + 32768)] = i
		for k in v.size():
			var p := ilk[k] if k < ilk.size() else v[k]
			var i: int = us.get(_anahtar(p), -1)
			if i < 0:
				i = _komsu(us, p)
			if i >= 0:
				v[k] += Vector3(uh.decode_s16(i * 12 + 6), uh.decode_s16(i * 12 + 8), uh.decode_s16(i * 12 + 10)) / KAT
	# Ağırlık
	var kem: Array = d["kemik"]
	var bag_of := PackedInt32Array()
	for a in kem:
		var bi := bag.find(str(a))
		bag_of.append(bi if bi >= 0 else bag.find("Pelvis" if str(a) == PELERIN else str(a).trim_suffix("Etek")))
	var nw := int(d["nw"])
	var ag_y := PackedInt32Array()    # düğüm → ağırlık kaydı
	ag_y.resize(n)
	ag_y.fill(-1)
	for i in nw:
		ag_y[h.decode_u16(o + i * 10)] = o + i * 10 + 2
	o += nw * 10
	# Kayma
	var nd := int(d["nd"])
	var ky := {}
	for i in nd:
		ky[h.decode_u16(o)] = Vector3(h.decode_s16(o + 2), h.decode_s16(o + 4), h.decode_s16(o + 6)) / KAY
		o += 8
	for k in v.size():
		var i := dug[k]
		if i < 0:
			continue
		var q := ag_y[i]
		if q >= 0:
			var top := 0
			for j in 4:
				top += h[q + 4 + j]
			for j in bpv:
				if j < 4 and bag_of[h[q + j]] >= 0:
					bo[k * bpv + j] = bag_of[h[q + j]]
					we[k * bpv + j] = float(h[q + 4 + j]) / top
				else:
					bo[k * bpv + j] = 0
					we[k * bpv + j] = 0.0
		if ky.has(i):
			v[k] += ky[i]
	# Üçgenler: atılan ve yeniden boyanan (yönlü üçlü, en küçük düğümden başlar)
	var ng := int(d["ng"])
	if ng > 0:
		_renkli(arr, v.size())
		var is_ := PackedByteArray()
		is_.resize(n)
		for i in ng:
			var q := h.decode_u16(o)
			is_[q & 0xfff] = 1 + (q >> 12)
			o += 2
		var cl: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		for k in v.size():
			if dug[k] >= 0 and is_[dug[k]] > 0 and cl[k].a > 0.999:
				cl[k].a = isaret(is_[dug[k]] - 1) / 255.0
		arr[Mesh.ARRAY_COLOR] = cl
	var na := int(d["na"])
	var at := {}
	for i in na:
		at[_uclu(h.decode_u16(o), h.decode_u16(o + 2), h.decode_u16(o + 4))] = -1
		o += 6
	var nb := int(d["nb"])
	for i in nb:
		at[_uclu(h.decode_u16(o), h.decode_u16(o + 2), h.decode_u16(o + 4))] = h.decode_u16(o + 6)
		o += 8
	if na + nb > 0:
		var renk: Array = d.get("renk", [])         # [u, v, ton]
		var yx := PackedInt32Array()
		var ek := {}                                 # renk × köşe → yeni köşe
		var yeni: Array[Vector2i] = []
		var vn := v.size()
		for t in ix.size() / 3:
			var a := ix[t * 3]
			var b := ix[t * 3 + 1]
			var c := ix[t * 3 + 2]
			var r := -2
			if dug[a] >= 0 and dug[b] >= 0 and dug[c] >= 0:
				r = at.get(_uclu(dug[a], dug[b], dug[c]), -2)
			if r == -1:
				continue
			if r >= 0:
				for k: int in [a, b, c]:
					var e := r * vn + k
					if not ek.has(e):
						ek[e] = vn + yeni.size()
						yeni.append(Vector2i(k, r))
					yx.append(ek[e])
			else:
				yx.append(a)
				yx.append(b)
				yx.append(c)
		ix = yx
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_BONES] = bo
		arr[Mesh.ARRAY_WEIGHTS] = we
		if not yeni.is_empty():
			_cogalt(arr, yeni, vn, renk)
			v = arr[Mesh.ARRAY_VERTEX]
			bo = arr[Mesh.ARRAY_BONES]
			we = arr[Mesh.ARRAY_WEIGHTS]
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_BONES] = bo
	arr[Mesh.ARRAY_WEIGHTS] = we
	arr[Mesh.ARRAY_INDEX] = ix
	if d.has("ge"):
		_geri_al(arr, d["ge"], ozg)
	return true


## ASTARI GERİ AL ("ge"). g_deri'nin etek astarı koyu köşeli üçgeni eteğin baskın renginde DÜZ boyar; koyu yer astar değil de başka bir
## kumaşsa (Kanuni'nin koyu kırmızı iç entarisi, sarı kaftanla ton farkı eşiğin altında) kumaş sınırı ağın üçgenleri boyunca testere dişi
## oluyordu. Listedeki üçgen özgün dokusuna döner (köşe başına UV) ya da yanındaki kumaşın düz rengini alır (üç UV aynı). Üçgen GLB'deki
## köşe yerlerinden tanınır (0,1 mm, yönlü). Kayıt: 9 x s16 yer, 6 x u16 UV (x/65535), u16 ton (0: köşenin kendi rengi, yoksa binde).
## Üreten: C:/oyun/arac/kadro/astar_sec.py (oyundaki ağ ve duruşlarla ölçer)
static func _ozgun_yer(v: PackedVector3Array, ilk: PackedVector3Array) -> PackedInt64Array:
	var r := PackedInt64Array()
	r.resize(v.size())
	var yer := {}
	for k in v.size():
		if k < ilk.size():
			r[k] = _anahtar(ilk[k])
			yer[v[k]] = r[k]
		else:
			r[k] = yer.get(v[k], _anahtar(v[k]))      # astar kopyası asıl köşesinin yanında doğar
	return r


static func _geri_al(arr: Array, g: Dictionary, ozg: PackedInt64Array) -> void:
	var n := int(g["n"])
	var h := Marshalls.base64_to_raw(str(g["veri"])).decompress(n * 32, FileAccess.COMPRESSION_DEFLATE)
	if h.size() != n * 32:
		push_warning("KUMAS43: astar listesi okunamadı")
		return
	var sira := {}                    # köşe yeri → küçük kimlik
	var kay := {}                     # yönlü üçlü → [kayıt, üçlüdeki ilk köşenin kayıttaki sırası]
	for i in n:
		var u := PackedInt32Array([0, 0, 0])
		for j in 3:
			var q := i * 32 + j * 6
			var a := ((h.decode_s16(q) + 32768) << 32) | ((h.decode_s16(q + 2) + 32768) << 16) | (h.decode_s16(q + 4) + 32768)
			if not sira.has(a):
				sira[a] = sira.size()
			u[j] = sira[a]
		kay[_uclu(u[0], u[1], u[2])] = [i, u]
	var kim := PackedInt32Array()
	kim.resize(ozg.size())
	for k in ozg.size():
		kim[k] = sira.get(ozg[k], -1)
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var vn: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var ek := {}                      # köşe + UV → yeni köşe
	var yeni: Array = []              # [asıl köşe, uv, ton]
	for t in ix.size() / 3:
		var a := ix[t * 3]
		var b := ix[t * 3 + 1]
		var c := ix[t * 3 + 2]
		if a >= kim.size() or b >= kim.size() or c >= kim.size() or kim[a] < 0 or kim[b] < 0 or kim[c] < 0:
			continue
		var r = kay.get(_uclu(kim[a], kim[b], kim[c]))
		if r == null:
			continue
		for j in 3:
			var k := ix[t * 3 + j]
			var q: int = int(r[0]) * 32 + 18 + (r[1] as PackedInt32Array).find(kim[k]) * 4
			var e := (k << 32) | (h.decode_u16(q) << 16) | h.decode_u16(q + 2)
			if not ek.has(e):
				ek[e] = vn + yeni.size()
				yeni.append([k, Vector2(h.decode_u16(q), h.decode_u16(q + 2)) / 65535.0, h.decode_u16(int(r[0]) * 32 + 30) / 1000.0])
			ix[t * 3 + j] = ek[e]
	if yeni.is_empty():
		return
	_renkli(arr, vn)
	for ai in Mesh.ARRAY_MAX:
		if ai == Mesh.ARRAY_INDEX or arr[ai] == null:
			continue
		var dz = arr[ai]
		if not (dz is PackedVector3Array or dz is PackedVector2Array or dz is PackedColorArray or dz is PackedFloat32Array \
				or dz is PackedInt32Array or dz is PackedByteArray) or dz.size() % vn != 0:
			continue
		var adim: int = dz.size() / vn
		for e: Array in yeni:
			for st in adim:
				dz.append(dz[int(e[0]) * adim + st])
		arr[ai] = dz
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var cl: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in yeni.size():
		uv[vn + i] = yeni[i][1]
		var ton: float = yeni[i][2] if yeni[i][2] > 0.0 else 1.0
		cl[vn + i] = Color(ton, ton, ton, cl[vn + i].a)
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_INDEX] = ix


## ETEK BALDIRI. Dönüşü, uylukla katı gitmek ile gerçek baldır arasında (iki dönüşün arasındaki yayda) düşeye en yakın yerdedir; ucu
## zemini geçecekse baldıra doğru kalkar (diz çökme, yerde oturma). Aynı hesap: tests/_kumas43/olc.py _etek_poz.
const ETEK_BOY := 0.85         # etek ucu: dizden bileğe boyun bu kesrinde
const ETEK_ITME := deg_to_rad(35.0)      # kumaş gerçek baldırdan en çok bu kadar geri kalır
const PELERIN := "PelerinEtek"
const PEL_EN := deg_to_rad(80.0)
static var _etek_skin := {}
static var _pel_par := {}         # ad → {c, boy, r0, yok, prof, nokta} (kumas43.py pelerin_kur; ağ uzayı)


## Kemikler (iskelet örneğe özgü) ve bağlar (Skin paylaşımlı: model ve ağ başına bir kez kopyalanır). Veri istemiyorsa boş döner.
static func etek_iskelet(model: Node3D, skel: Skeleton3D, ad: String) -> Array:
	var im := str(_kat().get(ad, ""))
	if not acik() or im == "":
		return []
	var yer := {"yer": model.find_children("*", "MeshInstance3D", true, false), "son": 0.0}
	if not (im.begins_with("E") or im.begins_with("P")):
		return [yer]
	var pel := _pelerin_par(ad) if im.begins_with("P") else {}
	var kem: Array = []
	for yan in ["L_", "R_"]:
		var th := skel.find_bone(yan + "Thigh")
		var ca := skel.find_bone(yan + "Calf")
		var ft := skel.find_bone(yan + "Foot")
		if th < 0 or ca < 0 or ft < 0:
			return [yer]
		kem.append([th, ca, ft])
	var o: Array = []
	for i in 2:
		var bi := skel.get_bone_count()
		skel.add_bone(["L_CalfEtek", "R_CalfEtek"][i])
		skel.set_bone_parent(bi, kem[i][0])
		skel.set_bone_rest(bi, skel.get_bone_rest(kem[i][1]))
		skel.reset_bone_pose(bi)
		o.append({"th": kem[i][0], "ca": kem[i][1], "kem": bi})
	var kalca := skel.find_bone("Pelvis")
	var pk := {}
	if not pel.is_empty() and kalca >= 0:
		pk = {"pel": pel, "kalca": kalca, "kem": skel.get_bone_count()}
		skel.add_bone(PELERIN)
		skel.set_bone_parent(pk["kem"], kalca)
		skel.reset_bone_pose(pk["kem"])
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var bag := {}
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			bag[bi if bi >= 0 else skel.find_bone(mi.skin.get_bind_name(b))] = mi.skin.get_bind_pose(b)
		if not (bag.has(kem[0][1]) and bag.has(kem[1][1]) and bag.has(kem[0][0]) and bag.has(kem[1][0])):
			continue
		var key := "%s|%s|%d" % [ad, mi.name, mi.skin.get_bind_count()]      # dirsek ve yen kemikleri bağ sayısını değiştirir
		var sk: Skin = _etek_skin.get(key)
		if sk == null:
			sk = mi.skin.duplicate()
			for i in 2:
				sk.add_named_bind(["L_CalfEtek", "R_CalfEtek"][i], bag[kem[i][1]])
			if not pk.is_empty() and bag.has(kalca):
				sk.add_named_bind(PELERIN, bag[kalca])
			_etek_skin[key] = sk
		mi.skin = sk
		if not pk.is_empty() and not pk.has("bag") and bag.has(kalca):
			pk["bag"] = bag[kalca]
			var nk: Array = []
			for n: Array in pel["nokta"]:
				var b := skel.find_bone(n[0])
				if bag.has(b):
					nk.append([b, (bag[b] as Transform3D) * (n[1] as Vector3)])      # nokta kemik uzayında
			pk["nokta"] = nk
		for i in 2:
			if o[i].has("T0"):
				continue
			var ci := (bag[kem[i][1]] as Transform3D).affine_inverse()
			var ayak: Vector3 = (bag[kem[i][2]] as Transform3D).affine_inverse().origin if bag.has(kem[i][2]) else ci * skel.get_bone_rest(kem[i][2]).origin
			o[i]["T0"] = (bag[kem[i][0]] as Transform3D).basis.orthonormalized() * ci.basis.orthonormalized()      # baldırın uyluktaki dinlenme dönüşü
			o[i]["d0"] = (ci.basis.orthonormalized().inverse() * (ayak - ci.origin)).normalized()                  # baldır ekseninin bilek yönü (kemik uzayı)
			o[i]["boy"] = (ayak - ci.origin).length() / ci.basis.get_scale().y
	if not (o[0].has("T0") and o[1].has("T0")):
		return [yer]
	if pk.has("bag"):
		o.append(pk)
	o.append(yer)
	return o


## Zeminin ağın köküne göre yüksekliği (yürüyen, oturan, çömelen kişide kök zeminin 6-60 cm altına iner). Derinlik payı zemine yakın köşede
## olmamalı, yoksa zemin ayakkabının tabanını örter. Kişi başına gölgelendirici değişkeni yok (temas_golge.gd: ~256 ağ sınırı); yükseklik ağın
## z ekseninin uzunluğuna yazılır (1 m = binde 2; en çok 0,5 mm en farkı), isik.gd KOSE x ile z uzunluğunun oranından okur.
const YER_K := 0.002
static func _yer_yaz(e: Dictionary, zemin: float) -> void:
	var l: Array = e["yer"]
	if l.is_empty():
		return
	var d := snappedf(clampf(zemin - (l[0] as MeshInstance3D).global_position.y, -1.2, 1.2), 0.002)
	if d == float(e["son"]):
		return
	e["son"] = d
	for mi: MeshInstance3D in l:      # hepsi aynı kökte (yalnız ilki yazılıyordu)
		var b := mi.basis.orthonormalized()
		var x := mi.basis.x.length()
		mi.basis = b * Basis.from_scale(Vector3(x, mi.basis.y.length(), x * (1.0 + YER_K * d)))


static func _pelerin_par(ad: String) -> Dictionary:
	if not _pel_par.has(ad):
		var r := {}
		var yol := DIZIN + ad + ".json"      # kumaş verisi olmayan kişi (çoğu ünlü): boş dosya okunup günlüğe hata yazılıyordu
		var d = JSON.parse_string(FileAccess.get_file_as_string(yol)) if FileAccess.file_exists(yol) else null
		if d is Dictionary and d.has("pelerin") and int(d.get("surum", 0)) == SURUM:
			var p: Dictionary = d["pelerin"]
			var nk: Array = []
			for n: Array in p["nokta"]:
				nk.append([str(n[0]), Vector3(n[1], n[2], n[3])])
			r = {"c": Vector3(p["c"][0], p["c"][1], p["c"][2]), "boy": float(p["boy"]), "r0": float(p["r0"]), "yok": float(p["yok"]),
				"prof": PackedFloat32Array(p["prof"]), "nokta": nk}
		_pel_par[ad] = r
	return _pel_par[ad]


## Aynı dönüş mü (0,9999999 eşiği tek duyarlıklı sayının hata payında: kıpırdamayan kemik de yazılıyor, iskelet boşuna güncelleniyordu)
static func _ayni(a: Quaternion, b: Quaternion) -> bool:
	return a.is_equal_approx(b) or a.is_equal_approx(-b)


## Pelerin: kalçayla katı; en geride kalan bacak noktası iç yüzünü geçecekse o kadar arkaya döner. Aynı hesap: tests/_kumas43/olc.py pelerin_poz
static func _pelerin_guncelle(skel: Skeleton3D, e: Dictionary) -> bool:
	var par: Dictionary = e["pel"]
	var bag: Transform3D = e["bag"]
	var c: Vector3 = par["c"]
	var prof: PackedFloat32Array = par["prof"]
	var r0: float = par["r0"]
	var boy: float = par["boy"]
	var ters := (skel.get_bone_global_pose(e["kalca"]) * bag).affine_inverse()
	var a := 0.0
	for n: Array in e["nokta"]:
		var q: Vector3 = ters * (skel.get_bone_global_pose(n[0]) * (n[1] as Vector3)) - c
		var ro := Vector2(q.x, q.y).length()
		if ro <= r0:
			continue
		var u := clampf((ro - r0) / (boy - r0), 0.0, 1.0) * (prof.size() - 1)
		var i := mini(int(u), prof.size() - 2)
		var k := clampf((boy + float(par["yok"]) - ro) / float(par["yok"]), 0.0, 1.0)
		a = maxf(a, (atan2(-q.x, -q.y) - lerpf(prof[i], prof[i + 1], u - i)) * k * k * (3.0 - 2.0 * k))
	a = minf(a, PEL_EN)
	var R := Basis(Vector3.BACK, -a)           # -y'deki nokta -x'e (arkaya) gider
	var L := bag * Transform3D(R, c - R * c) * bag.affine_inverse()
	var r := L.basis.orthonormalized().get_rotation_quaternion()
	var bi: int = e["kem"]
	if _ayni(r, skel.get_bone_pose_rotation(bi)) and L.origin.is_equal_approx(skel.get_bone_pose_position(bi)):
		return false
	skel.set_bone_pose_rotation(bi, r)
	skel.set_bone_pose_position(bi, L.origin)
	return true


## Kare başına, bacakların son pozuyla. Döner: kemikler değişti mi
static func etek_guncelle(skel: Skeleton3D, etek: Array, zemin: float) -> bool:
	var g := skel.global_transform
	var asagi := (g.basis.inverse() * Vector3.DOWN).normalized()
	var degisti := false
	for e: Dictionary in etek:
		if e.has("yer"):
			_yer_yaz(e, zemin)
			continue
		if e.has("pel"):
			degisti = _pelerin_guncelle(skel, e) or degisti
			continue
		var T := skel.get_bone_global_pose(e["th"])
		var C := skel.get_bone_global_pose(e["ca"])
		var Rt := T.basis.orthonormalized() * (e["T0"] as Basis)
		var Rc := C.basis.orthonormalized()
		var yuk := maxf((g * C.origin).y - zemin, 0.0) / maxf(ETEK_BOY * float(e["boy"]) * C.basis.get_scale().y * g.basis.get_scale().y, 0.0001)
		var q := Quaternion(Rc * Rt.inverse()).normalized()
		if q.w < 0.0:
			q = -q
		var ac := q.get_angle()
		var don := Rt
		if ac > 0.01:
			var ek := q.get_axis().normalized()
			var u: Vector3 = Rt * (e["d0"] as Vector3)
			var c0 := ek.dot(u) * ek.dot(asagi)
			var c1 := u.dot(asagi) - c0
			var c2 := ek.cross(u).dot(asagi)
			var xt := atan2(c2, c1)
			var x := xt
			if xt < 0.0 or xt > ac:
				x = 0.0 if c1 >= c1 * cos(ac) + c2 * sin(ac) else ac
			var rr := sqrt(c1 * c1 + c2 * c2)
			if c0 + c1 * cos(x) + c2 * sin(x) > minf(yuk, 1.0) and rr > 0.000001:
				x = minf(maxf(x, xt + acos(clampf((minf(yuk, 1.0) - c0) / rr, -1.0, 1.0))), ac)
			x = maxf(x, ac - ETEK_ITME)          # baldır kumaşı arkadan iter: koşarken topuk çok kalkınca kumaş da kalkar
			don = Basis(ek, x) * Rt
		var r := Quaternion(T.basis.orthonormalized().inverse() * don).normalized()
		var bi: int = e["kem"]
		if not _ayni(r, skel.get_bone_pose_rotation(bi)):
			skel.set_bone_pose_rotation(bi, r)
			degisti = true
		var p := skel.get_bone_pose_position(e["ca"])
		if not p.is_equal_approx(skel.get_bone_pose_position(bi)):
			skel.set_bone_pose_position(bi, p)
			degisti = true
		var s := skel.get_bone_pose_scale(e["ca"])
		if not s.is_equal_approx(skel.get_bone_pose_scale(bi)):
			skel.set_bone_pose_scale(bi, s)
			degisti = true
	return degisti


static func _komsu(sira: Dictionary, p: Vector3) -> int:
	var q := p * KAT
	for e in 3:
		var kes := absf(q[e] - floorf(q[e]) - 0.5)
		if kes < 0.06:
			var r := q
			r[e] = floorf(q[e]) if roundi(q[e]) > floorf(q[e]) else floorf(q[e]) + 1.0
			var i: int = sira.get(_anahtar(r / KAT), -1)
			if i >= 0:
				return i
	return -1


static func _uclu(a: int, b: int, c: int) -> int:
	if b < a and b < c:
		return (b << 32) | (c << 16) | a
	if c < a and c < b:
		return (c << 32) | (a << 16) | b
	return (a << 32) | (b << 16) | c


static func _renkli(arr: Array, vn: int) -> void:
	if not (arr[Mesh.ARRAY_COLOR] is PackedColorArray) or (arr[Mesh.ARRAY_COLOR] as PackedColorArray).size() != vn:
		var c1 := PackedColorArray()
		c1.resize(vn)
		c1.fill(Color(1, 1, 1, 1))
		arr[Mesh.ARRAY_COLOR] = c1


## Boyanan üçgenlerin köşeleri çoğaltılır (öbür üçgenlerin dokusu bozulmasın); UV tek noktaya, köşe rengi tona
static func _cogalt(arr: Array, yeni: Array[Vector2i], vn: int, renk: Array) -> void:
	_renkli(arr, vn)
	for ai in Mesh.ARRAY_MAX:
		if ai == Mesh.ARRAY_INDEX or arr[ai] == null:
			continue
		var dz = arr[ai]
		if not (dz is PackedVector3Array or dz is PackedVector2Array or dz is PackedColorArray or dz is PackedFloat32Array \
				or dz is PackedInt32Array or dz is PackedByteArray) or dz.size() % vn != 0:
			continue
		var adim: int = dz.size() / vn
		for e in yeni:
			for st in adim:
				dz.append(dz[e.x * adim + st])
		arr[ai] = dz
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var cl: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in yeni.size():
		var r: Array = renk[yeni[i].y]
		uv[vn + i] = Vector2(r[0], r[1])
		cl[vn + i] = Color(r[2], r[2], r[2], cl[vn + i].a)
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = cl
