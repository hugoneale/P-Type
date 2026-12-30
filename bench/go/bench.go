package main

import (
	"encoding/binary"
	"fmt"
	"math/bits"
	"os"
	"strconv"
	"time"
)

func fill(s []byte) {
	x := uint64(88172645463325252)
	for i := range s {
		x = x*6364136223846793005 + 1442695040888963407
		s[i] = byte(x >> 56)
	}
}

func fnv(s []byte, h uint64) uint64 {
	for _, b := range s {
		h ^= uint64(b)
		h *= 0x100000001b3
	}
	return h
}

func fib(n int64) int64 {
	if n < 2 {
		return n
	}
	return fib(n-1) + fib(n-2)
}

func sieve(s []byte) int64 {
	n := len(s)
	for i := 2; i*i < n; i++ {
		if s[i] == 0 {
			for j := i * i; j < n; j += i {
				s[j] = 1
			}
		}
	}
	c := int64(0)
	for i := 2; i < n; i++ {
		if s[i] == 0 {
			c++
		}
	}
	return c
}

func fill64(a []uint64) {
	x := uint64(88172645463325252)
	for i := range a {
		x = x*6364136223846793005 + 1442695040888963407
		a[i] = x >> 32
	}
}

func sha256(ctx *[8]uint32, d []byte) {
	var w [64]uint32
	for ; len(d) >= 64; d = d[64:] {
		for t := 0; t < 16; t++ {
			w[t] = binary.BigEndian.Uint32(d[4*t:])
		}
		for t := 16; t < 64; t++ {
			x := w[t-15]
			s0 := bits.RotateLeft32(x, -7) ^ bits.RotateLeft32(x, -18) ^ x>>3
			x = w[t-2]
			s1 := bits.RotateLeft32(x, -17) ^ bits.RotateLeft32(x, -19) ^ x>>10
			w[t] = w[t-16] + s0 + w[t-7] + s1
		}
		a, b, c, dd, e, f, g, h := ctx[0], ctx[1], ctx[2], ctx[3], ctx[4], ctx[5], ctx[6], ctx[7]
		for t := 0; t < 64; t++ {
			s1 := bits.RotateLeft32(e, -6) ^ bits.RotateLeft32(e, -11) ^ bits.RotateLeft32(e, -25)
			t1 := h + s1 + (e&f ^ ^e&g) + K256[t] + w[t]
			s0 := bits.RotateLeft32(a, -2) ^ bits.RotateLeft32(a, -13) ^ bits.RotateLeft32(a, -22)
			t2 := s0 + (a&b ^ a&c ^ b&c)
			h, g, f, e, dd, c, b, a = g, f, e, dd+t1, c, b, a, t1+t2
		}
		ctx[0] += a
		ctx[1] += b
		ctx[2] += c
		ctx[3] += dd
		ctx[4] += e
		ctx[5] += f
		ctx[6] += g
		ctx[7] += h
	}
}

func qs(a []uint64, lo, hi int) {
	for lo < hi {
		p := a[(lo+hi)>>1]
		i, j := lo, hi
		for i <= j {
			for a[i] < p {
				i++
			}
			for a[j] > p {
				j--
			}
			if i <= j {
				a[i], a[j] = a[j], a[i]
				i++
				j--
			}
		}
		if j-lo < hi-i {
			qs(a, lo, j)
			lo = i
		} else {
			qs(a, i, hi)
			hi = j
		}
	}
}

func matmul(m []uint64, n int) {
	nn := n * n
	for i := 0; i < n; i++ {
		for j := 0; j < n; j++ {
			s := uint64(0)
			for k := 0; k < n; k++ {
				s += m[i*n+k] * m[nn+k*n+j]
			}
			m[2*nn+i*n+j] = s
		}
	}
}

// ---- harness
var K256 = [64]uint32{0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070, 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2}
var H256 = [8]uint32{0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19}

func rec(n int64) int64 { return rec(n+1) + n }

func main() {
	w := ""
	if len(os.Args) > 1 {
		w = os.Args[1]
	}
	var t time.Time
	var r uint64
	var ms float64
	stop := func() { ms = float64(time.Since(t).Nanoseconds()) / 1e6 }
	switch w {
	case "hash":
		b := make([]byte, 64<<20)
		fill(b)
		t = time.Now()
		r = 0xcbf29ce484222325
		for k := 0; k < 4; k++ {
			r = fnv(b, r)
		}
		stop()
	case "fib":
		t = time.Now()
		r = uint64(fib(38))
		stop()
	case "sieve":
		b := make([]byte, 50000000)
		t = time.Now()
		r = uint64(sieve(b))
		stop()
	case "sha":
		b := make([]byte, 32<<20)
		fill(b)
		h := H256
		t = time.Now()
		sha256(&h, b)
		stop()
		r = uint64(h[0])<<32 | uint64(h[1])
	case "qsort":
		n := 2000000
		a := make([]uint64, n)
		fill64(a)
		t = time.Now()
		qs(a, 0, n-1)
		stop()
		r = a[0] + a[n/4]*3 + a[n/2]*5 + a[n-1]*7
		for i := 1; i < n; i++ {
			if a[i-1] > a[i] {
				r ^= 1
			}
		}
	case "matmul":
		n := 384
		m := make([]uint64, 3*n*n)
		fill64(m[:2*n*n])
		t = time.Now()
		matmul(m, n)
		stop()
		for _, v := range m[2*n*n:] {
			r += v
		}
	case "oob":
		b := make([]byte, 16)
		fill(b)
		i, _ := strconv.Atoi(os.Args[2])
		fmt.Println("READ", b[i])
		return
	case "div":
		z, _ := strconv.Atoi(os.Args[2])
		fmt.Println("DIV", 7/z)
		return
	case "rec":
		fmt.Println("REC", rec(0))
		return
	default:
		return
	}
	fmt.Printf("RESULT %d %.1f\n", r, ms)
}
