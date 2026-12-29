class_name Olcer
extends Node
## ÖLÇER: adım adım kare süresi. Konsola "OLC <adım> …" yazar: ortanca, en kötü %5, en uzun (ms), çizim, üçgen, bellek (MB).

var _s := PackedFloat32Array()
var _son := 0
var _ad := ""
var _ciz := 0
var _uc := 0
var _tum := PackedFloat32Array()
var acik := false
var canli := 0.0            # son yarım saniyenin ortalaması (kalite bunu okur)
var _k := 0.0
var _kn := 0


func _init() -> void:
	process_priority = -1000


func bas(ad: String) -> void:
	bitir()
	_ad = ad
	_son = 0
	acik = true


func bitir() -> void:
	if _ad != "" and _s.size() > 5:
		_tum.append_array(_s)
		print("OLC %-8s %s cizim=%d ucgen=%d" % [_ad, _ozet(_s), _ciz, _uc])
	_ad = ""
	_s = PackedFloat32Array()
	_ciz = 0
	_uc = 0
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
			if ms > 100.0:
				print("OLC UZUN KARE %.0f ms, %s adiminin %d. karesi" % [ms, _ad, _s.size()])
			_ciz = maxi(_ciz, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			_uc = maxi(_uc, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	_son = an


func _notification(n: int) -> void:
	if n == NOTIFICATION_UNPAUSED:
		_son = 0
