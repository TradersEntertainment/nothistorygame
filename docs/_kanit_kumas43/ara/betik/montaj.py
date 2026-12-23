# belge montajları: önce (üst) / sonra (alt)
import os,sys; from PIL import Image,ImageDraw,ImageFont
S='/tmp/claude-0/s/986356826775/scratchpad/'; C='/home/user/nothistorygame/docs/_kanit_kumas43/'
def yaz(o,x,y,t): ImageDraw.Draw(o).text((x+4,y+3),t,fill=(0,0,0),font=ImageFont.load_default(16))
def kirp(p,g,b=(.30,.10,.98,.99)):
    im=Image.open(p).convert('RGB'); w,h=im.size; return im.resize((g,int(g*h/w)))
def serit(ad,kip,ekl,ks,out,g=230,dik=(.0,1.0),yat=(.18,.82)):
    R=[]
    for ek in ekl:
        r=[]
        for i in ks:
            im=Image.open(S+'s_%s/%s_%s/tam_%02d.jpg'%(ek,kip,ad,i)).convert('RGB'); w,h=im.size; im=im.crop((int(w*yat[0]),int(h*dik[0]),int(w*yat[1]),int(h*dik[1]))); r.append(im.resize((g,int(g*im.size[1]/im.size[0]))))
        R.append(r)
    w,h=R[0][0].size; o=Image.new('RGB',(w*len(ks),h*len(ekl)+22*len(ekl)),(235,235,235))
    for j,r in enumerate(R):
        yaz(o,0,j*(h+22),('ÖNCE' if ekl[j].endswith('0') else 'SONRA')+'  %s %s'%(ad,kip))
        for i,im in enumerate(r): o.paste(im,(i*w,j*(h+22)+22))
    o.save(C+out,quality=86); print(out,o.size)
if __name__=='__main__':
    serit('fatih','kalkis',('ka0','ka1'),range(0,60,5),'fatih_kalkis60.jpg',160,(.30,1.),(.2,.8))
