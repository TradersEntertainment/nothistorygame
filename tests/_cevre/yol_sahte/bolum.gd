extends Node3D
## Yol denemesinin küçük bölümü (24o ya da 43o adıyla): düz zemin, oyuncu, HUD, bir E noktası; bölümlerin kapanış ve açılış düzeni aynen
var player: Player
var hud: Hud
var e_sayisi := 0
var adim_n := 0
var kart_dondu := false
var bitti := false
var no := 24
var sonraki_yol := "res://tests/_cevre/yol_sahte/chapter43o.tscn"


func _ready() -> void:
	no = scene_file_path.get_file().get_basename().trim_prefix("chapter").to_int()
	GameState.snapshot(no)
	var z := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(400, 1, 400)
	s.shape = b
	z.add_child(s)
	z.position.y = 1.5                      # zemin y = 2: tabloda y verilmemiş yer de bulunmalı
	add_child(z)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(func(_id: String) -> void: pass)
	player.interacted.connect(_on_interact)
	player.position = Vector3(0, 2.05, 0)
	Props.interactable(self, "is", Vector3(2, 2, 2), Vector3(0, 3, -2))
	if no == 43:
		_ac()
	else:
		hud.set_fade(0.0)


func _on_interact(_id: String) -> void:
	e_sayisi += 1


func _process(_d: float) -> void:
	adim_n += 1


func bitir(sonuc: String) -> void:
	player.frozen = true
	GameState.set_outcome(no, sonuc)
	Siege.record(no, "", "SIEGE_NOTE_24O_1")
	await Siege.show_page(hud, no)
	await hud.fade_to(1.0, 0.2)
	var c := Flowchart.new()
	c.title_text = "x"
	c.nodes = [{"id": sonuc, "key": "FLOW_24O_1", "pos": Vector2(0.5, 0.3), "outcome": true}]
	c.taken = {sonuc: true}
	c.footer_lines = ["a", GameState.tr_pad("UI_FLOW_CONTINUE")]
	var r: String = await hud.show_flowchart(c, true)
	bitti = true
	if r == "next":
		Siege.next_path(no)
		GameState.change_scene(sonraki_yol)


func _ac() -> void:
	hud.set_fade(1.0)
	await hud.card([["BÖLÜM {N}", 44, Color.WHITE], ["alt", 20, Color.WHITE]], 0.2)
	kart_dondu = true
	hud.clear_card()
	player.global_position = Vector3(20.0, 2.05, 5.0)
	player.face(Vector3(20, 3.6, 10))
	await hud.fade_to(0.0, 0.3)
