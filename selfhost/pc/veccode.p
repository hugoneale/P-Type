; vec-begin: written by tools/gen_pcrt.py from compiler/pcore.py and compiler/rt/x86_64.asm, do not edit
; what the word v is as a vector operation: 0 none, else 1 + its number | bufs << 8 | takes a value << 16 | gives one << 17
fn vec_of v:i64 -> i64
  r = 0
  if eq v 0x3864646176
    ; vadd8
    r = 769
  end
  if eq v 0x363164646176
    ; vadd16
    r = 770
  end
  if eq v 0x323364646176
    ; vadd32
    r = 771
  end
  if eq v 0x343664646176
    ; vadd64
    r = 772
  end
  if eq v 0x3862757376
    ; vsub8
    r = 773
  end
  if eq v 0x363162757376
    ; vsub16
    r = 774
  end
  if eq v 0x323362757376
    ; vsub32
    r = 775
  end
  if eq v 0x343662757376
    ; vsub64
    r = 776
  end
  if eq v 0x646e6176
    ; vand
    r = 777
  end
  if eq v 0x726f76
    ; vor
    r = 778
  end
  if eq v 0x726f7876
    ; vxor
    r = 779
  end
  if eq v 0x38756e696d76
    ; vminu8
    r = 780
  end
  if eq v 0x387578616d76
    ; vmaxu8
    r = 781
  end
  if eq v 0x79706f6376
    ; vcopy
    r = 526
  end
  if eq v 0x386c6c696676
    ; vfill8
    r = 65807
  end
  if eq v 0x386d757376
    ; vsum8
    r = 131344
  end
  if eq v 0x716576
    ; veq
    r = 131601
  end
  if eq v 0x38646e696676
    ; vfind8
    r = 196882
  end
  if eq v 0x64646132336676
    ; vf32add
    r = 787
  end
  if eq v 0x62757332336676
    ; vf32sub
    r = 788
  end
  if eq v 0x6c756d32336676
    ; vf32mul
    r = 789
  end
  if eq v 0x76696432336676
    ; vf32div
    r = 790
  end
  if eq v 0x6c61637332336676
    ; vf32scal
    r = 66071
  end
  if eq v 0x7970786132336676
    ; vf32axpy
    r = 66072
  end
  if eq v 0x746f6432336676
    ; vf32dot
    r = 793
  end
  if eq v 0x6d757332336676
    ; vf32sum
    r = 538
  end
  ret r
endfn

; the helpers: a table of 26 offsets, then the code (4760 bytes)
fn vec_blob
  call e8 0x10e0000006e
  call e8 0x283000001ca
  call e8 0x3ea0000033c
  call e8 0x55f000004a6
  call e8 0x6c600000618
  call e8 0x82200000774
  call e8 0x986000008d4
  call e8 0xa3d000009f6
  call e8 0xae300000a8e
  call e8 0xc4c00000b4d
  call e8 0xe4a00000d4b
  call e8 0x101b00000f49
  call e8 0x11e800001105
  call e8 0x3948c300000001b8
  call e8 0xf075f13949f575f1
  call e8 0x148d4c1474fa3948
  call e8 0x8d4c0b73d2394c37
  call e8 0xeb0273d7394c3214
  call e8 0x8d4c1474f83949d7
  call e8 0x4d0b73d0394d3714
  call e8 0x273d7394c30148d
  call e8 0x10fe8348c031beeb
  call e8 0xf032546f0ff33d72
  call e8 0x66f0305c6f0f41f3
  call e8 0x4cf0568d4cd3fc0f
  call e8 0x46f0ff31a77d039
  call e8 0x66000c6f0f41f302
  call e8 0x7047f0ff3c1fc0f
  call e8 0xff3e1eb10c08348
  call e8 0x48c3c031f037547f
  call e8 0x14b60f441773f039
  call e8 0x14d001cb60f4502
  call e8 0xc0834807148844da
  call e8 0x3948c3c031e4eb01
  call e8 0x49ffffff51850ff1
  call e8 0xffffff48850ff139
  call e8 0xf00000001c6f748
  call e8 0xfa3948ffffff3b85
  call e8 0x394c37148d4c1774
  call e8 0x4c32148d4c0e73d2
  call e8 0xffff1fe90573d739
  call e8 0x8d4c1774f83949ff
  call e8 0x4d0e73d0394d3714
  call e8 0x573d7394c30148d
  call e8 0x48c031ffffff03e9
  call e8 0x6f0ff33d7210fe83
  call e8 0x5c6f0f41f3f03254
  call e8 0x8d4cd3fd0f66f030
  call e8 0xf31a77d0394cf056
  call e8 0x6f0f41f302046f0f
  call e8 0xff3c1fd0f66000c
  call e8 0xeb10c0834807047f
  call e8 0x31f037547f0ff3e1
  call e8 0x441873f03948c3c0
  call e8 0x1cb70f450214b70f
  call e8 0x14894466da014d00
  call e8 0x31e3eb02c0834807
  call e8 0x95850ff13948c3c0
  call e8 0x850ff13949fffffe
  call e8 0x3c6f748fffffe8c
  call e8 0xfffe7f850f000000
  call e8 0x8d4c1774fa3948ff
  call e8 0x4c0e73d2394c3714
  call e8 0x573d7394c32148d
  call e8 0xf83949fffffe63e9
  call e8 0x394d37148d4c1774
  call e8 0x4c30148d4d0e73d0
  call e8 0xfffe47e90573d739
  call e8 0x7210fe8348c031ff
  call e8 0xf3f032546f0ff33d
  call e8 0xf66f0305c6f0f41
  call e8 0x394cf0568d4cd3fe
  call e8 0x2046f0ff31a77d0
  call e8 0xf66000c6f0f41f3
  call e8 0x4807047f0ff3c1fe
  call e8 0x7f0ff3e1eb10c083
  call e8 0x3948c3c031f03754
  call e8 0x4502148b441573f0
  call e8 0x8944da014d001c8b
  call e8 0xe6eb04c083480714
  call e8 0x850ff13948c3c031
  call e8 0xff13949fffffddc
  call e8 0xc6f748fffffdd385
  call e8 0xfdc6850f00000007
  call e8 0x4c1774fa3948ffff
  call e8 0xe73d2394c37148d
  call e8 0x73d7394c32148d4c
  call e8 0x3949fffffdaae905
  call e8 0x4d37148d4c1774f8
  call e8 0x30148d4d0e73d039
  call e8 0xfd8ee90573d7394c
  call e8 0x10fe8348c031ffff
  call e8 0xf032546f0ff33d72
  call e8 0x66f0305c6f0f41f3
  call e8 0x4cf0568d4cd3d40f
  call e8 0x46f0ff31a77d039
  call e8 0x66000c6f0f41f302
  call e8 0x7047f0ff3c1d40f
  call e8 0xff3e1eb10c08348
  call e8 0x48c3c031f037547f
  call e8 0x2148b4c1573f039
  call e8 0x4cda014d001c8b4d
  call e8 0xeb08c08348071489
  call e8 0xff13948c3c031e6
  call e8 0xf13949fffffd2385
  call e8 0x3948fffffd1a850f
  call e8 0x4c37148d4c1774fa
  call e8 0x32148d4c0e73d239
  call e8 0xfcfee90573d7394c
  call e8 0x4c1774f83949ffff
  call e8 0xe73d0394d37148d
  call e8 0x73d7394c30148d4d
  call e8 0xc031fffffce2e905
  call e8 0xff33d7210fe8348
  call e8 0x6f0f41f3f032546f
  call e8 0x4cd3f80f66f0305c
  call e8 0x1a77d0394cf0568d
  call e8 0xf41f302046f0ff3
  call e8 0xf3c1f80f66000c6f
  call e8 0x10c0834807047f0f
  call e8 0xf037547f0ff3e1eb
  call e8 0x1773f03948c3c031
  call e8 0xb60f450214b60f44
  call e8 0x148844da294d001c
  call e8 0x31e4eb01c0834807
  call e8 0x75850ff13948c3c0
  call e8 0x850ff13949fffffc
  call e8 0x1c6f748fffffc6c
  call e8 0xfffc5f850f000000
  call e8 0x8d4c1774fa3948ff
  call e8 0x4c0e73d2394c3714
  call e8 0x573d7394c32148d
  call e8 0xf83949fffffc43e9
  call e8 0x394d37148d4c1774
  call e8 0x4c30148d4d0e73d0
  call e8 0xfffc27e90573d739
  call e8 0x7210fe8348c031ff
  call e8 0xf3f032546f0ff33d
  call e8 0xf66f0305c6f0f41
  call e8 0x394cf0568d4cd3f9
  call e8 0x2046f0ff31a77d0
  call e8 0xf66000c6f0f41f3
  call e8 0x4807047f0ff3c1f9
  call e8 0x7f0ff3e1eb10c083
  call e8 0x3948c3c031f03754
  call e8 0x214b70f441873f0
  call e8 0xda294d001cb70f45
  call e8 0xc083480714894466
  call e8 0x3948c3c031e3eb02
  call e8 0x49fffffbb9850ff1
  call e8 0xfffffbb0850ff139
  call e8 0xf00000003c6f748
  call e8 0xfa3948fffffba385
  call e8 0x394c37148d4c1774
  call e8 0x4c32148d4c0e73d2
  call e8 0xfffb87e90573d739
  call e8 0x8d4c1774f83949ff
  call e8 0x4d0e73d0394d3714
  call e8 0x573d7394c30148d
  call e8 0x48c031fffffb6be9
  call e8 0x6f0ff33d7210fe83
  call e8 0x5c6f0f41f3f03254
  call e8 0x8d4cd3fa0f66f030
  call e8 0xf31a77d0394cf056
  call e8 0x6f0f41f302046f0f
  call e8 0xff3c1fa0f66000c
  call e8 0xeb10c0834807047f
  call e8 0x31f037547f0ff3e1
  call e8 0x441573f03948c3c0
  call e8 0x4d001c8b4502148b
  call e8 0x834807148944da29
  call e8 0x48c3c031e6eb04c0
  call e8 0xfffffb00850ff139
  call e8 0xfffaf7850ff13949
  call e8 0x7c6f748ff
  call e8 0x3948fffffaea850f
  call e8 0x4c37148d4c1774fa
  call e8 0x32148d4c0e73d239
  call e8 0xfacee90573d7394c
  call e8 0x4c1774f83949ffff
  call e8 0xe73d0394d37148d
  call e8 0x73d7394c30148d4d
  call e8 0xc031fffffab2e905
  call e8 0xff33d7210fe8348
  call e8 0x6f0f41f3f032546f
  call e8 0x4cd3fb0f66f0305c
  call e8 0x1a77d0394cf0568d
  call e8 0xf41f302046f0ff3
  call e8 0xf3c1fb0f66000c6f
  call e8 0x10c0834807047f0f
  call e8 0xf037547f0ff3e1eb
  call e8 0x1573f03948c3c031
  call e8 0x1c8b4d02148b4c
  call e8 0x480714894cda294d
  call e8 0xc3c031e6eb08c083
  call e8 0xfffa47850ff13948
  call e8 0xfa3e850ff13949ff
  call e8 0x4c1774fa3948ffff
  call e8 0xe73d2394c37148d
  call e8 0x73d7394c32148d4c
  call e8 0x3949fffffa22e905
  call e8 0x4d37148d4c1774f8
  call e8 0x30148d4d0e73d039
  call e8 0xfa06e90573d7394c
  call e8 0x10fe8348c031ffff
  call e8 0xf032546f0ff33d72
  call e8 0x66f0305c6f0f41f3
  call e8 0x4cf0568d4cd3db0f
  call e8 0x46f0ff31a77d039
  call e8 0x66000c6f0f41f302
  call e8 0x7047f0ff3c1db0f
  call e8 0xff3e1eb10c08348
  call e8 0x48c3c031f037547f
  call e8 0x14b60f441773f039
  call e8 0x214d001cb60f4502
  call e8 0xc0834807148844da
  call e8 0x3948c3c031e4eb01
  call e8 0x49fffff999850ff1
  call e8 0xfffff990850ff139
  call e8 0x148d4c1774fa3948
  call e8 0x8d4c0e73d2394c37
  call e8 0xe90573d7394c3214
  call e8 0x74f83949fffff974
  call e8 0xd0394d37148d4c17
  call e8 0x394c30148d4d0e73
  call e8 0xfffff958e90573d7
  call e8 0x3d7210fe8348c031
  call e8 0x41f3f032546f0ff3
  call e8 0xeb0f66f0305c6f0f
  call e8 0xd0394cf0568d4cd3
  call e8 0xf302046f0ff31a77
  call e8 0xeb0f66000c6f0f41
  call e8 0x834807047f0ff3c1
  call e8 0x547f0ff3e1eb10c0
  call e8 0xf03948c3c031f037
  call e8 0x450214b60f441773
  call e8 0x44da094d001cb60f
  call e8 0xeb01c08348071488
  call e8 0xff13948c3c031e4
  call e8 0xf13949fffff8eb85
  call e8 0x3948fffff8e2850f
  call e8 0x4c37148d4c1774fa
  call e8 0x32148d4c0e73d239
  call e8 0xf8c6e90573d7394c
  call e8 0x4c1774f83949ffff
  call e8 0xe73d0394d37148d
  call e8 0x73d7394c30148d4d
  call e8 0xc031fffff8aae905
  call e8 0xff33d7210fe8348
  call e8 0x6f0f41f3f032546f
  call e8 0x4cd3ef0f66f0305c
  call e8 0x1a77d0394cf0568d
  call e8 0xf41f302046f0ff3
  call e8 0xf3c1ef0f66000c6f
  call e8 0x10c0834807047f0f
  call e8 0xf037547f0ff3e1eb
  call e8 0x1773f03948c3c031
  call e8 0xb60f450214b60f44
  call e8 0x148844da314d001c
  call e8 0x31e4eb01c0834807
  call e8 0x3d850ff13948c3c0
  call e8 0x850ff13949fffff8
  call e8 0x74fa3948fffff834
  call e8 0xd2394c37148d4c17
  call e8 0x394c32148d4c0e73
  call e8 0xfffff818e90573d7
  call e8 0x148d4c1774f83949
  call e8 0x8d4d0e73d0394d37
  call e8 0xe90573d7394c3014
  call e8 0x8348c031fffff7fc
  call e8 0x546f0ff33d7210fe
  call e8 0x305c6f0f41f3f032
  call e8 0x568d4cd3da0f66f0
  call e8 0xff31a77d0394cf0
  call e8 0xc6f0f41f302046f
  call e8 0x7f0ff3c1da0f6600
  call e8 0xe1eb10c083480704
  call e8 0xc031f037547f0ff3
  call e8 0xf441b73f03948c3
  call e8 0x1cb60f450214b6
  call e8 0x44d3470f4dda394d
  call e8 0xeb01c08348071488
  call e8 0xff13948c3c031e0
  call e8 0xf13949fffff78b85
  call e8 0x3948fffff782850f
  call e8 0x4c37148d4c1774fa
  call e8 0x32148d4c0e73d239
  call e8 0xf766e90573d7394c
  call e8 0x4c1774f83949ffff
  call e8 0xe73d0394d37148d
  call e8 0x73d7394c30148d4d
  call e8 0xc031fffff74ae905
  call e8 0xff33d7210fe8348
  call e8 0x6f0f41f3f032546f
  call e8 0x4cd3de0f66f0305c
  call e8 0x1a77d0394cf0568d
  call e8 0xf41f302046f0ff3
  call e8 0xf3c1de0f66000c6f
  call e8 0x10c0834807047f0f
  call e8 0xf037547f0ff3e1eb
  call e8 0x1b73f03948c3c031
  call e8 0xb60f450214b60f44
  call e8 0x420f4dda394d001c
  call e8 0xc0834807148844d3
  call e8 0x3948c3c031e0eb01
  call e8 0x48fffff6d9850ff1
  call e8 0x37148d4c1774fa39
  call e8 0x148d4c0e73d2394c
  call e8 0xbde90573d7394c32
  call e8 0xfa3948c031fffff6
  call e8 0x287210fe83484174
  call e8 0x8d4cf032546f0ff3
  call e8 0xf31077d0394cf056
  call e8 0x47f0ff302046f0f
  call e8 0xf3ebeb10c0834807
  call e8 0xc3c031f037547f0f
  call e8 0xb60f440e73f03948
  call e8 0xff48071488440214
  call e8 0xb60fc3c031edebc0
  call e8 0x6601010101d269d2
  call e8 0xc0700f66c26e0f
  call e8 0x1d7210fe8348c031
  call e8 0x77d0394cf0568d4c
  call e8 0x834807047f0ff30b
  call e8 0x447f0ff3f0eb10c0
  call e8 0xf03948c3c031f037
  call e8 0xc0ff480714880873
  call e8 0xef0f66c3c031f3eb
  call e8 0x4cc931d2ef0f66c9
  call e8 0x7210fe8348f0568d
  call e8 0xff31377d1394c18
  call e8 0x66c2f60f660f046f
  call e8 0xeb10c18348c8d40f
  call e8 0x730f66c16f0f66e8
  call e8 0x4866c8d40f6608d8
  call e8 0xd73f13948c87e0f
  call e8 0xd8014c0f1cb60f44
  call e8 0xc031c3eeebc1ff48
  call e8 0x4cc9314d75ce3948
  call e8 0x7210fe8348f0568d
  call e8 0xff32277d1394c27
  call e8 0xa0c6f0ff30f046f
  call e8 0xd70f4466c1740f66
  call e8 0xfffffb8141d8
  call e8 0xd9eb10c183482075
  call e8 0xb60f441073f13948
  call e8 0xa750a1c3a440f1c
  call e8 0x1b8ebebc1ff48
  call e8 0x6944d2b60fc30000
  call e8 0xf416601010101da
  call e8 0x3100c9700f66cb6e
  call e8 0xfe8348f0568d4cc0
  call e8 0x2177d0394c267210
  call e8 0x740f6607046f0ff3
  call e8 0x8545d8d70f4466c1
  call e8 0xeb10c083480675db
  call e8 0xd8014cdbbc0f45e2
  call e8 0x14380b73f03948c3
  call e8 0xf1ebc0ff48057407
  call e8 0xc00000c3f08948c3
  call e8 0xc000007fc000007f
  call e8 0xf139487fc000007f
  call e8 0x3949fffff512850f
  call e8 0x48fffff509850ff1
  call e8 0x850f00000003c6f7
  call e8 0x74fa3948fffff4fc
  call e8 0xd2394c37148d4c17
  call e8 0x394c32148d4c0e73
  call e8 0xfffff4e0e90573d7
  call e8 0x148d4c1774f83949
  call e8 0x8d4d0e73d0394d37
  call e8 0xe90573d7394c3014
  call e8 0x923d100ffffff4c4
  call e8 0xfe8348c031ffffff
  call e8 0xf03254100f617210
  call e8 0x580ff0305c100f41
  call e8 0x3edc20fea280fd3
  call e8 0x540ff2550ff5280f
  call e8 0x4cd6280ff5560fef
  call e8 0x2c77d0394cf0568d
  call e8 0xc100f410204100f
  call e8 0xfe8280fc1580f00
  call e8 0x550ff5280f03edc2
  call e8 0xff5560fef540ff0
  call e8 0x83480704110fc628
  call e8 0x3754110fcfeb10c0
  call e8 0x73f03948c3c031f0
  call e8 0x41f30204100ff330
  call e8 0xc1580ff3000c100f
  call e8 0xf03edc20fe8280f
  call e8 0xef540ff0550ff528
  call e8 0xff3c6280ff5560f
  call e8 0xeb04c08348070411
  call e8 0xff13948c3c031cb
  call e8 0xf13949fffff41385
  call e8 0xf748fffff40a850f
  call e8 0xfd850f00000003c6
  call e8 0x1774fa3948fffff3
  call e8 0x73d2394c37148d4c
  call e8 0xd7394c32148d4c0e
  call e8 0x49fffff3e1e90573
  call e8 0x37148d4c1774f839
  call e8 0x148d4d0e73d0394d
  call e8 0xc5e90573d7394c30
  call e8 0xfe933d100ffffff3
  call e8 0x10fe8348c031ffff
  call e8 0x41f03254100f6172
  call e8 0xd35c0ff0305c100f
  call e8 0xf03edc20fea280f
  call e8 0xef540ff2550ff528
  call e8 0x8d4cd6280ff5560f
  call e8 0xf2c77d0394cf056
  call e8 0xc100f41020410
  call e8 0xc20fe8280fc15c0f
  call e8 0xf0550ff5280f03ed
  call e8 0x280ff5560fef540f
  call e8 0xc083480704110fc6
  call e8 0xf03754110fcfeb10
  call e8 0x3073f03948c3c031
  call e8 0xf41f30204100ff3
  call e8 0xfc15c0ff3000c10
  call e8 0x280f03edc20fe828
  call e8 0xfef540ff0550ff5
  call e8 0x110ff3c6280ff556
  call e8 0xcbeb04c083480704
  call e8 0x850ff13948c3c031
  call e8 0xff13949fffff314
  call e8 0xc6f748fffff30b85
  call e8 0xf2fe850f00000003
  call e8 0x4c1774fa3948ffff
  call e8 0xe73d2394c37148d
  call e8 0x73d7394c32148d4c
  call e8 0x3949fffff2e2e905
  call e8 0x4d37148d4c1774f8
  call e8 0x30148d4d0e73d039
  call e8 0xf2c6e90573d7394c
  call e8 0xfffd943d100fffff
  call e8 0x7210fe8348c031ff
  call e8 0xf41f03254100f61
  call e8 0xfd3590ff0305c10
  call e8 0x280f03edc20fea28
  call e8 0xfef540ff2550ff5
  call e8 0x568d4cd6280ff556
  call e8 0x100f2c77d0394cf0
  call e8 0xf000c100f410204
  call e8 0xedc20fe8280fc159
  call e8 0xff0550ff5280f03
  call e8 0xc6280ff5560fef54
  call e8 0x10c083480704110f
  call e8 0x31f03754110fcfeb
  call e8 0xf33073f03948c3c0
  call e8 0x100f41f30204100f
  call e8 0x280fc1590ff3000c
  call e8 0xf5280f03edc20fe8
  call e8 0x560fef540ff0550f
  call e8 0x4110ff3c6280ff5
  call e8 0x31cbeb04c0834807
  call e8 0x15850ff13948c3c0
  call e8 0x850ff13949fffff2
  call e8 0x3c6f748fffff20c
  call e8 0xfff1ff850f000000
  call e8 0x8d4c1774fa3948ff
  call e8 0x4c0e73d2394c3714
  call e8 0x573d7394c32148d
  call e8 0xf83949fffff1e3e9
  call e8 0x394d37148d4c1774
  call e8 0x4c30148d4d0e73d0
  call e8 0xfff1c7e90573d739
  call e8 0xfffffc953d100fff
  call e8 0x617210fe8348c031
  call e8 0x100f41f03254100f
  call e8 0x280fd35e0ff0305c
  call e8 0xf5280f03edc20fea
  call e8 0x560fef540ff2550f
  call e8 0xf0568d4cd6280ff5
  call e8 0x4100f2c77d0394c
  call e8 0x5e0f000c100f4102
  call e8 0x3edc20fe8280fc1
  call e8 0x540ff0550ff5280f
  call e8 0xfc6280ff5560fef
  call e8 0xeb10c08348070411
  call e8 0xc031f03754110fcf
  call e8 0xff33073f03948c3
  call e8 0xc100f41f3020410
  call e8 0xe8280fc15e0ff300
  call e8 0xff5280f03edc20f
  call e8 0xf5560fef540ff055
  call e8 0x704110ff3c6280f
  call e8 0xc031cbeb04c08348
  call e8 0xf116850ff13948c3
  call e8 0x3c6f748ffff
  call e8 0x48fffff109850f00
  call e8 0x37148d4c1774fa39
  call e8 0x148d4c0e73d2394c
  call e8 0xede90573d7394c32
  call e8 0xfbbb3d100ffffff0
  call e8 0xfe06e0f4166ffff
  call e8 0xfe8348c03100e4c6
  call e8 0xf03254100f567210
  call e8 0xc20fea280fd4590f
  call e8 0xf2550ff5280f03ed
  call e8 0x280ff5560fef540f
  call e8 0xd0394cf0568d4cd6
  call e8 0x590f0204100f2777
  call e8 0x3edc20fe8280fc4
  call e8 0x540ff0550ff5280f
  call e8 0xfc6280ff5560fef
  call e8 0xeb10c08348070411
  call e8 0xc031f03754110fd4
  call e8 0xff32a73f03948c3
  call e8 0xfc4590ff3020410
  call e8 0x280f03edc20fe828
  call e8 0xfef540ff0550ff5
  call e8 0x110ff3c6280ff556
  call e8 0xd1eb04c083480704
  call e8 0x850ff13948c3c031
  call e8 0x3c6f748fffff044
  call e8 0xfff037850f000000
  call e8 0x8d4c1774fa3948ff
  call e8 0x4c0e73d2394c3714
  call e8 0x573d7394c32148d
  call e8 0x3d100ffffff01be9
  call e8 0x6e0f4166fffffae9
  call e8 0x48c03100e4c60fe0
  call e8 0x54100f657210fe83
  call e8 0x5c100fd4590ff032
  call e8 0xea280fd3580ff037
  call e8 0xff5280f03edc20f
  call e8 0xf5560fef540ff255
  call e8 0x4cf0568d4cd6280f
  call e8 0x204100f2e77d039
  call e8 0xf070c100fc4590f
  call e8 0xedc20fe8280fc158
  call e8 0xff0550ff5280f03
  call e8 0xc6280ff5560fef54
  call e8 0x10c083480704110f
  call e8 0x31f03754110fcdeb
  call e8 0xf33373f03948c3c0
  call e8 0xc4590ff30204100f
  call e8 0x580ff3070c100ff3
  call e8 0x3edc20fe8280fc1
  call e8 0x540ff0550ff5280f
  call e8 0xf3c6280ff5560fef
  call e8 0x4c083480704110f
  call e8 0xfe8348c3c031c8eb
  call e8 0x49ffffef59850f04
  call e8 0xffffef50850fc939
  call e8 0xf00000003c1f748
  call e8 0xe4570fffffef4385
  call e8 0x508d4cc031ed570f
  call e8 0x100f2677ca394920
  call e8 0x41100254100f0204
  call e8 0x5c100f41000c100f
  call e8 0xd3590fc1590f1000
  call e8 0x8348ea580fe0580f
  call e8 0x73c83948d1eb20c0
  call e8 0xc0570f40ec83485e
  call e8 0x2444110f2404110f
  call e8 0x110f202444110f10
  call e8 0x8b44d23145302444
  call e8 0x8b45141c8946021c
  call e8 0x4820145c8946001c
  call e8 0x4804c2834904c083
  call e8 0x2404100fe272c839
  call e8 0x4c100f102454100f
  call e8 0xf30245c100f2024
  call e8 0xe0580fd3590fc159
  call e8 0xf40c48348ea580f
  call e8 0xe0580fc4120fe558
  call e8 0xf301c0c60fc4280f
  call e8 0x97be42e0fe0580f
  call e8 0x6e0f667fc00000b8
  call e8 0xc3c03127110ff3e0
  call e8 0xee76850f04fe8348
  call e8 0x3c1f748ffff
  call e8 0xfffffee69850f00
  call e8 0x4cc031ed570fe457
  call e8 0x1577ca394920508d
  call e8 0x254100f0204100f
  call e8 0x48ea580fe0580f10
  call e8 0xc83948e2eb20c083
  call e8 0x570f40ec83484573
  call e8 0x44110f2404110fc0
  call e8 0xf202444110f1024
  call e8 0x44d2314530244411
  call e8 0x48141c8946021c8b
  call e8 0x4804c2834904c083
  call e8 0x2404100feb72c839
  call e8 0xe0580f102454100f
  call e8 0xf40c48348ea580f
  call e8 0xe0580fc4120fe558
  call e8 0xf301c0c60fc4280f
  call e8 0x97be42e0fe0580f
  call e8 0x6e0f667fc00000b8
  call e8 0xc3c03127110ff3e0
endfn
; vec-end

