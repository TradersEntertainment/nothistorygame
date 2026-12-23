f='/root/is/p/jest/scripts/npc/g_deri.gd'
s=open(f).read()
a='''		var yari := sqrt(clampf((1.0 + a.dot(b)) * 0.5, 0.2, 1.0))
'''
assert s.count(a)==1
s=s.replace(a,a+'''		_yon_olc(k, u, a, b)
''')
s=s.replace('''## true: ara kemik kıpırdadı
func _dirsek_don''','''static var _yon_h := {}
static var _yon_n := 0
func _yon_olc(k: Array, u: Quaternion, a: Vector3, b: Vector3) -> void:
	if a.dot(b) > cos(deg_to_rad(35.0)):
		return
	var ub := skel.get_bone_parent(k[3])
	var gb := skel.get_bone_global_rest(ub).basis.orthonormalized()
	var sol := skel.get_bone_global_rest(skel.find_bone("L_Upperarm")).origin - skel.get_bone_global_rest(skel.find_bone("R_Upperarm")).origin
	var one := gb.inverse() * Vector3(sol.x, 0.0, sol.z).cross(Vector3.UP).normalized()
	var yuk := gb.inverse() * Vector3.UP
	var b2 := u.normalized().inverse() * b
	var rf: Quaternion = (skel.get_bone_pose_rotation(k[3]) * skel.get_bone_pose_rotation(k[4]) * k[6]).normalized()
	var ac := int(round(rad_to_deg(atan2(b2.dot(yuk), b2.dot(one))) / 20.0)) * 20
	# ön kolun üst kola göre burulması (dirsekteki): kısa yay çıkarılınca kalan
	var kb := Quaternion(k[7], (rf * (k[7] as Vector3)).normalized())
	var bu := (u.normalized().inverse() * rf)
	var c2: Vector3 = (bu * (k[7] as Vector3)).normalized()
	var kal := Quaternion(k[7], c2).inverse() * bu
	var bur := int(round(rad_to_deg(2.0 * atan2(Vector3(kal.x, kal.y, kal.z).dot(k[7]), kal.w)) / 20.0)) * 20
	var y := "%s %s" % [ad, skel.get_bone_name(k[3]).left(1)]
	if not _yon_h.has(y):
		_yon_h[y] = [{}, {}]
	_yon_h[y][0][ac] = int(_yon_h[y][0].get(ac, 0)) + 1
	_yon_h[y][1][bur] = int(_yon_h[y][1].get(bur, 0)) + 1
	_yon_n += 1
	if _yon_n % 20000 == 0:
		for q in _yon_h:
			print("YON %d %s yon=%s bur=%s" % [_yon_n, q, _yon_h[q][0], _yon_h[q][1]])


## true: ara kemik kıpırdadı
func _dirsek_don''')
open(f,'w').write(s)
