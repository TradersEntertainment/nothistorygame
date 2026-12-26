# sessiz.py <ad> <pencere ici bas> <son> : sozler arasindaki sessiz yerleri yazar (kesme noktasi icin)
import subprocess,sys,re,numpy as np,imageio_ffmpeg
FF=imageio_ffmpeg.get_ffmpeg_exe(); ad=sys.argv[1]; b,s=float(sys.argv[2]),float(sys.argv[3])
a=int(re.search(r'MONTAGE in seg=\d+ frame=(\d+)',open('C:/oyun/fragman/kayit/%s.log'%ad,encoding='utf-8',errors='replace').read())[1])/30
r=subprocess.run([FF,'-v','error','-ss',str(a+b),'-t',str(s-b),'-i','C:/oyun/fragman/kayit/%s.avi'%ad,'-af','highpass=f=180,lowpass=f=3500','-ac','1','-ar','16000','-f','s16le','-'],capture_output=True).stdout
x=np.frombuffer(r,'<i2')/32768.; h=800; e=np.sqrt((x[:len(x)//h*h].reshape(-1,h)**2).mean(1)); d=20*np.log10(e+1e-6)
print(ad,'0.1 sn adimla dB:'); 
for i in range(0,len(d),20): print('%6.2f '%(b+i*.05),' '.join('%3d'%v for v in d[i:i+20]))
