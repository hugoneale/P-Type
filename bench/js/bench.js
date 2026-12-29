// JavaScript has no fast 64-bit integer: BigInt is exact but slow. The timed kernels below use the quick exact forms
// (split words, sums that stay under 2^53) so that the comparison is with good JavaScript, not with BigInt.
function fill(s) {
  let x = 88172645463325252n;
  for (let i = 0; i < s.length; i++) {
    x = BigInt.asUintN(64, x * 6364136223846793005n + 1442695040888963407n);
    s[i] = Number(x >> 56n);
  }
}

function fnv(s, h) {
  let hi = Number(h >> 32n);
  let lo = Number(h & 0xffffffffn);
  for (let i = 0; i < s.length; i++) {
    lo = (lo ^ s[i]) >>> 0;
    const p = lo * 0x1b3;
    hi = (Math.imul(hi, 0x1b3) + (lo << 8) + Math.floor(p / 4294967296)) >>> 0;
    lo = p >>> 0;
  }
  return (BigInt(hi) << 32n) | BigInt(lo);
}

function fib(n) {
  return n < 2 ? n : fib(n - 1) + fib(n - 2);
}

function sieve(s) {
  const n = s.length;
  for (let i = 2; i * i < n; i++) {
    if (s[i] === 0) for (let j = i * i; j < n; j += i) s[j] = 1;
  }
  let c = 0;
  for (let i = 2; i < n; i++) if (s[i] === 0) c++;
  return c;
}

function fill64(a, n) {
  let x = 88172645463325252n;
  for (let i = 0; i < n; i++) {
    x = BigInt.asUintN(64, x * 6364136223846793005n + 1442695040888963407n);
    a[i] = Number(x >> 32n);
  }
}

function ror(x, n) {
  return (x >>> n) | (x << (32 - n));
}

function sha256(ctx, d) {
  const w = new Int32Array(64);
  for (let o = 0; o + 64 <= d.length; o += 64) {
    for (let t = 0; t < 16; t++) {
      const p = o + 4 * t;
      w[t] = (d[p] << 24) | (d[p + 1] << 16) | (d[p + 2] << 8) | d[p + 3];
    }
    for (let t = 16; t < 64; t++) {
      let x = w[t - 15];
      const s0 = ror(x, 7) ^ ror(x, 18) ^ (x >>> 3);
      x = w[t - 2];
      const s1 = ror(x, 17) ^ ror(x, 19) ^ (x >>> 10);
      w[t] = w[t - 16] + s0 + w[t - 7] + s1;
    }
    let [a, b, c, dd, e, f, g, h] = ctx;
    for (let t = 0; t < 64; t++) {
      const s1 = ror(e, 6) ^ ror(e, 11) ^ ror(e, 25);
      const t1 = (h + s1 + ((e & f) ^ (~e & g)) + K256[t] + w[t]) | 0;
      const s0 = ror(a, 2) ^ ror(a, 13) ^ ror(a, 22);
      const t2 = (s0 + ((a & b) ^ (a & c) ^ (b & c))) | 0;
      h = g;
      g = f;
      f = e;
      e = (dd + t1) | 0;
      dd = c;
      c = b;
      b = a;
      a = (t1 + t2) | 0;
    }
    ctx[0] += a;
    ctx[1] += b;
    ctx[2] += c;
    ctx[3] += dd;
    ctx[4] += e;
    ctx[5] += f;
    ctx[6] += g;
    ctx[7] += h;
  }
}

function qs(a, lo, hi) {
  while (lo < hi) {
    const p = a[(lo + hi) >> 1];
    let i = lo;
    let j = hi;
    while (i <= j) {
      while (a[i] < p) i++;
      while (a[j] > p) j--;
      if (i <= j) {
        const t = a[i];
        a[i] = a[j];
        a[j] = t;
        i++;
        j--;
      }
    }
    if (j - lo < hi - i) {
      qs(a, lo, j);
      lo = i;
    } else {
      qs(a, i, hi);
      hi = j;
    }
  }
}

function matmul(m, n, out) {
  const nn = n * n;
  for (let i = 0; i < n; i++) {
    for (let j = 0; j < n; j++) {
      let s0 = 0;
      let s1 = 0;
      let s2 = 0;
      for (let k = 0; k < n; k++) {
        const x = m[i * n + k];
        const y = m[nn + k * n + j];
        const xl = x & 0xffff;
        const xh = x >>> 16;
        const yl = y & 0xffff;
        const yh = y >>> 16;
        s0 += xl * yl;
        s1 += xl * yh + xh * yl;
        s2 += xh * yh;
      }
      out[i * n + j] = BigInt(s0) + (BigInt(s1) << 16n) + (BigInt(s2) << 32n);
    }
  }
}

// ---- harness
const K256 = [0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2];
const H256 = [0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19];
function rec(n) {
  return rec(n + 1) + n;
}
const w = process.argv[2] || "";
const now = () => Number(process.hrtime.bigint()) / 1e6;
let t, ms, r;
if (w === "hash") {
  const b = new Uint8Array(64 << 20);
  fill(b);
  t = now();
  r = 0xcbf29ce484222325n;
  for (let k = 0; k < 4; k++) r = fnv(b, r);
  ms = now() - t;
} else if (w === "fib") {
  t = now();
  r = fib(38);
  ms = now() - t;
} else if (w === "sieve") {
  const b = new Uint8Array(50000000);
  t = now();
  r = sieve(b);
  ms = now() - t;
} else if (w === "sha") {
  const b = new Uint8Array(32 << 20);
  fill(b);
  const h = Int32Array.from(H256);
  t = now();
  sha256(h, b);
  ms = now() - t;
  r = (BigInt(h[0] >>> 0) << 32n) | BigInt(h[1] >>> 0);
} else if (w === "qsort") {
  const n = 2000000;
  const a = new Uint32Array(n);
  fill64(a, n);
  t = now();
  qs(a, 0, n - 1);
  ms = now() - t;
  r = a[0] + a[n >> 2] * 3 + a[n >> 1] * 5 + a[n - 1] * 7;
  for (let i = 1; i < n; i++) if (a[i - 1] > a[i]) r = -1;
} else if (w === "matmul") {
  const n = 384;
  const m = new Uint32Array(2 * n * n);
  fill64(m, 2 * n * n);
  const out = new BigUint64Array(n * n);
  t = now();
  matmul(m, n, out);
  ms = now() - t;
  r = 0n;
  for (const v of out) r = BigInt.asUintN(64, r + v);
} else if (w === "oob") {
  const b = new Uint8Array(16);
  fill(b);
  console.log("READ", b[Number(process.argv[3])]);
} else if (w === "div") {
  console.log("DIV", 7 / Number(process.argv[3]));
} else if (w === "rec") {
  console.log("REC", rec(0));
}
if (r !== undefined) console.log(`RESULT ${r} ${ms.toFixed(1)}`);
