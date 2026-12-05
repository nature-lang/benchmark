use std::env;
use std::time::Instant;

#[derive(Clone, Copy, Default)]
#[repr(C)]
struct Node {
    item: i32,
    left: i32,
    right: i32,
}

struct Arena {
    nodes: Vec<Node>,
    used: i32,
}

impl Arena {
    fn build_tree(&mut self, item: i32, depth: i32) -> i32 {
        let index = self.used;
        self.used += 1;
        self.nodes[index as usize] = Node {
            item,
            left: -1,
            right: -1,
        };
        if depth > 0 {
            let shift = 1 << (depth - 1);
            let left = self.build_tree(item - shift, depth - 1);
            let right = self.build_tree(item + shift, depth - 1);
            let node = &mut self.nodes[index as usize];
            node.left = left;
            node.right = right;
        }
        index
    }

    fn tree_sum(&self, index: i32) -> u32 {
        let node = self.nodes[index as usize];
        let mut total = (node.item as u32).wrapping_add(1);
        if node.left >= 0 {
            total = total.wrapping_add(self.tree_sum(node.left));
        }
        if node.right >= 0 {
            total = total.wrapping_add(self.tree_sum(node.right));
        }
        total
    }

    fn run(&mut self, depth: i32, iterations: usize) -> u32 {
        let mut checksum = 0_u32;
        for _ in 0..iterations {
            self.used = 0;
            let root = self.build_tree(0, depth);
            checksum = checksum.wrapping_add(self.tree_sum(root));
        }
        checksum
    }
}

fn main() {
    let smoke = env::var_os("LANGARENA_SMOKE").is_some();
    let (depth, iterations, warmup) = if smoke { (4, 3, 1) } else { (20, 30, 6) };
    let capacity = (1 << (depth + 1)) - 1;
    let mut arena = Arena {
        nodes: vec![Node::default(); capacity],
        used: 0,
    };
    let mut checksum = arena.run(depth, warmup);
    let start = Instant::now();
    checksum = checksum.wrapping_add(arena.run(depth, iterations));
    let elapsed = start.elapsed().as_nanos();
    println!("{checksum} {elapsed}");
}
