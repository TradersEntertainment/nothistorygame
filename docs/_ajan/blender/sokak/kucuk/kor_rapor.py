# el8.py <A kimliği> <B kimliği> <çıktı.md> <başlık dosyası> : jsonl'deki iki raporu md'ye yazar
import json,sys
R={}
for l in open("<OTURUM_KAYDI>.jsonl"):
    for ad in sys.argv[1:3]:
        if '<agent-message from=\\"'+ad in l:
            def gez(o):
                if isinstance(o,str):
                    if '<agent-message from="'+ad in o: return o
                elif isinstance(o,(dict,list)):
                    for v in (o.values() if isinstance(o,dict) else o):
                        r=gez(v)
                        if r: return r
            m=gez(json.loads(l))
            if m:
                t=m[m.index('<agent-message from="'+ad):]; t=t[:t.index("</agent-message>")]; t=t.split("The report follows:\n",1)[1]
                R[ad]="\n".join(q[2:] if q.startswith("  ") else q for q in t.splitlines()).strip()
A,B=[R[k] for k in sys.argv[1:3]]; open(sys.argv[3],"w").write(open(sys.argv[4]).read()+"\n# Eleştirmen A\n\n"+A+"\n\n# Eleştirmen B\n\n"+B+"\n"); print(len(A),len(B))
