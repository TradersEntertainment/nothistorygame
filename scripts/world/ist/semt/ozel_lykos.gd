extends RefCounted
## LYKOS VADİSİ, semtin kendi kurucusu (kanca-1a, yazan S1 Kol B). Yalnız GÖRÜNÜŞ: `--semt=Lykos`; katı parça (çit, kuyu,
## barınak) yalnız `--semt-arsa=1` ile dizilir. Eski çarpışma, yürünen yüzey ve yol hiç değişmez.
##   · vadinin çukurunda kıvrılan dere (sığ su, çamur kıyı, kamış)
##   · bostan: tarh, ark; bağ: omca sıraları; ekin
##   · avlu ve bahçelerin eski düz renkli ağaçlarıyla tarh kutularının çizimi kapanır, AYNI köke P9 ağacı dikilir (gövde kutusu durur)
## Kardeş kurucular (ozel_deuteron, ozel_romanos_ici, ozel_surici42b) aşağıdaki ortak işlevleri buradan çağırır.
##
## Yer bilgisi baştan ölçüldü: parseller IstSokak'ın boş (0) hücrelerinden seçildi, kurarken yeniden sınanır; hücre dolmuşsa
## o karo dizilmez.

const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")

const SEMT := "Lykos"
const BOLUM := []
const DUNYA := "v2"
const PARCA := ["bostan_tarh60_kara", "bostan_tarh60_marul", "bostan_tarh60_lahana", "bostan_tarh60_sogan", "bostan_tarh60_bakla",
	"bostan_tarh60_dikili", "bostan_ark60_duz", "bostan_dolap", "bostan_kulube", "bostan_kuyu", "bostan_korkuluk", "bostan_gubre",
	"bag_dalcit30", "bag_kuru60_a", "bag_kuru60_b", "bag_kuru60_yikik", "ot_d_a", "ot_b_a", "ot_a_a",
	"koy_samanlik", "esya_tas_d", "esya_tas_a", "kiyi_kapi_orulu", "kapi_pempton"]

const KARO := 6.0                    # tarh, bağ ve ekin karosu (m)
const SIRA := 7.1                    # bostanda sıra aralığı: tarh + ark

const DERE := [
	[-1609.0, -405.0], [-1606.9, -403.5], [-1605.0, -401.9], [-1603.1, -400.2],
	[-1601.3, -398.7], [-1599.3, -397.2], [-1597.1, -396.0], [-1595.0, -394.7],
	[-1592.8, -393.3], [-1590.7, -391.9], [-1588.4, -390.6], [-1586.1, -389.6],
	[-1583.7, -388.8], [-1581.3, -388.2], [-1578.7, -387.8], [-1575.9, -387.5],
	[-1573.3, -387.2], [-1571.3, -385.6], [-1570.0, -382.8], [-1567.3, -382.8],
	[-1564.7, -382.6], [-1562.3, -382.0], [-1560.4, -379.9], [-1558.6, -377.8],
	[-1556.6, -375.9], [-1554.7, -374.2], [-1552.6, -372.9], [-1550.5, -371.8],
	[-1548.2, -370.9], [-1545.8, -370.0], [-1543.3, -369.1], [-1540.9, -368.2],
	[-1538.5, -367.3], [-1536.2, -366.4], [-1533.8, -365.5], [-1531.4, -364.9],
	[-1528.9, -364.5], [-1526.2, -364.9], [-1523.8, -364.1], [-1521.5, -363.2],
	[-1519.2, -362.2], [-1515.2, -364.0], [-1512.6, -362.8], [-1510.6, -361.0],
	[-1509.0, -358.9], [-1507.7, -356.5], [-1506.6, -354.0], [-1505.4, -351.5],
	[-1504.0, -349.2], [-1502.3, -347.1], [-1500.2, -345.6], [-1497.8, -344.4],
	[-1495.3, -343.5], [-1492.8, -342.9], [-1490.5, -342.0], [-1488.3, -341.0],
	[-1486.2, -339.7], [-1484.2, -338.3], [-1482.1, -336.9], [-1479.9, -335.7],
	[-1477.5, -334.8], [-1475.0, -334.2], [-1472.3, -333.9], [-1469.5, -333.6],
	[-1466.9, -333.2], [-1464.3, -332.5], [-1462.1, -331.4], [-1460.1, -329.9],
	[-1458.4, -328.0], [-1456.8, -325.8], [-1455.2, -323.6], [-1453.3, -321.5],
	[-1451.0, -320.0], [-1448.4, -319.1], [-1445.7, -321.0], [-1443.2, -320.7],
	[-1440.9, -319.9], [-1438.6, -318.8], [-1436.5, -317.4], [-1434.8, -315.6],
	[-1433.3, -313.2], [-1431.0, -311.8], [-1428.5, -310.8], [-1425.8, -310.4],
	[-1423.2, -310.5], [-1420.6, -311.1], [-1418.0, -312.1], [-1415.5, -313.2],
	[-1412.7, -314.0], [-1410.0, -313.4], [-1408.2, -309.8], [-1405.8, -308.9],
	[-1403.5, -308.0], [-1401.1, -307.2],
]
const PARSEL := [
	["bostan", -1503.0, -417.0, 314.7, 5, 5], ["ekin", -1463.91, -449.73, 165.9, 6, 3], ["bag", -1423.0, -337.0, 229.9, 5, 3], ["bag", -1386.91, -625.15, 45.9, 6, 3],
	["ekin", -1419.0, -575.0, 134.5, 5, 3], ["bostan", -1303.39, -575.55, 140.6, 5, 3], ["bostan", -1543.0, -337.0, 63.9, 5, 2], ["bostan", -1586.45, -262.49, 24.7, 5, 2],
	["bag", -1477.0, -497.0, 57.2, 5, 2], ["bostan", -1541.02, -451.92, 34.6, 3, 3], ["bostan", -1475.0, -253.0, 117.6, 3, 2], ["ekin", -1393.16, -529.09, 46.0, 3, 3],
	["bag", -1469.0, -291.0, 2.3, 3, 2], ["bostan", -1301.97, -535.43, 171.7, 4, 2], ["bag", -1533.0, -381.0, 168.1, 3, 2], ["ekin", -1662.27, -216.03, 123.1, 5, 2],
	["ekin", -1415.0, -491.0, 18.6, 3, 2], ["bostan", -1497.57, -241.92, 285.1, 2, 2], ["bostan", -1495.0, -581.0, 58.9, 2, 1], ["bostan", -1257.0, -545.0, 130.9, 2, 1],
	["bag", -1451.0, -337.0, 296.5, 2, 1], ["bag", -1461.0, -353.0, 302.2, 2, 1], ["bostan", -1597.97, -415.44, 351.5, 3, 1], ["bostan", -1553.0, -409.0, 82.2, 2, 1],
	["bostan", -1445.0, -543.0, 328.3, 2, 1], ["ekin", -1344.6, -488.8, 217.0, 3, 1], ["ekin", -1417.0, -471.0, 282.3, 2, 1], ["bostan", -1468.42, -570.36, 61.8, 3, 1],
	["bostan", -1575.76, -347.73, 65.5, 3, 1], ["bostan", -1497.0, -223.0, 282.6, 2, 1], ["bostan", -1471.73, -414.09, 255.9, 3, 1], ["ekin", -1559.88, -488.22, 291.8, 3, 1],
	["bostan", -1527.0, -261.0, 13.3, 2, 1], ["bag", -1386.99, -579.23, 47.9, 3, 1], ["bostan", -1535.38, -546.16, 152.9, 2, 2], ["bag", -1467.0, -317.0, 107.5, 2, 1],
	["bostan", -1531.0, -227.0, 87.8, 2, 1], ["bostan", -1345.0, -557.0, 33.8, 2, 1], ["bag", -1358.99, -611.23, 47.9, 3, 1], ["bostan", -1500.97, -365.26, 311.0, 3, 1],
	["bostan", -1542.61, -519.53, 122.4, 3, 1], ["bag", -1365.0, -649.0, 131.1, 2, 1], ["bostan", -1504.37, -514.59, 125.2, 3, 2], ["bag", -1471.82, -379.97, 20.1, 3, 1],
	["bostan", -1329.0, -611.0, 130.8, 2, 1], ["bostan", -1253.0, -221.0, 180.0, 2, 1], ["bostan", -1435.0, -373.0, 17.3, 2, 1], ["bag", -1379.0, -607.23, 48.1, 3, 1],
	["bag", -1337.0, -631.0, 39.4, 2, 1], ["bostan", -1625.0, -231.0, 133.6, 2, 1], ["bostan", -1561.0, -461.0, 206.3, 2, 1], ["bostan", -1530.75, -499.44, 305.6, 3, 1],
	["bag", -1389.0, -647.0, 223.6, 2, 1], ["bostan", -1614.32, -446.3, 64.0, 3, 1], ["bostan", -1581.0, -285.0, 7.3, 2, 1], ["bostan", -1545.0, -309.0, 6.4, 2, 1],
	["bag", -1646.05, -378.45, 349.4, 3, 1], ["bag", -1553.0, -285.0, 6.8, 2, 1], ["bostan", -1575.0, -421.0, 35.3, 2, 1], ["bostan", -1619.0, -213.0, 41.0, 2, 1],
	["bag", -1569.0, -221.0, 112.5, 2, 1], ["ekin", -1389.0, -505.0, 312.0, 2, 1], ["bag", -1571.0, -503.0, 50.3, 2, 1], ["bostan", -1495.0, -283.0, 357.0, 2, 1],
	["bostan", -1337.0, -539.0, 304.2, 2, 1], ["bostan", -1497.0, -263.0, 357.0, 2, 1], ["bostan", -1417.0, -191.0, 162.3, 2, 1], ["ekin", -1429.0, -551.0, 138.0, 2, 1],
	["ekin", -1429.5, -441.96, 279.6, 3, 1], ["bag", -1627.0, -409.0, 133.8, 2, 1], ["bostan", -1357.0, -535.0, 36.5, 2, 1], ["bostan", -1511.0, -331.0, 319.9, 2, 1],
	["bostan", -1597.0, -377.0, 37.8, 2, 1],
]

## Elle seçilen yerler: [parça, x, z, dönüş°, katı mı, ölçek]
const YER := [
	["bostan_dolap", -1496, -351, 160, true], ["bostan_dolap", -1578, -378, 320, true], ["bostan_dolap", -1479, -347, 20, true], ["bostan_kulube", -1528, -343, 280, true],
	["bostan_kulube", -1479, -424, 38, true], ["bostan_kulube", -1580, -430, 177, true], ["bostan_kuyu", -1501, -394, 306, true], ["bostan_kuyu", -1550, -444, 310, true],
	["bostan_gubre", -1522, -328, 147, true], ["bostan_gubre", -1470, -395, 44, true], ["bostan_gubre", -1560, -426, 261, true], ["bostan_gubre", -1588, -273, 176, true],
	["koy_samanlik", -1402, -322, 201, true], ["koy_samanlik", -1488, -330, 212, true], ["koy_samanlik", -1572, -456, 9, true], ["koy_samanlik", -1472, -327, 16, true],
	["koy_samanlik", -1590, -438, 53, true], ["bostan_sirik40", -1536, -329, 227, true], ["bostan_sirik40", -1491, -434, 333, true], ["bostan_sirik40", -1422, -319, 115, true],
	["esya_araba_a", -1538, -322, 178, true, 1.25], ["esya_araba_a", -1410, -318, 43, true, 1.25], ["esya_araba_a", -1470, -300, 254, true, 1.25], ["bostan_korkuluk", -1504.0, -416.6, 311, true],
	["bostan_korkuluk", -1463.7, -449.3, 102, true], ["bostan_korkuluk", -1419.3, -574.6, 87, true], ["bostan_korkuluk", -1305.1, -575.1, 208, true], ["bostan_korkuluk", -1542.0, -336.6, 350, true],
	["bostan_korkuluk", -1586.1, -262.1, 100, true], ["bostan_korkuluk", -1540.8, -451.5, 216, true], ["bostan_korkuluk", -1476.2, -252.6, 262, true], ["bostan_korkuluk", -1391.7, -528.7, 210, true],
	["bostan_korkuluk", -1299.2, -535.0, 241, true], ["bostan_korkuluk", -1662.2, -215.6, 157, true], ["bostan_korkuluk", -1413.5, -490.6, 300, true], ["bostan_korkuluk", -1503.1, -514.2, 241, true],
	["bag_dalcit30", -1499.17, -439.78, 314.7, true], ["bag_dalcit30", -1497.06, -437.65, 314.7, true], ["bag_dalcit30", -1494.95, -435.52, 314.7, true], ["bag_dalcit30", -1488.62, -429.12, 314.7, true],
	["bag_dalcit30", -1486.51, -426.99, 314.7, true], ["bag_dalcit30", -1484.4, -424.86, 314.7, true], ["bag_dalcit30", -1447.31, -437.83, 255.9, true], ["bag_dalcit30", -1446.58, -440.74, 255.9, true],
	["bag_dalcit30", -1445.85, -443.65, 255.9, true], ["bag_dalcit30", -1445.12, -446.56, 255.9, true], ["bag_dalcit30", -1444.39, -449.47, 255.9, true], ["bag_dalcit30", -1483.43, -449.99, 75.9, true],
	["bag_dalcit30", -1482.7, -452.9, 75.9, true], ["bag_dalcit30", -1481.97, -455.81, 75.9, true], ["bag_dalcit30", -1481.24, -458.72, 75.9, true], ["bag_dalcit30", -1480.51, -461.63, 75.9, true],
	["bag_kuru60_yikik", -1428.59, -345.89, 49.9, true], ["bag_kuru60_b", -1432.71, -340.99, 49.9, true], ["bag_kuru60_b", -1403.0, -622.92, 45.9, true], ["bag_kuru60_a", -1394.09, -632.11, 45.9, true],
	["bag_dalcit30", -1416.67, -558.36, 134.5, true], ["bag_dalcit30", -1422.98, -564.78, 134.5, true], ["bag_dalcit30", -1425.08, -566.92, 134.5, true], ["bag_dalcit30", -1427.18, -569.06, 134.5, true],
	["bag_dalcit30", -1429.29, -571.2, 134.5, true], ["bag_dalcit30", -1431.39, -573.34, 134.5, true], ["bag_dalcit30", -1433.49, -575.48, 134.5, true], ["bag_dalcit30", -1404.51, -574.52, 314.5, true],
	["bag_dalcit30", -1406.61, -576.66, 314.5, true], ["bag_dalcit30", -1408.71, -578.8, 314.5, true], ["bag_dalcit30", -1410.82, -580.94, 314.5, true], ["bag_dalcit30", -1417.12, -587.36, 314.5, true],
	["bag_dalcit30", -1419.23, -589.5, 314.5, true], ["bag_dalcit30", -1421.33, -591.64, 314.5, true], ["bag_dalcit30", -1294.83, -560.76, 230.6, true], ["bag_dalcit30", -1292.93, -563.08, 230.6, true],
	["bag_dalcit30", -1291.03, -565.39, 230.6, true], ["bag_dalcit30", -1287.22, -570.03, 230.6, true], ["bag_dalcit30", -1539.03, -326.7, 243.9, true], ["bag_dalcit30", -1535.07, -334.78, 243.9, true],
	["bag_dalcit30", -1533.75, -337.48, 243.9, true], ["bag_dalcit30", -1532.43, -340.17, 243.9, true], ["bag_dalcit30", -1541.35, -354.01, 333.9, true], ["bag_dalcit30", -1535.96, -351.37, 333.9, true],
	["bag_dalcit30", -1533.27, -350.05, 333.9, true], ["bag_dalcit30", -1530.57, -348.73, 333.9, true], ["bag_dalcit30", -1595.33, -249.49, 204.7, true], ["bag_dalcit30", -1589.88, -252.0, 204.7, true],
	["bag_dalcit30", -1584.43, -254.5, 204.7, true], ["bag_dalcit30", -1581.7, -255.76, 204.7, true], ["bag_dalcit30", -1578.98, -257.01, 204.7, true], ["bag_dalcit30", -1576.25, -258.27, 204.7, true],
	["bag_dalcit30", -1573.53, -259.52, 204.7, true], ["bag_dalcit30", -1570.8, -260.77, 204.7, true], ["bag_dalcit30", -1603.49, -261.26, 114.7, true], ["bag_dalcit30", -1600.99, -255.8, 114.7, true],
	["bag_dalcit30", -1599.73, -253.08, 114.7, true], ["bag_dalcit30", -1598.48, -250.35, 114.7, true], ["bag_dalcit30", -1573.17, -271.9, 294.7, true], ["bag_dalcit30", -1571.91, -269.18, 294.7, true],
	["bag_dalcit30", -1569.41, -263.72, 294.7, true], ["bag_kuru60_a", -1484.62, -498.1, 57.2, true], ["bag_kuru60_a", -1481.15, -503.48, 57.2, true], ["bag_kuru60_yikik", -1477.68, -508.86, 57.2, true],
	["bag_dalcit30", -1551.34, -458.95, 34.6, true], ["bag_dalcit30", -1548.87, -460.66, 34.6, true], ["bag_dalcit30", -1546.4, -462.36, 34.6, true], ["bag_dalcit30", -1541.46, -465.77, 34.6, true],
	["bag_dalcit30", -1478.7, -242.6, 117.6, true], ["bag_dalcit30", -1480.09, -245.26, 117.6, true], ["bag_dalcit30", -1481.48, -247.92, 117.6, true], ["bag_dalcit30", -1482.87, -250.58, 117.6, true],
	["bag_dalcit30", -1484.26, -253.24, 117.6, true], ["bag_dalcit30", -1465.74, -252.76, 297.6, true], ["bag_dalcit30", -1467.13, -255.42, 297.6, true], ["bag_dalcit30", -1468.52, -258.08, 297.6, true],
	["bag_dalcit30", -1469.91, -260.74, 297.6, true], ["bag_dalcit30", -1471.3, -263.4, 297.6, true], ["bag_dalcit30", -1479.63, -261.86, 27.6, true], ["bag_dalcit30", -1476.97, -263.25, 27.6, true],
	["bag_dalcit30", -1391.18, -516.75, 226.0, true], ["bag_dalcit30", -1387.01, -521.06, 226.0, true], ["bag_dalcit30", -1384.92, -523.22, 226.0, true], ["bag_dalcit30", -1382.84, -525.38, 226.0, true],
	["bag_dalcit30", -1403.34, -525.02, 136.0, true], ["bag_dalcit30", -1401.19, -522.94, 136.0, true], ["bag_dalcit30", -1399.03, -520.85, 136.0, true], ["bag_dalcit30", -1396.87, -518.77, 136.0, true],
	["bag_dalcit30", -1394.71, -516.69, 136.0, true], ["bag_dalcit30", -1391.61, -541.49, 316.0, true], ["bag_dalcit30", -1389.45, -539.41, 316.0, true], ["bag_dalcit30", -1382.98, -533.16, 316.0, true],
	["bag_dalcit30", -1380.82, -531.07, 316.0, true], ["bag_kuru60_yikik", -1475.11, -283.75, 182.3, true], ["bag_dalcit30", -1292.75, -525.9, 171.7, true], ["bag_dalcit30", -1298.69, -526.77, 171.7, true],
	["bag_dalcit30", -1301.65, -527.2, 171.7, true], ["bag_dalcit30", -1304.62, -527.63, 171.7, true], ["bag_dalcit30", -1307.59, -528.06, 171.7, true], ["bag_dalcit30", -1310.56, -528.5, 171.7, true],
	["bag_dalcit30", -1313.53, -528.93, 171.7, true], ["bag_dalcit30", -1290.41, -541.93, 351.7, true], ["bag_dalcit30", -1293.38, -542.36, 351.7, true], ["bag_dalcit30", -1296.35, -542.8, 351.7, true],
	["bag_dalcit30", -1302.29, -543.66, 351.7, true], ["bag_dalcit30", -1305.25, -544.09, 351.7, true], ["bag_dalcit30", -1308.22, -544.53, 351.7, true], ["bag_dalcit30", -1315.7, -531.37, 81.7, true],
	["bag_dalcit30", -1314.83, -537.31, 81.7, true], ["bag_dalcit30", -1314.4, -540.28, 81.7, true], ["bag_dalcit30", -1313.97, -543.24, 81.7, true], ["bag_kuru60_yikik", -1542.13, -386.19, 78.1, true],
	["bag_dalcit30", -1662.4, -203.41, 123.1, true], ["bag_dalcit30", -1664.04, -205.92, 123.1, true], ["bag_dalcit30", -1665.68, -208.44, 123.1, true], ["bag_dalcit30", -1667.31, -210.95, 123.1, true],
	["bag_dalcit30", -1668.95, -213.46, 123.1, true], ["bag_dalcit30", -1670.59, -215.98, 123.1, true], ["bag_dalcit30", -1672.23, -218.49, 123.1, true], ["bag_dalcit30", -1675.51, -223.52, 123.1, true],
	["bag_dalcit30", -1424.34, -495.24, 18.6, true], ["bag_dalcit30", -1421.5, -496.2, 18.6, true], ["bag_dalcit30", -1415.81, -498.11, 18.6, true], ["bag_dalcit30", -1412.97, -499.07, 18.6, true],
	["bag_dalcit30", -1410.12, -500.03, 18.6, true], ["bag_dalcit30", -1414.19, -483.89, 198.6, true], ["bag_dalcit30", -1411.35, -484.84, 198.6, true], ["bag_dalcit30", -1408.5, -485.8, 198.6, true],
	["bag_dalcit30", -1405.66, -486.76, 198.6, true], ["bag_dalcit30", -1425.91, -492.08, 108.6, true], ["bag_dalcit30", -1424.0, -486.39, 108.6, true], ["bag_dalcit30", -1423.04, -483.55, 108.6, true],
	["bag_dalcit30", -1490.92, -248.37, 285.1, true], ["bag_dalcit30", -1490.14, -245.48, 285.1, true], ["bag_dalcit30", -1488.58, -239.69, 285.1, true], ["bag_dalcit30", -1506.56, -244.15, 105.1, true],
	["bag_dalcit30", -1505.78, -241.26, 105.1, true], ["bag_dalcit30", -1493.6, -250.24, 15.1, true], ["bag_dalcit30", -1496.5, -249.46, 15.1, true], ["bag_dalcit30", -1502.29, -247.9, 15.1, true],
	["bag_dalcit30", -1505.19, -247.12, 15.1, true], ["bag_dalcit30", -1498.64, -234.38, 195.1, true], ["bag_dalcit30", -1501.54, -233.6, 195.1, true], ["bag_dalcit30", -1501.22, -579.5, 58.9, true],
	["bag_dalcit30", -1499.67, -582.07, 58.9, true], ["bag_dalcit30", -1496.57, -587.2, 58.9, true], ["bag_dalcit30", -1493.43, -574.8, 238.9, true], ["bag_dalcit30", -1491.88, -577.37, 238.9, true],
	["bag_dalcit30", -1488.78, -582.5, 238.9, true], ["bag_dalcit30", -1501.18, -576.56, 148.9, true], ["bag_dalcit30", -1496.05, -573.46, 148.9, true], ["bag_dalcit30", -1493.95, -588.54, 328.9, true],
	["bag_dalcit30", -1491.38, -586.99, 328.9, true], ["bag_dalcit30", -1257.49, -538.62, 130.9, true], ["bag_dalcit30", -1261.42, -543.15, 130.9, true], ["bag_dalcit30", -1263.39, -545.42, 130.9, true],
	["bag_dalcit30", -1259.32, -552.26, 40.9, true], ["bag_kuru60_b", -1459.32, -357.84, 302.2, true], ["bag_dalcit30", -1558.12, -405.16, 82.2, true], ["bag_dalcit30", -1557.71, -408.13, 82.2, true],
	["bag_dalcit30", -1556.9, -414.08, 82.2, true], ["bag_dalcit30", -1548.7, -406.9, 262.2, true], ["bag_dalcit30", -1548.29, -409.87, 262.2, true], ["bag_dalcit30", -1547.88, -412.84, 262.2, true],
	["bag_dalcit30", -1446.44, -549.24, 328.3, true], ["bag_dalcit30", -1441.33, -546.08, 328.3, true], ["bag_dalcit30", -1438.78, -544.51, 328.3, true], ["bag_dalcit30", -1452.53, -544.13, 58.3, true],
	["bag_dalcit30", -1337.52, -496.02, 307.0, true], ["bag_dalcit30", -1351.68, -481.58, 127.0, true], ["bag_dalcit30", -1419.96, -477.52, 12.3, true], ["bag_dalcit30", -1414.04, -464.48, 192.3, true],
	["bag_dalcit30", -1475.97, -565.9, 61.8, true], ["bag_dalcit30", -1474.56, -568.54, 61.8, true], ["bag_dalcit30", -1471.72, -573.83, 61.8, true], ["bag_dalcit30", -1470.3, -576.48, 61.8, true],
	["bag_dalcit30", -1468.89, -579.12, 61.8, true], ["bag_dalcit30", -1463.69, -579.17, 331.8, true], ["bag_dalcit30", -1574.34, -358.07, 335.5, true], ["bag_dalcit30", -1571.61, -356.83, 335.5, true],
	["bag_dalcit30", -1493.54, -228.38, 282.6, true], ["bag_dalcit30", -1492.89, -225.46, 282.6, true], ["bag_dalcit30", -1491.58, -219.6, 282.6, true], ["bag_dalcit30", -1498.53, -229.83, 12.6, true],
	["bag_dalcit30", -1465.49, -420.26, 255.9, true], ["bag_dalcit30", -1466.95, -414.44, 255.9, true], ["bag_dalcit30", -1467.68, -411.53, 255.9, true], ["bag_dalcit30", -1468.41, -408.62, 255.9, true],
	["bag_dalcit30", -1469.14, -405.71, 255.9, true], ["bag_dalcit30", -1474.32, -422.47, 75.9, true], ["bag_dalcit30", -1475.05, -419.56, 75.9, true], ["bag_dalcit30", -1475.78, -416.65, 75.9, true],
	["bag_dalcit30", -1476.51, -413.74, 75.9, true], ["bag_dalcit30", -1556.72, -491.1, 291.8, true], ["bag_dalcit30", -1553.38, -482.74, 291.8, true], ["bag_dalcit30", -1564.99, -496.95, 21.8, true],
	["bag_dalcit30", -1532.43, -264.39, 13.3, true], ["bag_dalcit30", -1529.51, -265.08, 13.3, true], ["bag_dalcit30", -1523.67, -266.46, 13.3, true], ["bag_dalcit30", -1530.33, -255.54, 193.3, true],
	["bag_dalcit30", -1527.41, -256.23, 193.3, true], ["bag_dalcit30", -1524.49, -256.92, 193.3, true], ["bag_kuru60_yikik", -1389.96, -581.91, 47.9, true], ["bag_kuru60_a", -1385.67, -586.66, 47.9, true],
	["bag_kuru60_a", -1384.02, -576.55, 227.9, true], ["bag_kuru60_a", -1379.73, -581.3, 227.9, true], ["bag_dalcit30", -1535.06, -536.9, 152.9, true], ["bag_dalcit30", -1540.41, -539.63, 152.9, true],
	["bag_dalcit30", -1351.27, -558.28, 33.8, true], ["bag_dalcit30", -1348.78, -559.95, 33.8, true], ["bag_dalcit30", -1343.72, -552.38, 213.8, true], ["bag_kuru60_a", -1366.25, -609.16, 47.9, true],
	["bag_kuru60_yikik", -1361.96, -613.91, 47.9, true], ["bag_dalcit30", -1502.46, -373.91, 311.0, true], ["bag_dalcit30", -1498.52, -369.38, 311.0, true], ["bag_dalcit30", -1496.55, -367.11, 311.0, true],
	["bag_dalcit30", -1494.58, -364.85, 311.0, true], ["bag_dalcit30", -1507.36, -365.67, 131.0, true], ["bag_dalcit30", -1503.42, -361.14, 131.0, true], ["bag_dalcit30", -1501.45, -358.88, 131.0, true],
	["bag_dalcit30", -1499.48, -356.61, 131.0, true], ["bag_dalcit30", -1505.27, -374.78, 41.0, true], ["bag_dalcit30", -1507.53, -372.81, 41.0, true], ["bag_dalcit30", -1494.41, -357.71, 221.0, true],
	["bag_dalcit30", -1542.43, -510.76, 122.4, true], ["bag_dalcit30", -1545.65, -515.83, 122.4, true], ["bag_dalcit30", -1547.26, -518.36, 122.4, true], ["bag_dalcit30", -1548.86, -520.89, 122.4, true],
	["bag_dalcit30", -1534.75, -515.64, 302.4, true], ["bag_dalcit30", -1536.36, -518.17, 302.4, true], ["bag_dalcit30", -1537.96, -520.7, 302.4, true], ["bag_dalcit30", -1539.57, -523.23, 302.4, true],
	["bag_dalcit30", -1542.79, -528.3, 302.4, true], ["bag_dalcit30", -1539.78, -509.48, 212.4, true], ["bag_dalcit30", -1537.25, -511.09, 212.4, true], ["bag_kuru60_a", -1364.09, -654.04, 311.1, true],
	["bag_dalcit30", -1493.43, -513.13, 305.2, true], ["bag_dalcit30", -1495.16, -515.58, 305.2, true], ["bag_dalcit30", -1496.89, -518.03, 305.2, true], ["bag_dalcit30", -1498.62, -520.48, 305.2, true],
	["bag_dalcit30", -1502.07, -525.39, 305.2, true], ["bag_dalcit30", -1515.04, -519.3, 35.2, true], ["bag_dalcit30", -1512.59, -521.03, 35.2, true], ["bag_dalcit30", -1507.68, -524.49, 35.2, true],
	["bag_dalcit30", -1505.23, -526.22, 35.2, true], ["bag_kuru60_a", -1476.46, -374.01, 200.1, true], ["bag_kuru60_yikik", -1470.45, -376.21, 200.1, true], ["bag_dalcit30", -1329.5, -604.62, 130.8, true],
	["bag_dalcit30", -1335.38, -611.43, 130.8, true], ["bag_dalcit30", -1322.62, -610.57, 310.8, true], ["bag_dalcit30", -1324.58, -612.84, 310.8, true], ["bag_dalcit30", -1326.54, -615.11, 310.8, true],
	["bag_dalcit30", -1324.43, -605.7, 220.8, true], ["bag_dalcit30", -1322.16, -607.66, 220.8, true], ["bag_dalcit30", -1335.84, -614.34, 40.8, true], ["bag_dalcit30", -1333.57, -616.3, 40.8, true],
	["bag_dalcit30", -1246.0, -218.0, 270.0, true], ["bag_dalcit30", -1246.0, -221.0, 270.0, true], ["bag_dalcit30", -1440.79, -368.05, 107.3, true], ["bag_dalcit30", -1429.21, -377.95, 287.3, true],
	["bag_dalcit30", -1428.32, -375.08, 287.3, true], ["bag_kuru60_b", -1386.25, -605.14, 48.1, true], ["bag_dalcit30", -1618.6, -230.88, 313.6, true], ["bag_dalcit30", -1620.67, -233.05, 313.6, true],
	["bag_dalcit30", -1624.81, -237.4, 313.6, true], ["bag_dalcit30", -1622.35, -223.86, 223.6, true], ["bag_dalcit30", -1618.0, -228.0, 223.6, true], ["bag_dalcit30", -1565.95, -455.21, 116.3, true],
	["bag_dalcit30", -1531.42, -508.19, 305.6, true], ["bag_dalcit30", -1529.67, -505.75, 305.6, true], ["bag_dalcit30", -1526.18, -500.87, 305.6, true], ["bag_dalcit30", -1524.43, -498.43, 305.6, true],
	["bag_dalcit30", -1522.68, -495.99, 305.6, true], ["bag_dalcit30", -1538.82, -502.89, 125.6, true], ["bag_dalcit30", -1537.07, -500.45, 125.6, true], ["bag_dalcit30", -1535.32, -498.01, 125.6, true],
	["bag_dalcit30", -1533.58, -495.57, 125.6, true], ["bag_dalcit30", -1531.83, -493.13, 125.6, true], ["bag_dalcit30", -1522.49, -493.06, 215.6, true], ["bag_dalcit30", -1524.93, -491.31, 215.6, true],
	["bag_dalcit30", -1621.7, -441.55, 64.0, true], ["bag_dalcit30", -1620.38, -444.25, 64.0, true], ["bag_dalcit30", -1619.07, -446.95, 64.0, true], ["bag_dalcit30", -1617.75, -449.64, 64.0, true],
	["bag_dalcit30", -1616.44, -452.34, 64.0, true], ["bag_dalcit30", -1613.52, -437.56, 244.0, true], ["bag_dalcit30", -1610.89, -442.96, 244.0, true], ["bag_dalcit30", -1608.26, -448.35, 244.0, true],
	["bag_dalcit30", -1606.94, -451.05, 244.0, true], ["bag_dalcit30", -1621.4, -438.63, 154.0, true], ["bag_dalcit30", -1586.04, -288.94, 7.3, true], ["bag_dalcit30", -1580.09, -289.7, 7.3, true],
	["bag_dalcit30", -1577.11, -290.08, 7.3, true], ["bag_dalcit30", -1573.68, -282.91, 277.3, true], ["bag_dalcit30", -1549.98, -313.02, 6.4, true], ["bag_dalcit30", -1547.0, -313.35, 6.4, true],
	["bag_dalcit30", -1541.04, -314.02, 6.4, true], ["bag_dalcit30", -1548.96, -303.98, 186.4, true], ["bag_dalcit30", -1545.98, -304.31, 186.4, true], ["bag_dalcit30", -1540.02, -304.98, 186.4, true],
	["bag_dalcit30", -1552.29, -311.2, 96.4, true], ["bag_dalcit30", -1551.62, -305.24, 96.4, true], ["bag_kuru60_b", -1645.31, -382.38, 349.4, true], ["bag_kuru60_yikik", -1653.08, -375.7, 169.4, true],
	["bag_dalcit30", -1576.04, -414.69, 215.3, true], ["bag_dalcit30", -1573.59, -416.42, 215.3, true], ["bag_dalcit30", -1568.7, -419.89, 215.3, true], ["bag_dalcit30", -1580.71, -416.95, 125.3, true],
	["bag_dalcit30", -1578.98, -414.51, 125.3, true], ["bag_dalcit30", -1626.25, -210.67, 131.0, true], ["bag_dalcit30", -1624.28, -208.41, 131.0, true], ["bag_dalcit30", -1615.69, -219.86, 311.0, true],
	["bag_dalcit30", -1611.75, -215.33, 311.0, true], ["bag_kuru60_b", -1571.47, -216.51, 112.5, true], ["bag_dalcit30", -1387.03, -508.79, 312.0, true], ["bag_dalcit30", -1385.02, -506.56, 312.0, true],
	["bag_dalcit30", -1383.02, -504.33, 312.0, true], ["bag_dalcit30", -1394.8, -509.2, 42.0, true], ["bag_dalcit30", -1385.43, -498.79, 222.0, true], ["bag_kuru60_a", -1572.03, -508.02, 50.3, true],
	["bag_dalcit30", -1499.26, -287.78, 357.0, true], ["bag_dalcit30", -1496.26, -287.62, 357.0, true], ["bag_dalcit30", -1490.27, -287.31, 357.0, true], ["bag_dalcit30", -1487.85, -285.63, 267.0, true],
	["bag_dalcit30", -1488.17, -279.64, 267.0, true], ["bag_dalcit30", -1343.42, -543.1, 34.2, true], ["bag_dalcit30", -1495.26, -267.47, 357.0, true], ["bag_dalcit30", -1492.27, -267.31, 357.0, true],
	["bag_dalcit30", -1501.73, -258.69, 177.0, true], ["bag_dalcit30", -1498.74, -258.53, 177.0, true], ["bag_dalcit30", -1492.74, -258.22, 177.0, true], ["bag_dalcit30", -1503.99, -263.37, 87.0, true],
	["bag_dalcit30", -1504.15, -260.37, 87.0, true], ["bag_dalcit30", -1414.1, -185.3, 162.3, true], ["bag_dalcit30", -1422.67, -188.03, 162.3, true], ["bag_dalcit30", -1411.33, -193.97, 342.3, true],
	["bag_dalcit30", -1419.9, -196.7, 342.3, true], ["bag_dalcit30", -1411.24, -186.01, 252.3, true], ["bag_dalcit30", -1410.33, -188.87, 252.3, true], ["bag_dalcit30", -1422.98, -550.96, 318.0, true],
	["bag_dalcit30", -1425.21, -552.97, 318.0, true], ["bag_dalcit30", -1427.44, -554.98, 318.0, true], ["bag_dalcit30", -1509.22, -335.45, 319.9, true], ["bag_dalcit30", -1504.63, -331.58, 319.9, true],
	["bag_dalcit30", -1514.42, -337.8, 49.9, true], ["bag_dalcit30", -1518.29, -333.21, 49.9, true], ["bag_dalcit30", -1503.71, -328.79, 229.9, true], ["bag_dalcit30", -1505.65, -326.49, 229.9, true],
	["bag_dalcit30", -1593.31, -383.66, 307.8, true], ["bag_dalcit30", -1589.63, -378.92, 307.8, true],
]


## Surun şehir yüzünde ölçülen yer (ışınla): x, z, yüzün dışa dönük yönü °
const ASKERI4 := [-1701.35, -128.6, 104.5]
const PEMPTON := [-1466.57, -640.16, 51.26]


static func kur(kok: Node3D, _bolum: String) -> void:
	tarh_kapat([Vector2i(-9, -3), Vector2i(-8, -3), Vector2i(-9, -2), Vector2i(-8, -2)])
	yama_degis(kok, SEMT, "Lykos", [-1660.0, -296.0, 47.0])
	parseller(kok, SEMT, PARSEL)
	dere(kok, SEMT, DERE)
	yerlestir(kok, SEMT, YER)
	# 4. Askerî Kapı'nın (gerçek −4866, 358) şehir yüzü: örülmüş kapı. Levhanın yüzü eski sur yüzünün 13 cm önündedir; sur gövdesi durur
	yuze(kok, SEMT, "kiyi_kapi_orulu", ASKERI4[0], ASKERI4[1], ASKERI4[2])
	# Pempton'un (gerçek −4199, 1823) şehir yüzü: P17 kapısının yalnız ön yüzü (gövdesi 5,7 m, buradaki sur 3 m kalın)
	var xp := Transform3D(Basis(Vector3.UP, deg_to_rad(PEMPTON[2])), Vector3(PEMPTON[0], zem(PEMPTON[0] + 2.6, PEMPTON[1] + 2.1), PEMPTON[1]))
	koy_ag(kok, SEMT, "pempton_yuz", yuz_ag("kapi_pempton", 1.72), xp, [])
	cayir(kok, SEMT, Rect2(-1650, -480, 270, 250), 0.16)


# ================================================================ ortak: zemin, sınama, rastgele

## Çizilen zemin: arazi ağının bütün kademelerinin en yükseği (IstMahalleDoku._zy; +6 cm payı düşülür)
static func zem(x: float, z: float) -> float:
	var md := IstMahalleDoku.aktif
	if md != null and is_instance_valid(md):
		return md._zy(x, z) - 0.05
	return IstGeo.h(x, z)


static func bos(x: float, z: float) -> bool:
	var sk := IstSehir.sokak
	return sk == null or sk.cell(x, z) == 0


static func h2(x: float, z: float, tuz: int) -> float:
	var h := (int(x * 100.0) * 73856093) ^ (int(z * 100.0) * 19349663) ^ (tuz * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return float(((h ^ (h >> 16)) & 0x7fffffff) % 100003) / 100003.0


## Yumuşak gürültü 0–1 (yer; m)
static func dalga(x: float, z: float, boy: float, tuz: int) -> float:
	var u := x / boy
	var v := z / boy
	var i := floorf(u)
	var j := floorf(v)
	var a := smoothstep(0.0, 1.0, u - i)
	var b := smoothstep(0.0, 1.0, v - j)
	return lerpf(lerpf(h2(i, j, tuz), h2(i + 1, j, tuz), a), lerpf(h2(i, j + 1, tuz), h2(i + 1, j + 1, tuz), a), b)


## Dört yanındaki zemine yatırılmış dönüşüm (yamaçtaki tarh ne havada kalır ne gömülür)
static func yatik(x: float, z: float, yaw: float, yari: float, dy: float, hf: Callable, olcek := Vector3.ONE) -> Transform3D:
	var ux := Vector2(cos(yaw), -sin(yaw))
	var uz := Vector2(sin(yaw), cos(yaw))
	var c := Vector2(x, z)
	var a: float = hf.call(c.x + ux.x * yari, c.y + ux.y * yari)
	var b: float = hf.call(c.x - ux.x * yari, c.y - ux.y * yari)
	var d: float = hf.call(c.x + uz.x * yari, c.y + uz.y * yari)
	var e: float = hf.call(c.x - uz.x * yari, c.y - uz.y * yari)
	var X := Vector3(ux.x * 2.0 * yari, a - b, ux.y * 2.0 * yari).normalized()
	var Z := Vector3(uz.x * 2.0 * yari, d - e, uz.y * 2.0 * yari).normalized()
	var Y := Z.cross(X).normalized()
	Z = X.cross(Y).normalized()
	return Transform3D(Basis(X * olcek.x, Y * olcek.y, Z * olcek.z), Vector3(x, maxf((a + b + d + e) * 0.25, float(hf.call(x, z))) + dy, z))


# ================================================================ ortak: kendi küçük ağımız (kit malzemesiyle)

## Köşe biçimi kitinkiyle aynı (SARTNAME §9.2): UV metre/2 · COLOR gök payı, yer payı, kir, ton · CUSTOM0 katman + 32·palet + 4096·nem + 262144·gevşeklik
class Ag:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var k := PackedFloat32Array()
	var i := PackedInt32Array()

	static func kod(katman: int, palet := 0, nem := 0.0, gevsek := 0.0) -> float:
		return float(katman + 32 * palet + 4096 * int(round(clampf(nem, 0.0, 1.0) * 63.0)) + 262144 * int(round(clampf(gevsek, 0.0, 1.0) * 63.0)))

	func p(yer: Vector3, nor: Vector3, uv: Vector2, renk: Color, kd: float) -> int:
		v.append(yer)
		n.append(nor)
		u.append(uv)
		c.append(renk)
		k.append(kd)
		return v.size() - 1

	## Dıştan bakınca saat yönü olacak biçimde çevirir
	func ucgen(a: int, b: int, d: int) -> void:
		if (v[b] - v[a]).cross(v[d] - v[a]).dot(n[a] + n[b] + n[d]) > 0.0:
			i.append_array([a, d, b])
		else:
			i.append_array([a, b, d])

	func dortgen(a: int, b: int, d: int, e: int) -> void:
		ucgen(a, b, d)
		ucgen(a, d, e)

	func ag() -> ArrayMesh:
		var m := ArrayMesh.new()
		if i.is_empty():
			return m
		var d: Array = []
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX] = v
		d[Mesh.ARRAY_NORMAL] = n
		d[Mesh.ARRAY_TEX_UV] = u
		d[Mesh.ARRAY_COLOR] = c
		d[Mesh.ARRAY_CUSTOM0] = k
		d[Mesh.ARRAY_INDEX] = i
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.surface_set_material(0, Kit.malzeme("ist3d", "kit"))
		return m

	func koy(kok: Node3D, ad: String, semt: String, o: Vector3, son := 0.0, bas := 0.0, golge := false) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.name = ad.validate_node_name()
		mi.mesh = ag()
		mi.position = o
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if son > 0.0:
			mi.visibility_range_end = son
			mi.visibility_range_end_margin = 6.0
		if bas > 0.0:
			mi.visibility_range_begin = bas
			mi.visibility_range_begin_margin = 6.0
		isaretle_(mi, semt)
		kok.add_child(mi)
		return mi

	static func isaretle_(n_: Node, semt: String) -> void:
		for a: String in ["no_walk", "no_bake", "birlik_yok"]:
			n_.set_meta(a, true)
		n_.set_meta("semt", semt)


static func isaretle(n: Node, semt: String) -> void:
	Ag.isaretle_(n, semt)


## Çok sayıda küçük örnek (ot, ekin, kamış): hücre başına bir MultiMesh, `son` metreden sonra çizilmez
static func serp(kok: Node3D, semt: String, ad: String, m: Mesh, xfs: Array, son: float, hucre := 18.0, bas := 0.0) -> void:
	var h := {}
	for x: Transform3D in xfs:
		var q := Vector2i(floori(x.origin.x / hucre), floori(x.origin.z / hucre))
		if not h.has(q):
			h[q] = []
		h[q].append(x)
	for q: Vector2i in h:
		var l: Array = h[q]
		var c := Vector3((q.x + 0.5) * hucre, (l[0] as Transform3D).origin.y, (q.y + 0.5) * hucre)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = m
		mm.instance_count = l.size()
		for i in l.size():
			var x: Transform3D = l[i]
			mm.set_instance_transform(i, Transform3D(x.basis, x.origin - c))
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(0.2 + 0.6 * h2(x.origin.x, x.origin.z, 91), 0.0, 0.0, 0.0))
		var mi := MultiMeshInstance3D.new()
		mi.name = ("%s_%d_%d" % [ad, q.x, q.y]).validate_node_name()
		mi.multimesh = mm
		mi.position = c
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = son
		mi.visibility_range_end_margin = 5.0
		if bas > 0.0:
			mi.visibility_range_begin = bas
			mi.visibility_range_begin_margin = 5.0
		isaretle(mi, semt)
		kok.add_child(mi)


# ================================================================ ortak: eski yamalar

## Avluların eski tarh ağlarını (192 m hücre başına tek ağ, parlak yeşil levha) kapatır; ağaçları çekirdek çevirir (semt_bitki.gd)
static func tarh_kapat(hucreler: Array) -> void:
	var md := IstMahalleDoku.aktif
	if md == null or not is_instance_valid(md):
		return
	var tm := IstMahalleDoku._tarh_mat()
	for n: Node in md.get_children():
		var mi := n as MeshInstance3D
		if mi != null and mi.material_override == tm and Vector2i(floori(mi.position.x / IstMahalleDoku.DUVAR_HUCRE), floori(mi.position.z / IstMahalleDoku.DUVAR_HUCRE)) in hucreler:
			Kur.cizimi_kapat(mi)


## Eski bostan, bağ ve buğday yamaları: çizim kapanır, aynı alana kit parçası gelir. Bağın 28 cm'lik setinin çarpışması yerinde
## kalır. Meyve bahçesini çekirdek P9'a çevirir (semt_bitki.gd): burada dokunulmaz.
static func yama_degis(kok: Node3D, semt: String, mahalle: String, haric: Array = []) -> void:
	var pl: Array = []
	for it: Dictionary in IstSehir.active.items:
		var id := String(it["id"])
		if not id.begins_with("doku_"):
			continue
		var t := id.get_slice("_", 1)
		if not t in ["bostan", "bag", "bugday"] or Kur.gizli.has(id):
			continue
		var c := Vector2(it["pos"].x, it["pos"].z)
		if not mahalle in String(IstGeo.mahalle(c.x, c.y)["ad"]) or (not haric.is_empty() and c.distance_to(Vector2(haric[0], haric[1])) < haric[2]):
			continue
		var dk: Dictionary = {}
		for q: Dictionary in IstSehir.sokak.doku:
			if String(q["tur"]) == t and (q["c"] as Vector2).distance_to(c) < 0.1:
				dk = q
		if dk.is_empty():
			continue
		Kur.gizle(id)
		var al: Vector2 = dk["alan"]
		var yaw := float(dk["yaw"])
		match t:
			_:
				var pz := SIRA if t == "bostan" else KARO
				pl.append(["ekin" if t == "bugday" else t, c.x, c.y, rad_to_deg(yaw), maxi(1, int(al.x / KARO)), maxi(1, int(al.y / pz))])
				if t == "bag":                                    # eski bağın 28 cm'lik kuru taş seti (çarpışması durur)
					var tz := -al.y * 0.5 + 11.0
					while tz < al.y * 0.5 - 2.0:
						var o := Transform3D(Basis(Vector3.UP, yaw), it["pos"]) * Vector3(0, 0, tz)
						set_tasi(kok, semt, o, yaw, al.x)
						tz += 12.0
	parseller(kok, semt, pl, true)


static func set_tasi(kok: Node3D, semt: String, o: Vector3, yaw: float, boy: float) -> void:
	var g := Ag.new()
	var r := RandomNumberGenerator.new()
	r.seed = int(absf(o.x) * 10.0)
	for sira in 2:
		var x := -boy * 0.5
		while x < boy * 0.5:
			var w := minf(r.randf_range(0.35, 0.75), boy * 0.5 - x + 0.02)
			tahta(g, Transform3D(Basis.IDENTITY, Vector3(x + w * 0.5, 0.13, -0.225 + sira * 0.45)), Vector3(w - 0.02, 0.34, 0.44), 3, 0, r.randf_range(0.4, 0.6), r, 0.02)
			x += w
	koy_ag(kok, semt, "bag_seti", g.ag(), Transform3D(Basis(Vector3.UP, yaw), o), [], 90.0)


# ================================================================ ortak: tarla

const SEBZE := ["bostan_tarh60_marul", "bostan_tarh60_lahana", "bostan_tarh60_sogan", "bostan_tarh60_bakla", "bostan_tarh60_kara", "bostan_tarh60_dikili"]


## Parseller: [tür, x, z, dönüş°, sütun, sıra]. tür: bostan | bag | ekin
static func parseller(kok: Node3D, semt: String, l: Array, zorla := false) -> void:
	var dizim: Array = []
	var omca: Array = []
	var ekin: Array = []
	var no := 0
	for q: Array in l:
		no += 1
		var yaw := deg_to_rad(float(q[3]))
		var X := Vector2(cos(yaw), -sin(yaw))
		var Z := Vector2(sin(yaw), cos(yaw))
		var o := Vector2(q[1], q[2])
		var adim := SIRA if q[0] == "bostan" else KARO
		var karo: Array = []
		for r in int(q[5]):
			for s in int(q[4]):
				var c := o + X * (s - (int(q[4]) - 1) * 0.5) * KARO + Z * (r - (int(q[5]) - 1) * 0.5) * adim
				if (zorla or bos(c.x, c.y) and bos(c.x + X.x * 2.6, c.y + X.y * 2.6) and bos(c.x - X.x * 2.6, c.y - X.y * 2.6) and bos(c.x + Z.x * 2.6, c.y + Z.y * 2.6) and bos(c.x - Z.x * 2.6, c.y - Z.y * 2.6)) \
						and not Kur.bolumun_alaninda(Vector3(c.x, 0, c.y)):
					karo.append([r, s, c])
		if karo.is_empty():
			continue
		match String(q[0]):
			"bostan":
				var bas := int(h2(o.x, o.y, 11) * 6.0)
				for k: Array in karo:
					var c: Vector2 = k[2]
					var urun: String = SEBZE[(bas + int(k[0]) + (3 if int(k[1]) >= int(q[4]) / 2 and int(q[4]) > 4 else 0)) % 6]
					dizim.append([{"parca": urun, "semt": semt, "k": 1, "id": "tarh", "ton": 0.25 + 0.5 * h2(c.x, c.y, 12)}, yatik(c.x, c.y, yaw + (PI if h2(c.x, c.y, 13) < 0.5 else 0.0), 2.9, 0.03, zem)])
					if int(k[0]) < int(q[5]) - 1:
						var a := c + Z * SIRA * 0.5
						dizim.append([{"parca": "bostan_ark60_duz", "semt": semt, "k": 0, "id": "ark"}, yatik(a.x, a.y, yaw, 2.9, 0.02, zem)])
			"bag":
				tarla_zemini(kok, semt, "bag_%d" % no, o, X, Z, karo, 0)
				for k: Array in karo:
					for a in 4:
						for b in 5:
							var p: Vector2 = k[2] + Z * (-2.25 + a * 1.5) + X * (-2.4 + b * 1.2)
							if h2(p.x, p.y, 21) < 0.06:
								continue
							p += Vector2(h2(p.x, p.y, 22) - 0.5, h2(p.x, p.y, 23) - 0.5) * 0.24
							omca.append([p, h2(p.x, p.y, 24)])
			"ekin":
				tarla_zemini(kok, semt, "ekin_%d" % no, o, X, Z, karo, 1)
				for k: Array in karo:
					for a in 12:                                    # 0,5 m aralı sıra, 1 m'lik şeritler
						for b in 6:
							var p: Vector2 = k[2] + Z * (-2.75 + a * 0.5) + X * (-2.5 + b)
							var ol := 0.80 + 0.22 * h2(p.x, p.y, 33) + 0.22 * dalga(p.x, p.y, 7.0, 34)
							if dalga(p.x, p.y, 3.0, 36) < 0.14:      # sıska, yatmış yer
								ol *= 0.45
							ekin.append(Transform3D(Basis(Vector3.UP, yaw + (PI if h2(p.x, p.y, 35) < 0.5 else 0.0)).scaled(Vector3(1.05, ol, 1.0)), Vector3(p.x, zem(p.x, p.y) + 0.02, p.y)))
	Kur.diz(kok, dizim)
	var kut: Array = []
	var yap: Array = []
	for e: Array in omca:
		var p: Vector2 = e[0]
		var ol := 0.82 + 0.36 * h2(p.x, p.y, 25)
		var x := Transform3D(Basis(Vector3.UP, float(e[1]) * 61.0).scaled(Vector3.ONE * ol), Vector3(p.x, zem(p.x, p.y) + 0.06, p.y))
		kut.append(x)
		for t in 2:
			var a := float(e[1]) * 61.0 + t * 2.6
			yap.append(x * Transform3D(Basis(Vector3.UP, a).scaled(Vector3(1.0, 0.95, 1.0)), Vector3(cos(a) * 0.13, 0.36 + 0.07 * t, sin(a) * 0.13)))
	serp(kok, semt, "omca", omca_agi(), kut, 75.0, 24.0)
	serp(kok, semt, "omca_yaprak", Kit.ag("ot_b_a", 1), yap, 130.0, 24.0)
	serp(kok, semt, "ekin", ekin_agi(0), ekin, 22.0, 12.0)
	serp(kok, semt, "ekin_uzak", ekin_agi(1), ekin, 110.0, 12.0, 22.0)


## Evlerin arasındaki açık yamaçta biçimsiz ekin tarlası: [x, z, yarıçap, dönüş°]. Sınırı parselin sınırıdır (yol, ev, avlu)
static func ekin_alan(kok: Node3D, semt: String, l: Array) -> void:
	var ekin: Array = []
	for q: Array in l:
		var o := Vector2(q[0], q[1])
		var yaw := deg_to_rad(float(q[3]))
		var X := Vector2(cos(yaw), -sin(yaw))
		var Z := Vector2(sin(yaw), cos(yaw))
		var n := int(float(q[2]) * 1.2) + 1
		var var_mi := {}
		for j in range(-n, n + 1):
			for i in range(-n, n + 1):
				var c := o + X * i + Z * j
				if c.distance_to(o) > float(q[2]) * (0.75 + 0.5 * dalga(c.x, c.y, 5.0, 141)) or Kur.bolumun_alaninda(Vector3(c.x, 0, c.y)):
					continue
				var iyi := true
				for k: Vector2 in [Vector2.ZERO, X, -X, Z, -Z]:
					iyi = iyi and bos(c.x + k.x, c.y + k.y)
				if iyi:
					var_mi[Vector2i(i, j)] = c
		if var_mi.size() < 12:
			continue
		var g := Ag.new()
		var y0 := zem(o.x, o.y)
		var no := {}
		for h: Vector2i in var_mi:
			var ii: PackedInt32Array = []
			for w: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var kn := h + w
				if not no.has(kn):
					var kenar := 0
					for u: Vector2i in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
						kenar += 0 if var_mi.has(kn + u) else 1
					var p := o + X * (kn.x - 0.5) + Z * (kn.y - 0.5)
					p += Vector2(h2(p.x, p.y, 142) - 0.5, h2(p.x, p.y, 143) - 0.5) * 0.5
					no[kn] = g.p(Vector3(p.x - o.x, zem(p.x, p.y) + (0.03 if kenar == 0 else -0.05) - y0, p.y - o.y), Vector3.UP, p * 0.5, Color(0.8, 0.15, 0.0, 0.36 + 0.24 * dalga(p.x, p.y, 5.0, 42)), Ag.kod(20, 42, 0.05))
				ii.append(no[kn])
			g.dortgen(ii[0], ii[1], ii[2], ii[3])
			for t in 2:
				var p: Vector2 = var_mi[h] + Z * (t * 0.5 - 0.25) + X * (h2(h.x, h.y, 144) - 0.5) * 0.3
				var ol := 0.78 + 0.22 * h2(p.x, p.y, 33) + 0.24 * dalga(p.x, p.y, 7.0, 34)
				ekin.append(Transform3D(Basis(Vector3.UP, yaw + (PI if h2(p.x, p.y, 35) < 0.5 else 0.0)).scaled(Vector3(1.05, ol, 1.0)), Vector3(p.x, zem(p.x, p.y) + 0.02, p.y)))
		g.koy(kok, "ekin_alan_%d_%d" % [int(o.x), int(o.y)], semt, Vector3(o.x, y0, o.y))
	serp(kok, semt, "ekin", ekin_agi(0), ekin, 22.0, 12.0)
	serp(kok, semt, "ekin_uzak", ekin_agi(1), ekin, 110.0, 12.0, 22.0)


## Buğday sırası, 1 m: Mayıs sonunda başağa durmuş, altı yeşil, üstü sararan sap; uzak kademe geniş ve seyrek saplı
static func ekin_agi(k: int) -> ArrayMesh:
	var ad := "ekin%d" % k
	if _parca.has(ad):
		return _parca[ad]
	var g := Ag.new()
	var r := RandomNumberGenerator.new()
	r.seed = 77 + k
	for i in (13 if k == 0 else 6):
		var L := 1.0 / (13 if k == 0 else 6)
		var dip := Vector3(-0.5 + (i + r.randf()) * L, -0.04, r.randf_range(-0.12, 0.12))
		var boy := r.randf_range(0.62, 0.90)
		var a := r.randf() * TAU
		var eg := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.03, 0.15)
		var tepe := dip + eg + Vector3.UP * boy
		var ya := r.randf_range(-0.9, 0.9)
		var yan := Vector3(cos(ya), 0, sin(ya)) * (0.010 if k == 0 else 0.055)
		var ton := r.randf_range(0.46, 0.74)
		var pal := 45 if i % 2 == 0 else 42
		var nor := yan.cross(tepe - dip).normalized()
		for s: float in [1.0, -1.0]:
			var n := (nor * s * 0.5 + Vector3.UP).normalized()
			var p0 := g.p(dip - yan, n, Vector2(0, 0), Color(0.45, 0.2, 0.0, ton), Ag.kod(22, pal))
			var p1 := g.p(dip + yan, n, Vector2(0.03, 0), Color(0.45, 0.2, 0.0, ton), Ag.kod(22, pal))
			var p2 := g.p(tepe, n, Vector2(0.015, boy * 0.5), Color(1.0, 0.15, 0.0, ton + 0.1), Ag.kod(22, pal))
			if s > 0.0:
				g.ucgen(p0, p1, p2)
			else:
				g.ucgen(p1, p0, p2)
			# başak: tepede uzunca, ucu eğik
			var u := tepe + eg.normalized() * 0.05 + Vector3.UP * (0.10 if k == 0 else 0.13)
			var by := yan.normalized() * (0.014 if k == 0 else 0.05)
			var m := tepe.lerp(u, 0.4) - Vector3.UP * 0.02
			var b0 := g.p(tepe - Vector3.UP * 0.05, n, Vector2(0, 0), Color(0.95, 0.15, 0.0, ton), Ag.kod(23, 42))
			var b1 := g.p(m + by, n, Vector2(0.02, 0.04), Color(0.95, 0.15, 0.0, ton), Ag.kod(23, 42))
			var b2 := g.p(u, n, Vector2(0, 0.08), Color(1.0, 0.15, 0.0, ton + 0.1), Ag.kod(23, 42))
			var b3 := g.p(m - by, n, Vector2(-0.02, 0.04), Color(0.95, 0.15, 0.0, ton), Ag.kod(23, 42))
			if s > 0.0:
				g.ucgen(b0, b1, b2)
				g.ucgen(b0, b2, b3)
			else:
				g.ucgen(b0, b2, b1)
				g.ucgen(b0, b3, b2)
		if k == 0 and i % 2 == 0:                                 # yan yaprak: ucu aşağı kırılır
			var ya2 := r.randf() * TAU
			var dd := Vector3(cos(ya2), 0, sin(ya2))
			var kk := dip.lerp(tepe, r.randf_range(0.35, 0.7))
			_serit(g, [kk, kk + dd * 0.12 + Vector3.UP * 0.09, kk + dd * 0.25 + Vector3.UP * 0.0], Vector3(-dd.z, 0, dd.x) * 0.008, [0.9, 1.0, 0.1], 22, pal, ton)
	_parca[ad] = g.ag()
	return _parca[ad]


## Omca: alçak budanmış, boğumlu gövde, üç kol, yanında hereke. Yaprağı ayrı örnektir (serp "omca_yaprak")
static func omca_agi() -> ArrayMesh:
	if _parca.has("omca"):
		return _parca["omca"]
	var g := Ag.new()
	var a := Vector3(0.05, 0.22, -0.03)
	var b := Vector3(-0.02, 0.43, 0.03)
	direk(g, Vector3(0, -0.12, 0), a, 0.062, 0.05, 5, 15, 18, 0.35)
	direk(g, a - Vector3(0, 0.02, 0), b, 0.052, 0.058, 5, 15, 18, 0.4)
	for i in 3:
		var t := TAU * i / 3.0 + 0.4
		direk(g, b - Vector3(0, 0.03, 0), b + Vector3(cos(t) * 0.19, 0.10 + 0.03 * i, sin(t) * 0.19), 0.03, 0.016, 4, 15, 18, 0.45)
	direk(g, Vector3(0.13, -0.1, 0.05), Vector3(0.10, 1.02, 0.03), 0.016, 0.012, 4, 15, 20, 0.6)
	_parca["omca"] = g.ag()
	return _parca["omca"]


## Sürülmüş toprak: sırt ve karık. kip 0 bağ (1,5 m'de bir sırt), 1 ekin (0,5 m'de bir mibzer izi, yeşilimsi)
static func tarla_zemini(kok: Node3D, semt: String, ad: String, o: Vector2, X: Vector2, Z: Vector2, karo: Array, kip: int) -> void:
	var g := Ag.new()
	var y0 := zem(o.x, o.y)
	var var_mi := {}
	for k: Array in karo:
		var_mi[Vector2i(k[1], k[0])] = true
	var m := 8 if kip == 0 else 12
	for k: Array in karo:
		var c: Vector2 = k[2]
		var kn := [not var_mi.has(Vector2i(int(k[1]) - 1, k[0])), not var_mi.has(Vector2i(int(k[1]) + 1, k[0])), not var_mi.has(Vector2i(k[1], int(k[0]) - 1)), not var_mi.has(Vector2i(k[1], int(k[0]) + 1))]
		var on: PackedInt32Array = []
		for a in m + 1:
			var bu: PackedInt32Array = []
			for b in 4:
				var u := -3.0 + b * 2.0
				var w := -3.0 + a * 6.0 / m
				var kenar: bool = (b == 0 and kn[0]) or (b == 3 and kn[1]) or (a == 0 and kn[2]) or (a == m and kn[3])
				var q := c + X * u + Z * w
				if kenar:                        # dış kenar düzgün çizgi değil: el sabanının dönüş yeri
					var kay := (h2(q.x, q.y, 41) - 0.35) * 0.7
					q += X * (kay * signf(u) if b == 0 or b == 3 else 0.0) + Z * (kay * signf(w) if a == 0 or a == m else 0.0)
				var sirt := (a % 2 == 1) if kip == 1 else (a % 2 == 1)
				var dy := -0.05 if kenar else ((0.11 if sirt else 0.02) if kip == 0 else (0.075 if sirt else 0.03))
				var t := dalga(q.x, q.y, 5.0, 42)
				var nem := (0.12 if sirt else 0.34) + 0.22 * t
				bu.append(g.p(Vector3(q.x - o.x, zem(q.x, q.y) + dy - y0, q.y - o.y), Vector3(0, 1, 0), Vector2((q.x) * 0.5, (q.y) * 0.5),
					Color(0.95 if sirt else 0.72, 0.15, 0.0, 0.36 + 0.24 * t), Ag.kod(18, 0, nem, 0.0) if kip == 0 else Ag.kod(20, 42, 0.05)))
			if a > 0:
				for b in 3:
					g.dortgen(on[b], on[b + 1], bu[b + 1], bu[b])
			on = bu
	g.koy(kok, ad, semt, Vector3(o.x, y0, o.y))


# ================================================================ dere

## Köşeli yolu yumuşatır (üç kez köşe kesme) ve eşit adıma böler
static func yumusat(l: Array, adim: float) -> Array:
	var k: Array = []
	for q: Array in l:
		k.append(Vector2(q[0], q[1]))
	for t in 3:
		var y: Array = [k[0]]
		for i in k.size() - 1:
			y.append((k[i] as Vector2).lerp(k[i + 1], 0.25))
			y.append((k[i] as Vector2).lerp(k[i + 1], 0.75))
		y.append(k[-1])
		k = y
	var o: Array = [[k[0].x, k[0].y]]
	var son: Vector2 = k[0]
	for i in range(1, k.size()):
		while son.distance_to(k[i]) > adim:
			son += ((k[i] as Vector2) - son).normalized() * adim
			o.append([son.x, son.y])
	return o


## Dere: sığ su, çamur kıyı, öbek öbek kamış. Arazi oyulmaz (yürünen yüzey aynı): su zeminin 3 cm üstünde ince bir örtü,
## kıyı 6–9 cm'lik çamur sırt. Yolu kestiği yerde sığ geçit: kıyı iner, kamış yok, basma taşları.
static func dere(kok: Node3D, semt: String, l: Array) -> void:
	l = yumusat(l, 2.0)
	var g := Ag.new()
	var o := Vector2(l[l.size() / 2][0], l[l.size() / 2][1])
	var y0 := zem(o.x, o.y)
	# enine kesit: [yan (m), yükseklik, nem, gök payı]
	var on: Array = []
	var kamis: Array = []
	var tas: Array = []
	var ot: Array = []
	for n in l.size():
		var p := Vector2(l[n][0], l[n][1])
		var a := Vector2(l[maxi(0, n - 1)][0], l[maxi(0, n - 1)][1])
		var b := Vector2(l[mini(l.size() - 1, n + 1)][0], l[mini(l.size() - 1, n + 1)][1])
		var d := (b - a).normalized()
		var N := Vector2(-d.y, d.x)
		var yol := IstSehir.sokak != null and IstSehir.sokak.cell(p.x, p.y) == 1
		var en := 0.75 + 0.75 * dalga(p.x, p.y, 9.0, 51)
		var uc := smoothstep(0.0, 4.0, float(mini(n, l.size() - 1 - n)))
		en *= 0.35 + 0.65 * uc
		var kiyi := 0.03 if yol else 0.085
		var satir: Array = []
		for s: float in [-1.0, 1.0]:
			var r := h2(p.x, p.y, 52 + int(s))
			satir.append([[s * (en + 1.7 + 0.5 * r), -0.06, 0.22, 0.95], [s * (en + 0.85 + 0.25 * r), kiyi, 0.42, 1.0], [s * (en + 0.3), kiyi * 0.6, 0.72, 0.9], [s * en, 0.02, 0.86, 0.85]])
		var kes: Array = [satir[0][0], satir[0][1], satir[0][2], satir[0][3], [-en * 0.72, 0.025, 0.955, 0.5], [en * 0.72, 0.025, 0.955, 0.5], satir[1][3], satir[1][2], satir[1][1], satir[1][0]]
		var bu: PackedInt32Array = []
		for k: Array in kes:
			var q := p + N * float(k[0])
			bu.append(g.p(Vector3(q.x - o.x, zem(q.x, q.y) + float(k[1]) - y0, q.y - o.y), (Vector3.UP + Vector3(N.x, 0, N.y) * (0.12 * signf(k[0]) if float(k[2]) < 0.8 else 0.0)).normalized(),
				q * 0.5, Color(k[3], 0.12, 0.0, 0.34 + 0.2 * h2(q.x, q.y, 53)), Ag.kod(19, 0, k[2], 0.0)))
		if n > 0:
			for k in 9:
				g.dortgen(on[k], on[k + 1], bu[k + 1], bu[k])
		on = bu
		if n == 0 or n == l.size() - 1:
			continue
		for s: float in [-1.0, 1.0]:
			for t in 3:
				var q := p + d * (t - 1) * 0.8 + N * s * (en + 0.15 + 0.85 * h2(p.x, p.y, 60 + t + int(s) * 7))
				var yog := dalga(q.x, q.y, 8.0, 54 + int(s))
				var x := Transform3D(Basis(Vector3.UP, h2(q.x, q.y, 55) * TAU).scaled(Vector3.ONE * (0.75 + 0.5 * h2(q.x, q.y, 56))), Vector3(q.x, zem(q.x, q.y) + 0.02, q.y))
				if yol:
					continue
				if yog > 0.50:
					kamis.append(x)
				elif yog > 0.34:
					ot.append(x)
			if yol or h2(p.x, p.y, 57 + int(s)) < 0.22:
				var q := p + N * s * (en * 0.5 if yol else en + 0.2)
				tas.append([{"parca": "esya_tas_a", "semt": semt, "k": 0, "id": "dere_tas", "olcek": 1.0 + 1.3 * h2(q.x, q.y, 58)}, Transform3D(Basis(Vector3.UP, h2(q.x, q.y, 59) * TAU).scaled(Vector3.ONE * (1.0 + 1.3 * h2(q.x, q.y, 58))), Vector3(q.x, zem(q.x, q.y) - 0.02, q.y))])
	g.koy(kok, "dere", semt, Vector3(o.x, y0, o.y))
	Kur.diz(kok, tas)
	serp(kok, semt, "kamis", kamis_agi(0), kamis, 24.0, 16.0)
	serp(kok, semt, "kamis_u", kamis_agi(1), kamis, 170.0, 32.0, 24.0)
	serp(kok, semt, "dere_ot", Kit.ag("ot_b_a", 1), ot, 60.0, 16.0)


static var _kamis := {}

## Kamış öbeği: geçen yılın kuru sazı, dibinde yeni yeşil sürgün. k 0: ~14 sap; k 1: 6 sap, yapraksız
static func kamis_agi(k: int) -> ArrayMesh:
	if _kamis.has(k):
		return _kamis[k]
	var g := Ag.new()
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	for n in (14 if k == 0 else 6):
		var yesil := n % 5 < 3
		var boy := r.randf_range(1.0, 1.9) if yesil else r.randf_range(1.7, 2.7)
		var a := r.randf() * TAU
		var dip := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.03, 0.42)
		var eg := Vector3(cos(a + r.randf_range(-0.8, 0.8)), 0, sin(a)) * r.randf_range(0.05, 0.32) * boy * 0.5
		var pal := (45 if n % 5 < 2 else 42) if yesil else 0
		var kt := 22 if yesil else 23
		var ton := r.randf_range(0.42, 0.72)
		var kal := 0.011 if k == 0 else 0.03
		var yon := Vector3(cos(r.randf() * TAU), 0, sin(r.randf() * TAU)).normalized()
		var orta := dip + eg * 0.35 + Vector3.UP * boy * 0.55
		var tepe := dip + eg + Vector3.UP * boy
		_serit(g, [dip, orta, tepe], yon * kal, [1.0, 0.85, 0.35], kt, pal, ton)
		if k > 0:
			continue
		for y in 4:                                  # yapraklar: sapın iki yanında, ucu aşağı kırılır
			var u := 0.3 + y * 0.17
			var kk := dip.lerp(orta, u / 0.55) if u < 0.55 else orta.lerp(tepe, (u - 0.55) / 0.45)
			var ya := a + y * 2.4
			var dd := Vector3(cos(ya), 0, sin(ya))
			var L := r.randf_range(0.28, 0.5)
			_serit(g, [kk, kk + dd * L * 0.55 + Vector3.UP * L * 0.35, kk + dd * L + Vector3.UP * L * 0.05], Vector3(-dd.z, 0, dd.x) * 0.014, [0.8, 1.0, 0.1], kt, pal, ton + 0.05)
		if not yesil:                                # püskül
			for q in 3:
				var qa := r.randf() * TAU
				var qd := (eg.normalized() + Vector3(cos(qa), 0, sin(qa)) * 0.7) * 0.06
				_serit(g, [tepe - Vector3.UP * 0.04, tepe + Vector3.UP * r.randf_range(0.08, 0.13) + qd, tepe + Vector3.UP * r.randf_range(0.16, 0.26) + qd * 2.6], yon.rotated(Vector3.UP, qa) * 0.016, [0.4, 1.0, 0.1], 23, 43 if q == 0 else 40, 0.5)
	_kamis[k] = g.ag()
	return _kamis[k]


## Üç noktalı ince şerit, iki yüzlü
static func _serit(g: Ag, p: Array, yan: Vector3, en: Array, katman: int, palet: int, ton: float) -> void:
	var nor := yan.cross((p[2] as Vector3) - (p[0] as Vector3)).normalized()
	for s: float in [1.0, -1.0]:
		var ii: PackedInt32Array = []
		for n in 3:
			for w: float in [-1.0, 1.0]:
				ii.append(g.p(p[n] + yan * w * float(en[n]), (nor * s + Vector3.UP * 0.6).normalized(), Vector2(w * 0.02, float(n) * 0.4), Color(0.55 + 0.2 * n, 0.25, 0.0, ton), Ag.kod(katman, palet)))
		for n in 2:
			var a := ii[n * 2]
			var b := ii[n * 2 + 1]
			var c := ii[n * 2 + 3]
			var d := ii[n * 2 + 2]
			if s > 0.0:
				g.i.append_array([a, b, c, a, c, d])
			else:
				g.i.append_array([a, c, b, a, d, c])


# ================================================================ ortak: elle seçilen yerler ve çayır

## [parça, x, z, dönüş°, katı mı, ölçek (isteğe bağlı), dy (isteğe bağlı)]: katı olan yalnız --semt-arsa ile dizilir
static func yerlestir(kok: Node3D, semt: String, l: Array, hf := Callable()) -> void:
	var h: Callable = hf if hf.is_valid() else Callable(load("res://scripts/world/ist/semt/ozel_lykos.gd"), "zem")
	var dizim: Array = []
	for n in l.size():
		var r: Array = l[n]
		var kati := bool(r[4])
		if (kati and not Bayrak.arsa_acik()) or Kur.bolumun_alaninda(Vector3(r[1], 0, r[2])):
			continue
		var ol := float(r[5]) if r.size() > 5 else 1.0
		var k := {"parca": r[0], "semt": semt, "k": 1 if String(r[0]).begins_with("bag_dalcit") else 0, "id": "%s_%s_%d" % [semt, r[0], n], "carp": "ekle" if kati else "yok", "olcek": ol, "ton": 0.3 + 0.4 * h2(r[1], r[2], 71)}
		var b := Basis(Vector3.UP, deg_to_rad(float(r[3])))
		var y := Kur.zemin(k, b, Vector2(r[1], r[2]), h) + (float(r[6]) if r.size() > 6 else 0.0)
		dizim.append([k, Transform3D(b.scaled(Vector3.ONE * ol), Vector3(r[1], y, r[2]))])
	Kur.diz(kok, dizim)


## Sur yüzüne yaslanan ince parça (yalnız görünüş: 13 cm'den az çıkar, eski çarpışma yüzü aynı kalır)
static func yuze(kok: Node3D, semt: String, parca: String, x: float, z: float, yaw: float, dy := 0.0) -> void:
	Kur.diz(kok, [[{"parca": parca, "semt": semt, "k": 0, "id": parca, "ton": 0.45}, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(x, zem(x + sin(deg_to_rad(yaw)) * 0.6, z + cos(deg_to_rad(yaw)) * 0.6) + dy, z))]])


## Hazır kapının yalnız ön yüzü: z'si `alt`tan büyük üçgenler (yakın kademe)
static func yuz_ag(ad: String, alt: float) -> ArrayMesh:
	var m := Kit.ag(ad, 0)
	var y := ArrayMesh.new()
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var kal := PackedInt32Array()
		for t in range(0, ix.size() - 2, 3):
			if v[ix[t]].z > alt and v[ix[t + 1]].z > alt and v[ix[t + 2]].z > alt:
				kal.append_array([ix[t], ix[t + 1], ix[t + 2]])
		if kal.is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = kal
		y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, int(m.surface_get_format(i)) & (0xFFF << 13))
		y.surface_set_material(y.get_surface_count() - 1, m.surface_get_material(i))
	return y


## Çayır otu: boş hücrelerde öbek öbek (yalnız yakında çizilir)
static func cayir(kok: Node3D, semt: String, alan: Rect2, yogunluk: float, son := 42.0) -> void:
	var l := {"ot_a_a": [], "ot_b_a": [], "ot_d_a": [], "ot_c_a": []}
	var adim := 1.0 / sqrt(yogunluk)
	for j in int(alan.size.y / adim):
		for i in int(alan.size.x / adim):
			var x := alan.position.x + (i + h2(i, j, 81)) * adim
			var z := alan.position.y + (j + h2(i, j, 82)) * adim
			if not bos(x, z) or dalga(x, z, 6.0, 83) < 0.38:
				continue
			var t := h2(x, z, 84)
			var ol := 0.55 + 0.6 * h2(x, z, 85)
			l["ot_a_a" if t < 0.35 else ("ot_b_a" if t < 0.6 else ("ot_d_a" if t < 0.75 else "ot_c_a"))].append(Transform3D(Basis(Vector3.UP, t * 97.0).scaled(Vector3.ONE * ol), Vector3(x, zem(x, z), z)))
	for a: String in l:
		serp(kok, semt, "cayir_" + a, Kit.ag(a, 1), l[a], son, 24.0)


# ================================================================ ortak: küçük yapı parçaları (kit malzemesi, az üçgen)

## Eğri yüzlü tahta / kiriş: altı yüz, damar uzun kenar boyunca; köşeleri hafif oynak (cetvel kutusu değil)
static func tahta(g: Ag, xf: Transform3D, b: Vector3, katman: int, palet: int, ton: float, r: RandomNumberGenerator, oynak := 0.012) -> void:
	var h := b * 0.5
	var k: Array = []
	for i in 8:
		k.append(xf * (Vector3((1.0 if i & 1 else -1.0) * h.x, (1.0 if i & 2 else -1.0) * h.y, (1.0 if i & 4 else -1.0) * h.z) + Vector3(r.randf_range(-oynak, oynak), r.randf_range(-oynak, oynak), r.randf_range(-oynak, oynak))))
	var ub := maxf(b.x, maxf(b.y, b.z))
	var kay := Vector2(r.randf() * 2.0, r.randf() * 2.0)
	for y: Array in [[1, 3, 7, 5, Vector3.RIGHT, b.y, b.z], [0, 4, 6, 2, Vector3.LEFT, b.z, b.y], [2, 6, 7, 3, Vector3.UP, b.z, b.x], [0, 1, 5, 4, Vector3.DOWN, b.x, b.z], [4, 5, 7, 6, Vector3.BACK, b.x, b.y], [0, 2, 3, 1, Vector3.FORWARD, b.y, b.x]]:
		var a := float(y[5])
		var c := float(y[6])
		if a * c < 0.0004:
			continue
		var n := (xf.basis * (y[4] as Vector3)).normalized()
		var uv := [Vector2(0, 0), Vector2(a, 0), Vector2(a, c), Vector2(0, c)]
		var ii: PackedInt32Array = []
		for j in 4:
			var q: Vector2 = uv[j]
			if (a >= c) != (katman in [14, 15]) and a >= c:
				q = Vector2(q.y, q.x)
			ii.append(g.p(k[y[j]], n, q * 0.5 + kay, Color(clampf(0.62 + 0.38 * n.y, 0.35, 1.0), clampf(0.35 - 0.3 * n.y, 0.05, 0.6), 0.12, clampf(ton, 0.05, 0.95)), Ag.kod(katman, palet)))
		g.dortgen(ii[0], ii[1], ii[2], ii[3])


## İki nokta arasında direk (n yüzlü), uçları kapalı
static func direk(g: Ag, a: Vector3, b: Vector3, r0: float, r1: float, n := 6, katman := 15, palet := 0, ton := 0.5, nem := 0.0) -> void:
	var d := (b - a)
	var L := d.length()
	d /= L
	var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
	var z := d.cross(x)
	var on: PackedInt32Array = []
	for e in 2:
		for i in n + 1:
			var t := TAU * i / n
			var y := x * cos(t) + z * sin(t)
			on.append(g.p((a if e == 0 else b) + y * (r0 if e == 0 else r1), y, Vector2(float(i) / n * TAU * r0 * 0.5, float(e) * L * 0.5), Color(0.72, 0.3, 0.1, ton), Ag.kod(katman, palet, nem if e == 0 else 0.0)))
	for i in n:
		g.dortgen(on[i], on[i + 1], on[n + 1 + i + 1], on[n + 1 + i])
	for e in 2:
		var m := b if e == 1 else a
		var nn := d if e == 1 else -d
		var o := g.p(m, nn, Vector2.ZERO, Color(0.8, 0.3, 0.1, ton), Ag.kod(katman, palet))
		var son := -1
		for i in n + 1:
			var t := TAU * i / n
			var q := g.p(m + (x * cos(t) + z * sin(t)) * (r0 if e == 0 else r1), nn, Vector2(cos(t), sin(t)) * r0 * 0.5, Color(0.8, 0.3, 0.1, ton), Ag.kod(katman, palet))
			if son >= 0:
				g.ucgen(o, son, q)
			son = q


## Kumaş yüzey: nokta(u, v) işlevinden nu × nv dörtgen, iki yüzlü, her dörtgeni ayrı tonda (yama)
static func bez(g: Ag, nokta: Callable, nu: int, nv: int, paletler: Array, r: RandomNumberGenerator, uv_boy := Vector2(1.5, 1.5)) -> void:
	for i in nu:
		for j in nv:
			var p: Array = []
			for q: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				p.append(nokta.call(q.x / nu, q.y / nv))
			var n := ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[3] as Vector3) - (p[0] as Vector3)).normalized()
			var pal: int = paletler[0] if r.randf() < 0.8 else paletler[r.randi() % paletler.size()]
			var ton := 0.42 + 0.2 * r.randf()
			for s: float in [1.0, -1.0]:
				var ii: PackedInt32Array = []
				var uv := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
				for k in 4:
					var ust := clampf(0.5 + 0.5 * n.y * s, 0.0, 1.0)
					ii.append(g.p((p[k] as Vector3) + n * s * 0.006, n * s, Vector2((uv[k] as Vector2).x / nu * uv_boy.x, (uv[k] as Vector2).y / nv * uv_boy.y), Color(0.35 + 0.65 * ust, 0.45 - 0.35 * ust, 0.15, ton), Ag.kod(22, pal)))
				g.dortgen(ii[0], ii[1], ii[2], ii[3])


## Düzensiz yaygı (hasır, saman, çiğnenmiş toprak): dış kenarı girintili yassı öbek
static func yaygi(g: Ag, m: Vector3, rx: float, rz: float, katman: int, palet: int, r: RandomNumberGenerator, kalin := 0.05, nem := 0.0, ton := 0.5) -> void:
	var o := g.p(m + Vector3(0, kalin, 0), Vector3.UP, Vector2(m.x, m.z) * 0.5, Color(0.9, 0.2, 0.05, ton), Ag.kod(katman, palet, nem))
	var n := 13
	var ic: PackedInt32Array = []
	var dis: PackedInt32Array = []
	for i in n:
		var a := TAU * i / n
		var k := r.randf_range(0.82, 1.12)
		for e in 2:
			var f := k * (0.72 if e == 0 else 1.0)
			var q := m + Vector3(cos(a) * rx * f, kalin * (0.85 if e == 0 else 0.0) - (0.015 if e == 1 else 0.0), sin(a) * rz * f)
			(ic if e == 0 else dis).append(g.p(q, Vector3(cos(a) * 0.3 * e, 1, sin(a) * 0.3 * e).normalized(), Vector2(q.x, q.z) * 0.5, Color(0.9 - 0.2 * e, 0.2, 0.05, ton - 0.06 * e), Ag.kod(katman, palet, nem)))
	for i in n:
		var j := (i + 1) % n
		g.ucgen(o, ic[i], ic[j])
		g.dortgen(ic[i], ic[j], dis[j], dis[i])


static var _parca := {}

## Bez barınak (3,1 × 2,0 × 3,4 m): iki çatal direk, sırt direği, yamalı sarkık örtü, içinde saman döşek. tur 0, 1, 2: renk ve sarkma
static func barinak_agi(tur_: int) -> ArrayMesh:
	var ad := "barinak%d" % tur_
	if _parca.has(ad):
		return _parca[ad]
	var g := Ag.new()
	var r := RandomNumberGenerator.new()
	r.seed = 77 + tur_
	var pal: Array = [[41, 42, 43, 36], [42, 41, 38, 43], [39, 41, 42, 40]][tur_ % 3]
	var Y := 1.86
	for z: float in [-1.45, 1.45]:
		direk(g, Vector3(-0.03, -0.1, z), Vector3(0.02, Y + 0.14, z), 0.05, 0.036, 6, 15)
	direk(g, Vector3(0, Y - 0.02, -1.75), Vector3(0.02, Y + 0.02, 1.85), 0.036, 0.03, 6, 15)
	for s: float in [-1.0, 1.0]:
		var f := func(u: float, v: float) -> Vector3:
			var dis := 1.42 + 0.10 * sin(v * 9.0 + tur_)
			var y := lerpf(Y + 0.03, 0.10 + 0.07 * absf(sin(v * 11.0 + s)), u)
			var sark := sin(PI * u) * (0.08 + 0.10 * sin(PI * v)) + 0.03 * sin(u * 5.0 + v * 7.0)
			return Vector3(s * (dis * u - sark * 0.5), y - sark, lerpf(-1.62, 1.62, v) + 0.05 * sin(u * 6.0 + s) * (1.0 if v < 0.5 else -1.0))
		bez(g, f, 5, 5, pal, r, Vector2(1.1, 1.7))
		for z: float in [-1.55, 0.0, 1.55]:                      # gergi ipi ve kazık
			var u := Vector3(s * 1.42, 0.14, z)
			var k := Vector3(s * 1.95, 0.02, z * 1.12)
			direk(g, u, k, 0.008, 0.008, 3, 23)
			direk(g, k + Vector3(0, -0.12, 0), k + Vector3(s * 0.05, 0.12, 0), 0.02, 0.026, 4, 15)
	var arka := func(u: float, v: float) -> Vector3:             # arka perde
		var y := lerpf(0.08, Y, v)
		return Vector3(lerpf(-1.36, 1.36, u) * (1.0 - v) , y, -1.50 - 0.10 * sin(PI * v) * sin(u * 8.0) - 0.05 * v)
	bez(g, arka, 4, 4, pal, r, Vector2(1.3, 0.9))
	yaygi(g, Vector3(-0.35, 0.0, -0.2), 0.62, 1.25, 23, 0, r, 0.09, 0.0, 0.6)
	yaygi(g, Vector3(0.55, 0.0, -0.5), 0.5, 0.95, 23, 0, r, 0.07, 0.0, 0.52)
	_parca[ad] = g.ag()
	return _parca[ad]


## Yaslanmış baraka (5,2 × 2,8 × 2,7 m): arkası (z = 0) duvara gelir; üç ön direk, tahta eğik çatı, iki yan tahta perde, önü açık
static func baraka_agi(tur_: int) -> ArrayMesh:
	var ad := "baraka%d" % tur_
	if _parca.has(ad):
		return _parca[ad]
	var g := Ag.new()
	var r := RandomNumberGenerator.new()
	r.seed = 31 + tur_
	var L := 5.2
	var D := 2.6
	var ya := 2.75
	var yo := 2.02
	var eg := atan2(ya - yo, D)
	var pal := [18, 19, 20, 18, 0]
	for i in 3:
		var x := -L * 0.5 + 0.14 + i * (L - 0.28) * 0.5
		direk(g, Vector3(x, -0.15, D - 0.08), Vector3(x + r.randf_range(-0.04, 0.04), yo + 0.02, D - 0.10), 0.075, 0.062, 7, 15, 0, 0.5, 0.4)
		direk(g, Vector3(x, -0.15, 0.10), Vector3(x, ya - 0.06, 0.08), 0.07, 0.06, 6, 15)
		direk(g, Vector3(x, ya - 0.10, 0.0), Vector3(x, yo - 0.02, D + 0.22), 0.05, 0.045, 6, 15)
		if i != 1:
			direk(g, Vector3(x, 1.25, D - 0.09), Vector3(x + (0.55 if i == 0 else -0.55), yo - 0.05, D - 0.09), 0.035, 0.035, 5, 15)
	direk(g, Vector3(-L * 0.5 - 0.12, yo + 0.02, D - 0.10), Vector3(L * 0.5 + 0.12, yo + 0.05, D - 0.09), 0.055, 0.05, 6, 15)
	var x := -L * 0.5 - 0.18
	while x < L * 0.5 + 0.1:                                       # çatı tahtaları: boyu ve ucu düzensiz, bindirmeli
		var en := r.randf_range(0.24, 0.36)
		var uz := D / cos(eg) + r.randf_range(0.22, 0.46)
		var t := Transform3D(Basis(Vector3.RIGHT, eg), Vector3(x + en * 0.5, (ya + yo) * 0.5 + 0.07 + r.randf_range(0.0, 0.025), D * 0.5 + 0.14)).rotated_local(Vector3.UP, r.randf_range(-0.012, 0.012))
		tahta(g, t, Vector3(en - 0.012, 0.032, uz), 14, pal[r.randi() % 5], r.randf_range(0.3, 0.62), r)
		x += en
	for i in 4:                                                    # çatıya ağırlık taşı ve çıta
		tahta(g, Transform3D(Basis(Vector3.RIGHT, eg), Vector3(-1.9 + i * 1.25 + r.randf_range(-0.2, 0.2), lerpf(ya, yo, 0.55) + 0.17, D * 0.6)), Vector3(0.24, 0.12, 0.2), 0, 0, 0.5, r, 0.04)
	for s: float in [-1.0, 1.0]:                                   # yan perde: dikey tahtalar, aralarında yarık
		var z := 0.1
		while z < D - 0.35:
			var en := r.randf_range(0.18, 0.27)
			var boy := lerpf(ya, yo, z / D) - r.randf_range(0.06, 0.22)
			if r.randf() < 0.9:
				tahta(g, Transform3D(Basis(Vector3.RIGHT, r.randf_range(-0.012, 0.012)), Vector3(s * (L * 0.5 - 0.06), boy * 0.5 - 0.03, z + en * 0.5)), Vector3(0.026, boy, en - 0.018), 14, pal[r.randi() % 5], r.randf_range(0.28, 0.58), r)
			z += en
		direk(g, Vector3(s * (L * 0.5 - 0.10), 1.35, 0.05), Vector3(s * (L * 0.5 - 0.10), 1.3, D - 0.1), 0.035, 0.035, 5, 15)
	yaygi(g, Vector3(-1.35, 0, 1.15), 1.0, 0.85, 23, 0, r, 0.10, 0.0, 0.58)
	for i in 3:                                                    # alçak peyke
		tahta(g, Transform3D(Basis.IDENTITY, Vector3(1.35, 0.44, 0.36 + i * 0.21)), Vector3(1.9, 0.04, 0.19), 14, 19, 0.45 + 0.05 * i, r)
	for e: float in [0.5, 2.2]:
		direk(g, Vector3(e, -0.05, 0.42), Vector3(e, 0.43, 0.42), 0.05, 0.05, 5, 15)
		direk(g, Vector3(e, -0.05, 0.76), Vector3(e, 0.43, 0.76), 0.05, 0.05, 5, 15)
	_parca[ad] = g.ag()
	return _parca[ad]


## Zırh onaranın köşesi: kütük üstünde örs, çekiç, haç biçimi sırıkta zincir gömlek, yere dayalı kalkanlar
static func zirhci_agi() -> ArrayMesh:
	if _parca.has("zirhci"):
		return _parca["zirhci"]
	var g := Ag.new()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	direk(g, Vector3(0, -0.05, 0), Vector3(0, 0.52, 0), 0.25, 0.22, 9, 15, 0, 0.45, 0.3)
	tahta(g, Transform3D(Basis.IDENTITY, Vector3(0, 0.56, 0)), Vector3(0.26, 0.08, 0.16), 21, 0, 0.4, r, 0.006)
	tahta(g, Transform3D(Basis.IDENTITY, Vector3(0, 0.63, 0)), Vector3(0.16, 0.08, 0.09), 21, 0, 0.4, r, 0.006)
	tahta(g, Transform3D(Basis.IDENTITY, Vector3(0.02, 0.71, 0)), Vector3(0.36, 0.09, 0.12), 21, 0, 0.62, r, 0.004)
	direk(g, Vector3(-0.15, 0.715, 0), Vector3(-0.38, 0.73, 0), 0.045, 0.008, 7, 21, 0, 0.62)
	direk(g, Vector3(0.05, 0.78, -0.02), Vector3(0.16, 0.79, 0.27), 0.014, 0.014, 5, 15)
	tahta(g, Transform3D(Basis(Vector3.UP, -0.36), Vector3(0.05, 0.785, -0.02)), Vector3(0.12, 0.045, 0.045), 21, 0, 0.5, r, 0.003)
	var a := Vector3(1.05, 0, -0.35)                               # gömlek askısı
	direk(g, a + Vector3(0, -0.1, 0), a + Vector3(0, 1.72, 0), 0.035, 0.03, 6, 15)
	direk(g, a + Vector3(-0.52, 1.44, 0), a + Vector3(0.52, 1.47, 0), 0.026, 0.026, 6, 15)
	var hal := [[0.62, 0.32, 0.19], [0.80, 0.29, 0.17], [1.05, 0.25, 0.15], [1.28, 0.28, 0.15], [1.42, 0.27, 0.12], [1.51, 0.11, 0.09]]
	var on: PackedInt32Array = []
	for h: Array in hal:
		var bu: PackedInt32Array = []
		for i in 11:
			var t := TAU * i / 10.0
			var kir := 1.0 + 0.07 * sin(t * 3.0 + float(h[0]) * 5.0) * (1.6 - float(h[0]))
			bu.append(g.p(a + Vector3(cos(t) * float(h[1]) * kir, float(h[0]), sin(t) * float(h[2]) * kir), Vector3(cos(t), 0.15, sin(t)).normalized(), Vector2(float(i) * 0.09, float(h[0]) * 0.5), Color(0.7, 0.3, 0.1, 0.5 + 0.06 * sin(t * 3.0)), Ag.kod(21, 0, 0.1)))
		if not on.is_empty():
			for i in 10:
				g.dortgen(on[i], on[i + 1], bu[i + 1], bu[i])
		on = bu
	for s: float in [-1.0, 1.0]:
		direk(g, a + Vector3(s * 0.20, 1.43, 0), a + Vector3(s * 0.50, 1.24, 0.02), 0.105, 0.085, 8, 21, 0, 0.5)
	for i in 3:                                                    # kalkanlar: yuvarlak, hafif bombeli, birbirine dayalı
		var m := Vector3(-0.95 - i * 0.16, 0.36, -0.30 + i * 0.12)
		var bs := Basis(Vector3.UP, 0.5 + 0.25 * i) * Basis(Vector3.RIGHT, -0.32)
		var dis: PackedInt32Array = []
		var pl: int = [44, 46, 18][i]
		var o := g.p(m + bs * Vector3(0, 0, 0.10), bs.z, Vector2.ZERO, Color(0.8, 0.25, 0.1, 0.45), Ag.kod(14, pl))
		var arka := g.p(m + bs * Vector3(0, 0, 0.05), -bs.z, Vector2.ZERO, Color(0.4, 0.4, 0.1, 0.4), Ag.kod(14, 18))
		var dis2: PackedInt32Array = []
		for j in 15:
			var t := TAU * j / 14.0
			var q := Vector3(cos(t) * 0.36, sin(t) * 0.36, 0)
			dis.append(g.p(m + bs * q, (bs.z + bs * q).normalized(), Vector2(q.x, q.y) * 0.5, Color(0.7, 0.3, 0.15, 0.4), Ag.kod(14, pl)))
			dis2.append(g.p(m + bs * q, -bs.z, Vector2(q.x, q.y) * 0.5, Color(0.4, 0.4, 0.1, 0.4), Ag.kod(14, 18)))
		for j in 14:
			g.ucgen(o, dis[j], dis[j + 1])
			g.ucgen(arka, dis2[j], dis2[j + 1])
		direk(g, m + bs * Vector3(0, 0, 0.08), m + bs * Vector3(0, 0, 0.15), 0.07, 0.03, 8, 21, 0, 0.6)
	_parca["zirhci"] = g.ag()
	return _parca["zirhci"]


## Gülle çukuru: kabarmış kenar, ezik koyu orta, saçılmış toprak (zemin oyulmaz; en çok 12 cm)
static func gulle_izi_agi(tur_: int) -> ArrayMesh:
	var ad := "iz%d" % tur_
	if _parca.has(ad):
		return _parca[ad]
	var g := Ag.new()
	var r := RandomNumberGenerator.new()
	r.seed = 400 + tur_
	var n := 14
	var hal: Array = []
	for h: Array in [[0.0, 0.035, 0.75], [0.42, 0.03, 0.7], [0.78, 0.115, 0.35], [1.1, 0.07, 0.25], [1.75, -0.05, 0.2]]:
		var bu: PackedInt32Array = []
		for i in n + 1:
			var a := TAU * (i % n) / n
			var k := float(h[0]) * (1.0 + 0.16 * sin(a * 3.0 + tur_ * 2.0) + 0.09 * sin(a * 5.0 + tur_))
			var y := float(h[1]) * (1.0 + (0.5 * sin(a * 4.0 + tur_) if float(h[0]) > 0.5 else 0.0))
			var eg := 0.0 if float(h[0]) < 0.1 else (-0.35 if float(h[0]) < 0.8 else 0.25)
			var q := Vector3(cos(a) * k * 1.25, y, sin(a) * k)
			bu.append(g.p(q, Vector3(cos(a) * eg, 1, sin(a) * eg).normalized(), Vector2(q.x, q.z) * 0.5 + Vector2(tur_ * 0.37, 0), Color(0.75 if float(h[0]) < 0.8 else 0.95, 0.15, 0.0, 0.3 if float(h[0]) < 0.8 else 0.5), Ag.kod(18, 0, h[2])))
		hal.append(bu)
	for h in hal.size() - 1:
		for i in n:
			if h == 0:
				g.ucgen(hal[0][i], hal[1][i], hal[1][i + 1])
			else:
				g.dortgen(hal[h][i], hal[h][i + 1], hal[h + 1][i + 1], hal[h + 1][i])
	for i in 9:                                                    # saçılan topak ve taş
		var a := r.randf() * TAU
		var u := r.randf_range(0.8, 2.3)
		var b := r.randf_range(0.07, 0.17)
		tahta(g, Transform3D(Basis.from_euler(Vector3(r.randf() * 0.5, r.randf() * TAU, r.randf() * 0.5)), Vector3(cos(a) * u * 1.2, b * 0.22, sin(a) * u)), Vector3(b, b * 0.6, b * 0.8), 3 if i % 3 == 0 else 18, 0, r.randf_range(0.3, 0.6), r, b * 0.18)
	_parca[ad] = g.ag()
	return _parca[ad]


## Bizim ağımızı bir yere koyar: [ağ, dönüşüm]; boy verilirse ve arsa açıksa gövdesi de konur
static func koy_ag(kok: Node3D, semt: String, ad: String, m: Mesh, xf: Transform3D, kutular: Array = [], son := 220.0) -> void:
	if not kutular.is_empty() and not Bayrak.arsa_acik():
		return                                                   # katı parça arsa bayrağı olmadan hiç dizilmez
	var mi := MeshInstance3D.new()
	mi.name = ad.validate_node_name()
	mi.mesh = m
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.visibility_range_end = son
	mi.visibility_range_end_margin = 8.0
	isaretle(mi, semt)
	kok.add_child(mi)
	if kutular.is_empty():
		return
	var b := StaticBody3D.new()
	b.name = ("Carp_" + ad).validate_node_name()
	b.transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	b.set_meta("semt_carp", ad)
	for q: Array in kutular:                                       # [x, y, z, en, boy, derinlik]
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(q[3], q[4], q[5])
		cs.shape = bs
		cs.position = Vector3(q[0], q[1], q[2])
		b.add_child(cs)
	kok.add_child(b)


const BARINAK_KUTU := [[0.0, 0.95, 0.0, 2.3, 1.9, 3.2]]
const BARAKA_KUTU := [[0.0, 1.35, 1.3, 5.3, 2.7, 2.7]]
const ZIRHCI_KUTU := [[0.0, 0.4, 0.0, 0.55, 0.8, 0.5], [1.05, 0.9, -0.35, 0.8, 1.8, 0.35], [-1.1, 0.35, -0.2, 0.8, 0.7, 0.5]]


## Zemine oturan bizim ağ: x, z, dönüş°
static func koy_yer(kok: Node3D, semt: String, ad: String, m: Mesh, x: float, z: float, yaw: float, kutular: Array = [], yatir := 0.0, ol := 1.0) -> void:
	if Kur.bolumun_alaninda(Vector3(x, 0, z)):
		return
	var y := deg_to_rad(yaw)
	var xf := yatik(x, z, y, yatir, 0.0, zem, Vector3.ONE * ol) if yatir > 0.0 else Transform3D(Basis(Vector3.UP, y).scaled(Vector3.ONE * ol), Vector3(x, zem(x, z), z))
	koy_ag(kok, semt, ad, m, xf, kutular)


## Sokağın toprak malzemesiyle yere serilen ağ (IstMahalleDoku._zm[1]; açık semtte P10). Köşe rengi tür rengidir.
static func toprak_agi(kok: Node3D, ad: String, semt: String, yer_: Vector3, v: PackedVector3Array, renk: PackedColorArray, ix: PackedInt32Array) -> void:
	var md := IstMahalleDoku.aktif
	if ix.is_empty() or md == null or not is_instance_valid(md) or md._zm.size() < 2:
		return
	var nn := PackedVector3Array()
	nn.resize(v.size())
	nn.fill(Vector3.UP)
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = nn
	ar[Mesh.ARRAY_COLOR] = renk
	ar[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	am.surface_set_material(0, md._zm[1])
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = am
	mi.position = yer_
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	isaretle(mi, semt)
	kok.add_child(mi)


## Araba izi: iki tekerlek yolu, ortasında ot sırtı; malzeme sokağın kendi toprağıdır (koyu şerit gibi okunmasın).
## l: [[x, z], …] (köşeler yumuşatılır). Yürünen sokağın üstünde kesilir: orada sokağın kendi izi vardır.
static func araba_izi(kok: Node3D, semt: String, l: Array) -> void:
	var p: Array = yumusat(l, 1.6).map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))
	var md := IstMahalleDoku.aktif
	if p.size() < 4 or md == null or not is_instance_valid(md) or md._zm.size() < 2:
		return
	var v := PackedVector3Array()
	var renk := PackedColorArray()
	var ix := PackedInt32Array()
	var o: Vector2 = p[p.size() / 2]
	var y0 := zem(o.x, o.y)
	var ot: Array = []
	var on := -1
	for n in p.size():
		var c: Vector2 = p[n]
		if IstSehir.sokak.cell(c.x, c.y) == 1:
			on = -1
			continue
		var d := ((p[mini(n + 2, p.size() - 1)] as Vector2) - (p[maxi(n - 2, 0)] as Vector2)).normalized()
		var N := Vector2(-d.y, d.x)
		var uc := smoothstep(-1.0, 7.0, float(mini(n, p.size() - 1 - n)))
		var sal := (dalga(c.x, c.y, 11.0, 121) - 0.5) * 0.6
		var bu := v.size()
		# [yandan uzaklık, yükseklik, ezilmişlik 0–1]
		for e: Array in [[-1.45, -0.05, 0.1], [-1.0, 0.055, 0.15], [-0.72, 0.012, 0.75], [-0.42, 0.06, 0.1], [0.42, 0.06, 0.1], [0.72, 0.012, 0.75], [1.0, 0.055, 0.15], [1.45, -0.05, 0.1]]:
			var u := float(e[0]) + sal + ((h2(c.x, c.y, 122) - 0.5) * 0.4 * signf(e[0]) if absf(e[0]) > 1.2 else 0.0)
			var q := c + N * u
			v.append(Vector3(q.x - o.x, zem(q.x, q.y) + float(e[1]) - 0.10 * (1.0 - uc) - y0, q.y - o.y))
			renk.append((IstMahalleDoku.R_TOPRAK as Color).lerp(IstMahalleDoku.R_CAMUR, float(e[2]) * (0.55 + 0.45 * dalga(q.x, q.y, 6.0, 123))))
		if on >= 0:
			for k in 7:
				ix.append_array([on + k, on + k + 1, bu + k + 1, on + k, bu + k + 1, bu + k])
		on = bu
		for t in 2:
			var u := (h2(c.x, c.y, 124 + t) - 0.5) * 0.6 if t == 0 else (1.35 + 0.4 * h2(c.x, c.y, 126 + t)) * (1.0 if n % 2 == 0 else -1.0)
			var q := c + N * (u + sal) + d * h2(c.x, c.y, 128 + t) * 1.6
			ot.append(Transform3D(Basis(Vector3.UP, u * 50.0).scaled(Vector3.ONE * (0.4 + 0.4 * h2(q.x, q.y, 129))), Vector3(q.x, zem(q.x, q.y) + 0.02, q.y)))
	toprak_agi(kok, "araba_izi", semt, Vector3(o.x, y0, o.y), v, renk, ix)
	serp(kok, semt, "iz_ot", Kit.ag("ot_a_a", 1), ot, 40.0, 24.0)
