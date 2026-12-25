extends Node3D
func _say(ad: String, l: Array) -> void:
	var n := {"dog": 0, "srgb": 0}
	var ort := Vector3.ZERO
	var kahve := 0
	for c: Color in l:
		if HayvanModel.at_agirlik(c.srgb_to_linear()) > 0.5:
			n["dog"] += 1
		if HayvanModel.at_agirlik(c) > 0.5:
			n["srgb"] += 1
			ort += Vector3(c.r, c.g, c.b)
		if c.s > 0.5 and c.h > 0.01 and c.h < 0.1:
			kahve += 1
	print("EVD %s n=%d dogrusal=%.2f srgb=%.2f kahve=%.2f ort_srgb=%s" % [ad, l.size(), float(n["dog"]) / l.size(), float(n["srgb"]) / l.size(), float(kahve) / l.size(), ort / maxf(n["srgb"], 1)])
func _ready() -> void:
	await get_tree().process_frame
	var HP := load("res://scripts/npc/hayvan_pisir.gd")
	for k in 3:
		_say("kose%d" % k, Array(HP.renkli("at", 1.6, "dur", k).c))
	var im: Image = HP._doku(HayvanModel.MODEL["at"]).get_image()
	im = im.duplicate()
	if im.is_compressed():
		im.decompress()
	im.resize(128, 128, Image.INTERPOLATE_BILINEAR)
	var px: Array = []
	for y in 128:
		for x in 128:
			px.append(im.get_pixel(x, y))
	_say("doku", px)
	get_tree().quit()
