; A small network learning to tell three groups of points apart, with lib/tn.p. Build: cat lib/tn.p examples/tn/mlp.p
; The caller makes the tensors in this order and then calls tn_mark:
;   0 x (rows x 2)   1 y (one class number per row)   2 w1 (2 x hidden)   3 b1 (hidden)   4 w2 (hidden x 3)   5 b2 (3)
; In PyTorch the same step reads:
;   loss = F.cross_entropy(torch.tanh(x @ w1 + b1) @ w2 + b2, y); loss.backward(); opt.step(); opt.zero_grad()

fn mlp_step m:buf lr:i64 -> i64
  call tn_reset m
  call tn_zero_grad m
  h = call tn_matmul m 0 2
  h = call tn_add m h 3
  h = call tn_tanh m h
  o = call tn_matmul m h 4
  o = call tn_add m o 5
  l = call tn_xent m o 1
  call tn_backward m l
  call tn_sgd m lr
  v = call tn_get m l 0
  ret v
endfn

; returns the loss of the last step, f32
fn mlp_train m:buf steps:i64 lr:i64 -> i64
  v = 0
  for i 0 steps
    v = call mlp_step m lr
  end
  ret v
endfn

; the same step with Adam in place of plain gradient descent
fn mlp_adam m:buf steps:i64 lr:i64 -> i64
  v = 0
  for i 0 steps
    call tn_reset m
    call tn_zero_grad m
    h = call tn_matmul m 0 2
    h = call tn_add m h 3
    h = call tn_tanh m h
    o = call tn_matmul m h 4
    o = call tn_add m o 5
    l = call tn_xent m o 1
    call tn_backward m l
    call tn_adam m lr
    v = call tn_get m l 0
  end
  ret v
endfn
