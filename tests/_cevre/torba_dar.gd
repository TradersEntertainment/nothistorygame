extends Node3D
## Küçük sahne (sıraya girmez, dar pencere): topa malzeme taşıyan oyuncunun elleri, iki açıdan; sonra malzeme namluya girerken.
##   godot --path . --resolution 960x540 res://tests/_cevre/torba_dar.tscn   → C:/oyun/kare/ajan/tarayici/dar_*.jpg
const OUT := "C:/oyun/kare/ajan/tarayici/dar_"

var player: Player
var hud: Hud
var crew: CannonCrew
var yan: Camera3D


func _ready() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = ProceduralSkyMaterial.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation = Vector3(-0.9, 0.7, 0)
	g.light_energy = 1.1
	g.shadow_enabled = true
	add_child(g)
	var yer := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	yer.add_child(cs)
	add_child(yer)
	Props.box(self, Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Color("9a917f"))
	hud = Hud.new()
	add_child(hud)
	hud.visible = false
	player = Player.new()
	add_child(player)
	player.global_position = Vector3(0, 0.05, 0)
	_top()
	yan = Camera3D.new()
	yan.fov = 50.0
	add_child(yan)
	await get_tree().create_timer(2.0).timeout
	await _kos()
	print("DAR bitti")
	get_tree().quit()


## Namlu: oyuncunun önünde, ağzı ona dönük; deliği 18 santim
func _top() -> void:
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position = Vector3(0, 0.95, -2.6)
	Props.cyl(pivot, 0.17, 1.6, Vector3(0, 0, -0.8), Color("6d5a35"), Vector3(90, 0, 0), 24)
	Props.cyl(pivot, 0.09, 0.02, Vector3(0, 0, 0.004), Color("0c0b0a"), Vector3(90, 0, 0), 24)
	var agiz := Node3D.new()
	pivot.add_child(agiz)
	agiz.rotation.y = PI      # -Z dışarı, oyuncuya doğru
	crew = CannonCrew.new()
	add_child(crew)
	crew.player = player
	crew.hud = hud
	crew.pivot = pivot
	crew.muzzle = agiz
	crew.set_process(false)


func _kos() -> void:
	player.frozen = true
	player.show_remote(true)
	player.hand_style = "tolga"
	player._kol_guncelle()
	var b18: Node3D = load("res://scripts/chapter18b.gd").new()      # yalnız elde tutuşu ödünç alınır, sahneye girmez
	b18.player = player
	b18.gun_crew = crew
	for a: Array in [["18b_az_kese", "powder", false], ["18b_uzun_kese", "powder", true], ["18b_tapa", "wad", false],
			["ortak_torba", "powder", null], ["ortak_tapa", "wad", null], ["ortak_gulle", "ball", null]]:
		crew.state = a[1]
		crew._take(a[1])
		await get_tree().process_frame
		if a[2] != null:
			b18._buyuk = a[2]
			b18._ele_yerles(crew._held)
		player.face(Vector3(0, 1.3, -2.6))
		await get_tree().create_timer(1.2).timeout
		await _cek("%s_1goz" % a[0])
		var kam := player.camera.global_transform
		var o: Vector3 = crew._held.global_position
		yan.global_position = kam * Vector3(0.62, 0.22, -0.95)
		yan.look_at(o)
		player.set_process(false)      # Player eli yabancı kameradan gizler (_vm_sync)
		yan.current = true
		await _cek("%s_2yan" % a[0])
		player.camera.current = true
		player.set_process(true)
		var h: Node3D = crew._held
		crew._release_two()
		h.get_parent().remove_child(h)
		add_child(h)
		h.global_transform = kam * h.transform
		crew._held = null
		crew.carrying = ""
		crew._surul(h, a[1])
		for i in 3:
			await get_tree().create_timer(0.16).timeout
			await _cek("%s_3gir%d" % [a[0], i])
		await get_tree().create_timer(0.8).timeout
		await _cek("%s_4sonra" % a[0])
	b18.free()


func _cek(ad: String) -> void:
	if DisplayServer.get_name() == "headless":
		print("DAR (görüntüsüz) ", ad)
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OUT + ad + ".jpg", 0.92)
	print("DAR ", ad)
