#!/usr/bin/env python3
"""HIZ 44: savaş, oyuncu ve ışık betiklerine yerel (C++) yola geçiş kancası koyar; aynı ağaca ikinci kez koşulursa değişiklik yapmaz.
Kullanım: kanca.py AĞAÇ [--dene]     (AĞAÇ/scripts/... yazılır; --dene: yalnız uyup uymadığına bakar)
Kancalı ağacın çevirisi liste.txt ile değil liste_kancali.txt ile yapılır. Kitaplık yoksa ya da bayatsa kancalar boştur, GDScript koşar."""
import os
import re
import sys

UYE = 'var _yerel: Object = preload("res://scripts/npc/hiz.gd").al()      # HIZ 44: yerel (C++) yol; null: GDScript aynen\n'
KARE = [("level/assault", "assault"), ("level/battle_extras", "battle_extras"), ("level/wall_fight", "wall_fight"), ("npc/soldier", "soldier"),
        ("level/siege_chaos", "siege_chaos"), ("npc/climb_anim", "climb_anim"), ("npc/reserve_loop", "reserve_loop")]


def tek(s, aranan, yol):
    if s.count(aranan) != 1:
        sys.exit("KANCA UYMADI %s: %r %d kez geçiyor" % (yol, aranan.strip(), s.count(aranan)))


def giris(s, yol, islev, ad, par, uye=r"^var "):
    """uye satırının (verilmezse ilk üye değişkeninin) önüne _yerel, işlevin başına geçiş"""
    if "\nvar _yerel: Object" not in s:
        m = re.search(uye, s, re.M)
        s = s[:m.start()] + UYE + s[m.start():]
    k = '\tif _yerel != null:\n\t\t_yerel.call(&"%s", self, %s)\n\t\treturn\n' % (ad, par)
    if k not in s:
        tek(s, "\n" + islev, yol)
        s = s.replace("\n" + islev, "\n" + islev + k)
    return s


def isik(s, yol):
    a = "func _process(dt: float) -> void:\n"
    if "_temas._yerel" not in s:
        tek(s, a, yol)
        s = s.replace(a, a + '\tif _temas != null and _temas._yerel != null:      # HIZ 44: yerel yol (kitaplık temas gölgesiyle, ilk kişide açılır)\n'
                      '\t\t_temas._yerel.call(&"isik__process", self, dt)\n\t\treturn\n')
    return s


def main():
    kok = sys.argv[1]
    isler = [("npc/temas_golge", lambda s, y: giris(s, y, "func guncelle(dt: float) -> void:\n", "temas_golge_guncelle", "dt", r"^var esya := ")), ("level/isik", isik),
             ("player/player", lambda s, y: giris(s, y, "func _physics_process(delta: float) -> void:\n", "player__physics_process", "delta"))]
    for yol, ad in KARE:
        isler.append((yol, lambda s, y, ad=ad: giris(s, y, "func _process(delta: float) -> void:\n", ad + "__process", "delta")))
    yeni = []
    for yol, is_ in isler:      # önce hepsi hazırlanır: biri uymazsa hiçbir dosya yazılmaz
        p = os.path.join(kok, "scripts", yol + ".gd")
        t = open(p, encoding="utf-8", newline="").read()
        nl = "\r\n" if "\r\n" in t else "\n"
        s = is_(t.replace("\r\n", "\n"), yol).replace("\n", nl)
        if s != t:
            yeni.append((p, s))
    if "--dene" not in sys.argv:
        for p, s in yeni:
            open(p + ".y", "w", encoding="utf-8", newline="").write(s)
            os.replace(p + ".y", p)
    print("KANCA %d dosya, %d %s" % (len(isler), len(yeni), "değişecek" if "--dene" in sys.argv else "değişti"))


main()
