# P-Type Studio

One place where people and agents see how P-Type and its compilers fit together, change them, and prove that each change is good.

```sh
bin/p studio
```

This opens the Studio in your browser. It reads P-Type itself, so what it shows is what is in the checkout, and it reads again when a file
changes. It only listens on your own machine and it cannot change anything: the buttons lead to GitHub, and approval is the merge there.
`p studio export studio.html` writes the whole Studio as one file.

## The screens

| screen | what it answers |
|---|---|
| Map | what the parts are, how large, what each leads to, and which are protected. Click a part for its speed against C and its functions |
| Changes | what is being changed now, why, which checks it passed, and what was tried and not kept |
| Functions | one function as written, after the optimiser and as machine code, with the lines joined; bytes that are never reached; who calls it |
| Scoreboard | the time of six programs against C, for both compilers, version by version |
| History | every experiment so far, the failed ones too |

## A change, from idea to merge

```sh
p studio past recursion loop                     # was it tried before?
p studio change new "Title" --kind improve --area "pc" --why "Why it is worth doing"
p studio change say 1 "What the change does, in two sentences"
p studio change tried 1 "Another way" "5% slower"
p studio change prove 1                          # every check, on a private copy, against the branch point on main
p studio change ready 1 --pr LINK                # refused unless the proof passed and nothing changed since
p studio change merged 1                         # after the merge: remembered for the next one
```

The record is one JSON file in `studio/changes/`, committed with the change, so the code and its proof arrive in the same pull request.

| kind | what it may do |
|---|---|
| `reorganise` | tidy only: every program must compile to the same bytes as before |
| `improve` | at least one benchmark must get faster, none slower, and existing tests stay as they are |
| `extend` | something new: existing tests may be edited, and the proof names the ones to read |
| `protected` | the verifier or the reference machine, or the tests and checks themselves, and nothing else in the same change |

## The proof

`p studio prove` copies the checkout and its base to a temporary folder and runs six checks there.

| check | passes when |
|---|---|
| Protected parts | the verifier, the binary decoder and the reference machine are the same code (comments do not count), and no existing test or benchmark was edited |
| Tests | every suite passes and none was removed. A suite that needs an emulator this machine lacks is shown as not run |
| Rebuilds itself | `pc`, compiling its own source, gives exactly the seed in `bootstrap/` |
| Compiled programs | every program that compiled before still compiles; for `reorganise`, to the same bytes, on all three processors and with `pc` |
| Hostile input | broken programs are refused cleanly and random programs give the same answer with and without the optimiser |
| Speed | nothing is slower by more than 3%, the noise on a shared machine. A difference is measured a second time before it counts, and identical machine code counts as the same speed |

A skipped check is always shown as skipped, never as passed. `tests/test_studio.py` plants a bad change for each check and makes sure it is caught.

The limits of the proof: it runs the tests, so it is as good as they are. The kernel parts of the tests need QEMU, and NeOS itself is
rebuilt and booted in its own repository.

## For agents

- `p studio facts` prints the parts, functions, sizes, scores, history and changes as JSON; `--full` adds each function's code.
- `p studio fn FILE NAME` prints one function at every step, with the source line of each instruction.
- `p studio past WORDS` before you start. An idea that failed is tried again only for a new reason, and the reason goes in `--why`.
- `p studio score` times both compilers against C. `--save` adds the result to `studio/data/scores.jsonl`.
- Never edit `studio/changes/*.json` or `studio/data/*.jsonl` by hand to make a check pass: `change ready` compares a fingerprint of the files.

## Files

| file | holds |
|---|---|
| `studio/facts.py` | reads the compilers and programs |
| `studio/prove.py`, `studio/score.py` | the checks and the measurements |
| `studio/changes.py` | change records |
| `studio/cli.py`, `studio/ui/` | the commands, the local page |
| `studio/data/` | scores, experiments and health checks, one JSON object a line |

Python's standard library is all it needs. `gcc` is needed for the speed check and `objdump` for machine code in the Functions screen.
