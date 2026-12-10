.cpu "65c02"
* = $0801
    .word second,10
    .byte $9e
    .text "8192"
    .byte 0
second:
    .word end_program,20
    .byte $8b,$c2
    .text "(7679)"
    .byte $b2
    .text "1"
    .byte $a7,$93
    .text '"PETSGI-TMP.PRG",8'
    .byte 0
end_program:
    .word 0

* = $2000
    jsr $2100
    lda $1dff
    beq done
    ; Keep BASIC's strings and variables below the resident loader and URL.
    ldx #$ff
    ldy #$1d
    clc
    jsr $ff99
done:
    rts
* = $2100
    .binary "loader.prg",2
