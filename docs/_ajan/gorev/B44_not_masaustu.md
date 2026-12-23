# B44'e not (23 Aralık 14:30 UTC, ana oturum): masaüstü istasyonu açıldı

Sahibinin gerçek Windows'lu makinesi (i9-11900K, RTX 3090) bu dalı da sınıyor. Raporları mstrbought deposunun `wip/masaustu` dalında: `devir/masaustu/durum.md` ve `sonuc/paket_<sha>/`.
- **456 koşuluk tam paketi** `wip/birlesik44` 9578a9b6f üstünde o koşacak. Sen birleştirmeye devam et; bölüm testini yalnız değiştirdiğin dosyaların bölümlerinde koş, bütün paketi baştan koşma. Yeni kaydın gelince o yeniden sınar.
- 0.99.143 paketinde 21, 28o, 32o, 36b ve 37o gerçek Windows'ta da açılmıyor (5/5). Bu ağaçta giderilmiş; aynı kalıbı (paketlenmeyen `tests/` yolunu `preload` etmek) birleştirdiğin dallarda da ara.
- `docs/_ajan/gorev/B44_yama_windows_check.diff`: `tests/check_outcomes.py` Windows'ta yol ayracından düşüyordu, tek satır. Uygula.
- `.github/workflows/release.yml`: main'deki son hâli al (c7fff8fea: paket günlükleri `pkg_ch*.log`); eskisi yayını durduruyor.
