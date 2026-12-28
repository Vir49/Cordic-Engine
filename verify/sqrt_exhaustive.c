/* Exhaustive check of cordic_sqrt over the whole supported range,
 * a = A_MIN..A_MAX (every Q3.28 code), W=32, GUARD=4.
 * For each distinct constant table (ITER 1..13, and 28 which covers every
 * prefix 14..28) it records the largest |x|,|y| reached in any iteration,
 * with 64-bit arithmetic (no wrapping).  If that stays below the 36-bit
 * HEADROOM=0 datapath limit and the rounded root fits 32 bits, then nothing
 * wraps or saturates, so HEADROOM=0 and HEADROOM=2 are bit-identical.
 * Build: cc -O3 -march=native -fopenmp sqrt_exhaustive.c
 * With argument "vectors": print "a root" samples to check against RTL.   */
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>

static const int64_t C[15] = {0,89478485,95443718,96958697,97338928,97720649,
 97816172,97840059,97846031,97847524,97847897,97847991,97848014,97848020,97848023};

static inline int64_t model(int32_t a, int iter, const int *sh, int64_t c, int64_t *peak)
{
    int64_t x = (int64_t)(int32_t)(a + c) * 16, y = (int64_t)(int32_t)(a - c) * 16, m = 0;
    for (int i = 0; i < iter; i++) {
        int64_t xs = x >> sh[i], ys = y >> sh[i], d = y >> 63;      /* -1 if y<0 */
        int64_t nx = x - ((ys ^ d) - d);         /* y<0: x+ys, else x-ys */
        int64_t ny = y - ((xs ^ d) - d);         /* y<0: y+xs, else y-xs */
        x = nx; y = ny;
        int64_t ax = x < 0 ? -x : x, ay = y < 0 ? -y : y;
        m = ax > m ? ax : m; m = ay > m ? ay : m;
    }
    int64_t ix = (int64_t)(int32_t)(a + c) * 16, iy = (int64_t)(int32_t)(a - c) * 16;
    ix = llabs(ix); iy = llabs(iy);
    m = ix > m ? ix : m; m = iy > m ? iy : m;
    if (peak && m > *peak) *peak = m;
    return (x >> 4) + ((x >> 3) & 1);
}

int main(int argc, char **argv)
{
    const int32_t A_MIN = 10737418, A_MAX = 912680550;
    int sh[28], n = 0, s = 1, bad = 0;
    while (n < 28) { sh[n++] = s; if ((s == 4 || s == 13) && n < 28) sh[n++] = s; s++; }

    if (argc > 1 && !strcmp(argv[1], "vectors")) {
        for (int i = 0; i < 20000; i++) {
            int32_t a = A_MIN + (int32_t)(((int64_t)i * (A_MAX - A_MIN)) / 19999);
            printf("%08x %08x\n", (uint32_t)a, (uint32_t)model(a, 28, sh, C[14], 0));
        }
        return 0;
    }
    int iters[14] = {1,2,3,4,5,6,7,8,9,10,11,12,13,28};
    for (int k = 0; k < 14; k++) {
        int iter = iters[k];
        int64_t c = C[iter > 14 ? 14 : iter], peak = 0, lo = INT64_MAX, hi = INT64_MIN;
        #pragma omp parallel for reduction(max:peak,hi) reduction(min:lo)
        for (int32_t a = A_MIN; a <= A_MAX; a++) {
            int64_t r = model(a, iter, sh, c, &peak);
            if (r < lo) lo = r;
            if (r > hi) hi = r;
        }
        int ok = peak < (1LL << 35) && lo >= INT32_MIN && hi <= INT32_MAX;
        bad |= !ok;
        printf("ITER=%2d inputs=%d peak|x,y|=%.6f (limit 8.0) root=[%.6f, %.6f] %s\n",
               iter, A_MAX - A_MIN + 1, peak / 4294967296.0,
               lo / 268435456.0, hi / 268435456.0, ok ? "OK" : "OVERFLOW");
        fflush(stdout);
    }
    puts(bad ? "EXHAUSTIVE: FAIL" : "EXHAUSTIVE: PASS");
    return bad;
}
