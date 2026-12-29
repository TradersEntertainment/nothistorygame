class_name Crowd
extends RefCounted
## Kalabalık: gerçek karakter modelinin (Soldier / Person) birebir donmuş kopyası. Model bir kez kurulur; yüz,
## bıyık, börk ya da miğfer, kaftan, silah dahil bütün parçaları tek ağa pişirilir ve MultiMesh ile çoğaltılır.
## Yakından bakınca canlı askerle aynıdır (yalnız nefes almaz). Uzaklık katmanı: NEAR metreye kadar bu ağ, ötesinde
## (seçilemeyecek uzaklıkta) hafif siluet. Parçalar 64 m'lik hücrelere bölünür; her hücre kendi uzaklığına göre seçilir.
##
## Kullanım: Crowd.place(parent, [[Transform3D, {"side": "O", "coat": Color, "hat": "bork", "arm": "spear"}], ...])

const Evre := preload("res://scripts/veri/evre.gd")
const Bekle := preload("res://scripts/veri/bekle.gd")

const NEAR := 150.0
const CELL := 64.0
const OTT_COATS := [Color("b3262d"), Color("2f5fa8"), Color("3a6b3a"), Color("8a6a4a"), Color("6a4a3a"), Color("c98a3a")]
const BYZ_COATS := [Color("7a2a24"), Color("5a6a7a"), Color("8a8e96"), Color("4a3a2e"), Color("6a5a48"), Color("3a4a6a")]

static var _meshes := {}
static var _mat_cache: StandardMaterial3D
## G25b: kadro modeli açıkken (GDeri) donmuş kopya modelden pişer (scripts/npc/g_deri_pisir.gd)
const GDeriPisir := preload("res://scripts/npc/g_deri_pisir.gd")
const KodImza := preload("res://scripts/veri/kod_imza.gd")
const Buda := preload("res://scripts/veri/onbellek_buda.gd")


## Osmanlı askeri. hat: "bork" ya da "turban"; arm: "spear", "bow", "sword_shield", "" (boş el).
## pose: "" (ayakta) ya da bir Rig işi ("sit_ground": ateş başında bağdaş kurmuş).
## arm "tool:<alet>" (yayma P0, Stage.station donuk istasyon): iş aleti (Items.TOOLS) pozdan sonra ele verilir,
## pişmiş modelde avuçta durur (pose aletin işi olmalı: "tool:mallet" + "hammer").
## model (G25b): kadro modeli zorla ("-": modelsiz, eski bebek); boşsa başlık/silahtan seçilir (_model_sec)
static func ottoman(coat: Color, hat := "bork", arm := "spear", pose := "", model := "") -> ArrayMesh:
	var key := "O|%s|%s|%s|%s" % [coat.to_html(), hat, arm, pose] + ("|" + model if model != "" else "")
	if arm.begins_with("tool:"):
		key += "|" + KodImza.al("kalabalik", ["res://scripts/level/items.gd"])      # alet modeli değişince yeniden pişer
	if not _meshes.has(key) and not _from_disk(key):
		var ev := Evre.basla(key)
		var s := Soldier.new(coat, "stand", hat)
		var zm := model if model != "" else _model_sec("O", hat, arm, absi(hash(coat.to_html() + pose)), coat)
		if zm == "-":
			s.set_meta("gderi_yok", true)
		elif zm != "":
			s.set_meta("gderi_model", zm)
		_meshes[key] = _bake(s, func():
			if arm != "" and not arm.begins_with("tool:"):
				s.equip(arm)
			_pose(s, pose, hash(key))
			if arm.begins_with("tool:"):
				var t := s.give_tool(arm.substr(5), {"activity": pose, "phase": 0.3, "frozen": true})
				if t:
					Items._tool_pose(s, t))
		Evre.bitir(ev)
		_to_disk(key)
	return _meshes[key]


## Rig'in işini (oturuş vb.) donmuş modele uygular: iş hareketi birkaç adımda yerine oturur.
## tohum: oturuş çeşidi (Rig.otur_cesit) bundan seçilir; hepsi başlangıç noktasında piştiği için ateş başındaki herkes aynı oturuyordu
static func _pose(n: Node3D, pose: String, tohum := 0) -> void:
	if pose == "":
		return
	var rg = n.get("rig")
	if not (rg is Rig):
		return
	(rg as Rig).activity = pose
	(rg as Rig).otur_cesit = posmod(tohum, Rig.OTUR_CESIT.size())
	for i in 60:
		(rg as Rig).update(0.1, false, false)


## Bizans savunanı: miğfer, zincir zırh; arm: "spear", "bow", "spear_shield", "".
## pose "aim": okçu yayı germiş (sol kol öne, yay dik; sağ el çenede, kiriş çekili).
static func byzantine(coat: Color, arm := "spear", pose := "") -> ArrayMesh:
	var key := "B|%s|%s|%s" % [coat.to_html(), arm, pose]
	if not _meshes.has(key) and not _from_disk(key):
		var ev := Evre.basla(key)
		var i := BYZ_COATS.find(coat)
		var p := Person.new({"coat": coat, "pants": [Color("3a2a22"), Color("2a2a30"), Color("4a3a2a")][maxi(i, 0) % 3], "hat": "helm",
			"beard": i % 3 != 1, "mustache": i % 2 == 0, "n": 900 + i})
		p.set_meta("no_talk", true)
		var zm := _model_sec("B", "helm", arm, i)
		if zm != "":
			p.set_meta("gderi_model", zm)
		_meshes[key] = _bake(p, func():
			if arm != "":
				p.equip(arm, BYZ_COATS[(maxi(i, 0) + 2) % BYZ_COATS.size()])
			_pose(p, pose, hash(key))
			if pose == "aim":
				# Yay dirseğe bağlı: kol öne kalkınca yay da yatar; dik tutulsun
				var bw := p.find_child("Bow", true, false) as Node3D
				if bw:
					bw.rotation.x = 1.45)
		Evre.bitir(ev)
		_to_disk(key)
	return _meshes[key]


## Ordugâh ya da şehir halkı (kaftanlı, sarıklı / başı açık).
## tip (G25b): kadro modeli tipi (g_deri_esleme.gd TIP; "biz_erkek": şehir halkı); boşsa model yok (sivilin tarafı ve
## dönemi kişiden okunamaz: kuran yer söyler)
static func civilian(coat: Color, hat := "turban", pose := "", tip := "") -> ArrayMesh:
	# Türü yazılmamış sivil hiçbir yoldan eski oyuncak bebek olmaz (ordugâhın esiri ve çerçisi, PoseCrew doğrudan çağırıyor)
	if tip == "":
		tip = _sivil_tip({"coat": coat, "hat": hat, "pose": pose})
	var key := "C|%s|%s|%s" % [coat.to_html(), hat, pose] + ("|" + tip if tip != "" else "")
	if not _meshes.has(key) and not _from_disk(key):
		var ev := Evre.basla(key)
		var p := Person.new({"coat": coat, "pants": Color("3a3028"), "hat": hat, "mustache": true, "beard": hat == "turban",
			"skin": Color("d9a07a"), "n": 700})
		p.set_meta("no_talk", true)
		if tip != "":
			p.set_meta("gderi_tip", tip)
			p.set_meta("gderi_tohum", hash(coat.to_html()))
		else:
			p.set_meta("gderi_yok", true)
		_meshes[key] = _bake(p, func(): _pose(p, pose, hash(key)))
		Evre.bitir(ev)
		_to_disk(key)
	return _meshes[key]


## Pişmiş modellerin disk önbelleği (user://crowd_cache): her asker türü ~0,1 sn'de pişer, bir bölümde 25–30 tür
## olur; önbellek olmadan her bölüm yüklemesi ve ana menüye dönüş saniyelerce donuyordu. Model kodu değişince
## BAKE_VERSION artırılır (ya da karakter betikleri değişir: anahtara dosya özetleri katılır).
const BAKE_VERSION := 2      # 2: ağ el noktalarını taşır ("eller")
const CACHE_DIR := "user://crowd_cache"
static var _salt := {}            # imza adı → tuz
static var SOGUK := OS.has_environment("CROWD_SOGUK")      # ölçüm: disk önbelleği okunmaz


## G25b: kalabalık kopyasının modeli spec'ten (taraf, başlık, silah); Bizans'ta aynı silahlı sıranın üçte biri muhafız
static func _model_sec(side: String, hat: String, arm: String, i := 0, coat := Color.WHITE) -> String:
	if side == "B":
		match arm:
			"bow":
				return ["biz_okcu", "biz_okcu2"][posmod(i, 2)]
			"spear_shield":
				return ["biz_muhafiz", "biz_muhafiz2"][posmod(i, 2)]
			_:
				return ["biz_mizrakci", "biz_mizrakci2", "biz_muhafiz2"][posmod(i, 3)]
	match hat:
		"bork":
			return preload("res://scripts/npc/g_deri_esleme.gd").yeniceri(coat)
		"turban", "azap":
			return "osm_okcu" if arm == "bow" else str(["azap3a", "azap3b", "azap3c", "osm_sarikli_er"][posmod(i, 4)])
		"helmet":
			return "sipahi"
	return ""


## Betiğin özeti. Dağıtılan sürümde betik ikilidir (.gdc): .gd özeti boş kalıyor, BAKE_VERSION artırılmadan değişen poz oyuncuda
## eski pişmiş askeri bırakıyordu
static func _ozet(f: String) -> String:
	return FileAccess.get_md5(f if FileAccess.file_exists(f) else f + "c")


## Asker ve halk (O|, B|, C|): tuz yalnız pişirmeyi belirleyen kodun imzası (veri/kod_imza.gd), alakasız satır bütün kalabalığı yeniden
## pişirmez. Hayvan ve sokak ikizi (HV|, HY|…) kendi dosyalarından pişer: onlarda dosyaların tam özetleri
static func _cache_path(key: String) -> String:
	var imza := "kalabalik" if key.substr(0, 2) in ["O|", "B|", "C|"] else ""
	if not _salt.has(imza):
		var parts: String = str(BAKE_VERSION) + str(Engine.get_version_info()["string"])
		parts += KodImza.al(imza, ["res://scripts/npc/soldier.gd", "res://scripts/npc/person.gd", "res://scripts/npc/char_kit.gd", "res://scripts/npc/rig.gd"])
		parts += GDeriPisir.tuz_kod(imza)      # modelin kendi izi ağın üst verisinde (_from_disk)
		if imza == "" and not FileAccess.file_exists("res://scripts/npc/g_deri.gd"):      # GDeriPisir.tuz yalnız .gd'ye bakar: dağıtılan sürümde ikilileri
			for f in ["g_deri", "g_deri_esleme", "g_deri_kadro_1453", "g_deri_pisir", "kavrama", "g_ayak", "konus_govde"]:
				parts += _ozet("res://scripts/npc/%s.gd" % f)
		_salt[imza] = parts.md5_text()
	return CACHE_DIR.path_join("%s_%s.res" % [_salt[imza].left(8), (key + _salt[imza]).md5_text()])


## Bu dosyanın yazdığı adlar: "imza_özet.res"; 28 Aralık'a kadar imzasız "özet.res"
const AD_BICIMI := "^([0-9a-f]{8}_)?[0-9a-f]{32}\\.res$"

## Geçerli adların başları (onbellek_buda.gd): öbürleri eski koddan kalmıştır
static func _onekler() -> Array:
	return ["O|", "HV|"].map(func(k: String) -> String: return _cache_path(k).get_file().left(9))


static func _from_disk(key: String) -> bool:
	if SOGUK:
		return false
	Buda.iste(CACHE_DIR, AD_BICIMI, _onekler)
	var path := KodImza.oku_yolu(_cache_path(key))      # paketle gelen hazırı varsa o
	if path.begins_with("user://") and not FileAccess.file_exists(path):
		return false
	var m := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
	if m == null or (m.has_meta("gderi") and str(m.get_meta("gderi_iz", "")) != GDeriPisir.model_izi(str(m.get_meta("gderi")))):
		return false
	_meshes[key] = m
	return true


static func _to_disk(key: String) -> void:
	if not _meshes.has(key):
		return
	if _toplu:      # ağı daha dolmadı: toplu_bitir yazar
		_yazilacak.append(key)
		return
	if GDeriPisir.taze_model(str((_meshes[key] as ArrayMesh).get_meta("gderi", ""))):
		return
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	# Önce geçici dosyaya, sonra yerine taşı: aynı anda koşan iki oyun (paralel testler) yarım yazılmış dosyayı okumasın
	var path := _cache_path(key)
	var tmp := path.get_basename() + ".%d.tmp.res" % OS.get_process_id()
	if ResourceSaver.save(_meshes[key], tmp, ResourceSaver.FLAG_COMPRESS) == OK:
		DirAccess.rename_absolute(tmp, path)


## HIZ (28 Aralık): TOPLU PİŞİRME. Kişi başına ~130 ms'nin ~100'ü saf hesap (derileme, birleştirme, uzaklık basamakları); hepsi ana
## iş parçacığında sırayla koşuyordu (30o: 222 kişi türü, 29 sn). Topluda kişi ana iş parçacığında kurulup pozu okunur, hesabı
## WorkerThreadPool'a verilir; hepsi bitince ağlar SIRAYLA doldurulur. Ağlar tek tek pişenle bit bit aynıdır (tests/_cevre/pisir_dene).
## isler: ottoman/byzantine/civilian çağıran işlevler ([func(): Crowd.ottoman(...)]); dönüşte hepsi _meshes'te hazırdır.
static var _toplu := false
static var _bekleyen: Array = []        # [ArrayMesh (boş), toplanan veri, iş no]
static var _yazilacak: Array[String] = []

static func toplu(isler: Array) -> void:
	if isler.size() < 2 or _toplu or OS.has_environment("CROWDTOPLU0"):
		for f: Callable in isler:
			f.call()
		return
	_toplu = true
	for f: Callable in isler:
		f.call()
	_toplu = false
	for b: Array in _bekleyen:
		Bekle.gorev(b[2])
		_doldur(b[0], b[1])
		LoadingScreen.nabiz("crowd_bake")
	_bekleyen.clear()
	for k in _yazilacak:
		_to_disk(k)
	_yazilacak.clear()


## Verilen öğelerin (place'in spec'leri) pişmemiş yakın ağlarını topluca pişirir
static func onden_pisir(specler: Array) -> void:
	var gor := {}
	var isler: Array = []
	for sp: Dictionary in specler:
		var k := "%s|%s|%s|%s|%s|%s|%s" % [sp.get("side", "O"), (sp.get("coat", Color.WHITE) as Color).to_html(), sp.get("hat", ""), sp.get("arm", ""),
			sp.get("pose", ""), sp.get("tip", ""), sp.get("model", "")]
		if not gor.has(k):
			gor[k] = true
			isler.append(func() -> void: _near_mesh(sp))
	toplu(isler)


## Karakteri sahneye koymadan önce görünmez kurar, bütün görünür parçalarını kök uzayında tek yüzeye toplar.
static func _bake(n: Node3D, after: Callable) -> ArrayMesh:
	var d := _topla(n, after)
	var out := ArrayMesh.new()
	if _toplu:
		_bekleyen.append([out, d, WorkerThreadPool.add_task(_hesapla.bind(d), true, "crowd_bake")])
		return out
	_hesapla(d)
	_doldur(out, d)
	return out


## Ana iş parçacığı: kişi kurulur, pozu verilir, ağlarının dizileri ve dönüşümleri toplanır, kişi silinir
static func _topla(n: Node3D, after: Callable) -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	n.visible = false
	if Evre.pisiyor():      # kişinin huyu (konus_govde.huy, durus) adından seçilir: motorun verdiği ad her açılışta başka
		n.name = "Pisen%d" % Evre.no(n)
	# Sahne kurulurken kök düğüm meşguldür: model, her zaman ağaçta olan GameState'in altında kurulur
	var holder: Node = tree.root.get_node_or_null("GameState")
	if holder == null:
		holder = tree.root
	holder.add_child(n)          # _ready: parçalar kurulur, CharKit.bake birleştirir
	if after.is_valid():
		after.call()
	# G25b: kadro modeli (açıksa): eşzamanlı giydirme + poz aktarımı; bebeğin ağları gizli, eşyalar görünür kalır
	var g := GDeriPisir.hazirla(n)
	if g == null:
		CharKit.tam(n)      # modeli olmayan: kukla figüre katılır
	var inv := n.global_transform.affine_inverse()
	var parca: Array = []
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.visible or (g and g.model.is_ancestor_of(mi)):
			continue
		var m := mi.material_override as StandardMaterial3D
		if m and (m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.albedo_color.a < 0.99):
			continue
		var tint := Color.WHITE if (m == null or m.vertex_color_use_as_albedo) else m.albedo_color
		var xf := inv * mi.global_transform
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
			if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var vc: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			if mi.has_meta("pisen_renk"):      # dokulu hayvan (tavuk_model.gd, dort_ayak.gd): rengini dokusundan verir
				vc = (mi.get_meta("pisen_renk") as Callable).call()
			var sm := mi.get_surface_override_material(si) as StandardMaterial3D
			var st := tint
			if m == null and sm == null and mi.mesh.surface_get_material(si) is StandardMaterial3D:
				var mm := mi.mesh.surface_get_material(si) as StandardMaterial3D
				if not mm.vertex_color_use_as_albedo:
					st = mm.albedo_color
			parca.append([arr, vc, xf, st])
	var d := {"parca": parca, "gad": str(g.ad) if g else "", "byz": GDeriPisir.beyaz_uv(str(g.ad)) if g else Vector2.ZERO,
		"el": _eller(n, g, inv), "deri": GDeriPisir.deri_topla(g, inv, GDeriPisir.ton_rengi(n)) if g else []}
	holder.remove_child(n)
	n.queue_free()
	return d


## Saf hesap (düğüme, sunucuya, ortak duruma dokunmaz): tek yüzeyin dizileri ve uzaklık basamakları
static func _hesapla(d: Dictionary) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var modelli := str(d["gad"]) != ""
	var byz: Vector2 = d["byz"]
	for p: Array in d["parca"]:
		var arr: Array = p[0]
		var vc: PackedColorArray = p[1]
		var xf: Transform3D = p[2]
		var st: Color = p[3]
		var nb := xf.basis.inverse().transposed()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var base := verts.size()
		for k in v.size():
			verts.append(xf * v[k])
			norms.append((nb * nr[k]).normalized() if nr.size() > k else Vector3.UP)
			var col := vc[k] if vc.size() > k else Color.WHITE
			cols.append(Color(col.r * st.r, col.g * st.g, col.b * st.b, 1.0))
			if modelli:
				uvs.append(byz)
		if ix.is_empty():
			for k in v.size():
				idx.append(base + k)
		else:
			for k in ix:
				idx.append(base + k)
	for p: Dictionary in d["deri"]:
		GDeriPisir.deri_hesap(p, verts, norms, cols, uvs, idx)
	d["parca"] = []
	d["deri"] = []
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	if modelli:
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	d["diziler"] = arrays
	# Uzaklığa göre sadeleşen ayrıntı katmanları (LOD): yakında tam model, uzaklaştıkça daha az üçgen
	if verts.is_empty():
		d["lod"] = {}
	elif modelli:
		d["lod"] = GDeriPisir.lod_dizinleri_kisi(arrays)
	else:
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		im.generate_lods(25.0, 60.0, [])
		var lods := {}
		for l in im.get_surface_lod_count(0):
			lods[im.get_surface_lod_size(0, l)] = im.get_surface_lod_indices(0, l)
		d["lod"] = lods


## Hesaplanan yüzeyi ağa koyar (ana iş parçacığı)
static func _doldur(out: ArrayMesh, d: Dictionary) -> void:
	if not (d["diziler"][Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d["diziler"], [], d["lod"])
	if str(d["gad"]) != "":
		out.set_meta("gderi", d["gad"])
		out.set_meta("gderi_iz", GDeriPisir.model_izi(d["gad"]))
	out.set_meta("eller", d["el"])


## Pişen figürün elleri, kök uzayında (G38): [bebeğin sol eli, sağ eli, sol dirseği, sağ dirseği, aletin ucu]. Donmuş işçinin
## yükü ve işi çizilen modelin eline konur; bebeğin eli modelinkinden 15-30 cm ayrı (Slipway iş yerleri)
static func _eller(n: Node3D, g, inv: Transform3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var rg := n.get("rig") as Rig
	if rg == null:
		return out
	var dir := PackedVector3Array()
	for yan in ["l", "r"]:
		var e: Node3D = rg.elbow_l if yan == "l" else rg.elbow_r
		var h: Vector3 = e.to_global(e.get_meta("hand", Vector3(0, -0.26, 0.01)))
		var d := e.global_position
		if g:
			var a: Array = g.avuc(yan)
			if not a.is_empty():
				h = ((a[0] as Vector3) + (a[1] as Vector3)) * 0.5
			for z: Dictionary in g._zincir:
				if z["tur"] == "kol" and z["yan"] == yan:
					d = (g.skel.global_transform * g.skel.get_bone_global_pose(z["kem"][1])).origin
		out.append(inv * h)
		dir.append(inv * d)
	out.append_array(dir)
	var uc := out[1]
	for t in n.find_children("Tool_*", "Node3D", true, false):
		uc = inv * ((t as Node3D).global_transform * Vector3(0, 0, float(t.get_meta("len", 0.4))))
	out.append(uc)
	return out


static func material() -> StandardMaterial3D:
	return CharKit.vc_mat(true)


## G25b: pişmiş kalabalık ağının malzemesi: kadro modelinden pişmişse modelin dokulu malzemesi (ağın "gderi" metası),
## değilse material(). Pişmiş ağı kendi material_override'ıyla çizen her yer bunu kullanır.
static func mat_for(mesh: Mesh) -> Material:
	if mesh and mesh.has_meta("gderi"):
		return GDeriPisir.malzeme(str(mesh.get_meta("gderi")))
	return material()


## ASCI 44: türü yazılmamış sivil eski oyuncak bebekle çiziliyordu (34o'nun Edirne seyircisi: pembe başlıklı, koni şapkalı;
## siege_chaos'un duacıları). Tür başlıktan seçilir; GDERI_SIVIL0=1: eskisi
static func _sivil_tip(spec: Dictionary) -> String:
	var t := str(spec.get("tip", ""))
	if t != "" or OS.has_environment("GDERI_SIVIL0"):
		return t
	if str(spec.get("hat", "")) == "azap" or (str(spec.get("hat", "")) == "bork" and not spec.has("tip")):
		push_warning("Crowd: asker başlıklı sivil (%s); asker ise side \"O\" olmalı" % spec.get("hat"))
	match str(spec.get("hat", "turban")):
		"kamelaukion":
			return "biz_papaz"
		"", "none":
			return "biz_sivil"
		"scarf", "bun":
			return "osm_isci"
		"bork":
			return "osm_esnaf"
	return ["osm_isci", "osm_esnaf", "osm_ulema", "osm_deveci"][absi(hash((spec.get("coat", Color.WHITE) as Color).to_html() + str(spec.get("pose", "")))) % 4]


## Bir öğenin ağı (yakın) ve uzak silueti.
static func _near_mesh(spec: Dictionary) -> ArrayMesh:
	match str(spec.get("side", "O")):
		"B":
			return byzantine(spec.get("coat", BYZ_COATS[0]), str(spec.get("arm", "spear")), str(spec.get("pose", "")))
		"C":
			return civilian(spec.get("coat", Color("8a6a4a")), str(spec.get("hat", "turban")), str(spec.get("pose", "")), _sivil_tip(spec))
		_:
			return ottoman(spec.get("coat", OTT_COATS[0]), str(spec.get("hat", "bork")), str(spec.get("arm", "spear")), str(spec.get("pose", "")), str(spec.get("model", "")))


## Mızraklı asker Assault'un siluetleri; öbürleri (sivil, eli boş asker, oturan, kürekçi) boyu yakın ağdan alınan yalın siluet:
## 150 m'den ötede herkes ayakta, börklü ve mızraklı yeniçeri oluyordu
static func _far_mesh(spec: Dictionary, yakin: ArrayMesh = null) -> ArrayMesh:
	var yan := str(spec.get("side", "O"))
	var kaftan: Color = spec.get("coat", BYZ_COATS[0] if yan == "B" else OTT_COATS[0])
	var boy := yakin.get_aabb().end.y if yakin != null else 1.9
	var mizrak := str(spec.get("arm", "spear")).begins_with("spear")
	if boy >= 1.5 and yan != "C" and mizrak:
		return Assault.defender_mesh(kaftan) if yan == "B" else Assault.soldier_mesh(kaftan)
	var hat := str(spec.get("hat", "turban" if yan == "C" else "bork"))
	var bas := Color("8e949c") if yan == "B" else Color("3a2a1e")
	if yan != "B" and hat in ["bork", "turban"]:
		bas = Color("f3efe4")
	elif hat == "azap":
		bas = Color("a8281f")
	return _yalin_siluet(kaftan, bas, yan != "B" and hat == "bork", 0.0 if boy >= 1.5 else snappedf(boy, 0.1))


static var _siluet := {}

## alcak 0: ayakta; yoksa oturan, çömelen, yatan kişinin tepe yüksekliği (m)
static func _yalin_siluet(kaftan: Color, bas: Color, bork: bool, alcak: float) -> ArrayMesh:
	var k := "%s|%s|%s|%.1f" % [kaftan.to_html(), bas.to_html(), bork, alcak]
	if _siluet.has(k):
		return _siluet[k]
	var ten := Color("e0b08a")
	var p: Array = []
	if alcak > 0.0 and alcak < 0.6:                # uzanmış
		p = [[Scenery._ball(0.2), Scenery._t(Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(1.1, 0.8, 3.6)), kaftan],
			[Scenery._ball(0.13), Scenery._t(Vector3(0, 0.2, 0.82)), ten]]
	elif alcak > 0.0:                              # oturan: önde bükülü bacaklar, alçak gövde
		var g := maxf(alcak - 0.62, 0.25)
		p = [[Scenery._ball(0.34), Scenery._t(Vector3(0, 0.14, 0.1), Vector3.ZERO, Vector3(1.05, 0.4, 0.95)), kaftan.darkened(0.12)],
			[Scenery._cyl(0.23, g, 0.18, 7), Scenery._t(Vector3(0, 0.2 + g * 0.5, 0)), kaftan],
			[Scenery._ball(0.15), Scenery._t(Vector3(0, 0.2 + g + 0.17, 0.01)), ten],
			[Scenery._ball(0.17), Scenery._t(Vector3(0, 0.2 + g + 0.27, 0), Vector3.ZERO, Vector3(1.1, 0.7, 1.1)), bas]]
	else:
		p = [[Scenery._cyl(0.17, 0.5, 0.2, 6), Scenery._t(Vector3(0, 0.25, 0)), kaftan.darkened(0.3)],
			[Scenery._cyl(0.27, 0.5, 0.21, 7), Scenery._t(Vector3(0, 0.72, 0)), kaftan.darkened(0.08)],
			[Scenery._cyl(0.2, 0.55, 0.19, 7), Scenery._t(Vector3(0, 1.18, 0)), kaftan],
			[Scenery._cyl(0.06, 0.5, 0.05, 4), Scenery._t(Vector3(-0.25, 1.12, 0.04), Vector3(0.2, 0, 0.12)), kaftan],
			[Scenery._cyl(0.06, 0.5, 0.05, 4), Scenery._t(Vector3(0.25, 1.12, 0.08), Vector3(-0.5, 0, -0.12)), kaftan],
			[Scenery._ball(0.15), Scenery._t(Vector3(0, 1.6, 0)), ten]]
		if bork:
			p.append([Scenery._cyl(0.14, 0.42, 0.09, 6), Scenery._t(Vector3(0, 1.88, -0.04), Vector3(-0.2, 0, 0)), bas])
		else:
			p.append([Scenery._ball(0.175), Scenery._t(Vector3(0, 1.7, 0), Vector3.ZERO, Vector3(1.05, 0.7, 1.05)), bas])
	_siluet[k] = Scenery.merged(p)
	return _siluet[k]


## Katı kutusu olmayan donmuş kişilerin yumuşak engeli: oyuncu içlerinden geçmez (Player._separate_from_persons).
## Yalnız oyuncunun yanına gidebildiği kalabalıkta. items: place'e verilen liste
const Engel := preload("res://scripts/npc/kalabalik_engel.gd")
const KalabalikCanli := preload("res://scripts/npc/kalabalik_canli.gd")
const KalabalikDuzen := preload("res://scripts/npc/kalabalik_duzen.gd")
const UzakObek := preload("res://scripts/world/uzak_obek.gd")

static func yumusak(parent: Node3D, items: Array) -> void:
	if items.is_empty():
		return
	var e := parent.get_node_or_null("KalabalikEngel")
	if e == null:
		e = Engel.new()
		e.name = "KalabalikEngel"
		parent.add_child(e)
	var l := PackedVector3Array()
	for it: Array in items:
		l.append((it[0] as Transform3D).origin)
	e.ekle(l)


## items: [[Transform3D, spec], ...]. Hücre ve ağ türüne göre gruplar; her grup için yakın (gerçek model) ve uzak
## (siluet) MultiMesh kurar. far := false ise uzak katman kurulmaz (hep gerçek model). Kurulan düğümleri döndürür.
## solid = false iken oyuncunun yanına gidebildiği kalabalık için place'ten sonra yumusak(parent, items) çağrılır.
## havuz: verilirse siluetler kurulmaz, bu sözlükte toplanır; aynı parent'a yapılan bütün çağrılardan sonra uzak_kur çağrılır
## (üst üste binen iki ordugâh katmanı tek siluet kümesi olur).
## duzen: "" (serbest: kimi yanındakiyle konuşur, kimi ufka bakar) ya da "saf" (tören, nöbet, hücum düzeni); bkz. kalabalik_duzen.gd
static func place(parent: Node3D, items: Array, far := true, solid := false, havuz = null, duzen := "") -> Array:
	var groups := {}
	var uzak: Dictionary = havuz if havuz is Dictionary else {}
	for it: Array in KalabalikDuzen.dagit(items, duzen):
		var xf: Transform3D = it[0]
		var spec: Dictionary = it[1]
		var cell := Vector2i(floori(xf.origin.x / CELL), floori(xf.origin.z / CELL))
		var key := "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [cell, spec.get("side", "O"), (spec.get("coat", Color.WHITE) as Color).to_html(),
			spec.get("hat", ""), spec.get("arm", ""), spec.get("pose", ""), far, spec.get("tip", ""), spec.get("model", "")]
		if not groups.has(key):
			groups[key] = [spec, [], []]
		(groups[key][1] as Array).append(xf)
		(groups[key][2] as Array).append([it[2], it[3]])
	onden_pisir(groups.values().map(func(gr: Array) -> Dictionary: return gr[0]))
	var out: Array = []
	for key in groups:
		var spec: Dictionary = groups[key][0]
		var xs: Array = groups[key][1]
		var nm := _near_mesh(spec)
		var near := Scenery.scatter(parent, nm, xs, [], mat_for(nm))
		near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		near.set_meta("crowd_duzen", duzen)
		near.set_meta("crowd_is", groups[key][2])      # kopya başına [iş, çift no] (kalabalik_duzen.gd)
		near.set_meta("crowd_spec", spec)      # WallCrowd: tüfek sahnesinde figür gerçek askere dönüşebilir
		out.append(near)
		if solid:
			# Oyuncunun yürüdüğü yerdeki donmuş kopyalar katı (içlerinden geçilmesin): gövde boyu dar kutu
			# (mızrak, kılıç kutuya girmez; oturanın kutusu alçak)
			var h := minf(nm.get_aabb().size.y, 1.75)
			Scenery.solidify(near, AABB(Vector3(-0.25, 0.0, -0.22), Vector3(0.5, h, 0.44)), xs, 1.0)
		if far:
			_uzak_ekle(uzak, near, spec, xs)
	if far and not (havuz is Dictionary):
		out.append_array(uzak_kur(parent, uzak))
	KalabalikCanli.ekle(out)      # kameraya yakın, boşta duran kopyalar canlı figüre döner (küme "crowd_donuk" işaretliyse donuk kalır)
	return out


## HIZ (43o denetimi): siluet az sayıda biçime (_far_mesh) bakar, ama başlık, silah ve duruş başına ayrı küme
## kuruluyordu: aynı görünen siluetler 2-3 kat çizimdi. Siluet hücre|taraf|kaftan başına tek küme; yakın kümeler onun
## görünürlük çocuğu (visibility_parent): siluet yakın diye gizliyken (kutu ortasına NEAR) çizilirler, geçişte kimse iki kez ya da
## hiç çizilmez. Yakın kümenin kendi kutusu kadraj ayıklamasında kullanılmaya devam eder.
static var _uzak_mal: StandardMaterial3D

## havuz: hücre|taraf|kaftan → [siluet ağı, [dönüşümler], [[yakın küme, ilk sırası]…]]
static func _uzak_ekle(havuz: Dictionary, near: MultiMeshInstance3D, spec: Dictionary, xs: Array) -> void:
	var o: Vector3 = (xs[0] as Transform3D).origin
	var fm := _far_mesh(spec, near.multimesh.mesh as ArrayMesh)
	var k := "%d|%d|%d" % [floori(o.x / CELL), floori(o.z / CELL), fm.get_instance_id()]
	if not havuz.has(k):
		havuz[k] = [fm, [], []]
	(havuz[k][2] as Array).append([near, (havuz[k][1] as Array).size()])
	(havuz[k][1] as Array).append_array(xs)


## Toplanan siluetleri kurar (yakın kümelerle aynı parent). Yakın kümenin metaları: "crowd_twin" siluet düğümü, "crowd_twin_i"
## o kümenin ilk kişisinin siluetteki sırası.
static func uzak_kur(parent: Node3D, havuz: Dictionary) -> Array:
	if _uzak_mal == null:
		_uzak_mal = Scenery._vc_mat()
	var out: Array = []
	for k in havuz:
		var e: Array = havuz[k]
		var f := Scenery.scatter(parent, e[0], e[1], [], _uzak_mal)
		f.visibility_range_begin = NEAR
		f.visibility_range_begin_margin = 10.0
		# Kutu sabit: WallCrowd / RearLife bir kişiyi yerin altına saklayınca geçiş uzaklığı bütün küme için kaymasın
		var ab := f.multimesh.get_aabb()
		if ab.has_volume():
			f.custom_aabb = ab.grow(1.2)
		for y: Array in e[2]:
			var n := y[0] as MultiMeshInstance3D
			n.set_meta("crowd_twin", f)
			n.set_meta("crowd_twin_i", y[1])
			n.visibility_parent = n.get_path_to(f)
		UzakObek.yaz_uzak(f)      # uzaktaki hücreler birkaç büyük çizimde toplanır (görüntü aynı)
		out.append(f)
	havuz.clear()
	return out


## Yakın küme kam'dan bakınca çizilebilir mi (silueti olmayan küme her uzaklıkta çizilir)
static func yakin_cizilir(n: MultiMeshInstance3D, kam: Vector3) -> bool:
	var f = n.get_meta("crowd_twin") if n.has_meta("crowd_twin") else null
	if not (f is MultiMeshInstance3D) or not is_instance_valid(f) or not (f as Node3D).is_inside_tree() \
			or not (f as GeometryInstance3D).custom_aabb.has_volume():
		return true
	return kam.distance_to((f as Node3D).global_transform * (f as GeometryInstance3D).custom_aabb.get_center()) < NEAR + 15.0


## Yardımcı: Osmanlı / Bizans spec'i (renk sırası ve silah dönüşümlü).
static func ott(i: int, arm := "spear", coat := Color(0, 0, 0, 0)) -> Dictionary:
	return {"side": "O", "coat": coat if coat.a > 0.0 else OTT_COATS[i % OTT_COATS.size()], "hat": "bork" if i % 3 != 2 else "turban", "arm": arm}


static func byz(i: int, arm := "spear", coat := Color(0, 0, 0, 0)) -> Dictionary:
	return {"side": "B", "coat": coat if coat.a > 0.0 else BYZ_COATS[i % BYZ_COATS.size()], "arm": arm}


# ---------------------------------------------------------------- kalabalık kıpırtısı (yayma P0)

## Donuk duran sıraya / kalabalığa canlılık. people: canlı Person/Soldier'lar ve/veya Crowd.place'in döndürdüğü
## düğümler (MultiMeshInstance3D; uzak siluet katmanı atlanır).
##  · Canlı kişi: 5-14 sn'de bir kısa jest (opts "emotes"; varsayılan nod, cross_self, whisper, shrug, arms_cross);
##    konuşurken, kilitliyken (emote/grip), yürürken, iş başındayken (activity) ya da "no_vary" işaretliyse atlanır.
##    Rig saati zaten kişiden kişiye rastgele başlar (nefes, kıpırdanma fazları ayrı).
##  · Donuk çoklu ağ: 2-4 sn'de bir birkaç örnek (opts "max_mm", 6) ±turn rad döner (ağırlık değiştirir, yana bakar),
##    1,5-4 sn sonra yerine döner. Ucuz: yalnız o örneklerin dönüşümü yazılır.
## opts: "emotes" (Array), "every" (Vector2: canlı jest aralığı sn), "turn" (0,25 rad), "max_mm".
## Örnek: Crowd.idle_vary(kuyruktakiler); Crowd.idle_vary(Crowd.place(self, sira), {"turn": 0.3})
static func idle_vary(people: Array, opts := {}) -> void:
	for w in people:
		if w is MultiMeshInstance3D:
			var mmi := w as MultiMeshInstance3D
			if mmi.visibility_range_begin > 0.0 or mmi.multimesh == null or mmi.multimesh.instance_count == 0:
				continue
			var base: Array = []
			for i in mmi.multimesh.instance_count:
				base.append(mmi.multimesh.get_instance_transform(i))
			mmi.set_meta("vary_base", base)
			_vary_mm_next(mmi, opts)
		elif w is Node3D and Handover.rig_of(w) != null:
			_vary_next(w, opts, true)


## s saniye sonra f, n'ye bağlı: n silinirse hiç çalışmaz. Ağacın zamanlayıcısı (get_tree().create_timer) sahne boşalınca da
## yaşıyordu; kamptan garaja geçilen bölümlerde (4, 13, 16) her kalabalık için "Lambda capture ... was freed" yazılıyordu.
static func sonra(n: Node, s: float, f: Callable) -> void:
	if n == null or not n.is_inside_tree():
		return
	var tw := n.create_tween()
	tw.tween_interval(maxf(s, 0.001))
	tw.tween_callback(f)


const HRISTIYAN := ["biz", "bizans", "latin", "ceneviz", "galata", "roma", "macar"]

static func _hristiyan(w: Node3D) -> bool:
	var g = w.get_node_or_null("GDeri")
	return str(g.ad if g != null and g.get("ad") != null else w.get_meta("gderi_model", "")).get_slice("_", 0) in HRISTIYAN


static func _vary_next(w: Node3D, opts: Dictionary, first := false) -> void:
	if not is_instance_valid(w) or not w.is_inside_tree():
		return
	var ev: Vector2 = opts.get("every", Vector2(5.0, 14.0))
	var wait := randf_range(ev.x, ev.y) * (randf_range(0.2, 1.0) if first else 1.0)
	sonra(w, wait, func():
		if not is_instance_valid(w) or not w.is_inside_tree():
			return
		var rg := Handover.rig_of(w)
		var talking: bool = w.get("talking") == true
		if rg and rg.lock == 0 and rg.speed < 0.2 and rg.activity == "" and not talking and not w.has_meta("no_vary") \
				and w.is_visible_in_tree():
			# Haç çıkarma yalnız Hristiyan figüranda: varsayılan listede Osmanlı eri ve aşçısı da haç çıkarabiliyordu (31o, 32o, 34o, ordugâh)
			var em: Array = opts.get("emotes", ["nod", "cross_self" if _hristiyan(w) else "nod",
					"whisper", "shrug", "arms_cross", "nod"])
			rg.emote(em[randi() % em.size()])
		_vary_next(w, opts))


## Donuk kopya kökünden döner: 0,25 rad'da ayakları yerde 3-4 cm kayıyordu; 0,1 rad'da fark edilmez. CROWDCANLI0=1: eskisi
static var CANLI := not OS.has_environment("CROWDCANLI0")
const MM_DONUS := 0.1

static func _vary_mm_next(mmi: MultiMeshInstance3D, opts: Dictionary) -> void:
	if not is_instance_valid(mmi) or not mmi.is_inside_tree():
		return
	sonra(mmi, randf_range(2.0, 4.0), func():
		if not is_instance_valid(mmi) or not mmi.is_inside_tree():
			return
		# HIZ (43o denetimi): gizli ya da yalnız silueti çizilen kümede dönüş yazılmaz, sıradaki yoklama kurulur
		var cam := mmi.get_viewport().get_camera_3d()
		if not mmi.is_visible_in_tree() or (cam and not yakin_cizilir(mmi, cam.global_position)):
			_vary_mm_next(mmi, opts)
			return
		var base: Array = mmi.get_meta("vary_base", [])
		var busy: Dictionary = mmi.get_meta("vary_busy", {})
		var n := mini(int(opts.get("max_mm", 6)), maxi(1, base.size() / 4))
		var turn: float = opts.get("turn", 0.25)
		if CANLI:
			turn = minf(turn, MM_DONUS)
		for k in n:
			var i := randi() % base.size()
			if busy.has(i):
				continue
			busy[i] = true
			var b0: Transform3D = base[i]
			var a := randf_range(-turn, turn)
			var tw := mmi.create_tween()
			var put := func(v: float) -> void:
				if is_instance_valid(mmi) and i < mmi.multimesh.instance_count:
					mmi.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, v) * b0.basis, b0.origin))
			tw.tween_method(put, 0.0, a, 0.8).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(randf_range(1.5, 4.0))
			tw.tween_method(put, a, 0.0, 0.9).set_trans(Tween.TRANS_SINE)
			tw.tween_callback(func(): busy.erase(i))
		mmi.set_meta("vary_busy", busy)
		_vary_mm_next(mmi, opts))


## Olay anı (bağırış, patlama, içeri giren Sultan): herkes 0..max_delay sn gecikmeyle target'a döner (look_target);
## seconds > 0 ise o kadar sonra eski bakışına döner. İş yapanlar (alet işi, grip_hold) gövdelerini çevirmez (Stage.gaze_dir),
## uyuyan/yatan dönmez. Örnek: Crowd.look_at_event(kalabalik, fatih, 4.0)
static func look_at_event(people: Array, target: Node3D, seconds := 0.0, max_delay := 1.5) -> void:
	for w in people:
		if not (w is Node3D) or not is_instance_valid(w) or not (w as Node3D).is_inside_tree() or not ("look_target" in w):
			continue
		var act = w.get("activity")
		if act is String and act in ["sleep", "lie", "doze", "swim"]:
			continue      # uyuyan, yatan, yüzen olaya dönmez
		var old = w.get("look_target")
		sonra(w, randf_range(0.0, max_delay), func():
			if is_instance_valid(w) and is_instance_valid(target):
				w.set("look_target", target)
				if seconds > 0.0:
					sonra(w, seconds, func():
						if is_instance_valid(w) and w.get("look_target") == target:
							w.set("look_target", old if is_instance_valid(old) else null)))
