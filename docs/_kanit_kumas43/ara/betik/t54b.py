import sys,os; from PIL import Image
D='k/t54z/'; L=sorted(os.listdir(D)); a=int(sys.argv[1]); n=int(sys.argv[2]); L=L[a:a+n]; C=7
im=[Image.open(D+f) for f in L]; w=max(i.width for i in im)+4; h=max(i.height for i in im)+6; o=Image.new('RGB',(C*w,-(-len(im)//C)*h),(90,90,90))
for q,i in enumerate(im): o.paste(i,(q%C*w,q//C*h))
o.save('k/t54b.png'); print(len(L),o.size,L)
