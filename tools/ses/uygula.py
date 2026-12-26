# uygula.py <tr|en> <kaynak klasor> <vizem.bin> : hazir sesleri oyuna koyar (f2r/assets + ice aktarilmis mp3str + dudak cizelgesi). Yedek gerekmez: eskileri git kaydinda
import sys,os,re,shutil,subprocess,glob
dil,kay,viz=sys.argv[1],sys.argv[2].rstrip("/")+"/",sys.argv[3]; F=f"C:/oyun/f2r/assets/audio/voice/{dil}/"; ES=8
def yeni_kayit(k):      # yeni soz: ice aktarma kaydi elle yazilir, butun oyunu yeniden ice aktarmak gerekmez
    import hashlib,secrets
    r=f"res://assets/audio/voice/{dil}/{k}.mp3"; d=f"res://.godot/imported/{k}.mp3-{hashlib.md5(r.encode()).hexdigest()}.mp3str"; uid="b"+"".join(secrets.choice("abcdefghijklmnopqrstuvwxy012345678") for _ in range(11))
    open(F+k+".mp3.import","w",encoding="utf-8",newline="\n").write(f'''[remap]

importer="mp3"
type="AudioStreamMP3"
uid="uid://{uid}"
path="{d}"

[deps]

source_file="{r}"
dest_files=["{d}"]

[params]

loop=false
loop_offset=0
bpm=0
beat_count=0
bar_beats=4
''')
K=[f[:-4] for f in sorted(os.listdir(kay)) if f.endswith(".mp3")]; L=[]; yok=[]
for k in K:
    i=F+k+".mp3.import"
    if not os.path.exists(i): yeni_kayit(k); yok.append(k)
    p=re.search(r'path="res://\.godot/imported/([^"]+)"',open(i,encoding="utf-8").read())[1]
    shutil.copyfile(kay+k+".mp3",F+k+".mp3"); L.append(F+k+".mp3|C:/oyun/h44/.godot/imported/"+p)
print("ses",len(L),"yeni kaydi yazilan",yok[:5]); open("C:/oyun/ses/gec/uygula.txt","w",encoding="utf-8",newline="\n").write("\n".join(L))
hedef=f"C:/oyun/f2r/assets/audio/voice/vizem_{dil}.res"
os.makedirs("C:/oyun/ses/gec/p",exist_ok=True); open("C:/oyun/ses/gec/p/project.godot","w").write('config_version=5\n[application]\nconfig/name="uygula"\n'); shutil.copyfile("C:/oyun/ses/uygula.gd","C:/oyun/ses/gec/p/uygula.gd")
r=subprocess.run(["C:/oyun/godot/Godot_v4.4.1-stable_win64_console.exe","--headless","--path","C:/oyun/ses/gec/p","-s","uygula.gd","--","C:/oyun/ses/gec/uygula.txt",viz,hedef],stdin=subprocess.DEVNULL,capture_output=True,timeout=900,env=dict(os.environ,APPDATA="D:\\oyun_gecici\\appdata\\ice_mini"))
print("\n".join(l for l in r.stdout.decode("utf-8","replace").splitlines() if "UYGULA" in l or "ERROR" in l)[-1500:])
