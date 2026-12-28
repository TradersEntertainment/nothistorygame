extends Node
## Bölüm 10'un mutfak yolu (10O.2) oyuncu gözüyle: kurcalayan bot bölümü açar, oyuncu serbest kalınca üç taşınma sayılır ve Kadri
## gelir; gerisini (tepsiyi al, otağın kapısına taşı, eşikte aran, içeri gir) kurcalayan gerçek tuşlarla oynar.
##   UZUN=1 SURE=600 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/p6_tepsi.tscn --bolum=10 --uslu --hiz=2 --film=C:/oyun/kare/film_o/10_tepsi --oyun=400 --takili=3 --sure=560 [--telsiz: çantada telefon yok]

var surucu := false
var oldu := false


func _ready() -> void:
	if surucu:
		return
	var r: Node = (load("res://tests/_cevre/p6_tepsi.gd") as GDScript).new()
	r.surucu = true
	get_tree().root.add_child.call_deferred(r)
	add_child((load("res://tests/_cevre/kurcala.tscn") as PackedScene).instantiate())


func _process(_delta: float) -> void:
	var ch := get_tree().current_scene
	if not surucu or oldu or ch == null or ch.scene_file_path != "res://scenes/chapter10.tscn" or str(ch.get("phase")) != "free" or ch.get("player") == null \
			or (ch.player.frozen and not ch._busy):
		return
	ch._busy = true      # sınav başlamasın
	if ch.hud.chain_busy() or ch._aga_mesgul or ch._ikiz_yolda:
		return
	oldu = true
	if "--telsiz" in OS.get_cmdline_user_args():
		GameState.bag.erase("phone")
	print("KB p6_tepsi basladi canta=%s" % str(GameState.bag))
	ch._tries = 3
	await ch._fail()
	ch._busy = false
