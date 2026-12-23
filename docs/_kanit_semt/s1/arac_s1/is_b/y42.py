f='/tmp/claude-0/s/977169568003/scratchpad/is_b/scripts/chapter42b.gd';s=open(f).read()
a="	yard.rotation.y = PI                # iskele iç sura dönük (yerel -z = dünya +z), giriş şehir tarafında\n"
if 'ozel_surici42b' not in s:
    assert a in s
    s=s.replace(a,a+'	preload("res://scripts/world/ist/semt/ozel_surici42b.gd").meydan(self, yard)\n')
    a=s.index("	player.global_position = yard.at(TrainingYard.START) + Vector3(0, 0.05, 0)\n	player.face(yard.at(TrainingYard.RING)"); b=s.index("## TAŞIMA-12 ölçümü: meydanın")
    s=s[:a]+'''	for q: Array in [["g1", Vector3(1.0, 0, -3.6), Vector3(-1.5, 1.6, 30.0)], ["g2", Vector3(9.5, 0, 11.5), Vector3(-9.0, 1.2, -3.0)], ["g3", Vector3(-10.5, 0, 11.0), Vector3(14.0, 1.2, 2.0)], ["g4", Vector3(0.0, 0, 24.0), Vector3(0.0, 2.0, -9.0)]]:
		player.global_position = yard.at(q[1]) + Vector3(0, 0.05, 0)
		player.face(yard.at(q[2]))
		await get_tree().create_timer(0.8, false).timeout
		await _shot("c42b_%s.png" % q[0])
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = yard.at(Vector3(22.0, 20.0, -16.0))
	cv.look_at(yard.at(Vector3(-1.0, 0.0, 16.0)), Vector3.UP)
	cv.fov = 65.0
	cv.make_current()
	await get_tree().create_timer(0.6, false).timeout
	await _shot("c42b_t.png")
	get_tree().quit()


'''+s[b:]
    open(f,'w').write(s);print('yama')
