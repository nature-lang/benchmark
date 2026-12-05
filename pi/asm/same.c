#include <arm_neon.h>
#include <stdio.h>

// the algorithm of pi.x with NEON intrinsics (arm64): 8 contiguous chunks in 4 float64x2_t
int main(void) {
    FILE *f = fopen("rounds.txt", "r");
    long rounds = 0;
    if (!f || fscanf(f, "%ld", &rounds) != 1) {
        return 1;
    }
    fclose(f);

    long chunk = rounds / 16 * 2;
    double sum = 1.0;
    if (chunk > 0) {
        double init[8];
        for (int j = 0; j < 8; j++) {
            init[j] = (double) (2 * (2 + j * chunk) - 1);
        }
        float64x2_t one = vdupq_n_f64(1.0), two = vdupq_n_f64(2.0), four = vdupq_n_f64(4.0);
        float64x2_t d0 = vld1q_f64(init), d1 = vld1q_f64(init + 2), d2 = vld1q_f64(init + 4), d3 = vld1q_f64(init + 6);
        float64x2_t e0 = vaddq_f64(d0, two), e1 = vaddq_f64(d1, two), e2 = vaddq_f64(d2, two), e3 = vaddq_f64(d3, two);
        float64x2_t a0 = vdupq_n_f64(0), a1 = a0, a2 = a0, a3 = a0;
        for (long k = chunk / 2; k > 0; k--) {
            float64x2_t q0 = vdivq_f64(one, d0), q1 = vdivq_f64(one, d1), q2 = vdivq_f64(one, d2), q3 = vdivq_f64(one, d3);
            float64x2_t r0 = vdivq_f64(one, e0), r1 = vdivq_f64(one, e1), r2 = vdivq_f64(one, e2), r3 = vdivq_f64(one, e3);
            a0 = vsubq_f64(a0, q0);
            a1 = vsubq_f64(a1, q1);
            a2 = vsubq_f64(a2, q2);
            a3 = vsubq_f64(a3, q3);
            a0 = vaddq_f64(a0, r0);
            a1 = vaddq_f64(a1, r1);
            a2 = vaddq_f64(a2, r2);
            a3 = vaddq_f64(a3, r3);
            d0 = vaddq_f64(d0, four);
            d1 = vaddq_f64(d1, four);
            d2 = vaddq_f64(d2, four);
            d3 = vaddq_f64(d3, four);
            e0 = vaddq_f64(e0, four);
            e1 = vaddq_f64(e1, four);
            e2 = vaddq_f64(e2, four);
            e3 = vaddq_f64(e3, four);
        }
        double lanes[8];
        vst1q_f64(lanes, a0);
        vst1q_f64(lanes + 2, a1);
        vst1q_f64(lanes + 4, a2);
        vst1q_f64(lanes + 6, a3);
        double s = lanes[0];
        for (int j = 1; j < 8; j++) {
            s += lanes[j];
        }
        sum += s;
    }

    for (long i = 2 + 8 * chunk; i <= rounds + 1; i++) {
        double x = i % 2 == 0 ? -1.0 : 1.0;
        sum += x / (double) (2 * i - 1);
    }
    printf("%.16f\n", sum * 4.0);
    return 0;
}
