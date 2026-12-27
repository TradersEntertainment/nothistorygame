import subprocess,imageio_ffmpeg
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageEnhance
FF=imageio_ffmpeg.get_ffmpeg_exe(); K='C:/oyun/fragman/'
subprocess.run([FF,'-v','error','-y','-ss','8.6','-i',K+'kayit/ordu.avi','-frames:v','1',K+'kart_zemin.png'])
z=Image.open(K+'kart_zemin.png').convert('RGB').filter(ImageFilter.GaussianBlur(7)); z=ImageEnhance.Brightness(z).enhance(0.55)
g=Image.new('L',z.size,0); d=ImageDraw.Draw(g); d.ellipse((160,200,1760,900),fill=150); g=g.filter(ImageFilter.GaussianBlur(160))
z=Image.composite(Image.new('RGB',z.size,(8,8,20)),z,g)
F='C:/oyun/f2r/assets/fonts/'; b=ImageFont.truetype(F+'title.ttf',150); k=ImageFont.truetype(F+'ui_bold.ttf',54)
d=ImageDraw.Draw(z)
def orta(y,t,f,r,ko=10):
    w=d.textlength(t,font=f); x=(1920-w)/2
    s=Image.new('RGBA',z.size,(0,0,0,0)); sd=ImageDraw.Draw(s); sd.text((x+6,y+9),t,font=f,fill=(0,0,0,190)); s=s.filter(ImageFilter.GaussianBlur(7)); z.paste(s,(0,0),s)
    ImageDraw.Draw(z).text((x,y),t,font=f,fill=r,stroke_width=ko,stroke_fill=(16,14,22))
orta(300,'Gerçek Tarih',b,(246,214,92)); orta(470,'Bu Değil',b,(246,214,92)); orta(700,'Tarih böyle değildi. Artık böyle.',k,(240,236,226),5)
z.save(K+'kart.png'); print(z.size)
