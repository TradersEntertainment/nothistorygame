#!/usr/bin/env python3
"""parca_ekle.py <dosya> <düzenli ifade>: çalışma ağacı ile dizin arasındaki farktan yalnız eşleşen parçaları (hunk) dizine alır"""
import re,subprocess,sys
f,r=sys.argv[1],re.compile(sys.argv[2])
d=subprocess.run(['git','diff','-U0','--',f],capture_output=True,text=True).stdout
h=re.split(r'(?m)^(?=@@ )',d); sec=[x for x in h[1:] if r.search(x.split('\n',1)[1])]
p=h[0]+''.join(sec); r2=subprocess.run(['git','apply','--cached','--unidiff-zero','-'],input=p,text=True,capture_output=True)
print(f,len(sec),'/',len(h)-1,r2.stderr[:300])
