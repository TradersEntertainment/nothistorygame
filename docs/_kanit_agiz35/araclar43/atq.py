import json,struct,io,sys
from PIL import Image
SP='/tmp/claude-0/s/980901168020/scratchpad/'
d=open(SP+'g/q_%s.glb'%sys.argv[1],'rb').read(); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); b=d[20+n+8:]
im=j['images'][-1]; bv=j['bufferViews'][im['bufferView']]; o=bv.get('byteOffset',0); I=Image.open(io.BytesIO(b[o:o+bv['byteLength']])).convert('RGB')
A=I.crop((0,0,660*I.width//1024,310*I.height//512)).resize((2240,400)); K=Image.open(SP+'x.png'); W=Image.new('RGB',(2240,400+K.height)); W.paste(A,(0,0)); W.paste(K,(0,400)); W.save(SP+'x2.png')
