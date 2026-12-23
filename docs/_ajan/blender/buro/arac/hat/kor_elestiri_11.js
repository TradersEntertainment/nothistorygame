export const meta = {
  name: 'buro-kor-elestiri-11',
  description: 'İki taze kör eleştirmen Zaman Bürosu karelerini birbirinden habersiz puanlar',
  phases: [{ title: 'Kör puan', detail: 'aynı anda iki eleştirmen, 15 adsız kare' }],
}
const S = {
  type: 'object',
  required: ['kareler', 'ortak_sorunlar', 'guclu_yanlar'],
  properties: {
    kareler: {
      type: 'array', minItems: 15, maxItems: 15,
      items: {
        type: 'object', required: ['ad', 'puan', 'ne_goruyorum', 'kusurlar'],
        properties: {
          ad: { type: 'string', description: 'dosya adı, örn. 01' },
          puan: { type: 'number', minimum: 1, maximum: 10 },
          ne_goruyorum: { type: 'string', description: 'karede ne var, tek kısa cümle (kareyi gerçekten açtığını gösterir)' },
          kusurlar: {
            type: 'array', maxItems: 4,
            items: {
              type: 'object', required: ['yer', 'kusur', 'duzeltme', 'bedel'],
              properties: {
                yer: { type: 'string', description: 'yaklaşık piksel (x,y), 1600x900' },
                kusur: { type: 'string' }, duzeltme: { type: 'string' },
                bedel: { type: 'number', description: 'bu kusur puandan kaç düşürüyor (0.25, 0.5, 1 ...)' },
              },
            },
          },
        },
      },
    },
    ortak_sorunlar: { type: 'array', minItems: 3, maxItems: 3, items: { type: 'string' } },
    guclu_yanlar: { type: 'array', minItems: 3, maxItems: 3, items: { type: 'string' } },
  },
}
const istem = (d) => `Sen bağımsız bir oyun sanat yönetmenisin. Bu kareleri ilk kez görüyorsun; yapım sürecini, geçmişini ve hedefini bilmiyorsun, sorma ve arama.

Oyun: birinci şahıs, canlandırma üsluplu (uzun metraj animasyon filmi gibi, gerçekçi değil) bir zaman yolculuğu komedisi. Kareler oyunun içinden, gerçek zamanlı. Çoğu tek bir odayı gösterir: "Zaman Bürosu"nda denetçi Nihat'ın odası (kişi bilerek konmadı, boş oda puanlanıyor). Birkaç kare aynı oyunun başka mekânlarından. Hepsini aynı ölçekle, birbirinden bağımsız puanla. Aynı bakışın iki ayrı hali olabilir; ikisini de ayrı ayrı puanla.
Bilinçli kararlar, kusur sayma: oda zamansızdır (1930-1970 eşyası karışık); duvar saatinin akrebi ve yelkovanı yoktur (şaka); pencerenin dışında farklı çağların yüzen adaları ve dev çarklar vardır; KURUCU çerçevesinin içi boştur (şaka).

Yapacağın: ${d}/01.jpg ile ${d}/15.jpg arasındaki 15 kareyi Read aracıyla TAM BOY, tek tek aç, her birine dikkatle bak. Başka hiçbir dosya açma, klasör listeleme, komut çalıştırma, dosya yazma.
Ölçek: 10 = yayınlanmış en iyi canlandırma üsluplu AAA oyun; 8 = böyle bir oyunda hiç sırıtmayacak kare; 6 = iyi bir bağımsız oyun; 4 = taslak. Yarım puan verebilirsin. Dürüst ol: ne kibarlık için yükselt ne sert görünmek için düşür.

Yanıtın Türkçe ve kısa olsun: her kare için puan ve puanı en çok düşüren en fazla 4 kusur (yaklaşık piksel yeri, somut düzeltme, kaç puan düşürdüğü); bütün karelerde ortak en önemli 3 sorun, etkisine göre sıralı; en güçlü 3 yan. Kareleri dosya adı sırasıyla (01'den 15'e) yaz.`
phase('Kör puan')
const r = await parallel(['a', 'b'].map(k => () => agent(istem('/root/is/kor11' + k), { label: 'eleştirmen ' + k.toUpperCase(), schema: S, agentType: 'general-purpose' })))
return { a: r[0], b: r[1] }