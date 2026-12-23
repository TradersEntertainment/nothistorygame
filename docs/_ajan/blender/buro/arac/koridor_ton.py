# koridor_ton.py <giriş.exr> <çıkış.exr> : YALNIZ DENEME PROJESİ — koridor görüntüsüne odanın ton adımı (gölge serin, sarı-yeşil örtü kırık)
import sys, numpy as np, OpenEXR as X; sys.path.insert(0, "/root/is/blender"); import kenar
c = X.File(sys.argv[1]).channels(); A = (c["RGB"].pixels if "RGB" in c else c["RGBA"].pixels[..., :3] if "RGBA" in c else np.stack([c[k].pixels for k in "RGB"], -1)).astype(np.float32); L = np.maximum(A, 0) @ np.array([.2126, .7152, .0722], np.float32)
A = kenar.sogut(A, L, {"rg_us": 0.90, "rg_g": 1.12, "bg_g": 1.45, "k": 0.70, "a": 0.004, "b": 0.30}); X.File({"compression": X.ZIP_COMPRESSION, "type": X.scanlineimage}, {"RGB": np.ascontiguousarray(A.astype(np.float16))}).write(sys.argv[2])
