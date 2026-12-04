import libc
import "pi.x"

// value with ndigit significant digits as printf's %.*g, into buf
#linkid gcvt
fn gcvt(f64 value, i32 ndigit, anyptr buf):anyptr

fn main() {
    [u8;32] text = [0; 32]
    i32 fd = libc.open('rounds.txt'.to_cstr(), libc.O_RDONLY, 0)
    libc.read(fd, &text as anyptr, 31)
    libc.close(fd)
    int rounds = libc.atol(&text as libc.cstr)

    // the terms i = 2 .. rounds + 1 as in speed-comparison's C, Rust and Zig: 8 chunks of an even length in asm,
    // the rest here
    int chunk = rounds / 16 * 2
    f64 sum = 1.0
    if chunk > 0 {
        [f64;24] init = [0.0; 24]
        for int j = 0; j < 8; j += 1 {
            init[j] = 1.0
            init[8 + j] = 2.0
            init[16 + j] = (2 * (2 + j * chunk) - 1) as f64
        }
        sum += pi.leibniz8(&init, chunk / 2)
    }

    for int i = 2 + 8 * chunk; i <= rounds + 1; i += 1 {
        f64 x = i % 2 == 0 ? -1.0 : 1.0
        sum += x / (2 * i - 1) as f64
    }

    // sum * 4 with 16 digits after the point: 17 significant digits as it is between 1 and 10, %g drops
    // trailing zeros
    [u8;64] out = [0; 64]
    gcvt(sum * 4.0, 17, &out as anyptr)
    int n = libc.strlen(&out as libc.cstr) as int
    int point = 0
    for out[point] != 46 {
        point += 1
    }
    for n < point + 17 {
        out[n] = 48
        n += 1
    }
    out[n] = 10
    n += 1
    libc.write(1, &out as anyptr, n as u64)
}
