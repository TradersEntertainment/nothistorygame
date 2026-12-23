#!/usr/bin/env python3
"""tazele.py <ad>: yardımcının çalışma kopyası S/<ad>. Kod son KAYITTAN (git HEAD) gelir; kopyanın .kendi dosyasındaki yollara
(yardımcının kendi dosyaları) dokunulmaz. Varlık ve içe aktarma sert bağdır: assets/ altında dosya DEĞİŞTİRME."""
import os, sys, shutil, subprocess, time, tempfile
KOK='/home/user/nothistorygame'; S='/tmp/claude-0/s/977169568003/scratchpad'; H=f'{S}/{sys.argv[1]}'; t=time.time()
os.makedirs(H,exist_ok=True); kendi=set()
if os.path.exists(H+'/.kendi'): kendi={x.strip() for x in open(H+'/.kendi') if x.strip()}
KOD=['scripts','tests','scenes','i18n','tools','docs/_kanit_semt/s1/kamera.json','docs/_kanit_semt/s1/semt_carp_once.zst','project.godot','VERSION','icon.svg','icon.svg.import']
g=tempfile.mkdtemp(dir=S,prefix='head_')
p=subprocess.Popen(['git','-C',KOK,'archive','HEAD',*KOD],stdout=subprocess.PIPE); subprocess.check_call(['tar','-x','-C',g],stdin=p.stdout); p.wait()
var=set(); n=0
for d,dd,ff in os.walk(g):
    for f in ff:
        a=os.path.join(d,f); r=os.path.relpath(a,g); var.add(r)
        if r in kendi: continue
        b=os.path.join(H,r); os.makedirs(os.path.dirname(b),exist_ok=True)
        if os.path.exists(b) and open(a,'rb').read()==open(b,'rb').read(): continue
        shutil.copyfile(a,b); n+=1
shutil.rmtree(g)
bag=0
for alt in ('assets','.godot/imported'):
    for d,dd,ff in os.walk(f'{KOK}/{alt}'):
        q=os.path.join(H,os.path.relpath(d,KOK)); os.makedirs(q,exist_ok=True)
        for f in ff:
            a=os.path.join(d,f); b=os.path.join(q,f)
            if os.path.exists(b):
                if os.stat(b).st_ino==os.stat(a).st_ino: continue
                os.unlink(b)
            os.link(a,b); bag+=1
for f in ('global_script_class_cache.cfg','uid_cache.bin','scene_groups_cache.cfg'):
    shutil.copy2(f'{KOK}/.godot/{f}',f'{H}/.godot/{f}')
open(H+'/docs/.gdignore','w').close()
print('TAZE',H,'kod=%d bag=%d sure=%.1f'%(n,bag,time.time()-t))
