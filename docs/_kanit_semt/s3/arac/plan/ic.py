"""İç semtlerin dizim kaynağı (diz.py okur). Ölçü v2 metresi: x, z. Roller ROL'deki ifadelere göre kitten seçilir; kitte yoksa atlanır.
yasla: sırtı duvarda [x, z] · acik: en yakın boş yer [x, z, yön° | [bakılan x, z]] · sira: çizgi boyunca · sac: serpme [x, z, yarıçap]…"""
B = "[ab]"
ROL = {
    # P9
    "servi": ["servi_" + B], "dut": ["dut_" + B], "incir": ["incir_" + B], "badem": ["badem_" + B], "erik": ["erik_" + B], "zeytin": ["zeytin_" + B], "nar": ["nar_" + B], "asma": ["asma_" + B],
    "defne": ["defne_" + B], "defne_cali": ["defne_cali_" + B], "cali": ["cali_" + B], "cayir": ["(ot_[abc]_a|papatya_a|gelincik_a)"], "ot": ["ot_[a-d]_a"], "ot_kuru": ["(ot_kuru_a|ot_d_a)"], "sebze": ["ot_[bc]_a"], "duvar_dibi": ["sur_dibi_" + B],
    # P16
    "kuru_duvar": ["bag_kuru60_[abc]"], "kuru_yikik": ["bag_kuru60_yikik"], "dal_cit": ["bag_dalcit30"], "agil": ["bag_agil75"],
    "tarh": ["bostan_tarh.*", "tarh_.*"], "su_dolabi": [".*su_?dolab.*"], "cikrik": ["bostan_.*(cikrik|kuyu).*"], "korkuluk": [".*korkuluk.*"], "bekci": [".*(bekci|kulube).*"], "gubre": [".*gubre.*"], "sirik": [".*sirik.*"],
    "omca": [".*omca.*"], "bag_kule": [".*bag_?kule.*"], "uzum_tekne": [".*uzum.*"], "ag": [".*ag_?sehpa.*", ".*balikci_ag.*"], "balik_kurutma": [".*(balik_kurut|kurutma).*"], "baraka": [".*balik.*baraka.*", ".*baraka.*"],
    "cekek": [".*iskele_cekek.*", "uskudar_cekek"], "kaburga": [".*(kaburga|batik).*"], "sazlik": [".*(sazlik|kamis).*"], "sogut": [".*sogut.*"], "kopru": [".*tas_?kopru.*", ".*dere.*kopru.*"], "devrik": [".*devrik.*"], "temel": [".*temel_?iz.*"], "kemer_ayak": [".*kemer_?ayak.*"],
    # P15
    "gergi": [".*(deri|debbag).*", ".*gergi.*"], "kuvet": [".*(kuvet|boya_?(kazan|tekne)).*"], "ip_kumas": [".*ip.*kumas.*", ".*camasir.*"], "yun": [".*yun.*balya.*"], "fici": [".*fici.*"], "bicki": [".*(bicki|tomruk).*"], "zift": [".*zift.*"], "odun": [".*odun.*"],
    "mezar": [".*mezar_?tas.*"], "lahit": [".*lahit.*"], "kovan": [".*kovan.*"], "simandron": [".*simandron.*"], "hucre": [".*hucre.*"], "manastir_duvar": ["(manastir|man)_duvar.*"], "kuyu": ["(?!bostan).*kuyu.*"], "yalak": [".*yalak.*"], "saman": [".*saman.*"],
    "araba": [".*(el_?araba|yuk_?araba).*"], "nalbant": [".*nalbant.*"], "sandik": [".*(sandik|kasa_).*"],
    # P14, P12
    "yuk": ["galata_yuk_[ab]"], "vinc": ["galata_vinc"], "kayik": ["galata_kayik"], "tekne": ["galata_tekne"],
}
SEMT = {
    "sfendone": {"ad": "Sfendone", "not": "Sfendone: nalbant ve arabacı atölyesi, incir", "diz": [
        ["yasla", "nalbant", -262, 158], ["yasla", "araba", -268, 163], ["yasla", "saman", -272, 150], ["acik", "yalak", -252, 128, 60], ["yasla", "odun", -276, 146], ["yasla", "saman", -248, 178],
        ["sac", "incir", [-250, 128, 6], [-232, 128, 6], [-228, 185, 8], {"n": 6, "en_yakin": 5}], ["sac", "ot_kuru", [-240, 185, 22], [-228, 125, 14], {"n": 60, "ot": True}]]},
    "hormisdas": {"ad": "Hormisdas", "not": "Hormisdas ve Sophianai: çamur, çekilmiş kayık, batık tekne, incir", "diz": [
        ["acik", "cekek", -214, 250, 20, {"egim": 1.1, "ara": 14}], ["acik", "kayik", -196, 262, 80, {"egim": .9}], ["acik", "kayik", -222, 247, 35, {"egim": 1.0, "ara": 10}], ["acik", "kaburga", -180, 262, 70, {"ara": 12, "egim": 1.2}], ["acik", "ag", -216, 241, 0], ["acik", "ag", -222, 224, 40], ["acik", "balik_kurutma", -212, 226, 0],
        ["yasla", "baraka", -226, 246], ["acik", "ag", -132, 256, 20], ["acik", "kayik", -138, 258, 100, {"egim": .9}], ["sac", "sazlik", [-196, 254, 12], [-160, 262, 10], {"n": 14, "egim": 1.2}],
        ["sac", "incir", [-213, 218, 8], [-190, 218, 10], [-140, 238, 10], {"n": 7, "en_yakin": 6}], ["sac", "ot", [-200, 235, 24], [-150, 245, 20], {"n": 110, "ot": True}]]},
    "kontoskalion": {"ad": "Kontoskalion", "not": "Kontoskalion (Kadırga): kereste, yük, vinç, tezgâhtaki tekne; ağaç yok", "diz": [
        ["acik", "tekne", -350, 214, 82, {"ara": 14, "egim": .9, "yola": True}], ["acik", "vinc", -368, 205, 160, {"ara": 10, "yola": True}], ["yasla", "yuk", -357, 178], ["acik", "yuk", -352, 171, 35], ["acik", "yuk", -366, 188, 80], ["yasla", "yuk", -372, 178], ["acik", "cekek", -330, 212, 90, {"ara": 10, "egim": 1.0}],
        ["acik", "zift", -355, 184, 0], ["acik", "bicki", -346, 176, 40], ["acik", "bicki", -362, 200, 10], ["yasla", "fici", -368, 174], ["yasla", "fici", -346, 198], ["yasla", "odun", -374, 186], ["acik", "kaburga", -376, 208, 90, {"ara": 14, "egim": .9}], ["yasla", "bicki", -334, 199]]},
    "vlanga": {"ad": "Vlanga", "not": "Vlanga: boyacı ve debbağ; dut", "diz": [
        ["acik", "kuvet", -552, 134, 20], ["acik", "kuvet", -548, 137, 60], ["acik", "kuvet", -545, 133, 100], ["yasla", "gergi", -556, 131], ["yasla", "gergi", -550, 142], ["acik", "gergi", -541, 141, 40], ["acik", "ip_kumas", -546, 128, 70, {"ara": 10}], ["acik", "ip_kumas", -538, 134, 10, {"ara": 10}], ["yasla", "yun", -561, 131], ["yasla", "fici", -566, 131], ["acik", "ip_kumas", -560, 152, 90, {"ara": 9}],
        ["sac", "dut", [-539, 128, 7], [-549, 122, 5], [-556, 153, 5], [-590, 112, 10], [-530, 100, 9], {"n": 7, "en_yakin": 7}], ["sac", "ot_kuru", [-540, 130, 14], [-575, 104, 18], {"n": 50, "ot": True}]]},
    "langa": {"ad": "Langa bostanı (dolmuş Eleutherios limanı)", "not": "Langa bostanı: tarh, ark, su dolabı, bekçi kulübesi, eski rıhtım duvarı", "diz": [
        ["sira", "kuru_duvar", [[-846, 160], [-845, 184], [-848, 210]], {"egim": 1.0}], ["sira", "kuru_duvar", [[-780, 171], [-742, 171]], {"egim": 1.0}], ["sira", "kuru_duvar", [[-843, 210], [-822, 212]], {"egim": 1.0}], ["acik", "kuru_yikik", -842, 160, 0, {"egim": 1.0}],
        ["acik", "su_dolabi", -822, 183, 0], ["yasla", "bekci", -806, 186], ["acik", "bekci", -782, 184, 60], ["acik", "korkuluk", -833, 172, 30], ["acik", "korkuluk", -768, 185, 200], ["acik", "gubre", -806, 170, 0], ["acik", "cikrik", -760, 195, 0],
        ["sac", "tarh", [-833, 172, 9], [-812, 172, 8], [-833, 195, 9], [-813, 202, 6], [-770, 185, 8], [-750, 185, 8], {"n": 30, "egim": .5}],
        ["sac", "sebze", [-833, 172, 9], [-812, 172, 8], [-833, 195, 9], [-813, 202, 6], [-770, 185, 8], [-750, 185, 8], {"n": 260, "ot": True}], ["sac", "dut", [-852, 168, 6], [-785, 200, 6], [-800, 215, 7], {"n": 5, "en_yakin": 7}], ["sac", "incir", [-846, 205, 6], [-742, 172, 6], {"n": 3, "en_yakin": 6}]]},
    "aksaray": {"ad": "Aksaray (Bous)", "not": "Aksaray: ıslak kara toprak, dut ve söğüt, deri sehpası, sakalar", "diz": [
        ["acik", "gergi", -880, 34, 120, {"ara": 9}], ["acik", "gergi", -874, 56, 60, {"ara": 9}], ["acik", "kuvet", -872, 30, 0], ["acik", "yalak", -868, 66, 0], ["acik", "kuyu", -856, 70, 0], ["yasla", "fici", -868, 38], ["acik", "kopru", -880, 14, 30, {"ara": 12, "yola": True, "egim": 1.5}],
        ["sac", "sogut", [-878, 18, 10], [-884, 60, 10], {"n": 7, "en_yakin": 6}], ["sac", "dut", [-876, 28, 8], [-862, 6, 8], [-880, 62, 7], [-850, 72, 8], [-826, 30, 8], {"n": 9, "en_yakin": 7}], ["sac", "sazlik", [-878, 14, 10], {"n": 8}], ["sac", "ot", [-876, 24, 16], [-882, 62, 16], [-848, 72, 14], {"n": 110, "ot": True}]]},
    "xerolophos": {"ad": "Xerolophos", "not": "Xerolophos: kuru taş duvar, omca, badem", "diz": [
        ["sira", "kuru_duvar", [[-1194, 235], [-1168, 230]], {"egim": 1.6}], ["sira", "kuru_duvar", [[-1222, 214], [-1212, 236]], {"egim": 1.6}], ["acik", "kuru_yikik", -1186, 226, 20, {"egim": 1.2}], ["sira", "kuru_duvar", [[-1192, 262], [-1168, 260]], {"egim": 1.8}],
        ["sac", "omca", [-1180, 249, 10], [-1212, 224, 8], [-1204, 256, 7], {"n": 60, "egim": 1.0, "en_yakin": 1.6}], ["acik", "bag_kule", -1184, 218, 0], ["acik", "uzum_tekne", -1176, 222, 30],
        ["sac", "badem", [-1180, 220, 9], [-1212, 214, 8], [-1186, 206, 7], [-1160, 212, 6], {"n": 10, "en_yakin": 5, "egim": 1.0}], ["sac", "zeytin", [-1222, 234, 8], [-1206, 246, 8], {"n": 4, "en_yakin": 7, "egim": 1.4}], ["sac", "ot_kuru", [-1185, 222, 22], [-1210, 240, 16], {"n": 130, "ot": True}]]},
    "mokios": {"ad": "Mokios sarnıcı (bostan)", "not": "Mokios: kenarında kilise yıkıntısı, incir, kapari", "diz": [
        ["acik", "kilise_yikik", -1238, 98, -35, {"ara": 16, "egim": .9}], ["acik", "su_dolabi", -1240, 130, 0], ["acik", "kuyu", -1262, 104, 0], ["sac", "incir", [-1284, 108, 7], [-1256, 96, 6], [-1234, 108, 7], {"n": 7, "en_yakin": 5}], ["sac", "ot_kuru", [-1262, 104, 18], [-1290, 100, 12], {"n": 90, "ot": True}]]},
    "kyparission": {"ad": "Kyparission", "not": "Kyparission: servi öbekleri, küçük manastır ve mezarlık, çiçekli erik ve badem", "diz": [
        ["acik", "kilise_tek", -1184, -142, 0, {"ara": 12}], ["sira", "kuru_duvar", [[-1206, -128], [-1194, -150], [-1172, -152]], {"egim": .9}], ["sira", "kuru_duvar", [[-1153, -106], [-1138, -106]], {"egim": .9}], ["acik", "kuru_yikik", -1172, -132, 90],
        ["sac", "mezar", [-1192, -132, 9], [-1144, -98, 6], [-1226, -134, 8], {"n": 34, "en_yakin": 1.7}], ["acik", "lahit", -1182, -130, 20], ["acik", "kovan", -1174, -146, 0], ["acik", "kovan", -1146, -92, 40], ["acik", "simandron", -1178, -136, 0], ["yasla", "odun", -1160, -100],
        ["sac", "servi", [-1190, -136, 11], [-1226, -136, 10], [-1168, -168, 11], [-1142, -98, 8], [-1116, -100, 8], [-1174, -72, 9], [-1208, -166, 8], {"n": 62, "en_yakin": 2.0}], ["sac", "erik", [-1150, -112, 7], [-1180, -122, 9], [-1140, -88, 7], [-1212, -124, 8], {"n": 9, "en_yakin": 4}], ["sac", "badem", [-1160, -122, 8], [-1204, -140, 9], [-1130, -104, 8], {"n": 6, "en_yakin": 4}],
        ["sac", "cayir", [-1186, -136, 22], [-1226, -136, 14], [-1142, -98, 11], [-1168, -166, 14], [-1116, -98, 10], {"n": 330, "ot": True}]]},
    "psamathia": {"ad": "Psamathia", "not": "Psamathia: bağ yamacı, asma çardağı, nar, kurutulan balık ve ağ", "diz": [
        ["sira", "kuru_duvar", [[-1374, 285], [-1356, 296], [-1338, 308]], {"egim": 2.0}], ["sira", "dal_cit", [[-1404, 240], [-1386, 238]], {"egim": .8}], ["yasla", "asma", -1388, 254], ["yasla", "asma", -1366, 262], ["acik", "asma", -1393, 242, 0], ["yasla", "asma", -1404, 262],
        ["sac", "omca", [-1356, 296, 10], [-1331, 274, 8], {"n": 44, "egim": 1.4, "en_yakin": 1.6}], ["acik", "ag", -1390, 246, 40], ["acik", "ag", -1398, 238, 100], ["acik", "balik_kurutma", -1394, 247, 10], ["yasla", "baraka", -1384, 252],
        ["sac", "nar", [-1394, 236, 10], [-1366, 248, 8], [-1350, 270, 9], [-1412, 252, 7], {"n": 12, "en_yakin": 4, "egim": 1.0}], ["sac", "incir", [-1378, 236, 9], [-1330, 294, 9], {"n": 4, "en_yakin": 6, "egim": 1.2}], ["sac", "cayir", [-1393, 234, 17], [-1366, 246, 10], {"n": 150, "ot": True}]]},
    "sur_dibi": {"ad": "Psamathia", "not": "Marmara suru dibi (Psamathia): çekilmiş kayık, ağ, yaslanmış baraka", "diz": [
        ["yasla", "kayik", -1012, 292, {"yola": True, "egim": .8}], ["yasla", "baraka", -1030, 292, {"yola": True}], ["yasla", "ag", -1008, 291, {"yola": True}], ["acik", "ag", -1016, 291, 0, {"yola": True}], ["acik", "cekek", -1040, 290, 90, {"yola": True, "egim": .9}], ["yasla", "fici", -1020, 291, {"yola": True}], ["yasla", "yuk", -1036, 288, {"yola": True}], ["yasla", "yuk", -996, 288, {"yola": True}],
        ["acik", "ag", -1000, 262, 30], ["acik", "kayik", -996, 266, 40, {"egim": 1.0}], ["acik", "kayik", -1022, 262, 100, {"egim": 1.1, "ara": 10}], ["sac", "duvar_dibi", [-1012, 292, 22], {"n": 26, "ot": True}], ["sac", "incir", [-1030, 262, 9], [-990, 268, 8], {"n": 5, "en_yakin": 6, "egim": 1.0}], ["sac", "ot_kuru", [-1010, 290, 26], [-1015, 262, 20], {"n": 90, "ot": True}]]},
    "studios": {"ad": "Studios", "not": "Studios: manastır bahçesi, zeytinlik, hücre dizisi", "diz": [
        ["sira", "manastir_duvar", [[-1560, 446], [-1548, 446]]], ["acik", "hucre", -1558, 470, 90, {"ara": 10}], ["acik", "simandron", -1545, 452, 0], ["acik", "kuyu", -1548, 444, 0], ["sira", "kuru_duvar", [[-1524, 443], [-1494, 447]], {"egim": 1.6}],
        ["sac", "zeytin", [-1512, 476, 13], [-1556, 482, 9], [-1518, 446, 8], {"n": 13, "en_yakin": 6, "egim": 1.6}], ["sac", "servi", [-1547, 456, 6], [-1552, 470, 6], {"n": 6, "en_yakin": 2.4}], ["sac", "defne", [-1540, 446, 6], {"n": 3, "en_yakin": 3}],
        ["sac", "sebze", [-1514, 454, 8], [-1504, 475, 8], [-1557, 481, 7], {"n": 130, "ot": True}]]},
    "altin_kapi": {"ad": "Altın Kapı bostanları", "not": "Altın Kapı bostanları: düz tarla, tek servi, marul tarhı", "diz": [
        ["sira", "kuru_duvar", [[-1704, 545], [-1662, 547]], {"egim": 1.0}], ["sira", "dal_cit", [[-1656, 546], [-1638, 545]], {"egim": 1.0}], ["acik", "servi", -1668, 551, 0], ["sac", "tarh", [-1693, 557, 7], [-1671, 561, 7], [-1649, 555, 7], {"n": 22, "egim": .6}],
        ["sac", "sebze", [-1693, 557, 8], [-1671, 561, 8], [-1649, 555, 7], {"n": 200, "ot": True}], ["sac", "zeytin", [-1690, 576, 9], [-1650, 572, 8], {"n": 6, "en_yakin": 6, "egim": 1.6}], ["acik", "araba", -1660, 545, 80], ["acik", "bekci", -1684, 570, 0, {"egim": 1.0}]]},
}
