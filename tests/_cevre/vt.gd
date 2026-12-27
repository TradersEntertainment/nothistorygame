extends RefCounted
static func g(ch: Node, pr: float, gl := 0.0) -> void:
	var v = ch.get_node_or_null("VT")
	if v == null:
		v = TimeVortex.new(); v.name = "VT"; ch.add_child(v)
	v._year.text = "1712"; v._year.modulate.a = 1.0; v._t = 1.3
	v._mat.set_shader_parameter("prog", pr); v._mat.set_shader_parameter("glitch", gl)
static func a(ch): g(ch, 0.12)
static func b(ch): g(ch, 0.3)
static func c(ch): g(ch, 0.6)
static func d(ch): g(ch, 0.45, 1.0)
static func f(ch, m):
	var p = ch.get_node_or_null("PM")
	if p == null:
		p = load("res://scripts/ui/photo_mode.gd").new(ch.player, ch.hud); p.name = "PM"; ch.add_child(p)
	p._filter = m
	for k in ["_apply_filter", "_set_filter", "_refresh"]:
		if p.has_method(k): p.call(k)
