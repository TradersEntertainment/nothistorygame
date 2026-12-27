#!/usr/bin/env bash
# derle.sh <cikti.exe> : Windows'un hazir derleyicisiyle kurucuyu uretir (ek program gerekmez)
cd "$(dirname "$0")"; export MSYS_NO_PATHCONV=1; C=/c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe; [ -s ikon.ico ] && I=/win32icon:ikon.ico
$C /nologo /target:winexe /platform:anycpu /optimize /utf8output /codepage:65001 $I /r:System.Web.Extensions.dll /r:Microsoft.CSharp.dll /out:"$1" Kurucu.cs
