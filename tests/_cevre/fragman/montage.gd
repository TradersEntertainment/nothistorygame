extends Node
## Oynanış fragmanının yöneticisi (bkz. gameplay.gd). Sahne değişse de yaşar (kökün çocuğu).
## Her çekim: bölüm + test botu varyantı + "ne zaman" koşulu (Expression; aşağıdaki yardımcılarla) + süre + başlık.
## Koşul sağlanana dek ekran kara, ses kapalı, zaman SKIP_SPEED katı hızlı; sağlanınca kesme, pencere süresince oyun
## gerçek hızında oynar. Kesim listesi stdout'a: "MONTAGE seg=i in=<kare> out=<kare>".

const SKIP_SPEED := 4.0
const FADE := 0.18

## ch: --chapter değeri (ya da "arena"); v: --autotest varyantı; when: koşul; dur: pencere (sn); lead: koşuldan sonra
## pencere başlamadan beklenen (sn); cap: [TR, EN] üst yazı; wait: koşul için en fazla bekleme (oyun sn)
const CLIPS := [
	{"id": "duel", "ch": "20", "v": "", "when": "on('Duel', 'active')", "lead": 0.6, "dur": 7.0,
		"cap": ["KILIÇ: YÖNÜ OKU, SAVUŞTUR", "READ THE BLADE. PARRY."]},
	{"id": "cannon", "ch": "20o", "v": "", "when": "on('CannonCrew', 'state', 'ball')", "lead": 0.0, "dur": 10.0,
		"cap": ["TOPU KENDİN DOLDUR, KENDİN NİŞANLA", "LOAD IT. AIM IT. FIRE IT."]},
	{"id": "matchlock", "ch": "20", "v": "", "when": "busy('Handgun')", "lead": 0.0, "dur": 7.0,
		"cap": ["FİTİLLİ TÜFEK: BARUT, KURŞUN, HARBİ", "MATCHLOCK: POWDER, BALL, RAMROD"]},
	{"id": "rowing", "ch": "38o", "v": "", "when": "sv('phase') == 'row'", "lead": 4.0, "dur": 6.0,
		"cap": ["HALİÇ'TE KÜREK ÇEK", "ROW ACROSS THE GOLDEN HORN"]},
	{"id": "flight", "ch": "7", "v": "", "when": "flyable()", "lead": 3.0, "dur": 7.0, "drive": "fly", "bot": false, "wait": 1200.0,
		"cap": ["UÇ. GÖRÜNMEZ OL.", "FLY. TURN INVISIBLE."]},
	{"id": "city", "ch": "31o", "v": "", "when": "walking(4.0)", "lead": 0.0, "dur": 6.0,
		"cap": ["1453 İSTANBUL'UNU GEZ", "WALK 1453 CONSTANTINOPLE"]},
	{"id": "arena", "ch": "arena", "v": "osm", "when": "on('Duel', 'active')", "lead": 1.0, "dur": 7.0,
		"cap": ["SONSUZ KUŞATMA: İKİ TARAF", "ENDLESS SIEGE: BOTH SIDES"]},
]

## Hissiyat fragmanı ("-- set=feel"): v0.99.90-93'ün oynanış anları (Blakherna kulesi, ok altında taşıma, yakın atış)
const FEEL_CLIPS := [
	{"id": "sheet", "ch": "19", "v": "", "when": "shown('_sheet_rope') and after(6.0)", "lead": 0.0, "dur": 5.0,
		"cap": ["YELKEN HALATI SENDE", "THE SHEET IS IN YOUR HANDS"]},
	{"id": "ladder_arrows", "ch": "30o", "v": "", "when": "sv('phase') == 'carry'", "lead": 0.8, "dur": 6.0,
		"cap": ["MERDİVENİ TAŞI. OKLAR YAĞIYOR.", "CARRY THE LADDER. ARROWS INCOMING."]},
	{"id": "pole", "ch": "30", "v": "", "when": "sv('phase') == 'ladders' and shown('_pole')", "lead": 0.0, "dur": 5.0,
		"cap": ["MERDİVENİ SURDAN İT", "PUSH THE LADDER OFF THE WALL"]},
	{"id": "wall_duel", "ch": "30o", "v": "", "when": "sv('phase') == 'fight' and on('Duel', 'active')", "lead": 0.6, "dur": 6.5,
		"cap": ["SURDA İLK RAKİP", "FIRST BLADE ON THE WALL"]},
	{"id": "tower_gunner", "ch": "30o", "v": "", "when": "sv('phase') == 'tower' and on('Gunner', 'state', 'aim')", "lead": 0.0, "dur": 5.0,
		"cap": ["TÜFEK DOLU. YANA ATLA.", "HIS GUN IS LOADED. DODGE."]},
	{"id": "wounded", "ch": "30o", "v": "", "when": "sv('carried') == true", "lead": 1.2, "drive": "level", "dur": 6.0,
		"cap": ["YARALIYI OMZUNA AL", "SHOULDER THE WOUNDED"]},
	{"id": "giust_carry", "ch": "26", "v": "", "when": "sv('_carrying_giust') == true", "lead": 0.8, "dur": 6.0, "drive": "level", "wait": 2400.0,
		"cap": ["KOMUTANI SEN TAŞI. SARSMA.", "CARRY THE COMMANDER. DON'T JOLT HIM."]},
	# 7 Blakherna sur yolu düellosu (30): merdiven itmeden sonra (rakip açıkta doğar; 27 Kasım düzeltmesi)
	{"id": "duel30", "ch": "30", "v": "", "when": "sv('phase') == 'duel' and on('Duel', 'active')", "lead": 0.6, "dur": 6.0,
		"wait": 2400.0, "cap": ["SUR YOLUNDA DÜELLO", "DUEL ON THE WALL WALK"]},
]

## Dikey kısalar için konuşmalı kesitler ("-- set=shorts clean"): test botu tempo modunda (seslendirme süresince) oynar,
## pencere ilk replikle açılır (said), son replik bitince (done) tail saniye sonra kapanır. Kanca yazıları cut.py'de.
const SHORT_CLIPS := [
	{"id": "vlad_kasko", "ch": "17", "v": "edirne_policy", "pace": true, "pace_key": "D17E_R_03", "when": "said('D17E_T_POL')",
		"until": "done('D17E_M_POL')", "dur": 50.0, "wait": 4000.0, "tail": 0.8, "cap": ["Kale Kasko", "Castle Cover"]},
	{"id": "giust_kusatma_haric", "ch": "6", "v": "byz", "pace": true, "pace_key": "D6B_T_CAUGHT", "when": "said('D6_GIUST_HELLO')",
		"until": "done('D6B_G_INSURANCE2')", "dur": 40.0, "wait": 3000.0, "tail": 0.25, "cap": ["Kuşatma hariç", "Siege excluded"]},
	{"id": "buro_madde9", "ch": "17", "v": "", "pace": true, "when": "said('D17_N_04')",
		"until": "done('D17_N_06')", "dur": 50.0, "wait": 2000.0, "tail": 0.6, "cap": ["Madde 9", "Clause 9"]},
	{"id": "buro_kamera", "ch": "17", "v": "", "pace": true, "pace_key": "D17_T_05", "when": "said('D17_N_CAM_1')",
		"until": "done('D17_N_CAM_4') or done('D17_N_CAM_4_NOSHOT')", "dur": 40.0, "wait": 2400.0, "tail": 0.25,
		"cap": ["Model Z-0", "Model Z-0"]},
	{"id": "kayik_ters", "ch": "17", "v": "", "pace": true, "pace_key": "D17_N_RULE", "when": "said('D17_TR_01')",
		"until": "done('D17_HINT_ROW')", "dur": 40.0, "wait": 3000.0, "tail": 0.25, "cap": ["Ters oturan kürekçi", "Rowing backwards"]},
	{"id": "hikmet_1977", "ch": "15", "v": "wrong_stay", "pace": true, "pace_key": "D15_Y_T_RADIO", "when": "said('D15_S7_YH_1')",
		"until": "done('D15_S7_T_6')", "dur": 50.0, "wait": 3000.0, "tail": 1.0, "cap": ["1977", "1977"]},
	{"id": "tunel_police", "ch": "10l", "v": "", "pace": true, "pace_key": "D10L_G_MEET_2", "when": "said('D10L_T_POLICY')",
		"until": "done('D10L_G_POLICY')", "dur": 30.0, "wait": 3000.0, "tail": 0.25, "cap": ["İki tünel, tek poliçe", "Two tunnels, one policy"]},
	{"id": "bogaz_gumruk", "ch": "33o", "v": "", "pace": true, "pace_key": "D33O_M_DONE", "when": "said('D33O_FZ_01')",
		"until": "done('D33O_T_05')", "dur": 30.0, "wait": 3000.0, "tail": 0.25, "cap": ["Boğaz gümrüğü", "Bosphorus customs"]},
]

## Hikâye fragmanı ("-- set=story"): komik/merak uyandıran sahneler + birkaç temiz mekanik an. Yazısız kayıt (clean
## + nohud): altyazı ve üst yazı story_cut.py'de ASS ile basılır; oyunun müzik yolu susturulur, kurguda tek parça
## müzik alta yatar. "steps": botsuz çekimlerde oyuncuyu betikten süren zamanlı adımlar (bkz. _steps_tick).
## Adım: {"t": sn (koşul sağlandığı andan), "pos": Vector3 (ışınla), "look": Vector3 (anında bak),
##   "pan": [Vector3, sn] (yumuşak dönüş), "walk": [Vector3, hız çarpanı] (ileri yürü, hedefe bakarak),
##   "do": "ifade" (Expression; ör. "sv('bureau')._fg_seq([...])"), "frozen": bool}
const STORY_CLIPS := [
	# 0 Kanca: soğuk açılış, kare donar, Tolga havada: "Evet. Bu benim."
	{"id": "kanca_bu_benim", "ch": "0", "v": "", "pace": true, "pace_key": "D0_S_ARROWS", "when": "sv('phase') == 'freeze'",
		"lead": 0.0, "until": "done('D0_T_FREEZE_1')", "dur": 14.0, "tail": 0.3, "wait": 600.0, "cap": ["", ""]},
	# 3 Zaman Bürosu bekleme salonu: Napolyon Hitler'e Rusya dersi verir (atışma otomatik testte kapalı: betikten)
	{"id": "buro_atisma", "ch": "3", "v": "", "bot": false, "when": "loose() and after(3.0)", "lead": 0.3, "dur": 14.0,
		"until": "done('BUR_FG_NAP_4')", "tail": 0.5, "drive": "steps", "nohands": true,
		"cap": ["Zaman Bürosu, bekleme salonu", "Time Bureau, waiting room"], "steps": [
			{"t": 0.0, "do": "sv('bureau').set('_amb_on', false)"},
			{"t": 0.0, "do": "sv('bureau').set('_wait_said', true)"},
			{"t": 0.0, "pos": Vector3(-7.4, 0.05, -9.4), "look": Vector3(-4.7, 1.85, -6.9)},
			{"t": 0.0, "do": "_player().camera.set('fov', 46.0)"},
			{"t": 0.4, "do": "sv('bureau')._fg_seq([['nap', 'BUR_FG_NAP_3', 8.0, 'hit'], ['hit', 'BUR_FG_HIT_R', 1.2, 'nap'], ['nap', 'BUR_FG_NAP_4', 0.8, 'hit']])"},
			{"t": 0.0, "on": "said('BUR_FG_HIT_R')", "pan": [Vector3(-8.15, 1.3, -7.95), 0.8]},
		]},
	# Büro: Hitler sırtındaki kâğıdı soruyor, robot stajyer okuyor
	{"id": "buro_robot", "ch": "3", "v": "", "bot": false, "when": "loose() and after(3.0)", "lead": 0.3, "dur": 11.0,
		"until": "done('BUR_AMB_G2_3_3')", "tail": 0.5, "drive": "steps", "nohands": true, "cap": ["", ""], "steps": [
			{"t": 0.0, "do": "sv('bureau').set('_amb_on', false)"},
			{"t": 0.0, "do": "sv('bureau').set('_wait_said', true)"},
			{"t": 0.0, "pos": Vector3(-6.3, 0.05, -5.3), "look": Vector3(-8.0, 1.45, -6.0)},
			{"t": 0.0, "do": "_player().camera.set('fov', 66.0)"},
			{"t": 0.4, "do": "sv('bureau')._fg_seq([['hit', 'BUR_AMB_G2_3_1', 1.1, 'rob'], ['rob', 'BUR_AMB_G2_3_2', 5.1, 'hit'], ['hit', 'BUR_AMB_G2_3_3', 1.2, 'rob']])"},
		]},
	# Edirne 1444: genç Vlad'a kale sigortası ("Kazık." / "Hayır, poliçe.")
	{"id": "vlad_kazik", "ch": "17", "v": "edirne_policy", "pace": true, "pace_key": "D17E_R_03", "when": "said('D17E_T_POL_2')",
		"lead": 0.0, "until": "done('D17E_V_POL_3')", "dur": 14.0, "wait": 4000.0, "tail": 0.4, "cap": ["", ""]},
	# 1977: genç Hikmet'e poliçe; "kırmızı düğmeye basma" (hikâyenin merak ucu)
	{"id": "hikmet_1977", "ch": "15", "v": "wrong_stay", "pace": true, "pace_key": "D15_Y_T_RADIO", "when": "said('D15_S7_YH_5')",
		"lead": 0.0, "until": "done('D15_S7_YH_5')", "dur": 9.0, "wait": 3000.0, "tail": 0.05, "cap": ["", ""]},
	# 5 Otağ: Fatih "Bu şehir alınacak mı?" / "Evet. 29 Mayıs'ta. Salı günü."
	{"id": "otag_sali", "ch": "12", "v": "leblebi", "pre": "unbag('book')", "pace": true, "pace_key": "D12_F_KEY", "when": "said('D12_F_KEY')",
		"lead": 0.1, "until": "done('D12_T_KEY_B') or done('D12_T_KEY_B_NOBOOK')", "dur": 14.0, "tail": 3.2, "wait": 3000.0,
		"drive": "steps", "nohands": true, "cap": ["", ""], "steps": [
			{"t": 0.0, "do": "_player().camera.set('fov', 15.0)"},
			{"t": 0.0, "aim": ["sv('hall').fatih", 1.42, 0.05]},
		]},
	# Boğaz gümrüğü: "Ağam, siz sigortacılığı icat etmişsiniz."
	{"id": "bogaz_prim", "ch": "33o", "v": "", "pace": true, "pace_key": "D33O_M_DONE", "when": "said('D33O_T_05')",
		"lead": 0.0, "until": "done('D33O_T_05')", "dur": 10.0, "wait": 3000.0, "tail": 0.4, "drive": "steps", "nohands": true,
		"cap": ["", ""], "steps": []},
	{"id": "flight", "ch": "7", "v": "", "when": "flyable()", "lead": 3.0, "dur": 5.5, "drive": "fly", "bot": false, "wait": 1200.0, "nohands": true,
		"cap": ["Uç. Görünmez ol.", "Fly. Turn invisible."]},
]

## İkinci kurgu ("-- set=story2"): yarısı hareket. Konuşma çekimleri ilk kurgunun kayıtlarından kısaltılır; burada
## hareket çekimleri (bot ya da drive ile yumuşak sürüş) ve yeniden çekilecek Büro.
const STORY2_CLIPS := [
	# 0 Kızak: yağlı kızakta kayış, arkada kadırga (oyun oyuncuyu kendisi kaydırır)
	{"id": "kizak_kayis", "ch": "2", "v": "perfect", "pace": true, "when": "sv('phase') == 'run' and sv('level').world_to_s(_player().global_position) > 20.0",
		"lead": 0.0, "dur": 7.0, "wait": 2000.0, "cap": ["", ""]},
	# 1 Beyaz havlu: iki ordunun arasında düz yürüyüş, havlu iner, ayağının önüne uyarı oku
	{"id": "havlu_ok2", "ch": "8y", "v": "", "pace": true,
		"when": "sv('phase') == 'field' and sv('_radio_done') == true and sv('_fired').get('radio_live', false) == false and not sv('_busy') and quiet()",
		"lead": 0.3, "dur": 10.0, "until": "done('D8Y_T_WARN_3')", "tail": 0.5, "wait": 2400.0, "drive": "steps", "cap": ["", ""], "steps": [
			{"t": 0.0, "do": "sc().set('_busy', true)"},
			{"t": 0.0, "do": "sc().set('_warn_cd', 60.0)"},
			{"t": 0.0, "do": "sc().set('_warnings', 2)"},
			{"t": 0.0, "pitch": -0.2, "do": "pace_on()"},
			{"t": 0.05, "glide_rel": [6.0, 2.4]},
			{"t": 1.5, "do": "sc()._warn('run')"},
		]},
	# 2 Fıçı köprü: fıçıyı suya yuvarla
	{"id": "fici", "ch": "18", "v": "", "pace": true, "when": "sc().get_node_or_null('BarrelRoll') != null", "lead": 0.0, "dur": 5.0, "wait": 2400.0, "cap": ["", ""]},
	# 3 Kazık çakma (28o)
	{"id": "kazik", "ch": "28o", "v": "", "pace": true, "when": "sv('phase') == 'stakes'", "lead": 1.0, "dur": 9.0, "wait": 2400.0, "cap": ["", ""]},
	# 4 Şahi'yi çekmek (28o): hey-yap
	{"id": "sahi_hey", "ch": "28o", "v": "", "pace": true, "when": "sv('phase') == 'haul' and loose()", "lead": 1.0, "dur": 7.0, "wait": 3000.0, "cap": ["", ""]},
	# 5 Yokuş: fren ipi (35o)
	{"id": "fren_ipi", "ch": "35o", "v": "", "pace": true, "when": "sv('phase') == 'slope'", "lead": 1.0, "dur": 9.0, "wait": 3000.0, "cap": ["", ""]},
	# 6 Bronz döküm (10b)
	{"id": "dokum", "ch": "10b", "v": "", "pace": true, "when": "sv('phase') == 'cast'", "lead": 0.5, "dur": 9.0, "wait": 2400.0, "cap": ["", ""]},
	# 7 Fırtınada çadır ipi (24o)
	{"id": "firtina_ip", "ch": "24o", "v": "", "pace": true, "when": "sv('phase') == 'storm'", "lead": 1.0, "dur": 9.0, "wait": 3000.0, "cap": ["", ""]},
	# 8 Büro (kâğıt düzeltmesinden sonra): Napolyon'un son cümlesi → kesme → Hitler sırtından "Ben... okumadım." / "Belli."
	{"id": "buro_atisma2", "ch": "3", "v": "", "bot": false, "when": "loose() and after(3.0)", "lead": 0.3, "dur": 14.0,
		"until": "done('BUR_FG_NAP_4')", "tail": 0.5, "drive": "steps", "nohands": true,
		"cap": ["Zaman Bürosu", "Time Bureau"], "steps": [
			{"t": 0.0, "do": "sv('bureau').set('_amb_on', false)"},
			{"t": 0.0, "do": "sv('bureau').set('_wait_said', true)"},
			{"t": 0.0, "pos": Vector3(-7.4, 0.05, -9.4), "look": Vector3(-4.7, 2.15, -6.9)},
			{"t": 0.0, "do": "_player().camera.set('fov', 40.0)"},
			{"t": 0.4, "do": "sv('bureau')._fg_seq([['nap', 'BUR_FG_NAP_3', 8.0, 'hit'], ['hit', 'BUR_FG_HIT_R', 1.2, 'nap'], ['nap', 'BUR_FG_NAP_4', 0.8, 'hit']])"},
			{"t": 0.0, "on": "said('BUR_FG_HIT_R')", "pos": Vector3(-6.6, 0.05, -6.9), "look": Vector3(-8.05, 1.3, -7.95)},
			{"t": 0.0, "on": "said('BUR_FG_HIT_R')", "do": "_player().camera.set('fov', 40.0)"},
		]},
	# 9 Haliç: kadırgada ters oturup kürek çekmek (kürek ibresi gizli)
	{"id": "kurek17", "ch": "17", "v": "", "pace": true, "pace_key": "D17_TR_02", "when": "sv('phase') == 'row' and quiet()", "lead": 2.5, "dur": 7.0,
		"wait": 3000.0, "cap": ["", ""]},
	# 10 Büro sonda: Hitler kadrajı için konum denemesi (yalnız önizleme)
	{"id": "buro_hitler_deneme", "ch": "3", "v": "", "bot": false, "when": "loose() and after(3.0)", "lead": 0.3, "dur": 6.0,
		"drive": "steps", "nohands": true, "cap": ["", ""], "steps": [
			{"t": 0.0, "do": "sv('bureau').set('_amb_on', false)"},
			{"t": 0.0, "do": "sv('bureau').set('_wait_said', true)"},
			{"t": 0.0, "do": "_player().camera.set('fov', 50.0)"},
			{"t": 0.0, "pos": Vector3(-6.6, 0.05, -6.9), "look": Vector3(-8.0, 1.25, -7.9)},
			{"t": 2.0, "pos": Vector3(-5.7, 0.05, -7.9), "look": Vector3(-8.0, 1.4, -7.9)},
			{"t": 4.0, "pos": Vector3(-6.7, 0.05, -8.9), "look": Vector3(-8.0, 1.25, -7.9)},
		]},
	# 11 Soğuk açılış öncesi: ok yağmuru altında ok demetleriyle gediğe koşmak (botsuz, düz ve sabit hızla)
	{"id": "ok_yagmuru", "ch": "0", "v": "", "bot": false, "when": "sv('phase') == 'run' and after(8.5) and quiet()", "lead": 0.2, "dur": 4.6,
		"wait": 600.0, "drive": "steps", "cap": ["", ""], "steps": [
			{"t": 0.0, "look": Vector3(-0.6, 1.3, 11.4)},
			{"t": 0.05, "glide_rel": [12.0, 2.6]},
		]},
]

## Zaman Bürosu derlemesi ("-- set=story_buro"): tek pencerede art arda komik anlar (buro_reel). Her an:
## [kamera [konum, bakış, fov], satırlar [[kimlik, anahtar, sn (ses + pay), karşısındaki, kamera?]]]. Satırda kamera
## verilirse o satır başında kesilir. Kimlikler bureau.gd _FG; anahtarlar seslendirilmiş replikler (yeni replik yok).
const BURO_REEL := [
	# 0 Napolyon: Rusya dersi → Hitler (sırtında kâğıt): "Ben... okumadım." → "Belli."
	[[Vector3(-7.4, 0.05, -9.4), Vector3(-4.7, 2.15, -6.9), 40.0], [
		["nap", "BUR_FG_NAP_3", 8.0, "hit"],
		["hit", "BUR_FG_HIT_R", 1.2, "nap", [Vector3(-6.92, 0.05, -6.42), Vector3(-8.0, 1.32, -7.9), 40.0]],
		["nap", "BUR_FG_NAP_4", 0.8, "hit"]]],
	# 1 Robot stajyer ile Hitler: tuğla sayımı
	[[Vector3(-5.9, 0.05, -3.9), Vector3(-7.9, 1.45, -4.6), 45.0], [
		["rob", "BUR_AMB_G2_4_1", 4.6, ""],
		["hit", "BUR_AMB_G2_4_2", 1.95, "rob", [Vector3(-6.6, 0.05, -6.9), Vector3(-8.05, 1.3, -7.95), 40.0]],
		["rob", "BUR_AMB_G2_4_3", 1.65, "", [Vector3(-5.9, 0.05, -3.9), Vector3(-7.9, 1.45, -4.6), 45.0]]]],
	# 2 Napolyon ile Cengiz Han: sıra numarası
	[[Vector3(-2.05, 0.05, -7.85), Vector3(-4.0, 1.85, -6.1), 40.0], [
		["nap", "BUR_AMB_G1_2_1", 2.0, "gen"],
		["gen", "BUR_AMB_G1_2_2", 2.95, "nap"],
		["nap", "BUR_AMB_G1_2_3", 1.7, "gen"],
		["gen", "BUR_AMB_G1_2_4", 3.4, "nap"]]],
	# 3 Sezar: "Geldim, gördüm, numara aldım."
	[[Vector3(1.0, 0.05, -5.6), Vector3(2.55, 1.6, -3.95), 40.0], [
		["cae", "BUR_FG_CAE_2", 5.8, ""]]],
	# 4 Shakespeare: "Bütün dünya bir bekleme salonu."
	[[Vector3(1.0, 0.05, -5.6), Vector3(2.55, 1.55, -5.35), 45.0], [
		["shk", "BUR_FG_SHK_V3_1", 5.75, ""]]],
	# 5 Gagarin ile Galileo: "Sen dönüyor dedin, ben döndüm."
	[[Vector3(-3.0, 0.05, -8.2), Vector3(-4.35, 1.3, -9.75), 45.0], [
		["gag", "BUR_AMB_G6_3_1", 2.5, "gal"],
		["gal", "BUR_AMB_G6_3_2", 5.65, "gag"],
		["gag", "BUR_AMB_G6_3_3", 3.4, "gal"]]],
	# 6 Sokrates ile Diyojen: "Bir soru sorabilir miyim?" "Hayır."
	[[Vector3(-3.9, 0.05, -20.4), Vector3(-4.3, 1.5, -22.95), 45.0], [
		["sok", "BUR_AMB_G14_1_1", 1.85, "dio"],
		["dio", "BUR_AMB_G14_1_2", 0.8, "sok"],
		["sok", "BUR_AMB_G14_1_3", 1.8, "dio"],
		["dio", "BUR_AMB_G14_1_4", 1.3, "sok"]]],
	# 7 Kolomb: kayıp eşya, bir kıta
	[[Vector3(3.6, 0.05, -19.4), Vector3(5.6, 1.6, -20.1), 42.0], [
		["col", "BUR_FG_COL_1", 9.0, ""]]],
	# 8 Einstein: "Bu görelilik değil, devlet dairesi."
	[[Vector3(9.3, 0.05, -38.6), Vector3(11.0, 1.6, -40.0), 42.0], [
		["ein", "BUR_FG_EIN_1", 10.0, ""]]],
	# 9 Tesla ile Edison: 50.000 dolar
	[[Vector3(15.4, 0.05, -50.2), Vector3(13.6, 1.6, -52.0), 45.0], [
		["tes", "BUR_AMB_G13_1_1", 2.35, "edi"],
		["edi", "BUR_AMB_G13_1_2", 2.35, "tes"],
		["tes", "BUR_AMB_G13_1_3", 3.9, "edi"]]],
	# 10 Robot ile Hitler: memnuniyet anketi ("Sıfır!")
	[[Vector3(-6.2, 0.05, -3.6), Vector3(-7.9, 1.45, -4.4), 42.0], [
		["rob", "BUR_AMB_G2_9_1", 3.15, ""],
		["hit", "BUR_AMB_G2_9_2", 1.15, "rob", [Vector3(-6.6, 0.05, -6.9), Vector3(-8.05, 1.3, -7.95), 40.0]],
		["rob", "BUR_AMB_G2_9_3", 4.05, "", [Vector3(-6.2, 0.05, -3.6), Vector3(-7.9, 1.45, -4.4), 42.0]]]],
]

## Genel fragman, en heyecanlı anlar ("-- set=story_aksiyon"): öteki kümelerin sınanmış oynanış çekimleri, sırayla.
## [küme, sıra, üst yazı TR, EN] (üst yazı boşsa çekimin kendi yazısı). Kurgu story_cut.py ile (müzik: savaş).
const AKSIYON := [
	["story2", 11, "1453. SURLAR.", "1453. THE WALLS."],       # 0 ok yağmurunda gediğe koşu (0)
	["feel", 1, "", ""],                                        # 1 merdiveni taşı, oklar yağıyor (30o)
	["feel", 2, "", ""],                                        # 2 merdiveni surdan it (30)
	["feel", 3, "", ""],                                        # 3 surda ilk rakip (30o)
	["feel", 4, "", "", {"when": "sv('phase') == 'tower' and on('Gunner', 'state', 'aim') and kule_ustu()",
		"lead": 0.0, "dur": 4.5}],                                 # 4 tüfek dolu, yana atıl (30o; kule tepesinde nişan)
	["trailer", 1, "", "", {"dur": 17.0}],                      # 5 top doldur, nişanla (20o); ateşe kadar uzun
	["trailer", 0, "", ""],                                     # 6 kılıç düellosu (20)
	["trailer", 2, "", "", {"when": "gun_aimed()", "lead": 0.0, "dur": 4.0}],   # 7 fitilli tüfek (20): nişan + atış
	["feel", 5, "", ""],                                        # 8 yaralıyı omzuna al (30o)
	["feel", 6, "", ""],                                        # 9 komutanı taşı (26)
	["story2", 0, "YAĞLI KIZAKTA KAY", "RIDE THE GREASED SLIPWAY"], # 10 kızak (2)
	["story2", 4, "ŞAHİ'Yİ ÇEK", "HAUL THE GREAT GUN"],        # 11 (28o)
	["story2", 5, "İPİ BIRAKMA", "DON'T LET GO OF THE ROPE"],  # 12 yokuşta fren ipi (35o)
	["story2", 6, "TOPU DÖK", "CAST THE CANNON"],              # 13 bronz döküm (10b)
	["trailer", 3, "", ""],                                     # 14 Haliç'te kürek (38o)
	["story2", 2, "FIÇIYI YUVARLA", "ROLL THE BARREL", {"telefon": true}],  # 15 (18)
	["story2", 1, "İKİ ORDUNUN ARASINDA", "BETWEEN TWO ARMIES"], # 16 beyaz havlu (8y)
	["trailer", 4, "", "", {"telefon": true}],                  # 17 uçuş (7)
	["trailer", 6, "", ""],                                     # 18 sonsuz kuşatma (arena)
	["feel", 7, "", ""],                                        # 19 Blakherna sur yolu düellosu (30)
]


func _aksiyon_clips() -> Array:
	var out: Array = []
	for a: Array in AKSIYON:
		var src: Array = CLIPS if a[0] == "trailer" else (FEEL_CLIPS if a[0] == "feel" else STORY2_CLIPS)
		var c: Dictionary = (src[a[1]] as Dictionary).duplicate(true)
		if String(a[2]) != "":
			c["cap"] = [a[2], a[3]]
		if a.size() > 4:
			c.merge(a[4], true)
		out.append(c)
	return out


## Arkadaşa gönderilecek fragmanın yeni planları ("-- set=story_fr"): sinema kamerası ("kam") ve yeni bölümler
const FR_CLIPS := [
	# 0 gece ordusu: mızraklı saflar, sancaklar, kuşatma kulesi (26)
	{"id": "ordu", "ch": "26", "v": "", "bot": false, "when": "after(11.0)", "lead": 0.0, "dur": 7.0, "drive": "steps", "nohands": true, "cap": ["", ""], "steps": [
		{"t": 0.0, "kam": [Vector3(-9.5, -0.6, 49.0), Vector3(-17.0, -1.6, 72.0), Vector3(-3.0, -1.3, 52.5), Vector3(-15.0, -1.4, 72.0), 46.0, 7.0]}]},
	# 1 taht salonu (6)
	{"id": "saray", "ch": "6", "v": "", "bot": false, "when": "after(6.0)", "lead": 0.0, "dur": 6.0, "drive": "steps", "nohands": true, "cap": ["", ""], "steps": [
		{"t": 0.0, "kam": [Vector3(-9.5, 1.5, -13.4), Vector3(-27.0, 1.9, -14.0), Vector3(-17.5, 1.8, -13.8), Vector3(-27.0, 1.9, -14.0), 62.0, 6.0]}]},
	# 2 yağmurlu 2026 sokağı (8)
	{"id": "yagmur", "ch": "8", "v": "", "bot": false, "when": "loose() and after(4.0) and quiet()", "lead": 0.2, "dur": 6.0, "wait": 600.0, "drive": "steps", "nohands": true, "cap": ["", ""], "steps": [
		{"t": 0.05, "glide_rel": [7.0, 1.3]}]},
	# 3 Sultan'ın dronu (43o)
	{"id": "dron", "ch": "43o", "v": "", "pace": true, "when": "sv('phase') == 'fly'", "lead": 3.0, "dur": 14.0, "wait": 3000.0, "cap": ["", ""]},
	# 4 yangın (39o)
	{"id": "yangin", "ch": "39o", "v": "", "pace": true, "when": "sv('phase') == 'fire'", "lead": 2.0, "dur": 12.0, "wait": 3000.0, "cap": ["", ""]},
	# 5 yer altı sarnıcı (44b)
	{"id": "sarnic", "ch": "44b", "v": "", "pace": true, "when": "sv('phase') == 'row'", "lead": 0.0, "dur": 14.0, "wait": 3000.0, "cap": ["", ""]},
	# 6 Şahi sıkılıyor (20o): doldurmadan ateşe
	{"id": "top", "ch": "20o", "v": "", "when": "on('CannonCrew', 'state', 'aim')", "lead": 0.0, "dur": 14.0, "wait": 2400.0, "cap": ["", ""]},
	# 7 hücum köprüsü (37o)
	{"id": "hucum", "ch": "37o", "v": "", "pace": true, "when": "sv('phase') == 'march'", "lead": 1.0, "dur": 12.0, "wait": 2400.0, "cap": ["", ""]},
]

const BURO_CLIPS := [
	{"id": "buro_komik", "ch": "3", "v": "", "bot": false, "when": "loose() and after(45.0) and sakin(3.0)", "wait": 900.0, "lead": 0.3, "dur": 150.0,
		"until": "buro_bitti()", "tail": 0.3, "drive": "steps", "nohands": true,
		"cap": ["Zaman Bürosu", "Time Bureau"], "steps": [
			{"t": 0.0, "do": "sv('bureau').set('_amb_on', false)"},
			{"t": 0.0, "do": "sv('bureau').set('_wait_said', true)"},
			{"t": 0.0, "do": "buro_reel()"},
		]},
]

var _en := false
var _only: Array = []
var _steps: Array = []
var _step_i := 0
var _pan := {}               # {"y0","p0","y1","p1","t","d"}
var _walk_to := Vector3.INF
var _walk_mult := 1.0
var _glide := {}
var _nohands := false         # çekimde birinci şahıs eller gizli (elde alakasız eşya kadrajı kapatmasın)
var _shots := ""
var _layer: CanvasLayer
var _black: ColorRect
var _cap: Label
var _title: Label
var _tag: Label
var _t := 0.0               # çekimin sahnesi yüklendiğinden beri oyun saniyesi
var _fps := 30.0            # kayıt --fixed-fps 30 ile: pencere kare sayısıyla ölçülür (Godot bu argümanı betiğe
                            # vermez); fps=N ile değişir; kare önizlemede (shots=) duvar saati
var _skip_speed := SKIP_SPEED
var _dur := 0.0
var _skipping := true
var _cache := {}
var _walk_t := 0.0
var _last_p := Vector3.INF
var _seg := 0
var _drive := ""
var _drive_t := 0.0
var _cloak_done := false
var _drive_y0 := INF
## Yazısız kayıt ("clean"): HUD ve üst yazı çizilmez, replikler ve başlık kare numarasıyla stdout'a yazılır
## (tools/trailer/cut.py dikey kısaları ve 16:9 kurguyu kendi yazılarıyla basar)
var _clean := false
var _nohud := false            # "nohud": arayüz gizlenir, üst başlık kalır (hissiyat fragmanı)
var _set := "trailer"
var _hud: Node
var _seen := {}              # gösterilen replik anahtarı → kare
var _ended := {}             # bitmiş replikler
var _line_on := false
var _line_key := ""          # line_shown'ın son anahtarı
var _cur_key := ""           # ekrandaki repliğin anahtarı (yeni replik gelince "biten" bu olur)
var _line_txt := ""
var _in_window := false
var _pace_key := ""          # bu replik gösterildiği anda tempo modu açılır (öncesi anında geçer)
const HUD_HIDE := ["_sub_box", "_objective_box", "_prompt", "_controls", "_bag_box", "_bag_strip", "_held_label",
	"_signal_box", "_portrait", "_crosshair", "_choice_box", "_chase_box", "_qte", "_lore_panel", "_disc_panel",
	"_red_bar", "_red_label", "_keypad_box"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	process_priority = 1000          # HUD'dan sonra: gizleme o karenin son sözü olsun
	for a in OS.get_cmdline_user_args():
		if a == "en":
			_en = true
		elif a == "clean":
			_clean = true
		elif a == "nohud":
			_nohud = true
		elif a.begins_with("set="):
			_set = a.trim_prefix("set=")
		elif a.begins_with("only="):
			_only = Array(a.trim_prefix("only=").split(",")).map(func(x): return int(x))
		elif a.begins_with("dur="):
			_dur = float(a.trim_prefix("dur="))     # önizleme: bütün pencereler bu uzunlukta
		elif a.begins_with("fps="):
			_fps = float(a.trim_prefix("fps="))
		elif a.begins_with("shots="):
			_shots = a.trim_prefix("shots=")
			_fps = 0.0
			DirAccess.make_dir_recursive_absolute(_shots)
	if _set.begins_with("story"):
		_clean = true
		_nohud = true
	if _en:
		GameState.locale = "en"
		TranslationServer.set_locale("en")
	_build_ui()
	# HUD sahneye girer girmez dinlenir: bölüm ilk karelerde konuşmaya başlıyorsa (17'nin Büro açılışı) _process'te
	# bağlanmak geç kalıyordu, pace_key repliği kaçıyordu
	get_tree().node_added.connect(func(n: Node):
		if n is Hud:
			_hook_hud(n))
	_run()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 120
	add_child(_layer)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_black)
	var font: Font = load(Hud.FONT_TITLE)
	_cap = Label.new()
	_cap.add_theme_font_override("font", font)
	_cap.add_theme_font_size_override("font_size", 50)
	_cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cap.custom_minimum_size = Vector2(980, 0)
	_cap.add_theme_color_override("font_color", Color("ffd24a"))
	_cap.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_cap.add_theme_constant_override("outline_size", 14)
	_cap.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_cap.position = Vector2(80, 60)
	_cap.modulate.a = 0.0
	_layer.add_child(_cap)
	for big in [true, false]:
		var l := Label.new()
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", 100 if big else 36)
		l.add_theme_color_override("font_color", Color("f2e6c9"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if big else VERTICAL_ALIGNMENT_BOTTOM
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if not big:
			l.offset_bottom = -150
		l.modulate.a = 0.0
		_layer.add_child(l)
		if big:
			_title = l
		else:
			_tag = l


func _tx(pair: Array) -> String:
	return pair[1] if _en else pair[0]


func _process(delta: float) -> void:
	_t += delta
	if _skipping:
		if Engine.time_scale > 0.05:
			Engine.time_scale = _skip_speed
	elif Engine.time_scale > 1.0:
		Engine.time_scale = 1.0       # bölümün test hızı (2,5-3x) kayıtta gerçek hıza; Fx'in ağır çekimi (<1) kalır
	# Kara ekranda 3B çizilmez: yazılımla çizimde (fragman kaydı) atlanan bekleme kareleri ucuzlar
	get_tree().root.disable_3d = _black.color.a > 0.99
	_track_hud()
	var p := _player()
	if p and _drive != "":
		_drive_step(p, delta)
	if p:
		var pos := p.global_position
		if _last_p != Vector3.INF and Vector2(pos.x - _last_p.x, pos.z - _last_p.z).length() > 0.01 and not p.frozen:
			_walk_t += delta
		else:
			_walk_t = 0.0
		_last_p = pos


## Replikleri izler: said()/done() koşulları ve pencere içinde "MONTAGE line on/off" kayıtları; clean'de HUD gizlenir
func _hook_hud(h: Node) -> void:
	if h == null or h.has_meta("montage_hooked") or not h.has_signal("line_shown"):
		return
	h.set_meta("montage_hooked", true)
	h.line_shown.connect(func(k: String):
		_seen[k] = Engine.get_process_frames()
		_line_key = k
		# Aynı replik içinde (HUD _fast()'a bakmadan önce): bu replik ve sonrakiler seslendirme süresince
		if k == _pace_key:
			GameState.pace = true)


func _track_hud() -> void:
	var h := get_tree().get_first_node_in_group("hud")
	if h != _hud:
		_hud = h
		_line_on = false
		_hook_hud(h)
	if _hud == null or not is_instance_valid(_hud):
		return
	var sb = _hud.get("_sub_box")
	var on: bool = sb is Control and (sb as Control).visible
	var txt := ""
	if on:
		var st = _hud.get("_sub_text")
		txt = (st as Label).text if st is Label else ""
	if _line_on and (not on or txt != _line_txt):
		_ended[_cur_key] = true
		if _in_window:
			print("MONTAGE line off frame=%d" % Engine.get_process_frames())
	if on and (not _line_on or txt != _line_txt):
		_cur_key = _line_key
		if _in_window:
			var sp = _hud.get("_sub_speaker")
			var name := (sp as Label).text if sp is Label else ""
			var col := (sp as Label).get_theme_color("font_color") if sp is Label else Color("ffd24a")
			print("MONTAGE line on frame=%d key=%s col=%s spk=%s text=%s" % [Engine.get_process_frames(), _cur_key,
				col.to_html(false), name, txt.replace("\n", " ")])
	_line_on = on
	_line_txt = txt
	if (_clean or _nohud) and _in_window:
		if _set.begins_with("story"):       # bölümlerin HUD'a eklediği göstergeler (kürek/hey-yap ibresi, denge çubuğu)
			for ch in _hud.get_children():
				var sc2: Script = ch.get_script()
				if ch is CanvasItem and sc2 and sc2.get_global_name() in ["RowMeter", "BalanceMeter"]:
					(ch as CanvasItem).modulate.a = 0.0
		for n in HUD_HIDE + (["minimap"] if _nohud else []) + (["marker", "meters", "_legend", "_sub_hint"] if _set.begins_with("story") else []):
			var c = _hud.get(n)
			if c != null and is_instance_valid(c) and c is CanvasItem:
				(c as CanvasItem).modulate.a = 0.0
		# Genel fragman: başarım rozeti (uçuşta "Fötr Şapkalı Cin") ve fesin birinci şahıs siperi (0, arena) kadraja girmesin
		if _set == "story_aksiyon":
			for n in ["fez"]:
				var c = _hud.get(n)
				if c != null and is_instance_valid(c) and c is CanvasItem:
					(c as CanvasItem).modulate.a = 0.0
			var ts = _hud.get("_toasts")
			if ts is Array:
				for t in ts:
					if is_instance_valid(t) and t is CanvasItem:
						(t as CanvasItem).modulate.a = 0.0


## Bu anahtarlı replik gösterildi mi / bitti mi (pencereyi bir replikten ötekine açmak için)
func said(key: String) -> bool:
	return _seen.has(key)


func done(key: String) -> bool:
	return _ended.has(key)


func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, false).timeout


func _mute(on: bool) -> void:
	AudioServer.set_bus_mute(0, on)


func _mark(what: String) -> void:
	print("MONTAGE %s seg=%d frame=%d" % [what, _seg, Engine.get_process_frames()])


# ---------------------------------------------------------------- akış

func _run() -> void:
	await get_tree().process_frame
	if _set == "shorts":
		for i in SHORT_CLIPS.size():
			if not _only.is_empty() and not (i in _only):
				continue
			await _clip(SHORT_CLIPS[i])
			_seg += 1
		print("MONTAGE done")
		get_tree().quit()
		return
	if _set.begins_with("story"):
		await _story()
		return
	_skipping = false
	Engine.time_scale = 1.0
	# Açılış kartı (kara zemin, yazı): kayıtta tutulur
	_mark("in")
	Audio.music("tension", 0.0)
	if _set == "feel":
		await _card(_tx(["1453. Surlar.", "1453. The walls."]), _tx(["Oynanış", "Gameplay"]), 2.2)
	else:
		await _card(_tx(["1453.", "1453."]), _tx(["Oynanış", "Gameplay"]), 2.2)
	_mark("out")
	_seg += 1
	var clips: Array = FEEL_CLIPS if _set == "feel" else CLIPS
	for i in clips.size():
		if not _only.is_empty() and not (i in _only):
			continue
		await _clip(clips[i])
		_seg += 1
	# Kapanış kartı: bölüm kaldırılır (sesi sussun), başlık ve istek listesi
	_skipping = true
	_mute(true)
	_black.color.a = 1.0
	GameState.changing = false
	get_tree().change_scene_to_file("res://tests/_cevre/fragman/blank.tscn")
	await _wait(0.6)
	_skipping = false
	Engine.time_scale = 1.0
	_mute(false)
	Audio.music("credits", 0.0)
	_mark("in")
	await _card(_tx(["Gerçek Tarih Bu Değil", "Not a History Game"]),
		_tx(["27 final · kuşatma iki taraftan · tamamen seslendirilmiş\nSteam'de istek listene ekle",
			"27 endings · the siege from both sides · fully voiced\nWishlist it on Steam"]), 3.4)
	_mark("out")
	print("MONTAGE done")
	get_tree().quit()


## Hikâye fragmanı: açılış kartı yok (ilk çekim kanca), çekimler, kapanış kartı (ad, tek cümle, istek listesi).
## Önizlemede (only=) kart yalnız "card" verilirse çekilir.
func _story() -> void:
	var with_card := _only.is_empty() or "card" in OS.get_cmdline_user_args()
	var clips: Array = STORY2_CLIPS if _set == "story2" else (BURO_CLIPS if _set == "story_buro" else
		(_aksiyon_clips() if _set == "story_aksiyon" else (FR_CLIPS if _set == "story_fr" else
		(load("res://tests/_cevre/fragman/hareket_kumesi.gd").CLIPS if _set == "story_hareket" else STORY_CLIPS))))
	for i in clips.size():
		if not _only.is_empty() and not (i in _only):
			continue
		await _clip(clips[i])
		_seg += 1
	if with_card:
		_skipping = true
		_mute(true)
		_black.color.a = 1.0
		GameState.changing = false
		get_tree().change_scene_to_file("res://tests/_cevre/fragman/blank.tscn")
		await _wait(0.6)
		_skipping = false
		Engine.time_scale = 1.0
		_mute(false)
		_mark("in")
		print("MONTAGE card seg=%d frame=%d" % [_seg, Engine.get_process_frames()])
		await _card(_tx(["Gerçek Tarih Bu Değil", "Not a History Game"]),
			_tx(["Tarih böyle değildi. Artık böyle.\n27 final · kuşatma iki taraftan · tamamen seslendirilmiş\nSteam'de istek listene ekle",
				"History wasn't like this. Now it is.\n27 endings · the siege from both sides · fully voiced\nWishlist it on Steam"]), 4.0)
		_mark("out")
	print("MONTAGE done")
	get_tree().quit()


func _music_bus_mute() -> void:
	var mb := AudioServer.get_bus_index("Music")
	if mb >= 0:
		AudioServer.set_bus_mute(mb, true)


func _card(big: String, small: String, hold: float) -> void:
	_black.color.a = 1.0
	_title.text = big
	_tag.text = small
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_title, "modulate:a", 1.0, 0.3)
	tw.tween_property(_tag, "modulate:a", 1.0, 0.4).set_delay(0.3)
	await _wait(hold)
	_title.modulate.a = 0.0
	_tag.modulate.a = 0.0


func _clip(c: Dictionary) -> void:
	_skipping = true
	_mute(true)
	if _set.begins_with("story"):
		_music_bus_mute()
	_black.color.a = 1.0
	_cache.clear()
	_seen.clear()
	_ended.clear()
	_skip_speed = float(c.get("skip", SKIP_SPEED))
	# Konuşmalı kesit: test botu replikleri seslendirme süresince bekler (yoksa anında geçer). pace_key verilirse
	# tempo o replikte açılır: bütün bölüm gerçek sürede oynanmaz, kayıtta dakikalarca kara kare birikmez
	_pace_key = String(c.get("pace_key", ""))
	GameState.pace = bool(c.get("pace", false)) and _pace_key == ""
	_walk_t = 0.0
	_last_p = Vector3.INF
	GameState.reset_run()
	# bot: false: botu olmayan mekanik (uçuş); bölüm normal akar, oyuncuyu pencerede bu betik yönetir
	GameState.autotest = c.get("bot", true)
	GameState.flags["trailer"] = true      # botlar görünür hızda oynar (ör. top ekibi adım adım)
	GameState.autotest_variant = c["v"]
	var path := ""
	if c["ch"] == "arena":
		path = "res://scenes/arena.tscn"
	else:
		var v: String = c["ch"]
		GameState.start_chapter = int(v)
		GameState.start_scene = "" if v.is_valid_int() else "res://scenes/chapter%s.tscn" % v
		var ch := int(v)
		path = GameState.start_scene if GameState.start_scene != "" else "res://scenes/chapter%d.tscn" % ch
		if ch in Siege.ORDER:
			GameState.ensure_defaults_for(12)
			if path.ends_with("o.tscn"):
				GameState.flags["siege_side"] = "O"
		elif ch > 1:
			GameState.ensure_defaults_for(mini(ch, GameState.LATEST_CHAPTER))
	# Fes kenarı birinci şahısta kadrajın üstünü kırmızı bir şeritle kapatıyordu: fragmanda fes yok
	GameState.flags["fez"] = false
	# Genel fragmanda koli bandı yerine telefon (sahibi), ama yalnız yürüyüş/kayış anlarında ("telefon": true):
	# savaşta el boş (Items.EMPTY_HAND), 2'de kumanda kalır ("kırmızı düğmeye bas" repliği), işte aletin kendisi
	if _set == "story_aksiyon" and bool(c.get("telefon", false)):
		if not GameState.bag.has("phone"):
			GameState.bag.insert(0, "phone")
		GameState.flags["held_item"] = "phone"
		GameState.flags["held_item_scene"] = "arena" if c["ch"] == "arena" else path.get_file().get_basename()
	GameState.changing = false
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	if c.has("pre"):          # sahne kurulunca bir kez (ör. "unbag('book')"): bölümün akışı başlamadan
		var pe := Expression.new()
		if pe.parse(String(c["pre"])) == OK:
			pe.execute([], self, false)
	_t = 0.0
	var ex := Expression.new()
	if ex.parse(c["when"]) != OK:
		push_error("MONTAGE koşul okunamadı: " + str(c["when"]))
		return
	var limit: float = c.get("wait", 400.0)
	var ok := false
	while _t < limit:
		await _wait(0.1)
		var r: Variant = ex.execute([], self, false)
		if not ex.has_execute_failed() and r == true:
			ok = true
			break
	print("MONTAGE seg=%d ch=%s when=%s ok=%s t=%.1f id=%s" % [_seg, c["ch"], c["when"], ok, _t, c.get("id", "")])
	if not ok:
		return
	# Yönetilen mekanik koşuldan hemen sonra başlar (kara ekranda): uçuşta pencere açıldığında Nihat zaten havada
	_drive = c.get("drive", "")
	_drive_t = 0.0
	_drive_y0 = INF
	_steps = c.get("steps", [])
	_glide = {}
	_nohands = bool(c.get("nohands", false))
	_step_i = 0
	_pan = {}
	_walk_to = Vector3.INF
	await _wait(float(c.get("lead", 0.0)))
	# Pencere: gerçek hız, ses açık, kara kalkar (sert kesme), üstte başlık
	_skipping = false
	Engine.time_scale = minf(Engine.time_scale, 1.0)
	# Hızlı sarmada yarıda kalan önceki repliğin sesi (sessizde çalmaya devam ediyordu) pencereye taşmasın
	if _hud and is_instance_valid(_hud) and not _line_on:
		var vo = _hud.get("_voice")
		if vo is AudioStreamPlayer:
			(vo as AudioStreamPlayer).stop()
	_mute(false)
	_black.color.a = 0.0
	_in_window = true
	_line_on = false             # açık replik pencerede yeniden "on" yazılsın
	_mark("in")
	_cap.text = _tx(c["cap"])
	if _clean:
		_cap.self_modulate.a = 0.0
		print("MONTAGE cap seg=%d frame=%d text=%s" % [_seg, Engine.get_process_frames(), _cap.text.replace("\n", "|")])
	var ct := create_tween()
	ct.tween_property(_cap, "modulate:a", 1.0, 0.15)
	ct.tween_interval(2.4)
	ct.tween_property(_cap, "modulate:a", 0.0, 0.3)
	var dur: float = c["dur"] if _dur <= 0.0 else _dur
	var f0 := Engine.get_process_frames()
	var w0 := Time.get_ticks_msec()
	var real := func() -> float:
		# Kayıttaki süre: Fx'in ağır çekimi ve donması pencereyi uzatmaz/kısaltmaz
		return (Engine.get_process_frames() - f0) / _fps if _fps > 0.0 else (Time.get_ticks_msec() - w0) / 1000.0
	var next_shot := 0.0
	# until: pencereyi erken kapatan koşul (ör. done('D4A_HU_ARGUE_6')); sağlanınca tail saniye daha kayıt
	var until := Expression.new()
	var has_until := c.has("until") and until.parse(c["until"]) == OK
	var tail_left := -1.0
	while real.call() < dur:
		if has_until and tail_left < 0.0:
			var u: Variant = until.execute([], self, false)
			if not until.has_execute_failed() and u == true:
				tail_left = float(c.get("tail", 0.5))
				dur = minf(dur, real.call() + tail_left)
		await get_tree().process_frame
		if _shots != "" and real.call() >= next_shot:
			next_shot += float(OS.get_environment("SHOT_STEP")) if OS.has_environment("SHOT_STEP") else 1.0
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_shots.path_join("s%02d_%04.1f.png" % [_seg, next_shot]))
	_mark("out")
	_in_window = false
	_end_drive()
	ct.kill()
	_cap.modulate.a = 0.0
	_black.color.a = 1.0
	_mute(true)


# ---------------------------------------------------------------- oyuncuyu yönetme (botu olmayan mekanikler)

## "fly": uçuşu açar, yükselir, ileri süzülür, yavaşça döner; ortada bir an görünmez olur
func _drive_step(p: Player, delta: float) -> void:
	_drive_t += delta
	if _nohands:
		for n in [p.hand, p.free_hand, p.get("_prop_item"), p.get("_held_model"), p.get("_remote_model")]:
			if is_instance_valid(n) and n is Node3D:
				(n as Node3D).visible = false
	if _set.begins_with("story") and p.powers and p.powers.get("_layer") is CanvasLayer:
		(p.powers.get("_layer") as CanvasLayer).visible = false     # uçuş göstergesi, yer işaretleri (arayüz)
	if _drive == "fly" and p.powers:
		p.frozen = false
		if not p.powers.flying:
			p.powers.set_flying(true)
			_cloak_done = false
		if _drive_y0 == INF:
			_drive_y0 = p.global_position.y
		Input.action_press("move_forward")
		# Ordugâhın üstüne yükselip orada süzülür (GLIDE alçalır: koşu tuşu basılmaz)
		if p.global_position.y - _drive_y0 < 24.0:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		p.rotate_y(-0.22 * delta)
		p.camera.rotation.x = lerpf(p.camera.rotation.x, -0.12, clampf(delta * 2.0, 0.0, 1.0))
		if int(_drive_t * 2.0) != int((_drive_t - delta) * 2.0):
			print("MONTAGE fly t=%.1f y=%.1f" % [_drive_t, p.global_position.y - _drive_y0])
		if not _cloak_done and _drive_t > 6.5 and p.powers.can_cloak:
			_cloak_done = true
			p.powers.set_cloak(true)
			get_tree().create_timer(1.4).timeout.connect(func():
				if is_instance_valid(p) and p.powers:
					p.powers.set_cloak(false))


	elif _drive == "steps":
		_steps_tick(p, delta)
	elif _drive == "look_up":
		# Merdivende kamera yukarı: surun tepesi, düşen taş ve kaynar yağ kadrajda (botun bakışı duvara dönüktü)
		p.camera.rotation.x = lerpf(p.camera.rotation.x, 0.75, clampf(delta * 3.0, 0.0, 1.0))
	elif _drive == "level":
		# Bot yokuş inerken yere bakıyordu: kamera ufka (biraz aşağı) gelir, taşınan yük ve yol kadrajda
		p.camera.rotation.x = lerpf(p.camera.rotation.x, -0.12, clampf(delta * 3.0, 0.0, 1.0))


var _kam: Camera3D
var _kam_v: Array = []
var _kam_t := 0.0

func _kam_kur(v: Array) -> void:
	var p := _player()
	if _kam == null or not is_instance_valid(_kam):
		_kam = Camera3D.new()
		_kam.far = 3000.0
		if p and p.camera:
			_kam.cull_mask = p.camera.cull_mask
			_kam.attributes = p.camera.attributes
			_kam.environment = p.camera.environment
		get_tree().current_scene.add_child(_kam)
	_kam_v = v
	_kam_t = 0.0
	_kam.fov = float(v[4])
	_kam_isle(0.0)
	_kam.make_current()


func _kam_isle(delta: float) -> void:
	if _kam_v.is_empty() or _kam == null or not is_instance_valid(_kam):
		return
	_kam_t += delta
	var k := clampf(_kam_t / float(_kam_v[5]), 0.0, 1.0)
	k = lerpf(k, smoothstep(0.0, 1.0, k), 0.6)
	_kam.look_at_from_position((_kam_v[0] as Vector3).lerp(_kam_v[2], k), (_kam_v[1] as Vector3).lerp(_kam_v[3], k), Vector3.UP)


func _yaw_pitch(p: Player, at: Vector3) -> Vector2:
	var to := at - p.global_position
	var flat := Vector2(to.x, to.z).length()
	return Vector2(atan2(-to.x, -to.z), atan2(to.y - p.eye_height, flat))


## Zamanlı adımlar: ışınlama, bakış, yumuşak dönüş, amaçlı yürüyüş, betik çağrısı
func _steps_tick(p: Player, delta: float) -> void:
	_kam_isle(delta)
	while _step_i < _steps.size() and _drive_t >= float(_steps[_step_i].get("t", 0.0)):
		var s: Dictionary = _steps[_step_i]
		if s.has("on"):         # koşullu adım (ör. "said('BUR_FG_HIT_R')"): sağlanana dek sıradakiler de bekler
			var oe := Expression.new()
			if oe.parse(String(s["on"])) != OK:
				push_error("MONTAGE adım koşulu okunamadı: " + String(s["on"]))
			else:
				var ok: Variant = oe.execute([], self, false)
				if oe.has_execute_failed() or ok != true:
					break
		_step_i += 1
		if s.has("kam"):
			_kam_kur(s["kam"])
		if s.has("frozen"):
			p.frozen = bool(s["frozen"])
		if s.has("pos"):
			p.global_position = s["pos"]
			p.velocity = Vector3.ZERO
		if s.has("look"):
			_pan = {}
			var yp := _yaw_pitch(p, s["look"])
			p.rotation.y = yp.x
			p.camera.rotation = Vector3(yp.y, 0.0, 0.0)
		if s.has("pan"):
			var yp := _yaw_pitch(p, s["pan"][0])
			_pan = {"y0": p.rotation.y, "p0": p.camera.rotation.x, "y1": yp.x, "p1": yp.y, "t": 0.0, "d": float(s["pan"][1])}
		if s.has("aim"):        # [ifade (Node3D), yükseklik, sn]: düğüme yumuşak dönüş (yeri betikte belli olmayan kişi)
			var ae := Expression.new()
			if ae.parse(String(s["aim"][0])) == OK:
				var n: Variant = ae.execute([], self, false)
				if n is Node3D:
					var at: Vector3 = (n as Node3D).global_position + Vector3(0, float(s["aim"][1]), 0)
					var yp := _yaw_pitch(p, at)
					_pan = {"y0": p.rotation.y, "p0": p.camera.rotation.x, "y1": yp.x, "p1": yp.y, "t": 0.0, "d": float(s["aim"][2])}
		if s.has("pitch"):       # bakışın yukarı/aşağı açısı (radyan), anında
			p.camera.rotation.x = float(s["pitch"])
		if s.has("glide_rel"):   # [m, m/sn]: baktığı yönde sabit hızla düz ilerler (konumla; bot gibi zemin yüksekliği sabit)
			var gf := -p.global_transform.basis.z
			gf.y = 0.0
			_glide = {"dir": gf.normalized(), "left": float(s["glide_rel"][0]), "v": float(s["glide_rel"][1])}
		if s.has("walk_rel"):    # [m, hız çarpanı]: baktığı yönde düz ileri (yatay)
			var fw := -p.global_transform.basis.z
			fw.y = 0.0
			_walk_to = p.global_position + fw.normalized() * float(s["walk_rel"][0])
			_walk_mult = float(s["walk_rel"][1]) if s["walk_rel"].size() > 1 else 1.0
		if s.has("walk"):
			_walk_to = s["walk"][0]
			_walk_mult = float(s["walk"][1]) if s["walk"].size() > 1 else 1.0
		if s.has("do"):
			var ex := Expression.new()
			if ex.parse(String(s["do"])) == OK:
				ex.execute([], self, false)
				if ex.has_execute_failed():
					push_error("MONTAGE adım çalışmadı: " + String(s["do"]))
			else:
				push_error("MONTAGE adım okunamadı: " + String(s["do"]))
	if not _pan.is_empty():
		_pan["t"] += delta
		var k := smoothstep(0.0, 1.0, clampf(_pan["t"] / maxf(_pan["d"], 0.01), 0.0, 1.0))
		p.rotation.y = lerp_angle(_pan["y0"], _pan["y1"], k)
		p.camera.rotation.x = lerpf(_pan["p0"], _pan["p1"], k)
		if k >= 1.0:
			_pan = {}
	if not _glide.is_empty():
		var st := minf(float(_glide["left"]), float(_glide["v"]) * delta)
		p.global_position += (_glide["dir"] as Vector3) * st
		p.velocity = Vector3.ZERO
		# Kişilerin içinden geçmesin (sahibi, 27 Kasım: "ok yağmurunda askerlerin içinden geçiyoruz"): oyundaki gibi
		# yumuşak itilir, düz çizgiden bir kişi genişliği sapabilir
		if p.has_method("_separate_from_persons"):
			p.call("_separate_from_persons")
		_glide["left"] = float(_glide["left"]) - st
		if float(_glide["left"]) <= 0.001:
			_glide = {}
	if _walk_to != Vector3.INF:
		var to := _walk_to - p.global_position
		if Vector2(to.x, to.z).length() < 0.3:
			Input.action_release("move_forward")
			p.speed_mult = 1.0
			_walk_to = Vector3.INF
		else:
			p.speed_mult = _walk_mult
			if _pan.is_empty():
				p.rotation.y = lerp_angle(p.rotation.y, atan2(-to.x, -to.z), clampf(delta * 4.0, 0.0, 1.0))
			Input.action_press("move_forward")


## Adım yardımcıları: geçerli sahne; replikleri seslendirme süresince oynat
func sc() -> Node:
	return get_tree().current_scene


## Ekranda replik yok (pencere bir sözün ortasında açılmasın)
func quiet() -> bool:
	return not _line_on


## Ekranda en az sn saniyedir replik yok
var _sus_t := 0.0
func sakin(sn: float) -> bool:
	_sus_t = 0.0 if _line_on else _sus_t + 0.1
	return _sus_t >= sn


func unbag(id: String) -> bool:
	GameState.bag.erase(id)
	return true


func pace_on() -> bool:
	GameState.pace = true
	return true


## Yürüyüş çekiminin kişileri (yuruyen.gd): ilk çağrıda kurulur, hazır olunca true
func yuruyenler(basla := false) -> bool:
	var y: Node = sc().get_node_or_null("Yuruyenler")
	if y == null:
		y = load("res://tests/_cevre/fragman/yuruyen.gd").new()
		y.name = "Yuruyenler"
		sc().add_child(y)
		y.kur(sc())
	y.yuru = y.yuru or basla
	return y.hazir()


## Koşul yardımcısı: oyuncu sahnede ve serbest
func loose() -> bool:
	var p := _player()
	return p != null and not p.frozen


func _end_drive() -> void:
	for a in ["move_forward", "jump", "sprint", "dive"]:
		Input.action_release(a)
	var p := _player()
	if p:
		p.speed_mult = 1.0
	_drive = ""
	_nohands = false
	_steps = []
	_walk_to = Vector3.INF


# ---------------------------------------------------------------- koşul yardımcıları (Expression)

func _player() -> Player:
	var s := get_tree().current_scene
	if s == null:
		return null
	var p = s.get("player")
	return p if p is Player and is_instance_valid(p) else null


func _nodes(cls: String) -> Array:
	var got: Array = _cache.get(cls, [])
	got = got.filter(func(n): return is_instance_valid(n))
	if got.is_empty() and get_tree().current_scene:
		for n in get_tree().current_scene.find_children("*", "", true, false):
			var sc: Script = n.get_script()
			if sc and sc.get_global_name() == cls:
				got.append(n)
		_cache[cls] = got
	return got


## cls sınıfından bir düğümün prop'u val mi (ör. on('Duel', 'active'))
func on(cls: String, prop: String, val: Variant = true) -> bool:
	for n in _nodes(cls):
		if n.get(prop) == val:
			return true
	return false


## 30o: oyuncu tüfekçinin kulesinin tepesinde (merdivenden çıkmış)
func kule_ustu() -> bool:
	var p := _player()
	return p != null and p.ladder == null and p.global_position.y > Blachernae.WALL_H + 4.0


## Tüfek nişanda (görüş daralmış, tüfek göz hizasında)
func gun_aimed() -> bool:
	for n in _nodes("Handgun"):
		if float(n.get("_aim")) > 0.85:
			return true
	return false


## Etkin ve boşta olmayan (doldurma/nişan adımında) top ya da tüfek
func busy(cls: String) -> bool:
	for n in _nodes(cls):
		if n.get("state") != null and str(n.get("state")) not in ["idle", "done", ""]:
			if n.get("active") == null or n.get("active") == true:
				return true
	return false


## Nihat'ın güçleri elde ve oyuncu serbest
func flyable() -> bool:
	var p := _player()
	return p != null and p.powers != null and p.powers.can_fly and not p.frozen and _t > 3.0


## Bölüm betiğindeki bir değişken (ör. sv('_stone_falling'))
func sv(name: String) -> Variant:
	var s := get_tree().current_scene
	return s.get(name) if s else null


## Büro derlemesi (BURO_REEL): anları sırayla oynatır; her anın ve kesmenin karesi günlüğe (kurgu için)
var _buro_done := false


func buro_bitti() -> bool:
	return _buro_done


func _buro_cam(p: Player, cam: Array) -> void:
	p.global_position = cam[0]
	p.velocity = Vector3.ZERO
	var yp := _yaw_pitch(p, cam[1])
	p.rotation.y = yp.x
	p.camera.rotation = Vector3(yp.y, 0.0, 0.0)
	p.camera.set("fov", float(cam[2]))


func buro_reel() -> void:
	_buro_done = false
	var b: Node = sv("bureau")
	var p := _player()
	if b == null or p == null:
		push_error("MONTAGE buro_reel: büro ya da oyuncu yok")
		_buro_done = true
		return
	var sel: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("anlar="):
			sel = Array(a.trim_prefix("anlar=").split(",")).map(func(x): return int(x))
	# İlk replik pencere açılmadan (kara girişte) başlarsa, pencere açılırken "önceki sahnenin sesi" diye
	# susturuluyordu (Napolyon'un ilk repliği sessiz kalmıştı): pencere açılana dek beklenir
	while not _in_window:
		await get_tree().process_frame
	var fg: Dictionary = b.get("_fg")
	_buro_bekci(p, fg.values())
	for i in BURO_REEL.size():
		if not sel.is_empty() and not (i in sel):
			continue
		var sh: Array = BURO_REEL[i]
		_buro_cam(p, sh[0])
		print("MONTAGE buro an=%d frame=%d" % [i, Engine.get_process_frames()])
		await _wait(0.55)
		for l: Array in sh[1]:
			if not is_instance_valid(b):
				_buro_done = true
				return
			if l.size() > 4:
				_buro_cam(p, l[4])
				print("MONTAGE buro kesme an=%d frame=%d" % [i, Engine.get_process_frames()])
			b.set("_fg_busy", true)
			# Süre, ara ve bakışlar oyundakiyle aynı yerden: elle yazılan süre, sesler yenilenince sözü kesiyor ya da boşluk bırakıyordu
			var satirlar: Array = sh[1]
			var sira := satirlar.find(l)
			await _wait(float(b.call("_fg_satir", l, satirlar[sira + 1] if sira + 1 < satirlar.size() else [])))
		b.call("_fg_birak")
		await _wait(0.5)
		print("MONTAGE buro an=%d son frame=%d" % [i, Engine.get_process_frames()])
	b.set("_fg_busy", false)
	_buro_done = true


## Kameranın dibine gelen (ışınlanmadan sonra yanından geçen) figür dışı kişiler kadrajı kapatmasın: 1,3 m içindekiler
## çekim boyunca gizlenir, günlüğe yazılır
func _buro_bekci(p: Player, keep: Array) -> void:
	var people: Array = get_tree().current_scene.find_children("*", "Person", true, false)
	var hidden := {}
	while not _buro_done and is_instance_valid(p):
		for n in people:
			if not is_instance_valid(n) or n in keep or hidden.has(n):
				continue
			var q: Node3D = n
			var d := Vector2(q.global_position.x - p.global_position.x, q.global_position.z - p.global_position.z).length()
			if d < 1.3 and q.is_visible_in_tree():
				q.visible = false
				hidden[n] = true
				print("MONTAGE buro gizle %s spk=%s konum=%s frame=%d" % [q.get_path(), str(q.get_meta("spk", "")), str(q.global_position.snapped(Vector3.ONE * 0.1)), Engine.get_process_frames()])
		await get_tree().process_frame


## Göz denetimi (büro): bu kişilerin göz bebeği zorla aşağıda ve yanda; kamera yüzlerinin önüne gider
func goz_asagi(kim: Array) -> void:
	for k in kim:
		var g: Variant = (sv("bureau").get("_fg")[k] as Node).get_node_or_null("GDeri")
		if g and g._yuz and g._yuz.kirp and g._yuz.kirp.goz:
			g._yuz.kirp.goz.zorla = Vector2(0.2, -0.28)


## Bu kişilerin şimdiye kadarki kırpma sayısı (günlüğe)
func kirpma_say(kim: Array) -> void:
	for k in kim:
		var g: Variant = (sv("bureau").get("_fg")[k] as Node).get_node_or_null("GDeri")
		if g and g._yuz and g._yuz.kirp:
			print("MONTAGE kirpma %s=%d frame=%d" % [k, g._yuz.kirp.kez, Engine.get_process_frames()])


func yuze_git(kim: String) -> void:
	var n: Node3D = sv("bureau").get("_fg")[kim]
	var bas: Vector3 = n.rig.head.global_position + Vector3(0, 0.1, 0)
	var on: Vector3 = n.rig.head.global_basis.z
	var p := _player()
	p.global_position = Vector3(bas.x, n.global_position.y + 0.05, bas.z) + Vector3(on.x, 0, on.z).normalized() * 1.0
	p.velocity = Vector3.ZERO
	p.camera.set("fov", 22.0)
	var yp := _yaw_pitch(p, bas)
	p.rotation.y = yp.x
	p.camera.rotation = Vector3(yp.y, 0.0, 0.0)


## Bölüm betiğindeki bir düğüm sahnede ve görünür mü (ör. shown('_pole'))
func shown(name: String) -> bool:
	var n: Variant = sv(name)
	return n is Node3D and is_instance_valid(n) and (n as Node3D).is_visible_in_tree()


func ladder() -> bool:
	var p := _player()
	return p != null and p.ladder != null


func flying() -> bool:
	var p := _player()
	return p != null and p.powers != null and p.powers.flying


## Oyuncu en az secs saniyedir serbestçe yürüyor
func walking(secs: float) -> bool:
	return _walk_t >= secs


func after(secs: float) -> bool:
	return _t >= secs
