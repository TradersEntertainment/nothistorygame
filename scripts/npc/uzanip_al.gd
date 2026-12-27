extends RefCounted
## UZANIP AL: kişi dünyada duran bir eşyaya elini uzatır, tutunca eşya sağ eline geçer ve göğüs hizasında gösterilir.
## Kurulum:  await UzanipAl.al(kisi, yerdeki, eldeki, ayar)      yerdeki kalkar; eldeki aynı görünüştür, tutuş yeri kökünde
## Ayarlar:  "nokta" tutulacak yer (yerdeki'nin yerelinde). Kişinin 0,5 m önünde, beliyle omzu arasında olsun: yüz hizasına uzanan
##           tıknaz modelin kolları yüzünün önünde bükülüyor

const YAKIN := 0.12       # el bu kadar yaklaşınca tutmuş sayılır (m)
const GERI := 0.015       # el bu kadar uzaklaşınca kol dönüşe geçmiştir (m)
const EN_COK := 1.3       # yetişemezse bu kadar sonra yine alır (sn)


static func al(kisi: Person, yerdeki: Node3D, eldeki: Node3D, ayar := {}) -> void:
	var hedef := yerdeki.to_global(ayar.get("nokta", Vector3.ZERO))
	Stage.reach(kisi, hedef, 0.2)
	var rg := Handover.rig_of(kisi)
	var t := 0.0
	var en := INF
	while t < (0.05 if Stage.fast() else EN_COK):
		await kisi.get_tree().process_frame
		if not is_instance_valid(kisi):
			return
		t += kisi.get_process_delta_time()
		if rg and rg.elbow_r:
			var u := rg.elbow_r.to_global(Vector3(0, -0.27, 0.01)).distance_to(hedef)
			en = minf(en, u)
			if en < YAKIN and u > en + GERI:      # tuttu ve geri çekiliyor. Daha erken verilirse uzanmanın dönüşü kolu yana indiriyor
				break
	if is_instance_valid(yerdeki):
		yerdeki.queue_free()
	kisi.hold_item(eldeki, false, false)
