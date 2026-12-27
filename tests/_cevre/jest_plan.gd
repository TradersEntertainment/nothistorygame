extends Node3D
## JEST PLANI DÖKÜMÜ (ekransız): bir repliğin sesinden kurulan jest planını N kez kurar; poz ve el payı, dinlenme payı, en uzun jestsiz ara
## godot --headless res://tests/_cevre/jest_plan.tscn -- [--n=40] [--key=D33O_FZ_02,D12_N_03]
## Yalnız ölçer; oyunda kullanılmaz
var n := 40
var key: Array = ["D33O_FZ_02", "D12_N_03", "D43O_F_02", "D3_M_05"]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="): n = int(a.substr(4))
		elif a.begins_with("--key="): key = Array(a.substr(6).split(","))
	TranslationServer.set_locale("tr")
	GameState.autotest = true
	var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": 5})
	p.set_meta("gderi_model", "firuz")
	add_child(p)
	await _bekle(20)
	for k: String in key:
		var yol := Rig._ses_yol(k)
		var ak: AudioStream = load(yol) if ResourceLoader.exists(yol) else null
		var sure := ak.get_length() if ak != null else 6.0
		while Rig._ses_coz_al(yol) == null:
			await _bekle(1)
		var say := {}
		var el := {"l": 0.0, "r": 0.0, "iki": 0.0}
		var din := 0.0
		var ara := 0.0
		var ornek := ""
		var tekrar := 0
		for i in n:
			var r: Rig = p.rig
			r._jplan.clear()
			r._jvur.clear()
			r._jgec.clear()
			r._jilk = 0.1
			r._jart = 0
			r._jgenel = false
			r._el_baskin = "l"      # oyunda _jplan_kur seçer (çoğunlukla anatomik sağ)
			r._jplan_metin(tr(k), sure, k)
			var t := 0.0
			var top := 0.0
			var gor := {}
			for j: Array in r._jplan:
				var b := minf(float(j[1]), sure)
				say[int(j[2])] = int(say.get(int(j[2]), 0)) + 1
				el[Rig.JEST_EL[int(j[2])]] += b - float(j[0])
				ara = maxf(ara, float(j[0]) - t)
				top += b - float(j[0])
				t = b
				if gor.has(int(j[2])):
					tekrar += 1
				gor[int(j[2])] = true
				if i == 0:
					ornek += " [%.1f-%.1f p%d]" % [j[0], b, j[2]]
			ara = maxf(ara, sure - 0.35 - t)
			din += 1.0 - top / sure
		print("PLAN %s sure=%.1f poz=%s el(l,r,iki)=%.1f,%.1f,%.1f dinlenme=%%%.0f en_uzun_ara=%.2f tekrar=%d ornek=%s" % [k, sure, say, el["l"] / n, el["r"] / n, el["iki"] / n,
				100.0 * din / n, ara, tekrar, ornek])
	print("PLAN BITTI")
	OS.kill(OS.get_process_id())


func _bekle(k: int) -> void:
	for i in k:
		await get_tree().process_frame
