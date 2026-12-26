# asker_bl.py -- <ad> : (Blender) tablo satirindaki baslik ve donanimi govdeye giydirir, donanim atlasi + govdenin kendi UV'sine golge pisirir
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *; from donanim import Giydir; from asker_tablo import ASKER
ad=sys.argv[sys.argv.index('--')+1]; G='D:/oyun_gecici/donem1815/'; t=ASKER[ad]; z=np.load(G+ad+'_govde.npz'); m=Model(ad); B=float(z['birim']); g=Giydir(m,z)
getattr(g,t['baslik']['tur'])(**t['baslik'].get('ek',{}))
for d in t['donanim']: d,k=(d,{}) if isinstance(d,str) else d; getattr(g,d)(**k)      # 'fiseklik' ya da ('apolet',{'mal':'altin_serit'})
m.bitir(G+ad+'_donanim.npz',(2048,768),engel=(z['V'],z['F']),kenar=.0022*B,yakin=.022*B,uzak=.28*B,ara=5,govde=dict(V=z['V'],F=z['F'],UV=z['UV'],en=1024,boy=1152,yakin=.030*B,uzak=.30*B))
