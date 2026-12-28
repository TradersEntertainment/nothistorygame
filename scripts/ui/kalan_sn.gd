extends RefCounted
## İşin kalan süresi hedef yazısının sonuna: "  ·  12 sn". Süresi dolunca kendiliğinden kapanan her işte kullanılır (oyuncu elindeki
## işin niye bittiğini bilmiyordu). esik: bu saniyenin altında görünür; INF: hep.
##   const KalanSn := preload("res://scripts/ui/kalan_sn.gd")
##   hud.set_objective(tr("UI_OBJ…") + KalanSn.yaz(left), hedef)


static func yaz(sn: float, esik := 20.0) -> String:
	if sn > esik:
		return ""
	return "  ·  " + TranslationServer.translate("UI_GUNC_SN") % ceili(maxf(0.0, sn))
