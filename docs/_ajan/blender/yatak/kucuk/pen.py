import sys; from PIL import Image
k=sys.argv[1]
a=Image.open(k+'/3_pencere.jpg').crop((620,190,960,690)).resize((1020,1500),3).crop((0,0,1020,1400)); b=Image.open(k+'/7_yatak.jpg').crop((1070,140,1370,400)).resize((900,780),3); c=Image.new('RGB',(1930,1400)); c.paste(a,(0,0)); c.paste(b,(1030,0)); c.save('/root/is/on/cc.png')
