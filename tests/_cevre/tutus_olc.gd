extends Node
## Ekransız tutuş ölçümü: bot bölümü oynarken iki elin tuttuğu yerden kaç mm uzak kaldığını yazar (Gözcü: tutus_film.gd)
##   SURE=600 UZUN=1 N=400 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/tutus_olc.tscn --chapter=26o --autotest | grep "TUTUS\|AUTOTEST"
## Kareleriyle (pencereli): SURE=300 bash C:/oyun/arac/sahne_kare.sh tutus_29o tutus_olc.tscn --chapter=29o --autotest --film=<klasör>
## Bölüm ana sahneden açılır (çanta ve önceki sonuçlar oradan kurulur)
const Film := preload("res://tests/_cevre/tutus_film.gd")


func _ready() -> void:
	await get_tree().process_frame
	var g: Node = Film.Gozcu.new()
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--film="):
			g.kl = s.trim_prefix("--film=")
			DirAccess.make_dir_recursive_absolute(g.kl)
	get_tree().root.add_child(g)
	get_tree().change_scene_to_file("res://scenes/main.tscn")
