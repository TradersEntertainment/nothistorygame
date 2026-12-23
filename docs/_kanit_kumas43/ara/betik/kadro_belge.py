# bütün değişen modeller: satır başına bir model; önce 6 kare (duruş ön, 3/4, yan; adım ön, 3/4, yan) | sonra 6 kare
import os; from PIL import Image,ImageDraw,ImageFont
S='/tmp/claude-0/s/986356826775/scratchpad/'; C='/home/user/nothistorygame/docs/_kanit_kumas43/kadro/'; os.makedirs(C,exist_ok=True)
ad=open(S+'k/degisen.txt').read().split(); K=[('dur3',0),('dur3',45),('dur3',90),('yuru11',0),('yuru11',45),('yuru11',90)]; g,h=150,232; n=10
f=ImageFont.load_default(15); eksik=[]
for p in range(0,len(ad),n):
    L=ad[p:p+n]; o=Image.new('RGB',(g*12+12,(h+20)*len(L)),(240,240,240)); d=ImageDraw.Draw(o)
    for j,a in enumerate(L):
        d.text((4,j*(h+20)+2),a+'   ÖNCE: duruş ön, çapraz, yan; adım ön, çapraz, yan',fill=(0,0,0),font=f); d.text((g*6+16,j*(h+20)+2),'SONRA',fill=(0,0,0),font=f)
        for e in (0,1):
            for i,(k,y) in enumerate(K):
                q=S+'kadro%d/%s_%s_y%d_k%d.png'%(e,a,k,y,e)
                if not os.path.exists(q): eksik.append(q); continue
                im=Image.open(q).convert('RGB'); w0,h0=im.size; im=im.crop((10,int(h0*.02),w0-10,int(h0*.98))).resize((g,h)); o.paste(im,(i*g+e*(g*6+12),j*(h+20)+20))
    o.save(C+'kadro_%02d.jpg'%(p//n+1),quality=80)
print(len(ad),'model, eksik',len(eksik),eksik[:3]); print(sum(os.path.getsize(C+x) for x in os.listdir(C))//1024,'KB')
