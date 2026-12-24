; Relocatable through little-endian operands in generated BASIC program.
; Scratch literal at $3456, four result bytes in owned REM at $4567.
; Entry checks printable ASCII excluding quotation marks, then calculates
; sum(i*byte) for payload offsets 8..191 using reverse cumulative addition.
; Result: flag 1 and 24-bit sum, or flag 0. No external memory operations.
* = $2000
check:
  php
  sei
  lda #0
  sta $4567
  sta $4568
  sta $4569
  sta $456a
  sta $456b
  sta $456c
  ldx #191
loop:
  lda $3456,x
  cmp #32
  bcc bad
  cmp #127
  bcs bad
  cmp #34
  beq bad
  cpx #8
  bcc prefix
  clc
  adc $456b
  sta $456b
  bcc plus
  inc $456c
plus:
  clc
  lda $4568
  adc $456b
  sta $4568
  lda $4569
  adc $456c
  sta $4569
  bcc next
  inc $456a
  bne next
prefix:
  cmp #48
  bcc bad
  cmp #58
  bcs bad
next:
  dex
  cpx #255
  bne loop
  inc $4567
bad:
  plp
  rts
restore:
  php
  sei
  lda #65
  bne fill
blank:
  php
  sei
  lda #32
fill:
  ldx #191
wipe:
  sta $3456,x
  dex
  cpx #255
  bne wipe
  plp
  rts
