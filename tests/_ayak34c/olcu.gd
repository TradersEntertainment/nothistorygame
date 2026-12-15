extends RefCounted
## G34c ÖLÇÜ (deney sahnesi, tests/_ayak34/sahne.gd OLCU34C=1): merdiven/dönüş ölçüleri, kare başına GDeri modelinin
## ayaklarından. Satırlar (s: 0 sol, 1 sağ ayak):
##   OLCU34C_BAS t= s= burun_tasma= topuk_tasma= ustte= ici=      basılı ayak (GAyak bas): tabanın altındaki en yüksek zemin
##       (bastığı basamak) ölçü alınır; burun ucundan geriye o basamaktan 2 cm'den aşağıda (boşlukta) kalan boy (m), topuktan
##       ileriye aynı, tabanın o basamağın üstünde kalan oranı, tabanın zemin içine 1 cm'den çok giren boyu (m)
##   OLCU34C_SAL t= s= ici=          salınan ayak: tabanın zeminin içine 1 cm'den çok girdiği boy (m; basamağa girme/sürtme)
##   OLCU34C_CAP t= yan= capraz= diz_l= diz_r= buk_l= buk_r= pel= kalca= adimgen= diz_yon=
##       iki bilek arasındaki yanal uzaklık (kişinin soluna, m; < 0 çapraz), diz–ayak yön farkı (derece; diz 15°'den az
##       bükükse -1), diz bükümü (uyluk–baldır açısı), GAyak leğen inişi, kalçanın kökten yüksekliği
## TABAN modelin AĞINDAN: ayak bölgesindeki köşeler, deri ağırlıklarıyla o karedeki kemik pozlarından derilenmiş (Godot'un
## derisiyle aynı: Σ w · kemik pozu · bağ pozu). Sağ ayağın köşeleri modellerde yalnız ayak kemiğine değil baldıra da
## derili (Nihat2'de ayak kemiğine > 0,5 ağırlıklı köşe kümesi sağda 0,14, solda 0,18 birim): ayak kemiğinin pozu görünen
## ayağı vermiyor (kemik çerçevesiyle sağ taban 30° burun aşağı çıkıyordu, görüntüde düz).

const N := 19

var g
var _ok := false
var _ayak := [-1, -1]
var _parmak := [-1, -1]
var _diz := [-1, -1]
var _uyluk := [-1, -1]
var _nokta: Array = [[], []]      # topuktan buruna seçilmiş köşeler: [dinlenme konumu, [[kemik, ağırlık, bağ pozu]], ağ konumu]
var _ga_sol := 0                  # sol ayağın GAyak sırası


func _init(gd) -> void:
	g = gd


func _kur() -> bool:
	if _ok:
		return true
	var sk: Skeleton3D = g.skel
	if sk == null:
		return false
	for s in 2:
		var m := "L_" if s == 0 else "R_"
		_ayak[s] = sk.find_bone(m + "Foot")
		_parmak[s] = sk.find_bone(m + "ToeBase")
		_diz[s] = sk.find_bone(m + "Calf")
		_uyluk[s] = sk.find_bone(m + "Thigh")
		if _ayak[s] < 0 or _parmak[s] < 0 or _diz[s] < 0 or _uyluk[s] < 0:
			return false
	# Bölge (GAyak.ayak_olcu ile aynı kural): ayak/parmak kemiğine ≥ 0,5 ağırlıklı ya da bileğin 1 cm (model) altında, bileğe yatayda 0,2 birimden yakın, o yanın tarafında.
	# Ayağın uzun ekseni boyunca N dilimde dilimin en alçak köşesi
	var kose := _koseler(sk)
	var ul := sk.get_bone_global_rest(_uyluk[0]).origin
	var ur := sk.get_bone_global_rest(_uyluk[1]).origin
	var lat := Vector3(ul.x - ur.x, 0.0, ul.z - ur.z).normalized()
	var c := (ul + ur) * 0.5
	for s in 2:
		var fr := sk.get_bone_global_rest(_ayak[s])
		var bol: Array = []
		for k: Array in kose:
			var v: Vector3 = k[0]
			var wf := 0.0
			for a: Array in k[1]:
				if int(a[0]) == _ayak[s] or int(a[0]) == _parmak[s]:
					wf += float(a[1])
			if Vector2(v.x - fr.origin.x, v.z - fr.origin.z).length() > 0.2:
				continue
			if wf < 0.5 and v.y > fr.origin.y - 0.01:
				continue
			if v.y > fr.origin.y + 0.02:
				continue
			if ((v - c).dot(lat) > 0.0) != (s == 0):
				continue
			bol.append(k)
		if bol.size() < 10:
			return false
		var en_d := Vector3.BACK
		var en_l := -1.0
		for i in 36:
			var a2 := i * PI / 36.0
			var d := Vector3(cos(a2), 0.0, sin(a2))
			var lo := INF
			var hi := -INF
			for k: Array in bol:
				var x := ((k[0] as Vector3) - fr.origin).dot(d)
				lo = minf(lo, x)
				hi = maxf(hi, x)
			if hi - lo > en_l:
				en_l = hi - lo
				en_d = d
		var tr := sk.get_bone_global_rest(_parmak[s])
		if en_d.dot(tr.origin - fr.origin) < 0.0:
			en_d = -en_d
		var lo := INF
		var hi := -INF
		for k: Array in bol:
			var x := ((k[0] as Vector3) - fr.origin).dot(en_d)
			lo = minf(lo, x)
			hi = maxf(hi, x)
		var dil: Array = []
		dil.resize(N)
		for k: Array in bol:
			var x := ((k[0] as Vector3) - fr.origin).dot(en_d)
			var i := clampi(int((x - lo) / (hi - lo) * N), 0, N - 1)
			if dil[i] == null or (k[0] as Vector3).y < ((dil[i] as Array)[0] as Vector3).y:
				dil[i] = k
		var pts: Array = []
		for i in N:
			if dil[i] != null:
				pts.append(dil[i])
		if pts.size() < N / 2:
			return false
		_nokta[s] = pts
	# GAyak'ın ayak sırası (zincirin "l"/"r" yanı modelde L_/R_ kemiğine aynalı eşlenebilir)
	for z: Dictionary in g._zincir:
		if z["tur"] == "bacak" and int((z["kem"] as Array)[2]) == _ayak[0]:
			_ga_sol = 0 if z["yan"] == "l" else 1
	_ok = true
	return true


## Ayak/parmak/baldır kemiklerine ağırlıklı köşeler: [dinlenme konumu (iskelet uzayı), [[kemik, ağırlık, bağ pozu]], ağ konumu]
func _koseler(sk: Skeleton3D) -> Array:
	var r: Array = []
	var ilgili := {}
	for s in 2:
		for bi in [_ayak[s], _parmak[s], _diz[s]]:
			ilgili[bi] = true
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		var skin := mi.skin
		if skin == null or mi.mesh == null:
			continue
		var bk: Array = []
		for b in skin.get_bind_count():
			var bn := skin.get_bind_name(b)
			bk.append(sk.find_bone(bn) if bn != "" else skin.get_bind_bone(b))
		for si in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var bs = ar[Mesh.ARRAY_BONES]
			var ws = ar[Mesh.ARRAY_WEIGHTS]
			if bs == null or ws == null or vs.is_empty():
				continue
			var k := int(bs.size() / vs.size())
			for vi in vs.size():
				var ag: Array = []
				var ilgi := false
				var p := Vector3.ZERO
				for j in k:
					var w := float(ws[vi * k + j])
					if w <= 0.0:
						continue
					var b := int(bs[vi * k + j])
					var kb: int = bk[b]
					if ilgili.has(kb):
						ilgi = true
					var bp: Transform3D = skin.get_bind_pose(b)
					ag.append([kb, w, bp])
					p += (sk.get_bone_global_rest(kb) * (bp * vs[vi])) * w
				if ilgi:
					r.append([p, ag, vs[vi]])
	return r


## Taban noktaları (dünya, topuktan buruna): seçilen köşeler o karenin kemik pozlarıyla derilenir
func taban(s: int) -> Array:
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	var r := []
	for k: Array in _nokta[s]:
		var v: Vector3 = k[2]
		var p := Vector3.ZERO
		for a: Array in k[1]:
			p += (sk.get_bone_global_pose(int(a[0])) * ((a[2] as Transform3D) * v)) * float(a[1])
		r.append(gx * p)
	return r


## Tabanın ortası (dünya): temas işareti için (topuk ile burnun ortası)
func taban_orta(s: int) -> Vector3:
	if not _kur():
		return Vector3.INF
	var ps := taban(s)
	return ((ps[0] as Vector3) + (ps[ps.size() - 1] as Vector3)) * 0.5


## Temas: tabanın en alçak noktası
func temas_y(s: int) -> float:
	var en := INF
	for p: Vector3 in taban(s):
		en = minf(en, p.y)
	return en


## Temas başına kayma (hız ölçüsü): denetimin (AyakDenet) tanımıyla: taban = bilek − modelin bilek yüksekliği, değme =
## taban zeminin 2,5 cm içinde; temas boyunca ardışık iki değen karede tabanın yatay yer değiştirmesi toplanır.
## Satır: OLCU34C_TEMAS t= s= kayma= sure=   (s: GDeri zincir sırası)
var _t_on := [false, false]
var _t_top := [0.0, 0.0]
var _t_t0 := [0.0, 0.0]
var _t_p := [Vector3.INF, Vector3.INF]

func _temas_izle(t: float, kisi: Node3D) -> void:
	for s in 2:
		var ap: Vector3 = g.ayak_konumu("l" if s == 0 else "r")
		if ap == Vector3.INF:
			continue
		var tb := ap - Vector3(0, float(g._ayak_taban) * float(g._dunya_olcek()), 0)
		var zy := Unclip.floor_y(kisi, tb, 0.6, 1.2)
		var deg: bool = not is_nan(zy) and tb.y - zy <= 0.025
		if deg and _t_on[s] and _t_p[s] != Vector3.INF:
			_t_top[s] = float(_t_top[s]) + Vector2(tb.x - _t_p[s].x, tb.z - _t_p[s].z).length()
		if deg and not _t_on[s]:
			_t_on[s] = true
			_t_top[s] = 0.0
			_t_t0[s] = t
		elif not deg and _t_on[s]:
			_t_on[s] = false
			print("OLCU34C_TEMAS t=%.2f s=%d kayma=%.3f sure=%.2f" % [_t_t0[s], s, _t_top[s], t - float(_t_t0[s])])
		_t_p[s] = tb


func kare(t: float, kisi: Node3D) -> void:
	if g._ga != null and float(g._wa) > 0.0:
		_temas_izle(t, kisi)
	if not _kur():
		return
	var ga = g._ga
	if ga != null and float(g._wa) <= 0.0:
		return
	for s in (2 if ga != null else 0):
		var ps := taban(s)
		var n := ps.size()
		var tas_b := 0.0
		var tas_t := 0.0
		var ust := 0
		var ici := 0
		var zs: Array = []
		var en_z := -INF
		for i in n:
			var p: Vector3 = ps[i]
			var zy := Unclip.floor_y(kisi, p + Vector3(0, 0.35, 0), 0.0, 1.0)
			zs.append(zy if not is_nan(zy) else -INF)
			if not is_nan(zy):
				en_z = maxf(en_z, zy)
				if p.y - zy < -0.01:
					ici += 1
		var adim := (ps[n - 1] as Vector3).distance_to(ps[0]) / float(n - 1)
		var gs := _ga_sol if s == 0 else 1 - _ga_sol
		var basili: bool = ga.bas[gs] and float(ga.adim[gs]) < 0.0
		if basili:
			# Boşta (taşan) nokta: altındaki zemin tabandan 2 cm'den aşağıda VE tabanın altındaki en yüksek zeminden 2 cm'den
			# aşağıda (basamak kenarından düşüş; yokuşta eğik taban ve topuk kalkışı boşta sayılmaz)
			# Kenar: tabanın altındaki zeminde ardışık iki nokta arasında 3 cm'den büyük düşüş (basamak); yokuşta yok
			# Destek: tabanın DEĞEN (zemine −1..+2 cm) noktalarının zemini; değen yoksa en yakın nokta. (En yüksek zemin değil:
			# topuğun tek noktası üst basamağın kenarına değince bütün taban "boşta" sayılıyordu)
			var en_i := -1
			var en_g := INF
			for i in n:
				var gp := (ps[i] as Vector3).y - float(zs[i])
				if gp >= -0.01 and gp <= 0.02:
					if en_i < 0 or float(zs[i]) > float(zs[en_i]):
						en_i = i
				if absf(gp) < en_g and en_i < 0:
					en_g = absf(gp)
			if en_i < 0:
				var yak := INF
				for i in n:
					var gp := absf((ps[i] as Vector3).y - float(zs[i]))
					if gp < yak:
						yak = gp
						en_i = i
			en_z = float(zs[en_i])
			var bos: Array = []
			for i in n:
				var b: bool = float(zs[i]) < en_z - 0.02 and (ps[i] as Vector3).y - float(zs[i]) > 0.02
				if b:
					var kenar := false
					var a0 := mini(i, en_i)
					var a1 := maxi(i, en_i)
					for j in range(a0, a1):
						if absf(float(zs[j + 1]) - float(zs[j])) > 0.03:
							kenar = true
							break
					b = kenar
				bos.append(b)
				if not b:
					ust += 1
			for i in range(n - 1, -1, -1):
				if bos[i]:
					tas_b += adim
				else:
					break
			for i in n:
				if bos[i]:
					tas_t += adim
				else:
					break
			print("OLCU34C_BAS t=%.2f s=%d burun_tasma=%.3f topuk_tasma=%.3f ustte=%.2f ici=%.3f" % [t, s, tas_b, tas_t, float(ust) / n, ici * adim])
		else:
			print("OLCU34C_SAL t=%.2f s=%d ici=%.3f" % [t, s, ici * adim])
	# Çapraz: bileklerin yanal uzaklığı kişinin soluna (gövdenin önüne dik)
	var sk: Skeleton3D = g.skel
	var gx: Transform3D = sk.global_transform
	var ileri: Vector3 = g.rig.body.global_basis.z
	ileri.y = 0.0
	ileri = ileri.normalized()
	var sol := Vector3.UP.cross(ileri).normalized()      # +z'ye bakan kişinin solu +x
	var la: Vector3 = gx * sk.get_bone_global_pose(_ayak[0]).origin
	var ra: Vector3 = gx * sk.get_bone_global_pose(_ayak[1]).origin
	var yan := (la - ra).dot(sol)
	var dz := [-1.0, -1.0]
	var dk_aci := [0.0, 0.0]
	var dz_isaret := 0
	for s in 2:
		var u: Vector3 = gx * sk.get_bone_global_pose(_uyluk[s]).origin
		var k: Vector3 = gx * sk.get_bone_global_pose(_diz[s]).origin
		var a: Vector3 = gx * sk.get_bone_global_pose(_ayak[s]).origin
		dk_aci[s] = rad_to_deg((k - u).angle_to(a - k))
		var ek := a - u
		var dikey := (k - u) - ek.normalized() * (k - u).dot(ek.normalized())
		dikey.y = 0.0
		# Ayağın yönü: tabanın topuğundan burnuna (ağdan)
		var ps := taban(s)
		var ay: Vector3 = (ps[ps.size() - 1] as Vector3) - (ps[0] as Vector3)
		ay.y = 0.0
		if dk_aci[s] < 15.0 or dikey.length() < 0.02 or ay.length() < 0.01:
			continue
		dz[s] = rad_to_deg(dikey.normalized().angle_to(ay.normalized()))
		# İşaret (sol bacak): diz ayağa göre kişinin soluna (+, dışa) / sağına (−, İÇE)
		if s == 0:
			dz_isaret = -1 if ay.normalized().cross(dikey.normalized()).y < 0.0 else 1
	var kalca_y: float = (gx * sk.get_bone_global_pose(g._hip_i)).origin.y - kisi.global_position.y
	print("OLCU34C_CAP t=%.2f yan=%.3f capraz=%d diz_l=%.0f diz_r=%.0f buk_l=%.0f buk_r=%.0f pel=%.3f kalca=%.3f adimgen=%.3f diz_yon=%d" % [t, yan,
		1 if yan < 0.0 else 0, dz[0], dz[1], dk_aci[0], dk_aci[1], float(ga.pel) if ga != null else 0.0, kalca_y, absf(yan), dz_isaret])
	if OS.get_environment("OLCUDBG2") == "1" and ga != null:
		for s2 in 2:
			var gs2 := _ga_sol if s2 == 0 else 1 - _ga_sol
			var a2: Vector3 = gx * sk.get_bone_global_pose(_ayak[s2]).origin
			print("DBG2 t=%.2f s=%d hedef=%s bilek=%s ikh=%.3f bas=%s kip=%d pel=%.3f mr=%.2f" % [t, s2, ga.hedef_w(gs2), a2, float(ga.ik_hata[gs2]), ga.bas[gs2], ga.kip, float(ga.pel), float(ga.merdiven)])
	if OS.get_environment("OLCUDBG") == "1" and t > float(OS.get_environment("OLCUDBG_T")) and t < float(OS.get_environment("OLCUDBG_T")) + 0.05:
		for s2 in 2:
			var q: Array = taban(s2)
			print("DBGT s=%d n=%d ilk=%s orta=%s son=%s" % [s2, q.size(), q[0], q[q.size() / 2], q[q.size() - 1]])
