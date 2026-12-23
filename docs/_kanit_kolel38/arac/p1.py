import re
f="scripts/level/battle_extras.gd"; s=open(f,encoding="utf-8").read()
def rep(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:80]); s=s.replace(a,b)
rep('''## "Siper!": koşanlar durur, herkes çömelir; kalkanı olanlar kalkanı başının üstünde tutar.
var _cover := false
''','''## "Siper!": koşanlar durur, herkes çömelir; kalkanı olanlar kalkanı başının üstünde tutar.
var _cover := false:
	set(v):
		if _cover and not v:
			# Siper bitti: kalkan yeniden ön kola iner (cover_briefly koşanları işine döndürür)
			for r: Dictionary in _runners:
				if is_instance_valid(r["p"]) and (r["p"] as Person).visible:
					kalkan_indir(r["p"])
		_cover = v
''')
rep('''	_cover = true
	# Koşarken yan yana gelenler''','''	_cover = true
	for r: Dictionary in _runners:
		r["siper"] = 0.0
		if is_instance_valid(r["p"]) and (r["p"] as Person).is_inside_tree():
			kalkan_kaldir(r["p"])
	# Koşarken yan yana gelenler''')
rep('''## Ok demeti: iple iki yerden''','''## G38 (sahibi: "tüm karakterlerde el kol hareketleri bozuk"; 26 koşan muhafız): koşanlar kalkanı hep başının üstünde, iki kolu
## dümdüz havada taşıyordu; kalkan kişinin üstünde uçuyor gibi okunuyordu. Koşan asker kalkanı ön kolunda, gövdesinin
## önünde-yanında taşır (Rig.arm_shield, koşu pozu Rig._kalkan_kosu); yalnız ok yağmurunda durup çömelince başının üstüne
## kaldırır (kalkan_kaldir), yağmur geçince indirir (kalkan_indir). Kalkan tek düğümdür: ön kolla baş üstü arasında taşınır.
## GDERI_KOLKALKAN0=1: eskisi (hep başın üstünde)
static var KOL_KALKANI := not OS.has_environment("GDERI_KOLKALKAN0")
const SIPER_SN := 2.2              # ok yağmurunda çömelme süresi (sn)
const SIPER_R := 2.6               # yaylımın düştüğü yere bu kadar yakın koşanlar siner (m)


static func arm_shield(p: Person, color: Color, wicker := false) -> Node3D:
	var n := overhead_shield(p, color, false, wicker)
	if KOL_KALKANI:
		p.set_meta("armed", true)
		kalkan_indir(p)
	return n


## Kalkan ön kolun dış yüzünde (Rig._fit_arm_shield her karede oturtur; GDeri sol eli tutamağa götürür)
static func kalkan_indir(p: Person) -> void:
	var r: Rig = p.rig
	if not KOL_KALKANI or r == null or r.elbow_l == null or not is_instance_valid(r.shield_node) or not p.has_meta("armed"):
		return
	if r.arm_shield == r.shield_node:
		return
	var n := r.shield_node
	r.shield_up = 0
	n.reparent(r.elbow_l, false)
	n.position = Vector3(-0.08, -0.18, 0.12)
	r.arm_shield = n
	r.arm_shield_out = 0.6
	r.hold_yokla()
	p._el_karis_bas(KALKAN_SN)


static func kalkan_kaldir(p: Person) -> void:
	var r: Rig = p.rig
	if not KOL_KALKANI or r == null or r.body == null or not is_instance_valid(r.shield_node) or r.arm_shield != r.shield_node:
		return
	var n := r.shield_node
	n.set_meta("kalkan_kalk", KALKAN_SN)      # GDeri._kalkan_yerlestir: ön koldan başın üstüne bu sürede kayar
	n.reparent(r.body, true)
	r.arm_shield = null
	r.shield_up = 2
	r.hold_yokla()

const KALKAN_SN := 0.35            # kalkanın ön kol ile baş üstü arasında geçişi (sn)


## Ok demeti: iple iki yerden''')
rep('''					overhead_shield(p, [Color("8a2a2a"), Color("2e4a7a"), Color("6a4a2a")][i % 3], false, true)
				3:''','''					arm_shield(p, [Color("8a2a2a"), Color("2e4a7a"), Color("6a4a2a")][i % 3], true)
				3:''')
rep('''			overhead_shield(p, [Color("7a2a24"), Color("3a4a6a"), Color("6a5a3a")][i % 3])''','''			arm_shield(p, [Color("7a2a24"), Color("3a4a6a"), Color("6a5a3a")][i % 3])''')
rep('''			# Azaplar hasır kalkanı başının üstünde (surdan yağan oklara), yeniçeri yay, sipahi mızrak''','''			# Azaplar hasır kalkanı ön kolunda (ok yağmurunda çömelip başının üstüne kaldırır), yeniçeri yay, sipahi mızrak''')
rep('''		var t_old: float = r["t"]
''','''		# Ok yağmuru: durur, çömelir, kalkanı başının üstüne kaldırır; yağmur geçince kalkar ve koşusuna döner
		if float(r.get("siper", 0.0)) > 0.0:
			r["siper"] = float(r["siper"]) - delta
			if float(r["siper"]) <= 0.0:
				if p.rig and p.rig.activity == "crouch":
					p.set_activity("")
				kalkan_indir(p)
				r["kalk"] = 0.45
			continue
		if float(r.get("kalk", 0.0)) > 0.0:
			r["kalk"] = float(r["kalk"]) - delta      # doğrulurken yürümez (ayak yerinde)
			continue
		var t_old: float = r["t"]
''')
rep('''			assault.volley(p.global_position, 2.2, 6, side != "osm", 0.6 if side != "osm" else 0.0)
''','''			assault.volley(p.global_position, 2.2, 6, side != "osm", 0.6 if side != "osm" else 0.0)
			if KOL_KALKANI:
				_siner(p.global_position)
''')
rep('''## Bu karede daha önce yürümüş koşanlar''','''## Yaylımın altında kalan kalkanlı koşanlar siner (kendi hızıyla koşan öbürleri yanlarından dolanır)
func _siner(at: Vector3) -> void:
	for r: Dictionary in _runners:
		var p: Person = r["p"]
		if not is_instance_valid(p) or not p.visible or p.rig == null or p.rig.lock > 0 or float(r.get("siper", 0.0)) > 0.0 \\
				or p.rig.arm_shield == null or p.rig.arm_shield != p.rig.shield_node or p.rig.activity != "":
			continue
		if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() > SIPER_R or LandWalls.rubble_y(p.global_position.x, p.global_position.z) > 0.1:
			continue
		r["siper"] = SIPER_SN * rng.randf_range(0.8, 1.3)
		p.set_activity("crouch")
		kalkan_kaldir(p)


## Bu karede daha önce yürümüş koşanlar''')
rep('''		p.rig.shield_up = 0
		p.rig.shield_node = null
''','''		p.rig.shield_up = 0
		p.rig.shield_node = null
		p.rig.arm_shield = null
''')
rep('''	if p.rig:
		p.rig.shield_up = 0
		p.set_activity("dead")''','''	if p.rig:
		p.rig.shield_up = 0
		p.set_activity("dead")''')
open(f,"w",encoding="utf-8").write(s)
f="scripts/npc/rig.gd"; s=open(f,encoding="utf-8").read()
rep('''		elif arm_l and not carrying:
			_set_xz(arm_l, lerpf(arm_l.rotation.x, -sw * (0.45''','''		elif arm_l and not carrying and arm_shield != null and KALKAN_KOSU and is_instance_valid(arm_shield):
			_kalkan_kosu(sw, amp, run, k)
		elif arm_l and not carrying:
			_set_xz(arm_l, lerpf(arm_l.rotation.x, -sw * (0.45''')
rep('''			_elbow(elbow_l, TUCK_EL, k)
		elif not carrying:
			_elbow(elbow_l, -(0.25''','''			_elbow(elbow_l, TUCK_EL, k)
		elif not carrying:
			if arm_shield == null or not KALKAN_KOSU:
				_elbow(elbow_l, -(0.25''')
rep('''			if not beam_arm and not tut_yuru:
				_elbow(elbow_r, -(0.25''','''			if not beam_arm and not tut_yuru:
				_elbow(elbow_r, -(0.25''')
rep('''## Kalkanı başın üstünde tutan kol(lar): kol dik yukarı''','''## G38 (26, koşan muhafız): ön kolunda kalkanla yürüyen ve koşan. Kol, boş kol gibi sallanmaz: üst kol gövdenin yanında hafif
## önde, dirsek bükük, ön kol gövdenin önünden içe; kalkan göğsün ve karnın önünde-yanında durur, adımla birkaç cm oynar.
## Yürürken biraz daha aşağıda. [yürü, koş]: üst kol öne (rad), dikey eksende içe, dirsek. GDERI_KALKANKOSU0=1: eskisi (sarkık kol)
static var KALKAN_KOSU := not OS.has_environment("GDERI_KALKANKOSU0")
const KK_ON := [-0.12, -0.3]
const KK_IC := [0.45, 0.55]
const KK_DIRSEK := [-1.05, -1.35]

func _kalkan_kosu(sw: float, amp: float, run: float, k: float) -> void:
	var h := Vector3(lerpf(KK_ON[0], KK_ON[1], run) - sw * 0.09 * amp, lerpf(KK_IC[0], KK_IC[1], run), -arm_rest_z - 0.04)
	arm_l.quaternion = arm_l.quaternion.slerp(Quaternion.from_euler(h), k)
	_elbow(elbow_l, lerpf(KK_DIRSEK[0], KK_DIRSEK[1], run) + absf(sw) * 0.06 * amp, k)


## Kalkanı başın üstünde tutan kol(lar): kol dik yukarı''')
open(f,"w",encoding="utf-8").write(s)
f="scripts/npc/g_deri.gd"; s=open(f,encoding="utf-8").read()
rep('''	# Düğümün dönüşü B·duz: levha uzayındaki nokta B ile dünyaya (levhanın normali B'nin +Z'si)
	n.global_transform = Transform3D(Bs * (iz["duz"] as Basis), hedef - Bs * L)
''','''	# Düğümün dönüşü B·duz: levha uzayındaki nokta B ile dünyaya (levhanın normali B'nin +Z'si)
	var hx := Transform3D(Bs * (iz["duz"] as Basis), hedef - Bs * L)
	if n.has_meta("kalkan_kalk"):
		# G38: ön koldaki kalkan başın üstüne kayarak kalkar (BattleExtras.kalkan_kaldir); eller kalkanla gider
		if not n.has_meta("kalkan_x0"):
			n.set_meta("kalkan_x0", gx.affine_inverse() * n.global_transform)
			n.set_meta("kalkan_t", 0.0)
			n.set_meta("kalkan_f", Engine.get_process_frames())
		var kf := Engine.get_process_frames()
		if int(n.get_meta("kalkan_f")) != kf:
			n.set_meta("kalkan_f", kf)
			n.set_meta("kalkan_t", float(n.get_meta("kalkan_t")) + get_process_delta_time())
		var kw := smoothstep(0.0, 1.0, float(n.get_meta("kalkan_t")) / maxf(float(n.get_meta("kalkan_kalk")), 0.01))
		if kw >= 1.0:
			for m in ["kalkan_kalk", "kalkan_x0", "kalkan_t", "kalkan_f"]:
				n.remove_meta(m)
		else:
			hx = (gx * (n.get_meta("kalkan_x0") as Transform3D)).interpolate_with(hx, kw)
	n.global_transform = hx
''')
open(f,"w",encoding="utf-8").write(s)
