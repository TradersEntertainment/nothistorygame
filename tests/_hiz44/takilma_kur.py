#!/usr/bin/env python3
"""HIZ 44: ölçüm ağacı kurar (oyun kodu değişmez). Kaynak ağacın betikleri kopyalanır, öbür her şey bağlanır; kopyada yalnız
DENETİM bekçileri GameState.autotest yerine GameState.denetim'e bakar. Bot autotest ile oyunu ilerletir, denetimler oyuncudaki
hâlinde (kapalı) kalır; DENETIM=1 ile açılır (denetim yükü ayrı ölçülür).
Kullanım: python3 tests/_hiz44/takilma_kur.py KAYNAK HEDEF   (hedef yeniden kurulabilir: betikler baştan kopyalanır)
"""
import os, re, shutil, sys
src, dst = map(os.path.abspath, sys.argv[1:3])
os.makedirs(dst, exist_ok=True)
for ad in os.listdir(src):
    if ad in ("scripts", ".git", "project.godot"): continue
    h = os.path.join(dst, ad)
    if not os.path.lexists(h): os.symlink(os.path.realpath(os.path.join(src, ad)), h)
shutil.copy2(os.path.join(src, "project.godot"), dst)
shutil.copytree(os.path.join(src, "scripts"), os.path.join(dst, "scripts"), dirs_exist_ok=True)
# dosya -> None (hepsi) ya da satırda geçmesi gereken metinler / sonraki satırda geçmesi gerekenler
TUM = ["npc/g_deri.gd", "npc/g_deri_yuz.gd", "npc/ayak_denet.gd", "npc/unclip.gd", "npc/yigilma.gd", "npc/rig.gd", "npc/soldier.gd",
       "npc/hikmet.gd", "npc/lip_sync.gd", "level/esya_fizik.gd", "world/city_life.gd", "world/ist/hayat_yakin.gd", "world/world_walk.gd",
       "world/wall_rear.gd", "world/ist/canli_kit.gd", "world/ist/sur_set_sahne.gd", "player/hareket_his.gd"]
KISMI = {"npc/person.gd": ["_busy or activity"], "ui/loading_screen.gd": ["return GameState.autotest or"]}
SONRA = {"npc/person.gd": ["Unclip.walk_audit"], "ui/hud.gd": ["var at := Timer.new()", "_vis_audit(speaker_key"],
         "combat/melee.gd": ["_arm_audit", "print(\"RALLY"], "autoload/game_state.gd": ["_look_audit"], "combat/gunner.gd": []}
n = 0
for d in set(TUM) | set(KISMI) | set(SONRA):
    p = os.path.join(dst, "scripts", d); s = open(p, encoding="utf8").read().split("\n")
    for i, l in enumerate(s):
        if "GameState.autotest" not in l and not (d.endswith("game_state.gd") and "if autotest" in l): continue
        if d == "player/hareket_his.gd" and "pace" in l: continue
        son = s[i + 1] if i + 1 < len(s) else ""
        if d in TUM or any(x in l for x in KISMI.get(d, [])) or any(x in son for x in SONRA.get(d, [])):
            s[i] = re.sub(r"GameState\.autotest\b(?!_)", "GameState.denetim", l) if "GameState.autotest" in l else l.replace("if autotest", "if denetim")
            n += s[i] != l
    open(p, "w", encoding="utf8").write("\n".join(s))
p = os.path.join(dst, "scripts/autoload/game_state.gd"); s = open(p, encoding="utf8").read()
s = s.replace("var autotest := false\n", "var autotest := false\nvar denetim := OS.get_environment(\"DENETIM\") == \"1\"\n", 1)
s = s.replace("if autotest and _float_scene", "if denetim and _float_scene")
open(p, "w", encoding="utf8").write(s)
print("ölçüm ağacı %s: %d bekçi" % (dst, n))
