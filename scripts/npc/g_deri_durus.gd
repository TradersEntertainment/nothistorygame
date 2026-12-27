extends RefCounted
## G44 DİK DURUŞ (sahibi: "bir de kamburlar genel olarak"). Kusur modelin ağında: Tripo gövdesinde kafa sırtın önünde, sırtın üstü
## yuvarlak; EN çarpanı (GDeri._en_uygula) derinliği öndeki omurga kemiğinin çevresinde açtığı için sırtı 3-7 cm daha geriye itiyor.
## Oyundaki ağda kafa arkası ile sırt arası ortanca 15 cm (sağlıklı duruşta giysiyle 1-4). Kemik açıları düz olduğu için pozla çözülmez.
## Çözüm: dinlenme pozunda yumuşak biçim alanı, sanki GLB düzeltilmiş gibi. Kafa S geri ve U yukarı KATI taşınır (yüz köşeleri birbirine
## göre oynamaz), sırt "db" eğrisi kadar öne düzleşir, göğüs C açılır, boyun ve yaka arada akar. Kollar ve omuz eklemleri HİÇ oynamaz:
## el, eşya tutuşu ve IK aynı kalır. Sayılar model başına ölçümden (g_deri_durus_veri.gd; araç tools/model/durus_olc.py).
## Uygulama: kemikler ötelenir (iskelet), deri bağları AYNI kalır; köşe düzeltmesi = alan − Σ ağırlık × kemiğin ötelemesi (ag). Baş
## alt ağacına bağlı köşede düzeltme sıfırdır: yüz ve ağız yaması ağına dokunulmaz. GDERI_DIKSIRT0=1: eskisi

const Veri := preload("res://scripts/npc/g_deri_durus_veri.gd")
const SURUM := 6
const ASTAR := 0.9     # cm
static var ACIK := not OS.has_environment("GDERI_DIKSIRT0")
static var _hazir := {}

const U0 := -0.5      # düğüm yükseklikleri: 0 kalça, 1 boyun kökü (Python eşi: tools/model/durus_alan.py)
const U1 := 1.25
const KEMIK := ["Spine02", "NeckTwist01", "NeckTwist02", "Head", "L_Clavicle", "R_Clavicle"]

var ad := ""
var on := Vector3.ZERO          # modelin önü, yanı (iskelet uzayı)
var yan := Vector3.ZERO
var o := Vector3.ZERO           # x, z başlangıcı: Spine02 (y mutlak)
var S := 0.0
var U := 0.0
var _kalca := 0.0
var _boy := 1.0                 # kalça - boyun kökü
var _oz := 0.0
var _ex := 0.0
var _ey := 0.0
var _cy := 0.0
var _yx := -INF                 # sırttaki sert yük (çanta, kalkan, sadak) bundan geride
var _dv := 0.0                   # enseden inen duvak (0-1)
var _b := 1.0                   # 1 cm (model birimi)
var _k: Array[PackedFloat32Array] = []      # arka, orta, ön x; ötelemeleri
var _tk := {}                   # kemik → ötelemesi (iskelet uzayı)


## Modelin alanı (ad başına bir kez, DOKUNULMAMIŞ iskeletten); verisi yoksa ya da model değişmişse null
static func al(sk: Skeleton3D, a: String) -> RefCounted:
	if not ACIK:
		return null
	if not _hazir.has(a):
		var d := new()
		_hazir[a] = d if d._kur(sk, a) else null
	return _hazir[a]


## Sırtın kalça kemiğinden geride, karnın önde kalan ortanca derinliği (model birimi; ölçü yoksa -1): sırtüstü yatan modeli yere oturtur
## (GDeri._yat_indir). al gibi dokunulmamış iskeletten; GDERI_DIKSIRT0'da düzleşmemiş sırtın derinliği
static func derin(sk: Skeleton3D, a: String) -> Vector2:
	if not Veri.M.has(a):
		return -Vector2.ONE
	var v: Dictionary = Veri.M[a]
	var p: Array[Vector3] = []
	for n in ["Hip", "Spine02", "L_ToeBase", "L_Foot", "R_ToeBase", "R_Foot"]:
		var i := sk.find_bone(n)
		if i < 0:
			return -Vector2.ONE
		p.append(sk.get_bone_global_rest(i).origin)
	var f := p[2] - p[3] + p[4] - p[5]
	f.y = 0.0
	var l: Array[float] = []
	var kr: Array[float] = []
	var son: int = (v["xb"] as Array).size() - 1
	for i in son + 1:
		var u := lerpf(U0, U1, float(i) / son)
		if u >= 0.0 and u <= 1.0:
			l.append(float(v["xb"][i]) + (float(v["db"][i]) if ACIK else 0.0))
			if u <= 0.6:
				kr.append(float(v["xf"][i]))
	l.sort()
	kr.sort()
	var k := (p[0] - p[1]).dot(f.normalized())
	return Vector2(k - l[l.size() / 2] * 1e-4, kr[kr.size() / 2] * 1e-4 - k)


## Ağ önbelleği anahtarı
static func anahtar(a: String) -> String:
	return "|sirt%d_%x" % [SURUM, hash(Veri.M[a])] if ACIK and Veri.M.has(a) else ""


func _kur(sk: Skeleton3D, a: String) -> bool:
	if not Veri.M.has(a):
		return false
	var v: Dictionary = Veri.M[a]
	var g := func(n: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(n)).origin
	for n: String in KEMIK + ["Hip", "L_Foot", "R_Foot", "L_ToeBase", "R_ToeBase"]:
		if sk.find_bone(n) < 0:
			return false
	var im: Array = v["im"]
	if absf((g.call("Head") as Vector3).y * 1e4 - float(im[0])) > 30.0 or absf((g.call("Spine02") as Vector3).y * 1e4 - float(im[1])) > 30.0:
		push_warning("GDERI dik sırt verisi bayat (model yeniden üretilmiş): %s; tools/model/durus_olc.py" % a)
		return false
	ad = a
	var f: Vector3 = g.call("L_ToeBase") - g.call("L_Foot") + g.call("R_ToeBase") - g.call("R_Foot")
	f.y = 0.0
	on = f.normalized()
	yan = Vector3.UP.cross(on)
	o = g.call("Spine02")
	o.y = 0.0
	S = float(v["s"]) * 1e-4
	U = float(v["u"]) * 1e-4
	_b = float(v["cm"]) * 1e-6
	_oz = float(v["oz"]) * 1e-4
	_ex = float(v["ex"]) * 1e-4
	_ey = float(v["ey"]) * 1e-4
	_cy = float(v["cy"]) * 1e-4
	_dv = float(v["dv"]) * 0.01
	if v.has("yx"):
		_yx = float(v["yx"]) * 1e-4
	_kalca = (g.call("Hip") as Vector3).y
	_boy = maxf((g.call("NeckTwist01") as Vector3).y - _kalca, 0.01)
	var bx: float = ((g.call("NeckTwist01") as Vector3) - o).dot(on)
	var by: float = (g.call("Head") as Vector3).y
	var c := float(v["c"]) * 1e-4
	var n: int = (v["xb"] as Array).size()
	for i in 6:
		_k.append(PackedFloat32Array())
		_k[i].resize(n)
	var yp := _kalca + 0.35 * _boy
	for i in n:
		var u := lerpf(U0, U1, float(i) / (n - 1))
		var xb := float(v["xb"][i]) * 1e-4
		var xf := float(v["xf"][i]) * 1e-4
		var dc := -S * pow(clampf((_kalca + u * _boy - yp) / (by - yp), 0.0, 1.0), 1.35)
		_k[0][i] = xb
		_k[1][i] = clampf(lerpf((xb + xf) * 0.5, bx, smoothstep(0.6, 1.0, u)), xb + 0.3 * (xf - xb), xb + 0.75 * (xf - xb))
		_k[2][i] = xf
		_k[3][i] = float(v["db"][i]) * 1e-4
		_k[4][i] = dc
		_k[5][i] = lerpf(c * smoothstep(0.35, 0.72, u), dc, smoothstep(0.72, 1.05, u))
	for nm: String in KEMIK:
		var p: Vector3 = g.call(nm)
		_tk[sk.find_bone(nm)] = on * -S + Vector3.UP * U if nm == "Head" else _vek(govde((p - o).dot(on), p.y, (p - o).dot(yan)))
	return true


func _vek(d: Vector2) -> Vector3:
	return on * d.x + Vector3.UP * d.y


## Gövdenin ötelemesi (öne, yukarı). x öne, y yukarı, z yana (model birimi)
func govde(x: float, y: float, z: float) -> Vector2:
	var u := (y - _kalca) / _boy
	var n := _k[0].size() - 1
	var kf := clampf((u - U0) / (U1 - U0), 0.0, 1.0) * n
	var i := mini(int(kf), n - 1)
	var f := kf - i
	var xc := lerpf(_k[1][i], _k[1][i + 1], f)
	var dc := lerpf(_k[4][i], _k[4][i + 1], f)
	var d := 0.0
	var t := 0.0
	if x < xc:
		t = clampf((xc - x) / (xc - lerpf(_k[0][i], _k[0][i + 1], f)), 0.0, 1.0)
		d = lerpf(dc, lerpf(_k[3][i], _k[3][i + 1], f), 0.5 * (t + t * t * (3.0 - 2.0 * t)))
	else:
		var q := clampf((x - xc) / (lerpf(_k[2][i], _k[2][i + 1], f) - xc), 0.0, 1.0)
		d = lerpf(dc, lerpf(_k[5][i], _k[5][i + 1], f), 0.5 * (q + q * q * (3.0 - 2.0 * q)))
	# omuz başı koldan ayrılmaz: yana doğru eklemin sıfır ötelemesine iner (sırt yüzü hariç: kürek kemiği düzleşir)
	var L := smoothstep(0.5 * _oz, _oz, absf(z)) * smoothstep(_ey - 14.0 * _b, _ey - 4.0 * _b, y) * (1.0 - smoothstep(0.35, 0.9, t))
	return Vector2(d, U * smoothstep(0.25, 1.05, u)) * (1.0 - L)


## Gövdenin arkasında mı (0 orta düzlem … 1 sırt yüzü)
func _arka(x: float, y: float) -> float:
	var n := _k[0].size() - 1
	var kf := clampf(((y - _kalca) / _boy - U0) / (U1 - U0), 0.0, 1.0) * n
	var i := mini(int(kf), n - 1)
	var xc := lerpf(_k[1][i], _k[1][i + 1], kf - i)
	return clampf((xc - x) / (xc - lerpf(_k[0][i], _k[0][i + 1], kf - i)), 0.0, 1.0)


func _yuk_mu(x: float, wb: float) -> float:
	return smoothstep(-1.5 * _b, 2.5 * _b, _yx - x) * (1.0 - smoothstep(0.2, 0.5, wb)) if _yx > -INF else 0.0


## Köşenin ötelemesi: gövde alanı; kolda (wk) sıfır, koldan uzak pelerin/yen gövdeyle; başta (wb) katı, çenenin altındaki sakal ve
## duvak ucu göğse/sırta uyar
func _kose(x: float, y: float, z: float, wb: float, wk: float) -> Vector2:
	var d := govde(x, y, z)
	if wk > 0.0:
		var r := Vector2(maxf(_ey - y, 0.0), maxf(_ex - 6.0 * _b - x, 0.0)).length()
		d *= 1.0 - wk * (1.0 - (smoothstep(14.0 * _b, 24.0 * _b, r) if absf(z) < _oz + 22.0 * _b else 0.0))
	# YÜK: sert eşya alanla ezilmez, olduğu yerde kalır (hamalın dürülü yatağı mercek, sipahinin kalkanı yassı oluyordu)
	d *= 1.0 - _yuk_mu(x, wb)
	if wb > 0.0:
		# çenenin üstünde yarı ağırlıklı saç bütünüyle kafayla. Enseden inen duvağın dış katı kafaya zayıf bağlı: iç katıyla birlikte
		# gitmezse astar dışarı çıkar (bizans_pecheli, börk yatırması)
		var a := maxf(wb * smoothstep(_cy - 9.0 * _b, _cy, y), smoothstep(0.3, 0.6, wb) * smoothstep(_cy - 3.0 * _b, _cy + 6.0 * _b, y))
		if _dv > 0.0:
			a = maxf(a, _dv * smoothstep(0.0, 0.2, wb) * smoothstep(_cy - 14.0 * _b, _cy - 4.0 * _b, y) * smoothstep(0.45, 0.8, _arka(x, y)))
		d = d.lerp(Vector2(-S, U), a)
	return d


## Dinlenme pozu: kemikler ötelenir, yönleri değişmez (klipler ve jestler yalnız dönüş yazar; Hip oynamaz)
func iskelet(sk: Skeleton3D) -> void:
	var yeni := {}
	for i in sk.get_bone_count():
		var p := sk.get_bone_parent(i)
		if p < 0:
			continue
		var t: Vector3 = _tk.get(i, Vector3.ZERO)
		if not _tk.has(i) and not _kol_koku(sk, i):
			continue      # atasıyla birlikte gider (yüz, parmak...)
		var dt := t - _ata(sk, p)
		if dt.length() < 1e-6:
			continue
		var r := sk.get_bone_rest(i)
		r.origin += sk.get_bone_global_rest(p).basis.orthonormalized().inverse() * dt
		yeni[i] = r
	for i: int in yeni:
		sk.set_bone_rest(i, yeni[i])
		sk.set_bone_pose_position(i, (yeni[i] as Transform3D).origin)


static func _kol_koku(sk: Skeleton3D, i: int) -> bool:
	return sk.get_bone_name(i).ends_with("Upperarm")


## Kemiğin toplam ötelemesi: kendisinin ya da en yakın taşınan atasının (kol alt ağacı sıfır)
func _ata(sk: Skeleton3D, i: int) -> Vector3:
	while i >= 0:
		if _tk.has(i):
			return _tk[i]
		if _kol_koku(sk, i):
			return Vector3.ZERO
		i = sk.get_bone_parent(i)
	return Vector3.ZERO


## Ağ köşeleri ve normalleri yerinde düzeltilir (GDeri._etek_kur; ağ uzayı, m: ağ → iskelet uzayı; sk ötelenmemiş olabilir, yalnız
## kemik ağacına bakılır)
func ag(sk: Skeleton3D, v: PackedVector3Array, nrm: PackedVector3Array, bo: PackedInt32Array, we: PackedFloat32Array, bone_of: Array, m: Transform3D,
		ix: PackedInt32Array, asil := 1 << 30) -> void:      # asil: modelin kendi köşe sayısı (sonrakiler kopya)
	var bpv := bo.size() / maxi(v.size(), 1)
	if bpv == 0:
		return
	var bas_i := sk.find_bone("Head")
	var tur := PackedByteArray()      # bağ → 0 gövde, 1 baş alt ağacı, 2 kol
	var tb: Array[Vector2] = []
	for bi: int in bone_of:
		var t := 0
		var p := bi
		while p >= 0 and t == 0:
			t = 1 if p == bas_i else (2 if _kol_koku(sk, p) else 0)
			p = sk.get_bone_parent(p)
		tur.append(t)
		var d := _ata(sk, bi) if bi >= 0 else Vector3.ZERO
		tb.append(Vector2(d.dot(on), d.y))
	var mi := m.affine_inverse().basis
	var mn := m.basis.inverse().transposed()      # normal: ağ → iskelet uzayı
	var mt := m.basis.transposed()
	var alt := _kalca + U0 * _boy
	var nv := nrm.size() == v.size()
	var h := 0.5 * _b
	# ASTAR: paltonun, pelerinin içe bakan yüzü sırtta biraz daha öne. Astarla dış yüzün üçgenleri ayrı bölünmüş; alan eğilince astar
	# yer yer dış yüzü delip kara leke oluyordu (tolga2 paltosu; dizde eskiden de vardı). Köşe, bütün üçgenleri içe bakıyorsa astardır:
	# etek ucunda ve kıvrımda dış yüzle ortak köşe yerinde kalır, dikiş açılmaz
	var dis := {}
	for t in range(0, ix.size() if nv else 0, 3):
		var n := (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]])
		if n.dot(nrm[ix[t]] + nrm[ix[t + 1]] + nrm[ix[t + 2]]) < 0.0:
			n = -n
		if (mn * n).normalized().dot(on) < 0.15:
			for j in 3:
				dis[v[ix[t + j]]] = true
	nv = nv and not ix.is_empty()
	for k in v.size():
		var wb := 0.0
		var wk := 0.0
		var top := Vector2.ZERO
		for j in bpv:
			var w := we[k * bpv + j]
			if w <= 0.0:
				continue
			var b := bo[k * bpv + j]
			if tur[b] == 1:
				wb += w
			elif tur[b] == 2:
				wk += w
			top += tb[b] * w
		var p := m * v[k]
		if p.y <= alt - 0.5 * _boy and top == Vector2.ZERO:
			continue
		var q := p - o
		var x := q.dot(on)
		var z := q.dot(yan)
		var d := _kose(x, p.y, z, wb, wk)
		var e := d - top
		if nv and k < asil and wk < 1.0 and not dis.has(v[k]):
			var u := (p.y - _kalca) / _boy
			var a := smoothstep(-1.0, -0.7, u) * lerpf(1.0, smoothstep(0.0, 2.0 * _b, absf(d.x)), smoothstep(0.8, 1.0, u))
			a *= (1.0 - wk) * (1.0 - wb * smoothstep(_cy - 9.0 * _b, _cy, p.y)) * smoothstep(0.45, 0.8, _arka(x, p.y)) * (1.0 - _yuk_mu(x, wb))
			e.x += ASTAR * _b * a * smoothstep(0.2, 0.6, (mn * nrm[k]).normalized().dot(on))
		if absf(e.x) + absf(e.y) > 1e-6:
			v[k] = v[k] + mi * _vek(e)
		if nv and d != Vector2.ZERO and wb * smoothstep(_cy - 9.0 * _b, _cy, p.y) < 0.999:
			# normal alanın eğimiyle döner: n' = J^-T n
			var gx := (_kose(x + h, p.y, z, wb, wk) - d) / h
			var gy := (_kose(x, p.y + h, z, wb, wk) - d) / h
			var gz := (_kose(x, p.y, z + h, wb, wk) - d) / h
			var n := mn * nrm[k]
			var J := Basis(Vector3(1.0 + gx.x, gx.y, 0.0), Vector3(gy.x, 1.0 + gy.y, 0.0), Vector3(gz.x, gz.y, 1.0))      # sütunlar: ∂/∂x, ∂/∂y, ∂/∂z
			var nn := J.inverse().transposed() * Vector3(n.dot(on), n.y, n.dot(yan))
			nrm[k] = (mt * (on * nn.x + Vector3.UP * nn.y + yan * nn.z)).normalized()
