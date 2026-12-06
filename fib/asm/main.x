// fib(45) from the recursion, term by term, with the loops of same.c: a call for every term of the innermost loop.
//
// No abi, the same on every target: fib_rec calls itself with CALL, which moves and saves nothing. The sum stays in R0
// for the whole recursion and no call returns a value, the argument goes in R1. The compiler saves the return address
// and S0, which holds the innermost loop. The other loops are in R1..R3, which a call overwrites, and are saved once,
// right before the innermost loop starts calling.
asm fib_rec() {
    BLE R1, 2, done

loop_a:
    i64 R2 = SUB R1, 1
    BLE R2, 2, end_a
loop_b:
    i64 R3 = SUB R2, 1
    BLE R3, 2, end_b
loop_c:
    i64 S0 = SUB R3, 1
    BLE S0, 2, end_c
    SP = SUB SP, 32
    [SP] = ST R1
    [SP + 8] = ST R2
    [SP + 16] = ST R3
loop_d:
    R1 = SUB S0, 1
    CALL fib_rec
    S0 = SUB S0, 2
    BGT S0, 2, loop_d
    R1 = LD [SP]
    R2 = LD [SP + 8]
    R3 = LD [SP + 16]
    SP = ADD SP, 32
end_c:
    R0 = ADD R0, 1
    R3 = SUB R3, 2
    BGT R3, 2, loop_c
end_b:
    R0 = ADD R0, 1
    R2 = SUB R2, 2
    BGT R2, 2, loop_b
end_a:
    R0 = ADD R0, 1
    R1 = SUB R1, 2
    BGT R1, 2, loop_a
done:
    R0 = ADD R0, 1
    RET
}

// the abi entry
asm fib_add(i64 n):i64 {
    i64 R1 = n
    i64 R0 = 0
    CALL fib_rec
    RET R0
}

fn fib(i64 n):i64 {
    return n <= 1 ? n : fib_add(n)
}

fn main() {
    println(fib(45))
}
