extends RefCounted
## G34d TABAN KAYMASI (ağ tabanından, bilekten değil): tests/_ayak34c/olcu.gd'nin derilenmiş taban noktaları (topuktan
## buruna 19 nokta, modelin AĞINDAN). Bir taban noktası zeminin ESIK içindeyse "değiyor"; değdiği sürece yatay yolu
## toplanır. Ayağın bir TEMASI: en az bir noktası değdiği kesintisiz kareler. Temasın kayması = noktaların değerken
## aldığı en uzun yatay yol (yuvarlanan ayakta her nokta değerken yerinde: kayma ~0; sürtünen/kayan tabanda büyür).
## Satır (temas bitince): TABAN34D t=<başlangıç> s=<0 sol,1 sağ> kayma=<m> sure=<sn> nokta=<en çok kayan nokta sırası 0 topuk>
##   ESIK ortamdan TABAN34D_ESIK (varsayılan 0,015 m)

var o            # tests/_ayak34c/olcu.gd
var esik := 0.015
var _iz := OS.get_environment("TABAN34D_IZ") == "1"
var _on := [false, false]
var _t0 := [0.0, 0.0]
var _yol: Array = [PackedFloat32Array(), PackedFloat32Array()]
var _son: Array = [[], []]
var _deg: Array = [[], []]


func _init(olcu) -> void:
	o = olcu
	if OS.has_environment("TABAN34D_ESIK"):
		esik = float(OS.get_environment("TABAN34D_ESIK"))


func kare(t: float, kisi: Node3D) -> void:
	if not o._kur():
		return
	for s in 2:
		var ps: Array = o.taban(s)
		var n := ps.size()
		if (_yol[s] as PackedFloat32Array).size() != n:
			var y := PackedFloat32Array()
			y.resize(n)
			_yol[s] = y
			_son[s] = []
			_deg[s] = []
			for i in n:
				_son[s].append(Vector3.INF)
				_deg[s].append(false)
		var biri := false
		for i in n:
			var p: Vector3 = ps[i]
			var zy := Unclip.floor_y(kisi, p + Vector3(0, 0.3, 0), 0.0, 1.0)
			var d: bool = not is_nan(zy) and p.y - zy <= esik
			if d:
				biri = true
				var sp: Vector3 = _son[s][i]
				if _deg[s][i] and sp != Vector3.INF:
					_yol[s][i] += Vector2(p.x - sp.x, p.z - sp.z).length()
			_deg[s][i] = d
			_son[s][i] = p
		if _iz:
			var en := INF
			var en_i := -1
			for i in n:
				var p2: Vector3 = ps[i]
				var zy2 := Unclip.floor_y(kisi, p2 + Vector3(0, 0.3, 0), 0.0, 1.0)
				if not is_nan(zy2) and p2.y - zy2 < en:
					en = p2.y - zy2
					en_i = i
			var ga = o.g._ga
			var gs: int = o._ga_sol if s == 0 else 1 - o._ga_sol
			print("TBIZ t=%.3f s=%d alt=%.3f i=%d topuk=%s burun=%s an=%s bas=%s piv=%s ikh=%.3f wa=%.2f kat=%d pay=%.3f mr=%.2f" % [t, s, en, en_i, str((ps[0] as Vector3).snapped(Vector3.ONE * 0.001)),
				str((ps[n - 1] as Vector3).snapped(Vector3.ONE * 0.001)), o.g._anim, str(ga.bas[gs]) if ga != null else "-", str(ga.get("piv")[gs]) if ga != null and ga.get("piv") != null else "-", float(ga.ik_hata[gs]) if ga != null else -1.0, float(o.g._wa), o.g.katman(), float(ga.dbg_pay[gs]) if ga != null else 0.0, float(ga.merdiven) if ga != null else 0.0])
		if biri and not _on[s]:
			_on[s] = true
			_t0[s] = t
		elif not biri and _on[s]:
			_bitir(s, t)


func _bitir(s: int, t: float) -> void:
	_on[s] = false
	var en := 0.0
	var en_i := -1
	var y: PackedFloat32Array = _yol[s]
	for i in y.size():
		if y[i] > en:
			en = y[i]
			en_i = i
		y[i] = 0.0
	_yol[s] = y
	print("TABAN34D t=%.2f s=%d kayma=%.3f sure=%.2f nokta=%d" % [_t0[s], s, en, t - float(_t0[s]), en_i])


func son(t: float) -> void:
	for s in 2:
		if _on[s]:
			_bitir(s, t)
