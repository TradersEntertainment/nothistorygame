#!/usr/bin/env python3
"""anlik.py <a|b|c>: çalışma ağacının sınama kopyası (/scratchpad/dal_<x>). Kod kopyalanır, varlık ve içe aktarma katı bağdır."""
import os, sys, shutil, time
KOK='/home/user/nothistorygame'; H='/tmp/claude-0/s/977169568003/scratchpad/dal_'+{'a':'a','b':'b','c':'c'}[sys.argv[1]]
t=time.time(); n=[0,0,0]
def esitle(alt, bag, haric=()):
    kaynak=os.path.join(KOK,alt); hedef=os.path.join(H,alt); var=set()
    for d,dd,ff in os.walk(kaynak):
        dd[:]=[x for x in dd if os.path.join(d,x) not in haric]
        g=os.path.join(hedef,os.path.relpath(d,kaynak)); os.makedirs(g,exist_ok=True)
        for f in ff:
            a=os.path.join(d,f); b=os.path.join(g,f); var.add(os.path.normpath(b)); s=os.stat(a)
            if os.path.exists(b):
                r=os.stat(b)
                if r.st_ino==s.st_ino or (not bag and r.st_size==s.st_size and r.st_mtime_ns==s.st_mtime_ns): continue
                os.unlink(b)
            if bag: os.link(a,b); n[0]+=1
            else: shutil.copy2(a,b); n[1]+=1
    for d,dd,ff in os.walk(hedef):
        for f in ff:
            b=os.path.normpath(os.path.join(d,f))
            if b not in var: os.unlink(b); n[2]+=1
os.makedirs(H,exist_ok=True)
esitle('assets',True); esitle('.godot/imported',True)
for x in ('scripts','tests','scenes','i18n','tools'): esitle(x,False)
esitle('docs/_kanit_semt/s1',False,{KOK+'/docs/_kanit_semt/s1/girdi',KOK+'/docs/_kanit_semt/s1/kare'})
for f in ('project.godot','VERSION','icon.svg','icon.svg.import'): shutil.copy2(KOK+'/'+f,H+'/'+f)
for f in ('global_script_class_cache.cfg','uid_cache.bin','scene_groups_cache.cfg'):
    shutil.copy2(KOK+'/.godot/'+f,H+'/.godot/'+f)
open(H+'/docs/.gdignore','w').close()
print('ANLIK',H,'bag=%d kopya=%d silinen=%d sure=%.1f'%(*n,time.time()-t))
