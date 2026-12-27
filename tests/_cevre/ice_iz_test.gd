extends Node
## ice_iz.gd denemesi (bassiz.sh): anahtar yüklenen dosyanın özeti mi, içe aktarma sırasında yazma kapanıyor mu, kaç ms
const IceIz := preload("res://scripts/npc/ice_iz.gd")
const GDeri := preload("res://scripts/npc/g_deri.gd")
const Pisir := preload("res://scripts/npc/g_deri_pisir.gd")

func _ready() -> void:
	var hata := 0
	var glb := "res://assets/models/g/kadro/hasan.glb"
	var kay := FileAccess.get_file_as_string(IceIz.hedef(glb).get_basename() + ".md5").get_slice("dest_md5=\"", 1).left(32)
	var t := Time.get_ticks_usec()
	var ok := IceIz.iz(glb) == kay and kay.length() == 32 and GDeri._glb_imza("hasan").ends_with(kay)
	print("ICEIZ iz=kayit %s (%.1f ms)" % [ok, (Time.get_ticks_usec() - t) / 1000.0]); hata += int(not ok)
	t = Time.get_ticks_usec()
	for k in ["kadro", "esya", "silah", "hayvan"]:
		var s := IceIz.klasor(k)
		print("ICEIZ klasor %s %d model %s" % [k, IceIz._glbler(k).size(), s.left(8)]); hata += int(s == "")
	print("ICEIZ klasor suresi %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	t = Time.get_ticks_usec()
	ok = not Pisir.taze()
	print("ICEIZ sakin: yazma acik %s (%.1f ms)" % [ok, (Time.get_ticks_usec() - t) / 1000.0]); hata += int(not ok)
	# Önbelleğe yazma: açık ve kapalı (oyun açılışı modelin içe aktarılmasından önceymiş gibi)
	var n := (load(glb) as PackedScene).instantiate()
	var m: Mesh = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var gercek := IceIz._acilis
	for eski in [false, true]:
		IceIz._bakis = -10000
		IceIz._acilis = FileAccess.get_modified_time(IceIz.hedef(glb)) - 60.0 if eski else gercek
		var key := "hasan|deneme%d" % int(eski)
		var yol := GDeri._ag_yol(key)
		DirAccess.remove_absolute(yol)
		GDeri._ag_diske(key, m, m)
		ok = FileAccess.file_exists(yol) != eski
		print("ICEIZ %s: diske yazdi=%s taze=%s %s" % ["ice aktarma surerken" if eski else "sakinken", FileAccess.file_exists(yol), Pisir.taze(), "TAMAM" if ok and Pisir.taze() == eski else "HATA"])
		hata += int(not ok or Pisir.taze() != eski)
		DirAccess.remove_absolute(yol)
	n.free()
	print("ICEIZ SONUC hata=%d" % hata)
	get_tree().quit(hata)
