#!/usr/bin/env bash
# derle.sh <cikti.exe> [SINAMA] : Windows'un hazir derleyicisiyle kurucuyu uretir (ek program gerekmez). SINAMA: ayarlarini yanindaki sinama.txt'den alan deneme surumu
cd "$(dirname "$0")" || exit 1; C=/c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe; I=ikon.ico
if [ ! -s $I ]; then I=$(mktemp --suffix=.ico); git show HEAD:installer/kurucu/ikon.ico > "$I" 2>/dev/null; fi; [ -s "$I" ] || { echo "simge yok"; exit 1; }      # seyrek agacta simge calisma klasorunden kalkmis olabilir
I=$(cygpath -w "$I"); export MSYS_NO_PATHCONV=1
$C /nologo /target:winexe /platform:anycpu /optimize /utf8output /codepage:65001 "/win32icon:$I" ${2:+/define:$2} /r:System.Web.Extensions.dll /r:Microsoft.CSharp.dll /r:System.Core.dll /out:"$1" Kurucu.cs Fark.cs
