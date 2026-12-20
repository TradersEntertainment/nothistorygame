extends Node
## W19 FX-A: satır başı jest planı ölçüsü (sesli satır yolu). Her replik için Rig._jplan_metin'i (HUD'daki gibi metin,
## ses süresi, anahtar) N tohumla kurar; ilk jestin kalkış anını (a0 - JP_HAZIR) ve ilk öbeğin süzgeçte düşüp düşmediğini yazar.
## godot --headless --path . res://tests/_fxa/plan_olc.tscn -- [satirlar=D3_R_13,...] [n=40]
## Çıktı: PO <anahtar> sure=.. kalkis p50/p90/en_az, ilk=<ilk jest 0,6 sn'den önce kalkan tohum payı>, jestsiz=<pay>

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	TranslationServer.set_locale("tr")
	var satirlar := _arg("satirlar", "D3_R_13,D10A_N_01,D3_R_11,D12_N_03,D10A_N_INTRO,D43O_F_01,D43O_F_02,D3_M_05,D12_N_01,D10A_F_2").split(",")
	var n := int(_arg("n", "40"))
	var sahip := Node3D.new()
	add_child(sahip)
	var rig := Rig.new(sahip, {})
	for a in satirlar:
		var yol := Rig._ses_yol(a)
		var bekle := 0
		while Rig._ses_coz_al(yol) == null and bekle < 600:
			await get_tree().process_frame
			bekle += 1
		var akim: AudioStream = load(yol) as AudioStream if ResourceLoader.exists(yol) else null
		var sure := GameState.voice_len(akim) if akim else 3.0
		var metin := TranslationServer.translate(a)
		var kalk: Array = []
		var jestsiz := 0
		var erken := 0
		for i in n:
			seed(1000 + i)
			rig._jplan.clear()
			rig._jvur.clear()
			rig._jart = 0
			rig._jgenel = false
			rig._jilk = 0.3 if Rig._fxa0 else Rig.FXA_ILK
			rig._el_baskin = "l"
			rig._jplan_metin(metin, sure, a if akim else "")
			if rig._jplan.is_empty():
				jestsiz += 1
				continue
			var k := float(rig._jplan[0][0]) - Rig.JP_HAZIR
			kalk.append(k)
			if k < 0.6:
				erken += 1
		kalk.sort()
		var p50 := float(kalk[kalk.size() / 2]) if not kalk.is_empty() else -1.0
		var p90 := float(kalk[int(kalk.size() * 0.9)]) if not kalk.is_empty() else -1.0
		var ses := rig._ses_bilgi(a)
		print("PO %s sure=%.2f ses_bas=%.2f kalkis p50=%.2f p90=%.2f en_az=%.2f erken=%d/%d jestsiz=%d metin=%s" % [a, sure,
				float(ses[0]) if not ses.is_empty() else -1.0, p50, p90, float(kalk[0]) if not kalk.is_empty() else -1.0,
				erken, n, jestsiz, metin.substr(0, 60)])
		if not ses.is_empty():
			print("PO_DURAK %s %s" % [a, str(ses[2]).substr(0, 200)])
	print("PO_BITTI fxa0=%s" % str(Rig._fxa0))
	get_tree().quit()
