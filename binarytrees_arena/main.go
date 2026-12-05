package main

import (
	"fmt"
	"os"
	"time"
)

type node struct {
	item  int32
	left  int32
	right int32
}

type arena struct {
	nodes []node
	used  int32
}

func (a *arena) buildTree(item, depth int32) int32 {
	index := a.used
	a.used++
	a.nodes[index] = node{item: item, left: -1, right: -1}
	if depth > 0 {
		shift := int32(1) << (depth - 1)
		left := a.buildTree(item-shift, depth-1)
		right := a.buildTree(item+shift, depth-1)
		node := &a.nodes[index]
		node.left = left
		node.right = right
	}
	return index
}

func (a *arena) treeSum(index int32) uint32 {
	node := a.nodes[index]
	total := uint32(node.item) + 1
	if node.left >= 0 {
		total += a.treeSum(node.left)
	}
	if node.right >= 0 {
		total += a.treeSum(node.right)
	}
	return total
}

func (a *arena) run(depth int32, iterations int) uint32 {
	var checksum uint32
	for i := 0; i < iterations; i++ {
		a.used = 0
		root := a.buildTree(0, depth)
		checksum += a.treeSum(root)
	}
	return checksum
}

func main() {
	depth, iterations, warmup := int32(20), 30, 6
	if _, smoke := os.LookupEnv("LANGARENA_SMOKE"); smoke {
		depth, iterations, warmup = 4, 3, 1
	}
	capacity := (1 << (depth + 1)) - 1
	a := arena{nodes: make([]node, capacity)}

	checksum := a.run(depth, warmup)
	start := time.Now()
	checksum += a.run(depth, iterations)
	elapsed := time.Since(start).Nanoseconds()
	fmt.Println(checksum, elapsed)
}
