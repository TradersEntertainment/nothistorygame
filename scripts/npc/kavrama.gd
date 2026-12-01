extends RefCounted
## G27 KAVRAMA: parmaklı kadro modellerinin (L_|R_ + Thumb|Index|Middle|Ring|Pinky + 1..4, avuç ortası L_Avuc|R_Avuc)
## eli. KARAR 1: eşya Rig pivotunda kalır, EL EŞYAYA GİDER. Bu dosya üç şey verir:
##   1. el_bilgi: model ve el başına bir kez (önbellekli) dinlenmedeki el çerçevesi (boğum hattı k0: serçeden işarete,
##      parmak yönü f0: Middle1→Middle4, avuç normali n0: avucun baktığı yan; T-pozda aşağı), avuç ortasının el kemiği
##      uzayındaki yeri ve her parmak ekleminin kıvırma ekseni (dünya ekseni = parmak yönü × avuç normali, kemiğin dinlenme
##      uzayına çevrilir; pozitif açı parmağı avuca büker; Tripo kemiklerinin yerel eksenleri parmaktan parmağa farklı).
##   2. parmak_yaz: tutuş türüne göre parmak pozu. Güç tutuşunda açılar kabza yarıçapından hesaplanır: parmak, avuç
##      ortasına dayanan silindirin çevresine (2B, parmak düzleminde) eklem eklem sarılır; başparmak karşıdan kapanır.
##   3. el_hedef: eşyanın kabza noktası P ve ekseni A (uç yönü) için el kemiğinin iskelet uzayındaki hedef konumu ve
##      küresel dönmesi: boğum hattı A'ya, parmak yönü ön kolun A'ya dik izdüşümüne hizalanır; avuç ortası kabzanın
##      yüzeyinde (P − n × (r + avuç kalınlığı)).
## Kalibrasyon tablosu (TABLO): eşyanın KENDİ uzayında (eşya kök düğümü; metre): eksen (uç yönü), kabza aralığı [a, b]
## (sabit kabzada a = b), yarıçap r, tutuş türü, seçim ("yakin": bebeğin avucuna en yakın; "ideal": dirsek bükük rahat
## tutuş noktasına en yakın, uzun saplarda), boy (oyun boyu; KARAR 5) ve gerçek boy (ayrı sütun). Eşya düğümü kuran
## dosyada set_meta("esya_tur", <anahtar>) alır (DÜZELTME 10); kalkan Rig.arm_shield'den tanınır.

const PARMAK := ["Thumb", "Index", "Middle", "Ring", "Pinky"]
## Avucun yarı kalınlığı (m): avuç ortası kemiği elin ortasında; kabza avucun yüzeyine dayanır
const AVUC_YARI := 0.014
## Parmak yarı kalınlığı (m): sarılan silindirin yarıçapına eklenir
const PARMAK_YARI := 0.009
## Rahat el (Hedef 1): kök, orta, uç eklem; başparmak hafif içe
const RAHAT := [20.0, 26.0, 12.0]
const RAHAT_BAS := [8.0, 10.0, 6.0]
## Güç tutuşunda başparmak (kabzayı karşıdan kapar)
const GUC_BAS := [30.0, 30.0, 25.0]
## Başparmak karşıtlığı (derece): rahat elde hafif, güç tutuşunda kabzanın altına
const KARSI_RAHAT := 12.0
const KARSI_GUC := 45.0

const TABLO := {
	# Mızrak (Soldier.equip 2,7 m; Person.equip 2,6 m): sap yerel +Y, sapın elde tutulabilir aralığı
	"spear": {"tur": "guc", "eksen": Vector3.UP, "a": -0.3, "b": 1.1, "r": 0.024, "sec": "ideal", "boy": 2.7, "gercek": 2.5},
	# Kılıç (Blades.kilij; kabza -0,10..0,06, balçak 0,07): kabzanın ortası
	"sword": {"tur": "guc", "eksen": Vector3.UP, "a": -0.035, "b": -0.015, "r": 0.022, "sec": "yakin", "boy": 0.95, "gercek": 0.9},
	# Balta (Soldier.equip): sap -0,15..0,75, baş üstte
	"axe": {"tur": "guc", "eksen": Vector3.UP, "a": -0.08, "b": 0.12, "r": 0.025, "sec": "yakin", "egim": 0.9, "boy": 0.9, "gercek": 0.8},
	# Meşale (Soldier.equip): sap -0,145..0,805, sargı üstte
	"torch": {"tur": "guc", "eksen": Vector3.UP, "a": -0.06, "b": 0.25, "r": 0.026, "sec": "yakin", "egim": 0.8, "boy": 0.95, "gercek": 0.7},
	# Yay (Blades.bow_parts): kabza orijinde, kollar ±Y; sol el kabzada, başparmak üst kola
	# Bebekte yay (balta, meşale) ön kola koşut iner (kol sapın içinden geçer); modelde dinlenmede üst ucu öne yatar (egim:
	# eşyanın yerel X çevresinde en az bu kadar, rad; nişanda ArcherLoop 1,45 yazar, dokunulmaz). Görsel; eşya pivotta.
	"bow": {"tur": "guc", "eksen": Vector3.UP, "a": 0.0, "b": 0.0, "r": 0.018, "sec": "yakin", "egim": 1.0, "boy": 0.92, "gercek": 1.0},
	# Değnek, haç sırığı, alay feneri sırığı (Person.equip)
	"rod": {"tur": "guc", "eksen": Vector3.UP, "a": -0.1, "b": 0.3, "r": 0.016, "sec": "ideal", "boy": 1.0, "gercek": 1.0},
	"cross": {"tur": "guc", "eksen": Vector3.UP, "a": -0.3, "b": 0.9, "r": 0.022, "sec": "ideal", "boy": 2.4, "gercek": 2.2},
	"fanari": {"tur": "guc", "eksen": Vector3.UP, "a": -0.3, "b": 0.8, "r": 0.02, "sec": "ideal", "boy": 2.3, "gercek": 2.2},
	# Kalkan (Rig.arm_shield bağlama düğümü; yerel Y önkol boyunca dirseğe, +Z kalkanın yüzü): tutamak kalkanın arka
	# yüzünde, merkezden ele doğru; yatay (yerel X), avuç kalkana bakar
	"shield": {"tur": "kalkan", "eksen": Vector3.RIGHT, "nokta": Vector3(0, -0.1, -0.06), "r": 0.014, "boy": 0.48, "gercek": 0.6},
}

static var _el: Dictionary = {}
static var _poz: Dictionary = {}


## Model ve el ("L_"/"R_") başına el bilgisi; parmak kemiği yoksa boş
static func el_bilgi(sk: Skeleton3D, ad: String, y: String) -> Dictionary:
	var key := ad + "|" + y
	if _el.has(key):
		return _el[key]
	var b := {}
	_el[key] = b
	var gerek := [y + "Hand", y + "Avuc", y + "Middle1", y + "Middle4", y + "Index1", y + "Pinky1", y + "Thumb1"]
	for n in gerek:
		if sk.find_bone(n) < 0:
			return b
	var g := func(n: String) -> Transform3D: return sk.get_bone_global_rest(sk.find_bone(y + n))
	var hg: Transform3D = g.call("Hand")
	var f0: Vector3 = ((g.call("Middle4") as Transform3D).origin - (g.call("Middle1") as Transform3D).origin).normalized()
	var k0: Vector3 = ((g.call("Index1") as Transform3D).origin - (g.call("Pinky1") as Transform3D).origin)
	k0 = (k0 - f0 * k0.dot(f0)).normalized()
	# Avuç normali: başparmağın kökü avuç tarafına düşer (T-pozda aşağı); boğum ve parmak yönüne dik
	var nn := f0.cross(k0).normalized()
	var th: Vector3 = (g.call("Thumb2") as Transform3D).origin if sk.find_bone(y + "Thumb2") >= 0 else (g.call("Thumb1") as Transform3D).origin
	var av: Vector3 = (g.call("Avuc") as Transform3D).origin
	if (th - av).dot(nn) < 0.0 and absf(nn.y) < 0.7:
		nn = -nn
	elif absf(nn.y) >= 0.7 and nn.y > 0.0:
		nn = -nn
	var s := signf(nn.dot(f0.cross(k0)))
	var hb := hg.basis.orthonormalized()
	var eklem: Array = []
	for p in PARMAK:
		for j in [1, 2, 3]:
			var i := sk.find_bone("%s%s%d" % [y, p, j])
			var c := sk.find_bone("%s%s%d" % [y, p, j + 1])
			if i < 0 or c < 0:
				continue
			var gi := sk.get_bone_global_rest(i)
			var d := (sk.get_bone_global_rest(c).origin - gi.origin)
			var eks := (gi.basis.orthonormalized().inverse() * d.normalized().cross(nn)).normalized()
			eklem.append([i, sk.get_bone_rest(i).basis.get_rotation_quaternion(), eks, d.length(), p, j, sk.get_bone_rest(i).origin,
				sk.get_bone_rest(c).origin])
	# Başparmak karşıtlığı (güç tutuşunda kabzanın altından dolanır): Thumb1 parmak yönü çevresinde, ucu avuç yanına
	var karsi := Vector3.ZERO
	var t1 := sk.find_bone(y + "Thumb1")
	var t2 := sk.find_bone(y + "Thumb2")
	if t1 >= 0 and t2 >= 0:
		var g1 := sk.get_bone_global_rest(t1)
		var dt := (sk.get_bone_global_rest(t2).origin - g1.origin).normalized()
		var isaret := 1.0 if dt.rotated(f0, 0.3).dot(nn) > dt.dot(nn) else -1.0
		karsi = (g1.basis.orthonormalized().inverse() * f0 * isaret).normalized()
	b["karsi"] = karsi
	# Parmak kökünün avuç ortasından uzaklığı (f yönünde) ve yüksekliği (n yönünde): sarma hesabı için
	var m1: Vector3 = (g.call("Middle1") as Transform3D).origin
	b["id"] = key
	b["hg"] = Transform3D(hb, hg.origin)
	b["avuc_g"] = av
	b["hand_i"] = sk.find_bone(y + "Hand")
	b["avuc_i"] = sk.find_bone(y + "Avuc")
	b["k0"] = k0
	b["f0"] = f0
	b["n0"] = nn
	b["s"] = s
	b["hq0"] = Quaternion(hb)
	b["avuc_l"] = hb.inverse() * (av - hg.origin)
	b["kok_f"] = (m1 - av).dot(f0)
	b["kok_n"] = (m1 - av).dot(nn)
	b["eklem"] = eklem
	return b


## Parmak pozunu yazar. tur: "rahat" ya da "guc" (r_s: kabza yarıçapı, iskelet birimi; olc: iskelet birimi başına metre)
static func parmak_yaz(sk: Skeleton3D, bilgi: Dictionary, tur: String, r_s := 0.0, olc := 1.0) -> void:
	if bilgi.is_empty():
		return
	var acilar := _acilar(bilgi, tur, r_s, olc)
	var eklem: Array = bilgi["eklem"]
	var karsi: Vector3 = bilgi.get("karsi", Vector3.ZERO)
	for k in eklem.size():
		var e: Array = eklem[k]
		var q := (e[1] as Quaternion) * Quaternion(e[2], deg_to_rad(acilar[k]))
		if e[4] == "Thumb" and e[5] == 1 and karsi != Vector3.ZERO:
			q = (e[1] as Quaternion) * Quaternion(karsi, deg_to_rad(KARSI_RAHAT if tur == "rahat" else KARSI_GUC)) * Quaternion(e[2], deg_to_rad(acilar[k]))
		sk.set_bone_pose_rotation(e[0], q)


## Eklem başına açılar (derece; eklem sırasıyla). Güç tutuşu: parmak düzleminde (x: parmak yönü, y: avuç normali) kökten
## başlayarak her boğum, ucu silindirin (merkez: avuç ortasından n yönünde AVUC_YARI + r, yarıçap r + PARMAK_YARI)
## çevresine değdirecek en küçük açıyla bükülür (en çok 105°).
static func _acilar(bilgi: Dictionary, tur: String, r_s: float, olc: float) -> PackedFloat32Array:
	var anahtar := "%s|%s|%.4f" % [bilgi["id"], tur, r_s]
	if _poz.has(anahtar):
		return _poz[anahtar]
	var eklem: Array = bilgi["eklem"]
	var out := PackedFloat32Array()
	out.resize(eklem.size())
	var av_yari := AVUC_YARI / olc
	var p_yari := PARMAK_YARI / olc
	var merkez := Vector2(0.0, av_yari + r_s)
	var R := r_s + p_yari
	var k := 0
	while k < eklem.size():
		var e: Array = eklem[k]
		var p: String = e[4]
		# Bu parmağın üç eklemi
		var boylar: Array = []
		var n := 0
		while k + n < eklem.size() and eklem[k + n][4] == p:
			boylar.append(eklem[k + n][3])
			n += 1
		for j in n:
			if tur == "rahat":
				out[k + j] = (RAHAT_BAS if p == "Thumb" else RAHAT)[mini(j, 2)]
			elif p == "Thumb":
				out[k + j] = GUC_BAS[mini(j, 2)]
		if tur != "rahat" and p != "Thumb":
			# Kök: avuç ortasından parmak yönünde kok_f, avuç yüzeyinde
			var pos := Vector2(bilgi["kok_f"], 0.0)
			var yon := 0.0
			for j in n:
				var l: float = boylar[j]
				var en := 0.0
				var en_f := 1e9
				for a in range(0, 106, 3):
					var q := yon + deg_to_rad(a)
					var u := pos + Vector2(cos(q), sin(q)) * l
					# Uç silindire en yakın; içine girmesin (girerse ceza)
					var dd := u.distance_to(merkez) - R
					var f := absf(dd) + (0.0 if dd >= 0.0 else 3.0 * -dd)
					if f < en_f:
						en_f = f
						en = float(a)
				out[k + j] = en
				yon += deg_to_rad(en)
				pos += Vector2(cos(yon), sin(yon)) * l
			_uydur(bilgi, eklem, k, n, out, r_s, av_yari, p_yari)
		k += n
	_poz[anahtar] = out
	return out


## 3B ileri kinematikle düzeltme: 2B sarma açıları bir katsayıyla ölçeklenir; parmak ucu (X4) silindirin (eksen: avuç
## ortasından n0 yönünde av + r, doğrultu k0) yüzeyine (r + parmak yarı kalınlığı) en yakın gelen katsayı seçilir.
## Dinlenmedeki el çerçevesinde hesaplanır (kavrama el ile birlikte döner).
static func _uydur(bilgi: Dictionary, eklem: Array, k: int, n: int, out: PackedFloat32Array, r_s: float, av: float, py: float) -> void:
	var hg: Transform3D = bilgi["hg"]
	var c0: Vector3 = (bilgi["avuc_g"] as Vector3) + (bilgi["n0"] as Vector3) * (av + r_s)
	var ax: Vector3 = bilgi["k0"]
	var hedef := r_s + py
	var temel: Array = []
	for j in n:
		temel.append(out[k + j])
	var en_s := 1.0
	var en_f := 1e9
	for si in range(30, 171, 4):
		var sc := si / 100.0
		var g := hg
		for j in n:
			var e: Array = eklem[k + j]
			var a := deg_to_rad(minf(float(temel[j]) * sc, 115.0))
			g = g * Transform3D(Basis(e[1] as Quaternion) * Basis(e[2] as Vector3, a), e[6])
		var uc: Vector3 = g * (eklem[k + n - 1][7] as Vector3)
		var d := uc - c0
		var dist := (d - ax * d.dot(ax)).length()
		var f := absf(dist - hedef) + (0.0 if dist >= hedef else 2.0 * (hedef - dist))
		if f < en_f:
			en_f = f
			en_s = sc
	for j in n:
		out[k + j] = minf(float(temel[j]) * en_s, 115.0)


## El kemiğinin hedefi (iskelet uzayı): [konum, küresel dönme]. P: kabza noktası, A: kabza ekseni (birim; güçte uç yönü),
## fd: ön kolun doğrultusu (dirsekten ele; parmak yönünün başvurusu), r_s: yarıçap (iskelet birimi), n_ist: avucun bakması
## istenen yön (kalkan; Vector3.ZERO: serbest). Ekseni simetrik tutuşta (kalkan tutamağı) boğum hattının işareti n_ist'e
## göre seçilir.
static func el_hedef(bilgi: Dictionary, P: Vector3, A: Vector3, fd: Vector3, r_s: float, olc: float, n_ist := Vector3.ZERO) -> Array:
	var k := A.normalized()
	var f := fd - k * fd.dot(k)
	if f.length() < 0.25:
		# Ön kol eksene koşut: parmak yönü eksene dik, ön kolun ve yukarının düzleminden
		var yedek := k.cross(Vector3.UP)
		if yedek.length() < 0.1:
			yedek = k.cross(Vector3.RIGHT)
		f = f.lerp(yedek.normalized() * signf(yedek.dot(fd) + 0.001), 1.0 - f.length() / 0.25)
	f = f.normalized()
	var s: float = bilgi["s"]
	var n := (f.cross(k) * s).normalized()
	if n_ist != Vector3.ZERO and n.dot(n_ist) < 0.0:
		k = -k
		n = -n
	var k0: Vector3 = bilgi["k0"]
	var f0: Vector3 = bilgi["f0"]
	var n0: Vector3 = bilgi["n0"]
	var b0 := Basis(k0, f0, n0)
	var b1 := Basis(k, f, n)
	var R := (b1 * b0.inverse()).orthonormalized()
	var q := Quaternion(R) * (bilgi["hq0"] as Quaternion)
	var C := P - n * (r_s + AVUC_YARI / olc)
	var H := C - Basis(q) * (bilgi["avuc_l"] as Vector3)
	return [H, q.normalized(), n]


## Elde tutulan eşyanın tutuş tanımı: [anahtar, eşya düğümü] ya da [] (tabloda yok)
static func esya_bul(el: Node3D, rig: Rig, gizli: Array) -> Array:
	var wr := el.get_node_or_null("Wrist")
	for c in el.get_children():
		if c == wr or not c is Node3D or not (c as Node3D).visible or c.has_meta("not_held") or gizli.has(c):
			continue
		if rig != null and c == rig.arm_shield:
			return ["shield", c]
		var t := str(c.get_meta("esya_tur", ""))
		if TABLO.has(t):
			return [t, c]
	return []
