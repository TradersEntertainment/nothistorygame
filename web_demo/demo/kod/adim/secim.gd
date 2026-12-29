extends RefCounted
## ADIM secim: iki yol; seçilen ad tanımdaki "kayit" alanına yazılır, sonraki adımlar ona bakar. Yolun "is"i: sar (E basılı, elle yapılır) ya da boş.

var d: Demo
var t: Top


func hazirla(p: Demo, ad: Dictionary) -> void:
	if p.durum.get(ad["kayit"]) != "yetismedi":
		return
	var c := p.kopru.param("care", "bant")
	p.durum[ad["kayit"]] = c
	if c == "bant":
		p.top.bant_sar(3)


func kos(p: Demo, a: Dictionary) -> void:
	d = p
	t = d.top
	var adlar: Array = a["yollar"].keys()
	var ler: Array = []
	for k: String in adlar:
		ler.append(Tanim.s(a["yollar"][k]["yazi"]).trim_prefix("(").trim_suffix(")"))
	d.gos.hedef("")
	d.gos.secim(ler)
	d.gos.ipucu(Tanim.s("D_SEC"))
	d.kare_sonra("secim", 0.5)
	var i := 0
	var birik := 0.0
	var sn := 0.0
	while true:
		await d.kare_bekle()
		sn += d.dt
		birik += d.girdi.bakis.x
		if absf(birik) > 90.0:
			i = clampi(i + (1 if birik > 0.0 else -1), 0, adlar.size() - 1)
			birik = 0.0
			d.gos.secili(i)
		if absf(d.girdi.yon.x) > 0.5:
			i = adlar.size() - 1 if d.girdi.yon.x > 0.0 else 0
			d.gos.secili(i)
		d.istek = {"sec": adlar, "secili": i}
		if d.girdi.basildi("sec1"):
			i = 0
			break
		if d.girdi.basildi("sec2"):
			i = 1
			break
		if sn > 0.4 and d.girdi.yap():
			break
	d.istek = {}
	d.gos.secim([])
	d.gos.ipucu("")
	d.ses.cal("sec", -6.0)
	var ad: String = adlar[i]
	var y: Dictionary = a["yollar"][ad]
	d.durum[a["kayit"]] = ad
	print("OLC SECIM ", ad)
	d.soz.de(y.get("once_soz", []))
	if y.get("is", "") == "sar":
		await _sar()
	d.soz.de(y.get("soz", []))
	await d.bekle(0.5)
	await d.soz.bitsin()


## Koli bandını elle sarar: E basılı, üç kat; sonra usta yanına gelip vurur, dinler
func _sar() -> void:
	d.oyuncu.el.al("bant")
	d.gos.ipucu(Tanim.s("D_SAR"))
	var u: Figuran = d.kisiler.get("urban")
	if u:      # usta namlunun başına gelir: sözü uzaktan söylemez
		u.yuru(d.saha.nokta("catlak_yani"))
	var ilk := 0.0
	var kat := 0
	while ilk < 1.0:
		await d.kare_bekle()
		d.istek = {"basili": true}
		var bas := d.girdi.yap_basili()
		if bas:
			ilk += d.dt / 2.6
			d.oyuncu.el.it(Vector3(sin(ilk * 40.0) * 0.05, cos(ilk * 40.0) * 0.05, -0.08))
		d.gos.ilerleme = ilk
		var k := int(ilk * 3.0 + 0.35)
		if k > kat:
			kat = k
			t.bant_sar(kat)
			d.ses.cal("bant", -1.0)
			d.efekt.buhar(t.catlak_yeri(), 0.5)
			if kat == 2:
				d.kare("bant_sarma")
	d.istek = {}
	t.bant_sar(3)
	d.gos.ilerleme = -1.0
	d.gos.ipucu("")
	d.el_birak()
	d.kare_sonra("bant_bitti", 0.4)
	var bek := 0.0
	while (d.soz.suruyor() or (u and u.yuruyor())) and bek < 9.0:
		await d.kare_bekle()
		bek += d.dt
	if u:
		u.bak(t.catlak_yeri())
		await d.bekle(0.35)
		for i in 3:
			d.ses.cal("demir_kucuk", -2.0, 0.9 + i * 0.06, t.catlak_yeri())
			await d.bekle(0.32)
		d.kare("bant_usta")
		u.yerine(d.saha.nokta("top"))
