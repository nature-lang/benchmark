// rustc -C opt-level=3 inline.rs: the loops of same.rs, with the terms that have an argument up to 7 run in place
// instead of a call, they are 94% of the calls of same.rs
#[inline(never)]
fn fib_add(n: i64) -> i64 {
    let mut s = 0;
    let mut a = n;
    while a > 2 {
        let mut b = a - 1;
        while b > 2 {
            let mut c = b - 1;
            while c > 2 {
                let mut d = c - 1;
                while d > 8 {
                    s += fib_add(d - 1);
                    d -= 2;
                }
                while d > 4 {
                    let mut t = 1;
                    let mut x = d - 1;
                    while x > 2 {
                        let mut y = x - 1;
                        while y > 2 {
                            let mut z = y - 1;
                            while z > 2 {
                                if z > 3 {
                                    t += 1;
                                    if z > 4 {
                                        t += 1;
                                    }
                                }
                                t += 1;
                                z -= 2;
                            }
                            t += 1;
                            y -= 2;
                        }
                        t += 1;
                        x -= 2;
                    }
                    s += t;
                    d -= 2;
                }
                if d > 2 {
                    s += 1;
                    if d > 3 {
                        s += 1;
                    }
                }
                s += 1;
                c -= 2;
            }
            s += 1;
            b -= 2;
        }
        s += 1;
        a -= 2;
    }
    s + 1
}

fn main() {
    let n: i64 = 45;
    println!("{}", if n <= 1 { n } else { fib_add(n) });
}
