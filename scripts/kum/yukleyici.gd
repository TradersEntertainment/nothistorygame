class_name KumSahne
extends Node3D
## KUM HAVUZU D1: bir KumBelge'den sahne ağacı kurar. Her varlık kendi kök düğümü + kendi çarpışması (KumKatalog.kur);
## düğüm adı belgedeki kimlik (v0001…). Altında üç düğüm: "Varliklar", "Noktalar", "Tetikler".
##
## Arayüz:
##   var s := KumSahne.new(); host.add_child(s); s.kur(belge, editor := false)
##   s.nokta("ad") -> Transform3D          adlı noktanın dünya dönüşümü
##   s.tetik("ad") -> Signal               tetik hacmine oyuncu ("player" grubu) ya da "persons"/"soldiers" üyesi
##                                         girince yayılır: girdi(govde: Node3D)
##   s.varlik_dugum(kimlik) -> Node3D       kurulan varlığın kökü (yoksa null)
##   s.karma() -> String                    durağan ağacın karması (belirlenim: aynı belge → aynı karma)
##   s.eksik_kayitlar -> Array              kurulamayan (bilinmeyen) kayıtların kimlikleri
##   s.varlik_adli(ad) -> Node3D            belgede "ad" verilen varlığın kökü; s.kisi(ad) -> Person (içindeki kişi)
##   s.zemin_y(x, z) -> float               dünya noktasında zeminin dünya yüksekliği (arazi, düzlük ve hendek dahil)
##   s.cevre_kur(ayar) -> {gunes, ortam, zemin}   zemini ve göğü kurar (belgenin set/zemin/hava alanlarından)
##
## BAŞKA BİR SAHNENİN İÇİNE KURMAK (Büro'nun 3000 m ötesine gibi), tek satır:
##   var s := KumSahne.ac(self, "res://…/saha.json", {"yer": Vector3(3000, 0, 0), "ortam": false, "sinir": Vector2(160, 60)})
##     ortam false: WorldEnvironment, güneş eklenmez, ortak zemin paleti değişmez · sinir: zemin yalnız bu dikdörtgen (kutu/ağ çarpışma,
##     sınırsız düzlem yok) · "zemin": false → zemini sen kurarsın (yükseklik yine s.zemin_y'den) · Bitince: s.queue_free()
##   Kendi başına bölüm: KumSahne.ac(self, yol) → gök, güneş, zemin, varlıklar birlikte.
## Olmayan bir ada başvuru YÜKSEK SESLE hata verir: push_error + "KUMREF eksik=ad" satırı (print).
## editor = true: nokta direği, ad etiketi ve tetik çerçevesi görünür (oyun kurulumunda görünmez).

const Nokta := preload("res://scripts/kum/nokta.gd")
const Tetik := preload("res://scripts/kum/tetik.gd")
const KumArazi := preload("res://scripts/kum/arazi.gd")
const ZeminParca := preload("res://scripts/kum/zemin_parca.gd")
const KumHava := preload("res://scripts/kum/hava.gd")
const Gezen := preload("res://scripts/kum/gezen.gd")
const Sohbet := preload("res://scripts/npc/sohbet.gd")
const SETLER := "res://scripts/kum/veri/setler.json"

var belge: KumBelge
var editor := false
var eksik_kayitlar: Array = []
var _varliklar: Node3D
var _noktalar: Node3D
var _tetikler: Node3D
var _bos_tetik: Array = []
var arazi := KumArazi.new()
var cevre := {}                # cevre_kur'un döndürdüğü
var _cevre_ayar := {}
var _arazi_iz := ""            # araziyi belirleyen metin (değişince yeniden kurulur)
var _parca: Node3D             # adı yazan zeminin (zeminler.json) kurulu parçası
var _baglar: Array = []        # sohbet halkaları, gezenler, topçu döngüleri


static func ac(host: Node, yol: String, ayar := {}) -> KumSahne:
	var s := KumSahne.new()
	s.name = String(ayar.get("ad", "KumSaha"))
	s.position = ayar.get("yer", Vector3.ZERO)
	s.rotation.y = deg_to_rad(float(ayar.get("yaw", 0.0)))
	host.add_child(s)
	s.kur(KumBelge.oku(yol))
	s.cevre_kur(ayar)
	s.bagla()
	return s


func kur(b: KumBelge, p_editor := false) -> void:
	belge = b
	editor = p_editor
	temizle()
	arazi_hesapla()
	_varliklar = _kap("Varliklar")
	_noktalar = _kap("Noktalar")
	_tetikler = _kap("Tetikler")
	for v: Dictionary in b.varliklar:
		varlik_kur(v)
	for n: Dictionary in b.noktalar:
		nokta_kur(n)
	for t: Dictionary in b.tetikler:
		tetik_kur(t)


func temizle() -> void:
	eksik_kayitlar.clear()
	_bag_coz()
	for c in get_children():
		if String(c.name) == "Cevre" or c == _parca:
			continue
		remove_child(c)
		c.free()
	_varliklar = null
	_noktalar = null
	_tetikler = null


func _kap(ad: String) -> Node3D:
	var n := Node3D.new()
	n.name = ad
	add_child(n)
	return n


## Tek varlık (editör ekler/yeniler). Bilinmeyen kayıt: hata satırı, kurulmaz, eksik_kayitlar'a yazılır.
func varlik_kur(v: Dictionary) -> Node3D:
	var kayit := String(v["kayit"])
	if not KumKatalog.var_mi(kayit):
		eksik_kayitlar.append(String(v["kimlik"]))
		push_error("KumSahne: bilinmeyen kayıt '%s' (%s)" % [kayit, v["kimlik"]])
		print("KUMSAHNE eksik kayit=%s kimlik=%s" % [kayit, v["kimlik"]])
		return null
	var xf := yer(v)
	var ayar: Dictionary = (v["ayar"] as Dictionary).duplicate()
	if v.has("uc"):
		ayar["_boy"] = boy(v)
	if not arazi.duz_mu():
		ayar["_zemin"] = func(x: float, z: float) -> float:
			var p := xf * Vector3(x, 0, z)
			return arazi.y(p.x, p.z) - xf.origin.y
	var kok := KumKatalog.kur(_varliklar, kayit, ayar, int(v["tohum"]), float(v["olcek"]))
	kok.name = String(v["kimlik"])
	kok.set_meta("kum_kimlik", String(v["kimlik"]))
	if String(v.get("ad", "")) != "":
		kok.set_meta("kum_ad", String(v["ad"]))
	varlik_yerlestir(kok, v)
	return kok


func varlik_yerlestir(kok: Node3D, v: Dictionary) -> void:
	kok.transform = yer(v)


## Çizgi varlığın boyu: tam sayı parçaya oturmuş (belgede uç da buna göre yazılır)
static func boy(v: Dictionary) -> float:
	if not v.has("uc"):
		return 0.0
	var a: Vector3 = v["konum"]
	var b: Vector3 = v["uc"]
	return KumKatalog.boy_oturt(String(v["kayit"]), Vector2(b.x - a.x, b.z - a.z).length())


## Varlığın yönü (derece): çizgide A'dan B'ye (yerel +X), değilse belgedeki yaw
static func yon(v: Dictionary) -> float:
	if not v.has("uc"):
		return float(v["yaw"])
	var d: Vector3 = (v["uc"] as Vector3) - (v["konum"] as Vector3)
	return rad_to_deg(atan2(-d.z, d.x)) if Vector2(d.x, d.z).length() > 0.001 else 0.0


## Belgedeki varlığın sahnedeki (yerel) dönüşümü: konum.y zeminin üstündeki yüksekliktir; tekne su düzeyinde; küçük eşya yamaca yatar
func yer(v: Dictionary) -> Transform3D:
	var k := KumKatalog.kayit(String(v["kayit"]))
	var o := 1.0 if bool(k.get("olcek_kilit", false)) else float(v.get("olcek", 1.0))
	var p: Vector3 = v["konum"]
	var b := Basis(Vector3.UP, deg_to_rad(yon(v)))
	var y := p.y
	if not arazi.duz_mu() or arazi.su_var():
		if bool(k.get("suda", false)) and arazi.su_var():
			y += arazi.su_y()
		else:
			var q := Vector2(p.x, p.z)
			if v.has("uc") and String(v["kayit"]) != "siper":      # sur: kendi düzlüğünün ortası (iki uçta komşu düzlükle karışır)
				q += Vector2(b.x.x, b.x.z) * boy(v) * 0.5
			y += arazi.y(q.x, q.y) + (arazi.oyuk_derinlik(q.x, q.y) if String(k.get("kategori", "")) == "sur" else 0.0)
			if bool(k.get("yaslan", false)):
				var n := Vector3(arazi.y(p.x - 0.4, p.z) - arazi.y(p.x + 0.4, p.z), 0.8, arazi.y(p.x, p.z - 0.4) - arazi.y(p.x, p.z + 0.4)).normalized()
				b = Basis(Quaternion(Vector3.UP, n)) * b
	return Transform3D(b * Basis.from_scale(Vector3.ONE * o), Vector3(p.x, y, p.z))


# --- Zemin ve hava ----------------------------------------------------------------------------------------------------

## "set" (setler.json) + belgenin zemin alanı
func zemin_ayari() -> Dictionary:
	var out := {}
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETLER))
	var setler: Dictionary = j if j is Dictionary else {}
	if setler.has(belge.set_ad):
		out = ((setler[belge.set_ad] as Dictionary).get("zemin", {}) as Dictionary).duplicate()
	else:
		push_error("KUMREF set=%s" % belge.set_ad)
		print("KUMREF set=%s" % belge.set_ad)
	if belge.donem != "" and not out.has("yore"):
		out.merge(KumKatalog.Donem.oku(belge.donem).get("zemin", {}))
	out.merge(belge.zemin, true)
	return out


## Yükseklik işlevini belgeden yeniden hesaplar. Döner: arazi değişti mi
func arazi_hesapla() -> bool:
	var z := zemin_ayari()
	var duz: Array = []
	var oyuk: Array = []
	for v: Dictionary in belge.varliklar:
		if not KumKatalog.var_mi(String(v["kayit"])):
			continue
		var ist: Dictionary = KumKatalog.arazi(String(v["kayit"]), v["ayar"], boy(v))
		if ist.is_empty():
			continue
		var aci := deg_to_rad(yon(v))
		var p: Vector3 = v["konum"]
		for alan: String in ["duz", "oyuk"]:
			for d: Dictionary in ist.get(alan, []):
				var o := d.duplicate()
				o["c"] = Vector2(p.x, p.z) + (d["c"] as Vector2).rotated(-aci)
				o["yaw"] = aci
				(duz if alan == "duz" else oyuk).append(o)
	if String(z.get("tur", "duz")) == "yok":
		z["tur"] = "duz"
		oyuk.clear()
	var parcali := ZeminParca.var_mi("zemin", String(z.get("tur", "duz")))
	var pa := ZeminParca.ayar(belge, z) if parcali else {}
	if parcali and not oyuk.is_empty():
		push_error("KUMREF zemin=%s: siper ve hendek bu zemini oymaz" % z["tur"])
		print("KUMREF zemin=%s oyuk=%d oyulmadi" % [z["tur"], oyuk.size()])
		oyuk.clear()
	var iz := str(z) + ("" if String(z.get("tur", "duz")) == "duz" or parcali else str(duz)) + str(oyuk) + str(pa)
	if iz == _arazi_iz:
		return false
	_arazi_iz = iz
	if is_instance_valid(_parca):
		if _parca.get_parent():
			_parca.get_parent().remove_child(_parca)
		_parca.free()
	_parca = ZeminParca.kur(self, z, pa) if parcali else null
	arazi = KumArazi.new()
	if parcali:
		arazi.dis = Callable(_parca, "_y")
	arazi.ayarla(z, duz, oyuk)
	return true


## Dünya noktasındaki zemin yüksekliği (dünya y'si)
func zemin_y(x: float, z: float) -> float:
	var p := global_transform.affine_inverse() * Vector3(x, 0, z) if is_inside_tree() else Vector3(x, 0, z)
	return arazi.y(p.x, p.z) + (global_position.y if is_inside_tree() else 0.0)


## Zemini ve göğü kurar (yeniden çağrılınca eskisini kaldırır). ayar: ortam (true), zemin (true), sinir (Vector2), yalniz_zemin (göğe dokunma)
func cevre_kur(ayar := {}) -> Dictionary:
	_cevre_ayar = ayar
	var kap := get_node_or_null("Cevre")
	if kap:
		remove_child(kap)
		kap.free()
	var c := Node3D.new()
	c.name = "Cevre"
	add_child(c)
	move_child(c, 0)
	cevre = {"gunes": null, "ortam": null, "zemin": null}
	var ortam: bool = ayar.get("ortam", true)
	if ortam:
		cevre.merge(KumHava.kur(c, belge.hava, zemin_y), true)
	_zemin_kur(c, ortam)
	_ufuk_kur(c)
	return cevre


## Adıyla yazılmış ufuk ("ufuk": "waterloo"): yalnız kendi başına sahada; başka sahnenin içine gömülende yok
func _ufuk_kur(c: Node3D) -> void:
	if belge.ufuk == "" or not _cevre_ayar.get("ortam", true) or not _cevre_ayar.get("zemin", true) or _cevre_ayar.get("sinir", Vector2.ZERO) != Vector2.ZERO:
		return
	var engel := _iz_kovasi(6.0)
	ZeminParca.ufuk_kur(c, belge.ufuk, func(x: float, z: float, pay: float) -> bool: return _izde(engel, x, z, pay), func(x: float, z: float) -> float: return arazi.y(x, z))


func _notification(ne: int) -> void:
	if ne == NOTIFICATION_PREDELETE and is_instance_valid(_parca) and _parca.get_parent() == null:
		_parca.free()


## Yalnız zemini yeniler (editör: tepede ev taşınınca gök yeniden kurulmasın)
func zemin_yenile() -> void:
	var c := get_node_or_null("Cevre") as Node3D
	if c == null:
		return
	var eski := c.get_node_or_null("ZeminKap")
	if eski:
		c.remove_child(eski)
		eski.free()
	_zemin_kur(c, _cevre_ayar.get("ortam", true))
	var uf := c.get_node_or_null("Ufuk")
	if uf and _parca == null:              # tepeler değişti: ağaçlar yeni zemine otursun
		c.remove_child(uf)
		uf.free()
		_ufuk_kur(c)


func _zemin_kur(c: Node3D, ortam: bool) -> void:
	var z := zemin_ayari()
	if not _cevre_ayar.get("zemin", true) or String(z.get("tur", "duz")) == "yok":
		if _parca and _parca.get_parent() == self:
			remove_child(_parca)           # zemini sahne kendisi kuruyor: parça yalnız yüksekliği verir
		return
	if _parca:
		if _parca.get_parent() == null:
			add_child(_parca)
		cevre["zemin"] = _parca
		return
	var kap := Node3D.new()
	kap.name = "ZeminKap"
	c.add_child(kap)
	var sinir: Vector2 = _cevre_ayar.get("sinir", Vector2.ZERO)
	var yore := String(z.get("yore", "ordugah"))
	kap.set_meta("adim", {"kusatma": "soft", "kiyi": "sand", "kurak": "soft", "kar": "mud"}.get(yore, "grass"))      # adım sesi: çıplak arazi taş gibi duyuluyordu
	if arazi.duz_mu():
		cevre["zemin"] = KumOva.levha(kap, {"ortam": ortam, "sinir": sinir, "yore": yore})
	else:
		if ortam:
			KumArazi.Zemin.yore(yore, kap)
		cevre["zemin"] = arazi.kur(kap, 0.0, sinir)
	if ortam and sinir == Vector2.ZERO and bool(z.get("ot", not arazi.duz_mu())):
		var engel := _iz_kovasi()
		KumArazi.Zemin.ortu_ekle(kap, Rect2(-140, -140, 280, 280), func(x: float, zz: float) -> float: return arazi.y(x, zz), func(_x: float, _z: float) -> Color: return KumArazi.OT,
			{"tut": func(x: float, zz: float) -> bool:
				if arazi.oyuk_derinlik(x, zz) > 0.05 or (arazi.su_var() and arazi.y(x, zz) < KumArazi.SU_Y + 0.7):
					return false
				return not _izde(engel, x, zz)})


## Nokta ayak izlerinden birinin içinde mi (pay: çevresindeki açıklık, m)
static func _izde(engel: Dictionary, x: float, z: float, pay := 0.0) -> bool:
	for r: Array in engel.get(Vector2i(floori(x / IZ_KOVA), floori(z / IZ_KOVA)), []):
		var l := (Vector2(x, z) - (r[0] as Vector2)).rotated(float(r[1])).abs()
		if l.x < (r[2] as Vector2).x + pay and l.y < (r[2] as Vector2).y + pay:
			return true
	return false


const IZ_KOVA := 8.0
const NOKTA_ACIK := 2.4          # noktaların çevresi (m): oyuncu çalının içinde doğmaz, bakış yeri kapanmaz

## Ayak izleri karelere bölünür: her ot yalnız yakınındaki izlere bakar
func _iz_kovasi(pay := 0.0) -> Dictionary:
	var out := {}
	for r: Array in _ayak_izleri():
		var u := (r[2] as Vector2).length() + pay
		var o: Vector2 = r[0]
		for i in range(floori((o.x - u) / IZ_KOVA), floori((o.x + u) / IZ_KOVA) + 1):
			for j in range(floori((o.y - u) / IZ_KOVA), floori((o.y + u) / IZ_KOVA) + 1):
				if not out.has(Vector2i(i, j)):
					out[Vector2i(i, j)] = []
				(out[Vector2i(i, j)] as Array).append(r)
	return out


## Yapı, asker, kişi, top ve ateşin ayak izleri [orta, açı, yarı ölçü]: içlerinde ot ve çalı bitmesin
func _ayak_izleri() -> Array:
	var out: Array = []
	for v: Dictionary in belge.varliklar:
		var k := KumKatalog.kayit(String(v["kayit"]))
		var kat := String(k.get("kategori", ""))
		var p: Vector3 = v["konum"]
		var aci := deg_to_rad(yon(v))
		if kat in ["asker", "kisi", "canli", "savas", "ates"]:
			var d := varlik_dugum(String(v["kimlik"]))
			var ab: AABB = d.get_meta("kum_aabb", AABB()) if d else AABB()
			if ab.size != Vector3.ZERO:
				var o := d.transform * ab.get_center()
				out.append([Vector2(o.x, o.z), aci, Vector2(ab.size.x, ab.size.z) * 0.5 * float(v.get("olcek", 1.0)) + Vector2.ONE * 0.6])
			continue
		if not (kat in ["yapi", "sur"]):
			continue
		if v.has("uc"):
			out.append([Vector2(p.x, p.z) + Vector2(boy(v) * 0.5, 0).rotated(-aci), aci, Vector2(boy(v) * 0.5, float((k["ayak_izi"] as Vector2).y) * 0.5)])
		elif String(v["kayit"]) != "cadir_oba":
			out.append([Vector2(p.x, p.z), aci, (k["ayak_izi"] as Vector2) * 0.45 * float(v.get("olcek", 1.0))])
	for n: Dictionary in belge.noktalar:
		var q: Vector3 = n["konum"]
		out.append([Vector2(q.x, q.z), 0.0, Vector2.ONE * NOKTA_ACIK])
	return out


# --- Bağlar: konuşma grubu, bakış, gezinti, topçu ateşi ---------------------------------------------------------------

func _bag_coz() -> void:
	for n: Variant in _baglar:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_baglar.clear()


## Kişileri birbirine ve noktalara bağlar. oyun = false (editör): yalnız konuşma ve bakış; yürüyen ve ateş eden durur
func bagla(oyun := true) -> void:
	_bag_coz()
	var gruplar := {}
	for v: Dictionary in belge.varliklar:
		var kok := varlik_dugum(String(v["kimlik"]))
		if kok == null:
			continue
		var a: Dictionary = v["ayar"]
		var p := _kisi_icinde(kok)
		if p != null:
			var g := String(a.get("grup", ""))
			if g != "":
				if not gruplar.has(g):
					gruplar[g] = []
				(gruplar[g] as Array).append(p)
			var bk := String(a.get("bakis", ""))
			p.look_target = _hedef_dugum(bk, 1.5) if bk != "" else null
			var gz := String(a.get("gez", ""))
			if oyun and gz != "":
				var h := _hedef_dugum(gz, 0.0)
				if h:
					_baglar.append(Gezen.tak(p, h.global_position, zemin_y))
		if oyun and String(v["kayit"]) == "top_murettebat":
			var hd := String(a.get("hedef", ""))
			var hn := _hedef_dugum(hd, 0.0) if hd != "" else null
			var t: Node = KumKatalog.modul("varlik_ates").call("top_baslat", kok.get_node("Gorsel"),
				(func() -> Vector3: return hn.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))) if hn else Callable(), zemin_y)
			if t:
				_baglar.append(t)
	for g: String in gruplar:
		var h: Node = Sohbet.halka(gruplar[g], {"topla": false})
		if h:
			_baglar.append(h)


static func _kisi_icinde(kok: Node3D) -> Person:
	for n in kok.find_children("*", "Node3D", true, false):
		if n is Person:
			return n
	return null


## Ad önce noktalarda, sonra adlı varlıklarda aranır. boy: noktanın bu kadar üstüne bakılır
func _hedef_dugum(ad: String, boy_: float) -> Node3D:
	var n := nokta_dugum(ad)
	if n != null:
		if boy_ <= 0.0:
			return n
		var g := n.get_node_or_null("Goz") as Node3D
		if g == null:
			g = Node3D.new()
			g.name = "Goz"
			g.position.y = boy_
			n.add_child(g)
		return g
	var v := belge.varlik_adli(ad)
	var k := varlik_dugum(String(v["kimlik"])) if not v.is_empty() else null
	if k == null:
		_eksik(ad)
		return null
	var p := _kisi_icinde(k)
	return p if p != null else k


## Belgede "ad" verilen varlığın kökü
func varlik_adli(ad: String) -> Node3D:
	var v := belge.varlik_adli(ad)
	if v.is_empty():
		_eksik(ad)
		return null
	return varlik_dugum(String(v["kimlik"]))


## Adlı varlığın içindeki kişi
func kisi(ad: String) -> Person:
	var k := varlik_adli(ad)
	return _kisi_icinde(k) if k else null


func nokta_kur(n: Dictionary) -> Node3D:
	var d: Node3D = Nokta.new()
	d.name = "N_" + String(n["ad"]).validate_node_name()
	d.set("ad", String(n["ad"]))
	d.set("tur", String(n["tur"]))
	d.set("editor", editor)
	d.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(n["yaw"]))), zemine(n["konum"]))
	_noktalar.add_child(d)
	return d


func tetik_kur(t: Dictionary) -> Node3D:
	var d: Node3D = Tetik.new()
	d.name = "T_" + String(t["ad"]).validate_node_name()
	d.set("ad", String(t["ad"]))
	d.set("boyut", t["boyut"])
	d.set("editor", editor)
	d.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(t["yaw"]))), zemine(t["konum"]))
	_tetikler.add_child(d)
	return d


## Belgedeki konum (y: zeminin üstü) → sahnedeki yerel konum
func zemine(p: Vector3) -> Vector3:
	return p if arazi.duz_mu() else Vector3(p.x, p.y + arazi.y(p.x, p.z), p.z)


func varlik_dugum(kimlik: String) -> Node3D:
	return _varliklar.get_node_or_null(NodePath(kimlik)) as Node3D if _varliklar else null


func nokta_dugum(ad: String) -> Node3D:
	if _noktalar:
		for c in _noktalar.get_children():
			if String(c.get("ad")) == ad:
				return c
	return null


func tetik_dugum(ad: String) -> Node3D:
	if _tetikler:
		for c in _tetikler.get_children():
			if String(c.get("ad")) == ad:
				return c
	return null


func nokta(ad: String) -> Transform3D:
	var n := nokta_dugum(ad)
	if n == null:
		_eksik(ad)
		return Transform3D.IDENTITY
	return n.global_transform


func tetik(ad: String) -> Signal:
	var t := tetik_dugum(ad)
	if t == null:
		_eksik(ad)
		# Bağlanabilir ama hiç yayılmayan sinyal (çağıran çökmesin; hata zaten yüksek sesle basıldı)
		var bos: Node3D = Tetik.new()
		_bos_tetik.append(bos)
		return bos.girdi
	return t.girdi


## Oturumdaki eksik ad başvurusu sayısı (testler okur)
static var eksik_sayisi := 0


static func _eksik(ad: String) -> void:
	eksik_sayisi += 1
	push_error("KUMREF eksik=%s" % ad)
	print("KUMREF eksik=%s" % ad)


func _exit_tree() -> void:
	for b: Node in _bos_tetik:
		if is_instance_valid(b):
			b.free()
	_bos_tetik.clear()


## Durağan ağacın karması: varlıklar (kimlik sırasıyla) + noktalar + tetikler
func karma() -> String:
	var s := PackedStringArray()
	if _varliklar:
		for c in _varliklar.get_children():
			s.append(String(c.name) + ":" + KumKatalog.karma(c as Node3D))
	for kap: Node3D in [_noktalar, _tetikler]:
		if kap == null:
			continue
		for c in kap.get_children():
			var n := c as Node3D
			s.append("%s|%s|%s" % [c.get("ad"), KumKatalog._xf_s(n.transform), str(c.get("boyut")) if c.get("boyut") != null else str(c.get("tur"))])
	return "\n".join(s).md5_text()
