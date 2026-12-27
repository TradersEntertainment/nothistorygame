extends RefCounted
## ROLDEN KİŞİ: dönem paketindeki (scripts/kum/donem/<ad>.json) bir rolü sahneye çıkarır; parça "Bizans askeri" diye kod yazmaz.
## Kurulum:  RolKisi.kisi(host, yer, yaw, sira, rol)  canlı Person  ·  RolKisi.kalabalik(rol)  Crowd.place tanımları (uzak, ucuz figür)
## Ayarlar:  rol = RolKisi.sec({"rol": "biz_nobetci"}) ya da RolKisi.sec({"donem": "1815", "taraf": "fransiz"}): dönemin nöbetçisi

const DONEM := "res://scripts/kum/donem.gd"
const TALIM := "res://scripts/kum/birlik_talim.gd"      # tüfekli erin silahı ve tutuşu
const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")


## Ayardaki "rol"; yoksa "donem"in (varsa "taraf"ın) nöbetçisi: adı _nobetci ile biten, sonra nöbet tutan, sonra ilk rol. Yoksa {}
static func sec(ayar: Dictionary) -> Dictionary:
	if ayar.has("rol"):
		return load(DONEM).hepsi("roller").get(String(ayar["rol"]), {})
	if not ayar.has("donem"):
		return {}
	var roller: Dictionary = load(DONEM).oku(String(ayar["donem"])).get("roller", {})
	var aday := roller.keys().filter(func(k: Variant) -> bool: return not ayar.has("taraf") or roller[k].get("taraf", "") == ayar["taraf"])
	for uyar: Callable in [func(k: Variant) -> bool: return String(k).ends_with("_nobetci"),
			func(k: Variant) -> bool: return roller[k].get("dongu", "") == "nobet"]:
		for k: Variant in aday:
			if uyar.call(k):
				return roller[k]
	return roller[aday[0]] if not aday.is_empty() else {}


static func modeller(rol: Dictionary) -> Array:
	return (rol.get("model", []) as Array).filter(func(m: Variant) -> bool: return Esleme.var_mi(String(m)))


## Rolün her modeli için bir Crowd tanımı (pişmiş figür; tüfek pişmiş figürde yok, eli boş çıkar)
static func kalabalik(rol: Dictionary) -> Array:
	return modeller(rol).map(func(m: Variant) -> Dictionary: return {"side": "O", "arm": String(rol.get("silah", "")), "model": String(m)})


## silahli false: eli boş (yük taşıyacak)
static func kisi(host: Node3D, yer: Vector3, yaw: float, sira: int, rol: Dictionary, silahli := true) -> Person:
	var p := Person.new({"n": sira % 1000})
	var m := modeller(rol)
	if not m.is_empty():
		p.set_meta("gderi_model", String(m[sira % m.size()]))
	p.set_meta("no_talk", true)
	p.set_meta("taraf", String(rol.get("taraf", "")))
	p.position = yer
	p.rotation.y = yaw
	host.add_child(p)
	if silahli:
		var tufek := String(rol.get("tufek", ""))
		if tufek != "" and ResourceLoader.exists(TALIM):
			load(TALIM).call("tak", p, tufek, {"tohum": sira, "sungu": bool(rol.get("sungu", false))})
		elif String(rol.get("silah", "")) != "":
			p.equip(String(rol["silah"]))
	return p
