#!/usr/bin/env python3
"""ist_esya.gdshader'a bir ek (topla.py'den SONRA, bir kez): boya. Köprü tahtası, top kundağı ve adamların giysisi aynı kahveydi;
köprünün tahtası güneşte ağarmış griye çekilir (bölüm bölüm biraz başka), öbür eşya aynı kalır."""
import sys
K = (sys.argv[1] if len(sys.argv) > 1 else ".") + "/assets/models/g/halic/ordu/ist_esya.gdshader"
s = open(K, encoding="utf-8").read()
if "uniform vec4 boya" in s: sys.exit("yama zaten var")
a = "uniform float ruzgar = 1.0;\n"; b = "	vec2 nm = q.xy * 2.0 - 1.0;\n"
assert s.count(a) == 1 and s.count(b) == 1
s = s.replace(a, a + "uniform vec4 boya = vec4(1.0, 1.0, 1.0, 0.0);      // rgb × parlaklık, a pay: ağarmış tahta\n")
s = s.replace(b, "	a0 = mix(a0, clamp(boya.rgb * dot(a0, vec3(0.35, 0.50, 0.15)), vec3(0.0), vec3(0.92)), boya.a);\n" + b)
open(K, "w", encoding="utf-8").write(s); print("tamam")
