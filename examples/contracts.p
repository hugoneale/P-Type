; Contract types: a time, a confidence, a source and an epistemic status that a program cannot make by accident,
; and a claim, a record that cannot be written without all four.   p test examples/contracts.p
claim Fact id:4 words:8 end                       ; every claim starts with at:time src:src conf:conf epi:epi
struct Audit at:time who:src what:4 end           ; a plain struct may have typed fields too
static FACTS 256

; what the user said, as they said it: source told, status stated, as sure as can be
fn told b:buf base id words now:time
  s = src(Src.told, id)
  c = conf(Conf.max)
  e = epi(Epi.stated)
  know b Fact base at=now src=s conf=c epi=e id=id words=words
endfn

; something worked out from use: it says so, and says how sure
fn noticed b:buf base id now:time c:conf
  s = src(Src.noticed, id)
  e = epi(Epi.inferred)
  know b Fact base at=now src=s conf=c epi=e id=id words=0
endfn

; 1 when the claim may be shown as a fact: sure enough, and not a guess
fn solid b:buf base -> i64
  c = get b Fact.conf base
  e = get b Fact.epi base
  if c < conf(800)
    ret 0
  end
  if e == epi(Epi.predicted)
    ret 0
  end
  ret 1
endfn

fn kind_of b:buf base -> i64
  s = get b Fact.src base
  ret srckind(s)
endfn

fn log b:buf base who:src now:time what
  put b Audit.at base now
  put b Audit.who base who
  put b Audit.what base what
endfn

test written_and_read_back
  g = static FACTS
  now = time(1798329600)
  told(g, 0, 1, 42, now)
  noticed(g, Fact.size, 2, now, conf(620))
  expect kind_of(g, 0) == Src.told
  expect kind_of(g, Fact.size) == Src.noticed
  expect solid(g, 0) == 1
  expect solid(g, Fact.size) == 0
  c = get g Fact.conf Fact.size
  expect raw(c) == 620
  t = get g Fact.at 0
  expect raw(t) == 1798329600
  w = get g Fact.words 0
  expect eq w 42
endtest

test audit_line
  g = static FACTS
  who = src(Src.system, 7)
  log(g, 128, who, time(99), 5)
  s = get g Audit.who 128
  expect srcref(s) == 7
  expect srckind(s) == Src.system
endtest

; the run-time side: bytes that were never a claim cannot be read as one, and a confidence cannot be over 1000
fn read_empty -> i64
  g = static FACTS
  s = get g Fact.src 192
  ret srckind(s)
endfn

fn too_sure n -> i64
  c = conf(n)
  ret raw(c)
endfn
;; expect too_sure 1000 => 1000
