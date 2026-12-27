import re,json,subprocess
FF=open('C:/oyun/ses/ffmpeg_yol.txt').read().strip(); K='C:/oyun/fragman/kayit/'
L=open(K+'n_tasi.log',encoding='utf8',errors='replace').read(); a=int(re.search(r'FILM kare=(\d+) 09_sekme',L)[1])+450; n=180
subprocess.run([FF,'-v','error','-y','-ss','%.3f'%(a/30),'-t','%.3f'%(n/30),'-i',K+'n_tasi.avi','-c:v','libx264','-preset','veryfast','-crf','15','-pix_fmt','yuv420p','-c:a','aac','-b:a','256k',K+'z_sandalye.mp4'])
open(K+'z_sandalye.log','w').write('MONTAGE in seg=0 frame=0\nMONTAGE out seg=0 frame=%d\nMONTAGE done\n'%n)
B=0.65
def p(ad,bas,v=None,son=None,**k): return dict({'ad':ad,'bas':bas,'son':son if son else round(bas+v*B+.034,3)},**k)
def kes(w,x,y): return 'crop=%d:%d:%d:%d,scale=1920:1080:flags=lanczos'%(w,w*9//16,x,y)
S=False
P=[p('z_ordu',.3,son=2.9,ses=.8,alt=S,ac=.6,yaz='29 Mayıs 1453',yaz_t=.6,yaz_sn=2.0),
 p('z_otag',0,son=4.75),
 p('z_otag',4.72,son=7.9,ek=kes(1376,170,40),metin={'D12_T_KEY_B_NOBOOK':"Evet. 29 Mayıs'ta, Salı günü, sabah."}),
 p('y_top',3.0,3,alt=S,ek=kes(1420,0,140)), p('z_ok',1.9,3,alt=S,ek='eq=gamma=1.15'), p('z_ilk',.6,4,alt=S,ek=kes(1360,280,140)),
 p('y_kanca',.74,6), p('z_dokum',7.0,3,alt=S,ses=.8), p('y_kizak',.3,7), p('z_dron',0,10,ek=kes(1360,400,315)),
 p('z_yangin',7.4,3,alt=S,ses=.5), p('z_sarnic',2.4,4,alt=S,ses=0.0,ek='eq=gamma=1.2'), p('y_ucus',0,3,alt=S,ses=.0,ek=kes(1200,40,330)),
 dict(p('z_vlad',2.72,son=5.5,ek=kes(1200,300,300),yaz='Edirne, 1444',yaz_t=0.0,yaz_sn=2.3,yer=9),im='tema'),
 p('z_vlad',5.6,son=9.0,ek=kes(800,640,360)),
 p('z_hikmet',0,son=5.15,ek=kes(1200,480,330),yaz='İstanbul, 1977',yaz_t=.1,yaz_sn=2.4),
 p('z_buro2',.5,son=7.85,yaz='Zaman Bürosu',yaz_t=.1,yaz_sn=2.4),
 p('z_sandalye',1.55,son=4.7,alt=S,yaz='Waterloo, 1815',yaz_t=.1,yaz_sn=2.6,yer=9,ek=kes(1520,376,225)),
 dict(p('y_duello',2.0,4,alt=S),im='aksiyon'), p('z_ilk',4.6,2,alt=S,ek=kes(1360,280,140)), p('y_hucum',5.55,3,ek='eq=gamma=1.25:contrast=1.04'),
 p('y_sahi',.35,2,alt=S), p('y_duvar',.13,2,alt=S,ek='eq=gamma=1.15'), p('y_merdiven',2.0,3,alt=S,ek='eq=gamma=1.35:contrast=1.05'), p('z_ordu',4.0,2,alt=S), p('y_tufek',0,2,alt=S),
 {'im':'kart','kart':'C:/oyun/fragman/kart.png','son':3.9},
 dict(p('z_buro8',.5,son=9.15,kapat=.5),im='son2')]
json.dump({'crf':23,'azami':'2350k','muzik':[
 {'dosya':'countdown.mp3','t0':3.719,'t1':'plan:tema','db':-6,'gir':1.0,'cik':.5},
 {'dosya':'bureau.mp3','t0':'plan:tema','t1':'plan:aksiyon','db':-13,'cik':.3},
 {'dosya':'countdown.mp3','bas':83.409,'t0':'plan:aksiyon','t1':'plan:son2','db':-5,'gir':.02,'cik':1.2},
 {'dosya':'bureau.mp3','bas':20,'t0':'plan:son2','t1':'son','db':-15,'cik':.8}],'planlar':P},open('fragman3.json','w',encoding='utf8'),ensure_ascii=False,indent=0)
