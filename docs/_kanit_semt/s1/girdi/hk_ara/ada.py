import sys;sys.path.insert(0,'/root/is/w23/semt/hk_ara')
from say import *
for hx in range(-10,2):
  for hz in range(1,9):
    mx=(hx+.5+(H(hx+71,hz-13)-.5)*.4)*420; mz=(hz+.5+(H(hx-29,hz+57)-.5)*.4)*420
    if not ic((mx,mz),P['R_YARIMADA']): continue
    ly=uz((mx,mz),P['R_LYKOS'])
    ba=max(0,min(1,(-mx-1500)/3000))
    if H(hx,hz)>.1+.32*ba+(.25 if ly<300 else 0): continue
    rad=75+50*H(hx+5,hz+9)
    print(round(mx),round(mz),'r%d'%rad,mah((mx,mz)))
A={'tekfur':(-3335,2827),'anemas':(-3170,3360),'blakhernai_kilise':(-3170,3220),'aetios':(-3420,1880),'kaligaria':(-2980,2760),'ayvansaray_isk':(-3050,3300),'petra_man':(-3100,3050),'kynegion':(-3200,3060),'khora':(-3444,2516),'pammakaristos':(-2831,2338),'havariyun':(-2540,1210),'pantokrator':(-2024,1414),'pantepoptes':(-2075,1670),'gul':(-2134,2126),'aspar':(-2705,1915),'vefa':(-1571,880),'polyeuktos':(-2285,801),'lips':(-2957,1013),'kalenderhane':(-1880,560),
'yahudi':(-1193,957),'iskele':(-1025,900),'venedik':(-857,935),'balik':(-731,913),'pisa_amalfi':(-605,840),'neorion':(-479,801),'ceneviz':(-353,760),'eugenios':(-150,790),'petrion_kapi':(-2520,2046),'fener_kapi':(-2478,2213)}
for k,p in A.items(): print(k,p,'dunya(%d,%d)'%(p[0]*.35,-p[1]*.35),mah(p)[:2] if ic(p,P['R_YARIMADA']) else 'DISARI','halic surune %d m'%uz(p,P['R_HALIC']))
print('--- CSV semt noktalari')
B={'Koiliomene':(-3209,3358),'AgAnastasia':(-2957,3136),'Balat k':(-2588,2802),'Phanarion':(-2327,2380),'Petrion':(-2142,2191),'YeniAyakapi':(-2033,2068),'Ayakapi':(-1949,2002),'EisPegas':(-1848,1879),'Platea':(-1697,1801),'Ayazma':(-1537,1746),'Drungaris':(-1344,1712),'AgIoannes':(-1193,1690),'Perama':(-1025,1646),'Hikanatissa':(-840,1434),'Neorion/Horaia':(-487,1045),'Bonus':(-336,878),'Eugenios':(-210,767),'Blakhernai mah':(-3108,3047),'Petra/Balat':(-2562,2602),'Phanar':(-2361,2257),'Khora mah':(-3360,2513),'Aetios bost':(-3428,2135),'Zeyrek':(-1974,1212),'Havariyun mah':(-2604,1268),'Venedik':(-924,1268),'Pisa':(-714,1101),'Amalfi':(-1302,1657),'Ceneviz isk':(-1050,1434),'Neorion lim':(-420,901),'Prosphorion':(0,823)}
for k,p in B.items(): print(k,p,'dunya(%d,%d)'%(p[0]*.35,-p[1]*.35),(mah(p)[:2] if ic(p,P['R_YARIMADA']) else 'KARA DISI/DENIZDE'),'sura %d m'%uz(p,P['R_HALIC']))
