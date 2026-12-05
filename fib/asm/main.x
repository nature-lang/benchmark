// Evaluate the same nested recurrence as the C, Rust, and Go versions.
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
loop_d:
    i64 next = SUB S4, 1
    i64 part = CALL fib_add(next)
    S0 = ADD S0, part
    S4 = SUB S4, 2
    BGT S4, 4, loop_d

inline_tail:
    // The final iteration calls fib_add with 2 or 3. Inline its base work.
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
