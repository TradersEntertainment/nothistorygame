extends Node3D
## W19Y KORUMA (plan adım 9): kadro modellerinin yürüme/koşu kliplerini GDeri'nin kurulumdan sonraki hâliyle denetler.
## Model başına: doğal yürüme hızı 0,8–1,8 m/s, koşu/yürüme oranı 2–5 (Fatih'in kök kaymalı klibi 0,07 m/s ölçüyordu:
## kollar 2,2 kat hızlı), klipte Hip'in ilk→son yatay kayması < 0,05 birim (yerinde klip), döngü dikişi: 60 fps örneklemde
## kare başı el/önkol adımının (Hip'e göre) en büyüğü / ortancası <= 2,2 (plan adım 9 ölçütü; HEAD run 4,9–5,7: her döngüde
## tek karede çakma; yalnız kaydırmayla 1,92–2,27, dikişin yeniden zamanlanmasıyla aşağıda).
## Koşu eşiği: eşikte koşunun oynatma hızı >= 0,55, yürümenin en hızlısı <= 2,0 (adım 10).
## godot --headless --fixed-fps 60 --path . res://tests/_karakter/klip_dongu.tscn [-- model=a,b]   (KLIPDONGU ... / SONUC hata=N)

const V_WALK := Vector2(0.8, 1.8)
const ORAN := Vector2(2.0, 5.0)
const DIKIS_EN := 2.2
const HIP_EN := 0.05
const TOPLU := 8
## Eşikte oynatma hızları (adım 10 ölçütü): koşuya girişte >= 0,55 (GDeri tabanı 0,5'e dayanmasın: ayak kayar), yürüme
## en hızlı <= 2,0
const KOS_HIZ_EN := 0.55
const YURU_HIZ_EN := 2.0

var _hata := 0
var _say := 0


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.position = Vector3(0, 3, 12)
	var modeller: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("model="):
			modeller = Array(a.substr(6).split(","))
	if modeller.is_empty():
		for f in DirAccess.get_files_at("res://assets/models/g/kadro"):
			var ad := f.trim_suffix(".import")
			if ad.ends_with(".glb") and not ad.trim_suffix(".glb") in modeller:
				modeller.append(ad.trim_suffix(".glb"))
		modeller.sort()
	var i := 0
	while i < modeller.size():
		var grup: Array = []
		for j in range(i, mini(i + TOPLU, modeller.size())):
			var p := Person.new({"coat": Color("6a4a2a")})
			p.set_meta("gderi_model", modeller[j])
			p.set_meta("no_chat", true)
			add_child(p)
			p.position = Vector3(float(j - i) * 1.5 - 5.0, 0, 0)
			grup.append([modeller[j], p])
		for k in 20:
			await get_tree().process_frame
		for e: Array in grup:
			_denetle(str(e[0]), e[1])
			(e[1] as Node).queue_free()
		await get_tree().process_frame
		i += TOPLU
	print("KLIPDONGU SONUC hata=%d model=%d" % [_hata, _say])
	get_tree().quit(1 if _hata > 0 else 0)


func _denetle(ad: String, p: Node3D) -> void:
	var g = p.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("KLIPDONGU %s model yok  HATA" % ad)
		_hata += 1
		return
	_say += 1
	var sc: float = g._dunya_olcek()
	var vw: float = g._v_walk * sc
	var vr: float = g._v_run * sc
	var neden: Array = []
	if vw < V_WALK.x or vw > V_WALK.y:
		neden.append("v_walk")
	if vr / maxf(vw, 0.01) < ORAN.x or vr / maxf(vw, 0.01) > ORAN.y:
		neden.append("oran")
	# Koşu eşiği (adım 10): giriş eşiği ve çıkış (histerezis) eşiği; eşikte (girişte) koşunun oynatma hızı ve yürümenin
	# en hızlısı denetlenir; çıkış eşiğindeki koşu hızı yalnız yazılır (1,75 histerezisiyle ~0,5: koşudan çıkarken)
	var km: Dictionary = g.get_script().get_script_constant_map()
	var ek := ""
	if km.has("KOSU_GIR"):
		var hb := sc / maxf(float(g.olcek), 0.01)      # g_deri _kosu_mu: kıskaç bebeğin dünya boyuyla ölçekli
		var e_gir := clampf(vw * float(km["KOSU_GIR"]), float(km["KOSU_ESIK_ALT"]) * hb, float(km["KOSU_ESIK_UST"]) * hb)
		var e_cik := e_gir * float(km["KOSU_CIK"]) / float(km["KOSU_GIR"])      # g_deri _kosu_mu: çıkış girişle ölçekli
		ek += " esik=%.2f/%.2f kos_hiz=%.2f/%.2f yuru_hiz=%.2f" % [e_gir, e_cik, e_gir / maxf(vr, 0.01),
			e_cik / maxf(vr, 0.01), e_gir / maxf(vw, 0.01)]
		if e_gir / maxf(vr, 0.01) < KOS_HIZ_EN or e_gir / maxf(vw, 0.01) > YURU_HIZ_EN + 0.001:
			neden.append("esik")
	for an_ad in ["walk", "run"]:
		var o := _dikis(g, an_ad)
		ek += " %s len=%.4f hip=%.3f dikis=%.2f@%.2f ic=%.2f" % [an_ad, o[0], o[1], o[2], o[3], o[4]]
		if o[1] > HIP_EN:
			neden.append(an_ad + "_hip")
		if o[2] > DIKIS_EN:
			neden.append(an_ad + "_dikis")
	if not neden.is_empty():
		_hata += 1
	print("KLIPDONGU %s v_walk=%.2f v_run=%.2f oran=%.2f%s%s" % [ad, vw, vr, vr / maxf(vw, 0.01), ek,
		"" if neden.is_empty() else "  HATA " + ",".join(neden)])


## [uzunluk, Hip ilk→son yatay kayması (model birimi), dikiş oranı, en büyük adımın klip zamanı (sn; dikişte ~0 ya da
## ~uzunluk), dikişten 2 kare uzaktaki en büyük adım / ortanca (klibin kendi tepesi)]; GDeri'nin kendi oynatıcısında,
## eşzamanlı (kare arası yok)
func _dikis(g, an_ad: String) -> Array:
	var ap: AnimationPlayer = g.ap
	var sk: Skeleton3D = g.skel
	if not ap.has_animation(an_ad):
		return [0.0, 0.0, 0.0, 0.0, 0.0]
	var an := ap.get_animation(an_ad)
	var hip_iz := -1
	for i in an.get_track_count():
		if an.track_get_type(i) == Animation.TYPE_POSITION_3D and str(an.track_get_path(i)).ends_with(":Hip"):
			hip_iz = i
	var kay := 0.0
	if hip_iz >= 0 and an.track_get_key_count(hip_iz) >= 2:
		# İz Hip'in ebeveyni (Root, z yukarı) uzayında: iskelet uzayına çevrilip yatay bileşen alınır
		var d: Vector3 = an.track_get_key_value(hip_iz, an.track_get_key_count(hip_iz) - 1) - an.track_get_key_value(hip_iz, 0)
		var par := sk.get_bone_parent(sk.find_bone("Hip"))
		if par >= 0:
			d = sk.get_bone_global_rest(par).basis * d
		kay = Vector2(d.x, d.z).length()
	var ss := ap.speed_scale
	ap.speed_scale = 1.0
	ap.play(an_ad)
	var hip: int = sk.find_bone("Hip")
	var el := [sk.find_bone("L_Hand"), sk.find_bone("R_Hand"), sk.find_bone("L_Forearm"), sk.find_bone("R_Forearm")]
	var dt := 1.0 / 60.0
	var n := int(an.length * 3.0 / dt)
	var onceki: Array = []
	var adim: Array = []
	var en := 0.0
	var en_t := 0.0
	var ic := 0.0
	var t := 0.37
	for s in n:
		ap.seek(fmod(t, an.length), true)
		t += dt
		var h := sk.get_bone_global_pose(hip).origin
		var pz: Array = []
		for b in el:
			pz.append(sk.get_bone_global_pose(b).origin - h)
		if not onceki.is_empty():
			var m := 0.0
			for i in pz.size():
				m = maxf(m, ((pz[i] as Vector3) - (onceki[i] as Vector3)).length())
			adim.append(m)
			var tt := fmod(t - dt, an.length)
			if m > en:
				en = m
				en_t = tt
			if tt > dt * 2.5 and tt < an.length - dt * 1.5:
				ic = maxf(ic, m)
		onceki = pz
	ap.speed_scale = ss
	adim.sort()
	var med: float = adim[adim.size() / 2]
	return [an.length, kay, adim[adim.size() - 1] / maxf(med, 1e-6), en_t, ic / maxf(med, 1e-6)]
