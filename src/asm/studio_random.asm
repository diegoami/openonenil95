; The studio library's random numbers, original 24AC:0CDC-0D5E. Matching source, hand-written.
;
; One 16-bit generator serves the game: seed := seed * 7ABDh + 1B0Fh (mod 65536). A draw of n
; returns the high word of seed * n, plus one: 1..n, unsigned; n = 0 returns 1 and still steps.
; Compiler shape: ENTER 2 for the function result, result copied to a local and back.
; All four are far routines that remove their own arguments (Pascal convention).

RANDOM_FACTOR    equ 0x7ABD
RANDOM_INCREMENT equ 0x1B0F

; function NextRandom(var Seed: Word; N: Word): Word;
; In: [bp+6] N, [bp+8] far pointer to the seed. Out: AX (and DX) = draw. Writes the seed.
; Clobbers BX, SI, DI, ES. The body between the frame and the result is inline assembly.
Studio_NextRandom:
.n      equ 6
.seed   equ 8
.result equ -2
    enter 2, 0
    push ds
    lds si, [bp+.seed]
    push ds
    push si
    lodsw
    mov bx, RANDOM_FACTOR
    mul bx
    add ax, RANDOM_INCREMENT
    pop di
    pop es
    stosw
    mul word [bp+.n]
    pop ds
    inc dx
    mov [bp+.result], dx
    mov ax, [bp+.result]
    leave
    retf 6

; function Random(N: Word): Word;      a draw from the program's seed, 1..N
Studio_Random:
.n      equ 6
.result equ -2
    enter 2, 0
    les di, [StudioSeedPtr]
    push es
    push di
    push word [bp+.n]
    push cs
    call near Studio_NextRandom
    mov [bp+.result], ax
    mov ax, [bp+.result]
    leave
    retf 2

; function OneIn(N: Word): Boolean;    true when a draw of N is 1. AH keeps the draw's high byte.
Studio_OneIn:
.n      equ 6
.result equ -1
    enter 2, 0
    les di, [StudioSeedPtr]
    push es
    push di
    push word [bp+.n]
    push cs
    call near Studio_NextRandom
    cmp ax, strict word 1       ; the compiler does not use the sign-extended byte form for AX
    mov al, 0
    jne short .store
    inc ax
.store:
    mov [bp+.result], al
    mov al, [bp+.result]
    leave
    retf 2

; function CoinFlip: Boolean;          true when a draw of 2 is 1
Studio_CoinFlip:
.result equ -1
    enter 2, 0
    les di, [StudioSeedPtr]
    push es
    push di
    push byte 2
    push cs
    call near Studio_NextRandom
    cmp ax, strict word 1
    mov al, 0
    jne short .store
    inc ax
.store:
    mov [bp+.result], al
    mov al, [bp+.result]
    leave
    retf
