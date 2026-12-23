extends RefCounted
## IST3D yükleyici (P6): Blender'da modellenmiş İstanbul kiti. class_name YOK:
##   const Ist3d := preload("res://scripts/world/ist/ist3d.gd")
##   if Ist3d.acik("cadde"): await Ist3d.kur(...)
##
## · Bayrak bölge bölgedir ve varsayılanı KAPALI; `--ist3d=cadde` (virgülle çok bölge) açar, `--ist3d=0` hepsini kapatır.
## · Bölge kurulmadan önce assets/ist3d/liste.json'daki bütün ağlar, dokular ve ev planı denetlenir. Biri eksikse bölgenin TAMAMI
##   eski hâliyle kalır ve push_error("IST3D EKSIK <bölge>/<parça>") yazılır: yarım bölge kurulamaz.
## · Ağlar çevrim dışı birleşiktir (tools/ist3d/bolge.py + cevir.gd): oyunda yalnız yüklenir ve düğümlenir.
## · Kademe: yakın düğümün `visibility_parent`'ı uzak düğümdür (uzak görünürken yakın gizlenir; boşluk ya da çift çizim olmaz).
##   Gölgeyi yalnız `golge_*` düğümleri atar (SHADOWS_ONLY, 5 cm geride, kademe zincirinin dışında).
## · Eski görünüş: her şey bugünkü gibi kurulur (çarpışma ve rastgele sıra kendiliğinden aynı), sonra kitin kapladığı hacimdeki
##   ÇİZİM kesilir (ist3d_kes.gd). Çarpışmaya, düğüm adlarına ve sıraya dokunulmaz.

const IST3D := {"cadde": false, "kara": false, "sehir": false, "deniz": false, "galata": false, "eski": false, "ordu": false, "anit": false}
const KOK := "res://assets/ist3d/"
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
const Kes := preload("res://scripts/world/ist/ist3d_kes.gd")
const Ates := preload("res://scripts/world/ist/ist3d_ates.gd")
const DOKU := {"ist_renk": "doku/ist_renk.png", "ist_nrk": "doku/ist_nrk.png", "ist_ince": "doku/ist_ince.png", "ist_isci": "doku/ist_isci.png", "ist_makro": "doku/ist_makro.png",
	"ist_palet": "doku/ist_palet.png", "uzak_renk": "doku/uzak_renk.png", "uzak_nrk": "doku/uzak_nrk.png"}
const GOLGELENDIRICI := {"kit": "ist3d", "kumas": "ist3d_kumas", "temas": "ist3d_temas"}

static var _liste: Dictionary = {}
static var _mal := {}                # "kit" | "kumas" | "temas" | "golge" → Material
static var _komut: Variant = null    # komut satırı: null yok, Dictionary açılan bölgeler
static var kip := ""                 # etkin GÜN kipi
static var kurulu := {}              # bölge → kurulum satırı (kurulum bitince; eksikse "EKSIK …")


static func acik(bolge: String) -> bool:
	if _komut == null:
		_komut = {}
		for a: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
			if a.begins_with("--ist3d="):
				for b in a.trim_prefix("--ist3d=").split(",", false):
					_komut[b] = true
	if _komut.has("0"):
		return false
	return _komut.has(bolge) or bool(IST3D.get(bolge, false))


static func liste() -> Dictionary:
	if _liste.is_empty() and FileAccess.file_exists(KOK + "liste.json"):
		_liste = JSON.parse_string(FileAccess.get_file_as_string(KOK + "liste.json"))
	return _liste


## Eksik parça denetimi. plan: bölümün bugünkü ev planı {"ev31_01": [yan, z_orta, uzunluk, h, durum]}; liste.json'daki ile aynı olmalı
## (evler o plana göre modellendi; rastgele sıra bir gün kayarsa yanlış yere ev konmasın). Dönen: ilk eksiğin adı, "" ise tam.
static func eksik(bolge: String, plan := {}) -> String:
	var l: Dictionary = (liste().get("bolge", {}) as Dictionary).get(bolge, {})
	if l.is_empty():
		return "liste.json"
	var sinama := OS.get_cmdline_user_args().has("--ist3d-ara")            # ara teslim: yalnız sınama ve kare araçları verir
	if not sinama:
		for k in ["eksik", "yer_tutucu"]:
			if not (l[k] as Array).is_empty():
				return String(l[k][0])
	for d: Dictionary in l["dugum"]:
		if not ResourceLoader.exists(_yol(bolge, d["ad"])):
			return d["ad"]
	for k in DOKU:
		if not ResourceLoader.exists(KOK + DOKU[k]):
			return k
	for k in ["alev", "puf_a", "puf_b"]:
		if not ResourceLoader.exists(KOK + "doku/%s.png" % k):
			return "doku/" + k
	if Ates.tablo().is_empty():
		return "duman.json"
	if not ResourceLoader.exists(KOK + "dunya/%s.png" % l["cerceve"]):
		return "dunya/" + String(l["cerceve"])
	for ad: String in l["plan"]:
		var a: Array = l["plan"][ad]
		var b: Array = plan.get(ad, [])
		if b.size() != a.size():
			return "plan/" + ad
		for i in a.size():
			if (a[i] is String and a[i] != b[i]) or (not a[i] is String and absf(float(a[i]) - float(b[i])) > 0.002):
				return "plan/" + ad
	return ""


static func _yol(bolge: String, ad: String) -> String:
	return KOK + bolge + "/" + ad + ".res"


# ------------------------------------------------------------------ malzeme

static func malzeme(ad: String) -> Material:
	if _mal.has(ad):
		return _mal[ad]
	if ad == "golge":
		var s := StandardMaterial3D.new()
		s.resource_name = "ist3d_golge"
		_mal[ad] = s
		return s
	var m := ShaderMaterial.new()
	m.resource_name = "ist3d_" + ad
	m.shader = load("res://scripts/world/ist/%s.gdshader" % GOLGELENDIRICI[ad])
	for k in DOKU:
		m.set_shader_parameter(k, load(KOK + DOKU[k]))
	_mal[ad] = m
	return m


## Dünya kapanma haritası (§4): doku + dünya metresi → (u, yükseklik, v). host: bölgenin kendi çerçevesi
static func dunya_bagla(cerceve: String, host: Transform3D) -> void:
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KOK + "dunya/%s.json" % cerceve))
	var kx := 1.0 / (float(b["x"][1]) - float(b["x"][0]))
	var kz := 1.0 / (float(b["z"][1]) - float(b["z"][0]))
	var yerel := Transform3D(Basis(Vector3(kx, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, kz)), Vector3(-float(b["x"][0]) * kx, -float(b["y0"]), -float(b["z"][0]) * kz))
	var xf := Projection(yerel * host.affine_inverse())
	for ad in GOLGELENDIRICI:
		var m := malzeme(ad) as ShaderMaterial
		m.set_shader_parameter("ist_dunya", load(KOK + "dunya/%s.png" % cerceve))
		m.set_shader_parameter("ist_dunya_xf", xf)


## GÜN kipi: kit malzemeleri + bölümün ortamı ve güneşi. ortam: false → yalnız malzeme (bölüm kendi göğünü kurmuş)
static func saat(yeni: String, we: WorldEnvironment, gunes: DirectionalLight3D, gok := true) -> void:
	kip = yeni
	Gun.ortama(yeni, we, gunes, gok)
	for ad in GOLGELENDIRICI:
		Gun.malzemeye(malzeme(ad) as ShaderMaterial, yeni, we.environment if we != null else null)
	Ates.saat(yeni)


# ------------------------------------------------------------------ kurulum

## Bölgeyi kurar; başarısızsa null (eski hâl bozulmadan durur). Ağaç içinde çağrılmalı (host ağaçta); `await` ister.
##   sec: "plan" (ev planı), "kes": Array[Node] (çizimi kesilecek eski kökler), "ates": Array[Node3D] (eski ateş ve tüten yerler: bölgenin
##   içindekilerin yerine kitin ateşi, dumanı), "kip", "we", "gunes", "bekle" (false: kareye bölmeden)
static func kur(host: Node3D, bolge: String, sec := {}) -> Node3D:
	var e := eksik(bolge, sec.get("plan", {}))
	if e != "":
		push_error("IST3D EKSIK %s/%s" % [bolge, e])
		kurulu[bolge] = "EKSIK " + e
		return null
	var l: Dictionary = liste()["bolge"][bolge]
	var t0 := Time.get_ticks_usec()
	for d: Dictionary in l["dugum"]:
		ResourceLoader.load_threaded_request(_yol(bolge, d["ad"]), "ArrayMesh", true)
	var kok := Node3D.new()
	kok.name = "Ist3d_" + bolge
	kok.set_meta("no_bake", true)
	kok.set_meta("birlik_yok", true)
	kok.set_meta("ist3d", bolge)
	kok.visible = false                                                    # eski çizim kesilene dek görünmez: iki görünüş hiçbir karede üst üste gelmez
	kurulu.erase(bolge)
	host.add_child(kok)
	# Taş kenarına düşen gölge düşük süzgeçte testere dişli (kamera 6, kapı ayağı); shadow_blur Compatibility'de tek başına değiştirmiyor.
	if int(GameState.settings.get("quality", 2)) >= 2:
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
		kok.tree_exiting.connect(func(): RenderingServer.directional_soft_shadow_filter_set_quality(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality")))
	kok.tree_exiting.connect(func(): RenderingServer.directional_shadow_atlas_set_size(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/size"), ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/16_bits")))      # gece küçülüyor (Gun.ortama)
	dunya_bagla(l["cerceve"], kok.global_transform)
	saat(sec.get("kip", "gunduz"), sec.get("we"), sec.get("gunes"), bool(sec.get("gok", true)))
	var dug := {}
	var en_uzun := 0.0
	var bol: bool = sec.get("bekle", true) and not OS.get_cmdline_user_args().has("--ist3d-hemen")     # kare araçları: yazılımla çizimde kare saniyeler sürer
	var kare0 := Engine.get_process_frames()
	var t1 := Time.get_ticks_usec()
	for d: Dictionary in l["dugum"]:
		var y := _yol(bolge, d["ad"])
		while bol and ResourceLoader.load_threaded_get_status(y) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			en_uzun = maxf(en_uzun, Time.get_ticks_usec() - t1)
			await host.get_tree().process_frame
			t1 = Time.get_ticks_usec()
		var n := _dugum(d, ResourceLoader.load_threaded_get(y))
		kok.add_child(n)
		dug[d["ad"]] = n
		if bol and Time.get_ticks_usec() - t1 > 4000:
			en_uzun = maxf(en_uzun, Time.get_ticks_usec() - t1)
			await host.get_tree().process_frame
			t1 = Time.get_ticks_usec()
	for d: Dictionary in l["dugum"]:
		if d["ebeveyn"] != null:
			(dug[d["ad"]] as Node3D).visibility_parent = (dug[d["ad"]] as Node).get_path_to(dug[d["ebeveyn"]])
	var at: Array[Vector3] = []
	for a: Node3D in sec.get("ates", []):
		if is_instance_valid(a) and Kes.icinde(a.global_position, bolge):
			at.append(kok.to_local(a.global_position))
	Ates.kur(kok, at)
	var t_dug := Time.get_ticks_usec()
	var kes := {}
	if sec.has("kes"):
		kes = await Kes.uygula(sec["kes"], bolge, bol)
		var ortu: GDScript = load("res://scripts/level/zemin.gd").Ortu           # kameranın çevresine akan ot ve çakıl: kesim anında ağaçta olmayanı da kapsar
		var sus := Kes.icinde.bind(bolge)
		ortu.sustur(sus)
		kok.tree_exiting.connect(func(): ortu.birak(sus))
	kok.visible = true
	kurulu[bolge] = "IST3D KUR bolge=%s dugum=%d ucgen_k0=%d kare=%d ms=%.0f en_uzun_is_ms=%.1f kes_ms=%.0f kes_en_uzun_ms=%.1f (%s) kesilen=%d agir=%s" % [bolge, dug.size(),
		(l["dugum"] as Array).reduce(func(a, d): return a + (int(d["ucgen"]) if String(d["ad"]).ends_with("_k0") else 0), 0), Engine.get_process_frames() - kare0,
		(t_dug - t0) / 1000.0, en_uzun / 1000.0, (Time.get_ticks_usec() - t_dug) / 1000.0, float(kes.get("en_uzun", 0.0)) / 1000.0, kes.get("en_uzun_ad", ""), int(kes.get("ucgen", 0)), kes.get("agir", "-")]
	print(kurulu[bolge])
	return kok


static func _dugum(d: Dictionary, m: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = d["ad"]
	n.mesh = m
	n.material_override = malzeme(d["malzeme"])
	n.set_meta("no_bake", true)
	n.set_meta("birlik_yok", true)
	n.set_meta("ist3d", d["grup"])
	if bool(d["golge"]):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		return n
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if float(d["bas"]) > 0.0:
		n.visibility_range_begin = d["bas"]
		n.visibility_range_begin_margin = d["bas_pay"]
	if float(d["son"]) > 0.0:
		n.visibility_range_end = d["son"]
		n.visibility_range_end_margin = d["son_pay"]
	return n
