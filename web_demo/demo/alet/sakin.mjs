// SAKİN ÖLÇÜM: node alet/sakin.mjs <web_kare.sh seçenekleri>   web_kare.sh ile aynıdır; yalnız kendi açtığı tarayıcıyı Windows'ta öne alır.
// Neden: makinede başka ağır işler koşarken tarayıcının kolları sıra bekler; 100-700 ms'lik "donma"lar oyundan değil oradan gelir (ölçüldü: aynı yapım
// önceliksiz 7 koşunun 5'inde dondu, öne alınınca hiç donmadı). Oyunun kendi takılması ancak böyle ayırt edilir. Firefox için: alet/ff.mjs --sakin=1
import { spawn, execFile } from 'node:child_process';
import os from 'node:os';
const t = spawn(process.execPath, ['C:/oyun/arac/web_kare.mjs', ...process.argv.slice(2)], { stdio: 'inherit' });
setTimeout(() => execFile('powershell', ['-NoProfile', '-Command', `$l=Get-CimInstance Win32_Process -Filter "Name='msedge.exe' or Name='chrome.exe'"; $s=@(${t.pid}); for($i=0;$i -lt 5;$i++){ $s=@($s)+@($l|?{$s -contains $_.ParentProcessId}|%{$_.ProcessId})|Select-Object -Unique }; $s -join ' '`], { windowsHide: true }, (e, o) => {
	const l = String(o).trim().split(/\s+/).map(Number).filter(Boolean); let n = 0;
	for (const p of l) try { os.setPriority(p, os.constants.priority.PRIORITY_HIGH); n++; } catch { /* kapandı */ }
	console.log(`one alinan surec ${n}/${l.length}`);
}), 1500);
t.on('exit', (k) => process.exit(k ?? 0));
