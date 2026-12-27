extends Node
## Bütün betikleri yükler: ayrıştırma hatası olan betiği adıyla yazar (ayrıştırılamayan bölüm oyunda açılmaz, test de
## beş dakika boyunca sessizce bekler). Autoload'lar (GameState...) yüklü olsun diye sahne olarak çalışır:
##   godot --headless --path . res://tests/parse_check.tscn   → "PARSECHECK PASS" ya da "PARSECHECK FAIL <yol>"


func _ready() -> void:
	var bad: Array = []
	var n := 0
	for dir in ["res://scripts"]:
		for path in _walk(dir):
			n += 1
			var s: Variant = load(path)
			if s == null or (s is GDScript and not (s as GDScript).can_instantiate()):
				bad.append(path)
	for b in bad:
		print("PARSECHECK FAIL ", b)
	# Gölgelendiricilerin ortak değerleri (global uniform) project.godot'ta tanımlı mı: tanım birleştirmede düşerse oyun
	# açılır, bölüm testleri geçer, ama kişiler ve taş bembeyaz yanar (23 Aralık)
	var kalip := RegEx.create_from_string("(?m)^\\s*global\\s+uniform\\s+\\w+\\s+(\\w+)")
	var ortak := {}
	for path in _walk("res://scripts", [".gd", ".gdshader", ".gdshaderinc"]) + _walk("res://assets/shaders", [".gdshader", ".gdshaderinc"]):
		for m in kalip.search_all(FileAccess.get_file_as_string(path)):
			ortak[m.get_string(1)] = path
	for ad: String in ortak:
		if not ProjectSettings.has_setting("shader_globals/" + ad):
			bad.append("%s (project.godot [shader_globals] içinde yok)" % [ad + " " + ortak[ad]])
			print("PARSECHECK FAIL ortak deger ", bad[-1])
	print("PARSECHECK %s scripts=%d ortak=%d" % ["PASS" if bad.is_empty() else "FAIL", n, ortak.size()])
	get_tree().quit(0 if bad.is_empty() else 1)


func _walk(dir: String, ekler := [".gd"]) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if ekler.any(func(e: String) -> bool: return f.ends_with(e)):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(_walk(dir.path_join(sub), ekler))
	return out
