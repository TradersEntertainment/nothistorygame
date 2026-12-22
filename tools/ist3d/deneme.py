#!/usr/bin/env python3
# Deneme sokağı (ŞARTNAME §7 ikinci kanıt): P4'ün on sağlam evi → ara klasör + plan.json + kapanma haritası. Oyuna GİRMEZ; yalnız sınama sahnesi
# tests/_ist/ist3d_deneme.tscn kurar (çıktı tests/_ist/_deneme/, sürüme konmaz).
#   python3 tools/ist3d/deneme.py <teslim kökü> <ara klasör>
import json, os, shutil, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from i3d import dunya_yaz
KOK, ARA = sys.argv[1], sys.argv[2]
P4 = f"{KOK}/p4/devir/ist3d/p4/cikti"
P5 = f"{KOK}/p5/devir/ist3d/p5"
os.makedirs(ARA, exist_ok=True)
PARCA = {q["ad"]: q for q in json.load(open(P4 + "/parcalar.json"))["parca"]}
SOKAK = json.load(open(f"{KOK}/p1/devir/ist3d/ortak/deneme_sokagi.json"))
D, kutu = [], []
for e in SOKAK["evler"]:
    ad = "ev_" + e["anahtar"].replace("|", "_")
    q = PARCA[ad]["kademe"]
    # kademe ŞARTNAME §2.5: evler 25 / 110 m; uzak kademe yakının ebeveyni; gölge ayrı
    for k, bas, son, eb in (("k0", 0, 27, "k1"), ("k1", 25, 114, "k2"), ("k2", 110, 0, None), ("g", 0, 0, None)):
        shutil.copy(f"{P4}/{q[k]['dosya']}", f"{ARA}/{ad}_{k}.i3d")
        D.append({"ad": f"{ad}_{k}", "malzeme": "golge" if k == "g" else PARCA[ad].get("malzeme", "kit"), "bas": bas, "bas_pay": 2 if bas else 0, "son": son, "son_pay": 2 if son else 0,
                  "ebeveyn": f"{ad}_{eb}" if eb else None, "golge": k == "g", "grup": "ev", "ucgen": q[k]["ucgen"]})
    x, z, w, d = e["yana_m"], -e["boyunca_m"], e["D"], e["L"]                                      # sokak çerçevesi: −z boyunca, +x yürüyenin sağı (v2'de z güneye), evler 90° dönük
    kutu.append([x - w / 2, 0, z - d / 2, x + w / 2, e["H"] + (1.0 if e["cati"] == "kiremit" else 0), z + d / 2, len(kutu)])
# P5'in sokak eşyası (yerleri ist3d_deneme.gd ESYA listesinde); her parçanın temas gölgesi kendi eşi
C5 = f"{KOK}/p5/devir/ist3d/p5/cikti"
P = {q["ad"]: q for q in json.load(open(C5 + "/parcalar.json"))["parca"]}
for ad in ("kup_a", "kup_b", "sepet_a", "sepet_b", "cuval_a", "cuval_b", "cuval_c", "ot_a", "ot_b", "ot_d", "ot_e", "saman_a", "saman_c"):
    for a in ("esya_" + ad, "esya_temas_" + ad):
        shutil.copy(f"{C5}/{P[a]['kademe']['k0']['dosya']}", f"{ARA}/{a}.i3d")
        D.append({"ad": a, "malzeme": P[a].get("malzeme", "kit"), "bas": 0, "bas_pay": 0, "son": 0, "son_pay": 0, "ebeveyn": None, "golge": False, "grup": "esya", "ucgen": P[a]["kademe"]["k0"]["ucgen"]})
json.dump({"bolge": "deneme", "cerceve": "deneme", "eksik": [], "yer_tutucu": [], "dugum": D, "kaynak": {}}, open(ARA + "/plan.json", "w"), ensure_ascii=False, indent=1)
# kapanma haritası: P5'in aracı kendi cikti/'sına yazar; araç geçici kopyasında koşar
W = ARA + "/_dunya/p5"
shutil.rmtree(ARA + "/_dunya", ignore_errors=True)
os.makedirs(W + "/arac"); shutil.copy(P5 + "/arac/dunya_yap.py", W + "/arac/")
json.dump({"ad": "dunya_deneme", "x": [-20, 20], "z": [-44, 12], "y0": 0, "px_m": 0.5, "gunes_donus": [-52, 150], "kutu": kutu}, open(ARA + "/_dunya/bolge.json", "w"))
subprocess.run([sys.executable, W + "/arac/dunya_yap.py", ARA + "/_dunya/bolge.json"], check=True)
C = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../tests/_ist/_deneme")
os.makedirs(C, exist_ok=True)
dunya_yaz(f"{W}/cikti/dunya_deneme.png", f"{C}/dunya_deneme.png")
shutil.copy(f"{W}/cikti/dunya_deneme.json", f"{C}/dunya_deneme.json")
print("DENEME", len(D), "düğüm")
