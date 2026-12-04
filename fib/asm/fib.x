import arch.arm64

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

// fib_a and fib_b add fib(n) to x20 for n >= 2, with the loops of fib_add in same.c: fib(n) is
// fib(n - 1) + fib(n - 3) + ... while the argument stays >= 2, then 1, three levels run in place.
// A calling convention no ABI allows: fib_a keeps its loops in x19, x21..x23 and fib_b in x24..x27, and
// each only calls the other. A callee saves nothing on entry, so the many calls that never call again
// touch no memory. A copy saves the other copy's registers, its caller's loops, and its own return
// address once, right before its innermost loop starts calling, and takes them back when it ends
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
    @PUSH2(arm64.LR, arm64.X24)
    @PUSH2(arm64.X25, arm64.X26)
    @PUSH2(arm64.X27, arm64.XZR)
loop_3:
    arm64.X0 = SUB arm64.X23, 1
    CALL fib_b(arm64.X0)
    arm64.X23 = SUB arm64.X23, 2
    BGT arm64.X23, 2, loop_3
    @POP2(arm64.X27, arm64.XZR)
    @POP2(arm64.X25, arm64.X26)
    @POP2(arm64.LR, arm64.X24)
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
    @PUSH2(arm64.LR, arm64.X19)
    @PUSH2(arm64.X21, arm64.X22)
    @PUSH2(arm64.X23, arm64.XZR)
loop_3:
    arm64.X0 = SUB arm64.X27, 1
    CALL fib_a(arm64.X0)
    arm64.X27 = SUB arm64.X27, 2
    BGT arm64.X27, 2, loop_3
    @POP2(arm64.X23, arm64.XZR)
    @POP2(arm64.X21, arm64.X22)
    @POP2(arm64.LR, arm64.X19)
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

// n arrives in x0 and leaves in x0, the registers of the two copies belong to main and are saved once here
#target arm64
#naked
pub asm fib(i64 n): i64 {
    BLE n, 1, small
    @PUSH2(arm64.LR, arm64.X20)
    @PUSH2(arm64.X19, arm64.X21)
    @PUSH2(arm64.X22, arm64.X23)
    @PUSH2(arm64.X24, arm64.X25)
    @PUSH2(arm64.X26, arm64.X27)
    arm64.X20 = 0
    CALL fib_a(n)
    n = arm64.X20
    @POP2(arm64.X26, arm64.X27)
    @POP2(arm64.X24, arm64.X25)
    @POP2(arm64.X22, arm64.X23)
    @POP2(arm64.X19, arm64.X21)
    @POP2(arm64.LR, arm64.X20)
small:
    RET n
}
