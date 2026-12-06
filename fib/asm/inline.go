package main

// the loops of same.go, with the terms that have an argument up to 7 run in place instead of a call: they are 94%
// of the calls of same.go
func fibAdd(n int) int {
	s := 0
	for a := n; a > 2; a -= 2 {
		for b := a - 1; b > 2; b -= 2 {
			for c := b - 1; c > 2; c -= 2 {
				d := c - 1
				for ; d > 8; d -= 2 {
					s += fibAdd(d - 1)
				}
				for ; d > 4; d -= 2 {
					t := 1
					for x := d - 1; x > 2; x -= 2 {
						for y := x - 1; y > 2; y -= 2 {
							for z := y - 1; z > 2; z -= 2 {
								if z > 3 {
									t++
									if z > 4 {
										t++
									}
								}
								t++
							}
							t++
						}
						t++
					}
					s += t
				}
				if d > 2 {
					s++
					if d > 3 {
						s++
					}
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
