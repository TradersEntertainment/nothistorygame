extends Node3D
## Yamaca oturan basamaklı sokak: taş basamaklar, iki yanda taş temelli evler, köşede yola bakan ev, yukarı kaçan insanlar.
## Kur: preload("res://scripts/level/basamakli_sokak.gd").kur(self, Transform3D(Basis(), ayak), {…}); sokak ayaktan yerel +z yönünde çıkar, zeminin yüksekliğini kendi
##   ışınla bulur (zemin katılaşana dek bekler), kareleri bölerek kurulur, çarpışması hazırdır. Kurulunca `hazir` olur.
## Ayarlar: AYAR tablosu. Hareket: goster() insanları basamaklara koyar, kac() yukarı koşturur; yol(yan) başkasının yürüyeceği noktaları verir (köşede biter).

const AYAR := {
	"boy": 10.8,                 # ayaktan köşeye (m)
	"yari_en": 1.7,              # sokağın yarı genişliği
	"basamak": 0.42,             # basamağın derinliği
	"en_dik": 0.5,               # bir basamak en çok bu kadar yükselir
	"kose_yari": 7.0,            # köşedeki enine yolun yarı boyu
	"kose_en": 1.3,
	"tas": Color("a79a80"),
	"tohum": 1,
	# Evler: yan (−1 sol, 1 sağ, 0 köşenin karşısı), uzak (ayaktan ön yüzün ortasına), kat, en
	"evler": [
		{"yan": -1, "uzak": 3.0, "kat": 2, "en": 5.0}, {"yan": 1, "uzak": 3.0, "kat": 2, "en": 5.0},
		{"yan": -1, "uzak": 8.1, "kat": 1, "en": 5.0}, {"yan": 1, "uzak": 8.1, "kat": 2, "en": 5.0},
		{"yan": 0, "kat": 2, "en": 5.0}],
	"ev_kay": 0.0,               # bütün evler ayaktan bu kadar daha uzakta (ayakta sahanlık, rampa varsa)
	"ev_boyu": 9.0,              # evin en çok derinliği
	"ev_tip": "sira",
	"ev_kur": Callable(),        # başka çağın evi: func(host, Transform3D ön yüzün ortası (+z cephe), {kat, en}) -> Vector3(en, saçak, derinlik)
	"kisiler": [],               # Person görünüşleri (goster() ya da kac() denene dek gizli)
	"kosu": 3.2,                 # m/sn
	"haric": [],                 # zemin ışınının görmeyeceği RID'ler (oyuncu)
}

signal kuruldu

var hazir := false
var ayar := {}
var _yol: Array = []             # yerel basamak üstleri
var _insan: Array = []


static func kur(host: Node3D, yer: Transform3D, ayar_ := {}) -> Node3D:
	var s = new()
	s.name = "BasamakliSokak"
	s.ayar = AYAR.duplicate(true)
	s.ayar.merge(ayar_, true)
	host.add_child(s)
	s.global_transform = yer
	s._kur()
	return s


## Ayaktan köşeye, köşeden yana (dünya noktaları). yan: sokağın ortasından kayma (m); köşede o yana döner
func yol(yan := 0.0) -> Array:
	var out: Array = []
	if _yol.is_empty():
		return out
	for p: Vector3 in _yol:
		out.append(to_global(p + Vector3(yan, 0, 0)))
	out.append(to_global(Vector3((float(ayar["kose_yari"]) - 0.6) * (1.0 if yan >= 0.0 else -1.0), (_yol[-1] as Vector3).y, float(ayar["boy"]) + float(ayar["kose_en"]) * 0.5)))
	return out


## İnsanlar basamaklarda durur (kapı açılırken görünmeden çağrılır: kimse göz önünde belirmesin)
func goster() -> void:
	for kisi: Person in _insan:
		if is_instance_valid(kisi):
			kisi.show()
			kisi.process_mode = Node.PROCESS_MODE_INHERIT


## İnsanlar yukarı koşar, köşeyi dönünce kaybolur
func kac() -> void:
	goster()
	for kisi: Person in _insan:
		if not is_instance_valid(kisi) or kisi.has_meta("kaciyor"):
			continue
		kisi.set_meta("kaciyor", true)
		var tw := kisi.create_tween()
		var once := kisi.global_position
		for q: Vector3 in yol(float(kisi.get_meta("yan"))).slice(int(kisi.get_meta("sira")) + 1):
			tw.tween_property(kisi, "global_position", q, maxf(0.2, once.distance_to(q) / float(ayar["kosu"])))
			once = q
		tw.tween_callback(kisi.queue_free)


## Zeminin yerel yüksekliği (NAN: zemin daha yok)
func _zemin(x: float, z: float) -> float:
	var u := to_global(Vector3(x, 45.0, z))
	var q := PhysicsRayQueryParameters3D.create(u, u - Vector3(0, 75.0, 0))
	q.exclude = ayar["haric"]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return to_local(hit["position"]).y if not hit.is_empty() else NAN


func _kur() -> void:
	var boy: float = ayar["boy"]
	for i in 240:
		if not is_nan(_zemin(0, 1.0)) and not is_nan(_zemin(0, boy)):
			break
		await get_tree().create_timer(0.25, false).timeout
	if is_nan(_zemin(0, 1.0)) or is_nan(_zemin(0, boy)):
		return
	var t0 := Time.get_ticks_msec()
	_basamaklar()
	var t1 := Time.get_ticks_msec()
	var en_uzun := t1 - t0            # en uzun tek adım: iş karelere bölünür, oyun takılmaz
	await get_tree().process_frame
	var liste := _ev_listesi()
	var adlar: Array = []
	for e: Dictionary in liste:
		if String(e["ad"]) != "":
			adlar.append(e["ad"])
	GModel.on_yukle(adlar)      # modeller iş parçacığında yüklenir
	while not GModel.hazir_mi(adlar):
		await get_tree().process_frame
	for e: Dictionary in liste:
		t1 = Time.get_ticks_msec()
		_ev(e)
		en_uzun = maxi(en_uzun, Time.get_ticks_msec() - t1)
		await get_tree().process_frame
	var yr: float = float(ayar["yari_en"]) - 0.9
	for k in (ayar["kisiler"] as Array).size():
		var kisi := Person.new(ayar["kisiler"][k])
		add_child(kisi)
		var sira := clampi(1 + k / 2, 0, _yol.size() - 1)
		var yan: float = [-0.85, 0.8, -0.25, 1.0][k % 4] * yr
		kisi.position = (_yol[sira] as Vector3) + Vector3(yan, 0, 0)
		kisi.set_meta("sira", sira)
		kisi.set_meta("yan", yan)
		kisi.hide()
		kisi.process_mode = Node.PROCESS_MODE_DISABLED
		_insan.append(kisi)
		await get_tree().process_frame
	hazir = true
	print("SOKAK hazir basamak=%d yukseklik=%.1f ev=%s en_uzun=%d ms" % [_yol.size(), (_yol[-1] as Vector3).y, str(adlar), en_uzun])
	kuruldu.emit()


func _basamaklar() -> void:
	var boy: float = ayar["boy"]
	var hw: float = ayar["yari_en"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(ayar["tohum"])
	var liste: Array = []
	var once := 0.0
	var z := 0.0
	var ayak := Vector3(0, 0, -0.1)
	_yol = [Vector3(0, 0, -0.2)]
	while true:
		var son := z >= boy
		var en: float = ayar["kose_en"] if son else ayar["basamak"]
		var ust := once
		for x: float in [-hw + 0.1, 0.0, hw - 0.1]:
			var h := _zemin(x, z + minf(en, 0.8))
			if not is_nan(h):
				ust = maxf(ust, h + 0.05)
		ust = minf(ust, once + float(ayar["en_dik"]))
		var x0: float = -float(ayar["kose_yari"]) if son else -hw
		var x1 := -x0
		while x0 < x1 - 0.3:
			var w := minf(rng.randf_range(0.95, 1.5), x1 - x0)
			if x1 - x0 - w < 0.45:
				w = x1 - x0
			liste.append([Vector3(x0 + w * 0.5, ust - 0.7, z + en * 0.5 + 0.02), Vector3(w - 0.012, 0.7, en + 0.05), 0.0,
				(ayar["tas"] as Color).darkened(rng.randf_range(0.0, 0.16))])
			x0 += w
		var yeni := Vector3(0, ust, z + en * 0.5)
		if yeni.z - ayak.z > 1.9 or son:
			_kati_rampa(ayak, yeni, hw * 2.0)
			ayak = yeni
			_yol.append(yeni)
		once = ust
		z += en
		if son:
			var kz := boy + en * 0.5
			_kati_rampa(Vector3(-float(ayar["kose_yari"]), once, kz), Vector3(float(ayar["kose_yari"]), once, kz), en)
			break
	load("res://scripts/level/kir_esya.gd").basamak(self, liste, int(ayar["tohum"]) + 1)


## Görünmez yürüme yüzü (basamak taşları tek ağ; ayak rampada kayar gibi değil, basamağın üstünde)
func _kati_rampa(a: Vector3, b: Vector3, en: float) -> void:
	_gizle(Props.ramp(self, a, b, en, Color.WHITE))


func _gizle(b: Node) -> void:
	load("res://scripts/world/ist/deniz_set.gd").gizle(b, true)


## Evlerin yeri, yönü ve modeli: [{on (ön yüzün ortası), yon (derece), v, ad}]
func _ev_listesi() -> Array:
	var out: Array = []
	var kullanilan := {}
	var hw: float = float(ayar["yari_en"]) + 0.05
	for e: Dictionary in ayar["evler"]:
		var yan := int(e["yan"])
		var o := e.duplicate()
		o["on"] = Vector3(hw * yan, 0, float(e["uzak"]) + float(ayar["ev_kay"])) if yan != 0 else Vector3(0, 0, float(ayar["boy"]) + float(ayar["kose_en"]) + 0.05)
		o["yon"] = -90.0 * yan if yan != 0 else 180.0
		o["ad"] = ""
		if not (ayar["ev_kur"] as Callable).is_valid():
			var eski := IstSehir.v2
			IstSehir.v2 = true
			var adaylar: Array = IstEvler.ornekler(int(e["kat"]), float(e["en"]), float(e["en"]), float(ayar["ev_boyu"]))
			if adaylar.is_empty():
				adaylar = IstEvler.ornekler(int(e["kat"]))
			adaylar.sort_custom(func(a: int, b: int) -> bool: return _ev_puan(a, kullanilan) < _ev_puan(b, kullanilan))
			var v: int = adaylar[0]
			kullanilan[v] = true
			o["v"] = v
			var ad := IstEvModel.sec(v, String(ayar["ev_tip"]), _ev_yeri(o, IstEvler.dims(v).z))
			if ad != "" and not ad.contains("@"):
				o["ad"] = ad.get_slice("#", 0)
			IstSehir.v2 = eski
		out.append(o)
	return out


## Önce modeli olan, sonra daha kullanılmamış ev
func _ev_puan(v: int, kullanilan: Dictionary) -> int:
	return (2 if IstEvModel.adaylar(v, String(ayar["ev_tip"])).is_empty() else 0) + (1 if kullanilan.has(v) else 0)


func _ev_yeri(e: Dictionary, derin: float) -> Vector3:
	return to_global((e["on"] as Vector3) - Basis(Vector3.UP, deg_to_rad(float(e["yon"]))).z * (derin * 0.5))


## Ev: kapısı basamakla aynı hizada, altı yamaca gömülü taş temel, çarpışması kutu
func _ev(e: Dictionary) -> void:
	var on: Vector3 = e["on"]
	var ba := Basis(Vector3.UP, deg_to_rad(float(e["yon"])))
	var alt := INF
	var ust := -INF
	for k: float in [-0.5, 0.0, 0.5]:
		var p := on + ba.x * (float(e["en"]) * k) - ba.z * 0.3
		var h := _zemin(p.x, p.z)
		if not is_nan(h):
			alt = minf(alt, h)
			ust = maxf(ust, h)
	if alt == INF:
		return
	var taban := lerpf(alt, ust, 0.6) + 0.15
	var o := Vector3.ZERO
	if (ayar["ev_kur"] as Callable).is_valid():
		o = (ayar["ev_kur"] as Callable).call(self, Transform3D(ba, Vector3(on.x, taban, on.z)), e)
	else:
		var v := int(e["v"])
		o = IstEvler.dims(v)
	var orta := on - ba.z * (o.z * 0.5)
	var yeri := Vector3(orta.x, taban, orta.z)
	if not (ayar["ev_kur"] as Callable).is_valid():
		var ad := String(e["ad"])
		if ad == "" or GModel.koy(self, ad, yeri, float(e["yon"]), IstEvModel.hedef(ad)) == null:
			var eski := IstSehir.v2
			IstSehir.v2 = true
			var mi := MeshInstance3D.new()
			mi.mesh = IstEvler.mesh(int(e["v"]), String(ayar["ev_tip"]), 0)
			mi.transform = Transform3D(ba, yeri)
			add_child(mi)
			IstSehir.v2 = eski
	var temel := Node3D.new()
	temel.name = "Temel"
	temel.transform = Transform3D(ba, yeri)
	add_child(temel)
	var dip := alt - taban - 1.0
	var D := load("res://scripts/world/ist/deniz_set.gd")
	D.govde(temel, -o.x * 0.5 - 0.04, o.x * 0.5 + 0.04, {"zf": o.z * 0.5 + 0.06, "s": 1.0, "T": o.z + 0.1, "H": 0.01, "dip": dip,
		"su": dip - 0.4, "kaide": 0.0, "lod": 0, "tohum": int(ayar["tohum"]) + int(on.z * 3.0) + int(on.x)}, [], "EvTemeli")
	var kutu := Props.solid(self, Vector3(o.x, o.y - dip, o.z), yeri + Vector3(0, (o.y + dip) * 0.5, 0), Color.WHITE)
	kutu.rotation.y = deg_to_rad(float(e["yon"]))
	D.gizle(kutu)
