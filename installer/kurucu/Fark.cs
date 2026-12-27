// Fark.cs : Godot paketinin (PCK, bicim 2) kendi dizininden "yalniz degisen kisim" plani cikarir. Oyuna ozel hicbir sey yok.
// Kullanim: var p = Fark.Planla(eskiPaketYolu, yeniPaketinBasi, yeniPaketinBoyu);   null = plan yok, tamami iner.
// Yeni paketin basi: Fark.BasBoyu(ilk 32 bayt) kadar bayt (dizin: her icerigin yeri, boyu, md5'i). Ayni is Linux'ta: ../linux/cekirdek.py
using System; using System.Collections.Generic; using System.IO; using System.Security.Cryptography; using System.Text;
public enum Tur { Bas, Sifir, Kopya, Indir }
public class Dilim { public long yer, boy, eski; public Tur tur; public long Son { get { return yer + boy; } } }
public class Girdi { public long yer, boy; public Guid oz; }
public class Fark {
  public const int IlkBayt = 32, EnCokBas = 1 << 28; const long Bitistir = 256 << 10;      // aradaki bu kadar kucuk parca ayni istekle iner (istek basina bekleme, bayttan pahali)
  public byte[] Bas; public List<Girdi> Girdiler; public List<Dilim> Dilimler = new List<Dilim>(); public long Inecek; public bool AyniBas;
  // Ilk 32 bayttan dizinin bittigi yer; taninmayan bicim 0
  public static long BasBoyu(byte[] b) {
    if (b.Length < IlkBayt || b[0] != 'G' || b[1] != 'D' || b[2] != 'P' || b[3] != 'C' || BitConverter.ToUInt32(b, 4) != 2 || (BitConverter.ToUInt32(b, 20) & 1) != 0) return 0;
    long t = BitConverter.ToInt64(b, 24); return t > 100 && t < EnCokBas ? t : 0;
  }
  static List<Girdi> Coz(byte[] b, long boy) {
    long taban = BasBoyu(b); if (taban != b.Length) return null;
    var l = new List<Girdi>(); int k = 96; uint n = BitConverter.ToUInt32(b, k); k += 4;
    for (uint i = 0; i < n; i++) {
      if (k + 4 > b.Length) return null; uint ad = BitConverter.ToUInt32(b, k); k += 4; if (ad > 65536 || k + ad + 36 > b.Length) return null; k += (int)ad;
      var g = new Girdi { yer = taban + BitConverter.ToInt64(b, k), boy = BitConverter.ToInt64(b, k + 8) }; var o = new byte[16]; Buffer.BlockCopy(b, k + 16, o, 0, 16); g.oz = new Guid(o); k += 36;
      if (g.boy < 0 || g.yer < taban || g.yer > boy || g.boy > boy - g.yer) return null; if (g.boy > 0) l.Add(g);
    }
    l.Sort((x, y) => x.yer.CompareTo(y.yer)); for (int i = 1; i < l.Count; i++) if (l[i].yer < l[i - 1].yer + l[i - 1].boy) return null;
    return l;
  }
  public static byte[] Oku(Stream s, long yer, long boy) { s.Position = yer; var b = new byte[boy]; int v = 0; while (v < boy) { int n = s.Read(b, v, (int)boy - v); if (n <= 0) return null; v += n; } return b; }
  public static Fark Planla(string eskiYol, byte[] bas, long yeniBoy) {
    var p = new Fark { Bas = bas, Girdiler = Coz(bas, yeniBoy) }; if (p.Girdiler == null) return null;
    var var_ = new Dictionary<Guid, Girdi>();
    using (var e = new FileStream(eskiYol, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) {
      var ilk = e.Length < IlkBayt ? null : Oku(e, 0, IlkBayt); long t = ilk == null ? 0 : BasBoyu(ilk); if (t == 0 || t > e.Length) return null;
      var eb = Oku(e, 0, t); var el = eb == null ? null : Coz(eb, e.Length); if (el == null) return null;
      foreach (var g in el) var_[g.oz] = g;
      p.AyniBas = e.Length == yeniBoy && eb.Length == bas.Length; for (int i = 0; p.AyniBas && i < bas.Length; i++) p.AyniBas = eb[i] == bas[i];
    }
    p.Ekle(0, bas.Length, Tur.Bas, 0); long k = bas.Length;
    foreach (var g in p.Girdiler) {
      if (g.yer > k) p.Ekle(k, g.yer - k, g.yer - k < 64 ? Tur.Sifir : Tur.Indir, 0);
      Girdi v; bool d = var_.TryGetValue(g.oz, out v) && v.boy == g.boy; p.Ekle(g.yer, g.boy, d ? Tur.Kopya : Tur.Indir, d ? v.yer : 0); k = g.yer + g.boy;
    }
    if (yeniBoy > k) p.Ekle(k, yeniBoy - k, yeniBoy - k < 64 ? Tur.Sifir : Tur.Indir, 0);
    p.Birlestir(); return p;
  }
  void Ekle(long yer, long boy, Tur t, long eski) { Dilimler.Add(new Dilim { yer = yer, boy = boy, tur = t, eski = eski }); }
  void Birlestir() {      // Indir .. (en cok 256 KB baska sey) .. Indir -> tek Indir
    var y = new List<Dilim>(); int son = -1;
    foreach (var d in Dilimler) {
      if (d.tur == Tur.Indir && son >= 0 && d.yer - y[son].Son <= Bitistir) { y[son].boy = d.Son - y[son].yer; y.RemoveRange(son + 1, y.Count - son - 1); continue; }
      y.Add(d); if (d.tur == Tur.Indir) son = y.Count - 1;
    }
    var z = new List<Dilim>();      // eski pakette de art arda duran icerikler (aralarindaki bosluk da ayni) -> tek Kopya: donen diskte buyuk blok okunur
    for (int i = 0; i < y.Count; i++) { var d = y[i]; var o = z.Count > 0 ? z[z.Count - 1] : null;
      if (o != null && o.tur == Tur.Kopya) { if (d.tur == Tur.Kopya && d.eski - d.yer == o.eski - o.yer) { o.boy = d.Son - o.yer; continue; } if (d.tur == Tur.Sifir && i + 1 < y.Count && y[i + 1].tur == Tur.Kopya && y[i + 1].eski - y[i + 1].yer == o.eski - o.yer) { o.boy = d.Son - o.yer; continue; } }
      z.Add(d); }
    Dilimler = z; Inecek = 0; foreach (var d in z) if (d.tur == Tur.Indir) Inecek += d.boy;
  }
  public int Bul(long yer) { int a = 0, b = Dilimler.Count - 1; while (a < b) { int o = (a + b) / 2; if (Dilimler[o].Son <= yer) a = o + 1; else b = o; } return a; }
  // Yazilmis [yer, son) araliginda md5'i tutmayan iceriklerin araliklari. Dizin ve bosluklar yerinde duzeltilir; araligin disina tasan icerik suphelidir.
  public List<Dilim> Bozuklar(FileStream f, long yer, long son) {
    var c = new List<Dilim>(); if (yer < Bas.Length) { f.Position = yer; f.Write(Bas, (int)yer, (int)(Math.Min(son, Bas.Length) - yer)); }
    var t = new byte[1 << 20]; long on = Bas.Length;
    foreach (var g in Girdiler) {
      if (g.yer > on && g.yer - on < 64 && on >= yer && g.yer <= son) { f.Position = on; f.Write(new byte[64], 0, (int)(g.yer - on)); } on = g.yer + g.boy;
      if (g.yer >= son || g.yer + g.boy <= yer) continue; long a = Math.Max(yer, g.yer), b = Math.Min(son, g.yer + g.boy);
      if (a == g.yer && b == g.yer + g.boy) using (var m = MD5.Create()) { f.Position = a; for (long k = g.boy; k > 0; ) { int n = f.Read(t, 0, (int)Math.Min(k, t.Length)); if (n <= 0) break; m.TransformBlock(t, 0, n, t, 0); k -= n; } m.TransformFinalBlock(t, 0, 0); if (new Guid(m.Hash) == g.oz) continue; }
      if (c.Count > 0 && a - c[c.Count - 1].Son <= Bitistir) c[c.Count - 1].boy = b - c[c.Count - 1].yer; else c.Add(new Dilim { yer = a, boy = b - a, tur = Tur.Indir });
    }
    return c;
  }
}
