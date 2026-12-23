import json,sys,os
S=os.environ['S']+'/juri/'; C=dict(c1=8.5,c2=8,c3=8,c4=7,c5=3); t=sys.argv[1]
for e,l in (('a',sys.argv[2]),('b',sys.argv[3])):
    p=[float(x) for x in l.split(',')]; k=json.load(open(S+f'{t}_{e}.json')); d={v:p[int(n[1:])-1] for n,v in k.items()}
    ka={x:round(d[x]-C[x],1) for x in C}; k4=[ka[x] for x in ('c1','c2','c3','c4')]; sira=min(d['c1'],d['c2'],d['c3'])>d['c4']>d['c5']; ay=max(k4)-min(k4); ort=sum(k4)/4
    print(e,'kayma',ka,'sıra',sira,'ayrışma',round(ay,1),'SAYILIR' if sira and ay<=0.8 else 'SAYILMAZ','ort',round(ort,2)); print('  ',{x:d[x] for x in ['giris','tunel','yuz','karsi','masa','osmanli','sorgu']})
