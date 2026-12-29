def fill(s):
    x = 88172645463325252
    for i in range(len(s)):
        x = (x * 6364136223846793005 + 1442695040888963407) & M64
        s[i] = x >> 56


def fnv(s, h):
    for b in s:
        h = ((h ^ b) * 0x100000001B3) & M64
    return h


def fib(n):
    return n if n < 2 else fib(n - 1) + fib(n - 2)


def sieve(s):
    n = len(s)
    i = 2
    while i * i < n:
        if s[i] == 0:
            for j in range(i * i, n, i):
                s[j] = 1
        i += 1
    c = 0
    for i in range(2, n):
        if s[i] == 0:
            c += 1
    return c


def fill64(a, n):
    x = 88172645463325252
    for i in range(n):
        x = (x * 6364136223846793005 + 1442695040888963407) & M64
        a[i] = x >> 32


def ror(x, n):
    return (x >> n | x << 32 - n) & M32


def sha256(ctx, d):
    w = [0] * 64
    for o in range(0, len(d) - 63, 64):
        for t in range(16):
            w[t] = int.from_bytes(d[o + 4 * t : o + 4 * t + 4], "big")
        for t in range(16, 64):
            x = w[t - 15]
            s0 = ror(x, 7) ^ ror(x, 18) ^ x >> 3
            x = w[t - 2]
            s1 = ror(x, 17) ^ ror(x, 19) ^ x >> 10
            w[t] = (w[t - 16] + s0 + w[t - 7] + s1) & M32
        a, b, c, dd, e, f, g, h = ctx
        for t in range(64):
            s1 = ror(e, 6) ^ ror(e, 11) ^ ror(e, 25)
            t1 = h + s1 + (e & f ^ ~e & g) + K256[t] + w[t]
            s0 = ror(a, 2) ^ ror(a, 13) ^ ror(a, 22)
            t2 = s0 + (a & b ^ a & c ^ b & c)
            h, g, f, e, dd, c, b, a = g, f, e, (dd + t1) & M32, c, b, a, (t1 + t2) & M32
        for i, v in enumerate((a, b, c, dd, e, f, g, h)):
            ctx[i] = (ctx[i] + v) & M32


def qs(a, lo, hi):
    while lo < hi:
        p = a[(lo + hi) >> 1]
        i, j = lo, hi
        while i <= j:
            while a[i] < p:
                i += 1
            while a[j] > p:
                j -= 1
            if i <= j:
                a[i], a[j] = a[j], a[i]
                i += 1
                j -= 1
        if j - lo < hi - i:
            qs(a, lo, j)
            lo = i
        else:
            qs(a, i, hi)
            hi = j


def matmul(m, n):
    nn = n * n
    for i in range(n):
        for j in range(n):
            s = 0
            for k in range(n):
                s += m[i * n + k] * m[nn + k * n + j]
            m[2 * nn + i * n + j] = s & M64


# ---- harness
import sys
import time
from array import array

M32, M64 = 0xFFFFFFFF, 0xFFFFFFFFFFFFFFFF
K256 = (0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2)
H256 = (0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19)


def rec(n):
    return rec(n + 1) + n


def main():
    w = sys.argv[1] if len(sys.argv) > 1 else ""
    now = time.perf_counter
    r = None
    if w == "hash":
        b = bytearray(64 << 20)
        fill(b)
        t = now()
        r = 0xCBF29CE484222325
        for _ in range(4):
            r = fnv(b, r)
        t = now() - t
    elif w == "fib":
        t = now()
        r = fib(38)
        t = now() - t
    elif w == "sieve":
        b = bytearray(50000000)
        t = now()
        r = sieve(b)
        t = now() - t
    elif w == "sha":
        b = bytearray(32 << 20)
        fill(b)
        h = list(H256)
        t = now()
        sha256(h, b)
        t = now() - t
        r = h[0] << 32 | h[1]
    elif w == "qsort":
        n = 2000000
        a = array("Q", bytes(8 * n))
        fill64(a, n)
        t = now()
        qs(a, 0, n - 1)
        t = now() - t
        r = a[0] + a[n // 4] * 3 + a[n // 2] * 5 + a[n - 1] * 7
        if any(a[i - 1] > a[i] for i in range(1, n)):
            r = -1
    elif w == "matmul":
        n = 384
        m = array("Q", bytes(24 * n * n))
        fill64(m, 2 * n * n)
        t = now()
        matmul(m, n)
        t = now() - t
        r = sum(m[2 * n * n :]) & M64
    elif w == "oob":
        b = bytearray(16)
        fill(b)
        print("READ", b[int(sys.argv[2])])
    elif w == "div":
        print("DIV", 7 // int(sys.argv[2]))
    elif w == "rec":
        print("REC", rec(0))
    if r is not None:
        print(f"RESULT {r} {t * 1000:.1f}")


main()
