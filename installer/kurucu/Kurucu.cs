// Kurucu ve baslatici: oyunu GitHub'daki parcalardan indirir, denetler, kurar, acar. Windows 10/11'in hazir .NET'iyle calisir.
// Oyuna ozel tek yer: Ayar. Sinama: --sessiz --klasor <yol> --kaynak http://127.0.0.1:PORT/kurulum.json [--acma]
using System; using System.Collections.Generic; using System.Diagnostics; using System.Drawing; using System.Globalization; using System.IO;
using System.Net; using System.Security.Cryptography; using System.Threading; using System.Web.Script.Serialization; using System.Windows.Forms;
using System.Reflection;
[assembly: AssemblyTitle("Gerçek Tarih Bu Değil Kurucu")] [assembly: AssemblyProduct("Gerçek Tarih Bu Değil")] [assembly: AssemblyVersion("1.0.0.0")]
static class Ayar {
  public const string Ad = "Gerçek Tarih Bu Değil", Klasor = "GercekTarihBuDegil-Yeni", Baslatici = "Baslat.exe";
  public const string Kaynak = "https://tradersentertainment.github.io/nothistorygamedemo/data/kurulum.json";
  public const string Izinli = "https://github.com/TradersEntertainment/nothistorygamedemo/releases/download/";
  static readonly bool tr = CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "tr";
  public static string S(string t, string e) { return tr ? t : e; }
}
public class Parca { public string url; public long boy; public string sha256; }
public class Dosya { public string ad; public long boy; public List<Parca> parcalar; }
public class Bildirim { public string surum, ad, calistir; public List<Dosya> dosyalar; public long Toplam { get { long t = 0; foreach (var d in dosyalar) t += d.boy; return t; } } }
class Durdu : Exception { }
class Is {
  public string Klasor, Kaynak = Ayar.Kaynak; public volatile bool Iptal; public bool Vazgecme; public Action<long, long, string> Bildir = delegate { };
  bool Yerel { get { return Kaynak.StartsWith("http://127.0.0.1:"); } }
  string Kayit { get { return Path.Combine(Klasor, "kurulu.txt"); } }
  public string Kurulu { get { return File.Exists(Kayit) ? File.ReadAllText(Kayit).Trim() : ""; } }
  HttpWebRequest Istek(string u, int ms) { var r = (HttpWebRequest)WebRequest.Create(u); r.UserAgent = "Kurucu/1"; r.Timeout = ms; r.ReadWriteTimeout = 30000; return r; }
  public Bildirim Oku(int ms) {
    string m; using (var y = Istek(Kaynak + "?t=" + DateTime.UtcNow.Ticks, ms).GetResponse()) using (var o = new StreamReader(y.GetResponseStream())) m = o.ReadToEnd();
    var b = new JavaScriptSerializer().Deserialize<Bildirim>(m);
    if (b == null || string.IsNullOrEmpty(b.surum) || b.dosyalar == null || b.dosyalar.Count == 0) throw new InvalidDataException("bildirim");
    bool var_ = false;
    foreach (var d in b.dosyalar) { AdDenetle(d.ad); var_ |= d.ad == b.calistir; long t = 0;
      foreach (var p in d.parcalar) { if (!p.url.StartsWith(Ayar.Izinli) && !(Yerel && p.url.StartsWith("http://127.0.0.1:"))) throw new InvalidDataException("adres"); if (p.boy <= 0 || p.sha256 == null || p.sha256.Length != 64) throw new InvalidDataException("parca"); t += p.boy; }
      if (t != d.boy) throw new InvalidDataException("boy"); }
    if (!var_) throw new InvalidDataException("calistir"); return b;
  }
  static void AdDenetle(string a) { if (string.IsNullOrEmpty(a) || a != Path.GetFileName(a) || a.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0) throw new InvalidDataException("ad"); }
  static string Ozet(FileStream f, long yer, long boy, Action<long> ilerle, Func<bool> dur) {
    f.Position = yer; var t = new byte[1 << 20]; using (var h = SHA256.Create()) { while (boy > 0) { if (dur()) throw new Durdu(); int n = f.Read(t, 0, (int)Math.Min(boy, t.Length)); if (n <= 0) return ""; h.TransformBlock(t, 0, n, t, 0); boy -= n; ilerle(n); }
      h.TransformFinalBlock(t, 0, 0); return BitConverter.ToString(h.Hash).Replace("-", "").ToLowerInvariant(); } }
  public void Kur(Bildirim b) {
    Directory.CreateDirectory(Klasor); long top = b.Toplam, bit = 0, eski = 0;
    foreach (var d in b.dosyalar) { var y = Path.Combine(Klasor, d.ad + ".indir"); if (File.Exists(y)) eski += new FileInfo(y).Length; }
    long bos = new DriveInfo(Path.GetPathRoot(Path.GetFullPath(Klasor))).AvailableFreeSpace;
    if (bos < top - eski + 300000000L * (Yerel ? 0 : 1)) throw new IOException(Ayar.S("Diskte yeterli yer yok. Gereken boş yer: ", "Not enough disk space. Free space needed: ") + ((top - eski) / 1e9 + 0.3).ToString("0.0") + " GB");
    foreach (var d in b.dosyalar) using (var f = new FileStream(Path.Combine(Klasor, d.ad + ".indir"), FileMode.OpenOrCreate, FileAccess.ReadWrite, FileShare.None, 1 << 20)) {
      if (f.Length > d.boy) f.SetLength(0);
      long yer = 0;
      foreach (var p in d.parcalar) {
        long bas = bit;
        for (int deneme = 0; ; ) {
          if (f.Length >= yer + p.boy) {      // tamam gorunen parca: ozeti tutmazsa bastan iner
            bit = bas; if (Ozet(f, yer, p.boy, n => { bit += n; Bildir(bit, top, Ayar.S("Denetleniyor", "Checking")); }, () => Iptal) == p.sha256.ToLowerInvariant()) { bit = bas + p.boy; break; }
            f.SetLength(yer); if (++deneme > 3) throw new IOException(Ayar.S("İnen dosya bozuk çıktı. Biraz sonra yeniden dene.", "The download is corrupted. Please try again later."));
          }
          long once = f.Length;
          try { Indir(f, yer, p, bas, top); }
          catch (Durdu) { throw; }
          catch (Exception e) {
            if (!(e is WebException) && !(e is IOException && !DiskDolu(e))) throw;
            f.Flush(); if (f.Length > once) deneme = 0;      // ilerleme oldukca vazgecme
            if (++deneme > 8 && !Vazgecme) throw new IOException(Ayar.S("Sunucuya ulaşılamıyor. İnternetini denetle; yeniden açınca kaldığı yerden sürer.", "Cannot reach the server. Check your connection; it will resume where it left off."));
            for (int i = 0; i < Math.Min(30, 2 * deneme) * (Yerel ? 1 : 10); i++) { if (Iptal) throw new Durdu(); Bildir(bas + Math.Max(0, f.Length - yer), top, Ayar.S("Bağlantı koptu, yeniden deneniyor", "Connection lost, retrying")); Thread.Sleep(100); }
          }
        }
        yer += p.boy;
      }
      f.Flush(true);
    }
    foreach (var d in b.dosyalar) { var h = Path.Combine(Klasor, d.ad); if (File.Exists(h)) using (File.Open(h, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { } }      // oyun aciksa hic baslama
    if (File.Exists(Kayit)) File.Delete(Kayit);
    foreach (var d in b.dosyalar) { var h = Path.Combine(Klasor, d.ad); if (File.Exists(h)) File.Delete(h); File.Move(h + ".indir", h); }
    File.WriteAllText(Kayit, b.surum + "\n" + b.calistir);
  }
  static bool DiskDolu(Exception e) { int k = System.Runtime.InteropServices.Marshal.GetHRForException(e) & 0xffff; return k == 112 || k == 39; }
  void Indir(FileStream f, long yer, Parca p, long bas, long top) {
    long var_ = f.Length - yer; var r = Istek(p.url, 30000); if (var_ > 0) r.AddRange(var_);
    using (var y = (HttpWebResponse)r.GetResponse()) {
      if (var_ > 0 && y.StatusCode != HttpStatusCode.PartialContent) { f.SetLength(yer); var_ = 0; }
      f.Position = yer + var_; var t = new byte[1 << 18]; using (var a = y.GetResponseStream()) {
        while (var_ < p.boy) { if (Iptal) throw new Durdu(); int n = a.Read(t, 0, (int)Math.Min(t.Length, p.boy - var_)); if (n <= 0) throw new WebException("kesildi"); f.Write(t, 0, n); var_ += n; Bildir(bas + var_, top, Ayar.S("İndiriliyor", "Downloading")); } } }
  }
  // Kurulu ya da yarim kalmis klasoru bulur; yoksa null
  static IEnumerable<string> Adaylar() { yield return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", Ayar.Klasor);
    foreach (var s in DriveInfo.GetDrives()) if (s.DriveType == DriveType.Fixed && s.IsReady) yield return Path.Combine(s.Name, "Oyunlar", Ayar.Klasor); }
  public static string Bul() { foreach (var k in Adaylar()) if (File.Exists(Path.Combine(k, "kurulu.txt"))) return k; foreach (var k in Adaylar()) if (Directory.Exists(k) && Directory.GetFiles(k, "*.indir").Length > 0) return k; return null; }
  // Olagan yere sigmiyorsa en bos diski secer
  public static string YerSec(long gerek) { string ilk = null, iyi = null; long en = -1; foreach (var k in Adaylar()) { long b = new DriveInfo(Path.GetPathRoot(k)).AvailableFreeSpace; if (ilk == null) { ilk = k; if (b > gerek + 2000000000L) return k; } if (b > en) { en = b; iyi = k; } } return iyi ?? ilk; }
  public void Yerlestir() {
    if (Yerel) return;
    var ben = Application.ExecutablePath; var h = Path.Combine(Klasor, Ayar.Baslatici);
    if (!string.Equals(Path.GetFullPath(ben), Path.GetFullPath(h), StringComparison.OrdinalIgnoreCase)) File.Copy(ben, h, true);
    try { dynamic k = Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell")); dynamic s = k.CreateShortcut(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), Ayar.Ad + ".lnk")); s.TargetPath = h; s.WorkingDirectory = Klasor; s.IconLocation = h + ",0"; s.Save(); } catch { }
  }
  public void Ac() { var s = File.ReadAllLines(Kayit); AdDenetle(s[1]); Process.Start(new ProcessStartInfo(Path.Combine(Klasor, s[1])) { WorkingDirectory = Klasor, UseShellExecute = false }); }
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
      p.yazi.Text = Ayar.S(n == 1 ? "Güncelleniyor" : "İndiriliyor", n == 1 ? "Updating" : "Downloading") + "\n2,35 / 5,62 GB   ·   12,4 MB/s   ·   " + Ayar.S("yaklaşık ", "about ") + "4" + Ayar.S(" dk", " min");
      for (int z = 0; z < 15; z++) { Application.DoEvents(); Thread.Sleep(60); } using (var r = new Bitmap(p.Width, p.Height)) { p.DrawToBitmap(r, new Rectangle(0, 0, p.Width, p.Height)); r.Save(yol + n + ".png"); } p.Hide(); }
  }
  void UI(Action a) { try { BeginInvoke(a); } catch (InvalidOperationException) { } }
  void Bak() {
    new Thread(() => { for (; ; ) { try { var y = i.Oku(kurulu ? 6000 : 20000); UI(() => { b = y; if (kurulu && i.Kurulu.Split('\n')[0].Trim() == b.surum) OyunuAc(); else Basla(); }); return; }
      catch (Exception) { if (kurulu) { UI(OyunuAc); return; } UI(() => yazi.Text = Ayar.S("İnternet bekleniyor, kendisi yeniden deneyecek…", "Waiting for the internet, will retry by itself…")); Thread.Sleep(4000); } } }) { IsBackground = true }.Start();
  }
  void OyunuAc() { try { if (!acma) i.Ac(); Sonuc = 0; Close(); } catch (Exception e) { yazi.Text = Ayar.S("Oyun açılamadı: ", "Could not start the game: ") + e.Message; } }
  void Basla() {
    if (i.Klasor == null) i.Klasor = Is.YerSec(b.Toplam);
    calisiyor = true; i.Iptal = false; ana.Visible = ana.Enabled = true; oyna.Visible = kurulu; ana.Text = Ayar.S("Duraklat", "Pause"); hizBayt = -1; hiz = 0;
    i.Bildir = (n, t, ne) => { long ms = sw.ElapsedMilliseconds; if (ms - sonMs < 200) return; sonMs = ms; if (hizBayt < 0 || n < hizBayt) { hizBayt = n; hizMs = ms; } else if (ms - hizMs > 1500) { double h = (n - hizBayt) * 1000.0 / (ms - hizMs); hiz = hiz == 0 ? h : hiz * 0.7 + h * 0.3; hizBayt = n; hizMs = ms; }
      double hh = hiz; UI(() => { cubuk.Value = (int)(n * 1000 / t); yazi.Text = ne + "\n" + (n / 1e9).ToString("0.00") + " / " + (t / 1e9).ToString("0.00") + " GB" + (hh > 1e4 ? "   ·   " + (hh / 1e6).ToString("0.0") + " MB/s   ·   " + Ayar.S("yaklaşık ", "about ") + Math.Max(1, (int)((t - n) / hh / 60)) + Ayar.S(" dk", " min") : ""); }); };
    new Thread(() => { string h = null; bool dur = false; try { i.Kur(b); i.Yerlestir(); } catch (Durdu) { dur = true; } catch (Exception e) { h = e.Message; }
      UI(() => { calisiyor = false; if (kapat) { Close(); return; } if (sonraOyna || (h == null && !dur)) { OyunuAc(); return; } ana.Enabled = true; yazi.Text = dur ? Ayar.S("Duraklatıldı. Kaldığı yerden sürer.", "Paused. It will resume where it left off.") : h; ana.Text = Ayar.S("Sürdür", "Resume"); }); }) { IsBackground = true }.Start();
  }
}
static class Program {
  [STAThread] static int Main(string[] a) {
    ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072; ServicePointManager.DefaultConnectionLimit = 4;
    string kl = null, ky = null; bool sessiz = false, acma = false; for (int n = 0; n < a.Length; n++) { if (a[n] == "--klasor") kl = a[++n]; else if (a[n] == "--kaynak") ky = a[++n]; else if (a[n] == "--sessiz") sessiz = true; else if (a[n] == "--acma") acma = true; }
    if (ky != null && !ky.StartsWith("http://127.0.0.1:")) return 3;
    if (Array.IndexOf(a, "--kare") >= 0) { Application.EnableVisualStyles(); Pencere.Kare(a[Array.IndexOf(a, "--kare") + 1]); return 0; }
    var ben = Path.GetDirectoryName(Application.ExecutablePath); if (kl == null) kl = File.Exists(Path.Combine(ben, "kurulu.txt")) ? ben : Is.Bul();
    if (sessiz) { if (kl == null) return 4; var i = new Is { Klasor = kl }; if (ky != null) i.Kaynak = ky; try { i.Kur(i.Oku(20000)); if (!acma) i.Ac(); File.WriteAllText(Path.Combine(kl, "sonuc.txt"), "TAMAM"); return 0; } catch (Exception e) { Directory.CreateDirectory(kl); File.WriteAllText(Path.Combine(kl, "sonuc.txt"), e.GetType().Name + ": " + e.Message); return 1; } }
    bool ilk; using (new Mutex(true, "Kurucu_" + Ayar.Klasor + (ky ?? ""), out ilk)) { if (!ilk) return 0; Application.EnableVisualStyles(); var p = new Pencere(kl, kl != null && File.Exists(Path.Combine(kl, "kurulu.txt")), ky, acma); Application.Run(p); return p.Sonuc; }
  }
}
