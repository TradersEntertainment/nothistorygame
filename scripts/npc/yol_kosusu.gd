extends RefCounted
## YOL KOŞUSU: kişi verilen duraklardan koşarak geçer; koşan oyuncunun önüne, yüzüne ve gövdesine girmez, yanından açılır.
## Kurulum: await YolKosu.kos(kisi, [Vector3, …], {"oyuncu": player, "zemin": y_fonk, "hiz": 5.8, "sur": izin, "dar": dar_mi})
## Ayarlar: hiz (m/sn), pay (oyuncuya en az uzaklık, m), zemin (Callable(x, z) -> y), sur (Callable() -> bool: false dönünce durur),
##   dar (Callable(Vector3) -> bool: köprü, merdiven gibi yana açılınmayan yer; girişinde sıra oyuncunundur, içinde ardında bekler,
##   önündeyse ondan yavaş koşmaz: yan yana geçilmez)

const AYAR := {"oyuncu": null, "zemin": Callable(), "hiz": 5.0, "pay": 1.25, "sur": Callable(), "dar": Callable()}
const DON := 9.0               # gövdenin dönüş hızı


static func kos(kisi: Node3D, yol: Array, degis := {}) -> void:
	var a := AYAR.merged(degis, true)
	for i in yol.size():
		var q: Vector3 = yol[i]
		if not _surer(kisi, a):
			break
		# Dar yerin ağzındaki durak atlanmaz: atlayan, köprüye yandan giriyor, boşlukta koşuyordu
		var agiz: bool = i + 1 < yol.size() and (a["dar"] as Callable).is_valid() and bool((a["dar"] as Callable).call(q.lerp(yol[i + 1], 0.5)))
		kisi.set_meta("stage_walk", true)
		for d: Vector3 in Stage._dolas(kisi, kisi.global_position, _yere(a, q, kisi.global_position.y), a["zemin"]):
			await _parca(kisi, d, a, agiz)
	if is_instance_valid(kisi):
		kisi.remove_meta("stage_walk")


static func _parca(kisi: Node3D, hedef: Vector3, a: Dictionary, agiz := false) -> void:
	var hiz := float(a["hiz"])
	var dar: Callable = a["dar"]
	while _surer(kisi, a):
		var p := kisi.global_position
		var v := Vector3(hedef.x - p.x, 0, hedef.z - p.z)
		var dt := kisi.get_process_delta_time()
		var o := a["oyuncu"] as Node3D
		var pay := float(a["pay"])
		var dolu := o != null and is_instance_valid(o) and Vector2(o.global_position.x - hedef.x, o.global_position.z - hedef.z).length() < pay
		if v.length() < maxf(0.2, hiz * dt * 0.6) or (dolu and not agiz and v.length() < pay):
			return      # vardı ya da durağın üstünde oyuncu duruyor
		if not kisi.get_tree().paused:
			var yon := v.normalized()
			var q := p + yon * minf(hiz * dt, v.length())
			if o != null and is_instance_valid(o) and absf(o.global_position.y - p.y) < 1.2:
				if dolu and agiz and v.length() < pay * 1.6:
					q = p      # dar yerin ağzında oyuncu duruyor: o girsin
				else:
					q = _acil(kisi, p, _darda(p, q, yon, v.length(), o, dar, hiz, pay, dt), yon, o, a, dt)
			if q != p:
				var g := q - p
				kisi.rotation.y = lerp_angle(kisi.rotation.y, atan2(g.x, g.z), minf(dt * DON, 1.0))
				kisi.global_position = _yere(a, q, p.y)
		await kisi.get_tree().process_frame


## Dar yer: ağzında oyuncu varken girilmez; oyuncu arkadan yetişiyorsa ondan hızlı koşulur
static func _darda(p: Vector3, q: Vector3, yon: Vector3, kalan: float, o: Node3D, dar: Callable, hiz: float, pay: float, dt: float) -> Vector3:
	if not dar.is_valid() or not bool(dar.call(q)):
		return q
	var r := Vector3(p.x - o.global_position.x, 0, p.z - o.global_position.z)
	if not bool(dar.call(p)):
		return p if r.length() < pay * 1.5 else q
	if r.dot(yon) > 0.0 and r.length() < pay * 2.0 and o.get("velocity") is Vector3:
		return p + yon * minf(maxf(hiz, (o.get("velocity") as Vector3).dot(yon) * 1.15) * dt, kalan)
	return q


## Oyuncunun çevresindeki payın dışından geçer; dar yerde ya da yanı kapalıysa ardında bekler
static func _acil(kisi: Node3D, p: Vector3, q: Vector3, yon: Vector3, o: Node3D, a: Dictionary, dt: float) -> Vector3:
	var pay := float(a["pay"])
	var h: Vector3 = o.get("velocity") if o.get("velocity") is Vector3 else Vector3.ZERO
	var m := o.global_position + Vector3(h.x, 0, h.z) * minf(dt, 0.1)
	var r := Vector3(q.x - m.x, 0, q.z - m.z)
	if r.length() >= pay:
		return q
	var onde := yon.dot(Vector3(m.x - p.x, 0, m.z - p.z)) > 0.0      # oyuncu yolunun ilerisinde
	var dar: Callable = a["dar"]
	if dar.is_valid() and (bool(dar.call(p)) or bool(dar.call(q))):
		return p if onde else q
	var n := Vector3(-yon.z, 0, yon.x)
	var yan := r.dot(n)
	if absf(yan) < 0.05:
		yan = 1.0 if kisi.get_instance_id() % 2 == 0 else -1.0
	# Yana adım: hızını aşmaz, birden yer değiştirmez
	for s: float in [signf(yan), -signf(yan)]:
		var g := (n * s * 1.0 + yon * (0.45 if onde else 1.0)).normalized() * float(a["hiz"]) * dt
		var y := p + g
		if not Unclip.in_solid(kisi, y + Vector3(0, 0.05, 0), 0.17):
			return y
	return p


static func _surer(kisi: Node3D, a: Dictionary) -> bool:
	if not is_instance_valid(kisi) or not kisi.is_inside_tree() or Stage.dovuste(kisi):
		return false
	var s: Callable = a["sur"]
	return not s.is_valid() or bool(s.call())


static func _yere(a: Dictionary, p: Vector3, y: float) -> Vector3:
	var z: Callable = a["zemin"]
	return Vector3(p.x, float(z.call(p.x, p.z)) if z.is_valid() else y, p.z)
