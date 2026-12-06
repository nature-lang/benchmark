// fib(45) from the recursion, term by term, with the loops of same.c: a call for every term of the innermost loop.
//
// fib_add is written three times, with the same algorithm: generic for any target, and for arm64 and amd64 with a
// calling convention of its own and the instructions of the arch.

import arch.arm64
import arch.amd64

#target !arm64
#target !amd64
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
loop_d:
    i64 next = SUB S4, 1
    i64 sum = fib_add(next)
    S0 = ADD S0, sum
    S4 = SUB S4, 2
    BGT S4, 2, loop_d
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

// stp a, b, [sp, #-16]!
#target arm64
macro PUSH2(a:reg64, b:reg64) -> {
    return 0xa9bf03e0 | (b.id << 10) | a.id
}

// ldp a, b, [sp], #16
#target arm64
macro POP2(a:reg64, b:reg64) -> {
    return 0xa8c103e0 | (b.id << 10) | a.id
}

// fib_a and fib_b run the loops of fib_add and keep them in disjoint registers, x19 and x21..x23 for fib_a and
// x24..x27 for fib_b, and each only calls the other. The sum stays in x20 for the whole recursion, no call returns a
// value. A callee saves nothing on entry, so a call that never calls again touches no memory. A copy saves the
// registers of the other one and its return address once, right before its innermost loop starts calling.
#target arm64
#naked
asm fib_a(i64 n) {
    arm64.X19 = n
    BLE arm64.X19, 2, end_0
loop_0:
    arm64.X21 = SUB arm64.X19, 1
    BLE arm64.X21, 2, end_1
loop_1:
    arm64.X22 = SUB arm64.X21, 1
    BLE arm64.X22, 2, end_2
loop_2:
    arm64.X23 = SUB arm64.X22, 1
    BLE arm64.X23, 2, end_3
    PUSH2 arm64.LR, arm64.X24
    PUSH2 arm64.X25, arm64.X26
    PUSH2 arm64.X27, arm64.XZR
loop_3:
    n = SUB arm64.X23, 1
    CALL fib_b
    arm64.X23 = SUB arm64.X23, 2
    BGT arm64.X23, 2, loop_3
    POP2 arm64.X27, arm64.XZR
    POP2 arm64.X25, arm64.X26
    POP2 arm64.LR, arm64.X24
end_3:
    arm64.X20 = ADD arm64.X20, 1
    arm64.X22 = SUB arm64.X22, 2
    BGT arm64.X22, 2, loop_2
end_2:
    arm64.X20 = ADD arm64.X20, 1
    arm64.X21 = SUB arm64.X21, 2
    BGT arm64.X21, 2, loop_1
end_1:
    arm64.X20 = ADD arm64.X20, 1
    arm64.X19 = SUB arm64.X19, 2
    BGT arm64.X19, 2, loop_0
end_0:
    arm64.X20 = ADD arm64.X20, 1
    RET
}

#target arm64
#naked
asm fib_b(i64 n) {
    arm64.X24 = n
    BLE arm64.X24, 2, end_0
loop_0:
    arm64.X25 = SUB arm64.X24, 1
    BLE arm64.X25, 2, end_1
loop_1:
    arm64.X26 = SUB arm64.X25, 1
    BLE arm64.X26, 2, end_2
loop_2:
    arm64.X27 = SUB arm64.X26, 1
    BLE arm64.X27, 2, end_3
    PUSH2 arm64.LR, arm64.X19
    PUSH2 arm64.X21, arm64.X22
    PUSH2 arm64.X23, arm64.XZR
loop_3:
    n = SUB arm64.X27, 1
    CALL fib_a
    arm64.X27 = SUB arm64.X27, 2
    BGT arm64.X27, 2, loop_3
    POP2 arm64.X23, arm64.XZR
    POP2 arm64.X21, arm64.X22
    POP2 arm64.LR, arm64.X19
end_3:
    arm64.X20 = ADD arm64.X20, 1
    arm64.X26 = SUB arm64.X26, 2
    BGT arm64.X26, 2, loop_2
end_2:
    arm64.X20 = ADD arm64.X20, 1
    arm64.X25 = SUB arm64.X25, 2
    BGT arm64.X25, 2, loop_1
end_1:
    arm64.X20 = ADD arm64.X20, 1
    arm64.X24 = SUB arm64.X24, 2
    BGT arm64.X24, 2, loop_0
end_0:
    arm64.X20 = ADD arm64.X20, 1
    RET
}

// the registers of the two copies belong to the caller of fib_add, they are saved once here
#target arm64
#naked
asm fib_add(i64 n): i64 {
    PUSH2 arm64.LR, arm64.X20
    PUSH2 arm64.X19, arm64.X21
    PUSH2 arm64.X22, arm64.X23
    PUSH2 arm64.X24, arm64.X25
    PUSH2 arm64.X26, arm64.X27
    arm64.X20 = 0
    CALL fib_a
    n = arm64.X20
    POP2 arm64.X26, arm64.X27
    POP2 arm64.X24, arm64.X25
    POP2 arm64.X22, arm64.X23
    POP2 arm64.X19, arm64.X21
    POP2 arm64.LR, arm64.X20
    RET n
}

// push r and pop r
#target amd64
macro PUSH(r:reg64) -> {
    if r.id < 8 {
        return [(0x50 + r.id) as u8]
    }
    return [0x41, (0x50 + (r.id & 7)) as u8]
}

#target amd64
macro POP(r:reg64) -> {
    if r.id < 8 {
        return [(0x58 + r.id) as u8]
    }
    return [0x41, (0x58 + (r.id & 7)) as u8]
}

// the same two copies for amd64: fib_a keeps its loops in r8..r11 and fib_b in r12..r15, the sum is in rax for the
// whole recursion. A copy pushes the registers of the other one right before its innermost loop starts calling.
#target amd64
#naked
asm fib_a(i64 n) {
    amd64.R8 = n
    BLE amd64.R8, 2, end_0
loop_0:
    amd64.R9 = SUB amd64.R8, 1
    BLE amd64.R9, 2, end_1
loop_1:
    amd64.R10 = SUB amd64.R9, 1
    BLE amd64.R10, 2, end_2
loop_2:
    amd64.R11 = SUB amd64.R10, 1
    BLE amd64.R11, 2, end_3
    PUSH amd64.R12
    PUSH amd64.R13
    PUSH amd64.R14
    PUSH amd64.R15
loop_3:
    n = SUB amd64.R11, 1
    CALL fib_b
    amd64.R11 = SUB amd64.R11, 2
    BGT amd64.R11, 2, loop_3
    POP amd64.R15
    POP amd64.R14
    POP amd64.R13
    POP amd64.R12
end_3:
    amd64.RAX = ADD amd64.RAX, 1
    amd64.R10 = SUB amd64.R10, 2
    BGT amd64.R10, 2, loop_2
end_2:
    amd64.RAX = ADD amd64.RAX, 1
    amd64.R9 = SUB amd64.R9, 2
    BGT amd64.R9, 2, loop_1
end_1:
    amd64.RAX = ADD amd64.RAX, 1
    amd64.R8 = SUB amd64.R8, 2
    BGT amd64.R8, 2, loop_0
end_0:
    amd64.RAX = ADD amd64.RAX, 1
    RET
}

#target amd64
#naked
asm fib_b(i64 n) {
    amd64.R12 = n
    BLE amd64.R12, 2, end_0
loop_0:
    amd64.R13 = SUB amd64.R12, 1
    BLE amd64.R13, 2, end_1
loop_1:
    amd64.R14 = SUB amd64.R13, 1
    BLE amd64.R14, 2, end_2
loop_2:
    amd64.R15 = SUB amd64.R14, 1
    BLE amd64.R15, 2, end_3
    PUSH amd64.R8
    PUSH amd64.R9
    PUSH amd64.R10
    PUSH amd64.R11
loop_3:
    n = SUB amd64.R15, 1
    CALL fib_a
    amd64.R15 = SUB amd64.R15, 2
    BGT amd64.R15, 2, loop_3
    POP amd64.R11
    POP amd64.R10
    POP amd64.R9
    POP amd64.R8
end_3:
    amd64.RAX = ADD amd64.RAX, 1
    amd64.R14 = SUB amd64.R14, 2
    BGT amd64.R14, 2, loop_2
end_2:
    amd64.RAX = ADD amd64.RAX, 1
    amd64.R13 = SUB amd64.R13, 2
    BGT amd64.R13, 2, loop_1
end_1:
    amd64.RAX = ADD amd64.RAX, 1
    amd64.R12 = SUB amd64.R12, 2
    BGT amd64.R12, 2, loop_0
end_0:
    amd64.RAX = ADD amd64.RAX, 1
    RET
}

// r12..r15 belong to the caller of fib_add, they are saved once here
#target amd64
#naked
asm fib_add(i64 n): i64 {
    PUSH amd64.R12
    PUSH amd64.R13
    PUSH amd64.R14
    PUSH amd64.R15
    amd64.RAX = 0
    CALL fib_a
    POP amd64.R15
    POP amd64.R14
    POP amd64.R13
    POP amd64.R12
    RET
}

fn fib(i64 n):i64 {
    return n <= 1 ? n : fib_add(n)
}

fn main() {
    println(fib(45))
}
