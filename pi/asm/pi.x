// the terms in 8 contiguous chunks, one per lane, each summed in order: -1/d, +1/(d + 2), ...
// a - 1/d is a + -1/d bit for bit, so no register holds -1
// init: [1] * 8, [2] * 8 and the first denominators of lanes 0..7
pub asm leibniz8(ptr<[f64;24]> init, i64 pairs): f64 {
    f64x8 one = VLD [init]
    f64x8 two = VLD [init + 64]
    f64x8 d = VLD [init + 128]
    f64x8 a = 0
    f64x8 four = VADD two, two
    f64x8 e = VADD d, two
loop:
    f64x8 q = VDIV one, d
    f64x8 r = VDIV one, e
    a = VSUB a, q
    a = VADD a, r
    d = VADD d, four
    e = VADD e, four
    pairs = SUB pairs, 1
    BNE pairs, 0, loop

    // lane 0 first: it holds the head of the series
    stack [f64;8] lanes
    anyptr t = LEA lanes
    [t] = VST a
    f64 s = LD [t]
    f64 x = LD [t + 8]
    s = FADD s, x
    x = LD [t + 16]
    s = FADD s, x
    x = LD [t + 24]
    s = FADD s, x
    x = LD [t + 32]
    s = FADD s, x
    x = LD [t + 40]
    s = FADD s, x
    x = LD [t + 48]
    s = FADD s, x
    x = LD [t + 56]
    s = FADD s, x
    RET s
}
