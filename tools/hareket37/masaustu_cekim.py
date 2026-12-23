#!/usr/bin/env python3
# Ekran kartlı bilgisayarda G38 hareket şeritlerini çeker. Yönerge: docs/_kanit_kolel38/masaustu_cekim.md
#   python tools/hareket37/masaustu_cekim.py --godot <Godot 4.4.1 yolu> [--cikti <dizin>] [bölüm...]
# YALNIZ ayrı bir klonda çalıştırılır: çekim aracını o klonun project.godot ve hud.gd dosyasına geçici ekler (kaydedilmez).
# Bölüm verilmezse bütün kapı listesi çekilir; örnek: 10a 12:nihat 23
import argparse
import os
import shutil
import subprocess
import sys
import time

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
# bölüm[:çeşit], kişiler (boş = yakındaki herkes), en az dizi, son diziden sonra bekleme (sn), en çok süre (sn)
LISTE = [
	("10a", "nihat,fatih,yeniceri-1,page", 8, 150, 900),
	("12:nihat", "nihat", 5, 130, 900),
	("3", "riza,mufide,hikmet", 12, 200, 900),
	("43o", "fatih", 4, 130, 900),
	("20", "hamal,giustiniani", 8, 150, 900),
	("26", "hamal,biz-muhafiz,biz-mizrakci,biz-erkek", 8, 200, 900),
	("23", "ismail,imparator,theodoros,giustiniani,minotto,notaras", 12, 200, 900),
	("28o", "fatih,urban,azap2,sarikli,yeniceri", 10, 200, 900),
	("13:city", "", 10, 200, 900),
	("10g", "fatih,tolga", 2, 400, 900),
	("10z", "fatih,kadri", 4, 900, 1500),
]


def degis(yol, eski, yeni):
	with open(yol, encoding="utf-8", newline="") as f:
		s = f.read()
	if yeni.strip() in s.replace("\r\n", "\n"):
		return
	crlf = "\r\n" in s
	s = s.replace("\r\n", "\n")
	if s.count(eski) != 1:
		sys.exit("KUR hata: %s içinde beklenen satır bulunamadı" % yol)
	s = s.replace(eski, yeni)
	with open(yol, "w", encoding="utf-8", newline="") as f:
		f.write(s.replace("\n", "\r\n") if crlf else s)


def kur(godot):
	shutil.copy(os.path.join(KOK, "tools/hareket37/yakin_dizi.gd"), os.path.join(KOK, "scripts/npc/yakin_dizi.gd"))
	degis(os.path.join(KOK, "project.godot"), "[autoload]\n", '[autoload]\n\nYakinDizi="*res://scripts/npc/yakin_dizi.gd"\n')
	hud = os.path.join(KOK, "scripts/ui/hud.gd")
	with open(os.path.join(KOK, "tools/hareket37/hud_hook.diff"), encoding="utf-8") as f:
		ek = [x[1:] for x in f.read().split("@@\n")[1].split("\n@@")[0].split("\n") if x.startswith("+")]
	degis(hud, "func _pace_tick() -> void:\n", "\n".join(ek).strip("\n") + "\n\n\nfunc _pace_tick() -> void:\n")
	eski = "\t\t_pace_key = text_key\n\t\tawait get_tree().create_timer(hold, true, false, true).timeout\n"
	degis(hud, eski, "\t\t_pace_key = text_key\n\t\tif _yakindizi:\n\t\t\tawait _yakindizi_bekle(hold)\n\t\telse:\n"
		"\t\t\tawait get_tree().create_timer(hold, true, false, true).timeout\n")
	print("Modeller içeri alınıyor (ilk seferde uzun sürer)...", flush=True)
	subprocess.run([godot, "--headless", "--path", KOK, "--import"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def cek(godot, cikti, bolum, kim, en_az, bos, en_cok):
	ad = bolum.replace(":", "_")
	c, _, v = bolum.partition(":")
	log = os.path.join(cikti, "log_%s.txt" % ad)
	ort = dict(os.environ, PACE="1", YAKINDIZI=cikti, DIZI_BOLUM=ad, DIZI_KIM=kim, DIZI_ACI="oyun,on34,yan")
	t0 = time.time()
	with open(log, "w", encoding="utf-8") as f:
		p = subprocess.Popen([godot, "--path", KOK, "--rendering-driver", "opengl3", "--resolution", "1600x900", "--",
			"--chapter=" + c, "--autotest" + ("=" + v if v else "")], stdout=f, stderr=subprocess.STDOUT, env=ort)
		n0, t1, n = -1, time.time(), 0
		while p.poll() is None:
			time.sleep(3)
			with open(log, encoding="utf-8", errors="replace") as g:
				n = sum(1 for x in g if x.startswith("YAKINDIZI bitti"))
			if n != n0:
				n0, t1 = n, time.time()
			if (n >= en_az and time.time() - t1 > bos) or time.time() - t0 > en_cok:
				p.terminate()      # yalnız bu betiğin açtığı oyun
				p.wait(30)
	subprocess.run([sys.executable, os.path.join(KOK, "tools/hareket37/serit.py"), cikti, ad])
	print("%-10s %2d dizi, %.1f dk" % (bolum, n, (time.time() - t0) / 60.0), flush=True)


if __name__ == "__main__":
	a = argparse.ArgumentParser()
	a.add_argument("--godot", required=True)
	a.add_argument("--cikti", default=os.path.join(os.path.dirname(KOK), "serit_kolel43"))
	a.add_argument("bolum", nargs="*")
	a = a.parse_args()
	cikti = os.path.abspath(a.cikti)
	os.makedirs(cikti, exist_ok=True)
	kur(a.godot)
	for b in LISTE:
		if not a.bolum or b[0] in a.bolum:
			cek(a.godot, cikti, *b)
	print("Şeritler: %s (serit_*.jpg)" % cikti)
