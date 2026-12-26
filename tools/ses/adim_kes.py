# adim_kes.py : ham yuruyus kaydini (D:/oyun_gecici/efekt_ham/<zemin>_[ab].wav) tek tek adimlara boler, seviyeyi esitler, en iyi 8'ini adim/<zemin>_N.wav yazar
import wave,numpy as np,glob,os,json,sys
sr=44100; H="D:/oyun_gecici/efekt_ham/"; C="C:/oyun/ses/adim/"; os.makedirs(C,exist_ok=True)
# hedef: kulak agirlikli (A) seviye; kum ve su dogal olarak uzun ve parlak, biraz daha kisik
HEDEF={"kum":-28.,"su":-26.,"moloz":-27.,"cim":-25.,"camur":-26.,"hali":-31.}; UST={"kum":7000,"cim":7500,"su":11000,"moloz":9000}
def oku(p):
    w=wave.open(p); x=np.frombuffer(w.readframes(w.getnframes()),"<i2").reshape(-1,w.getnchannels()).mean(1)/32768; return x.astype(np.float64)
def agir(x):
    n=len(x); f=np.fft.rfftfreq(n,1/sr)+1e-3; A=(12194**2*f**4)/((f**2+20.6**2)*np.sqrt((f**2+107.7**2)*(f**2+737.9**2))*(f**2+12194**2)); return np.fft.irfft(np.fft.rfft(x)*A*1.2589,n)
def suz(x,alt,ust):      # yumusak bant: ugultuyu ve tiz ucu alir
    n=len(x); f=np.fft.rfftfreq(n,1/sr); g=1/(1+(alt/np.maximum(f,1))**6)/(1+(f/ust)**6); return np.fft.irfft(np.fft.rfft(x)*g,n)
for z in sorted({os.path.basename(p)[:-6] for p in glob.glob(H+"*.wav")} if len(sys.argv)<2 else sys.argv[1:]):
    ad=[]
    for p in sorted(glob.glob(H+z+"_[a-z].wav")):
        x=suz(oku(p),55,UST.get(z,8500)); e=np.sqrt(np.convolve(agir(x)**2,np.ones(882)/882,"same")); d=e[::441]; esik=max(np.percentile(d,92)*.30,np.percentile(d,20)*3)
        i=0; B=[]
        while i<len(d):
            if d[i]>esik and (not B or i-B[-1]>30): B.append(i)      # topuk+taban ayni adim: 0,3 sn icinde ikinci vurus yeni adim sayilmaz
            i+=1
        for a,b in zip(B,B[1:]+[len(d)]):
            s=max(0,a*441-int(.012*sr)); son=min((b*441-int(.05*sr)),s+int(.62*sr),len(x)); 
            if son-s<int(.2*sr): continue
            y=x[s:son].copy(); k=e[s:son]; m=k.max(); u=np.where(k>m*.035)[0]; y=y[:min(len(y),u[-1]+int(.06*sr))]      # sesi bitince kes
            n1=int(.004*sr); n2=min(len(y)//3,int(.09*sr)); y[:n1]*=np.linspace(0,1,n1); y[-n2:]*=np.cos(np.linspace(0,np.pi/2,n2))**2
            q=agir(y); L=20*np.log10(np.sqrt((np.sort(np.convolve(q**2,np.ones(2205)/2205,"same"))[-1]))+1e-9); ad.append((L,y,os.path.basename(p),round(a*.01,2)))
    if not ad: print(z,"ADIM YOK"); continue
    ort=np.median([a[0] for a in ad]); ad=[a for a in ad if abs(a[0]-ort)<9]; ad.sort(key=lambda a:abs(a[0]-ort)); ad=ad[:8]
    T=[]
    for i,(L,y,p,t) in enumerate(ad):
        g=10**((HEDEF.get(z,-30.)-L)/20); y=y*g; pk=np.abs(y).max(); y=y*min(1,.9/pk); T.append((round(len(y)/sr,2),round(float(np.abs(y).max()),2),round(20*np.log10(g),0)))
        with wave.open(f"{C}{z}_{i+1}.wav","wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((y*32767).astype("<i2").tobytes())
    print(z,len(ad),T)
