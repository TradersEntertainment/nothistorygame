extends Node
## Git ve bak: oyuncu işaretli yere yürür, varınca bakışı gösterilen şeye döner. Söz sürerken boş beklemek yerine küçük iş.
## Kurulur: `await GitBak.yap(self, yer, bakilan, {"yazi": "UI_…"})` → vardı mı. yer, bakilan: Vector3 ya da Node3D (bakılanın kendisi)
## Ayarlar AYAR tablosunda. Oyuncu gitmezse süre dolar; donuksa ya da yerdeyse beklenmez.

const AYAR := {
	"yazi": "",                    # görev satırı (anahtar ya da düz yazı)
	"yakin": 1.3,                  # varmış sayılan uzaklık (m)
	"sure": 12.0,                  # en çok bu kadar beklenir (sn)
	"don": 0.9,                    # bakışın dönüşü (sn)
	"kal": 1.2,                    # baktıktan sonra (sn)
	"yakinlas": 1.0,               # bakarken görüş daralır (0.4: uzaktaki ayrıntı 2,5 kat yaklaşır), sonra eski hâline döner
	"surer": Callable(),           # () -> bool: false olunca iş kapanır
}


static func yap(host: Node, yer: Variant, bakilan: Variant, ayar := {}) -> bool:
	var a := AYAR.merged(ayar, true)
	var agac := host.get_tree()
	var pl := agac.get_first_node_in_group("player") as Player
	var hud := agac.get_first_node_in_group("hud") as Hud
	if pl == null or GameState.autotest:
		return false
	if hud and a["yazi"] != "":
		hud.set_objective(host.tr(a["yazi"]), _yer(yer) + Vector3(0, 0.9, 0))
	var t := 0.0
	var vardi := false
	while is_instance_valid(host) and host.is_inside_tree() and t < float(a["sure"]) and not pl.frozen and not pl.is_down:
		var d := _yer(yer) - pl.global_position
		if Vector2(d.x, d.z).length() < float(a["yakin"]):
			vardi = true
			break
		if (a["surer"] as Callable).is_valid() and not (a["surer"] as Callable).call():
			break
		await agac.process_frame
		if not agac.paused:
			t += host.get_process_delta_time()
	if not is_instance_valid(host) or not host.is_inside_tree():
		return false
	if hud and a["yazi"] != "":
		hud.set_objective("")
	if vardi:
		Stage.oyuncu_don(pl, _yer(bakilan), a["don"])
		await agac.create_timer(float(a["don"]), false).timeout
		var yakin := float(a["yakinlas"]) < 0.99 and is_instance_valid(pl) and not pl.frozen
		if yakin:
			pl._fov_to(float(a["yakinlas"]), 0.8)
		await agac.create_timer(float(a["kal"]) + (0.8 if yakin else 0.0), false).timeout
		if yakin and is_instance_valid(pl):
			pl._fov_to(1.0, 0.5)
	return vardi


static func _yer(y: Variant) -> Vector3:
	return y if y is Vector3 else (y as Node3D).global_position
