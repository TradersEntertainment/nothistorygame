import json
L=[l for l in open('/root/.claude/projects/-home-user-nothistorygame/de21c5dd-5a3e-50f2-8c15-89ddd5f91c66.jsonl') if 'yarı inik kepengin' in l]
for l in L[::-1]:
    j=json.loads(l)
    for c in j.get('message',{}).get('content',[]):
        if isinstance(c,dict) and c.get('type')=='tool_use' and 'yarı inik kepengin' in c['input'].get('command',''):
            k=c['input']['command']; a=k.index("<<'E'\n")+6; b=k.index("\nE\n",a); s=k[a:b]
            s=s.replace("				if (ic > 0.0) c = mix","			if (ic > 0.0) c = mix",1).replace("""				if (ic > 0.0) {
					vec3 gk""","""			if (ic > 0.0) {
				vec3 gk""",1).replace("					vec3 kpn","				vec3 kpn",1).replace("					c = mix(c, mix(gk","				c = mix(c, mix(gk",1).replace("				}\n\"\"\")","			}\n\"\"\")",1)
            open('yama.py','w').write(s); print(len(s)); raise SystemExit