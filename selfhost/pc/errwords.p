; errors-begin: written by tools/gen_pcerr.py from selfhost/errors.txt, do not edit
fn errtext e:i64 !os
  if eq e 2
    ; more than 30 words on one line
    call errw 0x6168742065726f6d
    call errw 0x726f77203033206e
    call errw 0x6e6f206e6f207364
    call errw 0x656e696c2065
  end
  if eq e 3
    ; a digit that does not belong in this number
    call errw 0x2074696769642061
    call errw 0x656f642074616874
    call errw 0x656220746f6e2073
    call errw 0x206e6920676e6f6c
    call errw 0x6d756e2073696874
    call errw 0x726562
  end
  if eq e 4
    ; a name that is not a number and not a constant
    call errw 0x7420656d616e2061
    call errw 0x6e20736920746168
    call errw 0x6d756e206120746f
    call errw 0x20646e6120726562
    call errw 0x6f63206120746f6e
    call errw 0x746e6174736e
  end
  if eq e 5
    ; a capability pc does not know, or more than 63 of them
    call errw 0x6962617061632061
    call errw 0x206370207974696c
    call errw 0x746f6e2073656f64
    call errw 0x6f202c776f6e6b20
    call errw 0x742065726f6d2072
    call errw 0x6f203336206e6168
    call errw 0x6d6568742066
  end
  if eq e 6
    ; too many names in one function
    call errw 0x796e616d206f6f74
    call errw 0x692073656d616e20
    call errw 0x756620656e6f206e
    call errw 0x6e6f6974636e
  end
  if eq e 7
    ; this name already holds the other kind of value (number or buffer)
    call errw 0x6d616e2073696874
    call errw 0x646165726c612065
    call errw 0x2073646c6f682079
    call errw 0x6568746f20656874
    call errw 0x6f20646e696b2072
    call errw 0x2065756c61762066
    call errw 0x207265626d756e28
    call errw 0x656666756220726f
    call errw 0x2972
  end
  if eq e 8
    ; a buffer name that was never set
    call errw 0x7265666675622061
    call errw 0x687420656d616e20
    call errw 0x6e20736177207461
    call errw 0x7465732072657665
  end
  if eq e 9
    ; a number used where a buffer is needed
    call errw 0x7265626d756e2061
    call errw 0x6877206465737520
    call errw 0x7562206120657265
    call errw 0x2073692072656666
    call errw 0x64656465656e
  end
  if eq e 10
    ; a buffer used where a number is needed
    call errw 0x7265666675622061
    call errw 0x6877206465737520
    call errw 0x756e206120657265
    call errw 0x207369207265626d
    call errw 0x64656465656e
  end
  if eq e 11
    ; a word that is not a comparison (eq ne lt le gt ge ult ule ugt uge)
    call errw 0x742064726f772061
    call errw 0x6e20736920746168
    call errw 0x6d6f63206120746f
    call errw 0x206e6f7369726170
    call errw 0x6c20656e20716528
    call errw 0x20746720656c2074
    call errw 0x7520746c75206567
    call errw 0x752074677520656c
    call errw 0x296567
  end
  if eq e 12
    ; blocks nested more than 200 deep
    call errw 0x6e20736b636f6c62
    call errw 0x6f6d206465747365
    call errw 0x206e616874206572
    call errw 0x7065656420303032
  end
  if eq e 13
    ; too many break or ret jumps in one function
    call errw 0x796e616d206f6f74
    call errw 0x6f206b6165726220
    call errw 0x756a207465722072
    call errw 0x6f206e692073706d
    call errw 0x74636e756620656e
    call errw 0x6e6f69
  end
  if eq e 14
    ; too many calls in the program
    call errw 0x796e616d206f6f74
    call errw 0x6920736c6c616320
    call errw 0x727020656874206e
    call errw 0x6d6172676f
  end
  if eq e 20
    ; fn needs a name
    call errw 0x736465656e206e66
    call errw 0x656d616e206120
  end
  if eq e 21
    ; more than 8000 functions
    call errw 0x6168742065726f6d
    call errw 0x662030303038206e
    call errw 0x736e6f6974636e75
  end
  if eq e 22
    ; this name is defined twice
    call errw 0x6d616e2073696874
    call errw 0x6665642073692065
    call errw 0x6977742064656e69
    call errw 0x6563
  end
  if eq e 23
    ; a result can only be i64
    call errw 0x746c757365722061
    call errw 0x6c6e6f206e616320
    call errw 0x3436692065622079
  end
  if eq e 24
    ; a parameter needs a type: name:i64 or name:buf
    call errw 0x656d617261702061
    call errw 0x6465656e20726574
    call errw 0x6570797420612073
    call errw 0x693a656d616e203a
    call errw 0x616e20726f203436
    call errw 0x6675623a656d
  end
  if eq e 25
    ; a parameter type pc does not know (it has i64 and buf)
    call errw 0x656d617261702061
    call errw 0x6570797420726574
    call errw 0x73656f6420637020
    call errw 0x6f6e6b20746f6e20
    call errw 0x6168207469282077
    call errw 0x6e61203436692073
    call errw 0x296675622064
  end
  if eq e 26
    ; too many parameters: six registers, and a buffer takes two
    call errw 0x796e616d206f6f74
    call errw 0x74656d6172617020
    call errw 0x786973203a737265
    call errw 0x6574736967657220
    call errw 0x20646e61202c7372
    call errw 0x7265666675622061
    call errw 0x742073656b617420
    call errw 0x6f77
  end
  if eq e 27
    ; const needs a name and a value
    call errw 0x656e2074736e6f63
    call errw 0x616e206120736465
    call errw 0x6120646e6120656d
    call errw 0x65756c617620
  end
  if eq e 28
    ; more than 16000 constants
    call errw 0x6168742065726f6d
    call errw 0x203030303631206e
    call errw 0x746e6174736e6f63
    call errw 0x73
  end
  if eq e 29
    ; static needs a name and a size (mmio also an address)
    call errw 0x6e20636974617473
    call errw 0x6e20612073646565
    call errw 0x20646e6120656d61
    call errw 0x2820657a69732061
    call errw 0x736c61206f696d6d
    call errw 0x646461206e61206f
    call errw 0x2973736572
  end
  if eq e 30
    ; more than 8000 statics or 5000 texts
    call errw 0x6168742065726f6d
    call errw 0x732030303038206e
    call errw 0x6f20736369746174
    call errw 0x7420303030352072
    call errw 0x73747865
  end
  if eq e 31
    ; a static of size 0 or over 1 GiB
    call errw 0x6369746174732061
    call errw 0x657a697320666f20
    call errw 0x766f20726f203020
    call errw 0x4269472031207265
  end
  if eq e 32
    ; fn inside a function: an endfn is missing above
    call errw 0x6469736e69206e66
    call errw 0x636e756620612065
    call errw 0x6e61203a6e6f6974
    call errw 0x69206e66646e6520
    call errw 0x6e697373696d2073
    call errw 0x65766f62612067
  end
  if eq e 33
    ; endfn with no function open
    call errw 0x6977206e66646e65
    call errw 0x7566206f6e206874
    call errw 0x6f206e6f6974636e
    call errw 0x6e6570
  end
  if eq e 34
    ; endfn while a block is still open: an end is missing
    call errw 0x6877206e66646e65
    call errw 0x6c62206120656c69
    call errw 0x73207369206b636f
    call errw 0x65706f206c6c6974
    call errw 0x6e65206e61203a6e
    call errw 0x73696d2073692064
    call errw 0x676e6973
  end
  if eq e 35
    ; a function with a result must end in ret
    call errw 0x6974636e75662061
    call errw 0x2068746977206e6f
    call errw 0x746c757365722061
    call errw 0x6e65207473756d20
    call errw 0x746572206e692064
  end
  if eq e 40
    ; more than six registers of arguments in a call
    call errw 0x6168742065726f6d
    call errw 0x657220786973206e
    call errw 0x2073726574736967
    call errw 0x6d7567726120666f
    call errw 0x206e692073746e65
    call errw 0x6c6c61632061
  end
  if eq e 41
    ; a function that does not exist
    call errw 0x6974636e75662061
    call errw 0x2074616874206e6f
    call errw 0x746f6e2073656f64
    call errw 0x747369786520
  end
  if eq e 42
    ; wrong number of arguments for this function
    call errw 0x756e20676e6f7277
    call errw 0x20666f207265626d
    call errw 0x746e656d75677261
    call errw 0x687420726f662073
    call errw 0x74636e7566207369
    call errw 0x6e6f69
  end
  if eq e 43
    ; the function called needs a capability this function does not have
    call errw 0x636e756620656874
    call errw 0x6c6163206e6f6974
    call errw 0x6465656e2064656c
    call errw 0x6170616320612073
    call errw 0x74207974696c6962
    call errw 0x636e756620736968
    call errw 0x656f64206e6f6974
    call errw 0x616820746f6e2073
    call errw 0x6576
  end
  if eq e 44
    ; syscall needs !os on this function
    call errw 0x206c6c6163737973
    call errw 0x6f2120736465656e
    call errw 0x696874206e6f2073
    call errw 0x6974636e75662073
    call errw 0x6e6f
  end
  if eq e 45
    ; this operation needs a capability this function does not have
    call errw 0x65706f2073696874
    call errw 0x6e206e6f69746172
    call errw 0x6320612073646565
    call errw 0x74696c6962617061
    call errw 0x6620736968742079
    call errw 0x206e6f6974636e75
    call errw 0x746f6e2073656f64
    call errw 0x6576616820
  end
  if eq e 46
    ; in needs: x = in8 PORT (or in16, in32)
    call errw 0x736465656e206e69
    call errw 0x6e69203d2078203a
    call errw 0x282054524f502038
    call errw 0x2c36316e6920726f
    call errw 0x2932336e6920
  end
  if eq e 47
    ; out needs: out8 PORT VALUE (or out16, out32)
    call errw 0x6465656e2074756f
    call errw 0x203874756f203a73
    call errw 0x4c41562054524f50
    call errw 0x6f20726f28204555
    call errw 0x756f202c36317475
    call errw 0x29323374
  end
  if eq e 48
    ; no syscall in a bare program
    call errw 0x6163737973206f6e
    call errw 0x2061206e69206c6c
    call errw 0x6f72702065726162
    call errw 0x6d617267
  end
  if eq e 49
    ; rdtsc takes nothing: x = rdtsc
    call errw 0x6174206373746472
    call errw 0x68746f6e2073656b
    call errw 0x3d2078203a676e69
    call errw 0x637374647220
  end
  if eq e 50
    ; this function gives no result to assign
    call errw 0x6e75662073696874
    call errw 0x6967206e6f697463
    call errw 0x72206f6e20736576
    call errw 0x6f7420746c757365
    call errw 0x6e676973736120
  end
  if eq e 51
    ; slice needs: w = slice BUF START LENGTH
    call errw 0x656e206563696c73
    call errw 0x3d2077203a736465
    call errw 0x42206563696c7320
    call errw 0x5452415453204655
    call errw 0x4854474e454c20
  end
  if eq e 52
    ; no static or mmio of this name
    call errw 0x6974617473206f6e
    call errw 0x696d6d20726f2063
    call errw 0x69687420666f206f
    call errw 0x656d616e2073
  end
  if eq e 53
    ; a load needs: x = ld8 BUF INDEX
    call errw 0x6e2064616f6c2061
    call errw 0x2078203a73646565
    call errw 0x55422038646c203d
    call errw 0x5845444e492046
  end
  if eq e 54
    ; an operation pc does not know, or with the wrong number of values
    call errw 0x617265706f206e61
    call errw 0x206370206e6f6974
    call errw 0x746f6e2073656f64
    call errw 0x6f202c776f6e6b20
    call errw 0x7420687469772072
    call errw 0x676e6f7277206568
    call errw 0x207265626d756e20
    call errw 0x65756c617620666f
    call errw 0x73
  end
  if eq e 55
    ; an operation on one value that pc does not know
    call errw 0x617265706f206e61
    call errw 0x206e6f206e6f6974
    call errw 0x756c617620656e6f
    call errw 0x7020746168742065
    call errw 0x6e2073656f642063
    call errw 0x776f6e6b20746f
  end
  if eq e 56
    ; an assignment pc cannot read
    call errw 0x6769737361206e61
    call errw 0x637020746e656d6e
    call errw 0x20746f6e6e616320
    call errw 0x64616572
  end
  if eq e 57
    ; a number assigned to a name that holds a buffer
    call errw 0x7265626d756e2061
    call errw 0x656e676973736120
    call errw 0x6e2061206f742064
    call errw 0x7461687420656d61
    call errw 0x612073646c6f6820
    call errw 0x72656666756220
  end
  if eq e 58
    ; a store needs: st8 BUF INDEX VALUE
    call errw 0x2065726f74732061
    call errw 0x73203a736465656e
    call errw 0x4920465542203874
    call errw 0x4c4156205845444e
    call errw 0x4555
  end
  if eq e 60
    ; end with no block open
    call errw 0x6874697720646e65
    call errw 0x636f6c62206f6e20
    call errw 0x6e65706f206b
  end
  if eq e 61
    ; ret needs a value in a function with a result
    call errw 0x6465656e20746572
    call errw 0x756c617620612073
    call errw 0x662061206e692065
    call errw 0x206e6f6974636e75
    call errw 0x7220612068746977
    call errw 0x746c757365
  end
  if eq e 62
    ; ret with a value in a function with no result
    call errw 0x6874697720746572
    call errw 0x65756c6176206120
    call errw 0x75662061206e6920
    call errw 0x77206e6f6974636e
    call errw 0x72206f6e20687469
    call errw 0x746c757365
  end
  if eq e 63
    ; if needs: if CC A B
    call errw 0x736465656e206669
    call errw 0x204343206669203a
    call errw 0x422041
  end
  if eq e 64
    ; else with no if
    call errw 0x7469772065736c65
    call errw 0x6669206f6e2068
  end
  if eq e 65
    ; while needs: while CC A B
    call errw 0x656e20656c696877
    call errw 0x696877203a736465
    call errw 0x204120434320656c
    call errw 0x42
  end
  if eq e 66
    ; for needs: for I FROM TO (and a step)
    call errw 0x6465656e20726f66
    call errw 0x4920726f66203a73
    call errw 0x4f54204d4f524620
    call errw 0x206120646e612820
    call errw 0x2970657473
  end
  if eq e 67
    ; break outside a loop
    call errw 0x756f206b61657262
    call errw 0x2061206564697374
    call errw 0x706f6f6c
  end
  if eq e 68
    ; continue outside a loop block
    call errw 0x65756e69746e6f63
    call errw 0x6564697374756f20
    call errw 0x20706f6f6c206120
    call errw 0x6b636f6c62
  end
  if eq e 69
    ; assert needs: assert CC A B
    call errw 0x6e20747265737361
    call errw 0x7361203a73646565
    call errw 0x2043432074726573
    call errw 0x422041
  end
  if eq e 70
    ; a statement pc does not know
    call errw 0x6d65746174732061
    call errw 0x6420637020746e65
    call errw 0x20746f6e2073656f
    call errw 0x776f6e6b
  end
  if eq e 80
    ; the source is over 16 MiB
    call errw 0x72756f7320656874
    call errw 0x766f207369206563
    call errw 0x694d203631207265
    call errw 0x42
  end
  if eq e 81
    ; the source could not be read
    call errw 0x72756f7320656874
    call errw 0x646c756f63206563
    call errw 0x20656220746f6e20
    call errw 0x64616572
  end
  if eq e 82
    ; import is not supported: join the files before compiling
    call errw 0x692074726f706d69
    call errw 0x757320746f6e2073
    call errw 0x3a646574726f7070
    call errw 0x6874206e696f6a20
    call errw 0x2073656c69662065
    call errw 0x632065726f666562
    call errw 0x676e696c69706d6f
  end
  if eq e 83
    ; a statement outside any function
    call errw 0x6d65746174732061
    call errw 0x7374756f20746e65
    call errw 0x20796e6120656469
    call errw 0x6e6f6974636e7566
  end
  if eq e 84
    ; the file ends inside a function: an endfn is missing
    call errw 0x656c696620656874
    call errw 0x6e692073646e6520
    call errw 0x6620612065646973
    call errw 0x3a6e6f6974636e75
    call errw 0x66646e65206e6120
    call errw 0x73696d207369206e
    call errw 0x676e6973
  end
  if eq e 85
    ; target needs one word: bare or user
    call errw 0x6e20746567726174
    call errw 0x656e6f2073646565
    call errw 0x62203a64726f7720
    call errw 0x7520726f20657261
    call errw 0x726573
  end
  if eq e 86
    ; target must come before every function and static
    call errw 0x6d20746567726174
    call errw 0x656d6f6320747375
    call errw 0x2065726f66656220
    call errw 0x7566207972657665
    call errw 0x61206e6f6974636e
    call errw 0x697461747320646e
    call errw 0x63
  end
  if eq e 87
    ; map needs one number from 3 to 9, and may have the word lines behind it
    call errw 0x6465656e2070616d
    call errw 0x756e20656e6f2073
    call errw 0x6f7266207265626d
    call errw 0x39206f742033206d
    call errw 0x616d20646e61202c
    call errw 0x7420657661682079
    call errw 0x2064726f77206568
    call errw 0x65622073656e696c
    call errw 0x746920646e6968
  end
  if eq e 90
    ; there is no function main
    call errw 0x7369206572656874
    call errw 0x636e7566206f6e20
    call errw 0x69616d206e6f6974
    call errw 0x6e
  end
  if eq e 91
    ; main takes nothing and gives an i64
    call errw 0x6b6174206e69616d
    call errw 0x6968746f6e207365
    call errw 0x6720646e6120676e
    call errw 0x206e612073657669
    call errw 0x343669
  end
  if eq e 92
    ; a function is called but was never written
    call errw 0x6974636e75662061
    call errw 0x6163207369206e6f
    call errw 0x7475622064656c6c
    call errw 0x76656e2073617720
    call errw 0x7474697277207265
    call errw 0x6e65
  end
  if eq e 93
    ; the program could not be written out
    call errw 0x676f727020656874
    call errw 0x6c756f63206d6172
    call errw 0x656220746f6e2064
    call errw 0x6e65747469727720
    call errw 0x74756f20
  end
  if eq e 94
    ; the program is too large for its target
    call errw 0x676f727020656874
    call errw 0x74207369206d6172
    call errw 0x656772616c206f6f
    call errw 0x73746920726f6620
    call errw 0x74656772617420
  end
  if eq e 95
    ; an interrupt function takes nothing and gives nothing
    call errw 0x7265746e69206e61
    call errw 0x6e75662074707572
    call errw 0x6174206e6f697463
    call errw 0x68746f6e2073656b
    call errw 0x20646e6120676e69
    call errw 0x6f6e207365766967
    call errw 0x676e696874
  end
  if eq e 96
    ; an interrupt function cannot be called
    call errw 0x7265746e69206e61
    call errw 0x6e75662074707572
    call errw 0x6163206e6f697463
    call errw 0x20656220746f6e6e
    call errw 0x64656c6c6163
  end
  if eq e 97
    ; iframe only inside an interrupt function
    call errw 0x6f20656d61726669
    call errw 0x69736e6920796c6e
    call errw 0x6e69206e61206564
    call errw 0x2074707572726574
    call errw 0x6e6f6974636e7566
  end
  if eq e 98
    ; a hardware operation with the wrong number of words
    call errw 0x6177647261682061
    call errw 0x617265706f206572
    call errw 0x746977206e6f6974
    call errw 0x7277206568742068
    call errw 0x626d756e20676e6f
    call errw 0x6f7720666f207265
    call errw 0x736472
  end
  if eq e 100
    ; a sign the compact form does not know
    call errw 0x74206e6769732061
    call errw 0x61706d6f63206568
    call errw 0x206d726f66207463
    call errw 0x746f6e2073656f64
    call errw 0x776f6e6b20
  end
  if eq e 101
    ; a line too long or too deep for the compact form
    call errw 0x7420656e696c2061
    call errw 0x20676e6f6c206f6f
    call errw 0x64206f6f7420726f
    call errw 0x20726f6620706565
    call errw 0x706d6f6320656874
    call errw 0x6d726f6620746361
  end
  if eq e 102
    ; an expression that needs more than 62 temporaries
    call errw 0x6572707865206e61
    call errw 0x6874206e6f697373
    call errw 0x736465656e207461
    call errw 0x68742065726f6d20
    call errw 0x6574203236206e61
    call errw 0x65697261726f706d
    call errw 0x73
  end
  if eq e 103
    ; an expression that stops short
    call errw 0x6572707865206e61
    call errw 0x6874206e6f697373
    call errw 0x73706f7473207461
    call errw 0x74726f687320
  end
  if eq e 104
    ; a test with no comparison in it
    call errw 0x7720747365742061
    call errw 0x63206f6e20687469
    call errw 0x6f73697261706d6f
    call errw 0x7469206e69206e
  end
  if eq e 105
    ; words left over after an expression
    call errw 0x656c207364726f77
    call errw 0x207265766f207466
    call errw 0x6e61207265746661
    call errw 0x7373657270786520
    call errw 0x6e6f69
  end
  if eq e 106
    ; a float literal pc cannot read, or one of over 800 digits
    call errw 0x2074616f6c662061
    call errw 0x206c61726574696c
    call errw 0x6f6e6e6163206370
    call errw 0x202c646165722074
    call errw 0x6f20656e6f20726f
    call errw 0x38207265766f2066
    call errw 0x7469676964203030
    call errw 0x73
  end
  if eq e 107
    ; a vector operation with the wrong number of buffers or values
    call errw 0x726f746365762061
    call errw 0x6974617265706f20
    call errw 0x2068746977206e6f
    call errw 0x6e6f727720656874
    call errw 0x7265626d756e2067
    call errw 0x6666756220666f20
    call errw 0x7620726f20737265
    call errw 0x7365756c61
  end
  if eq e 108
    ; this name was set inside a block that has ended: set it before the block
    call errw 0x6d616e2073696874
    call errw 0x6573207361772065
    call errw 0x656469736e692074
    call errw 0x6b636f6c62206120
    call errw 0x6168207461687420
    call errw 0x3a6465646e652073
    call errw 0x2074692074657320
    call errw 0x742065726f666562
    call errw 0x6b636f6c62206568
  end
  if eq e 109
    ; a text or character that is empty, has no end, or has a \ that means nothing
    call errw 0x6f20747865742061
    call errw 0x6361726168632072
    call errw 0x7461687420726574
    call errw 0x74706d6520736920
    call errw 0x6e20736168202c79
    call errw 0x6f202c646e65206f
    call errw 0x2061207361682072
    call errw 0x6d2074616874205c
    call errw 0x746f6e20736e6165
    call errw 0x676e6968
  end
endfn
; errors-end

