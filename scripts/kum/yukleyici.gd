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
## Olmayan bir ada başvuru YÜKSEK SESLE hata verir: push_error + "KUMREF eksik=ad" satırı (print).
## editor = true: nokta direği, ad etiketi ve tetik çerçevesi görünür (oyun kurulumunda görünmez).

const Nokta := preload("res://scripts/kum/nokta.gd")
const Tetik := preload("res://scripts/kum/tetik.gd")

var belge: KumBelge
var editor := false
var eksik_kayitlar: Array = []
var _varliklar: Node3D
var _noktalar: Node3D
var _tetikler: Node3D
var _bos_tetik: Array = []


func kur(b: KumBelge, p_editor := false) -> void:
	belge = b
	editor = p_editor
	temizle()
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
	for c in get_children():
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
	var kok := KumKatalog.kur(_varliklar, kayit, v["ayar"], int(v["tohum"]), float(v["olcek"]))
	kok.name = String(v["kimlik"])
	kok.set_meta("kum_kimlik", String(v["kimlik"]))
	varlik_yerlestir(kok, v)
	return kok


static func varlik_yerlestir(kok: Node3D, v: Dictionary) -> void:
	var o := float(v.get("olcek", 1.0))
	if bool(KumKatalog.kayit(String(v["kayit"])).get("olcek_kilit", false)):
		o = 1.0
	kok.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(v["yaw"]))) * Basis.from_scale(Vector3.ONE * o), v["konum"])


func nokta_kur(n: Dictionary) -> Node3D:
	var d: Node3D = Nokta.new()
	d.name = "N_" + String(n["ad"]).validate_node_name()
	d.set("ad", String(n["ad"]))
	d.set("tur", String(n["tur"]))
	d.set("editor", editor)
	d.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(n["yaw"]))), n["konum"])
	_noktalar.add_child(d)
	return d


func tetik_kur(t: Dictionary) -> Node3D:
	var d: Node3D = Tetik.new()
	d.name = "T_" + String(t["ad"]).validate_node_name()
	d.set("ad", String(t["ad"]))
	d.set("boyut", t["boyut"])
	d.set("editor", editor)
	d.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(t["yaw"]))), t["konum"])
	_tetikler.add_child(d)
	return d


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
