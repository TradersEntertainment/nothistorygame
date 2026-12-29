/* Kalp atışı: hiçbir iş yapmayan ayrı bir işçi 8 ms de bir saatine bakar. O da durduysa takılma oyundan değil, makinenin doluluğundandır.
   --once="$(cat alet/uzun_cagri.js; cat alet/kalp.js)" */
;(() => { try {
  const w = new Worker(URL.createObjectURL(new Blob([`let s=performance.timeOrigin+performance.now();setInterval(()=>{const n=performance.timeOrigin+performance.now();if(n-s>90)postMessage([s,n-s]);s=n},8)`])));
  w.onmessage = e => console.log('OLC KALP isci de durdu ' + Math.round(e.data[1]) + ' ms, sayfanin ' + Math.round(e.data[0] - performance.timeOrigin) + '. ms');
} catch (e) { console.log('OLC KALP yok ' + e); } })();
