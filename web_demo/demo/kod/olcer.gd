class_name Olcer
extends Node
## ÖLÇER: adım adım kare süresi. Konsola "OLC <adım> …" yazar: ortanca, en kötü %5, en uzun (ms), çizim, üçgen, bellek (MB).
## canli: iki kare arası süre (oyuncunun gördüğü) · is_ms: karenin GERÇEK işi (işlemci + ekran kartı; saniyede dört kez, kart bitirince ölçülür).
## İkisi ayrıdır: pil tasarrufunda tarayıcı kareyi 33 ms'de bir ister ama iş 7 ms sürer; o makine yavaş değildir (Kalite buna bakar).

const ORNEK_SN := 0.25

var _s := PackedFloat32Array()
var _son := 0
var _ad := ""
var _ciz := 0
var _uc := 0
var _tum := PackedFloat32Array()
var acik := false
var dokum := false
var _uc0 := 0
var canli := 0.0            # son yarım saniyenin ortalaması (kalite bunu okur)
var is_ms := -1.0           # karenin gerçek işi: son dört ölçümün en kısası (başka programların gürültüsü yalnız uzatır); <0: ölçülemiyor
var _isl := PackedFloat32Array()
var _k := 0.0
var _kn := 0
var _orn_t := 0.0
var _orn := false
var _sn := 0.0              # adımın başından beri (sn)
var _bet := 0.0             # bu karede betiklerin süresi (ms)
var _cz := 0.0              # bu karede çizim komutlarının süresi (ms)
var _cz0 := 0
var _bt := 0.0              # adımın toplam betik ve çizim komutu süresi (ortalaması yazılır)
var _ct := 0.0
var _isler := []            # ?isler=kosu:9,kosu:16  o adımın o saniyesinde hangi betik kaç ms yiyor


func _init() -> void:
	process_priority = -1000
	_isler = Array(Demo.o.kopru.param("isler").split(",", false)) if Demo.o and Demo.o.kopru else []


## Uzun karenin suçlusu belli olsun: betik (ilk _process'ten son _process'e), çizim (motorun çizim komutları), kalanı dışarısı
## (ekran kartı, tarayıcı, makinenin yükü)
func _ready() -> void:
	var u := Uc.new()
	u.process_priority = 100000
	u.oldu = func() -> void: _bet = (Time.get_ticks_usec() - _son) / 1000.0
	add_child(u)
	RenderingServer.frame_pre_draw.connect(func() -> void: _cz0 = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _cz = (Time.get_ticks_usec() - _cz0) / 1000.0)
	RenderingServer.frame_post_draw.connect(_cizildi)


class Uc extends Node:
	var oldu: Callable
	func _process(_dt: float) -> void:
		oldu.call()


func bas(ad: String) -> void:
	bitir()
	_ad = ad
	_son = 0
	_sn = 0.0
	acik = true


func bitir() -> void:
	if _ad != "" and _s.size() > 5:
		_tum.append_array(_s)
		print("OLC %-8s %s cizim=%d ucgen=%d is=%.1f betik=%.1f komut=%.1f" % [_ad, _ozet(_s), _ciz, _uc, is_ms, _bt / _s.size(), _ct / _s.size()])
	_ad = ""
	_s = PackedFloat32Array()
	_ciz = 0
	_uc = 0
	_uc0 = 0
	_bt = 0.0
	_ct = 0.0
	acik = false


func _ozet(p: PackedFloat32Array) -> String:
	var q := p.duplicate()
	q.sort()
	var n := q.size()
	var uz := 0
	for x in q:
		uz += int(x > 100.0)
	return "ortanca=%.1f kotu5=%.1f enuzun=%.0f ustu100ms=%d kare=%d" % [q[n / 2], q[int(n * 0.95)], q[n - 1], uz, n]


func toplam() -> void:
	bitir()
	if _tum.size() > 5:
		print("OLC TOPLAM %s bellek=%.0f doku=%.0f tampon=%.0f MB" % [_ozet(_tum), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])


## ?dokum=kisi: hangi figür topluluğu kaç üçgen çiziyor
static func kisiler(saha: Node) -> void:
	for n in saha.get_children():
		if n.name.begins_with("Topluluk"):
			var u := 0
			var y := []
			for i in n._mm.size():
				y.append(n._say[i])
				u += n._say[i] * (n._mm[i].mesh.surface_get_array_index_len(0) / 3)
			if u > 0:
				print("OLC KISI %s %d %s" % [n.name, u, y])


## ?dokum=set: görünen ağların üçgeni, düğüm adına göre (bakıştan bağımsız)
static func aglar(kok: Node) -> void:
	var t := {}
	for n: Node in kok.find_children("*", "GeometryInstance3D", true, false):
		if not (n as Node3D).is_visible_in_tree():
			continue
		var m: Mesh = null
		var k := 1
		if n is MeshInstance3D:
			m = n.mesh
		elif n is MultiMeshInstance3D and n.multimesh:
			m = n.multimesh.mesh
			k = n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count
		if m == null:
			continue
		var u := 0
		for i in m.get_surface_count():
			u += maxi(m.surface_get_array_index_len(i), 0 if m.surface_get_array_index_len(i) > 0 else m.surface_get_array_len(i)) / 3 if m is ArrayMesh else 0
		t[str(kok.get_path_to(n))] = u * k
	var l := t.keys()
	l.sort_custom(func(x: String, y: String) -> bool: return t[x] > t[y])
	for x: String in l:
		print("OLC AG %d %s" % [t[x], x])


## Bütün düğümlerin kare işini 20 kez (süre akmadan) çağırıp ortalar: işlemci yükü kimde, tarayıcının içinde ölçülür
static func isler(kok: Node) -> void:
	var t := {}
	for n: Node in kok.find_children("*", "", true, false):
		var b: Script = n.get_script()
		if b == null or not n.is_processing() or not n.has_method("_process") or n is Olcer or n is Bot or n is Kalite:
			continue
		var t0 := Time.get_ticks_usec()
		for i in 20:
			n._process(0.00001)
		var ad := String(n.name) if b.resource_path == "" else b.resource_path.get_file()
		t[ad] = float(t.get(ad, 0.0)) + (Time.get_ticks_usec() - t0) / 20000.0
	var l := t.keys()
	l.sort_custom(func(x: String, y: String) -> bool: return t[x] > t[y])
	print("OLC ISLER ", " ".join(l.slice(0, 16).map(func(x: String) -> String: return "%s=%.2f" % [x, t[x]])))


func _process(_dt: float) -> void:
	var an := Time.get_ticks_usec()
	if _son > 0:
		var ms := (an - _son) / 1000.0
		_k += ms
		_kn += 1
		if _k > 500.0:
			canli = _k / _kn
			_k = 0.0
			_kn = 0
		if acik:
			_s.append(ms)
			_sn += ms / 1000.0
			_bt += _bet
			_ct += _cz
			if not _isler.is_empty() and _isler[0].get_slice(":", 0) == _ad and _sn > float(_isler[0].get_slice(":", 1)):
				_isler.pop_front()
				isler(Demo.o)
			if ms > 100.0:
				print("OLC UZUN KARE %.0f ms, %s adiminin %d. karesi (%.1f sn; betik %.0f, cizim %.0f, disarisi %.0f ms)" % [ms, _ad, _s.size(), _sn, _bet, _cz, ms - _bet - _cz])
			_ciz = maxi(_ciz, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			_uc = maxi(_uc, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			if dokum and (_s.size() % 90 == 0 or _uc > _uc0 + 20000 and _uc > 780000):      # ?dokum=1: hangi anda kaç üçgen
				print("OLC AN %s %.1f sn cizim=%d ucgen=%d" % [_ad, _sn, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
				_uc0 = _uc
		_orn_t += ms / 1000.0
		if _orn_t > ORNEK_SN:
			_orn_t = 0.0
			var y: float = Demo.o.kopru.olc_oku()      # önceki örneğin sonucu
			if y > 0.0:
				_isl.append(y)
				if _isl.size() > 4:
					_isl.remove_at(0)
				is_ms = y
				for x in _isl:
					is_ms = minf(is_ms, x)
			_orn = true
			Demo.o.kopru.olc_bas()
	_son = an


func _cizildi() -> void:
	if _orn:
		_orn = false
		Demo.o.kopru.olc_son()


func _notification(n: int) -> void:
	if n == NOTIFICATION_UNPAUSED:
		_son = 0
