extends RefCounted
## OYUNCUNUN SAĞ ELİ BİR NOKTAYA UZANIR VE GERİ GELİR (raftan alma, düğmeye basma, takma): kol omuzdan uzanır, dönüşte kendi
## dinlenme açısına gelir (saklandığı eğik açıyla dönünce dirsek kameranın önüne çıkıp ekranı kapatıyordu). Beklemez.
## Kurulum: SagUzan.uzan(oyuncu, dunya_noktasi, {"dur": 0.3})
## Ayarlar (AYAR): git, dur, don (sn: varış, bekleme, dönüş); en (nokta ne kadar ötede olursa olsun elin uzanış aralığı, m). class_name YOK.

const AYAR := {"git": 0.26, "dur": 0.08, "don": 0.40, "en": Vector2(0.45, 0.70)}
const PARMAK := 0.12                     # avuç, noktanın bu kadar berisinde durur
const YAN := Vector2(-0.12, 0.30)        # elin kadrajdaki sınırları (kamera uzayı)
const BOY := Vector2(-0.30, 0.08)


static func uzan(oyuncu: Player, p: Vector3, ayar := {}) -> void:
	if Stage.fast() or oyuncu.hand == null or not oyuncu.hand.visible:
		return
	var a := AYAR.merged(ayar, true)
	var en: Vector2 = a.en
	var l := oyuncu.camera.to_local(p)
	l = l.normalized() * clampf(l.length() - PARMAK, en.x, en.y)
	l = Vector3(clampf(l.x, YAN.x, YAN.y), clampf(l.y, BOY.x, BOY.y), l.z)
	if oyuncu._hand_tween and oyuncu._hand_tween.is_running():
		oyuncu._hand_tween.kill()
	var durus := Quaternion.from_euler(oyuncu._hand_rot_base * (PI / 180.0))
	var tw := oyuncu.create_tween()
	oyuncu._hand_tween = tw
	# Kol sağ omuzdan uzanır: el sola giderken dirsek de sola kayıp kolluk ekranı boydan boya kesiyordu
	var q: Quaternion = oyuncu._sag_q(l)
	tw.tween_property(oyuncu.hand, "position", l, a.git).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(oyuncu.hand, "quaternion", q, float(a.git) * 0.77)
	tw.tween_interval(a.dur)
	tw.tween_property(oyuncu.hand, "position", oyuncu._hand_base, a.don).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(oyuncu.hand, "quaternion", durus, a.don)
