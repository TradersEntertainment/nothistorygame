p='/tmp/claude-0/s/977169568003/scratchpad/is_a/scripts/level/byz_city.gd'
s=open(p).read()
if 'ozel_saray_hub' not in s:
    a='\t\tLoadingScreen.nabiz("byzcity")\n\tif bolunmus:\n\t\t_dress_bolunmus()\n'
    assert s.count(a)==1
    s=s.replace(a,'\t\tLoadingScreen.nabiz("byzcity")\n\tload("res://scripts/world/ist/semt/ozel_saray_hub.gd").hub(self)      # SEMT saray mahallesi: evler ve döşeme (bayrak kapalıysa hiçbir şey yapmaz)\n\tif bolunmus:\n\t\t_dress_bolunmus()\n')
    b='func set_wet(k: float) -> void:\n'
    assert s.count(b)==1
    s=s.replace(b,b+'\tload("res://scripts/world/ist/semt/ozel_saray_hub.gd").islat(k)      # SEMT saray mahallesi: kitin yüzleri de ıslanır\n')
    open(p,'w').write(s); print("kancalar eklendi")

if 'salon_alani' not in s:
    y='load("res://scripts/world/ist/semt/ozel_saray_hub.gd").salon_alani()'
    for e in ('Rect2(-14.5, -40.5, 29.0, 10.3), Rect2(-34.0, -25.0, 10.0, 22.0), Rect2(24.0, -24.0, 12.0, 18.0),\n',
              'Rect2(-14.5, -40.5, 29.0, 10.3), Rect2(-34.0, -25.0, 10.0, 22.0),\n'):
        assert s.count(e)==1, e
        s=s.replace(e, e.replace('Rect2(-34.0, -25.0, 10.0, 22.0)', y))
    open(p,'w').write(s); print("salon_alani kancalari eklendi")
