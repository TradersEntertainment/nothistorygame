extends RefCounted
## G38 MIZRAK DÜRTÜŞÜ (GOZ_43_1 md. 4: "tek karede sıçrama, yarım saniyede bir mekanik tekrar, sap kolun ve pelerinin içinden
## geçiyor"). Eski dürtüş iki sabit poz arasında 0,5 sn'lik değişmez döngüydü ve sapı bebeğin ön koluna bağlıyordu. Burada
## yalnız ZAMAN var: geri çekilip yüklenme, kısa ve hızlı itiş, uçta an, yavaş geri çekiş, kişiden kişiye ve dürtüşten
## dürtüşe değişen ara. Gövde ile bacağı Rig ("hamle" işi, hamle_h) kurar: ayaklar yerinde, ağırlık öne geçer, omuz döner.
## Sapı ve elleri GDeri kurar (_hamle_yerlestir): sap modelin omzuna göre durur, arka el dibe yakın kavrar ve iter, kalkansız
## erde ön el sapa kılavuzluk eder. Kadro modeli giyili değilse (uzak bebek) çağıran eski yolu kullanır.
## GDERI_HAMLE0=1: eski yol

static var ACIK := not OS.has_environment("GDERI_HAMLE0")
const DONUS := 0.45          # sn: dinlenme duruşundan nöbet duruşuna (sap öne)
const INIS := 0.6            # sn: nöbetten dinlenmeye. Kol bundan önce yerine dönmüş olmalı
const NOBET := -0.35         # iki dürtüş arasında bekleme yeri (h: −1 en geride, 1 en önde)

var rng := RandomNumberGenerator.new()
var k := 0.0                 # dürtme duruşunun ağırlığı (0 dinlenme, 1 sap öne yatmış)
var h := NOBET
var sap := 0.0               # nişanın o dürtüşteki sapması (rad, sapın eğimine eklenir)
var _faz := 0                # 0 ara, 1 yüklen, 2 it, 3 uçta, 4 geri
var _t := 0.0
var _sur := 0.4
var _h0 := NOBET
var _guc := 1.0
var _sap0 := 0.0
var _sap1 := 0.0
var _hiz := 1.0              # kişinin temposu
var _k_son := 0.0
var _iner := false


func _init(tohum := 0) -> void:
	rng.seed = tohum if tohum != 0 else randi()
	_hiz = rng.randf_range(0.85, 1.2)
	_sur = rng.randf_range(0.1, 0.5)


## Bu kişide modelli dürtüş kurulabilir mi (kadro modeli giyili, mızrak elde)
static func olur(p: Node3D, sp: Node3D) -> bool:
	if not ACIK or sp == null or p.rig == null:
		return false
	var g := p.get_node_or_null("GDeri")
	return g != null and g.has_method("giyili") and g.giyili()


## Bir kare ilerler. istek: dürtme duruşunda kalsın mı; vur: yeni dürtüş başlayabilir mi (hazır olda yalnız nöbet)
func ilerle(dt: float, istek: bool, vur := true) -> void:
	k = move_toward(k, 1.0 if istek else 0.0, dt / (DONUS if istek else INIS))
	if k <= 0.0:
		_faz = 0
		h = NOBET
		_t = 0.0
		return
	_t += dt * _hiz
	var u := clampf(_t / _sur, 0.0, 1.0)
	match _faz:
		0:
			# Nöbet: sap elde hafifçe oynar (nefes), hedef arar
			h = NOBET + 0.05 * sin(_t * 2.3 + _guc * 9.0)
			sap = lerpf(_sap0, _sap1, smoothstep(0.0, 1.0, u))
			if u >= 1.0 and k >= 0.95 and vur and istek:
				_gec(1, rng.randf_range(0.24, 0.36))
		1:
			h = lerpf(_h0, -1.0, smoothstep(0.0, 1.0, u))
			if u >= 1.0:
				_gec(2, rng.randf_range(0.13, 0.17))
		2:
			# İtiş: yavaş kalkıp hızla açılır, uçta kesilir
			h = lerpf(_h0, _guc, pow(u, 1.5) * (2.5 - 1.5 * u))
			if u >= 1.0:
				_gec(3, rng.randf_range(0.05, 0.14))
		3:
			h = _guc - 0.08 * u
			if u >= 1.0:
				_gec(4, rng.randf_range(0.42, 0.65))
		4:
			h = lerpf(_h0, NOBET, smoothstep(0.0, 1.0, u))
			if u >= 1.0:
				_gec(0, rng.randf_range(0.12, 0.3) if rng.randf() < 0.3 else rng.randf_range(0.5, 1.5))
				_sap0 = sap
				_sap1 = rng.randf_range(-0.09, 0.09)
				_guc = rng.randf_range(0.72, 1.0)


func _gec(f: int, sn: float) -> void:
	_faz = f
	_t = 0.0
	_sur = sn
	_h0 = h


## Dürtüş ortasında değil (nöbette): çağıran burada bırakırsa hareket kesilmez
func nobette() -> bool:
	return _faz == 0


## Kişiye yazar: gövde Rig'e, sap ve eller GDeri'ye. egim: sapın yataydan aşağı eğimi (rad)
func yaz(p: Node3D, sp: Node3D, egim: float) -> void:
	# İnerken kol sapla birlikte döner. Kol en sonda bırakılırdı: sap elden çıkar, bükük dirseğe bağlı kalıp geriye savrulur,
	# yarım saniye sonra doğrulurdu
	var iner := k < _k_son or (k == _k_son and _iner)
	_iner = iner
	_k_son = k
	if k > 0.0:
		p.rig.hamle_h = h
		p.rig.hamle_e = egim
		if k > (0.95 if iner else 0.35):
			p.rig.activity = "hamle"
		elif p.rig.activity == "hamle":
			p.rig.activity = ""
		sp.set_meta("hamle", [smoothstep(0.0, 1.0, k), h, egim + sap])
	else:
		birak(p, sp)


static func birak(p: Node3D, sp: Node3D) -> void:
	if p.rig and p.rig.activity == "hamle":
		p.rig.activity = ""
	if sp and sp.has_meta("hamle"):
		sp.remove_meta("hamle")
