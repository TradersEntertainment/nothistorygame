extends RefCounted
## 17o→18 kıyı yolunun ekseni (Haliç'in kuzey yakası), dünya (x, z) metresi, batıdan köprüye. Yalnız veri: yolu kuran
## (halic_yolu.gd) ile yol ağı (yol_kaynak.gd) aynı çizgiyi kullanır.
const EKSEN := [Vector2(-924.5, -1112), Vector2(-926.8, -1098), Vector2(-927.5, -1085), Vector2(-931, -1050), Vector2(-939, -1015), Vector2(-950, -985),
	Vector2(-957, -950), Vector2(-956, -900), Vector2(-959, -850), Vector2(-955, -800), Vector2(-957, -750), Vector2(-951, -700),
	Vector2(-947, -655), Vector2(-950, -615), Vector2(-946, -565), Vector2(-951, -515), Vector2(-946, -465), Vector2(-950, -415),
	Vector2(-947, -365), Vector2(-938, -325), Vector2(-905, -285), Vector2(-860, -245), Vector2(-820, -205), Vector2(-806, -165), Vector2(-802, -135)]

## Yolun ara yerleri (YolYeri.kur): [tür, dünya z, yan (+ deniz, eksene dik m), hangi yarıda kurulur]. Büyük yerlerin arasında kalan
## boşluk altmış-seksen metreyi geçmesin diye konur; yeni yer = yeni satır
const YERLER := [["deve", -1062.0, -9.5, "springs"], ["nobet", -1010.0, 7.0, "springs"], ["bag", -808.0, 11.0, "springs"],
	["keci", -732.0, 9.0, "springs"], ["istif", -657.0, 6.8, "springs"],
	["kuyu", -580.0, 6.5, "horn_bridge"], ["keci", -497.0, 9.0, "horn_bridge"], ["deve", -420.0, -10.0, "horn_bridge"],
	["nobet", -352.0, 7.0, "horn_bridge"], ["istif", -282.0, 6.5, "horn_bridge"], ["bag", -238.0, -13.0, "horn_bridge"],
	["fici", -188.0, 7.5, "horn_bridge"]]

## Yol ağına eklenen parça (yol_kaynak.yol_kat). "son": yolun ucundan köprü başına; fıçı duvarının ucundan dolanır, istiflerin arasından
## iner (dümdüz çizgi fıçı yığınının içinden geçiyor, at yığına dayanıp kalıyordu)
const EK_YOL := {"cizgi": EKSEN, "kapi": "kopru", "kapi_z": -300.0, "son": [Vector2(-795.5, -124.0), Vector2(-793.8, -116.8), Vector2(-792.2, -112.4),
	Vector2(-784.0, -112.3), Vector2(-775.4, -110.6), Vector2(-774.3, -105.5), Vector2(-774.5, -99.4), Vector2(-774.0, -96.0), Vector2(-770.0, -93.5),
	Vector2(-766.5, -91.0)]}
