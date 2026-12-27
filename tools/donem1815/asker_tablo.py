# asker_tablo.py: ORTAK PARCA. Donem askeri = TEK SATIR. Uretim: bash C:/oyun/arac/donem1815/asker.sh <ad> [--koy]
#   govde   : kadrodaki asil kisi (iskelet, klip, yuz kemikleri, eller ondan; dosyasina dokunulmaz)
#   baslik  : tur sako_kilif | ... ; ponpon rengi        palto/pantolon/ayakkabi : renk, golge rengi, camur (0-1)
#   donanim : sirali liste; her ad donanim.py'de bir islev (capraz, canta, fiseklik, kilic, matara)
#   yuz     : kadrodaki baska kisinin basi takilir (yuz_ayar: cene (alt dudaktan cene ucuna uzaklik; uzun cenede buyur), buyut, kay, doy, renk; kes = alt dudaktan su kadar asagisi atilir, ense = ensede donorun yakasi su yukseklige dek atilir, bogaz = donorun bogazi yoksa govdenin kendi bogazi su yukseklige dek kalir, ense_ust = govdenin kendi ensesi su yukseklige dek (daha iceride) kalir, sert = 1: ensede ten renkli parca da atilir, tirasli = 1: cene ucundaki koyu yaka kirpintisi atilir, yan = cene kosesinin gerisinde donorun boynu su yukseklige dek atilir, sapka = 1: donorun yesile calan koyu sapka artigi atilir); yoksa govdenin kendi yuzu
#   serit   : paltoya boyanan biye/sirma [dict(yer=manset|on|yaka|etek, renk, en, x|y|alt, nakis)]      etek_y, paca_y : palto ve paca siniri (m; cizme icin paca_y buyur)
#   klip    : (asil kisi, [klipler]) savas klipleri govdede yoksa oradan tasinir (klip.py)
#   biyik   : 1 = asli, <1 uclari kisalir                tarif, rol, beden: kadro_katalog.json kaydi (beden='asker': oyunda asker eni ve boyu)
ASKER={
 'fr_piyade': dict(govde='fesli_efendi',
    baslik=dict(tur='sako_kilif',ponpon='a8281f'),
    palto=dict(renk='7b828a',koyu='292d35',islak=.35,camur=.55), pantolon=dict(renk='b3a88f',koyu='4a4234',camur=.95), ayakkabi=dict(renk='2a2420',koyu='0c0a09',camur=.9), gomlek=dict(renk='bdb6a6',koyu='5a5446'), dugme='b98a3c',
    donanim=['fiseklik','kilic','canta'], biyik=1, klip=('leon',['fall','flee_01','hit_to_body_01','hurt','slash']),
    rol='asker', beden='asker', tarif='French line infantryman, Waterloo, 18 June 1815: grey-blue greatcoat, shako in black oilcloth cover with a red pompon, whitened buff cross belts, cartridge box, short sabre and bayonet scabbard, cowhide knapsack with a rolled blanket, muddy off-white trousers and black shoes, dark moustache'),
 'fr_topcu': dict(govde='fesli_efendi', yuz='latin_halk_2',
    baslik=dict(tur='sako_kilif',ponpon='a8281f',ek=dict(kab='kece',bant='yun_kirmizi',plaka='top')),
    palto=dict(renk='2f3750',koyu='0b0e18',islak=.30,camur=.50,serit=[dict(yer='manset',renk='8f2a23',en=.080),dict(yer='on',renk='8f2a23',en=.006,x=.020,tek=1)]), pantolon=dict(renk='323a50',koyu='0c0f18',camur=.95), ayakkabi=dict(renk='2a2420',koyu='0c0a09',camur=.9), gomlek=dict(renk='bdb6a6',koyu='5a5446'), dugme='b98a3c',
    donanim=['fiseklik','kilic','apolet'], klip=('leon',['fall','flee_01','hit_to_body_01','hurt','slash']),
    rol='asker', beden='asker', tarif='French foot artilleryman of a 12-pounder battery, Waterloo, 18 June 1815: dark blue coat with red cuffs, piping and epaulettes, black shako with red bands, crossed-cannon brass plate and red pompon, whitened buff cross belts, short sabre, no knapsack, muddy dark blue trousers'),
}
ASKER['fr_topcu2']=dict(ASKER['fr_topcu'],yuz='macar_elci',yuz_ayar=dict(kes=.028,ense=.028,bogaz=.030,yan=.007))
ASKER['fr_piyade2']=dict(ASKER['fr_piyade'],yuz='s1977_erkek',yuz_ayar=dict(cene=.044,ense=.028,sert=1),palto=dict(renk='8a8070',koyu='332c25',islak=.35,camur=.60),
    tarif='French line infantryman, Waterloo, 18 June 1815, second face: beige-grey greatcoat, shako in black oilcloth cover with a red pompon, whitened buff cross belts, cartridge box, short sabre, cowhide knapsack with a rolled blanket, muddy off-white trousers, dark brown hair and moustache')
ASKER['fr_piyade3']=dict(ASKER['fr_piyade'],yuz='biz_erkek4',yuz_ayar=dict(kes=.030,ense=.028,bogaz=.030,yan=.010,sert=1),palto=dict(renk='6e7681',koyu='242830',islak=.40,camur=.50),
    tarif='French line infantryman, Waterloo, 18 June 1815, third face: young conscript with a few days of beard, dark grey-blue greatcoat, shako in black oilcloth cover with a red pompon, whitened buff cross belts, cartridge box, short sabre, cowhide knapsack with a rolled blanket, muddy off-white trousers')
ASKER['fr_cavus']=dict(ASKER['fr_piyade'],yuz='servis_soforu',donanim=['fiseklik','kilic','kol_serit','canta'],tarif='French line infantry sergeant, Waterloo, 18 June 1815: grey-blue greatcoat with a gold rank stripe on each sleeve, shako in black oilcloth cover, whitened buff cross belts, short sabre, cowhide knapsack, older face with a dark moustache')
ASKER['fr_subay']=dict(govde='fesli_efendi', yuz='latin_kaptan_v', yuz_ayar=dict(cene=.042,ense=.026,sert=1), baslik=dict(tur='iki_kose'),
    palto=dict(renk='272f49',koyu='090c16',islak=.15,camur=.25,serit=[dict(yer='on',renk='b98c36',en=.046,x=.040,nakis=1),dict(yer='manset',renk='c99a3a',en=.085,nakis=1),dict(yer='yaka',renk='b98c36',alt=1.452,nakis=1),dict(yer='etek',renk='c99a3a',en=.034,y=.468,nakis=1)]), pantolon=dict(renk='c4bcab',koyu='565044',camur=.35), paca_y=.40, ayakkabi=dict(renk='1d1a18',koyu='070606',camur=.55), gomlek=dict(renk='ddd8cc',koyu='6a6456'), dugme='d6a847',
    donanim=['kordon','kusak',('kilic',{'kayis':False}),('apolet',{'mal':'altin_serit','uzun':.060})], klip=('leon',['fall','flee_01','hit_to_body_01','hurt','slash']),
    rol='lider', beden='asker', tarif='Marshal of the French Empire (Soult), Waterloo, 18 June 1815: black bicorne worn fore and aft with gold lace, white feather edging and tricolour cockade, dark blue coat with gold oak-leaf embroidery, gold epaulettes, red sash, gold waist sash, white breeches and tall black boots; clean-shaven, dark hair, about 46')
ASKER['fr_subay1']=dict(ASKER['fr_subay'],yuz='ceneviz_tuccar',yuz_ayar=dict(cene=.046,ense=.028,sert=1,sapka=1,yaka=.036,buyut=.94),baslik=dict(tur='iki_kose',ek=dict(tuy=False)),
    palto=dict(renk='272f49',koyu='090c16',islak=.20,camur=.40,serit=[dict(yer='on',renk='8f2a23',en=.007,x=.020,tek=1),dict(yer='manset',renk='8f2a23',en=.085),dict(yer='yaka',renk='b98c36',alt=1.462,nakis=1)]),
    donanim=['kusak',('kilic',{'kayis':False}),('apolet',{'mal':'altin_serit','uzun':.060})],
    tarif='General of artillery of the Imperial Guard (Drouot), Waterloo, 18 June 1815: plain black bicorne with gold lace and cockade worn fore and aft, dark blue coat with red cuffs and piping, gold epaulettes and waist sash, white breeches, tall black boots; clean-shaven, about 41')
