import json,sys
# puan_al.py <jsonl> <cikti.json>: eleştirmenin son puan dizisini transkriptten al
son=None
def gez(o):
    global son
    if isinstance(o,str):
        if '"kod"' in o and '"kayma"' in o and '[' in o:
            try: a=json.loads(o[o.index('['):o.rindex(']')+1]); son=a if len(a)>3 else son
            except Exception: pass
    elif isinstance(o,dict): [gez(v) for v in o.values()]
    elif isinstance(o,list): [gez(v) for v in o]
for l in open(sys.argv[1]):
    try: gez(json.loads(l))
    except Exception: pass
json.dump(son,open(sys.argv[2],'w'),ensure_ascii=False,indent=1); print(len(son or []))
