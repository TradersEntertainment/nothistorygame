// Kurucu ve baslatici: oyunu GitHub'daki parcalardan indirir, denetler, kurar, acar. Windows 10/11'in hazir .NET'iyle calisir.
// Guncellemede yalniz degisen kisim iner (Fark.cs); olmazsa parca parca tam indirmeye doner. Bildirim bicimi: ../yayin/OKU.md
// Oyuna ozel tek yer: Ayar. Sinama: --sessiz --klasor <yol> --kaynak http://127.0.0.1:PORT/kurulum.json [--acma]
using System; using System.Collections.Generic; using System.Diagnostics; using System.Drawing; using System.Globalization; using System.IO;
using System.Net; using System.Security.Cryptography; using System.Threading; using System.Web.Script.Serialization; using System.Windows.Forms;
using System.Reflection;
[assembly: AssemblyTitle("Gerçek Tarih Bu Değil Kurucu")] [assembly: AssemblyProduct("Gerçek Tarih Bu Değil")] [assembly: AssemblyVersion("2.0.0.0")]
static class Ayar {
  public const string Ad = "Gerçek Tarih Bu Değil", Klasor = "GercekTarihBuDegil-Yeni", Baslatici = "Baslat.exe", Oyun = "GercekTarihBuDegil.exe";
  public const string Kaynak = "https://tradersentertainment.github.io/nothistorygamedemo/data/kurulum.json";
  public const string Izinli = "https://github.com/TradersEntertainment/nothistorygamedemo/releases/download/";
  static readonly bool tr = CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "tr";
  public static string S(string t, string e) { return tr ? t : e; }
}
public class Parca { public string url; public long boy; public string sha256; }
public class Dosya { public string ad; public long boy; public List<Parca> parcalar; }
public class Platform { public string calistir; public List<Dosya> dosyalar; }
public class Bildirim { public string surum, ad, calistir; public List<Dosya> dosyalar; public Dictionary<string, Platform> platformlar; public Dosya kurucu; public long Toplam { get { long t = 0; foreach (var d in dosyalar) t += d.boy; return t; } } }
class Durdu : Exception { }
class AralikYok : Exception { }
class Is {
  public string Klasor, Kaynak = Ayar.Kaynak; public volatile bool Iptal; public bool Vazgecme; public Action<long, long, string> Bildir = delegate { };
  bool Yerel { get { return Kaynak.StartsWith("http://127.0.0.1:"); } }
  string Kayit { get { return Path.Combine(Klasor, "kurulu.txt"); } }
  string[] Satir { get { return File.Exists(Kayit) ? File.ReadAllLines(Kayit) : new string[0]; } }
  // Kurulu oyunun calistirilacak dosyasi; yoksa null. Eski kurucu (1.0) kayda bu kurucunun kendi adini yazmis olabilir (kopru, ../yayin/OKU.md)
  public string Calisan { get { var s = Satir; if (s.Length > 0) foreach (var a in new[] { s.Length > 1 ? s[1].Trim() : "", Ayar.Oyun }) if (a != "" && a == Path.GetFileName(a) && a != Ad(Application.ExecutablePath) && !a.StartsWith("Kurucu") && File.Exists(Path.Combine(Klasor, a))) return a; return null; } }
  public bool Guncel(Bildirim b) { var s = Satir; return s.Length > 1 && s[0].Trim() == b.surum && s[1].Trim() == b.calistir && Calisan == b.calistir; }
  static string Ad(string y) { return Path.GetFileName(y); }
  HttpWebRequest Istek(string u, int ms) { var r = (HttpWebRequest)WebRequest.Create(u); r.UserAgent = "Kurucu/1"; r.Timeout = ms; r.ReadWriteTimeout = 30000; return r; }
  public Bildirim Oku(int ms) {
    string m; using (var y = Istek(Kaynak + "?t=" + DateTime.UtcNow.Ticks, ms).GetResponse()) using (var o = new StreamReader(y.GetResponseStream())) m = o.ReadToEnd();
    var b = new JavaScriptSerializer().Deserialize<Bildirim>(m);
    Platform w; if (b != null && b.platformlar != null && b.platformlar.TryGetValue("windows", out w) && w != null) { b.calistir = w.calistir; b.dosyalar = w.dosyalar; }      // yoksa eski bicim: ustteki liste
    if (b == null || string.IsNullOrEmpty(b.surum) || b.dosyalar == null || b.dosyalar.Count == 0) throw new InvalidDataException("bildirim");
    bool var_ = false; foreach (var d in b.dosyalar) { DosyaDenetle(d); var_ |= d.ad == b.calistir; } if (!var_) throw new InvalidDataException("calistir");
    if (b.kurucu != null) DosyaDenetle(b.kurucu); return b;
  }
  void DosyaDenetle(Dosya d) { AdDenetle(d.ad); long t = 0;
    foreach (var p in d.parcalar) { if (!p.url.StartsWith(Ayar.Izinli) && !(Yerel && p.url.StartsWith("http://127.0.0.1:"))) throw new InvalidDataException("adres"); if (p.boy <= 0 || p.sha256 == null || p.sha256.Length != 64) throw new InvalidDataException("parca"); t += p.boy; }
    if (t != d.boy) throw new InvalidDataException("boy"); }
  static void AdDenetle(string a) { if (string.IsNullOrEmpty(a) || a != Path.GetFileName(a) || a.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0) throw new InvalidDataException("ad"); }
  static string Ozet(FileStream f, long yer, long boy, Action<long> ilerle, Func<bool> dur) {
    f.Position = yer; var t = new byte[1 << 20]; using (SHA256 h = new SHA256Cng()) { while (boy > 0) { if (dur()) throw new Durdu(); int n = f.Read(t, 0, (int)Math.Min(boy, t.Length)); if (n <= 0) return ""; h.TransformBlock(t, 0, n, t, 0); boy -= n; ilerle(n); }
      h.TransformFinalBlock(t, 0, 0); return BitConverter.ToString(h.Hash).Replace("-", "").ToLowerInvariant(); } }
  public static string Yaz(string t, string e, long b) { return Ayar.S(t, e) + (b > 0 ? " (" + Ayar.S("yalnız değişen ", "only the changed ") + Math.Max(1, b / 1000000) + " MB" + Ayar.S(" iner)", ")") : ""); }
  // Ag isi: koparsa bekleyip yeniden dener; ilerleme (surer() degisti) oldukca vazgecmez
  void Dene(Action isi, Func<long> surer, long n, long top) {
    for (int deneme = 0; ; ) { long once = surer(); try { isi(); return; }
      catch (Exception e) {
        if (!(e is WebException) && !(e is IOException && !DiskDolu(e))) throw;
        if (surer() != once) deneme = 0;
        if (++deneme > 8 && !Vazgecme) throw new IOException(Ayar.S("Sunucuya ulaşılamıyor. İnternetini denetle; yeniden açınca kaldığı yerden sürer.", "Cannot reach the server. Check your connection; it will resume where it left off."));
        for (int i = 0; i < Math.Min(30, 2 * deneme) * (Yerel ? 1 : 10); i++) { if (Iptal) throw new Durdu(); Bildir(n + surer(), top, Ayar.S("Bağlantı koptu, yeniden deneniyor", "Connection lost, retrying")); Thread.Sleep(100); }
      } }
  }
  // Kurulu dosya yeni surumdekiyle ayni mi (boyu ve butun parca ozetleri)
  bool Ayni(string h, Dosya d) {
    using (var f = new FileStream(h, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete, 1 << 20)) { if (f.Length != d.boy) return false; long yer = 0; foreach (var p in d.parcalar) { if (Ozet(f, yer, p.boy, n => { }, () => Iptal) != p.sha256.ToLowerInvariant()) return false; yer += p.boy; } return true; }
  }
  // Parcali guncelleme plani: yeni paketin dizini (birkac MB) iner, kurulu paketle karsilastirilir. Herhangi bir terslikte null: tamami iner
  Fark Planla(string h, Dosya d, long top) {
    var ilk = new byte[4]; using (var f = new FileStream(h, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) if (f.Length < 4 || f.Read(ilk, 0, 4) != 4 || ilk[0] != 'G' || ilk[1] != 'D' || ilk[2] != 'P' || ilk[3] != 'C' || d.boy < 4096) return null;
    try {
      var m = new MemoryStream(); Action<long> al = son => Dene(() => { while (m.Length < son) { long y = 0; foreach (var p in d.parcalar) { if (m.Length < y + p.boy) { Cek(p.url, m.Length - y, Math.Min(son - y, p.boy), (t, n) => { m.Position = m.Length; m.Write(t, 0, n); Bildir(0, top, Ayar.S("Değişenler belirleniyor", "Finding what changed")); }); break; } y += p.boy; } } }, () => m.Length, 0, top);
      al(Fark.IlkBayt); long bas = Fark.BasBoyu(m.ToArray()); if (bas == 0 || bas > d.boy) return null; al(bas); var pl = Fark.Planla(h, m.ToArray(), d.boy); m = null; return pl;
    } catch (Durdu) { throw; } catch (AralikYok) { return null; } catch (UnauthorizedAccessException) { return null; } catch (InvalidDataException) { return null; }
  }
  public void Kur(Bildirim b) {
    Directory.CreateDirectory(Klasor); long top = b.Toplam, bit = 0, gerek = 0, inecek = 0; var plan = new Dictionary<Dosya, Fark>(); var atla = new HashSet<Dosya>(); Inen = 0;
    foreach (var d in b.dosyalar) { string h = Path.Combine(Klasor, d.ad), y = h + ".indir"; Fark pl = null;
      if (File.Exists(h)) { bool yarim = File.Exists(y); pl = Planla(h, d, top); if (!yarim && (pl == null || pl.AyniBas) && Ayni(h, d)) { atla.Add(d); top -= d.boy; continue; } }
      plan[d] = pl; inecek += pl != null ? pl.Inecek : d.boy; gerek += d.boy - (File.Exists(y) ? Math.Min(d.boy, new FileInfo(y).Length) : 0); }
    top = Math.Max(1, top); bool fark = false; foreach (var p in plan.Values) fark |= p != null; string ne = Yaz("Güncelleniyor", "Updating", fark ? inecek : 0);
    long bos = new DriveInfo(Path.GetPathRoot(Path.GetFullPath(Klasor))).AvailableFreeSpace; if (Yerel && SinamaBos >= 0) bos = SinamaBos;
    if (bos < gerek + 300000000L * (Yerel ? 0 : 1)) throw new IOException(Ayar.S("Diskte yeterli yer yok. Gereken boş yer: ", "Not enough disk space. Free space needed: ") + (gerek / 1e9 + 0.3).ToString("0.0") + " GB");
    foreach (var d in b.dosyalar) { if (atla.Contains(d)) continue; var pl = plan[d];
      using (var f = new FileStream(Path.Combine(Klasor, d.ad + ".indir"), FileMode.OpenOrCreate, FileAccess.ReadWrite, FileShare.None, 1 << 20)) using (var eski = pl == null ? null : new FileStream(Path.Combine(Klasor, d.ad), FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete, 1 << 20)) {
        if (f.Length > d.boy) f.SetLength(0);
        long yer = 0;
        foreach (var p in d.parcalar) {
          long bas = bit, son = yer + p.boy; bool planli = pl != null, onarildi = false;
          for (int deneme = 0; ; ) {
            if (f.Length < son) { try { Dene(() => { if (planli) Doldur(f, eski, pl, yer, p, bas, top, ne); else Indir(f, yer, p, bas, top); }, () => Math.Max(0, f.Length - yer), bas, top); } catch (AralikYok) { planli = false; pl = null; f.SetLength(yer); continue; } }
            bit = bas; if (Ozet(f, yer, p.boy, n => { bit += n; Bildir(planli ? bas + p.boy : bit, top, planli ? ne : Ayar.S("Denetleniyor", "Checking")); }, () => Iptal) == p.sha256.ToLowerInvariant()) { bit = bas + p.boy; break; }
            if (planli && !onarildi) { onarildi = true; try { Onar(f, pl, yer, p, bas, top, ne); continue; } catch (AralikYok) { pl = null; } }      // yerel kopya bozuksa yalniz tutmayan icerikler iner
            planli = false; f.SetLength(yer); if (++deneme > 3) throw new IOException(Ayar.S("İnen dosya bozuk çıktı. Biraz sonra yeniden dene.", "The download is corrupted. Please try again later."));
          }
          yer = son;
        }
        f.Flush(true);
      }
    }
    foreach (var d in b.dosyalar) { var h = Path.Combine(Klasor, d.ad); if (File.Exists(h)) using (File.Open(h, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { } }      // oyun aciksa hic baslama
    string onceki = Calisan; if (File.Exists(Kayit)) File.Delete(Kayit);
    var tasinan = new List<string>();      // eskisi .eski olur, hepsi yerine oturunca silinir; bir adim tutmazsa geri alinir
    try { foreach (var d in plan.Keys) { var h = Path.Combine(Klasor, d.ad); if (File.Exists(h)) { File.Delete(h + ".eski"); Tasi(h, h + ".eski"); } tasinan.Add(h); Tasi(h + ".indir", h); } }
    catch (Exception) { foreach (var h in tasinan) if (File.Exists(h + ".eski")) { if (File.Exists(h)) Tasi(h, h + ".indir"); Tasi(h + ".eski", h); } if (onceki != null) File.WriteAllText(Kayit, "0\n" + onceki); throw; }
    File.WriteAllText(Kayit, b.surum + "\n" + b.calistir); foreach (var h in tasinan) try { File.Delete(h + ".eski"); } catch (Exception) { }
  }
  public long Inen; public long SinamaBos = -1;
  static void Tasi(string a, string b) { for (int i = 0; ; i++) try { File.Move(a, b); return; } catch (IOException) { if (i > 9) throw; Thread.Sleep(300); } }      // virus tarayicisi yeni dosyayi bir sure tutabilir
  // Dosyanin sonundan parcanin sonuna dek plana gore yazar (dosyanin boyu = nereye gelindigi; yarida kalirsa oradan surer)
  void Doldur(FileStream f, FileStream eski, Fark pl, long yer, Parca p, long bas, long top, string ne) {
    long k = f.Length, son = yer + p.boy; f.Position = k; var t = new byte[1 << 24];
    for (int i = pl.Bul(k); k < son; i++) {
      var d = pl.Dilimler[i]; long bit_ = Math.Min(son, d.Son);
      if (d.tur == Tur.Bas) { f.Write(pl.Bas, (int)k, (int)(bit_ - k)); k = bit_; }
      else if (d.tur == Tur.Sifir) { f.Write(new byte[64], 0, (int)(bit_ - k)); k = bit_; }
      else if (d.tur == Tur.Kopya) {
        while (k < bit_) { if (Iptal) throw new Durdu(); long ey = d.eski + k - d.yer; int iste = (int)Math.Min(t.Length, bit_ - k), n = 0; try { if (eski.Position != ey) eski.Position = ey; n = eski.Read(t, 0, iste); } catch (IOException) { } if (n <= 0) { n = iste; Array.Clear(t, 0, n); }      // okunamayan yer: Onar indirir
          f.Write(t, 0, n); k += n; Bildir(bas + k - yer, top, ne); } }
      else Cek(p.url, k - yer, bit_ - yer, (x, n) => { f.Write(x, 0, n); k += n; Bildir(bas + k - yer, top, ne); });
    }
  }
  void Onar(FileStream f, Fark pl, long yer, Parca p, long bas, long top, string ne) {
    long var_ = 0; Dene(() => { foreach (var d in pl.Bozuklar(f, yer, yer + p.boy)) { f.Position = d.yer; Cek(p.url, d.yer - yer, d.Son - yer, (t, n) => { f.Write(t, 0, n); var_ += n; Bildir(bas + p.boy, top, ne); }); } }, () => var_, bas, top);
  }
  // url'nin [a, b) araligini parca parca verir. GitHub her istekte imzali adrese yonlendirir: o adres saklanir, tutmazsa bastan sorulur
  readonly Dictionary<string, string> yon = new Dictionary<string, string>();
  void Cek(string url, long a, long b, Action<byte[], int> ver) {
    string g; if (!yon.TryGetValue(url, out g)) g = url; var r = Istek(g, 30000); r.AddRange(a, b - 1);
    try { using (var y = (HttpWebResponse)r.GetResponse()) { if (y.StatusCode != HttpStatusCode.PartialContent) throw new AralikYok(); yon[url] = y.ResponseUri.AbsoluteUri;
      var t = new byte[1 << 18]; using (var s = y.GetResponseStream()) while (a < b) { if (Iptal) throw new Durdu(); int n = s.Read(t, 0, (int)Math.Min(t.Length, b - a)); if (n <= 0) throw new WebException("kesildi"); a += n; Inen += n; ver(t, n); } } }
    catch (WebException) { yon.Remove(url); throw; }
  }
  static bool DiskDolu(Exception e) { int k = System.Runtime.InteropServices.Marshal.GetHRForException(e) & 0xffff; return k == 112 || k == 39; }
  void Indir(FileStream f, long yer, Parca p, long bas, long top) {
    long var_ = f.Length - yer; var r = Istek(p.url, 30000); if (var_ > 0) r.AddRange(var_);
    using (var y = (HttpWebResponse)r.GetResponse()) {
      if (var_ > 0 && y.StatusCode != HttpStatusCode.PartialContent) { f.SetLength(yer); var_ = 0; }
      f.Position = yer + var_; var t = new byte[1 << 18]; using (var a = y.GetResponseStream()) {
        while (var_ < p.boy) { if (Iptal) throw new Durdu(); int n = a.Read(t, 0, (int)Math.Min(t.Length, p.boy - var_)); if (n <= 0) throw new WebException("kesildi"); f.Write(t, 0, n); var_ += n; Inen += n; Bildir(bas + var_, top, Ayar.S("İndiriliyor", "Downloading")); } } }
  }
  // Kurulu ya da yarim kalmis klasoru bulur; yoksa null
  static IEnumerable<string> Adaylar() { yield return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", Ayar.Klasor);
    foreach (var s in DriveInfo.GetDrives()) if (s.DriveType == DriveType.Fixed && s.IsReady) yield return Path.Combine(s.Name, "Oyunlar", Ayar.Klasor); }
  public static string Bul() { foreach (var k in Adaylar()) if (new Is { Klasor = k }.Calisan != null) return k; foreach (var k in Adaylar()) if (Directory.Exists(k) && (Directory.GetFiles(k, "*.indir").Length > 0 || Directory.GetFiles(k, "*.eski").Length > 0)) return k; return null; }
  // Eski kurucu kopru icin kucucuk bir liste gorup dar diski secmis olabilir: oyun orada yoksa ve sigmiyorsa yer yeniden secilir
  public void YerDuzelt(long gerek) {
    if (Klasor != null && (Yerel || Calisan != null || (Directory.Exists(Klasor) && Directory.GetFiles(Klasor, "*.indir").Length > 0) || new DriveInfo(Path.GetPathRoot(Path.GetFullPath(Klasor))).AvailableFreeSpace > gerek + 300000000L)) return;
    var y = YerSec(gerek); if (Klasor != null && !string.Equals(y, Klasor, StringComparison.OrdinalIgnoreCase)) try { File.Delete(Kayit); } catch (Exception) { } Klasor = y;
  }
  // Olagan yere sigmiyorsa en bos diski secer
  public static string YerSec(long gerek) { string ilk = null, iyi = null; long en = -1; foreach (var k in Adaylar()) { long b = new DriveInfo(Path.GetPathRoot(k)).AvailableFreeSpace; if (ilk == null) { ilk = k; if (b > gerek + 2000000000L) return k; } if (b > en) { en = b; iyi = k; } } return iyi ?? ilk; }
  // Kendini kurulum klasorune Baslat.exe diye koyar; bildirimde daha yeni kurucu varsa onu indirir (bir sonraki acilista o calisir). Kisayol yapar.
  public void Yerlestir(Bildirim b) {
    string ben = Path.GetFullPath(Application.ExecutablePath), h = Path.GetFullPath(Path.Combine(Klasor, Ayar.Baslatici)), yeni = h + ".yeni", eski = h + ".eski";
    try {
      string kaynak = ben; if (b.kurucu != null && !Ayni(ben, b.kurucu)) { kaynak = h; if (!File.Exists(h) || !Ayni(h, b.kurucu)) { using (var f = new FileStream(yeni, FileMode.Create, FileAccess.ReadWrite)) { long yer = 0; foreach (var p in b.kurucu.parcalar) { while (f.Length < yer + p.boy) Indir(f, yer, p, 0, b.Toplam); yer += p.boy; } } if (Ayni(yeni, b.kurucu)) kaynak = yeni; else { File.Delete(yeni); kaynak = ben; } } }
      if (!string.Equals(kaynak, h, StringComparison.OrdinalIgnoreCase)) {      // calisan exe silinemez ama adi degisir
        if (kaynak != yeni) File.Copy(kaynak, yeni, true); File.Delete(eski); if (File.Exists(h)) Tasi(h, eski); try { Tasi(yeni, h); } catch (IOException) { if (!File.Exists(h) && File.Exists(eski)) Tasi(eski, h); } try { File.Delete(eski); } catch (Exception) { } }
    } catch (Durdu) { throw; } catch (Exception) { if (!File.Exists(h)) throw; }
    if (Yerel) return;
    try { dynamic k = Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell")); dynamic s = k.CreateShortcut(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), Ayar.Ad + ".lnk")); s.TargetPath = h; s.WorkingDirectory = Klasor; s.IconLocation = h + ",0"; s.Save(); } catch { }
  }
  // Onceki guncellemeden kalanlar (kilitliyse sonraki acilisa kalir)
  public void Temizle() { if (Klasor == null || !File.Exists(Kayit)) return; foreach (var a in new[] { Ayar.Baslatici + ".eski", Ayar.Baslatici + ".yeni", "Kurucu2.exe" }) if (a != Ad(Application.ExecutablePath)) try { File.Delete(Path.Combine(Klasor, a)); } catch (Exception) { } }
  public void Ac() { var c = Calisan; if (c == null) throw new FileNotFoundException(Ayar.Oyun); Process.Start(new ProcessStartInfo(Path.Combine(Klasor, c)) { WorkingDirectory = Klasor, UseShellExecute = false }); }
}
class Pencere : Form {
  // Tek tus: acilinca kendisi denetler, indirir, kurar, oyunu acar. Dugmeler istege bagli: Duraklat, guncellemede Simdi oyna.
  readonly Is i = new Is(); Bildirim b; readonly Label baslik = new Label(), yazi = new Label(), yol = new Label(); readonly ProgressBar cubuk = new ProgressBar(); readonly Button ana = new Button(), oyna = new Button();
  readonly bool kurulu, acma; bool calisiyor, kapat, sonraOyna, sinama; long sonMs; readonly Stopwatch sw = Stopwatch.StartNew(); long hizBayt = -1, hizMs; double hiz; public int Sonuc = 1;
  public Pencere(string klasor, bool k, string kaynak, bool acma_) {
    i.Klasor = klasor; kurulu = k; acma = acma_; i.Vazgecme = true; if (kaynak != null) i.Kaynak = kaynak;
    Text = Ayar.Ad; ClientSize = new Size(560, 236); FormBorderStyle = FormBorderStyle.FixedSingle; MaximizeBox = false; StartPosition = FormStartPosition.CenterScreen; BackColor = Color.FromArgb(24, 22, 36); ForeColor = Color.White; Font = new Font("Segoe UI", 10); AutoScaleMode = AutoScaleMode.Dpi;
    if (kaynak != null) { StartPosition = FormStartPosition.Manual; Location = new Point(-5000, -5000); ShowInTaskbar = false; }
    try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }
    baslik.SetBounds(24, 18, 512, 40); baslik.Font = new Font("Segoe UI", 18, FontStyle.Bold); baslik.ForeColor = Color.FromArgb(240, 190, 70); baslik.Text = Ayar.Ad;
    yazi.SetBounds(24, 64, 512, 48); cubuk.SetBounds(24, 118, 512, 24); cubuk.Maximum = 1000; yol.SetBounds(24, 152, 512, 22); yol.ForeColor = Color.Silver; yol.Text = Ayar.S("Bitince oyun kendiliğinden açılır.", "The game starts by itself when this is done.");
    ana.SetBounds(416, 184, 120, 34); oyna.SetBounds(280, 184, 126, 34); foreach (var d in new[] { ana, oyna }) d.FlatStyle = FlatStyle.Flat; ana.BackColor = Color.FromArgb(60, 56, 80); oyna.BackColor = Color.FromArgb(190, 40, 48); oyna.Text = Ayar.S("Şimdi oyna", "Play now"); ana.Visible = oyna.Visible = false;
    Controls.AddRange(new Control[] { baslik, yazi, cubuk, yol, oyna, ana }); yazi.Text = Ayar.S("Hazırlanıyor…", "Getting ready…");
    ana.Click += delegate { if (calisiyor) { i.Iptal = true; ana.Enabled = false; } else Basla(); };
    oyna.Click += delegate { if (calisiyor) { sonraOyna = true; i.Iptal = true; } else OyunuAc(); };
    Shown += delegate { if (!sinama) Bak(); }; FormClosing += delegate(object o, FormClosingEventArgs e) { if (calisiyor) { i.Iptal = true; kapat = true; e.Cancel = true; } };
  }
  // Sinama: pencereyi ekran disinda cizer (ilk kurulum ve guncelleme)
  public static void Kare(string yol) {
    for (int n = 0; n < 2; n++) using (var p = new Pencere("", n == 1, "http://127.0.0.1:1/", true)) { p.sinama = true; p.Show(); p.ana.Visible = true; p.oyna.Visible = n == 1; p.ana.Text = Ayar.S("Duraklat", "Pause"); p.cubuk.Value = 420;
      p.yazi.Text = (n == 1 ? Is.Yaz("Güncelleniyor", "Updating", 34000000) : Ayar.S("İndiriliyor", "Downloading")) + "\n2,35 / 5,62 GB   ·   12,4 MB/s   ·   " + Ayar.S("yaklaşık ", "about ") + "4" + Ayar.S(" dk", " min");
      for (int z = 0; z < 15; z++) { Application.DoEvents(); Thread.Sleep(60); } using (var r = new Bitmap(p.Width, p.Height)) { p.DrawToBitmap(r, new Rectangle(0, 0, p.Width, p.Height)); r.Save(yol + n + ".png"); } p.Hide(); }
  }
  void UI(Action a) { try { BeginInvoke(a); } catch (InvalidOperationException) { } }
  void Bak() {
    new Thread(() => { for (; ; ) { try { var y = i.Oku(kurulu ? 6000 : 20000); UI(() => { b = y; if (kurulu && i.Guncel(b)) OyunuAc(); else Basla(); }); return; }
      catch (Exception) { if (kurulu) { UI(OyunuAc); return; } UI(() => yazi.Text = Ayar.S("İnternet bekleniyor, kendisi yeniden deneyecek…", "Waiting for the internet, will retry by itself…")); Thread.Sleep(4000); } } }) { IsBackground = true }.Start();
  }
  void OyunuAc() { try { if (!acma) i.Ac(); Sonuc = 0; Close(); } catch (Exception e) { yazi.Text = Ayar.S("Oyun açılamadı: ", "Could not start the game: ") + e.Message; } }
  void Basla() {
    i.YerDuzelt(b.Toplam);
    calisiyor = true; i.Iptal = false; ana.Visible = ana.Enabled = true; oyna.Visible = kurulu; ana.Text = Ayar.S("Duraklat", "Pause"); hizBayt = -1; hiz = 0;
    i.Bildir = (n, t, ne) => { long ms = sw.ElapsedMilliseconds; if (ms - sonMs < 200) return; sonMs = ms; if (hizBayt < 0 || n < hizBayt) { hizBayt = n; hizMs = ms; } else if (ms - hizMs > 1500) { double h = (n - hizBayt) * 1000.0 / (ms - hizMs); hiz = hiz == 0 ? h : hiz * 0.7 + h * 0.3; hizBayt = n; hizMs = ms; }
      double hh = hiz; UI(() => { cubuk.Value = (int)(n * 1000 / t); yazi.Text = ne + "\n" + (n / 1e9).ToString("0.00") + " / " + (t / 1e9).ToString("0.00") + " GB" + (hh > 1e4 ? "   ·   " + (hh / 1e6).ToString("0.0") + " MB/s   ·   " + Ayar.S("yaklaşık ", "about ") + Math.Max(1, (int)((t - n) / hh / 60)) + Ayar.S(" dk", " min") : ""); }); };
    new Thread(() => { string h = null; bool dur = false; try { i.Kur(b); i.Yerlestir(b); } catch (Durdu) { dur = true; } catch (Exception e) { h = e.Message; }
      UI(() => { calisiyor = false; if (kapat) { Close(); return; } if (sonraOyna || (h == null && !dur)) { OyunuAc(); return; } ana.Enabled = true; yazi.Text = dur ? Ayar.S("Duraklatıldı. Kaldığı yerden sürer.", "Paused. It will resume where it left off.") : h; ana.Text = Ayar.S("Sürdür", "Resume"); }); }) { IsBackground = true }.Start();
  }
}
static class Program {
  [STAThread] static int Main(string[] a) {
    ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072; ServicePointManager.DefaultConnectionLimit = 4;
    string kl = null, ky = null; bool sessiz = false, acma = false; long bos = -1;
#if SINAMA
    { var sy = Path.Combine(Path.GetDirectoryName(Application.ExecutablePath), "sinama.txt"); if (a.Length == 0 && File.Exists(sy)) a = File.ReadAllLines(sy); }
#endif
    for (int n = 0; n < a.Length; n++) { if (a[n] == "--klasor") kl = a[++n]; else if (a[n] == "--kaynak") ky = a[++n]; else if (a[n] == "--sessiz") sessiz = true; else if (a[n] == "--acma") acma = true; else if (a[n] == "--bos") bos = long.Parse(a[++n]); }
    if (ky != null && !ky.StartsWith("http://127.0.0.1:")) return 3;
    if (Array.IndexOf(a, "--kare") >= 0) { Application.EnableVisualStyles(); Pencere.Kare(a[Array.IndexOf(a, "--kare") + 1]); return 0; }
    var ben = Path.GetDirectoryName(Application.ExecutablePath); if (kl == null) kl = File.Exists(Path.Combine(ben, "kurulu.txt")) ? ben : Is.Bul();
    if (sessiz) { if (kl == null) return 4; var i = new Is { Klasor = kl }; i.SinamaBos = bos; if (ky != null) i.Kaynak = ky; try { i.Kur(i.Oku(20000)); if (!acma) i.Ac(); File.WriteAllText(Path.Combine(kl, "sonuc.txt"), "TAMAM inen=" + i.Inen); return 0; } catch (Exception e) { Directory.CreateDirectory(kl); File.WriteAllText(Path.Combine(kl, "sonuc.txt"), e.GetType().Name + ": " + e.Message); return 1; } }
    using (var m = new Mutex(false, "Kurucu_" + Ayar.Klasor + (ky ?? ""))) {      // eski kurucu bunu acip kapanirken kilidi bir an daha tutar: biraz beklenir
      try { if (!m.WaitOne(8000)) return 0; } catch (AbandonedMutexException) { }
      Application.EnableVisualStyles(); var i = new Is { Klasor = kl }; i.Temizle(); var p = new Pencere(kl, kl != null && i.Calisan != null, ky, acma); Application.Run(p); m.ReleaseMutex(); return p.Sonuc; }
  }
}
