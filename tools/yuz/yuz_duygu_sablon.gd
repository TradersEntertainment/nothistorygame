extends RefCounted
## G31 YÜZ DUYGU TABLOSU — ÜRETİLDİ: tools/yuz/duygu_pisir.py (şablon tools/yuz/yuz_duygu_sablon.gd). Elle düzenlemeyin.
## SATIR: replik anahtarı → duygu (Rig.MOODS adları). Kaynak: önemli sahneler (elle), VOICE_MAP ton_elle, INLINE.json
## duygu etiketleri. Rig.mood'un (sahne notu + noktalama) ÜSTÜNE yazar.
## Sahne kipi (hedef 4c): konuşma yokken herkesin varsayılan yüzü. Bölüm dosyası + durum değişkeni (hücum, alarm).

## Kip → ifade ağırlıkları (g_deri_yuz IFADE adları)
const KIP := {
	"": {},
	"rahat": {},                                   # ara ara gülümseme (g_deri_yuz)
	"gergin": {"kas_cat": 0.25},                   # kuşatma: kararlı, kaş hafif çatık
	"savas": {"kas_cat": 0.55, "uzgun": 0.1},      # hücum/alarm: gergin, ağız sıkık
	"yas": {"uzgun": 0.5, "kas_kalk": 0.1},        # kayıp, ölüm
	"korku": {"kas_kalk": 0.5, "uzgun": 0.15},     # kaçış
	"zafer": {"gulumse": 0.5},
}
## Bölüm betiği → kip
const BOLUM := {
	"chapter0.gd": "rahat", "chapter1.gd": "rahat", "chapter5.gd": "rahat", "chapter8.gd": "rahat", "chapter13.gd": "rahat",
	"chapter3.gd": "rahat", "chapter7.gd": "rahat", "chapter11.gd": "", "chapter14.gd": "rahat", "chapter15.gd": "rahat",
	"chapter2.gd": "korku", "chapter4.gd": "", "chapter6.gd": "rahat", "chapter9.gd": "", "chapter12.gd": "",
	"chapter17.gd": "gergin", "chapter17o.gd": "gergin", "chapter18.gd": "gergin", "chapter18b.gd": "gergin",
	"chapter19.gd": "gergin", "chapter19o.gd": "gergin", "chapter20.gd": "gergin", "chapter20o.gd": "gergin",
	"chapter21.gd": "gergin", "chapter21o.gd": "gergin", "chapter22.gd": "gergin", "chapter22o.gd": "gergin",
	"chapter23.gd": "gergin", "chapter24.gd": "gergin", "chapter24o.gd": "gergin", "chapter25.gd": "yas",
	"chapter26.gd": "savas", "chapter26o.gd": "savas", "chapter27.gd": "yas", "chapter28o.gd": "gergin",
	"chapter29.gd": "gergin", "chapter29o.gd": "gergin", "chapter30.gd": "savas", "chapter30o.gd": "savas",
	"chapter31o.gd": "yas", "chapter37o.gd": "savas", "chapter36b.gd": "savas", "chapter41o.gd": "gergin",
	"chapter42b.gd": "gergin", "chapter43o.gd": "gergin", "chapter44b.gd": "korku",
}
## Bu durum değişkenlerinden biri doğruysa (ya da sahnede görünür bir Assault varsa) kip "savas" (hücum anı)
const SAVAS_DEGISKEN := ["assault", "_alarm_on"]
const SATIR := {
#SATIRLAR#
}


static func satir(anahtar: String) -> String:
	if anahtar == "":
		return ""
	var d: String = SATIR.get(anahtar, "")
	if d == "" and "@" in anahtar:
		d = SATIR.get(anahtar.get_slice("@", 0), "")
	return d


## Bölümün varsayılan kipi: önce sahnenin kendi bilgisi (veri/bolum_bilgisi.gd "kip"), sonra BOLUM
static func bolum_kipi(sahne: Node, betik: String) -> String:
	var b := preload("res://scripts/veri/bolum_bilgisi.gd")
	var yedek: String = BOLUM.get(betik, "")
	return str(b.sahneden(sahne, "kip", yedek) if sahne != null else b.yoldan(betik, "kip", yedek))


static func sahne_kipi(n: Node) -> String:
	if n == null or not n.is_inside_tree():
		return ""
	var sc := n.get_tree().current_scene
	if sc == null or sc.get_script() == null:
		return ""
	var kip := bolum_kipi(sc, str(sc.get_script().resource_path.get_file()))
	for v in SAVAS_DEGISKEN:
		var x = sc.get(v)
		if (x is bool and x) or (x is Node3D and is_instance_valid(x) and (x as Node3D).is_inside_tree() and (x as Node3D).visible):
			return "savas"
	# ölü/yaralı ya da kaçan kişi
	if n.has_meta("yigilma"):
		return "yas"
	return kip


## Replik metninden ünlü dizisi (Türkçe a e ı i o ö u ü; İngilizce yaklaşık y dahil). Sözcük arası " " (kısa duruş).
static func unluler(metin: String) -> PackedStringArray:
	var t := RegEx.create_from_string("\\([^)]*\\)|\\[[^\\]]*\\]").sub(metin, "", true).to_lower()
	var out := PackedStringArray()
	var onceki_bos := true
	for ch in t:
		if ch in "aeıioöuüâîûy":
			var c := ch
			if c == "â":
				c = "a"
			elif c == "î" or c == "y":
				c = "i"
			elif c == "û":
				c = "u"
			out.append(c)
			onceki_bos = false
		elif ch in " ,.;:!?…-—\n" and not onceki_bos:
			if ch in ",.;:!?…—":
				out.append(" ")
			onceki_bos = true
	return out
