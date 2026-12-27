extends RefCounted
## Beden dili önce/sonra çekimleri ("-- set=story_hareket"): konuşan kişi yakından, oyuncunun durduğu yerden. montage.gd okur
const CLIPS := [
	# 0 Eli dolu konuşan: Nihat sözleşmeyi tutuyor, öbür eliyle anlatıyor
	{"id": "nihat_form", "ch": "17", "v": "", "pace": true, "when": "said('D17_N_04')", "lead": 0.0, "dur": 11.0, "wait": 2400.0, "tail": 0.0,
		"drive": "steps", "nohands": true, "cap": ["", ""], "steps": [
			{"t": 0.0, "do": "_player().camera.set('fov', 24.0)"},
			{"t": 0.0, "aim": ["sv('nihat')", 1.15, 0.05]},
		]},
	# 1 Asker: Dizdar Firuz Ağa gemiyi gösterir, emir verir
	{"id": "firuz_emir", "ch": "33o", "v": "", "pace": true, "pace_key": "D33O_M_DONE", "when": "said('D33O_FZ_02')", "lead": 0.0, "dur": 11.0,
		"wait": 3000.0, "tail": 0.0, "drive": "steps", "nohands": true, "cap": ["", ""], "steps": [
			{"t": 0.0, "do": "_player().camera.set('fov', 24.0)"},
			{"t": 0.0, "aim": ["sv('firuz')", 1.15, 0.05]},
		]},
	# 2 Pazar yolunda üç kişi: yürüyüş, köşe, durma, geri dönüş (ordugâh pazarı, 6)
	{"id": "sokak_yuru", "ch": "6", "v": "", "bot": false, "when": "after(5.0) and yuruyenler()", "lead": 0.0, "dur": 11.0, "wait": 600.0, "tail": 0.0,
		"drive": "steps", "nohands": true, "cap": ["", ""], "steps": [
			{"t": 0.0, "kam": [Vector3(0.9, 1.62, 13.0), Vector3(0.9, 0.95, 6.0), Vector3(0.9, 1.62, 13.0), Vector3(0.9, 0.95, 6.0), 40.0, 11.0]},
			{"t": 0.0, "do": "yuruyenler(true)"},
		]},
	# 3 Dinleyen: Mehmed, Vlad ile Tolga'yı dinler; söz el değiştirdikçe önce gözü, sonra başı, sonra gövdesi döner (Edirne, 1444)
	{"id": "mehmed_dinler", "ch": "17", "v": "edirne_policy", "pace": true, "pace_key": "D17E_R_03", "when": "said('D17E_V_POL')", "lead": 0.0,
		"dur": 12.0, "wait": 4000.0, "tail": 0.0, "drive": "steps", "nohands": true, "cap": ["", ""], "steps": [
			{"t": 0.0, "do": "_player().camera.set('fov', 24.0)"},
			{"t": 0.0, "aim": ["sv('mehmed')", 1.2, 0.05]},
		]},
	# 4 Dinleyen, kısa (Zaman Bürosu; "anlar=9" ile): Edison boydan, ortada: Tesla'yı dinler, söz ona geçer, yine dinler.
	# 11,2 sn'den sonrası denetim (filmden kesilir): Edison, Tesla ve Sokrates'in göz bebeği zorla aşağıda, yakından
	{"id": "buro_dinler", "ch": "3", "v": "", "bot": false, "when": "loose() and after(20.0) and sakin(2.0)", "wait": 900.0, "lead": 0.3, "dur": 40.0,
		"until": "_drive_t > 14.4", "tail": 0.1, "drive": "steps", "nohands": true, "cap": ["", ""], "steps": [
			{"t": 0.0, "do": "sv('bureau').set('_amb_on', false)"},
			{"t": 0.0, "do": "sv('bureau').set('_wait_said', true)"},
			{"t": 0.0, "do": "buro_reel()"},
			{"t": 0.45, "pos": Vector3(14.4, 0.05, -49.6), "aim": ["sv('bureau').get('_fg')['edi']", 0.93, 0.02]},
			{"t": 0.45, "do": "_player().camera.set('fov', 38.0)"},
			{"t": 0.45, "do": "kirpma_say(['edi', 'tes'])"},
			{"t": 11.15, "do": "kirpma_say(['edi', 'tes'])"},
			{"t": 11.2, "do": "goz_asagi(['edi', 'tes', 'sok'])"},
			{"t": 11.2, "do": "yuze_git('edi')"},
			{"t": 12.2, "do": "yuze_git('tes')"},
			{"t": 13.2, "do": "yuze_git('sok')"},
		]},
]
