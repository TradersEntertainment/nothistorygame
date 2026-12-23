from dizim import *; from PIL import Image,ImageDraw
import sys
def ciz(ev,yol,cx,cz,yari,cik,ek=None):
    n=1000; g=np.linspace(-yari,yari,n); X,Z=np.meshgrid(cx+g,cz+g); v=h(np.clip(X,641,1259),np.clip(Z,-899,-401)); im=np.zeros((n,n,3)); im[:]=(150,165,110); im+= (np.clip(v,0,20)*3)[...,None]*.6
    im[v<=0]=(90,130,160); im[(v>0)&(v%1<.06*(yari/60))]*=.8; I=Image.fromarray(np.clip(im,0,255).astype(np.uint8)); d=ImageDraw.Draw(I); q=lambda p:((p[0]-cx+yari)/(2*yari)*n,(p[1]-cz+yari)/(2*yari)*n)
    for L,e in yol: d.line([q(p) for p in L],fill=(200,175,130),width=max(1,int(e/(2*yari)*n)))
    for i,e in enumerate(ev):
        d.polygon([q(p) for p in dort(*e[1:4],P[e[0]])],fill=(200,90,60) if e[4] else (170,110,80),outline=(40,20,10)); a=dun(*e[1:4],0,0); b=dun(*e[1:4],0,5.5); d.line([q(a),q(b)],fill=(255,255,255)); d.text(q(a),str(i),fill='black')
    d.polygon([q(p) for p in MES],outline=(255,255,255)); r=6/(2*yari)*n; c=q(F); d.ellipse([c[0]-r,c[1]-r,c[0]+r,c[1]+r],outline=(255,0,0))
    if ek: ek(d,q)
    I.save(cik)
if __name__=='__main__':
    ev=json.load(open('ev.json')); ciz(ev,YOL,1000,-690,170,'plan.png'); ciz(ev,YOL,1015,-665,60,'plan_c.png')
