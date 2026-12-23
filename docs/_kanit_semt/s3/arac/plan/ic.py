"""İç semtlerin dizim kaynağı (diz.py okur). Ölçü v2 metresi: x, z. Roller ROL'deki ifadelere göre kitten seçilir; kitte yoksa atlanır.
yasla: sırtı duvarda [x, z] · acik: en yakın boş yer [x, z, yön° | [bakılan x, z]] · sira: çizgi boyunca · sac: serpme [x, z, yarıçap]…"""
B = "[ab]"
ROL = {
    # P9
    "servi": ["servi_" + B], "dut": ["dut_" + B], "incir": ["incir_" + B], "badem": ["badem_" + B], "erik": ["erik_" + B], "zeytin": ["zeytin_" + B], "nar": ["nar_" + B], "asma": ["asma_" + B],
    "defne": ["defne_" + B], "defne_cali": ["defne_cali_" + B], "cali": ["cali_" + B], "cayir": ["(ot_[abc]_a|papatya_a|gelincik_a)"], "ot": ["ot_[a-d]_a"], "ot_kuru": ["(ot_kuru_a|ot_d_a)"], "sebze": ["ot_[bc]_a"], "duvar_dibi": ["sur_dibi_" + B],
    # P16
    "kuru_duvar": ["bag_kuru60_[abc]"], "kuru_yikik": ["bag_kuru60_yikik"], "dal_cit": ["bag_dalcit30"], "agil": ["bag_agil75"],
    "tarh": ["bostan_tarh60_(marul|lahana|kara|bakla|sogan|dikili)"], "tarh_yesil": ["bostan_tarh60_(marul|lahana|dikili)"], "ark": ["bostan_ark60_duz"], "ark_agiz": ["bostan_ark20_agiz"], "su_dolabi": ["bostan_dolap"], "cikrik": ["bostan_kuyu"],
    "korkuluk": ["bostan_korkuluk"], "bekci": ["bostan_kulube"], "gubre": ["bostan_gubre"], "sirik": ["bostan_sirik40"],
    "omca": ["asma_[ab]"], "bag_kule": ["koy_bagevi"], "uzum_tekne": [".*uzum.*"], "ag": ["kiyi_agsehpa46_[ab]", "koy_agsirik"], "balik_kurutma": ["kiyi_balik_sergi28"], "baraka": ["kiyi_baraka(34|38|42)"], "baraka_bos": ["koy_balikci_bos", "kiyi_baraka34"],
    "kerpic": ["koy_kerpic"], "samanlik": ["koy_samanlik"], "ahir": ["koy_ahir"], "cekek": [".*iskele_cekek.*", "uskudar_cekek"], "kaburga": ["kiyi_batik50"], "sazlik": [".*(sazlik|kamis).*"], "sogut": [".*sogut.*"], "kopru": [".*tas_?kopru.*", ".*dere.*kopru.*"],
    # P15, P5
    "gergi": ["zanaat_debbag"], "kuvet": ["zanaat_harc_teknesi"], "ip_kumas": ["avlu_ip34_a"], "yun": ["esya_kufe"], "fici": ["esya_amfora_[ab]", "esya_kasa_a"], "bicki": ["esya_kutuk_a"], "zift": ["zanaat_yag_kazani"], "odun": ["esya_kutuk_a"],
    "mezar": ["dini_mezar_[abcd]"], "lahit": ["dini_lahit_[ab]", "lahit_[abc]"], "mokios_yikik": ["mokios_yikigi", "kilise_yikik"], "kovan": ["dini_kovan"], "simandron": ["dini_simandron"], "hucre": ["dini_hucre30_[ab]"], "hucre_uc": ["dini_hucre_uc"], "manastir_duvar": ["dini_duvar25_[ab]"], "kuyu": ["su_kuyu_[ab]"], "kuyu_sirik": ["su_kuyu_c"], "yalak": ["su_yalak_[ab]"], "cesme": ["su_cesme_[ab]"],
    "han": ["koy_ahir"], "revak_kirik": ["carsi_revak30_kr"], "sutun_yatik": ["carsi_revak_sutun_b"], "pege_kilise": ["pege_manastiri", "kilise_hac"], "ayazma": ["pege_havuzu", "su_ayazma_kurna"], "sarnic_agzi": ["su_sarnic_merdiven"], "bilezik": ["su_sarnic_bilezik"], "ihlamur": ["ihlamur_" + B], "cinar": ["cinar_" + B], "tas": ["esya_tas_[abcf]"],
    "sandik": ["esya_sandik"], "kasa": ["esya_kasa_a", "esya_kufe"], "el_araba": ["esya_araba_el"], "tabure": ["esya_tabure_[ab]"], "masa": ["esya_masa_kaba"], "testi": ["esya_testi_[ab]"], "ag_yigin": ["kiyi_ag_yigin"], "kedi": ["esya_kedi_[ab]"],
    "nalbant": ["zanaat_baraka40_[abc]"], "araba": ["esya_araba_a"], "teker": ["esya_teker_(dik|yatik)"], "kiris": ["esya_kiris_[ab]", "esya_tahta_b"], "cuval": ["esya_cuval_[abc]"], "kup": ["esya_kup_[ab]"], "sepet": ["esya_sepet_[ab]"], "bez": ["esya_bez_(mavi|kirmizi)"],
    # P15 meslek tezgâhları, P16 kızak yanı
    "debbag": ["zanaat_debbag"], "yun_tezgah": ["zanaat_yun"], "zift_tezgah": ["zanaat_zift"], "demirci": ["zanaat_demirci"], "bicki_tezgah": ["zanaat_bicki"], "ficici": ["zanaat_ficici"], "odun_tezgah": ["zanaat_odun"], "firin": ["zanaat_firin"],
    "kasap": ["zanaat_kasap"], "balik_tezgah": ["zanaat_balik"], "kantar": ["zanaat_kantar"], "mumcu": ["zanaat_mumcu"], "adak": ["dini_adak_diregi"], "sapel": ["dini_sapel_[ab]"], "talas": ["kizak_talas24"], "tomruk": ["kizak_tomruk30"],
    # P14, P12
    "yuk": ["galata_yuk_[ab]"], "vinc": ["galata_vinc"], "kayik": ["kayik_[012]", "galata_kayik"], "tekne": ["galata_tekne"],
}
# Meslek kümeleri: göz kamerasının önünde, bakış şeridinin yanında (kamera.json'dan; ileri m, yana m)
import json as _j, math as _m, os as _o
_K = _j.load(open(_o.path.join(_o.path.dirname(_o.path.abspath(__file__)), "../../kamera.json")))
KUME = {
    "balikci": [("masa", 0, 0, 0), ("sepet", 1.3, .3, 0), ("sepet", 1.2, -.7, 40), ("ag_yigin", -2.3, .5, 20), ("tabure", .2, 1.0, 0), ("testi", -.9, -.8, 0), ("kedi", 2.2, -.1, 200), ("fici", .4, -1.3, 0)],
    "kalafat": [("kiris", 0, 0, 10), ("bicki", 1.9, 1.2, 70), ("zift", -2.0, .8, 0), ("sandik", -1.4, -1.3, 20), ("tabure", .3, 1.6, 0), ("masa", 2.4, -1.0, 15), ("fici", -2.6, -.6, 0), ("cuval", 1.2, -1.8, 0)],
    "boyaci": [("kup", 0, 0, 0), ("kup", 1.1, .3, 0), ("kup", .5, 1.1, 0), ("masa", -1.8, .3, 90), ("yun", -1.0, -.9, 0), ("testi", 1.7, -.6, 0), ("tabure", -1.9, 1.5, 0), ("yun", -.3, -1.3, 0)],
    "bagci": [("el_araba", 0, 0, 30), ("sepet", 1.4, .2, 0), ("sepet", 1.6, 1.0, 0), ("kup", -1.3, .5, 0), ("testi", -1.4, -.5, 0), ("tabure", .4, 1.6, 0)],
    "kesis": [("masa", 0, 0, 0), ("tabure", 0, 1.0, 0), ("tabure", 1.3, .4, 0), ("sandik", -1.6, 0, 80), ("testi", 1.2, -.6, 0), ("sepet", -1.2, 1.2, 0)],
    "bostanci": [("el_araba", 0, 0, -40), ("sepet", 1.3, .4, 0), ("sepet", 1.1, 1.3, 30), ("sepet", 2.0, .9, 0), ("testi", -1.1, .4, 0), ("tabure", -1.0, 1.4, 0)],
    "arabaci": [("teker", 0, 0, 0), ("teker", 1.5, .2, 30), ("kiris", .4, 1.7, 5), ("sandik", -1.6, .6, 60), ("masa", -1.4, -1.0, 0), ("tabure", 0, -1.4, 0)],
    "saka": [("testi", 0, 0, 0), ("testi", .7, .3, 0), ("testi", .2, .8, 0), ("kup", -1.0, .2, 0), ("tabure", 1.4, 1.0, 0), ("kedi", -1.2, 1.4, 60)],
}


def kume(semt, kare, ad, ileri, yana, yon=0):
    q = _K[semt][kare]; x, z = q["goz"][0] * .35, -q["goz"][1] * .35; a = _m.atan2(-q["bak"][1] * .35 - z, q["bak"][0] * .35 - x)
    x += ileri * _m.cos(a) - yana * _m.sin(a); z += ileri * _m.sin(a) + yana * _m.cos(a); y = _m.radians(yon); o = []
    for rol, dx, dz, d in KUME[ad]:
        o.append(["acik", rol, round(x + dx * _m.cos(y) + dz * _m.sin(y), 2), round(z - dx * _m.sin(y) + dz * _m.cos(y), 2), yon + d, {"ara": 2.2, "egim": .8}])
    return o


KAM_KUME = {     # semt: [(kare, küme, ileri, yana)]
    "sfendone": [("g1", "arabaci", 9, 3.4), ("g2", "arabaci", 8, -3.2)], "hormisdas": [("g1", "balikci", 9, 3.2), ("g2", "balikci", 9, -3.4)],
    "kontoskalion": [("g1", "kalafat", 9, -3.6), ("g2", "kalafat", 9, 3.4)], "vlanga": [("g1", "boyaci", 8, 3.2), ("g2", "boyaci", 9, -3.4)],
    "langa": [("g1", "bostanci", 8, -3.2), ("g2", "bostanci", 9, 3.2)], "aksaray": [("g1", "saka", 8, 3.0), ("g2", "boyaci", 9, -3.2)],
    "xerolophos": [("g1", "bagci", 7, -3.4), ("g2", "bagci", 8, 3.6)], "mokios": [("g2", "bostanci", 9, 3.4)],
    "kyparission": [("g1", "kesis", 9, 3.4), ("g2", "kesis", 9, -3.4)], "psamathia": [("g1", "balikci", 8, 3.2), ("g2", "bagci", 9, -3.2)],
    "sur_dibi": [("g1", "balikci", 9, 3.2), ("g2", "balikci", 9, -3.0)], "studios": [("g1", "kesis", 9, 3.6), ("g2", "kesis", 9, -3.2)],
    "altin_kapi": [("g1", "bostanci", 9, 3.4), ("g2", "bostanci", 9, -3.4)], "mese_gb": [("g1", "arabaci", 9, 3.6), ("g2", "saka", 9, -3.6)],
}

SEMT = {
    "sfendone": {"ad": "Sfendone", "not": "Sfendone: nalbant ve arabacı atölyesi, incir", "diz": [
        ["acik", "nalbant", -258, 166, 150, {"ara": 16, "egim": 1.2}], ["yasla", "araba", -268, 163], ["acik", "yalak", -252, 128, 60], ["acik", "teker", -266, 160, 30], ["yasla", "teker", -271, 155], ["acik", "teker", -259, 163, 80], ["acik", "kiris", -262, 166, 20], ["yasla", "kiris", -276, 146], ["acik", "araba", -254, 171, 140], ["acik", "samanlik", -240, 182, 200, {"ara": 14, "egim": .9}], ["acik", "kuyu", -238, 172, 0],
        ["sac", "incir", [-250, 128, 6], [-232, 128, 6], [-228, 185, 8], {"n": 6, "en_yakin": 5}], ["sac", "ot_kuru", [-240, 185, 22], [-228, 125, 14], {"n": 60, "ot": True}]]},
    "hormisdas": {"ad": "Hormisdas", "not": "Hormisdas ve Sophianai: çamur, çekilmiş kayık, batık tekne, incir", "diz": [
        ["eser", "sergios", "sergios", -185.92, 231.04, -90, {"otur": "orta", "dy": -1.23}],
        ["acik", "cekek", -214, 250, 20, {"egim": 1.3, "ara": 24}], ["acik", "kayik", -196, 262, 80, {"egim": .9}], ["acik", "kayik", -222, 247, 35, {"egim": 1.0, "ara": 10}], ["acik", "kaburga", -180, 262, 70, {"ara": 12, "egim": 1.2}], ["acik", "ag", -216, 241, 0], ["acik", "ag", -222, 224, 40], ["acik", "balik_kurutma", -212, 226, 0],
        ["acik", "baraka", -204, 232, 20, {"ara": 14, "egim": 1.0}], ["acik", "baraka_bos", -160, 246, -30, {"ara": 14, "egim": 1.0}], ["acik", "sepet", -212, 238, 0], ["acik", "ag", -132, 256, 20], ["acik", "kayik", -138, 258, 100, {"egim": .9}], ["sac", "sazlik", [-196, 254, 12], [-160, 262, 10], {"n": 14, "egim": 1.2}],
        ["sac", "incir", [-213, 218, 8], [-190, 218, 10], [-140, 238, 10], {"n": 7, "en_yakin": 6}], ["sac", "ot", [-200, 235, 24], [-150, 245, 20], {"n": 110, "ot": True}]]},
    "kontoskalion": {"ad": "Kontoskalion", "not": "Kontoskalion (Kadırga): kereste, yük, vinç, tezgâhtaki tekne; ağaç yok", "diz": [
        ["acik", "tekne", -350, 214, 82, {"ara": 14, "egim": .9, "yola": True}], ["acik", "vinc", -368, 205, 160, {"ara": 20, "yola": True, "egim": 1.0}], ["yasla", "yuk", -357, 178], ["acik", "yuk", -352, 171, 35], ["acik", "yuk", -366, 188, 80], ["yasla", "yuk", -372, 178], ["acik", "cekek", -330, 212, 90, {"ara": 10, "egim": 1.0}],
        ["acik", "zift", -355, 184, 0], ["acik", "bicki", -346, 176, 40], ["acik", "bicki", -362, 200, 10], ["yasla", "fici", -368, 174], ["yasla", "fici", -346, 198], ["yasla", "odun", -374, 186], ["acik", "kaburga", -376, 208, 90, {"ara": 14, "egim": .9}], ["yasla", "bicki", -334, 199], ["yasla", "cuval", -370, 172], ["acik", "cuval", -358, 180, 40], ["acik", "kiris", -350, 178, 60], ["acik", "kiris", -349, 181, 75], ["acik", "kiris", -343, 206, 85, {"yola": True}], ["acik", "kuyu", -345, 168, 0], ["acik", "araba", -360, 194, 160], ["yasla", "cuval", -340, 200, {"yola": True}]]},
    "vlanga": {"ad": "Vlanga", "not": "Vlanga: boyacı ve debbağ; dut", "diz": [
        ["acik", "kuvet", -552, 134, 20], ["acik", "kuvet", -548, 137, 60], ["acik", "kuvet", -545, 133, 100], ["yasla", "gergi", -556, 131], ["yasla", "gergi", -550, 142], ["acik", "gergi", -541, 141, 40], ["acik", "ip_kumas", -546, 128, 70, {"ara": 10}], ["acik", "ip_kumas", -538, 134, 10, {"ara": 10}], ["yasla", "yun", -561, 131], ["yasla", "fici", -566, 131], ["acik", "ip_kumas", -560, 152, 90, {"ara": 9}], ["acik", "kup", -550, 131, 0], ["acik", "kup", -546, 139, 60], ["acik", "bez", -548, 129, 30], ["acik", "bez", -543, 136, 70], ["acik", "kuyu", -540, 124, 20], ["acik", "yalak", -556, 138, 100], ["acik", "cuval", -558, 134, 0],
        ["sac", "dut", [-539, 128, 7], [-549, 122, 5], [-556, 153, 5], [-590, 112, 10], [-530, 100, 9], {"n": 7, "en_yakin": 7}], ["sac", "ot_kuru", [-540, 130, 14], [-575, 104, 18], {"n": 50, "ot": True}]]},
    "langa": {"ad": "Langa bostanı (dolmuş Eleutherios limanı)", "not": "Langa bostanı: tarh, ark, su dolabı, bekçi kulübesi, eski rıhtım duvarı", "diz": [
        ["sira", "kuru_duvar", [[-846, 160], [-845, 184], [-848, 210]], {"egim": 1.0}], ["sira", "kuru_duvar", [[-780, 171], [-742, 171]], {"egim": 1.0}], ["sira", "kuru_duvar", [[-843, 210], [-822, 212]], {"egim": 1.0}], ["acik", "kuru_yikik", -842, 160, 0, {"egim": 1.0}],
        ["acik", "su_dolabi", -822, 183, 0], ["yasla", "bekci", -806, 186], ["acik", "bekci", -782, 184, 60], ["acik", "korkuluk", -833, 172, 30], ["acik", "korkuluk", -768, 185, 200], ["acik", "gubre", -806, 170, 0], ["acik", "cikrik", -760, 195, 0, {"ara": 10}],
        ["izgara", "tarh", [-843, 162, -806, 208], {"ark": "ark"}], ["izgara", "tarh", [-779, 175, -738, 200], {"ark": "ark"}], ["acik", "sirik", -808, 190, 10], ["acik", "sirik", -764, 178, 60], ["acik", "sepet", -803, 188, 0],
        ["sac", "ot", [-833, 172, 12], [-833, 195, 12], [-770, 185, 12], [-750, 185, 12], {"n": 140, "ot": True}], ["sac", "dut", [-852, 168, 6], [-785, 200, 6], [-800, 215, 7], {"n": 5, "en_yakin": 7}], ["sac", "incir", [-846, 205, 6], [-742, 172, 6], {"n": 3, "en_yakin": 6}]]},
    "aksaray": {"ad": "Aksaray (Bous)", "not": "Aksaray: ıslak kara toprak, dut ve söğüt, deri sehpası, sakalar", "diz": [
        ["acik", "gergi", -880, 34, 120, {"ara": 9}], ["acik", "gergi", -874, 56, 60, {"ara": 9}], ["acik", "kuvet", -872, 30, 0], ["acik", "yalak", -868, 66, 0], ["acik", "kuyu_sirik", -856, 70, 0, {"ara": 9}], ["acik", "cesme", -846, 38, 200], ["acik", "kup", -853, 66, 0], ["acik", "kup", -851, 68, 90], ["yasla", "fici", -868, 38], ["acik", "kopru", -880, 14, 30, {"ara": 12, "yola": True, "egim": 1.5}],
        ["sac", "sogut", [-878, 18, 10], [-884, 60, 10], {"n": 7, "en_yakin": 6}], ["sac", "dut", [-876, 28, 8], [-862, 6, 8], [-880, 62, 7], [-850, 72, 8], [-826, 30, 8], {"n": 9, "en_yakin": 7}], ["sac", "sazlik", [-878, 14, 10], {"n": 8}], ["sac", "ot", [-876, 24, 16], [-882, 62, 16], [-848, 72, 14], {"n": 110, "ot": True}]]},
    "xerolophos": {"ad": "Xerolophos", "not": "Xerolophos: kuru taş duvar, omca, badem", "diz": [
        ["eser", "arkadius_sutunu", "arkadius", -1196.65, 237.3, 0, {"otur": "orta", "dy": -1.83}],
        ["sira", "kuru_duvar", [[-1194, 235], [-1168, 230]], {"egim": 1.6}], ["sira", "kuru_duvar", [[-1222, 214], [-1212, 236]], {"egim": 1.6}], ["acik", "kuru_yikik", -1186, 226, 20, {"egim": 1.2}], ["sira", "kuru_duvar", [[-1192, 262], [-1168, 260]], {"egim": 1.8}],
        ["sac", "omca", [-1180, 249, 10], [-1212, 224, 8], [-1204, 256, 7], {"olcek": 0.34, "k": 1, "n": 60, "egim": 1.0, "en_yakin": 1.6}], ["acik", "bag_kule", -1180, 212, 200, {"ara": 14, "egim": 1.4}], ["acik", "sepet", -1190, 222, 0], ["acik", "kuyu", -1200, 218, 0, {"egim": 1.0}], ["acik", "uzum_tekne", -1176, 222, 30],
        ["sac", "badem", [-1180, 220, 9], [-1212, 214, 8], [-1186, 206, 7], [-1160, 212, 6], {"n": 10, "en_yakin": 5, "egim": 1.0}], ["sac", "zeytin", [-1222, 234, 8], [-1206, 246, 8], {"n": 4, "en_yakin": 7, "egim": 1.4}], ["sac", "ot_kuru", [-1185, 222, 22], [-1210, 240, 16], {"n": 130, "ot": True}]]},
    "mokios": {"ad": "Mokios sarnıcı (bostan)", "not": "Mokios: kenarında kilise yıkıntısı, incir, kapari", "diz": [
        ["acik", "mokios_yikik", -1240, 166, 150, {"ara": 20, "egim": 1.4, "yola": True}], ["acik", "kerpic", -1282, 104, 160, {"ara": 14, "egim": 1.2}], ["acik", "yalak", -1258, 100, 40], ["acik", "gubre", -1276, 112, 0, {"egim": .9}], ["acik", "kuyu", -1262, 104, 0], ["sac", "incir", [-1284, 108, 7], [-1256, 96, 6], [-1234, 108, 7], {"n": 7, "en_yakin": 5}], ["sac", "ot_kuru", [-1262, 104, 18], [-1290, 100, 12], {"n": 90, "ot": True}]]},
    "kyparission": {"ad": "Kyparission", "not": "Kyparission: servi öbekleri, küçük manastır ve mezarlık, çiçekli erik ve badem", "diz": [
        ["acik", "kilise_tek", -1184, -142, 0, {"ara": 12}], ["sira", "kuru_duvar", [[-1206, -128], [-1194, -150], [-1172, -152]], {"egim": .9}], ["sira", "kuru_duvar", [[-1153, -106], [-1138, -106]], {"egim": .9}], ["acik", "kuru_yikik", -1172, -132, 90],
        ["sac", "mezar", [-1192, -132, 9], [-1144, -98, 6], [-1226, -134, 8], {"n": 34, "en_yakin": 1.7}], ["acik", "lahit", -1182, -130, 20], ["acik", "kovan", -1174, -146, 0], ["acik", "kovan", -1146, -92, 40], ["acik", "simandron", -1178, -136, 0], ["yasla", "kiris", -1160, -100], ["acik", "kuyu", -1168, -126, 20], ["acik", "kerpic", -1212, -152, 100, {"ara": 14, "egim": 1.0}],
        ["sac", "servi", [-1190, -136, 11], [-1226, -136, 10], [-1168, -168, 11], [-1142, -98, 8], [-1116, -100, 8], [-1174, -72, 9], [-1208, -166, 8], {"n": 62, "en_yakin": 2.0}], ["sac", "erik", [-1150, -112, 7], [-1180, -122, 9], [-1140, -88, 7], [-1212, -124, 8], {"n": 9, "en_yakin": 4}], ["sac", "badem", [-1160, -122, 8], [-1204, -140, 9], [-1130, -104, 8], {"n": 6, "en_yakin": 4}],
        ["sac", "cayir", [-1186, -136, 22], [-1226, -136, 14], [-1142, -98, 11], [-1168, -166, 14], [-1116, -98, 10], {"n": 330, "ot": True}]]},
    "psamathia": {"ad": "Psamathia", "not": "Psamathia: bağ yamacı, asma çardağı, nar, kurutulan balık ve ağ", "diz": [
        ["eser", "andreas_krisei", "andreas", -1379.0, 199.5, -90, {"otur": "orta", "dy": -0.27}],
        ["sira", "kuru_duvar", [[-1374, 285], [-1356, 296], [-1338, 308]], {"egim": 2.0}], ["sira", "dal_cit", [[-1404, 240], [-1386, 238]], {"egim": .8}], ["yasla", "asma", -1388, 254], ["yasla", "asma", -1366, 262], ["acik", "asma", -1393, 242, 0], ["yasla", "asma", -1404, 262],
        ["sac", "omca", [-1356, 296, 10], [-1331, 274, 8], {"olcek": 0.34, "k": 1, "n": 44, "egim": 1.4, "en_yakin": 1.6}], ["acik", "ag", -1390, 246, 40], ["acik", "ag", -1398, 238, 100], ["acik", "balik_kurutma", -1394, 247, 10], ["acik", "baraka", -1398, 250, 100, {"ara": 14, "egim": 1.2}], ["acik", "baraka_bos", -1372, 244, 200, {"ara": 14, "egim": 1.2}], ["acik", "sepet", -1391, 249, 0], ["acik", "kup", -1387, 250, 0], ["acik", "kuyu", -1380, 244, 0],
        ["sac", "nar", [-1394, 236, 10], [-1366, 248, 8], [-1350, 270, 9], [-1412, 252, 7], {"n": 12, "en_yakin": 4, "egim": 1.0}], ["sac", "incir", [-1378, 236, 9], [-1330, 294, 9], {"n": 4, "en_yakin": 6, "egim": 1.2}], ["sac", "cayir", [-1393, 234, 17], [-1366, 246, 10], {"n": 150, "ot": True}]]},
    "sur_dibi": {"ad": "Psamathia", "not": "Marmara suru dibi (Psamathia): çekilmiş kayık, ağ, yaslanmış baraka", "diz": [
        ["eser", "peribleptos", "peribleptos", -1078.42, 293.51, -90, {"otur": "orta", "dy": -1.7}],
        ["yasla", "kayik", -1012, 292, {"yola": True, "egim": .8}], ["acik", "baraka_bos", -1026, 268, 180, {"ara": 12, "egim": 1.4}], ["yasla", "ag", -1008, 291, {"yola": True, "on": .5}], ["yasla", "sepet", -1014, 292, {"yola": True}], ["acik", "ag", -1016, 291, 0, {"yola": True}], ["acik", "cekek", -1040, 290, 90, {"yola": True, "egim": .9}], ["yasla", "fici", -1020, 291, {"yola": True}], ["yasla", "yuk", -1036, 288, {"yola": True}], ["yasla", "yuk", -996, 288, {"yola": True}],
        ["acik", "ag", -1000, 262, 30], ["acik", "kayik", -996, 266, 40, {"egim": 1.0}], ["acik", "kayik", -1022, 262, 100, {"egim": 1.1, "ara": 10}], ["sac", "duvar_dibi", [-1012, 292, 22], {"n": 26, "ot": True}], ["sac", "incir", [-1030, 262, 9], [-990, 268, 8], {"n": 5, "en_yakin": 6, "egim": 1.0}], ["sac", "ot_kuru", [-1010, 290, 26], [-1015, 262, 20], {"n": 90, "ot": True}]]},
    "studios": {"ad": "Studios", "not": "Studios: manastır bahçesi, zeytinlik, hücre dizisi", "diz": [
        ["sira", "manastir_duvar", [[-1562, 446], [-1546, 446]], {"egim": 1.2}], ["sira", "hucre", [[-1561, 471], [-1561, 449.6]], {"_sik": 0.981, "egim": 1.0, "_uc": "hucre_uc"}], ["acik", "simandron", -1545, 452, 0], ["acik", "kuyu", -1548, 448, 0], ["sira", "kuru_duvar", [[-1524, 443], [-1494, 447]], {"egim": 1.6}],
        ["sac", "zeytin", [-1512, 476, 13], [-1556, 482, 9], [-1518, 446, 8], {"n": 13, "en_yakin": 6, "egim": 1.6}], ["sac", "servi", [-1547, 456, 6], [-1552, 470, 6], {"n": 6, "en_yakin": 2.4}], ["sac", "defne", [-1540, 446, 6], {"n": 3, "en_yakin": 3}],
        ["izgara", "tarh_yesil", [-1520, 448, -1496, 486], {"egim": .9}], ["izgara", "tarh_yesil", [-1566, 474, -1549, 492], {"egim": .9}], ["acik", "cikrik", -1508, 462, 0, {"egim": .9}], ["acik", "kovan", -1500, 450, 0], ["sac", "ot", [-1510, 465, 16], [-1557, 481, 9], {"n": 90, "ot": True}]]},
    "altin_kapi": {"ad": "Altın Kapı bostanları", "not": "Altın Kapı bostanları: düz tarla, tek servi, marul tarhı", "diz": [
        ["eser", "diomedes", "diomedes", -1610.0, 507.5, -90, {"otur": "orta", "dy": -0.08}],
        ["sira", "kuru_duvar", [[-1704, 545], [-1662, 547]], {"egim": 1.0}], ["sira", "dal_cit", [[-1656, 546], [-1638, 545]], {"egim": 1.0}], ["acik", "servi", -1668, 551, 0], ["izgara", "tarh", [-1704, 549, -1640, 570], {"ark": "ark", "egim": .8}], ["acik", "su_dolabi", -1676, 574, 0, {"ara": 14, "egim": .9}], ["acik", "korkuluk", -1690, 559, 0], ["acik", "gubre", -1656, 566, 0, {"egim": .8}],
        ["sac", "ot", [-1693, 557, 12], [-1671, 561, 12], [-1649, 555, 10], {"n": 120, "ot": True}], ["sac", "zeytin", [-1690, 576, 9], [-1650, 572, 8], {"n": 6, "en_yakin": 6, "egim": 1.6}], ["acik", "araba", -1660, 545, 80], ["acik", "bekci", -1684, 570, 0, {"egim": 1.0}]]},
    "mese_gb": {"ad": "Mese güneybatı kolu", "not": "Mese güneybatı kolu: yarım boy taş duvar, han avlusu, kırık revak, dut sırası", "diz": [
        ["sira", "kuru_duvar", [[-1392, 292], [-1376, 306], [-1372, 322]], {"egim": 2.4}], ["sira", "kuru_duvar", [[-1354, 284], [-1340, 296], [-1336, 306]], {"egim": 2.4}], ["acik", "kuru_yikik", -1374, 330, 60, {"egim": 1.6}], ["acik", "kuru_yikik", -1346, 312, 20, {"egim": 1.6}],
        ["acik", "han", -1366, 300, 40, {"ara": 16, "egim": 2.6}], ["acik", "samanlik", -1352, 306, 130, {"ara": 14, "egim": 2.4}], ["acik", "yalak", -1362, 316, 30, {"egim": 1.2}], ["acik", "araba", -1370, 314, 60, {"egim": 1.2}], ["acik", "araba", -1356, 322, 150, {"egim": 1.0}], ["acik", "teker", -1366, 320, 40], ["acik", "kuyu_sirik", -1376, 318, 0, {"ara": 9, "egim": 1.2}],
        ["acik", "revak_kirik", -1388, 316, 40, {"ara": 12, "egim": 1.4}], ["acik", "revak_kirik", -1384, 322, 40, {"ara": 12, "egim": 1.4}], ["acik", "sutun_yatik", -1382, 314, 100, {"egim": 1.0}], ["acik", "sutun_yatik", -1378, 326, 10, {"egim": 1.0}], ["acik", "cuval", -1368, 308, 0, {"egim": 1.0}], ["acik", "cuval", -1360, 312, 40, {"egim": 1.0}], ["acik", "sepet", -1364, 310, 0, {"egim": 1.0}],
        ["sac", "dut", [-1390, 300, 7], [-1372, 292, 8], [-1348, 296, 8], [-1366, 336, 8], [-1384, 334, 8], {"n": 13, "en_yakin": 6, "egim": 1.8}], ["sac", "ot_kuru", [-1370, 304, 20], [-1384, 326, 16], [-1356, 326, 14], {"n": 150, "ot": True, "egim": 1.2}]]},
    "pege": {"ad": "Osmanlı ordugâhı", "not": "Pege (Balıklı): servi korusunda küçük kubbeli manastır, basamaklı ayazma; siperle çadırlar arasındaki boş cep", "diz": [
        ["acik", "pege_kilise", -1872, 126, 100, {"ara": 10, "egim": 1.2}], ["acik", "sarnic_agzi", -1862, 138, 80, {"egim": 1.0, "dy": .9}], ["acik", "ayazma", -1865, 141, 100], ["acik", "bilezik", -1858, 133, 0], ["acik", "yalak", -1860, 143, 60], ["acik", "yalak", -1856, 138, 140], ["acik", "kuyu_sirik", -1880, 140, 0, {"ara": 9}],
        ["sira", "kuru_duvar", [[-1888, 112], [-1864, 108]], {"egim": 1.2}], ["sira", "kuru_duvar", [[-1888, 114], [-1892, 144]], {"egim": 1.2}], ["acik", "kuru_yikik", -1862, 116, 80], ["acik", "kup", -1857, 141, 0], ["acik", "kup", -1859, 146, 60], ["acik", "kup", -1863, 134, 60], ["acik", "araba", -1854, 146, 200],
        ["sac", "servi", [-1880, 114, 9], [-1886, 130, 8], [-1864, 112, 6], [-1876, 150, 10], [-1860, 154, 7], {"n": 46, "en_yakin": 2.4}], ["sac", "ihlamur", [-1866, 146, 8], [-1888, 146, 8], [-1856, 126, 5], {"n": 5, "en_yakin": 7}], ["sac", "cali", [-1872, 132, 18], {"n": 10, "en_yakin": 3}],
        ["sac", "cayir", [-1870, 130, 24], [-1876, 146, 16], {"n": 260, "ot": True}]]},
}
# Semtin mesleği: göz karesinin görüş alanında duvara yaslı tezgâh (kare, rol, ileri m, yana m, biçim)
ZANAAT = {
    "sfendone": [("g1", "demirci", 10, -3.5, "yasla"), ("g2", "demirci", 11, 3.0, "yasla"), ("g2", "odun_tezgah", 14, 3.2, "yasla")],
    "hormisdas": [("g1", "zift_tezgah", 13, 4.0, "acik"), ("g2", "balik_tezgah", 12, -5.0, "acik")],
    "kontoskalion": [("g1", "zift_tezgah", 11, 3.5, "acik"), ("g1", "bicki_tezgah", 13, -4.0, "acik"), ("g1", "talas", 11, -2.4, "acik"), ("g2", "bicki_tezgah", 10, -3.8, "acik"), ("g2", "talas", 9, -2.4, "acik"), ("g2", "tomruk", 12, 4.0, "acik"), ("g2", "ficici", 15, -4.0, "acik")],
    "vlanga": [("g1", "debbag", 9, -3.4, "acik"), ("g1", "yun_tezgah", 13, 3.6, "acik"), ("g2", "debbag", 10, 3.4, "acik"), ("g2", "yun_tezgah", 13, -3.6, "yasla")],
    "aksaray": [("g1", "kasap", 12, 4.5, "yasla"), ("g1", "debbag", 15, -4.5, "yasla"), ("g2", "debbag", 10, 3.2, "yasla"), ("g2", "yun_tezgah", 14, -3.0, "yasla")],
    "psamathia": [("g1", "balik_tezgah", 12, -3.6, "acik"), ("g2", "balik_tezgah", 13, 3.2, "yasla")],
    "sur_dibi": [("g1", "balik_tezgah", 12, -3.5, "acik"), ("g2", "balik_tezgah", 12, 3.0, "yasla")],
    "mese_gb": [("g1", "kantar", 11, -4.0, "acik"), ("g1", "firin", 14, 4.5, "yasla"), ("g2", "firin", 12, 4.0, "yasla")],
    "kyparission": [("g1", "adak", 9, -2.6, "acik"), ("g2", "sapel", 17, 5.0, "acik"), ("g2", "adak", 11, 3.0, "acik"), ("g1", "mumcu", 14, -5.0, "yasla")],
    "studios": [("g1", "adak", 10, -3.0, "acik"), ("g2", "mumcu", 13, 4.0, "yasla")],
}
for _s, _l in ZANAAT.items():
    _e = [q for q in SEMT[_s]["diz"] if q[0] == "eser"]; _o2 = [q for q in SEMT[_s]["diz"] if q[0] != "eser"]; _z = []
    for _g, _r, _i, _y, _b in _l:
        _q = _K[_s][_g]; _x, _w = _q["goz"][0] * .35, -_q["goz"][1] * .35; _a = _m.atan2(-_q["bak"][1] * .35 - _w, _q["bak"][0] * .35 - _x)
        _px = round(_x + _i * _m.cos(_a) - _y * _m.sin(_a), 2); _pz = round(_w + _i * _m.sin(_a) + _y * _m.cos(_a), 2)
        _z.append(["yasla", _r, _px, _pz] if _b == "yasla" else ["acik", _r, _px, _pz, [round(_x, 2), round(_w, 2)], {"ara": 5, "egim": 1.0}])
    SEMT[_s]["diz"] = _e + _z + _o2
for _s, _l in KAM_KUME.items():
    for _q in _l: SEMT[_s]["diz"] += kume(_s, *_q)
