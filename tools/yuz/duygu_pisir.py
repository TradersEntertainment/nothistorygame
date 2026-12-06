#!/usr/bin/env python3
"""G31: scripts/npc/yuz_duygu.gd üretir. Satır → duygu tablosu üç kaynaktan (öncelik sırasıyla):
  1. ELLE: önemli sahneler (en çok konuşan karakterler; aşağıda, anahtar kalıbı → duygu)
  2. docs/voice/VOICE_MAP.csv ton_elle=1 satırları (elle verilmiş ton)
  3. docs/voice/INLINE.json duygu etiketleri (ilk eşlenen etiket)
docs/ dışa aktarılmaz: tablo .gd'ye PİŞİRİLİR (DÜZELTME 7). Duygu adları Rig.MOODS ile aynı."""
import os, re, json, csv
K = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
ETIKET = {
    "happy": ["cheerful", "chuckles", "amused", "delighted", "pleased", "laughs", "warm", "warmly", "proud", "proudly", "excited",
              "relieved", "triumphant", "satisfied", "eager", "happy", "grinning", "smug", "giggles", "playful", "fond"],
    "angry": ["angry", "furious", "stern", "commanding", "cold", "gruff", "annoyed", "firm", "irritated", "barking", "outraged",
              "determined", "menacing", "threatening"],
    "surprised": ["alarmed", "panicked", "amazed", "surprised", "awed", "shocked", "terrified", "astonished", "scared", "startled",
                  "horrified", "impressed", "screaming"],
    "sad": ["sighs", "grave", "pained", "sad", "pleading", "tearful", "mournful", "sorrowful", "tired", "weary", "broken", "grieving"],
    "worried": ["nervous", "worried", "hesitant", "sheepish", "confused", "puzzled", "anxious", "uneasy", "nervous laugh", "shy",
                "rising panic", "groggy"],
    "skeptic": ["dry", "deadpan", "suspicious", "skeptical", "wry", "dismissive", "sarcastic", "unimpressed", "matter-of-fact"],
}
TERS = {t: d for d, ls in ETIKET.items() for t in ls}
# Önemli sahneler (kalıp → duygu). Konuşan: Konstantin (25-26), Giustiniani (26), Fatih (12), Nihat (11, 14),
# Hikmet (1, 13), Tolga (31o).
ELLE = [
    (r"^D25_K_", "sad"), (r"^D26_K_HOLD_", "sad"), (r"^D26_K_LAST$", "angry"),
    (r"^D26_G_(HURT|JOLT|LIGHTER_BACK|WOUND_TAPE)", "sad"), (r"^D26_G_WOUND_COLOGNE", "angry"),
    (r"^D26_G_(WAVE|STAY|LAST_WAVE|BREACH|DUEL|LADDER|GUN$)", "angry"), (r"^D26_G_REPELLED_1", "happy"),
    (r"^D26_G_DUCK", "surprised"), (r"^D26_G_NOTRUST", "skeptic"),
    (r"^D12_END_12_1_1$", "happy"), (r"^D12_END_12_2_", "happy"), (r"^D12_END_12_3_", "skeptic"), (r"^D12_END_12_4_3", "happy"),
    (r"^D12_END_12_5_3", "happy"),
    (r"^D11_N_(ARREST|01|03)", "angry"), (r"^D11_N_CANT_HELP", "worried"), (r"^D11_N_CUFF", "sad"),
    (r"^D14_N_01$", "worried"), (r"^D14_N_(RESIGN_1|SICIL_31O)", "sad"), (r"^D14_N_(FORGE|RESIGN_2|4$|NN_4)", "happy"),
    (r"^D13_H3_(STAY|MISSED|FAIL)", "sad"), (r"^D13_H3_OPEN", "happy"), (r"^D13_H_02$", "happy"),
    (r"^D1_H_0[146]", "happy"), (r"^D1_H_10", "skeptic"),
    (r"^D31O_T_(01|02|END|STONE|TOP|BEAM_CREAK|06)", "sad"),
]
inline = json.load(open(os.path.join(K, "docs", "voice", "INLINE.json")))
vm = list(csv.DictReader(open(os.path.join(K, "docs", "voice", "VOICE_MAP.csv"), encoding="utf-8")))
anahtarlar = [r[0] for r in csv.reader(open(os.path.join(K, "i18n", "strings.csv"), encoding="utf-8"))][1:]
tablo = {}
kaynak = {"elle": 0, "ton_elle": 0, "inline": 0}


def etiket_duygu(s):
    for t in re.findall(r"\[([^\]]+)\]", s):
        t = t.strip().lower()
        if t in TERS:
            return TERS[t]
    return ""


for k, v in inline.items():
    if k.startswith("_"):
        continue
    d = etiket_duygu(v.get("tr", "") if isinstance(v, dict) else str(v))
    if d:
        tablo[k] = d; kaynak["inline"] += 1
for r in vm:
    if r.get("ton_elle") == "1":
        d = etiket_duygu(r["ton"])
        if d:
            tablo[r["anahtar"]] = d; kaynak["ton_elle"] += 1
for k in anahtarlar:
    for kal, d in ELLE:
        if re.search(kal, k):
            tablo[k] = d; kaynak["elle"] += 1
            break
sat = ['\t"%s": "%s",' % (k, tablo[k]) for k in sorted(tablo)]
yaz = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "yuz_duygu_sablon.gd")).read()
yaz = yaz.replace("#SATIRLAR#", "\n".join(sat))
open(os.path.join(K, "scripts", "npc", "yuz_duygu.gd"), "w").write(yaz)
print("DUYGU satir=%d %s" % (len(tablo), kaynak))
