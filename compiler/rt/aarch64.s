// P-Type runtime: bulk vector helpers for AArch64 (scalar loops; NEON is future work). Position independent.
// ABI: AAPCS64, bufs as (ptr, len) pairs in x0.., integer operand next. x0 = 0 ok / 1 refused, or the result.
	.text
base:
	.word vadd8-base, vadd16-base, vadd32-base, vadd64-base, vsub8-base, vsub16-base, vsub32-base, vsub64-base
	.word vand-base, vor-base, vxor-base, vminu8-base, vmaxu8-base, vcopy-base, vfill8-base, vsum8-base, veq-base, vfind8-base
	.word vf32add-base, vf32sub-base, vf32mul-base, vf32div-base, vf32scale-base, vf32axpy-base, vf32dot-base, vf32sum-base
vbad:	mov x0, #1
	ret
.macro OVL r
	cmp \r, x0
	b.eq 9f
	add x9, x0, x1
	cmp \r, x9
	b.hs 9f
	add x9, \r, x1
	cmp x0, x9
	b.hs 9f
	b vbad
9:
.endm
.macro LDX w, rt, rn, rm
.if \w == 1
	ldrb w\rt, [\rn, \rm]
.elseif \w == 2
	ldrh w\rt, [\rn, \rm]
.elseif \w == 4
	ldr w\rt, [\rn, \rm]
.else
	ldr x\rt, [\rn, \rm]
.endif
.endm
.macro STX w, rt, rn, rm
.if \w == 1
	strb w\rt, [\rn, \rm]
.elseif \w == 2
	strh w\rt, [\rn, \rm]
.elseif \w == 4
	str w\rt, [\rn, \rm]
.else
	str x\rt, [\rn, \rm]
.endif
.endm
.macro BIN name, w, kind
\name:
	cmp x3, x1
	b.ne vbad
	cmp x5, x1
	b.ne vbad
.if \w > 1
	tst x1, #(\w-1)
	b.ne vbad
.endif
	OVL x2
	OVL x4
	mov x6, #0
1:	cmp x6, x1
	b.hs 2f
	LDX \w, 7, x2, x6
	LDX \w, 8, x4, x6
.if \kind == 0
	add x7, x7, x8
.elseif \kind == 1
	sub x7, x7, x8
.elseif \kind == 2
	and x7, x7, x8
.elseif \kind == 3
	orr x7, x7, x8
.elseif \kind == 4
	eor x7, x7, x8
.elseif \kind == 5
	cmp x7, x8
	csel x7, x7, x8, lo
.else
	cmp x7, x8
	csel x7, x7, x8, hi
.endif
	STX \w, 7, x0, x6
	add x6, x6, #\w
	b 1b
2:	mov x0, #0
	ret
.endm
	BIN vadd8, 1, 0
	BIN vadd16, 2, 0
	BIN vadd32, 4, 0
	BIN vadd64, 8, 0
	BIN vsub8, 1, 1
	BIN vsub16, 2, 1
	BIN vsub32, 4, 1
	BIN vsub64, 8, 1
	BIN vand, 1, 2
	BIN vor, 1, 3
	BIN vxor, 1, 4
	BIN vminu8, 1, 5
	BIN vmaxu8, 1, 6
vcopy:	cmp x3, x1
	b.ne vbad
	OVL x2
	mov x6, #0
1:	cmp x6, x1
	b.hs 2f
	ldrb w7, [x2, x6]
	strb w7, [x0, x6]
	add x6, x6, #1
	b 1b
2:	mov x0, #0
	ret
vfill8:	mov x6, #0
1:	cmp x6, x1
	b.hs 2f
	strb w2, [x0, x6]
	add x6, x6, #1
	b 1b
2:	mov x0, #0
	ret
vsum8:	mov x6, #0
	mov x7, #0
1:	cmp x6, x1
	b.hs 2f
	ldrb w8, [x0, x6]
	add x7, x7, x8
	add x6, x6, #1
	b 1b
2:	mov x0, x7
	ret
veq:	cmp x1, x3
	b.ne 3f
	mov x6, #0
1:	cmp x6, x1
	b.hs 2f
	ldrb w7, [x0, x6]
	ldrb w8, [x2, x6]
	cmp w7, w8
	b.ne 3f
	add x6, x6, #1
	b 1b
2:	mov x0, #1
	ret
3:	mov x0, #0
	ret
vfind8:	and x2, x2, #0xff
	mov x6, #0
1:	cmp x6, x1
	b.hs 2f
	ldrb w7, [x0, x6]
	cmp x7, x2
	b.eq 2f
	add x6, x6, #1
	b 1b
2:	mov x0, x6
	ret

// ---------------------------------------------------------------- f32 elements
// Every NaN that comes out is the one NaN 0x7FC00000. Element by element these are scalar loops; the sums use NEON.
.macro FCAN
	fcmp s0, s0
	b.vc 8f
	movz w10, #0x7fc0, lsl #16
	fmov s0, w10
8:
.endm
.macro FBIN name, ins
\name:	cmp x3, x1
	b.ne vbad
	cmp x5, x1
	b.ne vbad
	tst x1, #3
	b.ne vbad
	OVL x2
	OVL x4
	mov x6, #0
1:	cmp x6, x1
	b.hs 2f
	ldr s0, [x2, x6]
	ldr s1, [x4, x6]
	\ins s0, s0, s1
	FCAN
	str s0, [x0, x6]
	add x6, x6, #4
	b 1b
2:	mov x0, #0
	ret
.endm
	FBIN vf32add, fadd
	FBIN vf32sub, fsub
	FBIN vf32mul, fmul
	FBIN vf32div, fdiv
.macro FSC name, axpy
\name:	cmp x3, x1
	b.ne vbad
	tst x1, #3
	b.ne vbad
	OVL x2
	fmov s2, w4
	mov x6, #0
1:	cmp x6, x1
	b.hs 2f
	ldr s0, [x2, x6]
	fmul s0, s0, s2
.if \axpy
	ldr s1, [x0, x6]
	fadd s0, s1, s0
.endif
	FCAN
	str s0, [x0, x6]
	add x6, x6, #4
	b 1b
2:	mov x0, #0
	ret
.endm
	FSC vf32scale, 0
	FSC vf32axpy, 1
// eight running sums, element i into sum i mod 8 (v4 holds sums 0..3, v5 sums 4..7), then ((s0+s4)+(s2+s6)) + ((s1+s5)+(s3+s7)).
// A short last block is filled with zeros on the stack.
.macro FRED name, dot
\name:	cmp x1, #4
	b.ne vbad
.if \dot
	cmp x5, x3
	b.ne vbad
.endif
	tst x3, #3
	b.ne vbad
	movi v4.4s, #0
	movi v5.4s, #0
	mov x6, #0
1:	add x7, x6, #32
	cmp x7, x3
	b.hi 2f
	add x8, x2, x6
	ld1 {v0.4s, v1.4s}, [x8]
.if \dot
	add x8, x4, x6
	ld1 {v2.4s, v3.4s}, [x8]
	fmul v0.4s, v0.4s, v2.4s
	fmul v1.4s, v1.4s, v3.4s
.endif
	fadd v4.4s, v4.4s, v0.4s
	fadd v5.4s, v5.4s, v1.4s
	add x6, x6, #32
	b 1b
2:	cmp x6, x3
	b.hs 4f
	sub sp, sp, #64
	stp xzr, xzr, [sp]
	stp xzr, xzr, [sp, #16]
	stp xzr, xzr, [sp, #32]
	stp xzr, xzr, [sp, #48]
	mov x7, sp
3:	ldr w8, [x2, x6]
	str w8, [x7]
.if \dot
	ldr w8, [x4, x6]
	str w8, [x7, #32]
.endif
	add x6, x6, #4
	add x7, x7, #4
	cmp x6, x3
	b.lo 3b
	mov x8, sp
	ld1 {v0.4s, v1.4s}, [x8], #32
.if \dot
	ld1 {v2.4s, v3.4s}, [x8]
	fmul v0.4s, v0.4s, v2.4s
	fmul v1.4s, v1.4s, v3.4s
.endif
	fadd v4.4s, v4.4s, v0.4s
	fadd v5.4s, v5.4s, v1.4s
	add sp, sp, #64
4:	fadd v4.4s, v4.4s, v5.4s
	ext v0.16b, v4.16b, v4.16b, #8
	fadd v4.4s, v4.4s, v0.4s
	mov s1, v4.s[1]
	fadd s0, s4, s1
	FCAN
	str s0, [x0]
	mov x0, #0
	ret
.endm
	FRED vf32dot, 1
	FRED vf32sum, 0
