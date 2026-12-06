// Evaluate the same nested recurrence as the C, Rust, and Go versions.
//
// A term with an argument up to 7 calls nothing again, and 94% of the calls of same.c are such terms. Its loops
// run in place at the call, so only a term with an argument of 8 or more calls fib_add.
//
// The routine is written twice: for amd64, where it spells out the instructions, and for the other targets.

import arch.amd64

// the encodings that asm mode has no name for, in the short forms. It has no flags, so a compare, an sbb and a jump
// that reads the flags of the instruction before it are spelled out here. A rel8 takes 2 bytes where the compiler's
// own jump takes 6

// push r
#target amd64
macro PUSH(r:reg64) -> {
    if r.id < 8 {
        return [(0x50 + r.id) as u8]
    }
    return [0x41, (0x50 + (r.id & 7)) as u8]
}

// pop r
#target amd64
macro POP(r:reg64) -> {
    if r.id < 8 {
        return [(0x58 + r.id) as u8]
    }
    return [0x41, (0x58 + (r.id & 7)) as u8]
}

// cmp r, imm8
#target amd64
macro CMP8(r:reg64, n:imm) -> {
    @assert(@fits_signed(n.val, 8), 'immediate does not fit in 8 bits')
    u8 rex = (0x48 | (r.id >> 3)) as u8
    u8 modrm = (0xf8 | (r.id & 7)) as u8
    return [rex, 0x83, modrm, n.val as u8]
}

// sub r, imm8
#target amd64
macro SUB8(inout r:reg64, n:imm) -> {
    @assert(@fits_signed(n.val, 8), 'immediate does not fit in 8 bits')
    u8 rex = (0x48 | (r.id >> 3)) as u8
    u8 modrm = (0xe8 | (r.id & 7)) as u8
    return [rex, 0x83, modrm, n.val as u8]
}

// sbb r, imm8: r - imm - CF, with -1 it adds 1 unless the compare before it set the carry
#target amd64
macro SBB8(inout r:reg64, n:imm) -> {
    @assert(@fits_signed(n.val, 8), 'immediate does not fit in 8 bits')
    u8 rex = (0x48 | (r.id >> 3)) as u8
    u8 modrm = (0xd8 | (r.id & 7)) as u8
    return [rex, 0x83, modrm, n.val as u8]
}

// test r, r
#target amd64
macro TEST(r:reg64) -> {
    u8 rex = (0x48 | ((r.id >> 3) << 2) | (r.id >> 3)) as u8
    u8 modrm = (0xc0 | ((r.id & 7) << 3) | (r.id & 7)) as u8
    return [rex, 0x85, modrm]
}

// lea dst, [src + disp8], src is not rsp or r12
#target amd64
macro LEA8(src:reg64, n:imm): (dst:reg64) -> {
    @assert(@fits_signed(n.val, 8), 'displacement does not fit in 8 bits')
    @assert((src.id & 7) != 4, 'rsp and r12 need a sib byte')
    u8 rex = (0x48 | ((dst.id >> 3) << 2) | (src.id >> 3)) as u8
    u8 modrm = (0x40 | ((dst.id & 7) << 3) | (src.id & 7)) as u8
    return [rex, 0x8d, modrm, n.val as u8]
}

// jg and jle with a rel8, which counts from the end of these 2 bytes
#target amd64
macro JG8(target:label) -> {
    i64 rel = target.offset - 2
    @assert(@fits_signed(rel, 8), 'branch target out of range')
    return [0x7f, rel as u8]
}

#target amd64
macro JLE8(target:label) -> {
    i64 rel = target.offset - 2
    @assert(@fits_signed(rel, 8), 'branch target out of range')
    return [0x7e, rel as u8]
}

// jg and jle with a rel32, which counts from the end of these 6 bytes
#target amd64
macro JG32(target:label) -> {
    u32 rel = (target.offset - 6) as u32
    return [0x0f, 0x8f, @bits(rel, 7, 0) as u8, @bits(rel, 15, 8) as u8, @bits(rel, 23, 16) as u8, @bits(rel, 31, 24) as u8]
}

#target amd64
macro JLE32(target:label) -> {
    u32 rel = (target.offset - 6) as u32
    return [0x0f, 0x8e, @bits(rel, 7, 0) as u8, @bits(rel, 15, 8) as u8, @bits(rel, 23, 16) as u8, @bits(rel, 31, 24) as u8]
}

// The loops below for amd64, written with the short encodings above. #naked keeps the instructions as written, so
// a jump can read the flags of the sub before it, and the compare plus two sbb replace the two branches of the
// innermost loop. The registers are r12..r15, which the entry saves, and the ones that are volatile on every
// amd64 target, so the register of the argument is all that depends on the abi.
#target amd64
#naked
asm fib_add(i64 n): i64 {
    @PUSH(amd64.R12)
    @PUSH(amd64.R13)
    @PUSH(amd64.R14)
    @PUSH(amd64.R15)
    SP = SUB SP, 8
    amd64.R12 = 1
    amd64.R13 = n
    @CMP8(amd64.R13, 2)
    @JLE32(done)

loop_a:
    amd64.R14 = @LEA8(amd64.R13, -1)
    @CMP8(amd64.R14, 2)
    @JLE32(end_a)
loop_b:
    amd64.R15 = @LEA8(amd64.R14, -1)
    @CMP8(amd64.R15, 2)
    @JLE32(end_b)
loop_c:
    amd64.RCX = @LEA8(amd64.R15, -1)
    @CMP8(amd64.RCX, 2)
    @JLE32(end_c)
    @CMP8(amd64.RCX, 4)
    @JLE32(inline_tail)

    // the terms of this level come with a falling argument RCX - 1: first the ones that call fib_add, then the
    // ones that run in place
loop_d:
    @CMP8(amd64.RCX, 8)
    @JLE8(shallow)
deep:
    [SP] = ST amd64.RCX
    n = @LEA8(amd64.RCX, -1)
    CALL fib_add
    amd64.RCX = LD [SP]
    @SUB8(amd64.RCX, 2)
    amd64.R12 = ADD amd64.R12, amd64.RAX
    @CMP8(amd64.RCX, 8)
    @JG8(deep)

    // the counters of the loops that run in place are 2 less than the values they stand for, so that the sub
    // that steps one sets the flags the jump after it reads
shallow:
    amd64.RDX = @LEA8(amd64.RCX, -3)
    amd64.R12 = ADD amd64.R12, 1
la:
    amd64.R8 = @LEA8(amd64.RDX, -1)
    @TEST(amd64.R8)
    @JLE8(ea)
lb:
    amd64.R9 = @LEA8(amd64.R8, -1)
    @TEST(amd64.R9)
    @JLE8(eb)
lc:
    @CMP8(amd64.R9, 2)
    @SBB8(amd64.R12, -1)
    @CMP8(amd64.R9, 3)
    @SBB8(amd64.R12, -1)
    amd64.R12 = ADD amd64.R12, 1
    @SUB8(amd64.R9, 2)
    @JG8(lc)
eb:
    amd64.R12 = ADD amd64.R12, 1
    @SUB8(amd64.R8, 2)
    @JG8(lb)
ea:
    amd64.R12 = ADD amd64.R12, 1
    @SUB8(amd64.RDX, 2)
    @JG8(la)
    @SUB8(amd64.RCX, 2)
    @CMP8(amd64.RCX, 4)
    @JG8(shallow)

inline_tail:
    @CMP8(amd64.RCX, 4)
    @SBB8(amd64.R12, -2)
end_c:
    @SUB8(amd64.R15, 2)
    amd64.R12 = ADD amd64.R12, 1
    @CMP8(amd64.R15, 2)
    @JG32(loop_c)
end_b:
    @SUB8(amd64.R14, 2)
    amd64.R12 = ADD amd64.R12, 1
    @CMP8(amd64.R14, 2)
    @JG32(loop_b)
end_a:
    @SUB8(amd64.R13, 2)
    amd64.R12 = ADD amd64.R12, 1
    @CMP8(amd64.R13, 2)
    @JG32(loop_a)
done:
    amd64.RAX = amd64.R12
    SP = ADD SP, 8
    @POP(amd64.R15)
    @POP(amd64.R14)
    @POP(amd64.R13)
    @POP(amd64.R12)
    RET
}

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
