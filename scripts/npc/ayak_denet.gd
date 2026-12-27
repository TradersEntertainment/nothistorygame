extends RefCounted
## AYAKAUDIT (otomatik testte; VISAUDIT/POSEAUDIT kalıbı): kameranın gördüğü 40 m içindeki her ayaktaki insanın
## (persons, soldiers) her ayağının tabanı ile altındaki GÖRÜNEN zemin (Unclip.floor_y) arasındaki fark. Yalnız o an
## yere basması gereken ayak ölçülür: dururken ikisi (FK duruşunun kaldırmadığı), yürürken basma evresinin ortasındaki.
## Taban üç noktada ölçülür (topuk, orta, burun): herhangi bir noktası zemine 6 cm'den yakınsa ayak basıyordur (kenarda
## topuk ya da burun basamakta), herhangi bir noktası 6 cm'den derin zeminin içindeyse gömüktür.
## Taban görünen ama çarpışmasız bir ağın üstündeyse (Unclip.on_mesh) fark 0 (VISAUDIT float gibi).
## Kapsam dışı (Ayak.kapsam_disi: oturan, yatan, tırmanan, binen, taşınan, duruş takımı…) ölçülmez.
## Havada > 6 cm ya da gömük > 6 cm iki ardışık ölçümde (yarım saniye arayla) sürüyorsa bir kez yazar:
##   "AYAKAUDIT yakin|uzak scene=… who=Sınıf/ad(üst) ayak=L|R fark=+0.12 d=… at=… durum=dur|yuru|anim act=…"
## (fark artı: havada, eksi: gömük; yakin: kameraya ≤ 25 m). Testi düşürmez; sayım ÖNCE|SONRA raporu için.

const Ayak := preload("res://scripts/npc/ayak.gd")
const ESIK := 0.06
const YAKIN := 25.0
const MENZIL := 40.0
const TABAN_P := Vector3(0, -0.0765, 0.05)
const TABAN_NOKTA := [Vector3(0, -0.0765, -0.05), Vector3(0, -0.0765, 0.05), Vector3(0, -0.0765, 0.15)]

static var _t_ms := 0
static var _rr := 0
static var _bad := {}
static var _seen := {}
static var _scene := ""


static func tick(ctx: Node3D) -> void:
	if not GameState.autotest:
		return
	var now := Time.get_ticks_msec()
	if now - _t_ms < 500:
		return
	_t_ms = now
	var tree := ctx.get_tree()
	var sc := tree.current_scene if tree else null
	if sc == null:
		return
	if sc.scene_file_path != _scene:
		_scene = sc.scene_file_path
		_seen.clear()
		_bad.clear()
	var cam := Ayak.kamera(ctx)
	if cam == null:
		return
	var cp := cam.global_position
	var list: Array = tree.get_nodes_in_group("persons") + tree.get_nodes_in_group("soldiers")
	var n := list.size()
	if n == 0:
		return
	var lim := mini(n, 40)
	for i in lim:
		var who: Node3D = list[(_rr + i) % n] as Node3D if is_instance_valid(list[(_rr + i) % n]) else null
		if who == null or not is_instance_valid(who):
			continue
		_olc(who, cp, cam, sc)
	_rr = (_rr + lim) % n


static func _olc(who: Node3D, cp: Vector3, cam: Camera3D, sc: Node) -> void:
	var rg = who.get("rig")
	if not (rg is Rig):
		return
	var r := rg as Rig
	var d := cp.distance_to(who.global_position)
	if d > MENZIL:
		return
	if d > 6.0 and not cam.is_position_in_frustum(who.global_position + Vector3(0, 0.3, 0)):
		return
	if Ayak.kapsam_disi(r) != "":
		return
	if r.leg_l == null or r.knee_l == null or r.knee_r == null:
		return
	var inv := who.global_transform.affine_inverse()
	var durum := "yuru" if r.yuruyor else ("anim" if r.lock > 0 else "dur")
	for s in 2:
		var key := who.get_instance_id() * 2 + s
		if _seen.has(key):
			continue
		var kn: Node3D = r.knee_l if s == 0 else r.knee_r
		var an := kn.get_node_or_null("Ankle") as Node3D
		if an == null:
			continue
		var exp := false
		if r.ayak and r.ayak.mod > 0:
			exp = r.ayak.basiyor[s]
		elif r.yuruyor:
			var u := fposmod((r._walk_phase + PI * 0.5) / TAU + 0.5 * s, 1.0)
			exp = u > 0.08 and u < 0.42
		else:
			exp = (inv * (an.global_transform * Vector3(0, -0.0765, 0))).y < 0.05
		if not exp:
			_bad.erase(key)
			continue
		# Taban üç noktada (topuk, orta, burun): ayak, tabanının herhangi bir noktası zemine 6 cm'den yakınsa basıyordur
		# (kenarda topuk ya da burun basamakta); herhangi bir noktası zeminin 6 cm'den çok içindeyse gömüktür
		var at := an.global_transform
		var sole := at * TABAN_P
		var fy := NAN
		var hava := INF
		var gomuk := -INF
		for tp: Vector3 in TABAN_NOKTA:
			var pt := at * tp
			var gy := Unclip.floor_y(who, pt, 0.5, 1.0, true)
			if is_nan(gy):
				continue
			if tp == TABAN_P:
				fy = gy
			hava = minf(hava, pt.y - gy)
			gomuk = maxf(gomuk, gy - pt.y)
		if hava == INF:
			_bad.erase(key)
			continue
		if is_nan(fy):
			fy = sole.y - hava
		var gap := 0.0
		if hava > ESIK:
			gap = hava
		elif gomuk > ESIK:
			gap = -gomuk
		# Görünen ama çarpışmasız bir ağın (döşeme, tabla) üstündeki taban havada değildir (VISAUDIT float'ın ölçüsü)
		if gap > ESIK and Unclip.on_mesh(who, sole):
			gap = 0.0
		if absf(gap) <= ESIK:
			_bad.erase(key)
			continue
		var c: int = _bad.get(key, 0) + 1
		_bad[key] = c
		if c < 2:
			continue
		_seen[key] = true
		var par := who.get_parent()
		var ik := "yok"
		if r.ayak:
			ik = "w%.1f/m%d/pel%+.2f/g%s/gy%+.2f/zemin%+.2f" % [r.ayak.w, r.ayak.mod, r.ayak.pel, "1" if r.ayak._g_ok[s] else "0",
				r.ayak._g_y[s] - who.position.y, fy - who.global_position.y]
		print("AYAKAUDIT %s scene=%s who=%s/%s(%s) ayak=%s fark=%+.2f d=%.1f at=%s durum=%s act=%s ik=%s" % ["yakin" if d <= YAKIN else "uzak",
			sc.scene_file_path.get_file(), (who.get_script() as Script).get_global_name() if who.get_script() else who.get_class(),
			who.name, par.name if par else "", "L" if s == 0 else "R", gap, d, sole.snapped(Vector3.ONE * 0.1), durum, r.activity, ik])


## ---------------------------------------------------------------------------------------------------------------------
## G34 AYAKKAYMA (otomatik testte ya da AYAKKAYMA=1): GDeri modeli giyili, kameraya ≤ 25 m ve görüşteki her kişide HER
## KAREDE (GDeri._son'un sonunda: modelin bu karede çizilecek pozu) iki ayak, GERÇEK zemine göre (Unclip.floor_y ışını):
##   temas: taban (bilek − _ayak_taban) zeminin ≤ 2,5 cm × ölçek üstünde;
##   ayak_kayma: temastaki ayağın dünyada yatay yer değiştirmesi > 4 cm/sn, aralıksız > 0,15 sn;
##   ayak_havada / ayak_gomuk: en alçak taban zeminin > 4 cm üstünde / > 3 cm altında, aralıksız > 0,15 sn (koşu hariç).
## Durum: tasi (elde/kucakta eşya) > konus (konuşuyor/sohbet) > don (yerinde dönüş > 0,6 rad/sn) > yuru (> 0,08 m/sn)
## > dur. Bacağı gerçekten kullanan işler (oturma, çömelme, binme, duruş takımı, kilitli iskelet, iş) "is" olarak ayrı.
## Kayma ölçüsü: ayak bir önceki ölçümde de bu ölçümde de temastayken yatay yer değiştirmesi (iniş karesi sayılmaz).
## Satır (kişi × tür × durum başına bir kez; sahne değişince sıfırlanır):
##   "VISAUDIT_ADAY ayak_kayma <sahne> <kisi> <hiz> <durum> ayak=L|R deger=… katman=… anim=… is=…"
## KESIN true olunca "_ADAY" eki düşer (tests/run_tests.sh "^VISAUDIT " satırında testi düşürür). G34b: "is" durumu
## (bacağı gerçekten kullanan işler: hedef dışı), "ayak_kok_*" (sahnenin yerleştirmesi) ve "*_tekkare" (tek ölçüm aralığı)
## satırları KESIN'de de _ADAY kalır; raporda ayrı sayılır.
const KAYMA_KESIN := false
## G34d: AYAKKAYMA_BILEK=1: eski (bilek) ölçü
static var KY_BILEK := OS.get_environment("AYAKKAYMA_BILEK") == "1"
const KY_MENZIL := 25.0
const KY_TEMAS := 0.025
const KY_HIZ := 0.04
const KY_SURE := 0.15
const KY_HAVA := 0.04
const KY_GOMUK := 0.03
static var _ky := {}
static var _ky_seen := {}
static var _ky_scene := ""
static var _ky_acik := -1
static var _ky_say := [0, 0]
static var _ky_say_t := 0


static func kayma_acik() -> bool:
	if _ky_acik < 0:
		_ky_acik = 1 if (GameState.autotest or OS.get_environment("AYAKKAYMA") == "1") and OS.get_environment("AYAKKAYMA") != "0" else 0
	return _ky_acik == 1


static func _ky_durum(g: Node, kisi: Node3D, hiz: float, don: float) -> String:
	var r: Rig = g.rig
	if Ayak.kapsam_disi(r) != "" or r.activity in Rig.SEATED or r.activity in g.COKUS_IS or not r._durus.is_empty():
		return "is"
	if r.lock > 0 or r.activity not in ["", "carry"]:
		return "is"
	if kisi is Soldier and (kisi as Soldier).pose != "stand":
		return "is"
	if absf(r.body.rotation.x) > 0.4 or absf(r.body.rotation.z) > 0.3:
		return "is"
	# G34b: GDeri bacakları bebekten alıyorsa (_wa 0: GDeri._bacak_anim_mi'nin saydığı tırmanma, yığılma, tutunma, ata
	# binme, eğik gövde, bebeğin dik olmayan bacak FK'si = sahne betiğinin oynattığı bacak) bacak sahnenindir: iş
	if g.katman() == 2 and float(g._wa) <= 0.0:
		return "is"
	if r._holding[0] or r._holding[1] or r.tuck_l or kisi.get("_carried") != null or r.activity == "carry" \
			or kisi.has_meta("shoulder_load"):
		return "tasi"
	if kisi.get("talking") == true or kisi.get("chatting") == true:
		return "konus"
	if absf(don) > 0.6 and hiz < 0.35:
		return "don"
	if hiz > 0.08:
		return "yuru"
	return "dur"


static func gderi(g: Node, dt: float) -> void:
	if dt <= 0.0:
		return
	# Takılma karesi (bölüm yüklenirken tek kare 0,3–0,4 sn; > 0,25 sn) görüntüde süreklilik değildir: ölçüm o kareden
	# yeniden başlar (kayma/havada süresi birikmez). Eşik yüksek tutuldu: yüklü makinede (paralel koşu) olağan kare 0,1–0,2 sn
	# sürebilir, o kareler ölçülür. Kapsam sayacı (AYAKKAYMA_KAPSAM) 20 sn'de bir: ölçülen ve takılma diye atlanan kare
	var takilma := dt > 0.25
	_ky_say[1 if takilma else 0] += 1
	var simdi := Time.get_ticks_msec()
	if simdi - _ky_say_t > 20000:
		_ky_say_t = simdi
		print("AYAKKAYMA_KAPSAM olculen=%d takilma=%d" % [_ky_say[0], _ky_say[1]])
	var kisi: Node3D = g.kisi
	if kisi == null or not is_instance_valid(kisi) or not kisi.is_inside_tree() or g.model == null:
		return
	var tree := kisi.get_tree()
	var sc := tree.current_scene if tree else null
	if sc == null:
		return
	if sc.scene_file_path != _ky_scene:
		_ky_scene = sc.scene_file_path
		_ky_seen.clear()
		_ky.clear()
	var id := g.get_instance_id()
	var st: Dictionary = _ky.get(id, {})
	if st.is_empty():
		st = {"p": [Vector3.INF, Vector3.INF], "c": [false, false], "kt": [0.0, 0.0], "kd": [0.0, 0.0], "ht": 0.0, "gt": 0.0, "kn": [0, 0], "hn": 0, "gn": 0,
			"kp": Vector3.INF, "yaw": INF, "v": 0.0, "w": 0.0, "en": [0.0, 0.0]}
		_ky[id] = st
	var cam := kisi.get_viewport().get_camera_3d() if kisi.is_inside_tree() else null
	var kp := kisi.global_position
	# G34b: kayma ve hız TAŞIYICININ (ebeveyn: gemi, kayık, sal) uzayında ölçülür. Seyreden geminin güvertesinde duran
	# askerin ayağı güverteye basıyor; dünyada ölçünce geminin hızı kayma sayılıyordu (29o, 33o: aynı 0,30/0,66 m/sn
	# değeri bütün güvertede). Görünürlük ve zemin ışını dünyada kalır.
	var par3 := kisi.get_parent() as Node3D
	var pinv := par3.global_transform.affine_inverse() if par3 != null else Transform3D.IDENTITY
	var kp_w := kp
	kp = kisi.position if par3 != null else kp
	# Işınlanma (kök bir karede 0,5 m'den çok sıçradı: sahne kesmesi, yerleştirme) kayma değildir: ölçüm yeniden başlar.
	# Takılmadan sonraki 0,2 sn de (animasyon takılma karesinin süresini bir karede ilerletti) süreklilik sayılmaz
	if takilma:
		st["tk"] = 0.2
	st["tk"] = maxf(0.0, float(st.get("tk", 0.0)) - (0.0 if takilma else dt))
	# G34b: kişi başka bir ebeveyne taşındıysa (ölçüler ebeveyn uzayında) ölçüm yeniden başlar
	var par_id := par3.get_instance_id() if par3 != null else 0
	var tasindi: bool = int(st.get("par", par_id)) != par_id
	st["par"] = par_id
	if takilma or tasindi or float(st["tk"]) > 0.0 or (st["kp"] != Vector3.INF and (st["kp"] as Vector3).distance_to(kp) > 0.5):
		st["p"] = [Vector3.INF, Vector3.INF]
		st["pp"] = [[], []]
		st["kt"] = [0.0, 0.0]
		st["ht"] = 0.0
		st["gt"] = 0.0
		st["kn"] = [0, 0]
		st["hn"] = 0
		st["gn"] = 0
		st["kp"] = kp
		st["yaw"] = INF
		return
	# Hız ve dönüş (kişinin kökü): kısa yumuşatma (0,1 sn)
	var k := clampf(dt / 0.1, 0.0, 1.0)
	if st["kp"] != Vector3.INF:
		var v := Vector2(kp.x - st["kp"].x, kp.z - st["kp"].z).length() / dt
		if v < 20.0:
			st["v"] = lerpf(st["v"], v, k)
	st["kp"] = kp
	var fw: Vector3 = pinv.basis * ((g.skel as Skeleton3D).global_basis.z if g.skel else kisi.global_basis.z)
	var yaw := atan2(fw.x, fw.z)
	if st["yaw"] != INF:
		st["w"] = lerpf(st["w"], wrapf(yaw - float(st["yaw"]), -PI, PI) / dt, k)
	st["yaw"] = yaw
	# G34b: GDeri'nin kendi görünürlük ölçüsü (yarım saniyede bir) kişiyi görünmez sayıyorsa (seyrek 0) model o karelerde
	# sürülmüyor (görünür olduğu andan GDeri'nin ölçüsüne dek eski poz): ölçülmez
	var gorunur: bool = cam != null and int(g._seyrek) > 0 and kisi.is_visible_in_tree() and g.model.is_visible_in_tree() \
		and cam.global_position.distance_to(kp_w) <= KY_MENZIL and cam.is_position_in_frustum(kp_w + Vector3(0, 0.5, 0))
	if not gorunur:
		st["p"] = [Vector3.INF, Vector3.INF]
		st["pp"] = [[], []]
		st["kt"] = [0.0, 0.0]
		st["ht"] = 0.0
		st["gt"] = 0.0
		st["kn"] = [0, 0]
		st["hn"] = 0
		st["gn"] = 0
		return
	var hiz: float = st["v"]
	var durum := _ky_durum(g, kisi, hiz, st["w"])
	var skel: Skeleton3D = g.skel
	var gx := skel.global_transform
	var sc_d: float = g._dunya_olcek()
	var olc := sc_d / maxf(float(g.olcek), 0.001)
	var en_alt := INF
	var adlar := ["L", "R"]
	# Zemin: çarpışma ışını (Unclip.floor_y: görünen/basılabilir çarpışma). İki ayak da o zemine değmiyorsa (havada ya da
	# zemin yok) görünen AĞIN yüzeyi de aranır (G34b: çarpışmasız tahta köprü, döşeme ağı; Unclip.mesh_floor_y)
	var tabanlar: Array = [Vector3.INF, Vector3.INF]
	var zler: Array = [NAN, NAN]
	var degen := false
	# G34d: taban modelin AĞINDAN (GAyak.taban_dunya: topuktan buruna noktalar, çizilecek pozdan). Bilek yerine tabanın en alçak
	# noktası: GAyak'ın dayanaklı kilidinde ayak parmak kökü üstünde yuvarlanırken bilek yükselip ilerliyor (taban yerinde)
	var tns: Array = [[], []]
	var ga = g.get("_ga")
	for s in 2:
		var p0: Vector3 = g.ayak_konumu("l" if s == 0 else "r")
		if p0 == Vector3.INF:
			continue
		var tb0 := p0 - Vector3(0, g.ayak_taban_yan("l" if s == 0 else "r"), 0)
		if ga != null and float(g._wa) > 0.0 and not KY_BILEK:
			var tn: Array = ga.taban_dunya(s)
			if tn.size() >= 3:
				tns[s] = tn
				var en_p: Vector3 = tn[0]
				for q: Vector3 in tn:
					if q.y < en_p.y:
						en_p = q
				var orta: Vector3 = ((tn[0] as Vector3) + (tn[tn.size() - 1] as Vector3)) * 0.5
				tb0 = Vector3(orta.x, en_p.y, orta.z)
		tabanlar[s] = tb0
		zler[s] = Unclip.floor_y(kisi, tb0, 0.6, 1.2, true)
		if not is_nan(zler[s]) and tb0.y - float(zler[s]) <= KY_TEMAS * olc:
			degen = true
	if not degen and durum != "is" and str(g._anim) != "run" and hiz <= 1.55 * olc:
		for s in 2:
			if tabanlar[s] == Vector3.INF:
				continue
			# Yalnız çarpışma zemininin havada eşiğinden yukarıdaki (ya da zemini olmayan) ayak: görünen ağ çoğu yerde
			# çarpışmanın 1–2 cm üstünde; yerden YUKSEL kadar kalkmış (kıpırdayan) ayak ağa "değiyor" sayılmasın
			if not is_nan(zler[s]) and (tabanlar[s] as Vector3).y - float(zler[s]) <= KY_HAVA * olc:
				continue
			# Yalnız tabanın altında (en çok temas payı kadar üstünde) ağ yüzeyi: havadaki ayağa destek arar; ağın
			# ayağın üstünde kalan yüzeyi (yakındaki sandık, sancak, kalkan) gömük sayılmaz
			# (çarpışma hiç yoksa görünen ağ zeminin kendisidir: tabanın 25 cm üstüne dek; hendek dibi çamuru)
			var zm := Unclip.mesh_floor_y(kisi, tabanlar[s], (0.25 if is_nan(zler[s]) else KY_TEMAS) * olc, 1.2)
			if not is_nan(zm) and (is_nan(zler[s]) or zm > float(zler[s])):
				zler[s] = zm
	for s in 2:
		if tabanlar[s] == Vector3.INF:
			continue
		var taban: Vector3 = tabanlar[s]
		var zy: float = zler[s]
		if is_nan(zy):
			st["p"][s] = Vector3.INF
			continue
		var acik := taban.y - zy
		en_alt = minf(en_alt, acik)
		var temas := acik <= KY_TEMAS * olc
		var onceki: Vector3 = st["p"][s]
		var onceki_temas: bool = st["c"][s]
		taban = pinv * taban      # taşıyıcı uzayı (yalnız kayma ölçüsü; zemin farkı yukarıda dünyada)
		st["p"][s] = taban
		st["c"][s] = temas
		var tn2: Array = tns[s]
		if tn2.size() >= 3:
			# G34d: kayma = zemine değen (iki ölçümde de) taban noktalarının yatay hızının EN KÜÇÜĞÜ (yuvarlanan ya da dayanağı
			# çevresinde dönen ayakta yerdeki nokta yerinde: kayma değil; tabanın bütünü kayıyorsa hepsi gider)
			var pp: Array = (st.get("pp", [[], []]) as Array)[s]
			var yeni: Array = []
			var hv_en := INF
			for i in tn2.size():
				var q: Vector3 = tn2[i]
				var d: bool = q.y - zy <= KY_TEMAS * olc
				var ql := pinv * q
				yeni.append([ql, d])
				if d and pp.size() == tn2.size() and bool((pp[i] as Array)[1]):
					var o2: Vector3 = (pp[i] as Array)[0]
					hv_en = minf(hv_en, Vector2(ql.x - o2.x, ql.z - o2.z).length() / dt)
			var ppa: Array = st.get("pp", [[], []])
			ppa[s] = yeni
			st["pp"] = ppa
			if not temas or hv_en == INF:
				st["kt"][s] = 0.0
				st["kd"][s] = 0.0
				st["kn"][s] = 0
				continue
			if hv_en > KY_HIZ:
				st["kt"][s] += dt
				st["kd"][s] += hv_en * dt
				st["kn"][s] += 1
				if st["kt"][s] > KY_SURE:
					_ky_satir(sc, g, _tek("ayak_kayma", st["kn"][s]), durum, hiz, "ayak=%s deger=%.3f kayma_hiz=%.3f kare=%d" % [adlar[s], st["kd"][s], st["kd"][s] / st["kt"][s], st["kn"][s]])
			else:
				st["kt"][s] = 0.0
				st["kd"][s] = 0.0
				st["kn"][s] = 0
			continue
		# Kayma: ayak aralığın İKİ ucunda da yerde (bir önceki ölçümde de temastaydı) iken yatay yer değiştirmesi. Havadan
		# inen ayağın iniş karesi kayma değildir (düşük kare hızında tek kare 0,15 sn'yi aşıyor, inişi kayma sayıyordu)
		if not temas or not onceki_temas or onceki == Vector3.INF:
			st["kt"][s] = 0.0
			st["kd"][s] = 0.0
			st["kn"][s] = 0
			continue
		var hv := Vector2(taban.x - onceki.x, taban.z - onceki.z).length() / dt
		if hv > KY_HIZ:
			st["kt"][s] += dt
			st["kd"][s] += hv * dt
			st["kn"][s] += 1
			if st["kt"][s] > KY_SURE:
				_ky_satir(sc, g, _tek("ayak_kayma", st["kn"][s]), durum, hiz, "ayak=%s deger=%.3f kayma_hiz=%.3f kare=%d" % [adlar[s], st["kd"][s], st["kd"][s] / st["kt"][s], st["kn"][s]])
		else:
			st["kt"][s] = 0.0
			st["kd"][s] = 0.0
			st["kn"][s] = 0
	# Koşuda iki ayağın da havada olduğu evre olağandır (koşu animasyonu ya da koşu hızı)
	if en_alt == INF or durum == "is" or hiz > 1.55 * olc or str(g._anim) == "run":
		st["ht"] = 0.0
		st["gt"] = 0.0
		st["hn"] = 0
		st["gn"] = 0
		return
	if en_alt > KY_HAVA * olc:
		st["ht"] += dt
		st["hn"] += 1
		if st["ht"] > KY_SURE:
			# Görünen ama çarpışmasız bir döşemedeki (sur yolu ağı, tabla) taban havada değildir (VISAUDIT float'ın ve
			# AYAKAUDIT'in kuralı); sorgu pahalı: kişi başına saniyede bir
			var om_t: float = st.get("om_t", -1.0)
			if om_t < 0.0 or Time.get_ticks_msec() * 0.001 - om_t > 1.0:
				st["om_t"] = Time.get_ticks_msec() * 0.001
				var ap: Vector3 = g.ayak_konumu("l")
				st["om"] = Unclip.on_mesh(kisi, ap - Vector3(0, g.ayak_taban_yan("l"), 0)) if ap != Vector3.INF else false
			if not st.get("om", false):
				_ky_satir(sc, g, _tek(_kok_tur(kisi, kp_w, olc, "ayak_havada"), st["hn"]), durum, hiz, "deger=%.3f kare=%d" % [en_alt, st["hn"]])
	else:
		st["ht"] = 0.0
		st["hn"] = 0
	if en_alt < -KY_GOMUK * olc:
		st["gt"] += dt
		st["gn"] += 1
		if st["gt"] > KY_SURE:
			_ky_satir(sc, g, _tek(_kok_tur(kisi, kp_w, olc, "ayak_gomuk"), st["gn"]), durum, hiz, "deger=%.3f kare=%d" % [en_alt, st["gn"]])
	else:
		st["gt"] = 0.0
		st["gn"] = 0


## G34b TEK KARE: süre eşiği (0,15 sn) TEK bir ölçüm aralığında aşıldıysa (kare 0,15–0,25 sn: bu makinede kuşatma
## bölümleri 3–6 kare/sn koşuyor) bu, sürekli bir kayma/havada kalma değil, iki kare arasındaki bir sıçramadır; ayrı
## "_tekkare" satırı (KESIN'de de _ADAY; raporda sayılır). Süreklilik en az iki ölçüm aralığıyla (G34'ün "aralıksız"ı).
static func _tek(tur: String, n: int) -> String:
	return tur + "_tekkare" if n < 2 else tur


## G34b: havada/gömük ayağın kökü: KİŞİNİN KENDİSİ (kök) görünen zeminden bacağın yetişemeyeceği kadar yukarıda (> 45 cm:
## leğen en çok 45 cm iner) ya da aşağıda (> 30 cm: leğen en çok 30 cm çıkar) duruyorsa satır ayağın değil, sahnenin
## yerleştirmesinindir (26: hendeğe inen yol üstünde 1 m havada bekleyen askerler; görünmez bir kutunun üstünde duran).
## Bu satırlar "ayak_kok_havada" / "ayak_kok_gomuk" olarak AYRI basılır (KESIN'de de _ADAY kalır; raporda sayılır).
static func _kok_tur(kisi: Node3D, kp: Vector3, olc: float, tur: String) -> String:
	var gz := Unclip.floor_y(kisi, kp, 0.9, 2.0, true)
	var gm := Unclip.mesh_floor_y(kisi, kp, 0.9 if is_nan(gz) else 0.02, 2.0)
	if not is_nan(gm) and (is_nan(gz) or gm > gz):
		gz = gm
	if is_nan(gz):
		return tur
	if tur == "ayak_havada" and kp.y - gz > 0.45 * olc:
		return "ayak_kok_havada"
	if tur == "ayak_gomuk" and gz - kp.y > 0.3 * olc:
		return "ayak_kok_gomuk"
	return tur


static func _ky_satir(sc: Node, g: Node, tur: String, durum: String, hiz: float, ek: String) -> void:
	var kisi: Node3D = g.kisi
	# G34c AÇILIŞ: modelin ilk 0,5 sn'si (animasyon bağ pozundan ilk pozuna karışıyor: bilekler bir karede 30–40 cm
	# yer değiştiriyor; GAyak ayağı bu sürede animasyonda bırakır, kilit karışım bitince başlar). Satır ayrı sınıfta
	# ("_acilis", KESIN'de de _ADAY; raporda sayılır)
	var ga = g.get("_ga")
	if ga != null and float(ga.yas) < 0.5 and not tur.ends_with("_acilis"):
		tur += "_acilis"
	var kim := "%s@%s" % [g.ad, kisi.name]
	var key := "%s|%s|%s" % [tur, kim, durum]
	if _ky_seen.has(key):
		return
	_ky_seen[key] = true
	var r: Rig = g.rig
	print("VISAUDIT%s %s %s %s %.2f %s %s katman=%d anim=%s is=%s at=%s" % ["" if KAYMA_KESIN and durum != "is" and not tur.begins_with("ayak_kok") and not tur.ends_with("_tekkare") and not tur.ends_with("_acilis") else "_ADAY", tur,
		sc.scene_file_path.get_file(), kim, hiz, durum, ek, g.katman(), g._anim, r.activity, kisi.global_position.snapped(Vector3.ONE * 0.1)])
	if _tani:
		_tani_yaz(g, kisi)


## G34b tanı (AYAKKAYMA_TANI=1): satırın yanında kökün ebeveyni, iki ayağın altındaki çarpışma ve görünen ağlar
static var _tani := OS.get_environment("AYAKKAYMA_TANI") == "1"

static func _tani_yaz(g: Node, kisi: Node3D) -> void:
	var par := kisi.get_parent()
	var kam := kisi.get_viewport().get_camera_3d()
	var s := "AYAKTANI neden=%s wa=%.2f seyrek=%d guncel=%s d=%.1f v34=%.2f dt=%.3f " % [str(g._bacak_neden), float(g._wa), int(g._seyrek), str(g._guncel),
		kam.global_position.distance_to(kisi.global_position) if kam else -1.0, float(g._v34), kisi.get_process_delta_time()]
	s += "kisi=%s ebeveyn=%s(%s) ebeveyn_y=%s kok_y=%.2f ga=%s" % [kisi.name, par.name if par else "", par.get_class() if par else "",
		str((par as Node3D).global_position.snapped(Vector3.ONE * 0.01)) if par is Node3D else "", kisi.global_position.y,
		("kip%d bas%s adim[%.2f,%.2f] pel%.2f isin%s" % [g._ga.kip, str(g._ga.bas), g._ga.adim[0], g._ga.adim[1], g._ga.pel, str(g._ga.isin)]) if g._ga != null else "yok"]
	for yan in ["l", "r"]:
		var p: Vector3 = g.ayak_konumu(yan)
		if p == Vector3.INF:
			continue
		var tb := p - Vector3(0, g.ayak_taban_yan(yan), 0)
		var sp := kisi.get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(tb + Vector3(0, 0.6, 0), tb + Vector3(0, -1.2, 0), 1)
		var vur := ""
		for i in 4:
			var h := sp.intersect_ray(q)
			if h.is_empty():
				break
			var c: Object = h["collider"]
			vur += " %s@%.2f(%s)" % [(c as Node).name if c is Node else "?", (h["position"] as Vector3).y - tb.y, "bas" if Unclip.standable(c, int(h.get("shape", 0))) else "-"]
			if c is CollisionObject3D:
				q.exclude = q.exclude + [(c as CollisionObject3D).get_rid()]
		var zm := Unclip.mesh_floor_y(kisi, tb, 0.6, 1.2)
		var ag := ""
		if not is_nan(zm) and is_instance_valid(Unclip.mz_son):
			ag = " ag=%s@%.2f(%s)" % [Unclip.mz_son.name, zm - tb.y, str(Unclip.mz_son.get_path()).right(60)]
		s += " | %s taban_y=%.2f isinlar:%s onmesh=%s%s" % [yan, tb.y, vur, str(Unclip.on_mesh(kisi, tb)), ag]
	print(s)
