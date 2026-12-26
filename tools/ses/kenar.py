# kenar.py : dinle.jsonl'den yanlis okunan ya da siniri kaymis (komsu sozun ucu giren / kendi ucu kesilen) sozleri bulur -> supheli.json
import json,difflib,sys,re; sys.path.insert(0,"C:/oyun/ses"); import dinle as D
def duz(t):
    t=re.sub(r"\b([zp]) ?(\d+)",r"\1e \2",t.lower()); s="".join(D.sade(t)); return s
def kusur(o,metin,duyulan):
    a,b=duz(metin),duz(duyulan); q=[]
    if not a: return ""
    B=[m for m in difflib.SequenceMatcher(None,a,b,autojunk=False).get_matching_blocks() if m.size>=min(3,len(a))]
    if not B: return "hic"
    i,s=B[0],B[-1]; ka,kb=len(a)-s.a-s.size,len(b)-s.b-s.size
    if i.b-i.a>=4: q.append("basta fazla")
    if i.a-i.b>=4: q.append("bas eksik")
    if kb-ka>=4: q.append("sonda fazla")
    if ka-kb>=4: q.append("son eksik")
    if D.benzer([a],[b])<.9 and len(a)>8: q.append("yanlis")
    return "+".join(q)
def tara():
    R={}; S=[]
    for l in open("C:/oyun/ses/dinle.jsonl",encoding="utf-8"):
        r=json.loads(l)
        if "o" in r: R[r["k"]]=r
    for k,r in R.items():
        q=kusur(r["o"],r["metin"],r["duyulan"])
        if q: S.append((k,q,r["o"],r["metin"],r["duyulan"]))
    json.dump(S,open("C:/oyun/ses/supheli.json","w",encoding="utf-8"),ensure_ascii=False,indent=0); print(len(R),"dinlenmis,",len(S),"supheli"); return S
if __name__=="__main__":
    for s in tara()[:int(sys.argv[1]) if len(sys.argv)>1 else 60]: print(s[0],"|",s[1],s[2],"|",s[3][:100],"|",s[4][:90])
