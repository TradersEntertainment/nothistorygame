extends RefCounted
## İRKİLME: yanında top patlayan (ya da duvar çöken) insanlar geri sıçrar, büzülür, sonra vurulan yere bakar, istenirse bağrışır.
##   Irkil.kur(self, kisiler, merkez, {"bak": hedef_dugum, "sevinc": true})      # kisiler: Person/Soldier dizisi; beklenebilir
## Ayarlar aşağıdaki AYAR tablosunda; yer: yeni ayak yerini zemine/güverteye oturtan Callable(Vector3) -> Vector3.

const AYAR := {"yaricap": 8.0, "geri": 0.4, "sure": 0.85, "bak": null, "sevinc": false, "ses": "heave_shout", "yer": Callable()}


static func kur(host: Node3D, kisiler: Array, merkez: Vector3, p_ayar := {}) -> void:
	var a := (AYAR as Dictionary).merged(p_ayar, true)
	var yakin: Array = []
	for w: Variant in kisiler:
		if is_instance_valid(w) and w.get("rig") != null and not w.has_meta("stage_walk") and w.global_position.distance_to(merkez) < float(a["yaricap"]):
			yakin.append(w)
	var oturt: Callable = a["yer"]
	for w: Node3D in yakin:
		var uz := (w.global_position - merkez) * Vector3(1, 0, 1)
		var q := w.global_position + (uz.normalized() if uz.length() > 0.05 else w.global_basis.z) * float(a["geri"])
		if oturt.is_valid():
			q = oturt.call(q)
		w.set("look_target", null)
		w.create_tween().tween_property(w, "global_position", q, 0.16).set_ease(Tween.EASE_OUT)
		w.get("rig").activity = "crouch"
	await host.get_tree().create_timer(float(a["sure"]), false).timeout
	for w: Variant in yakin:
		if is_instance_valid(w) and w.get("rig").activity == "crouch":
			w.get("rig").activity = ""
			if is_instance_valid(a["bak"]):
				w.set("look_target", a["bak"])
	if not a["sevinc"] or yakin.is_empty() or not is_instance_valid(host) or not host.is_inside_tree():
		return
	await host.get_tree().create_timer(0.55, false).timeout
	var once: Variant = yakin[0]
	if is_instance_valid(once):
		Audio.sfx_at(a["ses"], once, 0.0, 1.12)
	for w: Variant in yakin:
		if is_instance_valid(w):
			w.emote("cheer")
			await host.get_tree().create_timer(0.13, false).timeout
	if is_instance_valid(once):
		Audio.sfx_at(a["ses"], once, -4.0, 1.25)
