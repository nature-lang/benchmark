// Evaluate the same nested recurrence as the C, Rust, and Go versions.
//
// A term with an argument up to 7 calls nothing again, and about 85% of the calls of the plain recurrence are
// such terms. Its loops run in place at the call, so only a term with an argument of 8 or more calls fib_add.
asm fib_add(i64 n):i64 {
    i64 S0 = 1
    i64 S1 = n
    BLE S1, 2, done

loop_a:
    i64 S2 = SUB S1, 1
    BLE S2, 2, end_a
loop_b:
    i64 S3 = SUB S2, 1
    BLE S3, 2, end_b
loop_c:
    i64 S4 = SUB S3, 1
    BLE S4, 2, end_c
    BLE S4, 4, inline_tail

    // the terms of this level come with a falling argument S4 - 1: first the ones that call fib_add, then the
    // ones that run in place
loop_d:
    BLE S4, 8, shallow
deep:
    i64 next = SUB S4, 1
    i64 sum = fib_add(next)
    S0 = ADD S0, sum
    S4 = SUB S4, 2
    BGT S4, 8, deep

    // the loops of fib(x) with x of 4 to 7, added to S0
shallow:
    S0 = ADD S0, 1
    i64 x = SUB S4, 1
la:
    i64 y = SUB x, 1
    BLE y, 2, ea
lb:
    i64 z = SUB y, 1
    BLE z, 2, eb
lc:
    BLE z, 3, ec
    S0 = ADD S0, 1
    BLE z, 4, ec
    S0 = ADD S0, 1
ec:
    S0 = ADD S0, 1
    z = SUB z, 2
    BGT z, 2, lc
eb:
    S0 = ADD S0, 1
    y = SUB y, 2
    BGT y, 2, lb
ea:
    S0 = ADD S0, 1
    x = SUB x, 2
    BGT x, 2, la
    S4 = SUB S4, 2
    BGT S4, 4, shallow

inline_tail:
    S0 = ADD S0, 1
    BLE S4, 3, end_c
    S0 = ADD S0, 1
end_c:
    S0 = ADD S0, 1
    S3 = SUB S3, 2
    BGT S3, 2, loop_c
end_b:
    S0 = ADD S0, 1
    S2 = SUB S2, 2
    BGT S2, 2, loop_b
end_a:
    S0 = ADD S0, 1
    S1 = SUB S1, 2
    BGT S1, 2, loop_a
done:
    RET S0
}

fn fib(i64 n):i64 {
    return n <= 1 ? n : fib_add(n)
}

fn main() {
    println(fib(45))
}
