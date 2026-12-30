package e

func f(s []byte, n int64) int64 {
	t := int64(0)
	for i := int64(0); i < n; i++ {
		t += s
	}
	return t
}
