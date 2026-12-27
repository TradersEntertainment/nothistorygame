extends Node
## Birlik çekirdeği, görüntüsüz: çarpışan ve yürüyen taburlarda askerler birbirinin içine giriyor mu, savaş bitiyor mu, sonuç dengesi ne.
## Koşu: bassiz.sh res://tests/_cevre/birlik_sik_dene.tscn [plan=<dosya.json>]      Ölçü: aynı taraftan iki yaya, yan yana 0,7 m, arka arkaya 0,9 m
## (kısa bir an %15 sıkışabilir). Sonuç: SIKTEST PASS / FAIL [...]

const C := preload("res://scripts/kum/birlik_cekirdek.gd")
const Veri := preload("res://scripts/kum/birlik_veri.gd")
const ESKI := "res://tests/_cevre/_birlik_cekirdek_eski.gd"
const YAN := 0.7
const ARKA := 0.9
const PAY := 0.85          # anlık sıkışma payı
const EN_COK := 0.03       # bundan sıkışık asker oranı (çarpışma boyunca ortalama)
const SAVAS := [["yeniceri", 50, "bizans_muhafiz", 50, true], ["azap", 60, "bizans_muhafiz", 40, true], ["hat_piyade", 60, "hat_piyade", 60, false], ["sipahi", 24, "hat_piyade", 60, true]]      # son: göğüs göğüse gelir mi (tüfekliler yaylımla bitirir)
const EN_UZUN := 3600      # adım (6 dk)

var kusur: Array[String] = []
var _plan := {}
var _cek: GDScript = C
var _ek := ""


func _ready() -> void:
	var yol := ""
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("plan="):
			yol = a.trim_prefix("plan=")
	for s: Array in SAVAS:
		_savas(s)
	if ResourceLoader.exists(ESKI):      # karşılaştırma: çekirdeğin önceki hâli bu adla konursa aynı savaşlar onunla da ölçülür (sonucu etkilemez)
		var k0 := kusur.duplicate()
		_cek = load(ESKI)
		_ek = "|eski"
		for s: Array in SAVAS:
			_savas(s)
		kusur = k0
	if yol != "":
		var f := FileAccess.open(yol, FileAccess.WRITE)
		f.store_string(JSON.stringify(_plan))
		f.close()
	print("SIKTEST ", "PASS" if kusur.is_empty() else "FAIL %s" % [kusur])
	get_tree().quit()


func _savas(s: Array) -> void:
	var ad := "%s-%s%s" % [s[0], s[2], _ek]
	var kazanan := {}
	var sik := 0.0
	var say := 0
	var enk := 9.0
	var bitmeyen := 0
	var sure := 0.0
	var olu := [0, 0]
	var us := 0
	var us_en := 0
	var adim := 0
	for tohum in range(1, 7):
		var c: RefCounted = _cek.new(tohum)
		var a = c.birim_ekle(Veri.tur(s[0]), "a", s[1], Vector2(0, 26), PI)
		var b = c.birim_ekle(Veri.tur(s[2]), "b", s[3], Vector2(0, -26), 0.0)
		var ilk := _olc(c)
		if ilk[0] > 0.0:
			kusur.append("%s dizilirken sikisik %.2f" % [ad, ilk[0]])
		var bitti := false
		while c.tik < EN_UZUN and not bitti:
			var t0 := Time.get_ticks_usec()
			c.adim()
			t0 = Time.get_ticks_usec() - t0
			us += t0
			us_en = maxi(us_en, t0)
			adim += 1
			for o: Array in c.olaylar:
				if o[0] == "bitti":
					bitti = true
					var k := str(o[1])
					kazanan[k] = int(kazanan.get(k, 0)) + 1
			if c.tik % 5 == 0 and a.temas + b.temas > 4:
				var m := _olc(c)
				sik += m[0]
				enk = minf(enk, m[1])
				say += 1
				if tohum == 1 and not _plan.has(ad) and a.temas + b.temas > 14:
					var l := []
					for i in c.n:
						l.append([c.poz[i].x, c.poz[i].y, c.yon[i], c.birim_no[i], c.durum[i]])
					_plan[ad] = l
			if c.denetle() >= 0:
				kusur.append(ad + " bozuk sayi")
				break
		sure += c.tik * C.DT
		if not bitti:
			bitmeyen += 1
		olu[0] += int(s[1]) - a.ayakta
		olu[1] += int(s[3]) - b.ayakta
	var ort := sik / maxf(1.0, say)
	print("SIK %s sikisik=%.3f en_kucuk=%.2f olcum=%d kazanan=%s bitmeyen=%d sure=%.0f olu=%s adim_ms=%.2f en_uzun_ms=%.1f" % [ad, ort, enk, say, kazanan, bitmeyen, sure / 6.0, olu, us / 1000.0 / maxi(adim, 1), us_en / 1000.0])
	if say == 0 and s[4]:
		kusur.append(ad + " carpismadi")
	if ort > EN_COK:
		kusur.append("%s sikisik %.3f" % [ad, ort])
	if bitmeyen > 0:
		kusur.append("%s bitmedi %d" % [ad, bitmeyen])


## [sıkışık asker oranı, en küçük aralık oranı] (oran 1: tam 0,7 × 0,9 m)
func _olc(c: RefCounted) -> Array:
	var kotu := 0
	var top := 0
	var enk := 9.0
	for i in c.n:
		if c.durum[i] == C.OLU or c.durum[i] == C.KAC or c.birimler[c.birim_no[i]].binek:
			continue
		top += 1
		var on := Vector2(sin(c.yon[i]), cos(c.yon[i]))
		var m := 9.0
		for j in c.n:
			if j == i or c.durum[j] == C.OLU or c.durum[j] == C.KAC or c.birimler[c.birim_no[j]].binek:
				continue
			var q: Vector2 = c.poz[i] - c.poz[j]
			if absf(q.x) > 1.0 or absf(q.y) > 1.0:
				continue
			var dost: bool = c.birimler[c.birim_no[i]].taraf == c.birimler[c.birim_no[j]].taraf
			m = minf(m, Vector2(q.dot(Vector2(on.y, -on.x)) / (YAN if dost else ARKA), q.dot(on) / ARKA).length())
		enk = minf(enk, m)
		if m < PAY:
			kotu += 1
	return [float(kotu) / maxf(1.0, top), enk]
