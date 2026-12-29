class_name PortraitLooks
## Konuşma kartının stüdyo portresi (PortraitStudio) için her konuşmacının görünüşü: oyunda onu kuran sahnedeki
## Person tanımıyla aynı (yüz, kıyafet, başlık, sakal). Konuşan sahnede değilse (telsiz, uzak ses, oyuncunun kendisi)
## kart bu görünüşle kurulan canlı bir kafayı gösterir: ağzı sesle oynar, göz kırpar. Eski düz çizimlerin yerine.
## Değişen görünüşler (Tolga'nın fesi, kaftanı, isi; Hüseyin'in fesi) look() içinde duruma göre seçilir.

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
## kind: "person" (Person.new(p)), "hikmet" (Hikmet sınıfı), "chicken" (Sinerji), "radio" (telsiz/hoparlör: kafa yok,
## konuşan cihaz)
const Konusmacilar := preload("res://scripts/veri/konusmacilar.gd")
static var LOOKS := Konusmacilar.alan("gorunus")

## Hem Bizans hem Osmanlı tarafında konuşan genel askerler/halk: sahneye göre giyinir
const SIDED := {
	"SPK_SOLDIER": [{"coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hat": "helm", "mustache": true, "beard": true, "skin": Color("d9a07a")},
		{"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("c89070")}],
	"SPK_SAILOR": [{"coat": Color("3a4a6a"), "pants": Color("2a2226"), "hat": "none", "beard": true, "hair": Color("3a2a1e"), "skin": Color("dcae88")},
		{"coat": Color("7a4a3a"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "skin": Color("d9a07a")}],
	"SPK_SAILOR2": [{"coat": Color("4a4a5a"), "pants": Color("2a2226"), "hat": "none", "beard": true, "mustache": true, "hair": Color("b0b0a8"), "skin": Color("dcae88")},
		{"coat": Color("6a5040"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": true, "hair": Color("b0b0a8"), "skin": Color("c08868")}],
}

## Kafa yerine konuşan cihaz: telsiz (Büro), radyo (garaj), minibüsün hoparlörü
const DEVICES := {"SPK_RADIO": "radio", "SPK_BUREAU_RADIO": "radio", "SPK_VAN": "loudspeaker"}

## Osmanlı tarafındaki sahneler (adı "o" ile bitenlerden başka): otağ kapısı, ziyafet, top dökümü, huzur, köprü
const OTTOMAN_SCENES := ["chapter9", "chapter10", "chapter10b", "chapter10z", "chapter12", "chapter16", "chapter18"]


## Konuşmacının görünüşü: {"kind": ..., "p": Person tanımı, "sig": önbellek imzası}. Bilinmeyen konuşmacı: anahtarın
## tohumundan rastgele bir yüz, sahnenin tarafına göre giysi (yine de canlı kafa; eski çizime dönülmez).
## uzakta: konuşan bu sahnede değil, telsizde (Tolga 1453'te konuşuyorsa kılığı oyuncunun değil kendi kılığıdır)
static func look(speaker_key: String, uzakta := false) -> Dictionary:
	if DEVICES.has(speaker_key):
		return {"kind": DEVICES[speaker_key], "p": {}, "sig": speaker_key}
	if speaker_key == "SPK_SINERJI":
		return {"kind": "chicken", "p": {}, "sig": speaker_key}
	if speaker_key == "SPK_HIKMET":
		return {"kind": "hikmet", "p": {}, "sig": speaker_key}
	if speaker_key == "SPK_TOLGA":
		return _tolga(uzakta)
	var p: Dictionary
	if LOOKS.has(speaker_key):
		p = (LOOKS[speaker_key] as Dictionary).duplicate()
	elif SIDED.has(speaker_key):
		p = ((SIDED[speaker_key] as Array)[1 if ottoman_here() else 0] as Dictionary).duplicate()
	else:
		p = _generic(speaker_key)
	if speaker_key == "SPK_HUSEYIN":
		p["hat"] = Soldier.huseyin_hat()
	elif speaker_key == "SPK_NIHAT" and str(GameState.flags.get("nihat_fate", "")) == "N3":
		p["hat"] = "none"             # Yeni Model: fötr yok
	return {"kind": "person", "p": p, "sig": speaker_key + str(p.get("hat", ""))}


## Tolga: oyuncunun o anki hâli (fes, kaftan, is; Player._me_person ile aynı). Fes ve kaftan HUD'dan: 2026 sahnelerinde
## "fez" bayrağı açık olsa da başta fes yoktur, kaftan dolaptadır. Oynanan karakter Tolga değilse (Nihat'la oynanan
## bölümler) de aynı. Telsizdeki Tolga 1453'tedir: oyuncu Hikmet'ken (3, 5, 8) HUD'da fes yok, "fes hâlâ başımda" diyen Tolga
## kartta fessizdi; fes ve kaftan o zaman bayraktan okunur.
static func _tolga(uzakta := false) -> Dictionary:
	var f := GameState.flags
	var tree := Engine.get_main_loop() as SceneTree
	var hud: Hud = tree.get_first_node_in_group("hud") as Hud if tree else null
	# Pijamalıyken (Bölüm 1'in başı) kartta ceketli duruyordu, aynada pijamalı
	var pl := tree.get_first_node_in_group("player") as Player if tree and not uzakta else null
	if pl != null and pl.pyjama and pl.hand_style == "tolga":
		return {"kind": "person", "p": {"face": "tolga", "coat": Player.PJ_SLEEVE, "pants": Player.PJ_SLEEVE, "skin": Color("e6ad88"),
			"hat": "none", "hair": Color("2a1e14"), "hair_style": "messy", "pyjama": true}, "sig": "SPK_TOLGApijama"}
	var fez: bool = hud.tolga_wears_fez() if hud and not uzakta else bool(f.get("fez", true))
	var kaftan: bool = hud.tolga_wears_kaftan() if hud and not uzakta else bool(f.get("has_kaftan", false))
	var p := {"face": "tolga", "coat": Color("7a3a2a") if kaftan else Color("23262d"), "pants": Color("23262d"),
		"skin": Color("e6ad88"), "hat": "fez" if fez else "none", "hair": Color("2a1e14")}
	if kaftan:
		p["robe"] = Color("8a3a2a")
	return {"kind": "person", "p": p, "sig": "SPK_TOLGA%s%s" % [p["hat"], "k" if kaftan else ""]}


## Sahne Osmanlı tarafında mı (genel asker ve denizcilerin giysisi): "...o" bölümleri, ordugâh bölümleri, 4a/6a/7a
## dalları; iki taraflı kuşatma bölümlerinde (23, 25, 27) tanığın tarafı.
static func ottoman_here() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var sc := tree.current_scene if tree else null
	if sc == null:
		return false
	var nm := sc.scene_file_path.get_file().get_basename()
	if nm.ends_with("o") or nm in OTTOMAN_SCENES:
		return true
	var br = sc.get("branch")
	if br is String and (br as String).ends_with("a") and nm in ["chapter4", "chapter6", "chapter7"]:
		return true
	if nm in ["chapter23", "chapter25", "chapter27"]:
		return BolumSirasi.side() == "O"
	return false


## Tanımı olmayan konuşmacı: anahtarın tohumundan yüz ve giysi (sahnenin tarafına göre başlık)
static func _generic(speaker_key: String) -> Dictionary:
	var h := absi(hash(speaker_key))
	var coats := [Color("6a5040"), Color("4a5a6a"), Color("7a3a2e"), Color("5a6a4a"), Color("6a4a5a")]
	var p := {"face": CharKit.random_face(h), "coat": coats[h % coats.size()], "pants": Color("3a3028"),
		"mustache": h % 2 == 0, "beard": h % 3 == 0}
	p["hat"] = ["bork", "turban"][h % 2] if ottoman_here() else ["helm", "none", "hood"][h % 3]
	return p
