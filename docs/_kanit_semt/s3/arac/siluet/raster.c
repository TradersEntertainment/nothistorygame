/* küçük z-tamponlu çizici: görünürlük sayımı ve önizleme. gcc -O3 -shared -fPIC -o raster.so raster.c -lm */
#include <math.h>
#include <stdlib.h>
/* v: nt*9 dünya, M: 12 (satır: sağ, yukarı, -bakış; her biri 3 yön + öteleme), f: odak (piksel) → id (nt no), z */
void ciz(const float *v, int nt, const float *M, float fx, int W, int H, float yakin, int *id, float *zb, float *bb) {
  for (long i = 0; i < (long)W * H; i++) { id[i] = -1; zb[i] = 1e30f; }
  for (int t = 0; t < nt; t++) {
    float p[4][3]; float c[3][3]; int n = 0;
    for (int k = 0; k < 3; k++) { const float *q = v + t * 9 + k * 3;
      for (int r = 0; r < 3; r++) c[k][r] = M[r * 4] * q[0] + M[r * 4 + 1] * q[1] + M[r * 4 + 2] * q[2] + M[r * 4 + 3]; }
    float bar[4][3];
    for (int k = 0; k < 3; k++) { int l = (k + 1) % 3; float a = c[k][2], b = c[l][2];
      if (a >= yakin) { for (int r = 0; r < 3; r++) { p[n][r] = c[k][r]; bar[n][r] = r == k; } n++; }
      if ((a >= yakin) != (b >= yakin)) { float s = (yakin - a) / (b - a);
        for (int r = 0; r < 3; r++) { p[n][r] = c[k][r] + s * (c[l][r] - c[k][r]); bar[n][r] = (r == k) * (1 - s) + (r == l) * s; } n++; } }
    for (int f = 0; f + 2 < n; f++) {
      int ix[3] = {0, f + 1, f + 2}; float X[3], Y[3], iz[3];
      for (int k = 0; k < 3; k++) { iz[k] = 1.f / p[ix[k]][2]; X[k] = W * .5f + fx * p[ix[k]][0] * iz[k]; Y[k] = H * .5f - fx * p[ix[k]][1] * iz[k]; }
      float A = (X[1] - X[0]) * (Y[2] - Y[0]) - (X[2] - X[0]) * (Y[1] - Y[0]); if (A > -1e-9f) continue; /* arka yüz elenir */
      float x0 = fminf(X[0], fminf(X[1], X[2])), x1 = fmaxf(X[0], fmaxf(X[1], X[2])), y0 = fminf(Y[0], fminf(Y[1], Y[2])), y1 = fmaxf(Y[0], fmaxf(Y[1], Y[2]));
      int i0 = (int)fmaxf(0, floorf(x0 - .5f)), i1 = (int)fminf(W - 1, ceilf(x1)), j0 = (int)fmaxf(0, floorf(y0 - .5f)), j1 = (int)fminf(H - 1, ceilf(y1));
      for (int j = j0; j <= j1; j++) for (int i = i0; i <= i1; i++) {
        float px = i + .5f, py = j + .5f;
        float w0 = ((X[1] - px) * (Y[2] - py) - (X[2] - px) * (Y[1] - py)) / A, w1 = ((X[2] - px) * (Y[0] - py) - (X[0] - px) * (Y[2] - py)) / A, w2 = 1 - w0 - w1;
        if (w0 < 0 || w1 < 0 || w2 < 0) continue;
        float q = w0 * iz[0] + w1 * iz[1] + w2 * iz[2], z = 1.f / q; long o = (long)j * W + i;
        if (z < zb[o]) { zb[o] = z; id[o] = t; if (bb) { float a0 = w0 * iz[0] * z, a1 = w1 * iz[1] * z, a2 = w2 * iz[2] * z;
          for (int r = 0; r < 3; r++) bb[o * 3 + r] = a0 * bar[ix[0]][r] + a1 * bar[ix[1]][r] + a2 * bar[ix[2]][r]; } } } } }
}
