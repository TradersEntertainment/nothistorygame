class_name HandRig
extends Node3D
## Birinci şahıs el (v0.99.70): avuç, iki boğumlu dört parmak ve iki boğumlu başparmak; eşyaya göre tutuş pozu alır.
## Eskiden el bir top, parmaklar topun yanında üç boncuk, eşya elin önünde havada asılıydı (kullanıcı: "hepsi kötü
## duruyor"). Şimdi parmaklar eşyayı sarar, başparmak üstüne basar, eşya avucun içinde oturur.
##
## Yerel eksen (sağ el): parmaklar -Z, el sırtı +Y (avuç -Y'ye bakar), başparmak -X yanında. Bilek orijinde, avuç
## ortası (0, 0, -PALM_L/2). Kıvrım açıları derece; eksi = parmak avuca doğru bükülür.

const PALM_W := 0.078
const PALM_T := 0.026
const PALM_L := 0.082
const F_R := 0.0085                         # parmak kalınlığı (yarıçap)
const F_LEN := [[0.036, 0.034], [0.04, 0.036], [0.038, 0.034], [0.03, 0.028]]    # işaret, orta, yüzük, serçe
const F_X := [-0.027, -0.009, 0.009, 0.026]
const T_LEN := [0.034, 0.03]

## Tutuşlar. fingers: dört parmağın [kök kıvrımı, uç kıvrımı]; spread: parmakların yana açılması; thumb: [yana (Y),
## öne-aşağı (X), kök kıvrımı, uç kıvrımı]; rig: avucun el düğümündeki dönüşü (z −80: el sıkışma duruşu, avuç sola;
## z 180: avuç yukarı); at: eşyanın tutulan noktasının avuç uzayındaki yeri; rot: eşyanın dönüşü; s: ölçek; grip: eşya
## modelinde tutulan nokta (Items.build birimiyle). Avucun iç yüzü y = −PALM_T/2; tutulan şey y < 0'da durur.
##   Silindir tutuşu: eşyanın ekseni avucun enine (yerel X) yatar, parmaklar önden sarar, başparmak üst uçta;
##   rot (0, 0, 90) eşyanın "yukarı"sını (+Y) yerel −X'e (el sıkışma duruşunda yukarı) çevirir.
##   Düz tutuş: eşya avuçta yatar, yüzü avuçtan dışa (yerel −Y) bakar: rot (0, 0, 180).
const GRIPS := {
	"thermos": {"rig": Vector3(8, -12, -80), "fingers": [[-80, -75], [-82, -75], [-84, -75], [-86, -75]], "spread": [0, 0, 0, 0],
		"thumb": [-30, -25, -35, -30], "at": Vector3(0.0, -0.037, -0.058), "rot": Vector3(0, 0, 90), "s": 0.3, "grip": Vector3(0, 0.22, 0)},
	"cologne": {"rig": Vector3(8, -12, -80), "fingers": [[-80, -75], [-82, -75], [-84, -75], [-86, -75]], "spread": [0, 0, 0, 0],
		"thumb": [-30, -25, -35, -30], "at": Vector3(0.0, -0.038, -0.058), "rot": Vector3(0, 0, 90), "s": 0.5, "grip": Vector3(0, 0.12, 0)},
	"lighter": {"rig": Vector3(8, -12, -80), "fingers": [[-88, -85], [-92, -85], [-95, -85], [-98, -85]], "spread": [0, 0, 0, 0],
		"thumb": [-45, -30, -60, -50], "at": Vector3(0.0, -0.024, -0.058), "rot": Vector3(0, 0, 90), "s": 0.48, "grip": Vector3(0, -0.04, 0)},
	# Düz tutuş: avuç yukarı, eşya avuçta yatar (yüzü yukarı/bakana), parmak uçları uzak kenarı, başparmak yan kenarı tutar
	"phone": {"rig": Vector3(50, 20, 180), "root": [Vector3(-0.1, 0.07, 0.04), Vector3(0, 0, 0)], "fingers": [[-6, -12], [-6, -12], [-7, -12], [-8, -12]], "spread": [3, 0, -3, -6],
		"thumb": [-40, 10, -10, -10], "at": Vector3(0.0, -0.016, -0.11), "rot": Vector3(0, 0, 180), "s": 0.46, "grip": Vector3.ZERO},
	"powerbank": {"rig": Vector3(50, 20, 180), "root": [Vector3(-0.1, 0.07, 0.04), Vector3(0, 0, 0)], "fingers": [[-18, -62], [-20, -62], [-22, -62], [-24, -62]], "spread": [3, 0, -3, -6],
		"thumb": [-40, 10, -10, -10], "at": Vector3(0.0, -0.014, -0.088), "rot": Vector3(0, 0, 180), "s": 0.38, "grip": Vector3.ZERO},
	"book": {"rig": Vector3(50, 20, 180), "root": [Vector3(-0.1, 0.07, 0.04), Vector3(0, 0, 0)], "fingers": [[-6, -12], [-6, -12], [-7, -12], [-8, -12]], "spread": [3, 0, -3, -6],
		"thumb": [-40, 10, -10, -10], "at": Vector3(0.008, -0.016, -0.095), "rot": Vector3(0, 0, 180), "s": 0.26, "grip": Vector3.ZERO},
	"cube": {"rig": Vector3(50, 20, 180), "root": [Vector3(-0.1, 0.07, 0.04), Vector3(0, 0, 0)], "fingers": [[-55, -70], [-58, -70], [-60, -70], [-62, -70]], "spread": [3, 0, -3, -6],
		"thumb": [-60, -20, -40, -30], "at": Vector3(0.0, -0.014, -0.05), "rot": Vector3(0, 25, 180), "s": 0.27, "grip": Vector3(0, 0, 0)},
	# Saplı tutuş (kumanda, selfie çubuğu, bant, leblebi kesesinin ağzı): silindir tutuşunun eğik hâli
	"remote": {"rig": Vector3(8, -12, -80), "fingers": [[-60, -62], [-62, -62], [-64, -62], [-66, -62]], "spread": [0, 0, 0, 0],
		"thumb": [-30, -25, -35, -30], "at": Vector3(0.0, -0.042, -0.06), "rot": Vector3(0, 90, 90), "s": 0.8, "grip": Vector3(0, -0.025, -0.045)},
	"selfie": {"rig": Vector3(8, -12, -80), "fingers": [[-82, -78], [-84, -78], [-86, -78], [-88, -78]], "spread": [0, 0, 0, 0],
		"thumb": [-45, -28, -60, -50], "at": Vector3(0.0, -0.022, -0.058), "rot": Vector3(0, -50, 165), "s": 0.34, "grip": Vector3(-0.42, 0.02, 0)},
	"tape": {"rig": Vector3(50, 20, 180), "root": [Vector3(-0.1, 0.07, 0.04), Vector3(0, 0, 0)], "fingers": [[-40, -60], [-42, -60], [-44, -60], [-46, -60]], "spread": [3, 0, -3, -6],
		"thumb": [-40, 10, -10, -10], "at": Vector3(0.0, -0.016, -0.07), "rot": Vector3(0, 0, 180), "s": 0.32, "grip": Vector3.ZERO},
	"chickpeas": {"rig": Vector3(50, 20, 180), "root": [Vector3(-0.1, 0.07, 0.04), Vector3(0, 0, 0)], "fingers": [[-50, -50], [-50, -50], [-50, -50], [-50, -50]], "spread": [3, 0, -3, -6],
		"thumb": [-40, 10, -10, -10], "at": Vector3(0.0, -0.016, -0.065), "rot": Vector3(90, 0, 180), "s": 0.46, "grip": Vector3(0, 0.11, -0.047)},     # kese kağıdının arka yüzü
	# W20 FX-E (3. tur, #3d): kâğıdı / kartı verirken yan çimdik: el tokalaşma duruşunda, yaprak işaretin yanıyla başparmağın
	# altı arasında; el öne ve yukarı eğik, yaprağın yüzü verene dönük (yatayken elin arkasında kalıyordu). Soketin yeri başparmak ucundan (kart_tak)
	"kart": {"rig": Vector3(34, -16, -62), "fingers": [[-46, -58], [-58, -62], [-66, -64], [-72, -66]], "spread": [0, 0, 0, 0],
		"thumb": [-62, -8, 0, -14], "at": Vector3(-0.04, -0.02, -0.1), "rot": Vector3(0, 0, 90), "s": 1.0, "grip": Vector3.ZERO},
	# İki elle tutulan yuvarlak sap (kazan küreği): dört parmak sapı sarar, başparmak karşıdan kapanır
	"sap": {"rig": Vector3(8, -12, -80), "fingers": [[-96, -40], [-100, -40], [-100, -40], [-96, -44]], "spread": [0, 0, 0, 0],
		"thumb": [-30, -10, -40, -50], "at": Vector3(0.0, -0.03, -0.066), "rot": Vector3(0, 0, 90), "s": 1.0, "grip": Vector3.ZERO},
	# Kılıç kabzası: sap parmak köklerinin dibinde, dört parmak boydan sarar, başparmak üstlerine kapanır
	"kilic": {"rig": Vector3(8, -12, -80), "fingers": [[-80, -40], [-70, -40], [-68, -30], [-52, -24]], "spread": [0, 0, 0, 0],
		"thumb": [-42, 14, -60, -60], "at": Vector3(0.0, -0.031, -0.064), "rot": Vector3(0, 0, 90), "s": 1.0, "grip": Vector3.ZERO},
	"open": {"rig": Vector3(8, -8, -20), "fingers": [[-25, -30], [-28, -30], [-30, -32], [-34, -34]], "spread": [5, 0, -5, -10],
		"thumb": [10, 10, -10, -10], "at": Vector3.ZERO, "rot": Vector3.ZERO, "s": 1.0, "grip": Vector3.ZERO},
}

## G28b: model kipi (GModel.acik() ve kol modeli varken). Görünen el gerçek ön kol + el modeli (tools/kol/iskelet.py:
## parmak iskeletli GLB). palm/fingers/thumb/socket düğümleri aynen kurulur ve sürülür (bölümler, oyuncu, GRIPS onları
## okur/yazar); model kemikleri her karede onlardan okunur: avucun dönüşü burulma (Z) + bükülme olarak ayrılır, burulma
## bütün ön kola (bilek kesiti korunur, şeker sarması yok), bükülme bileğe; parmak kemikleri düğümlerin dönüşünü kendi
## eksenlerinde alır (kök → kök, uç → orta boğum, üçüncü boğum ortanın UC_ORAN'ı); başparmak yön düğümünün nötrden farkını.
## Sol el (ölçeği x −1 olan HandRig) modeli çalışma anında aynalanmış ağ ve iskeletle kurar (önbellekli; negatif ölçek
## kalmaz). Kapalıyken (GMODEL=0) bugünkü prosedürel el bit bit aynı.
const KOL_DIZIN := "res://assets/models/g/kol/iskeletli/"
const UC_ORAN := 0.67
## Kol modelinin ölçüleri (tools/kol/iskeletli/olcu.json): avucun iç yüzü (y, avuç ortası). Tutulan eşya avucun iç yüzüne
## göre oturur: prosedürel avucun iç yüzü −PALM_T/2; model avucu kalın olduğundan soket o kadar aşağı iner.
## boy: bilekten orta parmak ucuna (ShadowBody el kemiği).
const KOL_OLCU := {
	"kol_tolga": {"ic": -0.0284, "boy": 0.189},
	"kol_tolga_pijama": {"ic": -0.0219, "boy": 0.144},
	"kol_tolga_kaftan": {"ic": -0.0284, "boy": 0.189},      # eli kol_tolga'nın (EL_KOLU)
	"kol_hikmet": {"ic": -0.0351, "boy": 0.18},
	"kol_nihat": {"ic": -0.0282, "boy": 0.179},
}
## Model elde GRIPS'ten farklı alanlar, kol başına (yalnız fark; "s" ve "grip" asla: eşyanın boyu ve oturtması değişmez).
## Model parmaklar prosedürelden uzun ve avuç kalın: aynı açılarla eşyanın içine giriyordu. Değerler ölçümle uydurulur
## (tests/_kol28b/el_galeri.gd --uydur: soket avuç normali boyunca açık elin eşyaya ≤ 1 mm girdiği en yakın yere, her
## parmak eşyanın dışbükey kabuğuna ≤ 1,5 mm girene kadar kıvrılır, başparmak yönü ızgarayla). Burada olmayan tutuşta
## soket model avucunun iç yüzüne iner (KOL_OLCU "ic").
const GRIPS_MODEL := {
	"kol_tolga": {
		"sap": {"at": Vector3(0, -0.043, -0.066), "fingers": [[-102, -30], [-110, -6], [-100, -12], [-90, -87]], "thumb": [5, 10, -60, -75]},
		"kilic": {"at": Vector3(-0.004, -0.043, -0.077), "fingers": [[-84, -47], [-76, -39], [-75, -28], [-59, -14]], "thumb": [-42, 14, -60, -60]},      # arac/tutus_uydur.py kol_tolga 0.0176
		"remote": {"at": Vector3(0, -0.053, -0.06), "fingers": [[-63, -65], [-56, -56], [-61, -59], [-59, -56]], "thumb": [-60, -10, 0, 0]},
		"phone": {"at": Vector3(0, -0.027, -0.11), "fingers": [[-4, -8], [-1, -3], [0, -1], [-4, -6]], "thumb": [-40, 10, -6, -6]},
		"lighter": {"at": Vector3(0, -0.052, -0.058), "fingers": [[-84, -81], [-101, -94], [-105, -94], [-103, -89]], "thumb": [-60, -15, -90, -75]},
		"book": {"at": Vector3(0.008, -0.031, -0.095), "fingers": [[-16, -32], [-11, -22], [-8, -14], [0, -1]], "thumb": [-40, 10, -11, -11]},
		"chickpeas": {"at": Vector3(0, -0.033, -0.065), "fingers": [[-58, -58], [-45, -45], [-45, -45], [-37, -37]], "thumb": [-55, 10, -15, -15]},
		"powerbank": {"at": Vector3(0, -0.027, -0.088), "fingers": [[-31, -108], [-21, -65], [-20, -56], [-25, -65]], "thumb": [-55, 10, -14, -14]},
		"tape": {"at": Vector3(0, -0.024, -0.07), "fingers": [[-44, -66], [-34, -48], [-33, -45], [-23, -30]], "thumb": [-55, 10, -15, -15]},
		"thermos": {"at": Vector3(0, -0.051, -0.058), "fingers": [[-72, -67], [-61, -56], [-63, -56], [-56, -49]], "thumb": [-75, 5, -38, -33]},
		"selfie": {"at": Vector3(0, -0.063, -0.058), "fingers": [[-29, -27], [-46, -43], [-103, -94], [-101, -90]], "thumb": [-45, -28, 0, 0]},
		"cologne": {"at": Vector3(0, -0.056, -0.058), "fingers": [[-64, -60], [-53, -49], [-55, -49], [-47, -41]], "thumb": [-60, 5, -42, -36]},
		"cube": {"at": Vector3(0, -0.023, -0.05), "fingers": [[-85, -108], [-58, -70], [-60, -70], [-96, -108]], "thumb": [-60, 10, -56, -42]},
	},
	"kol_tolga_pijama": {
		"sap": {"at": Vector3(0, -0.037, -0.066), "fingers": [[-44, -48], [-50, -39], [-36, -48], [-20, -6]], "thumb": [-55, -20, -60, 0]},
		"remote": {"at": Vector3(0, -0.031, -0.06), "fingers": [[-24, -25], [-31, -31], [-29, -28], [-16, -15]], "thumb": [-30, 20, -7, -6]},
		"phone": {"at": Vector3(0, -0.019, -0.11), "fingers": [[-5, -10], [0, -1], [-2, -4], [-24, -36]], "thumb": [-40, 10, 0, 0]},
		"lighter": {"at": Vector3(0, -0.013, -0.058), "fingers": [[-70, -68], [-101, -94], [-105, -94], [-103, -89]], "thumb": [-60, -30, 0, 0]},
		"book": {"at": Vector3(0.008, -0.025, -0.095), "fingers": [[-7, -13], [-4, -8], [-3, -6], [-6, -9]], "thumb": [-40, 10, 0, 0]},
		"chickpeas": {"at": Vector3(0, -0.021, -0.065), "fingers": [[-22, -22], [-17, -17], [-12, -12], [-62, -62]], "thumb": [-70, 25, -15, -15]},
		"powerbank": {"at": Vector3(0, -0.023, -0.088), "fingers": [[-16, -56], [-4, -12], [-8, -22], [-42, -108]], "thumb": [-40, 10, 0, 0]},
		"tape": {"at": Vector3(0, -0.019, -0.07), "fingers": [[-14, -21], [-10, -15], [-7, -9], [-83, -108]], "thumb": [-40, 10, 0, 0]},
		"thermos": {"at": Vector3(0, -0.07, -0.058), "fingers": [[-52, -49], [-45, -41], [-46, -41], [-34, -30]], "thumb": [-30, -25, 0, 0]},
		"selfie": {"at": Vector3(0, -0.011, -0.058), "fingers": [[0, 0], [-25, -23], [-64, -58], [-101, -90]], "thumb": [-75, -43, 0, 0]},
		"cologne": {"at": Vector3(0, -0.075, -0.058), "fingers": [[-44, -41], [-37, -34], [-38, -34], [-103, -90]], "thumb": [-30, -25, 0, 0]},
		"cube": {"at": Vector3(0, -0.01, -0.05), "fingers": [[-49, -63], [-35, -42], [-42, -49], [-62, -70]], "thumb": [-60, 25, -28, -21]},
	},
	"kol_hikmet": {
		"remote": {"at": Vector3(0, -0.056, -0.06), "fingers": [[-48, -50], [-50, -50], [-61, -59], [-49, -46]], "thumb": [-30, 5, -21, -18]},
		"phone": {"at": Vector3(0, -0.034, -0.11), "fingers": [[-18, -36], [-4, -8], [0, -1], [-2, -3]], "thumb": [-40, 10, 0, 0]},
		"lighter": {"at": Vector3(0, -0.059, -0.058), "fingers": [[-66, -64], [-64, -60], [-105, -94], [-103, -89]], "thumb": [-45, 0, -72, -60]},
		"book": {"at": Vector3(0.008, -0.034, -0.095), "fingers": [[-18, -36], [-9, -18], [-7, -11], [-1, -1]], "thumb": [-70, 25, 0, 0]},
		"chickpeas": {"at": Vector3(0, -0.038, -0.065), "fingers": [[-50, -50], [-43, -43], [-43, -43], [-30, -30]], "thumb": [-40, 10, -15, -15]},
		"powerbank": {"at": Vector3(0, -0.03, -0.088), "fingers": [[-31, -108], [-29, -90], [-15, -43], [-10, -25]], "thumb": [-70, 25, 0, 0]},
		"tape": {"at": Vector3(0, -0.029, -0.07), "fingers": [[-38, -57], [-29, -42], [-24, -33], [-11, -15]], "thumb": [-40, 10, 0, 0]},
		"thermos": {"at": Vector3(0, -0.06, -0.058), "fingers": [[-60, -56], [-57, -53], [-59, -53], [-43, -37]], "thumb": [-30, -10, 0, 0]},
		"selfie": {"at": Vector3(0, -0.078, -0.058), "fingers": [[-102, -97], [-34, -31], [-103, -94], [-101, -90]], "thumb": [-45, -28, 0, 0]},
		"cologne": {"at": Vector3(0, -0.065, -0.058), "fingers": [[-48, -45], [-49, -45], [-50, -45], [-39, -34]], "thumb": [-45, 5, -49, -42]},
		"cube": {"at": Vector3(0, -0.033, -0.05), "fingers": [[-85, -108], [-52, -63], [-54, -63], [-46, -52]], "thumb": [-45, -5, -56, -42]},
	},
	"kol_nihat": {
		# Paradoks Tarayıcısı (Player.tarayici_kur; yalnız Nihat): telefonun düz tutuşu, ekran bakana
		"scanner": {"rig": Vector3(50, 20, 180), "root": [Vector3(-0.1, 0.07, 0.04), Vector3(0, 0, 0)], "spread": [3, 0, -3, -6],
			"rot": Vector3(0, 0, 180), "at": Vector3(0, -0.06, -0.1), "fingers": [[-5, -7], [-2, -3], [0, 0], [-7, -11]],
			"thumb": [-40, 10, -14, -14]},
		"remote": {"at": Vector3(0, -0.046, -0.06), "fingers": [[-51, -53], [-46, -46], [-58, -56], [-53, -50]], "thumb": [-30, 5, -52, -45]},
		"phone": {"at": Vector3(0, -0.021, -0.11), "fingers": [[-4, -8], [0, 0], [-4, -7], [-24, -36]], "thumb": [-40, 10, -12, -12]},
		"lighter": {"at": Vector3(0, -0.054, -0.058), "fingers": [[-62, -60], [-101, -94], [-105, -94], [-103, -89]], "thumb": [-45, -30, 0, 0]},
		"book": {"at": Vector3(0.008, -0.023, -0.095), "fingers": [[-10, -20], [-6, -12], [-3, -6], [-4, -5]], "thumb": [-55, 10, -13, -13]},
		"chickpeas": {"at": Vector3(0, -0.03, -0.065), "fingers": [[-43, -43], [-35, -35], [-40, -40], [-105, -105]], "thumb": [-85, -5, -15, -15]},
		"powerbank": {"at": Vector3(0, -0.021, -0.088), "fingers": [[-28, -96], [-11, -34], [-29, -81], [-42, -108]], "thumb": [-40, 10, -15, -15]},
		"tape": {"at": Vector3(0, -0.02, -0.07), "fingers": [[-32, -48], [-25, -36], [-29, -39], [-28, -36]], "thumb": [-85, -5, -15, -15]},
		"thermos": {"at": Vector3(0, -0.066, -0.058), "fingers": [[-56, -53], [-49, -45], [-59, -53], [-52, -45]], "thumb": [-30, -25, 0, 0]},
		"selfie": {"at": Vector3(0, -0.017, -0.058), "fingers": [[-20, -19], [-50, -47], [-103, -94], [-101, -90]], "thumb": [-75, -28, -18, -15]},
		"cologne": {"at": Vector3(0, -0.056, -0.058), "fingers": [[-48, -45], [-41, -37], [-46, -41], [-34, -30]], "thumb": [0, -10, -3, -3]},
		"cube": {"at": Vector3(0, -0.023, -0.05), "fingers": [[-55, -70], [-43, -52], [-66, -77], [-96, -108]], "thumb": [-75, -5, -36, -27]},
	},
}

## Kumaş dokusu ve kabartması pişmiş kollar (arac/kol_kumas.py): yün dokuma, kırışık, paça dikişi, düğme
## Nihat: yalnız doku; kumaşın iki ayrı tonu (gri ve zeytin yamalar) paltosunun ölçülmüş grisinde birleşti
const KUMAS := {"kol_tolga": ["res://scripts/player/kol_tolga_kumas.res", "res://scripts/player/kol_tolga_kumas_n.res"],
	"kol_nihat": ["res://scripts/player/kol_nihat_kumas.res"]}
## Kaftanlı kol: eli, tutuşları ve alttaki ceket kolu kol_tolga'nın, üstüne kaftanın kolu giyilir [sağ, sol, doku]. Kaftanlı
## kolun kendi modelinde bilek avucun ortasındaydı (parmak kökü bilekten 2 cm): eşya açık elin üstünde havada duruyordu.
## Kumaş o modelden ayrıldı; dokusu da onun içinden (yanına çıkarılmış jpg eski bir modelindi, kolda ten yamaları vardı).
const EL_KOLU := {"kol_tolga_kaftan": "kol_tolga"}
const YEN := {"kol_tolga_kaftan": ["res://scripts/player/kol_kaftan_yen.res", "res://scripts/player/kol_kaftan_yen_sol.res",
	"res://scripts/player/kol_kaftan_doku.res"]}
var kol := ""                    # kol modeli adı (boş: prosedürel); kol_kur() ile değişir
var _model: Node3D
var _iskelet: Skeleton3D
var _kem := {}                   # kemik adı → indeks
var _rest := {}                  # kemik adı → rest yerel dönüş (aynalanmamış)
var _rest_p := {}                # kemik adı → rest yerel konum (aynalanmamış)
var _ayna := false
var _prosedurel: Array = []      # prosedürel ağlar (model kipinde gizli)
static var _sahneler := {}       # ad → PackedScene
static var _istek := {}          # ad → yol (önden yükleme)
static var _ayna_onbellek := {}  # ad → [ArrayMesh, Skin, rests: Array[Transform3D]]
static var _malz := {}           # ad → Material

var skin := Color("e6ad88")
var sleeve := Color("2b2f38")
var cuff := Color("f4f1ea")
var stripe := Color(0, 0, 0, 0)      # a > 0: çizgili (pijama) kol
var palm: Node3D
var fingers: Array = []          # [[kök, uç], ...] eklem düğümleri
var thumb: Array = []            # [yön, kök, uç]
var socket: Node3D               # eşyanın takıldığı yer (avuç uzayı)
var grip := "open"


func _init(p_skin := Color("e6ad88"), p_sleeve := Color("2b2f38"), p_cuff := Color("f4f1ea")) -> void:
	skin = p_skin
	sleeve = p_sleeve
	cuff = p_cuff
	name = "HandRig"


func _ready() -> void:
	_build()
	var ss0 := get_node_or_null("SleeveSet")
	for n in find_children("*", "MeshInstance3D", true, false):
		if ss0 == null or not ss0.is_ancestor_of(n):       # kolluk ayrı (restyle yeniden kurar)
			_prosedurel.append(n)
	if kol != "":
		_kur_model()
	if _model == null:
		set_process(false)
	pose("open")
	LoadingScreen.nabiz("el")      # oyuncunun iki eli art arda kuruluyor: yükleme örtüsü arada canlı kalsın


func _seg(parent: Node3D, length: float, r: float, c: Color) -> void:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = length + r * 2.0
	m.radial_segments = 8
	m.rings = 2
	Props._place(parent, m, Vector3(0, 0, -length * 0.5), c, Vector3(90, 0, 0), 0.0)


## Kolluk: kol ve manşet bileğin arkasında. stripe.a > 0: pijama kolu (çizgili).
func _build_sleeve() -> void:
	var old := get_node_or_null("SleeveSet")
	if old:
		remove_child(old)
		old.queue_free()
	var set := Node3D.new()
	set.name = "SleeveSet"
	add_child(set)
	Props.cyl(set, 0.042, 0.18, Vector3(0, 0.002, 0.1), sleeve, Vector3(90, 0, 0), 8)
	Props.cyl(set, 0.04, 0.028, Vector3(0, 0.002, 0.012), cuff, Vector3(90, 0, 0), 8)
	if stripe.a > 0.0:
		for z: float in [0.06, 0.11, 0.16]:
			Props.cyl(set, 0.0455, 0.014, Vector3(0, 0.002, z), stripe, Vector3(90, 0, 0), 8)
	Props.strip_outlines(set)
	set.visible = _model == null


## Kolu sonradan değiştirir (Tolga pijamayı çıkarıp takıma geçer): yeni renkler ve çizgi.
func restyle(p_sleeve: Color, p_cuff: Color, p_stripe := Color(0, 0, 0, 0)) -> void:
	sleeve = p_sleeve
	cuff = p_cuff
	stripe = p_stripe
	if is_node_ready():
		_build_sleeve()


func _build() -> void:
	_build_sleeve()
	palm = Node3D.new()
	add_child(palm)
	# Avuç: yassı kutu ve yumuşak kenarlar (bilekte ve parmak köklerinde yuvarlak)
	# Avuç: tek parça yassı elips (kutu el sırtında köşeli duruyordu; kutu+top denemesi sırtta daire bırakıyordu)
	Props.ball(palm, 0.05, Vector3(0, 0, -PALM_L * 0.5), skin, Vector3(PALM_W * 1.08, PALM_T * 1.25, PALM_L * 1.12) / 0.1, 14)
	Props.ball(palm, PALM_T * 0.55, Vector3(0, 0, -0.004), skin, Vector3(PALM_W / PALM_T * 0.95, 1.0, 1.1), 8)
	Props.ball(palm, PALM_T * 0.5, Vector3(0, -0.001, -PALM_L + 0.006), skin, Vector3(PALM_W / PALM_T * 1.02, 1.0, 1.0), 10)
	# Başparmak kökündeki tümsek (avuç içi)
	Props.ball(palm, 0.02, Vector3(-PALM_W * 0.35, -0.008, -0.022), skin, Vector3(1.0, 0.8, 1.4), 8)
	for i in 4:
		var base := Node3D.new()
		base.position = Vector3(F_X[i], 0, -PALM_L)
		palm.add_child(base)
		Props.ball(base, F_R * 1.05, Vector3.ZERO, skin, Vector3.ONE, 6)
		_seg(base, F_LEN[i][0], F_R, skin)
		var tip := Node3D.new()
		tip.position = Vector3(0, 0, -F_LEN[i][0])
		base.add_child(tip)
		_seg(tip, F_LEN[i][1], F_R * 0.93, skin)
		fingers.append([base, tip])
	var tdir := Node3D.new()
	tdir.position = Vector3(-PALM_W * 0.5, -0.004, -0.018)
	palm.add_child(tdir)
	var t1 := Node3D.new()
	tdir.add_child(t1)
	Props.ball(t1, F_R * 1.25, Vector3.ZERO, skin, Vector3.ONE, 6)
	_seg(t1, T_LEN[0], F_R * 1.15, skin)
	var t2 := Node3D.new()
	t2.position = Vector3(0, 0, -T_LEN[0])
	t1.add_child(t2)
	_seg(t2, T_LEN[1], F_R * 1.05, skin)
	thumb = [tdir, t1, t2]
	socket = Node3D.new()
	socket.name = "Socket"
	palm.add_child(socket)
	Props.strip_outlines(self)


## Tutuş pozuna geçer (anında). Eşyayı tutmak için attach() ile birlikte.
var rig_override := Vector3.INF        # galeri: avucun dönüşünü denemek için


func pose(g: String) -> void:
	var d: Dictionary = tutus(g)
	grip = g
	palm.rotation_degrees = d["rig"] if rig_override == Vector3.INF else rig_override
	# Bazı tutuşlarda el bütünüyle kayar (telefon ve kitap ortaya, göz hizasına kalkar: ekran bakana döner)
	var root: Array = d.get("root", [Vector3.ZERO, Vector3.ZERO])
	position = root[0]
	rotation_degrees = root[1]
	for i in 4:
		var f: Array = d["fingers"][i]
		(fingers[i][0] as Node3D).rotation_degrees = Vector3(f[0], d["spread"][i], 0)
		(fingers[i][1] as Node3D).rotation_degrees = Vector3(f[1], 0, 0)
	var t: Array = d["thumb"]
	# Başparmak avuçtan öne çıkar, avucun karşısına döner (görsel denetim: dışarı açık başparmak eşyaya sarılmıyordu)
	(thumb[0] as Node3D).rotation_degrees = Vector3(-20 + t[1], 10 + t[0], -30)
	(thumb[1] as Node3D).rotation_degrees = Vector3(t[2], 0, 0)
	(thumb[2] as Node3D).rotation_degrees = Vector3(t[3], 0, 0)
	socket.position = d["at"]
	socket.rotation_degrees = d["rot"]
	socket.scale = Vector3.ONE * float(d["s"])
	for m in socket.get_children():
		(m as Node3D).position = -(d["grip"] as Vector3)


## Kırmızı düğmeye basma (0..1): başparmak tutuşun üstüne bir miktar daha bükülür.
func press(v: float) -> void:
	var d: Dictionary = tutus(grip)
	var t: Array = d["thumb"]
	(thumb[1] as Node3D).rotation_degrees = Vector3(t[2] - 22.0 * v, 0, 0)
	(thumb[2] as Node3D).rotation_degrees = Vector3(t[3] - 15.0 * v, 0, 0)


## Serbest el (sol el): avuç düz kalır, parmaklar tek açıyla bükülür (c: derece, 0 açık, -85 sıkı yumruk). Tutunma,
## kulaç, savrulma Player._animate_free_hand'den sürülür.
func curl(c: float) -> void:
	var k := clampf(c / -85.0, 0.0, 1.2)
	for i in 4:
		(fingers[i][0] as Node3D).rotation_degrees = Vector3(c * (0.85 + 0.04 * i), (1.5 - i) * 4.0 * (1.0 - k), 0)
		(fingers[i][1] as Node3D).rotation_degrees = Vector3(minf(c * 1.15, -8.0), 0, 0)
	# Yumrukta başparmak işaret parmağının üstüne yatar (dışarı bakmaz)
	(thumb[0] as Node3D).rotation_degrees = Vector3(-20 - 10.0 * k, 10 - 65.0 * k, -30)
	(thumb[1] as Node3D).rotation_degrees = Vector3(c * 0.35, 0, 0)
	(thumb[2] as Node3D).rotation_degrees = Vector3(c * 0.4, 0, 0)


## Yarıçapı bilinen çubuğu (ip, basamak, sırık) sarar: her boğum çubuğun yüzeyine teğet kapanır. curl(-85) ince sapa göredir; kalın
## çubukta parmaklar içinden geçip öbür yandan dümdüz çıkıyordu (sahibi, 27 Aralık). Çubuğun ekseni avucun X'i, ortası kavra_yeri(r)
func kavra(r: float) -> void:
	var ic := r + F_R
	var uz := maxf(PALM_ALT + r, ic + 0.001)
	var kok := PI * 0.5 - asin(ic / uz)
	var tegt := sqrt(uz * uz - ic * ic)
	for i in 4:
		var a: float = F_LEN[i][0]
		var b: float = F_LEN[i][1]
		if _rest_p.has(PARMAK_AD[i] + "3"):
			a = (_rest_p[PARMAK_AD[i] + "2"] as Vector3).length()
			b = (_rest_p[PARMAK_AD[i] + "3"] as Vector3).length()
		var orta := atan(maxf(a - tegt, 0.0) / ic) + atan(b * 0.5 / ic)
		(fingers[i][0] as Node3D).rotation = Vector3(-kok, 0, 0)
		(fingers[i][1] as Node3D).rotation = Vector3(-orta, 0, 0)
	# Başparmak karşı yandan gelir: çubuğun beri yüzüne teğet yatar, ucu çubuğa kapanır
	var kb := (thumb[0] as Node3D).position
	var m := kavra_yeri(r) - kb
	var d := Vector2(m.y, m.z).length()
	var egim := atan2(-m.y, -m.z) + asin(minf((r + F_R * 1.2) / d, 0.98))
	(thumb[0] as Node3D).rotation = Vector3(-egim, deg_to_rad(-KAVRA_BAS.x), deg_to_rad(KAVRA_BAS.y))
	(thumb[1] as Node3D).rotation_degrees = Vector3(KAVRA_BAS.z * 0.4, 0, 0)
	(thumb[2] as Node3D).rotation_degrees = Vector3(KAVRA_BAS.z, 0, 0)


## Kavrayan başparmak: içe dönüş, kendi ekseninde dönüş (yüzü çubuğa baksın), uç boğumun kapanması (derece)
const KAVRA_BAS := Vector3(14.0, -30.0, 38.0)


## Kavranan çubuğun ortası, bileğin yerelinde (avuç düzken)
const PALM_ALT := 0.016
static func kavra_yeri(r: float) -> Vector3:
	return Vector3(0.0, -(PALM_ALT + r), -PALM_L)


## Eşya modelini avuca takar (eskisini kaldırmaz; çağıran yönetir).
func attach(model: Node3D) -> void:
	if model.get_parent():
		model.get_parent().remove_child(model)
	socket.add_child(model)
	model.position = -(tutus(grip)["grip"] as Vector3)
	model.rotation = Vector3.ZERO
	model.scale = Vector3.ONE


## W20 FX-E (3. tur, #3d): ince yaprağı (kart, mektup) "kart" tutuşuna takar: yaprağın düzlemi avucun −X'ine dik (tokalaşma
## duruşunda yatay), uzun kenarı parmakların doğrultusunda (−Z), yakın kenarı başparmak ucunun KART_ICERI gerisinde; üst yüzü
## başparmağın derisinin altında. kutu: yaprağın kendi uzayındaki kutusu
const KART_ICERI := 0.02
const KART_BAS := 0.0085          # başparmak ucunun yarıçapı (m)
func kart_tak(m: Node3D, kutu: AABB) -> void:
	if _iskelet != null:
		_senkron()
	var ol := m.scale
	if m.get_parent():
		m.get_parent().remove_child(m)
	socket.add_child(m)
	var ni := kutu.get_shortest_axis_index()
	var ui := kutu.get_longest_axis_index()
	var b := Basis.IDENTITY
	# Avuç uzayında: ince eksen −X (yukarı), uzun eksen −Z (öne)
	b[ni] = Vector3(-1, 0, 0)
	b[ui] = Vector3(0, 0, -1)
	b[3 - ni - ui] = Vector3(0, 1, 0)
	if b.determinant() < 0.0:
		b[3 - ni - ui] = -b[3 - ni - ui]
	var uc := bas_uc()
	var boy: float = kutu.size[ui] * ol[ui]
	var orta := uc + Vector3(KART_BAS + kutu.size[ni] * ol[ni] * 0.5, 0.0, -(boy * 0.5 - KART_ICERI))
	var hb := b * Basis.from_scale(ol)
	m.transform = socket.transform.affine_inverse() * Transform3D(hb, orta - hb * kutu.get_center())


## Başparmak ucunun yastığı (avuç uzayı)
func bas_uc() -> Vector3:
	var i: int = _kem.get("Bas3", -1)
	if _iskelet != null and i >= 0:
		var x := palm.global_transform.affine_inverse() * _iskelet.global_transform
		var a: Vector3 = x * _iskelet.get_bone_global_pose(int(_kem["Bas2"])).origin
		var c: Vector3 = x * _iskelet.get_bone_global_pose(i).origin
		return c + (c - a).normalized() * 0.018
	var t2 := thumb[2] as Node3D
	return palm.global_transform.affine_inverse() * (t2.global_transform * Vector3(0, 0, -T_LEN[1]))


## Tutuşun o anki verisi: GRIPS, model kipinde GRIPS_MODEL farkları ve soketin model avucunun iç yüzüne inmesi.
var ozel := {}      # hazır tutuşların dışındaki pozlar (scripts/player/sag_tut.gd: kâğıt, sap): ad → tutuş verisi
func tutus(g: String) -> Dictionary:
	if ozel.has(g):
		return ozel[g]
	var d: Dictionary = GRIPS.get(g, GRIPS["open"])
	if _model == null:
		return d
	d = d.duplicate()
	var f: Dictionary = (GRIPS_MODEL.get(EL_KOLU.get(kol, kol), {}) as Dictionary).get(g, {})
	for k: String in f:
		if k != "s" and k != "grip":
			d[k] = f[k]
	if g != "open" and not f.has("at"):
		d["at"] = (d["at"] as Vector3) + Vector3(0, float(KOL_OLCU.get(kol, {}).get("ic", -PALM_T * 0.5)) + PALM_T * 0.5, 0)
	return d


## Model kipi açık mı (görünen el kol modeli)
func model_mi() -> bool:
	return _model != null


## Kol modelini değiştirir (kıyafet, kişi). Boş ya da yüklenemezse prosedürel el. Tutulan eşya yerinde kalır.
func kol_kur(ad: String) -> void:
	if ad == kol and (ad == "" or _model != null):
		return
	kol = ad
	if not is_node_ready():
		return
	_kaldir_model()
	if ad != "":
		_kur_model()
	if _model == null:
		for n in _prosedurel:
			if is_instance_valid(n):
				(n as Node3D).visible = true
		var ss := get_node_or_null("SleeveSet") as Node3D
		if ss:
			ss.visible = true
	pose(grip)


static func var_mi(ad: String) -> bool:
	return ad != "" and GModel.dosya_var(KOL_DIZIN + String(EL_KOLU.get(ad, ad)) + ".glb")


## Bölüm başında kıyafet kollarını önden yükler (iş parçacığında; değişim karesinde takılma olmasın).
static func on_yukle(adlar: Array) -> void:
	# 0.99.138: başsız kipte (testler, CI) iş parçacığında yükleme yok: sahte çizicinin ağ kaydı (RID_Owner) iş parçacığına
	# dayanıklı değil; ana iş parçacığı bölümü kurarken yükleyici ağ ayırınca çöküyordu (15 =sealed altı koşuda bir,
	# "Attempting to initialize the wrong RID"). Gerçek çizicide kayıt korumalı; oyunda önden yükleme sürer.
	if DisplayServer.get_name() == "headless":
		return
	for ad0: String in adlar:
		for y: String in YEN.get(ad0, []):
			if not _yenler.has(y) and not _istek.has(y) and ResourceLoader.load_threaded_request(y) == OK:
				_istek[y] = y
		var ad: String = EL_KOLU.get(ad0, ad0)
		if _sahneler.has(ad) or _istek.has(ad) or not var_mi(ad):
			continue
		var p := KOL_DIZIN + ad + ".glb"
		if ResourceLoader.load_threaded_request(p, "", true) == OK:
			_istek[ad] = p


static func _sahne(ad: String) -> PackedScene:
	if _sahneler.has(ad):
		return _sahneler[ad]
	var ps: PackedScene = null
	if _istek.has(ad):
		ps = ResourceLoader.load_threaded_get(String(_istek[ad])) as PackedScene
		_istek.erase(ad)
	if ps == null and var_mi(ad):
		LoadingScreen.nabiz("kol_" + ad)
		ps = load(KOL_DIZIN + ad + ".glb") as PackedScene
		LoadingScreen.nabiz("kol_" + ad)
	_sahneler[ad] = ps
	return ps


## Kaftan kolunun parçası (önden iş parçacığında yüklendiyse oradan)
static var _yenler := {}
static func _yen(p: String) -> Resource:
	if not _yenler.has(p):
		_yenler[p] = ResourceLoader.load_threaded_get(p) if _istek.erase(p) else load(p)
	return _yenler[p]


func _kaldir_model() -> void:
	if _model:
		remove_child(_model)
		_model.queue_free()
	_model = null
	_iskelet = null
	_kem.clear()
	_rest.clear()
	_rest_p.clear()
	set_process(false)


## Kol, manşet ve yen kişilerin ışığıyla boyanır (scripts/npc/kisi_isik.gd): eşya ışığıyla gece mavi ortamı aynen alıyor, koyu kahve
## palto kendi gözümüzden lacivert okunuyordu; aynı sahnedeki Tolga'nın paltosu öyle değil. Gece dolgusunun gücünü kol_dolgu.gd verir.
const Isik := preload("res://scripts/npc/kisi_isik.gd")
static func kisi_malz(m: BaseMaterial3D) -> void:
	if OS.get_environment("GDERI_KOLISIK0") == "1":
		return
	Isik.uygula(m)
	m.metallic_specular = 0.2
	m.emission_enabled = true
	m.emission_energy_multiplier = 0.0
	if m.albedo_texture != null:
		m.emission = Color.WHITE
		m.emission_texture = m.albedo_texture
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	else:
		m.emission = m.albedo_color
	m.set_meta("kol_gece", true)


func _kur_model() -> void:
	var el: String = EL_KOLU.get(kol, kol)
	var ps := _sahne(el)
	if ps == null:
		return
	var inst := ps.instantiate() as Node3D
	var sk := inst.find_children("*", "Skeleton3D", true, false)
	var mis := inst.find_children("*", "MeshInstance3D", true, false)
	if sk.is_empty() or mis.is_empty():
		inst.free()
		return
	_iskelet = sk[0] as Skeleton3D
	var mi := mis[0] as MeshInstance3D
	for i in _iskelet.get_bone_count():
		var r := _iskelet.get_bone_rest(i)
		_kem[_iskelet.get_bone_name(i)] = i
		_rest[_iskelet.get_bone_name(i)] = r.basis.get_rotation_quaternion()
		_rest_p[_iskelet.get_bone_name(i)] = r.origin
	_ayna = scale.x < 0.0
	if _ayna:
		_aynala(mi)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # kolun gölgesini ShadowBody atar
	mi.extra_cull_margin = 0.6                                            # kemikler ağı rest kutusunun dışına taşır
	mi.set_meta("birlik_yok", true)                                       # eşyalar gibi dokulu toon (tek görsel dil)
	mi.set_meta("kol_model", kol)
	var m: Material = _malz.get(el + Isik.ek())
	if m == null:
		var src := mi.get_active_material(0) as BaseMaterial3D
		var mm: BaseMaterial3D = src.duplicate() if src else StandardMaterial3D.new()
		mm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		mm.specular_mode = BaseMaterial3D.SPECULAR_TOON
		mm.roughness = 0.9
		mm.metallic = 0.0
		mm.next_pass = null
		if KUMAS.has(el) and OS.get_environment("GDERI_KOL0") != "1":
			mm.albedo_texture = load(KUMAS[el][0])
			if KUMAS[el].size() > 1:
				mm.normal_enabled = true
				mm.normal_texture = load(KUMAS[el][1])
		kisi_malz(mm)
		m = mm
		_malz[el + Isik.ek()] = m
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, m)
	_model = Node3D.new()
	_model.name = "KolModel"
	if _ayna:
		_model.scale = Vector3(-1, 1, 1)     # HandRig'in x aynası ile çarpılınca küresel ölçek +1 (ağ zaten aynalı)
	_model.add_child(inst)
	add_child(_model)
	if el == "kol_tolga" and OS.get_environment("GDERI_KOL0") != "1":
		_manset_tak()
	if YEN.has(kol):
		_yen_tak()
	for n in _prosedurel:
		if is_instance_valid(n):
			(n as Node3D).visible = false
	var ss := get_node_or_null("SleeveSet") as Node3D
	if ss:
		ss.visible = false
	process_priority = 100          # oyuncu düğümleri (curl, palm) bu karede yazdıktan sonra kemiklere geçir
	set_process(true)
	_senkron()


## Ceket kolundan görünen gömlek manşeti (oylama 1: kol düz siyah boru gibiydi). Bilek kesiti kol modelinden ölçüldü
## (arac/kol_kumas.py): 24 yönde tenin ve ceket ağzının yarıçapı; manşet ikisinin arasında durur. Kol kemiğine bağlıdır.
const MANSET_TEN := [0.0327, 0.0302, 0.0285, 0.0265, 0.0246, 0.0235, 0.0228, 0.0236, 0.0256, 0.0278, 0.0301, 0.0312, 0.0323, 0.0321, 0.0302, 0.0276, 0.025, 0.0238, 0.0238, 0.025, 0.027, 0.0306, 0.0318, 0.0327]
static var _manset_ag := {}
func _manset_tak() -> void:
	var ag: ArrayMesh = _manset_ag.get(_ayna)
	if ag == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ys := -1.0 if _ayna else 1.0
		# [z, yarıçap payı]: içten dışa kıvrılan ağız, dikiş, ceketin içine giren gövde
		var pr := [[-0.012, 0.0010], [-0.0235, 0.0016], [-0.0252, 0.0026], [-0.0247, 0.0040], [-0.0225, 0.0046], [-0.0208, 0.0040], [-0.0192, 0.0046], [-0.008, 0.0048], [0.004, 0.0040]]
		for i in pr.size():
			for k in 49:
				var a := TAU * k / 48.0
				var r0 := lerpf(MANSET_TEN[(k / 2) % 24], MANSET_TEN[((k + 1) / 2) % 24], 0.5)
				var d := Vector3(cos(a) * ys, sin(a), 0)
				var r: float = r0 + float(pr[i][1]) + 0.0004 * sin(a * 3.0 + 0.6)
				st.set_smooth_group(0)
				st.set_color(Color.WHITE.darkened(0.3 if i == 0 else (0.14 if i == 5 else 0.0)))
				st.add_vertex(Vector3(-0.0125 * ys, 0.0, float(pr[i][0]) + 0.0008 * sin(a * 2.0 + 1.0)) + d * r)
		for i in pr.size() - 1:
			for k in 48:
				var p := i * 49 + k
				var u: Array = [p, p + 1, p + 49, p + 1, p + 50, p + 49]
				if _ayna:
					u = [p, p + 49, p + 1, p + 1, p + 49, p + 50]
				for v: int in u:
					st.add_index(v)
		st.generate_normals()
		ag = st.commit()
		_manset_ag[_ayna] = ag
	var bag := BoneAttachment3D.new()
	bag.name = "Manset"
	_iskelet.add_child(bag)
	bag.bone_name = "Kol"
	var mi := MeshInstance3D.new()
	mi.mesh = ag
	mi.transform = _iskelet.get_bone_global_rest(_kem["Kol"]).affine_inverse()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("birlik_yok", true)
	var m: StandardMaterial3D = _malz.get("manset" + Isik.ek())
	if m == null:
		m = StandardMaterial3D.new()
		m.albedo_color = Color("f1efe9")
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED      # bilek bükülünce ağzın içi görünür: tek yüzlüyken yırtık parça gibi duruyordu
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_TOON
		m.roughness = 0.9
		kisi_malz(m)
		_malz["manset" + Isik.ek()] = m
	mi.material_override = m
	bag.add_child(mi)


## Kaftanın kolu: ceket kolunun üstünde, kol kemiğine bağlı (bilek bükülünce kumaş bükülmez, ön kolla döner)
func _yen_tak() -> void:
	var y: Array = YEN[kol]
	var bag := BoneAttachment3D.new()
	bag.name = "Yen"
	_iskelet.add_child(bag)
	bag.bone_name = "Kol"
	var mi := MeshInstance3D.new()
	mi.mesh = _yen(y[1] if _ayna else y[0])
	mi.transform = _iskelet.get_bone_global_rest(_kem["Kol"]).affine_inverse()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("birlik_yok", true)
	mi.set_meta("kol_model", kol)
	var m: StandardMaterial3D = _malz.get("yen" + Isik.ek())
	if m == null:
		m = StandardMaterial3D.new()
		m.albedo_texture = _yen(y[2])
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_TOON
		m.roughness = 0.9
		kisi_malz(m)
		_malz["yen" + Isik.ek()] = m
	mi.set_surface_override_material(0, m)
	bag.add_child(mi)


## Aynalı ağ ve iskelet (bir kez; önbellek): köşe x, normal x, teğet, sargı; bağ pozları ve rest'ler S·M·S.
func _aynala(mi: MeshInstance3D) -> void:
	var el: String = EL_KOLU.get(kol, kol)
	var c: Array = _ayna_onbellek.get(el, [])
	if c.is_empty():
		var src := mi.mesh as ArrayMesh
		var am := ArrayMesh.new()
		for si in src.get_surface_count():
			var ar := src.surface_get_arrays(si)
			var v := ar[Mesh.ARRAY_VERTEX] as PackedVector3Array
			for i in v.size():
				v[i] = Vector3(-v[i].x, v[i].y, v[i].z)
			ar[Mesh.ARRAY_VERTEX] = v
			if ar[Mesh.ARRAY_NORMAL] != null:
				var nn := ar[Mesh.ARRAY_NORMAL] as PackedVector3Array
				for i in nn.size():
					nn[i] = Vector3(-nn[i].x, nn[i].y, nn[i].z)
				ar[Mesh.ARRAY_NORMAL] = nn
			if ar[Mesh.ARRAY_TANGENT] != null:
				var tg := ar[Mesh.ARRAY_TANGENT] as PackedFloat32Array
				for i in range(0, tg.size(), 4):
					tg[i] = -tg[i]
					tg[i + 3] = -tg[i + 3]
				ar[Mesh.ARRAY_TANGENT] = tg
			var ix := ar[Mesh.ARRAY_INDEX] as PackedInt32Array
			for i in range(0, ix.size(), 3):
				var t := ix[i + 1]
				ix[i + 1] = ix[i + 2]
				ix[i + 2] = t
			ar[Mesh.ARRAY_INDEX] = ix
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
			am.surface_set_material(si, src.surface_get_material(si))
		var sk := (mi.skin.duplicate() as Skin) if mi.skin else Skin.new()
		for i in sk.get_bind_count():
			sk.set_bind_pose(i, _ayna_t(sk.get_bind_pose(i)))
		var rests: Array = []
		for i in _iskelet.get_bone_count():
			rests.append(_ayna_t(_iskelet.get_bone_rest(i)))
		c = [am, sk, rests]
		_ayna_onbellek[el] = c
	mi.mesh = c[0]
	mi.skin = c[1]
	for i in _iskelet.get_bone_count():
		_iskelet.set_bone_rest(i, c[2][i])
		_iskelet.reset_bone_pose(i)


static func _ayna_t(t: Transform3D) -> Transform3D:
	var S := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
	return Transform3D(S * t.basis * S, Vector3(-t.origin.x, t.origin.y, t.origin.z))


func _process(_delta: float) -> void:
	if _iskelet != null and is_visible_in_tree():
		_senkron()


const PARMAK_AD := ["Isaret", "Orta", "Yuzuk", "Serce"]
static var _N0 := Quaternion.from_euler(Vector3(deg_to_rad(-20), deg_to_rad(10), deg_to_rad(-30)))


func _kemik(ad: String, q: Quaternion, p := Vector3.INF) -> void:
	var i: int = _kem.get(ad, -1)
	if i < 0:
		return
	var r: Quaternion = (_rest[ad] as Quaternion) * q
	if _ayna:
		r = Quaternion(r.x, -r.y, -r.z, r.w)
	_iskelet.set_bone_pose_rotation(i, r)
	if p != Vector3.INF:
		_iskelet.set_bone_pose_position(i, Vector3(-p.x, p.y, p.z) if _ayna else p)


## Kemikleri düğümlerden okur (her kare).
func _senkron() -> void:
	if palm == null:
		return
	var q := palm.quaternion
	var tw := Quaternion(0, 0, q.z, q.w)
	tw = tw.normalized() if tw.length_squared() > 1e-8 else Quaternion.IDENTITY
	var kol_p: Vector3 = _rest_p.get("Kol", Vector3.ZERO)
	_kemik("Kol", tw)
	# El: küreseli palm olsun → yerel = tw⁻¹·q, konum = tw⁻¹·(palm.position − kol)
	_kemik("El", tw.inverse() * q, tw.inverse() * (palm.position - kol_p))
	for i in 4:
		var f: Array = fingers[i]
		var k := (f[0] as Node3D).quaternion
		var u := (f[1] as Node3D).quaternion
		var ux := (f[1] as Node3D).rotation.x
		var adlar: Array = [PARMAK_AD[i]] + (["Altinci"] if i == 3 else [])
		for a: String in adlar:
			_kemik(a + "1", k)
			_kemik(a + "2", u)
			_kemik(a + "3", Quaternion(Vector3.RIGHT, ux * UC_ORAN))
	_kemik("Bas1", _N0.inverse() * (thumb[0] as Node3D).quaternion)
	_kemik("Bas2", (thumb[1] as Node3D).quaternion)
	_kemik("Bas3", (thumb[2] as Node3D).quaternion)


## G28b (tüfek, düello): eli verilen avuç çerçevesine yerleştirir. P: avucun ebeveyn uzayındaki çerçevesi (sol elde
## aynalı, determinantı −1), kol: ön kolun bilekten dirseğe doğrultusu (ebeveyn uzayı), hedef: soketin gelmesi istenen
## nokta. Kök (bilek) ön kola bakar, avuç bükülmeyi bilekte alır (model kipinde _senkron burulma/bükülme ayırır).
func yerlestir(P: Basis, kol_yon: Vector3, hedef: Vector3, olcek := 1.0) -> void:
	var S := Basis.from_scale(Vector3(-1, 1, 1)) if P.determinant() < 0.0 else Basis.IDENTITY
	var z := kol_yon.normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT
	var B := Basis(x, z.cross(x).normalized(), z)
	transform.basis = B * S * Basis.from_scale(Vector3.ONE * olcek)       # olcek: ölçekli ebeveyni götürür (düello pivotu)
	palm.basis = S * B.transposed() * P
	position = hedef - (P * socket.position) * olcek
