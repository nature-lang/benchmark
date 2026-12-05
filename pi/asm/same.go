package main

import (
	"fmt"
	"os"
	"strconv"
	"strings"
)

// the algorithm of pi.x without SIMD: 8 contiguous chunks, one variable per chunk
func main() {
	text, _ := os.ReadFile("rounds.txt")
	rounds, _ := strconv.ParseInt(strings.TrimSpace(string(text)), 10, 64)

	chunk := rounds / 16 * 2
	sum := 1.0
	if chunk > 0 {
		var d [8]float64
		for j := int64(0); j < 8; j++ {
			d[j] = float64(2*(2+j*chunk) - 1)
		}
		d0, d1, d2, d3, d4, d5, d6, d7 := d[0], d[1], d[2], d[3], d[4], d[5], d[6], d[7]
		e0, e1, e2, e3, e4, e5, e6, e7 := d0+2, d1+2, d2+2, d3+2, d4+2, d5+2, d6+2, d7+2
		var a0, a1, a2, a3, a4, a5, a6, a7 float64
		for k := chunk / 2; k > 0; k-- {
			a0 = a0 - 1/d0 + 1/e0
			a1 = a1 - 1/d1 + 1/e1
			a2 = a2 - 1/d2 + 1/e2
			a3 = a3 - 1/d3 + 1/e3
			a4 = a4 - 1/d4 + 1/e4
			a5 = a5 - 1/d5 + 1/e5
			a6 = a6 - 1/d6 + 1/e6
			a7 = a7 - 1/d7 + 1/e7
			d0, d1, d2, d3, d4, d5, d6, d7 = d0+4, d1+4, d2+4, d3+4, d4+4, d5+4, d6+4, d7+4
			e0, e1, e2, e3, e4, e5, e6, e7 = e0+4, e1+4, e2+4, e3+4, e4+4, e5+4, e6+4, e7+4
		}
		sum += a0 + a1 + a2 + a3 + a4 + a5 + a6 + a7
	}

	for i := 2 + 8*chunk; i <= rounds+1; i++ {
		x := 1.0
		if i%2 == 0 {
			x = -1.0
		}
		sum += x / float64(2*i-1)
	}
	fmt.Printf("%.16f\n", sum*4.0)
}
