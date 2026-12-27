# yeni.glb'yi oyuna koyar: model + doku + katalog + olcu + goz satirlari (yalniz fatih)
import sys,os,json,shutil; sys.path.insert(0,'C:/oyun/ot/tests/_cevre/kadro_arac'); sys.path.insert(0,'C:/oyun/arac/donem1815'); from kisi_atlas import *
KD='C:/oyun/f2r/assets/models/g/kadro/'; T='C:/oyun/ot/tools/yuz/'; g='D:/oyun_gecici/FATIH/yeni.glb'
m=yukle('fatih',g); P,I=m['P'],m['I']; V=P[I[:24030]]
def yuzey(y,z):
    """onden bakista (y,z) noktasinda en ondeki yuzeyin x'i"""
    a,b,c=V[:,0],V[:,1],V[:,2]; d=(b[:,1]-a[:,1])*(c[:,2]-a[:,2])-(b[:,2]-a[:,2])*(c[:,1]-a[:,1]); d=np.where(abs(d)<1e-14,1e-14,d); u=((y-a[:,1])*(c[:,2]-a[:,2])-(z-a[:,2])*(c[:,1]-a[:,1]))/d; v=((b[:,1]-a[:,1])*(z-a[:,2])-(b[:,2]-a[:,2])*(y-a[:,1]))/d; k=(u>=0)&(v>=0)&(u+v<=1); return float((a[:,0]+u*(b[:,0]-a[:,0])+v*(c[:,0]-a[:,0]))[k].max())
ZC=.0004; r5=lambda *p:[round(float(x),5) for x in p]; n=lambda y,z:r5(yuzey(y,z),y,z)
goz=[n(.8872,ZC+.0190),n(.8872,ZC-.0190)]; agiz=[n(.8444,ZC+.0097),n(.8444,ZC),n(.8444,ZC-.0097)]; kas=[n(.8976,ZC+.0215),n(.8976,ZC-.0215)]; print(goz,agiz,kas)
if '--yaz' in sys.argv:
    shutil.copy2(g[:-4]+'_ag.glb',KD+'fatih.glb'); shutil.copy2('D:/oyun_gecici/FATIH/ag_doku.png',KD+'fatih_agiz35.png'); shutil.copy2(g[:-4]+'_Color.jpg',KD+'fatih_Color.jpg')
    f=KD+'kadro_katalog.json'; h=open(f,'rb').read().decode(); i=h.index('"fatih"'); j=h.index('"bayt"',i); k=j+6
    while not h[k].isdigit(): k+=1
    e=k
    while h[e].isdigit(): e+=1
    h=h[:k]+str(os.path.getsize(KD+'fatih.glb'))+h[e:]; json.loads(h); open(f,'wb').write(h.encode())
    o=json.load(open(T+'olcu.json',encoding='utf8')); y=o['fatih']; y.update(goz3=goz,agiz3=agiz,kas3=kas,ipd=.038,agiz_yar=.01097,burun_agiz=.0166); open(T+'olcu.json','w',encoding='utf8',newline='\n').write(json.dumps(o,ensure_ascii=False,indent=1,sort_keys=True))
    z=json.load(open(T+'goz.json',encoding='utf8')); q=.0088/.038; z['fatih']={'ipd':.038,'goz':[{'m3':goz[0],'b':[round(-q,4),.008,round(q,4),-.050,.086,.054],'hata':0.0,'puan':30.0},{'m3':goz[1],'b':[round(-q,4),-.050,round(q,4),.008,.086,.054],'hata':0.0,'puan':30.0}],'elle':True}; open(T+'goz.json','w',encoding='utf8',newline='\r\n').write(json.dumps(z,ensure_ascii=False,indent=0))
    print('konuldu',os.path.getsize(KD+'fatih.glb'))
