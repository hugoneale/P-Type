; ---- the expression parser
fn lw_expr minp:i64 -> i64 !os
  lhs = lw_unary()
  loop
    i = lw_peek()
    if i < 0 break
    b = lw_bin(i)
    if (b >> 32) < minp break
    lw_take()
    ; left before right: a load or call on the left sees memory as it was before the right side runs
    a = lw_val(lhs, 0)
    rhs = lw_expr((b >> 32) + 1)
    v = lw_val(rhs, 0)
    s = vget(VLSP)
    lw_sw(b & 0xffffffff)
    lw_snode(a)
    lw_sc(32)
    lw_snode(v)
    lhs = lw_mk(1, s)
  end
  ret lhs
endfn

fn lw_unary -> i64 !os
  i = lw_peek()
  if lw_tis(i, 45) != 0
    lw_take()
    j = lw_peek()
    if j >= 0
      if lw_digit(lw_raw(lw_tstart(j))) != 0
        lw_take()
        s = vget(VLSP)
        lw_sc(45)
        lw_stok(j)
        ret lw_mk(0, s)
      end
    end
    v = lw_val(lw_unary(), 0)
    s = vget(VLSP)
    lw_sw(0x203020627573)
    lw_snode(v)
    ret lw_mk(1, s)
  end
  if lw_tis(i, 126) != 0
    lw_take()
    v = lw_val(lw_unary(), 0)
    s = vget(VLSP)
    lw_sw(0x20726f78)
    lw_snode(v)
    lw_sw(0x312d20)
    ret lw_mk(1, s)
  end
  if lw_tis(i, 40) != 0
    lw_take()
    e = lw_expr(1)
    lw_want(41)
    ret e
  end
  ret lw_atom()
endfn

fn lw_atom -> i64 !os
  g = static LARG
  i = lw_take()
  a = lw_tstart(i)
  n = lw_tlen(i)
  c = lw_raw(a)
  s = vget(VLSP)
  if lw_digit(c) != 0
    lw_stok(i)
    ret lw_mk(0, s)
  end
  if lw_alpha(c) == 0
    die(103)
  end
  j = lw_peek()
  if lw_tis(j, 40) != 0
    ; a call, or an operation written as one. The arguments wait in LARG, which nested calls share
    lw_take()
    base = vget(VLAP)
    top = base
    if lw_tis(lw_peek(), 41) == 0
      loop
        x = lw_val(lw_expr(1), 0)
        if top u>= 250
          die(101)
        end
        g.u64[top] = x
        top += 1
        vset(VLAP, top)
        if lw_tis(lw_peek(), 44) == 0 break
        lw_take()
      end
    end
    lw_want(41)
    vset(VLAP, base)
    f = lw_func(lw_pack(a, n))
    s = vget(VLSP)
    isop = 0
    if f != 0
      if f == top - base
        isop = 1
      end
    end
    if isop == 0
      lw_sw(0x206c6c6163)
    end
    lw_sraw(a, n)
    for k base top
      lw_sc(32)
      lw_snode(g.u64[k])
    end
    ret lw_mk(1, s)
  end
  if lw_tis(j, 91) != 0
    ; s[i] reads a byte, s.u32[i] at the width named
    w = lw_index(a, n)
    lw_take()
    x = lw_val(lw_expr(1), 0)
    lw_want(93)
    s = vget(VLSP)
    lw_sw(0x646c)
    lw_sw(w & 0xffffffff)
    lw_sc(32)
    lw_sraw(a, w >> 32)
    lw_sc(32)
    lw_snode(x)
    ret lw_mk(1, s)
  end
  lw_stok(i)
  ret lw_mk(0, s)
endfn

