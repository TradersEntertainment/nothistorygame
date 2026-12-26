extends RefCounted
## SÖZE BAĞLI OLAY: sözün içindeki "(çarpışırlar)" gibi bir yer ekrana yazılınca döner. Ses yenilenip kısalsa da hareket sözden önce ya da
## sonra kalmaz; sabit bekleme yerine geçer.
##   await Yonerge.bekle(hud, "D10O_G_ENVOY", "(")      # söz henüz başlamadıysa başlamasını da bekler; oyuncu sözü geçerse hemen döner
##   await get_tree().create_timer(Yonerge.sure(hud, "ANAHTAR")).timeout      # seslendirilmiş sözün gerçek boyu (sn)
## Ayarlar: isaret (aranan yazı, her dilde bulunan: "(", "...", "!"), en_cok (sn: bulunmazsa da olay oynar)


static func bekle(hud: Node, anahtar: String, isaret := "(", en_cok := 7.0) -> void:
	if Stage.fast() or not is_instance_valid(hud):
		return
	var t := 0.0
	var basladi := false
	var ag := hud.get_tree()
	while t < en_cok and is_instance_valid(hud) and hud.is_inside_tree():
		var bu: bool = String(hud.simdiki.get("anahtar", "")) in [anahtar, GameState.line_variant(anahtar)]
		if bu:
			basladi = true
			var y: String = hud._sub_text.text
			var i := y.find(isaret)
			if i >= 0 and hud._sub_text.visible_ratio * y.length() > float(i):
				return
		elif basladi:
			return      # söz bitti, sıradaki başladı
		await ag.process_frame
		if not ag.paused:
			t += hud.get_process_delta_time()


static func sure(hud: Node, anahtar: String, sessizde := 3.0) -> float:
	var s: AudioStream = hud.voice_stream(GameState.line_variant(anahtar))
	return GameState.voice_len(s) if s != null else sessizde
