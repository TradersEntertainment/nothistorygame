extends SceneTree
## HIZ 44: yerel kitaplığın matematiği motorunkiyle bit bit aynı mı
##   GDERI_HIZ_KIT=/yol/libhiz.so godot --headless --path . --script res://tests/_hiz44/sinama.gd


func _process(_d: float) -> bool:
	var y: Object = (load("res://scripts/npc/hiz.gd") as GDScript).call("al")
	var n: int = -1 if y == null else int(y.call("sinama_kos"))
	print("HIZSINAMA ", "PASS" if n == 0 else "HATA", " farklı=", n)
	quit(0 if n == 0 else 1)
	return true
