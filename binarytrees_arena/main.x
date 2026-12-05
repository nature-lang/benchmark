import allocator as ac
import libc

type node_t = struct {
    i32 item
    i32 left
    i32 right
}

const max_depth = 20
// The assembly uses the layout of three consecutive i32 fields.
const node_size = 12
const left_offset = 4
const right_offset = 8

#target linux
const bench_clock = libc.CLOCK_MONOTONIC

#target darwin
const bench_clock = 6 // CLOCK_MONOTONIC on Darwin

// Reserve a slot at the cursor and return the cursor after the entire subtree.
// The right child starts at the cursor returned by the left subtree.
asm build_subtree(ptr<node_t> nodes, i32 capacity, i32 item, i32 depth, i32 index):i32 {
    BUGE index, capacity, invalid_index
    i64 offset = UEXT index
    offset = MUL offset, node_size
    ptr<node_t> node = ADD nodes, offset
    [node] = ST item
    i32 missing = -1
    BLE depth, 0, leaf

    i32 child_depth = SUB depth, 1
    i32 shift = 1
    shift = SHL shift, child_depth
    i32 left_item = SUB item, shift
    i32 right_item = ADD item, shift
    BEQ child_depth, 0, inline_leaves

    i32 left = ADD index, 1
    i32 right = CALL build_subtree(nodes, capacity, left_item, child_depth, left)
    i32 after_right = CALL build_subtree(nodes, capacity, right_item, child_depth, right)
    [node + left_offset] = ST left
    [node + right_offset] = ST right
    RET after_right

inline_leaves:
    // Inline the two depth-zero calls. Each takes the next slot from the cursor.
    i32 left_index = ADD index, 1
    BUGE left_index, capacity, invalid_index
    i32 right_index = ADD left_index, 1
    [node + node_size] = ST left_item
    [node + node_size + left_offset] = ST missing
    [node + node_size + right_offset] = ST missing

    BUGE right_index, capacity, invalid_index
    i32 after_leaves = ADD right_index, 1
    [node + node_size * 2] = ST right_item
    [node + node_size * 2 + left_offset] = ST missing
    [node + node_size * 2 + right_offset] = ST missing

    [node + left_offset] = ST left_index
    [node + right_offset] = ST right_index
    RET after_leaves

leaf:
    [node + left_offset] = ST missing
    [node + right_offset] = ST missing
    i32 after_leaf = ADD index, 1
    RET after_leaf

invalid_index:
    CALL libc.abort()
    RET 0
}

asm build_tree(ptr<node_t> nodes, ptr<i32> used, i32 capacity, i32 item, i32 depth):i32 {
    i32 root = LD [used]
    i32 next_index = CALL build_subtree(nodes, capacity, item, depth, root)
    [used] = ST next_index
    RET root
}

// Visit both child links independently. Inline the immediate left child and
// reuse the current frame for the final right-child traversal.
asm tree_sum(ptr<node_t> nodes, i32 capacity, i32 index):u32 {
    u32 total = 0
    i64 stride = node_size

visit:
    BUGE index, capacity, invalid_index
    i64 offset = UEXT index
    offset = MUL offset, stride
    ptr<node_t> node = ADD nodes, offset
    u32 item = LD [node]
    i32 left = LD [node + left_offset]
    i32 right = LD [node + right_offset]
    item = ADD item, 1
    total = ADD total, item
    BLT left, 0, visit_right

    BUGE left, capacity, invalid_index
    i64 child_offset = UEXT left
    child_offset = MUL child_offset, stride
    ptr<node_t> child = ADD nodes, child_offset
    u32 child_item = LD [child]
    i32 child_left = LD [child + left_offset]
    i32 child_right = LD [child + right_offset]
    child_item = ADD child_item, 1
    total = ADD total, child_item
    BLT child_left, 0, visit_child_right

    u32 child_left_sum = CALL tree_sum(nodes, capacity, child_left)
    total = ADD total, child_left_sum

visit_child_right:
    BLT child_right, 0, visit_right
    u32 child_right_sum = CALL tree_sum(nodes, capacity, child_right)
    total = ADD total, child_right_sum

visit_right:
    BLT right, 0, done
    index = right
    JMP visit

invalid_index:
    CALL libc.abort()
    RET 0
done:
    RET total
}

// Check the full pre-order layout in the smoke run. The sum alone can miss
// changes to links or items that cancel each other out.
fn verify_tree(vec<node_t> nodes, i32 index, i32 item, i32 depth):i32 {
    var node = nodes[index]
    if node.item != item {
        libc.abort()
    }
    if depth == 0 {
        if node.left != -1 || node.right != -1 {
            libc.abort()
        }
        return index + 1
    }
    i32 shift = (1 as i32) << (depth - 1)
    i32 left = index + 1
    i32 right = verify_tree(nodes, left, item - shift, depth - 1)
    if node.left != left || node.right != right {
        libc.abort()
    }
    return verify_tree(nodes, right, item + shift, depth - 1)
}

fn run(ptr<node_t> nodes, i32 capacity, i32 depth, int iterations):u32 {
    u32 checksum = 0
    for int i = 0; i < iterations; i += 1 {
        i32 used = 0
        i32 root = build_tree(nodes, &used, capacity, 0, depth)
        checksum += tree_sum(nodes, capacity, root)
    }
    return checksum
}

fn monotonic_ns():i64 {
    var stamp = libc.timespec{}
    if libc.clock_gettime(bench_clock, &stamp) != 0 {
        libc.exit(1)
    }
    return stamp.tv_sec * 1000000000 + stamp.tv_nsec
}

fn main() {
    bool smoke = (libc.getenv('LANGARENA_SMOKE'.to_cstr()) as anyptr) != null
    i32 depth = smoke ? 4 : max_depth
    int iterations = smoke ? 3 : 30
    int warmup = smoke ? 1 : 6
    i32 capacity = (1 << (depth + 1)) - 1
    var nodes = vec<node_t>.alloc(&ac.heap, node_t{}, capacity as int)
    defer nodes.deinit()
    ptr<node_t> base = &nodes[0]

    u32 checksum = run(base, capacity, depth, warmup)
    i64 start = monotonic_ns()
    checksum += run(base, capacity, depth, iterations)
    i64 elapsed = monotonic_ns() - start
    if smoke && verify_tree(nodes, 0, 0, depth) != capacity {
        libc.abort()
    }
    println(checksum, elapsed)
}
