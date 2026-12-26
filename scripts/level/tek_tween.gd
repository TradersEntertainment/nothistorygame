extends RefCounted
## Bir düğümün aynı işini iki tween birden yapmasın: yenisi başlayınca eskisi durur (uzun süren eski tween sonda kazanıp kişiyi
## eski yerine geri çekiyordu). Kur: `TekTween.yer(kisi, hedef, 1.2)` ya da `var tw := TekTween.al(dugum, "renk")`; `TekTween.dur(kisi)`.
## Ayar: anahtar (her anahtarın tek tween'i olur, varsayılanı "yer"); yer() yerel konumu, `dunya` ile dünya konumunu sürer.


static func dur(n: Node, anahtar := "yer") -> void:
	var ad := "tek_tween_" + anahtar
	if is_instance_valid(n) and n.has_meta(ad):
		var eski: Variant = n.get_meta(ad)
		if eski is Tween and (eski as Tween).is_valid():
			(eski as Tween).kill()
		n.remove_meta(ad)


static func al(n: Node, anahtar := "yer") -> Tween:
	dur(n, anahtar)
	var tw := n.create_tween()
	n.set_meta("tek_tween_" + anahtar, tw)
	return tw


static func yer(n: Node3D, hedef: Vector3, sure: float, dunya := false) -> Tween:
	var tw := al(n)
	tw.tween_property(n, "global_position" if dunya else "position", hedef, sure).set_trans(Tween.TRANS_SINE)
	return tw
