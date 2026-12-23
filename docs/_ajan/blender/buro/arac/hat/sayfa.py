import sys; from PIL import Image
d,o,*k=sys.argv[1:]; k=k or ["oyuncu","giris","pencere","masa","dolap","geri"]; S=Image.new("RGB",(1600,450*((len(k)+1)//2)))
for i,q in enumerate(k): S.paste(Image.open(f"{d}/{q}.png").convert("RGB").resize((800,450),Image.LANCZOS),((i%2)*800,(i//2)*450))
S.save(o,quality=90)
