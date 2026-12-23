import numpy as np, sys; from PIL import Image; from scipy import ndimage as nd
a=np.asarray(Image.open(sys.argv[1]))[...,1]/255.; Z=3.2+(np.arange(a.shape[0])+.5)/51.2; su=(a>0.5)&((Z>5.3)&(Z<14.7))[:,None]; l,n=nd.label(~su&((Z>5.3)&(Z<14.7))[:,None]); b=np.bincount(l.ravel())[1:]/51.2**2; print(sys.argv[1][-40:],"kuru ada (0,002–1,5 m²):",int(((b>0.002)&(b<1.5)).sum()),"su %.3f"%su.mean())
