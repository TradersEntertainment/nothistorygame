f="scripts/npc/g_deri.gd"; s=open(f,encoding="utf-8").read()
a='''	if GameState.autotest:
		z["kv_N"] = N
		z["kv_en"] = R * n.global_basis.get_scale().x
	return h
'''
assert s.count(a)==1
s=s.replace(a,'''	if GameState.autotest:
		z["kv_N"] = N
		z["kv_en"] = R * n.global_basis.get_scale().x
	# G38: kalkan kalkarken eller son pozlarından kalkana kayar (Person._el_karis; BattleExtras.kalkan_kaldir)
	var ekh := _el_hedef_karis(z, h[0], h[1], h[2])
	return ekh if not ekh.is_empty() else h
''')
open(f,"w",encoding="utf-8").write(s)
f="scripts/level/battle_extras.gd"; s=open(f,encoding="utf-8").read()
a='''	r.arm_shield = null
	r.shield_up = 2
	r.hold_yokla()
'''
assert s.count(a)==1
s=s.replace(a,a+"	p._el_karis_bas(KALKAN_SN)\n")
open(f,"w",encoding="utf-8").write(s)
