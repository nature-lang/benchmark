#![feature(portable_simd)]
use std::simd::f64x8;

// the algorithm of pi.x: 8 contiguous chunks in the lanes of one 8 lane vector
fn main() {
    let text = std::fs::read_to_string("rounds.txt").expect("rounds.txt");
    let rounds: i64 = text.trim().parse().unwrap();

    let chunk = rounds / 16 * 2;
    let mut sum = 1.0f64;
    if chunk > 0 {
        let one = f64x8::splat(1.0);
        let two = f64x8::splat(2.0);
        let mut d = f64x8::from_array(std::array::from_fn(|j| (2 * (2 + j as i64 * chunk) - 1) as f64));
        let mut a = f64x8::splat(0.0);
        let four = two + two;
        let mut e = d + two;
        for _ in 0..chunk / 2 {
            a = a - one / d;
            a = a + one / e;
            d = d + four;
            e = e + four;
        }
        let lanes = a.to_array();
        let mut s = lanes[0];
        for j in 1..8 {
            s += lanes[j];
        }
        sum += s;
    }

    let mut i = 2 + 8 * chunk;
    while i <= rounds + 1 {
        let x = if i % 2 == 0 { -1.0 } else { 1.0 };
        sum += x / (2 * i - 1) as f64;
        i += 1;
    }
    println!("{:.16}", sum * 4.0);
}
