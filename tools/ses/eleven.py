# eleven.py : ElevenLabs cagrilari. Anahtar YALNIZ kullanici ortam degiskeninden okunur; hicbir yere yazilmaz, basilmaz.
import json, os, time, urllib.request, urllib.error
API="https://api.elevenlabs.io"
def _k():
    k=os.environ.get("ELEVENLABS_API_KEY")
    if not k:
        import winreg
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER,"Environment") as h: k=winreg.QueryValueEx(h,"ELEVENLABS_API_KEY")[0]
    return k.strip()
def cagir(yontem,yol,govde=None,ham=False,deneme=5):
    for i in range(deneme):
        q=urllib.request.Request(API+yol,method=yontem,headers={"xi-api-key":_k(),"Content-Type":"application/json"},data=json.dumps(govde).encode() if govde is not None else None)
        try:
            with urllib.request.urlopen(q,timeout=240) as r: b=r.read(); return b if ham else json.loads(b or b"{}")
        except urllib.error.HTTPError as e:
            m=e.read().decode(errors="ignore").replace(_k(),"***")
            if e.code in(429,500,502,503) and i<deneme-1: time.sleep(4*(i+1)); continue
            raise RuntimeError(f"HTTP {e.code} {yol.split('?')[0]}: {m[:500]}") from None
        except (urllib.error.URLError,TimeoutError,ConnectionError) as e:
            if i<deneme-1: time.sleep(5*(i+1)); continue
            raise RuntimeError(f"ag {yol.split('?')[0]}: {type(e).__name__}") from None
if __name__=="__main__":
    s=cagir("GET","/v1/user/subscription"); print({k:s.get(k) for k in("tier","status","character_count","character_limit","next_character_count_reset_unix","can_extend_character_limit","voice_limit","voice_slots_used","professional_voice_slots_used")})
    v=cagir("GET","/v1/voices").get("voices",[]); json.dump(v,open("C:/oyun/ses/sesler.json","w",encoding="utf-8"),ensure_ascii=False); print("hesaptaki ses",len(v)); print([ (x["name"][:40],x.get("category")) for x in v][:60])
    try: m=cagir("GET","/v1/models"); print([(x["model_id"],x.get("maximum_text_length_per_request"),(x.get("model_rates") or {}).get("character_cost_multiplier"),any(l["language_id"]=="tr" for l in x.get("languages",[]))) for x in m])
    except Exception as e: print(e)
