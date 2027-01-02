extends RefCounted
## OYUNCUNUN SAĞ ELİ BİR NOKTAYA UZANIR VE GERİ GELİR (raftan alma, düğmeye basma, takma): kol omuzdan uzanır, dönüşte kendi
## dinlenme açısına gelir (saklandığı eğik açıyla dönünce dirsek kameranın önüne çıkıp ekranı kapatıyordu). Beklemez.
## Kurulum: SagUzan.uzan(oyuncu, dunya_noktasi, {"dur": 0.3})
##   SagUzan.tasi(oyuncu, esya, yerel_nokta, 0.86)      # giden eşyayı elinde götürür: el önce (git sn) eşyaya varır, sonra onunla gider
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


const ELDE := Vector3(-0.01, 0.03, -0.09)      # elin düğümünden avucun önüne (kamera uzayı; cantaya.gd'deki)
const TASI_YAN := Vector2(-0.24, 0.34)         # taşırken sol koldaki sepete dek gider
const TASI_BOY := Vector2(-0.34, 0.12)

## Eşyanın nokta'sı (n'nin yerelinde) sn boyunca avuçta: eşya tek başına uçuyor, el o sırada başka yere uzanıp dönüyordu.
## Eşyayı götüren çağırandır; el onu izler. Eşya silinirse el olduğu yerden döner
static func tasi(oyuncu: Player, n: Node3D, nokta: Vector3, sn: float, ayar := {}) -> void:
	if Stage.fast() or oyuncu.hand == null or not oyuncu.hand.visible:
		return
	var a := AYAR.merged(ayar, true)
	var en: Vector2 = a.en
	if oyuncu._hand_tween and oyuncu._hand_tween.is_running():
		oyuncu._hand_tween.kill()
	var el := oyuncu.hand
	var p0 := el.position
	var q0 := el.quaternion
	var iz: WeakRef = weakref(n)
	var tw := oyuncu.create_tween()
	oyuncu._hand_tween = tw
	tw.tween_method(func(t: float) -> void:
		var e := iz.get_ref() as Node3D
		if e == null or not e.is_inside_tree():
			return
		var l := oyuncu.camera.to_local(e.to_global(nokta)) - ELDE
		l = l.normalized() * clampf(l.length(), en.x, en.y)
		l = Vector3(clampf(l.x, TASI_YAN.x, TASI_YAN.y), clampf(l.y, TASI_BOY.x, TASI_BOY.y), l.z)
		var w := smoothstep(0.0, 1.0, minf(1.0, t / float(a.git)))
		el.position = p0.lerp(l, w)
		el.quaternion = q0.slerp(oyuncu._sag_q(el.position), w), 0.0, sn, sn)
	tw.tween_property(el, "position", oyuncu._hand_base, a.don).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(el, "quaternion", Quaternion.from_euler(oyuncu._hand_rot_base * (PI / 180.0)), a.don)
