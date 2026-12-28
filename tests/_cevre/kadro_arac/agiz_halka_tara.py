# kesim halkasinda govde kemigi payi olan yamali modeller (oyunda govde genisletmesi halkayi yaradan ayirir)
import sys,glob,os; sys.path.insert(0,'C:/oyun/ot/tests/_cevre/kadro_arac'); from kisi_atlas import *
for f in sorted(glob.glob('C:/oyun/f2r/assets/models/g/kadro/*.glb')):
    try: j,b=oku(f)
    except Exception as e: continue
    ex=j.get('extras',{}).get('agiz35')
    if not ex: continue
    a=j['meshes'][0]['primitives'][0]['attributes']; W=acc(j,b,a['WEIGHTS_0']).astype('f8'); W/=np.maximum(W.sum(1,keepdims=True),1e-9); J=acc(j,b,a['JOINTS_0']).astype(int); ad=[j['nodes'][k].get('name') for k in j['skins'][0]['joints']]
    bas=[k for k,n in enumerate(ad) if n in('Head','Jaw','Agiz_R','Agiz_L','Kas_R','Kas_L','Kapak_R','Kapak_L','DudakUst','DudakAlt') or 'Neck' in n]; n0=ex['eski_kose']; g=(W*~np.isin(J,bas)).sum(1); P=acc(j,b,a['POSITION'])
    print('%-14s halka %3d  govde payi en cok %.3f  >%%2 olan %d'%(os.path.basename(f)[:-4],len(P)-n0,g[n0:].max(),(g[n0:]>.02).sum()))
