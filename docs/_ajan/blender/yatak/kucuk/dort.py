import sys; from PIL import Image
c=Image.new('RGB',(1800,1012))
for i,k in enumerate(sys.argv[1:5]): im=Image.open(f'/root/is/on/{k}.png' if '/' not in k else k).convert('RGB'); c.paste(im.resize((900,506)),((i%2)*900,(i//2)*506))
c.save('/root/is/on/cc.png')
