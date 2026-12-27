extends RefCounted
## Gösterilen eşya (Player.show_prop, hold_model) sağ elin parmaklarında durur (taze göz, 26 Aralık: "beyaz bayrağı tutmuyor, eli boş bir
## pençe"; "mektup elin yanında havada"). Eskiden eşyayı ekranın altında kalan sol el tutuyor, boşalan sağ el eşyanın yanında açık
## duruyordu. Eşya nereye giderse el onu izler; duruşlar dört kol modelinde deriden ölçüldü (log/ekip/ordugah/elkol.py):
##   "kagit" / "kalin": yaprağın sağ kenarı, başparmak bakana dönük yüzde, dört parmak arkada (2 mm / 2 cm)
##   "sap" / "kalinsap": yumruk [nokta, eksen] sapını sarar (meta "tutus_sap"; yarıçap 13 mm / 22 mm)
##   "alt": yumuşak ve yatık eşya avucun üstünde (fes, havlu, kalas)
##   "kavra": çanta eşyası kendi tutuşuyla (HandRig.GRIPS): el eşyaya değil, eşya ele göre döner (Player.show_prop)
##   "": eşyayı sol el tutar (eski yol), boş kalan sağ el iner

const OMUZ := Vector3(0.2, -0.45, 0.12)
const KAGIT_PARMAK := [[-62, -26], [-66, -24], [-70, -24], [-74, -24]]
const KUCUK_KART := 0.04             # yarım boyu bundan kısa yaprak (kartvizit, izin kâğıdı)
const EN_BUK := 0.98                 # bileğin en çok bükülmesi (radyan): öne uzanan sap avuçta çapraz durur

## thumb: başparmak; o, d, n (avuç uzayı): parmakların iç yüzünden geçen yaprağın noktası, içeri yönü, bakana dönük yüzü; at: sapın ekseni
const TUT := {
	"kol_tolga": {
		"kagit": {"thumb": [-40, -50, 10, -30], "o": Vector3(-0.009, -0.053, -0.094), "d": Vector3(-0.072, -0.979, 0.19), "n": Vector3(-0, 0.19, 0.982)},
		"kalin": {"thumb": [-80, -50, -15, -15], "o": Vector3(-0.009, -0.053, -0.094), "d": Vector3(-0.072, -0.979, 0.19), "n": Vector3(-0, 0.19, 0.982)},
		"sap": {"fingers": [[-86, -56], [-74, -56], [-68, -56], [-50, -47]], "thumb": [-70, 20, -60, -50], "at": Vector3(0, -0.042, -0.078)},
		"kalinsap": {"fingers": [[-74, -38], [-56, -47], [-68, -20], [-50, -110]], "thumb": [-30, 10, -60, -50], "at": Vector3(0, -0.051, -0.078)},
	},
	"kol_tolga_pijama": {
		"kagit": {"thumb": [-80, -10, -45, 0], "o": Vector3(-0.001, -0.044, -0.062), "d": Vector3(-0.132, -0.965, 0.227), "n": Vector3(-0, 0.229, 0.973)},
		"kalin": {"thumb": [-40, -40, -45, -30], "o": Vector3(-0.001, -0.044, -0.062), "d": Vector3(-0.132, -0.965, 0.227), "n": Vector3(-0, 0.229, 0.973)},
		"sap": {"fingers": [[-62, -56], [-50, -56], [-56, -56], [-80, -20]], "thumb": [-30, 30, -60, -50], "at": Vector3(0, -0.036, -0.058)},
		"kalinsap": {"fingers": [[-56, -29], [-50, -29], [-50, -29], [-86, -29]], "thumb": [-30, 30, -60, -50], "at": Vector3(0, -0.045, -0.058)},
	},
	"kol_hikmet": {
		"kagit": {"parmak": [[-62, -26], [-62, -24], [-54, -20], [-44, -16]], "thumb": [-95, -30, -20, -20], "o": Vector3(-0.019, -0.06, -0.086), "d": Vector3(0.053, -0.935, 0.351), "n": Vector3(-0, 0.351, 0.936)},
		"kalin": {"thumb": [30, -60, 0, 0], "o": Vector3(-0.019, -0.06, -0.086), "d": Vector3(0.053, -0.935, 0.351), "n": Vector3(-0, 0.351, 0.936)},
		"sap": {"fingers": [[-56, -110], [-50, -65], [-74, -74], [-86, -110]], "thumb": [-60, 20, -60, 0], "at": Vector3(0, -0.049, -0.078)},
		"kalinsap": {"fingers": [[-50, -110], [-50, -38], [-56, -38], [-98, -29]], "thumb": [-60, 20, -60, 0], "at": Vector3(0, -0.058, -0.078)},
	},
	"kol_nihat": {
		"kagit": {"thumb": [-20, -60, 10, -45], "o": Vector3(0.003, -0.046, -0.081), "d": Vector3(-0.089, -0.957, 0.277), "n": Vector3(-0, 0.278, 0.961)},
		"kalin": {"thumb": [-10, -70, 0, -30], "o": Vector3(0.003, -0.046, -0.081), "d": Vector3(-0.089, -0.957, 0.277), "n": Vector3(-0, 0.278, 0.961)},
		"sap": {"fingers": [[-56, -56], [-50, -47], [-56, -47], [-86, -20]], "thumb": [10, 0, -20, 0], "at": Vector3(0, -0.042, -0.078)},
		"kalinsap": {"fingers": [[-50, -38], [-50, -29], [-50, -20], [-86, -20]], "thumb": [0, 0, -20, -50], "at": Vector3(0, -0.051, -0.078)},
	},
}

## Eşya türü → tutuş. Burada olmayan: ince yapraksa "kagit", değilse sol el
const KIP := {
	"letter": "kagit", "form": "kagit", "tezkire": "kagit", "guest_pass": "kagit", "card": "kagit", "tolga_card": "kagit", "badge": "kagit",
	"policy": "kagit", "newspaper": "kagit", "ring": "kagit",
	"book": "kalin", "sehzade_notebook": "kalin", "sehzade_notebook_tolga": "kalin", "slipper": "kalin",
	"torch": "sap", "hammer": "sap", "knife": "sap", "ladle": "sap", "screwdriver": "sap", "selfie_up": "sap", "tea": "kalinsap", "powder": "kalinsap",
	"plank": "alt", "fez": "alt", "spare_fez": "alt", "towel": "alt", "apron": "alt", "kaftan": "alt",
}
## Geniş, açık yaprak: sol el de sol alt köşesinde
const IKI := ["book", "sehzade_notebook", "sehzade_notebook_tolga", "newspaper"]
## Çanta eşyası: elde hep durduğu tutuşla uzatılır
const KAVRA := ["tape", "cube", "phone", "powerbank", "chickpeas", "cologne", "thermos", "lighter", "selfie"]
## Saplı eşyanın tutulan yeri: [nokta, eksen] (eşyanın yerelinde; eksen başparmak ucuna)
const SAP := {
	"torch": [Vector3(0, -0.16, 0), Vector3.UP], "hammer": [Vector3(0, -0.13, 0), Vector3.UP], "knife": [Vector3(0, -0.045, 0), Vector3.UP],
	"ladle": [Vector3(0, -0.087, 0.1), Vector3(0, 0.342, -0.94)], "screwdriver": [Vector3(0, -0.034, 0.073), Vector3(0, 0.423, -0.906)],
	"tea": [Vector3(0, 0.0, 0), Vector3.UP], "powder": [Vector3(0, 0.085, 0), Vector3.UP],
}


## Eşyanın tutuşu ("" sol el); bir kez bakılır, eşyada saklanır (meta "tut_kip": bölüm kendisi de yazabilir)
static func kip(it: Node3D) -> String:
	if it.has_meta("tut_kip"):      # "yok": bölüm eli kendisi yönetir
		return "" if String(it.get_meta("tut_kip")) == "yok" else String(it.get_meta("tut_kip"))
	var k := ""
	if KIP.has(String(it.get_meta("tur", ""))):
		k = KIP[String(it.get_meta("tur", ""))]
	elif it.has_meta("tutus_sap") or it.has_meta("tutus"):
		k = ""      # bölümün sol ele verdiği (sepet, telsiz); sağ yumruk için "tut_kip" = "sap" yazılır
	else:
		var b: AABB = kutu(it)
		var ni := b.get_shortest_axis_index()
		var en := it.basis.get_scale()
		if b.size[ni] * en[ni] < 0.012 and b.size[(ni + 1) % 3] * en[(ni + 1) % 3] > 0.03 and b.size[(ni + 2) % 3] * en[(ni + 2) % 3] > 0.03 \
				and absf((it.basis.orthonormalized()[ni] as Vector3).z) > 0.5:
			k = "kagit"
	it.set_meta("tut_kip", k)
	return k


static func kutu(it: Node3D) -> AABB:
	if not it.has_meta("kutu"):
		var ters := it.global_transform.affine_inverse()
		var kb := AABB()
		var ilk := true
		for n in it.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.visible and mi.mesh != null:
				var b: AABB = (ters * mi.global_transform) * mi.get_aabb()
				kb = b if ilk else kb.merge(b)
				ilk = false
		it.set_meta("kutu", kb)
	return it.get_meta("kutu")


## HandRig'e verilecek tam poz (tutus() biçimi)
static func poz(kol: String, k: String) -> Dictionary:
	var t: Dictionary = (TUT.get(HandRig.EL_KOLU.get(kol, kol), TUT["kol_tolga_pijama"]) as Dictionary).get(k, {})
	var d := {"rig": Vector3.ZERO, "fingers": KAGIT_PARMAK, "spread": [2, 0, -2, -4], "thumb": [-30, -10, -10, -10], "at": Vector3.ZERO,
		"rot": Vector3.ZERO, "s": 1.0, "grip": Vector3.ZERO}
	if k == "alt":
		d["fingers"] = [[-14, -20], [-12, -20], [-14, -20], [-18, -22]]
		d["thumb"] = [-30, 5, -10, -10]
	if t.has("parmak"):      # yaprağın arkasında kalan parmaklar (kola özel)
		d["fingers"] = t["parmak"]
	if t.has("fingers"):
		d["fingers"] = t["fingers"]
		d["spread"] = [0, 0, 0, 0]
	if t.has("thumb"):
		d["thumb"] = t["thumb"]
	return d


static func _dik(v: Vector3, n: Vector3) -> Vector3:
	return (v - n * v.dot(n)).normalized()


## Ön kol omuzdan bileğe uzanır, bileği bükerek avucu P'ye getirir: [elin yeri (kameranın yereli), avucun el içindeki dönüşü]
static func _kol(P: Basis, el: Vector3, hedef: Vector3) -> Array:
	var w := (hedef - P * el).clamp(Vector3(-0.34, -0.75, -0.72), Vector3(0.46, 0.12, -0.1))
	var z := (OMUZ - w).normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT
	var B := Basis(x, z.cross(x).normalized(), z)
	return [Transform3D(B, w), (B.transposed() * P).get_rotation_quaternion()]


static func yer(kol: String, it: Node3D, k: String) -> Array:
	var X := it.transform
	var t: Dictionary = (TUT.get(HandRig.EL_KOLU.get(kol, kol), TUT["kol_tolga_pijama"]) as Dictionary).get(k, {})
	match k:
		"kagit", "kalin":
			var b := kutu(it)
			var olc := X.basis.get_scale()
			var c := X * b.get_center()
			var ni := b.get_shortest_axis_index()
			var a := (ni + 1) % 3
			var e := (ni + 2) % 3
			if absf(X.basis[a].normalized().x) < absf(X.basis[e].normalized().x):
				var g := a
				a = e
				e = g
			var n := X.basis[ni].normalized()
			if n.dot(-c) < 0.0:
				n = -n
			var u := X.basis[a].normalized()      # yaprağın sağı
			u = u if u.x > 0.0 else -u
			var v := X.basis[e].normalized()      # üstü
			v = v if v.y > 0.0 else -v
			var en := b.size[a] * olc[a] * 0.5
			var boy := b.size[e] * olc[e] * 0.5
			var kal := b.size[ni] * olc[ni] * 0.5
			# Küçük kart sağ alt köşesinden (el yarısını örtüyordu); yüzük, rozet parmak uçlarında
			var yk: float = it.get_meta("tut_yer", -0.9 if boy < KUCUK_KART else (-0.2 if boy < en * 1.2 else -0.4))
			var kenar := c + u * en + v * boy * yk - n * (minf(kal, 0.003) if k == "kagit" else minf(kal, 0.011))
			var ic := 0.027 if boy >= KUCUK_KART and en > 0.03 else (0.016 if en > 0.03 else 0.003)
			var A := Basis(_dik(-u + v * 0.3, n), Vector3.ZERO, n)
			A.y = A.z.cross(A.x)
			var H := Basis(t["d"], (t["n"] as Vector3).cross(t["d"]), t["n"])
			var P := (A * H.transposed()).orthonormalized()
			return _kol(P, (t["o"] as Vector3) - (t["d"] as Vector3) * ic, kenar)
		"sap", "kalinsap":
			var ts: Array = it.get_meta("tutus_sap", [Vector3.ZERO, Vector3.UP])
			var p := X * (ts[0] as Vector3)
			var ek := (X.basis.orthonormalized() * (ts[1] as Vector3)).normalized()
			if ek.y - ek.z * 0.5 < 0.0:
				ek = -ek
			var f := (OMUZ - p).normalized()
			var z := _dik(f, ek) if absf(f.dot(ek)) < 0.98 else _dik(Vector3.RIGHT, ek)
			var buk := z.angle_to(f)
			if buk > EN_BUK:
				z = z.slerp(f, (buk - EN_BUK) / buk).normalized()
			var x := _dik(-ek, z)
			return _kol(Basis(x, z.cross(x), z), t["at"], p)
		"alt":
			var b := kutu(it)
			var alt := Vector3(X.origin.x, INF, X.origin.z)
			var top := Vector3.ZERO
			for i in 8:
				var q := X * b.get_endpoint(i)
				alt.y = minf(alt.y, q.y)
				top += q / 8.0
			var hedef := Vector3(top.x + 0.01, alt.y, top.z)
			# Avuç yukarı (−Y yukarı bakar), parmaklar öne ve biraz sola
			var z := Vector3(0.35, -0.12, 0.93).normalized()
			var y := _dik(Vector3.DOWN, z)
			return _kol(Basis(y.cross(z), y, z), Vector3(0, float(HandRig.KOL_OLCU.get(kol, {}).get("ic", -0.02)), -0.085), hedef)
	return []


## "kavra": eşya modelinin (ölçek 1, kökte) elin içindeki dönüşümü; HandRig tutuşunun kök, avuç ve soketi
static func zincir(rig: HandRig, tur: String) -> Transform3D:
	var d := rig.tutus(tur)
	var kok: Array = d.get("root", [Vector3.ZERO, Vector3.ZERO])
	var T := func(p: Vector3, r: Vector3) -> Transform3D: return Transform3D(Basis.from_euler(r * (PI / 180.0)), p)
	var s := Transform3D(Basis.from_euler((d["rot"] as Vector3) * (PI / 180.0)).scaled(Vector3.ONE * float(d["s"])), d["at"])
	return T.call(kok[0], kok[1]) * T.call(Vector3.ZERO, d["rig"]) * s * Transform3D(Basis.IDENTITY, -(d["grip"] as Vector3))
