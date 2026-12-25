class_name ItemFates
## Eşyaların Akıbeti (docs/BRANCHING_V2.md §2.3): garajdan çıkan çantanın her eşyası nereye gitti. Defterden
## (GameState.item_log) okunur: her şerit, her avuç, kime verildiği; sonunda 2026'da kimsenin fark etmediği bir iz.
## Final (Bölüm 15) kâğıt olarak gösterir.


## Garajdan çıkan çanta, sonra kazanılanlar ve cebe girenler (sıra korunur).
static func items() -> Array:
	var out: Array = []
	for id in GameState.flags.get("start_bag", []):
		if not id in out:
			out.append(id)
	for r in GameState.item_log():
		if not r[0] in out:
			out.append(r[0])
	for id in GameState.bag:
		if not id in out:
			out.append(id)
	return out


## Eşyanın yolculuğu: {"steps": [kullanım...], "end": "kept"|"given"|"empty"|"lost", "last": son kullanım}
static func journey(item: String) -> Dictionary:
	var steps: Array = []
	var last_kind := ""
	for r in GameState.item_log():
		if r[0] != item:
			continue
		var kind: String = r[3]
		# Kazanılan da bir adım: cebe giren fes ("Haliç'te bulundu"), kapıda geri verilen küp, yaralı Giustiniani'nin
		# avucundan dönen çakmak. Son adım 2026 izini seçer.
		if kind in ["spend", "give", "use", "lose", "gain"]:
			steps.append(str(r[1]))
		if kind != "gain":
			last_kind = kind
		else:
			last_kind = ""
	var end := "kept"
	if not GameState.holds(item):
		if GameState.given_to(item) != "":
			end = "given"
		elif last_kind == "lose":
			end = "lost"
		else:
			end = "empty"
	return {"steps": steps, "end": end, "last": steps[-1] if not steps.is_empty() else ""}


## Bir eşyanın satırı: "Koli Bandı — Hasan ile Hüseyin... → Urban'ın topunun çatlağı → ... (bitti)"
## masada: 15'te Tolga'nın masasına koyduğu eşya (trace); onun için "çantada kaldı" yazılmaz.
static func line(item: String, masada := SORULMADI) -> String:
	var j := journey(item)
	var parts: Array = []
	for u in j["steps"]:
		# Aynı yere art arda giden şarjlar tek adım (iki bardak Lütfi'ye: bir kez yazılır)
		var t: String = GameState.use_text(str(u))
		if parts.is_empty() or parts[-1] != t:
			parts.append(t)
	var body: String = " → ".join(parts) if not parts.is_empty() else String(TranslationServer.translate("FATE_UNUSED"))
	if masada == item and j["end"] == "kept":
		return "%s — %s" % [TranslationServer.translate(Items.name_key(item)), body]
	# Cepte duran (Misafir İzni, yedek fes) "çantada" değil "cebinde" kalır
	var end_key := "FATE_END_POCKET" if j["end"] == "kept" and GameState.in_pocket(item) else "FATE_END_" + str(j["end"]).to_upper()
	return "%s — %s%s" % [TranslationServer.translate(Items.name_key(item)), body, TranslationServer.translate(end_key)]


## Eşyayı 2026'da Tolga'nın yanında gösteren izler (FATE26_<ad>): Tolga dönmediyse yazılmaz.
const IZ_TOLGA := ["CHICKPEAS_KEPT", "COLOGNE_KEPT", "CUBE_KEPT", "PHONE_KEPT", "BOOK_KEPT", "LIGHTER_KEPT",
	"LIGHTER_GIUST_BACK_26", "GUEST_PASS_KEPT", "GUEST_PASS_PASS_25", "GUEST_PASS_PASS_39O"]
## Garajda, Hikmet'in elinde gösterenler: eşyayı oraya Tolga getirir, Hikmet kullanır; biri dönmediyse yazılmaz.
const IZ_GARAJ := ["TAPE_KEPT", "THERMOS_KEPT", "THERMOS_THERMOS_BACK_9", "POWERBANK_KEPT", "SELFIE_KEPT", "SPARE_FEZ_KEPT"]

## Eşyanın Tolga'nın cebinde, çantasında, cüzdanında ya da başka bir yerde olduğunu söyleyenler: masasına koyduysa yazılmaz.
const IZ_UZAKTA := ["CHICKPEAS_KEPT", "COLOGNE_KEPT", "LIGHTER_KEPT", "LIGHTER_GIUST_BACK_26", "GUEST_PASS_KEPT", "GUEST_PASS_PASS_25",
	"GUEST_PASS_PASS_39O", "TEZKIRE_KEPT"]
## Masaya konacak eşya sorulmadı (Tolga pazartesi masasında değil). "" = soruldu, hiçbirini koymadı.
const SORULMADI := "?"


## 2026'daki iz: önce son kullanıma özgü, yoksa akıbete göre ("" = yok). tolga, hikmet: 2026'ya döndüler mi.
## masada: 15'te oyuncunun Tolga'nın masasına koyduğu eşya. İz onu başka yerde gösteremez, konmayan küp de masada olamaz.
static func trace(item: String, tolga := true, hikmet := true, masada := SORULMADI) -> String:
	var j := journey(item)
	var up := item.to_upper()
	for k in ["FATE26_%s_%s" % [up, str(j["last"]).to_upper()], "FATE26_%s_%s" % [up, str(j["end"]).to_upper()]]:
		if j["last"] == "" and k.ends_with("_"):
			continue
		var iz: String = k.trim_prefix("FATE26_")
		if (not tolga and iz in IZ_TOLGA) or (not (tolga and hikmet) and iz in IZ_GARAJ):
			continue
		if (masada == item and (iz in IZ_GARAJ or iz in IZ_UZAKTA)) or (iz == "CUBE_KEPT" and not masada in [item, SORULMADI]):
			continue
		if TranslationServer.translate(k) != k:
			return TranslationServer.translate(k)
	if masada == item:
		return String(TranslationServer.translate("UI_CH15_HATIRA_KART")) % TranslationServer.translate(Items.name_key(item))
	return ""


## Bölüm 15'in kâğıdı için satırlar ([metin, boyut, renk, tür]). tolga, hikmet, masada: bkz. trace.
static func rows(tolga := true, hikmet := true, masada := SORULMADI) -> Array:
	var out: Array = [["UI_FATES_TITLE", 26, Color("2a2420"), "title"], ["UI_FATES_SUB", 14, Color("5a4a3a"), "rule"]]
	for id in items():
		out.append([line(id, masada), 16, Color("2a2420"), ""])
		var t := trace(id, tolga, hikmet, masada)
		if t != "":
			out.append(["   2026 · " + t, 14, Color("6a4a2a"), ""])
	return out
