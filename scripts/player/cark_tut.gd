extends "res://scripts/player/kurekci.gd".El
## ÇARK: oyuncu kollu çarkı (çıkrık, ırgat, dümen, kuyu) iki eliyle çevirir. Çarkı bu parça döndürür, eller aynı karede kolların
## üstündedir; tur bitince sırayla (önce sağ, sonra sol) yeni kola geçer. Çark boşa sarınca eller bir karış geri çekilir.
## Kurulum: var c := CarkTut.kur(oyuncu, cark, {"yari": 0.49});  c.don(PI * 0.25, 0.35);  c.kaydir(-0.1);  c.birak()
## Ayarlar: AYAR tablosu. Çark kendi X ekseninde döner, kolları YZ düzleminde (0: +Y, artı: +Z'ye)

const AYAR := {
	"kol": 8,                     # çarkın çevresindeki kol sayısı
	"yari": 0.5,                  # elin göbekten uzaklığı (m)
	"sol": 0.86, "sag": 0.08,     # dinlenirken sol ve sağ elin tuttuğu kolun açısı (rad; en yakın kol seçilir)
	"gec_sn": 0.2,                # elin yeni kola geçişi (sn)
	"kalk": 0.09,                 # geçerken kendine doğru kalkışı (m)
	"cekil": 0.16,                # boşa saran çarktan çekilişi (m)
	"bos_hiz": 2.0,               # bundan hızlı (rad/sn) geri dönen çark boşa sarıyor sayılır
}

var cark: Node3D
var ayar := {}
var _k := [0, 0]                  # sol ve sağ elin kolu
var _gec := [1.0, 1.0]            # geçiş 0..1 (1: kolda)
var _nereden := [Vector3.ZERO, Vector3.ZERO]
var _son := [Vector3.INF, Vector3.INF]
var _bas := 0.0
var _yol := 0.0
var _t := 0.0
var _sn := 0.0
var _onceki := 0.0
var _hiz := 0.0
var _bos := 0.0


static func kur(p_oyuncu: Player, p_cark: Node3D, p_ayar := {}) -> Node:
	var c: Node = load("res://scripts/player/cark_tut.gd").new()
	c.name = "CarkTut"
	c.oyuncu = p_oyuncu
	c.cark = p_cark
	c.ayar = AYAR.merged(p_ayar, true)
	c._onceki = p_cark.rotation.x
	for s in 2:
		c._k[s] = c._dinlenme(s)
	p_oyuncu.add_child(c)
	return c


## Çarkı rad kadar sn sürede çevirir (eksi: geri). Tur sürerken yeniden çağrılırsa kalanına eklenir
func don(rad: float, sn: float) -> void:
	var kalan := _bas + _yol - cark.rotation.x if _sn > 0.0 else 0.0
	_bas = cark.rotation.x
	_yol = kalan + rad
	_t = 0.0
	_sn = maxf(sn, 0.01)


## Bir karelik dönüş (boşalan yük çarkı ağır ağır geri çevirirken)
func kaydir(rad: float) -> void:
	_sn = 0.0
	cark.rotation.x += rad


func _adim() -> float:
	return TAU / float(ayar["kol"])


func _dinlenme(s: int) -> int:
	return roundi((float(ayar["sol" if s == 0 else "sag"]) - cark.rotation.x) / _adim())


func _yon(k: int) -> Vector3:
	var a := k * _adim()
	return Vector3(0.0, cos(a), sin(a))


func _process(delta: float) -> void:
	if not is_instance_valid(cark) or not is_instance_valid(oyuncu):
		return
	if _sn > 0.0:
		_t = minf(_t + delta, _sn)
		cark.rotation.x = _bas + _yol * smoothstep(0.0, 1.0, _t / _sn)
		if _t >= _sn:
			_sn = 0.0
	_hiz = (cark.rotation.x - _onceki) / maxf(delta, 0.001)
	_onceki = cark.rotation.x
	_bos = move_toward(_bos, 1.0 if _hiz < -float(ayar["bos_hiz"]) else 0.0, delta * 7.0)
	for s: int in [1, 0]:      # önce sağ el
		_el(s, delta)
	super(delta)


func _el(s: int, delta: float) -> void:
	_gec[s] = minf(1.0, float(_gec[s]) + delta / float(ayar["gec_sn"]))
	var yeni := _dinlenme(s)
	var durgun := _sn <= 0.0 and absf(_hiz) < 0.3
	# Eller yalnız çark dururken kol değiştirir; ikisi birden havada kalmaz. Art arda turda kol erimden çıkarsa beklemez
	var uzak := absi(yeni - int(_k[s])) > 1
	if yeni != int(_k[s]) and _bos <= 0.0 and (uzak or (durgun and float(_gec[1 - s]) >= 1.0)):
		_nereden[s] = _son[s]
		_k[s] = yeni
		_gec[s] = 0.0 if _son[s] != Vector3.INF else 1.0
	elif _bos >= 1.0:
		_k[s] = yeni      # boşa sararken el yerinde bekler, kollar önünden geçer


## El'in istediği biçim: [nokta, başparmağın yönü, göbeğin yönü, kolda en çok kayma] (dünya)
func _yerler() -> Array:
	if not is_instance_valid(cark) or not cark.is_visible_in_tree():
		return []
	var geri := oyuncu.camera.global_basis.z
	var out: Array = []
	for s in 2:
		var u := (cark.global_basis * _yon(int(_k[s]))).normalized()
		var p := cark.to_global(_yon(int(_k[s])) * float(ayar["yari"]))
		if _bos > 0.0:      # kolların önünden geçtiği yer: dinlenme açısı, bir karış beride
			var a: float = ayar["sol" if s == 0 else "sag"]
			var d := cark.get_parent_node_3d().global_basis.orthonormalized() * Vector3(0.0, cos(a), sin(a))
			p = p.lerp(cark.global_position + d * float(ayar["yari"]) + geri * float(ayar["cekil"]), _bos)
		var g := smoothstep(0.0, 1.0, float(_gec[s]))
		if g < 1.0:
			p = (_nereden[s] as Vector3).lerp(p, g) + geri * float(ayar["kalk"]) * sin(PI * g)
		_son[s] = p
		out.append([p, u, -u, 0.12])
	return out
