// rustc -C opt-level=3 same.rs: the same loops as the asm version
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
                while d > 2 {
                    s += fib_add(d - 1);
                    d -= 2;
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
