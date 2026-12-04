package main

// the same loops as the asm version
func fibAdd(n int) int {
	s := 0
	for a := n; a > 2; a -= 2 {
		for b := a - 1; b > 2; b -= 2 {
			for c := b - 1; c > 2; c -= 2 {
				for d := c - 1; d > 2; d -= 2 {
					s += fibAdd(d - 1)
				}
				s++
			}
			s++
		}
		s++
	}
	return s + 1
}

func main() {
	println(fibAdd(45))
}
