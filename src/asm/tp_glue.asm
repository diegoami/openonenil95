; Calls into the original's code that Pascal under Free Pascal cannot express. Written for this repository.
;
; A Turbo Pascal function that returns a string leaves the address of its result on the stack, and Real is
; Borland's 6-byte type in AX:BX:DX. These far routines give both a plain interface.
bits 16
cpu 286
segment TPGLUE align=16 class=CODE use16
extern HELPERS_07C9, COMPET_443C, COMPET_5594
extern SYSTEM_0A67, SYSTEM_12C6, SYSTEM_12D8, SYSTEM_12DE, SYSTEM_12EC, SYSTEM_12F8, SYSTEM_149C, SYSTEM_1545

; procedure NumberText(var S: string; Value: LongInt);
global NumberText
NumberText:
    push bp
    mov bp, sp
    push word [bp+12]
    push word [bp+10]
    push word [bp+8]
    push word [bp+6]
    call far HELPERS_07C9
    mov sp, bp
    pop bp
    retf 8

; procedure Surname(var S: string; Player: Word);
global Surname
Surname:
    push bp
    mov bp, sp
    push word [bp+10]
    push word [bp+8]
    push word [bp+6]
    call far COMPET_443C
    mov sp, bp
    pop bp
    retf 6

; procedure PercentText(var S: string; Part, Whole: LongInt);
global PercentText
PercentText:
    push bp
    mov bp, sp
    push word [bp+16]
    push word [bp+14]
    push word [bp+12]
    push word [bp+10]
    push word [bp+8]
    push word [bp+6]
    call far COMPET_5594
    mov sp, bp
    pop bp
    retf 12

; function NoteDivisor(Octave, Note: Word): Word;
; Round(Exp(Ln(2.0) * ((15 - Octave) + (11 - Note) / 12.0))); the differences are unsigned words.
; Same operations in the same order as 1994:017C-01CF, so the rounding is the original's.
global NoteDivisor
NoteDivisor:
.note   equ 6
.octave equ 8
    push bp
    mov bp, sp
    mov ax, 11
    sub ax, [bp+.note]
    xor dx, dx
    call far SYSTEM_12EC        ; LongInt to Real
    mov cx, 0x84                ; 12.0
    xor si, si
    mov di, 0x4000
    call far SYSTEM_12DE        ; divide
    push dx
    push bx
    push ax
    mov ax, 15
    sub ax, [bp+.octave]
    xor dx, dx
    call far SYSTEM_12EC
    pop cx
    pop si
    pop di
    call far SYSTEM_12C6        ; add
    push dx
    push bx
    push ax
    mov ax, 0x82                ; 2.0
    xor bx, bx
    xor dx, dx
    call far SYSTEM_149C        ; Ln
    pop cx
    pop si
    pop di
    call far SYSTEM_12D8        ; multiply
    call far SYSTEM_1545        ; Exp
    call far SYSTEM_12F8        ; Round
    mov sp, bp
    pop bp
    retf 4

; function fpc_div_longint(Divisor, Dividend: LongInt): LongInt; Free Pascal's helper, on the
; original's division, so a zero divisor ends in the same run-time error 200.
global fpc_div_longint
fpc_div_longint:
    push bp
    mov bp, sp
    mov ax, [bp+6]
    mov dx, [bp+8]
    mov cx, [bp+10]
    mov bx, [bp+12]
    call far SYSTEM_0A67
    pop bp
    retf 8

; procedure fpc_shortstr_concat_multi(var Dest: string; High: Integer; const Parts: array of ^string);
; Joined in a local buffer first: a part may be Dest itself. Longer results are cut at High.
global fpc_shortstr_concat_multi
fpc_shortstr_concat_multi:
.last  equ 6
.parts equ 8
.high  equ 12
.dest  equ 14
.text  equ -256
    push bp
    mov bp, sp
    sub sp, 256
    push ds
    cld
    push ss
    pop es
    lea di, [bp+.text+1]
    xor dx, dx                  ; length so far
    lds bx, [bp+.parts]
.next:
    cmp word [bp+.last], 0
    jl .done
    push ds
    lds si, [bx]
    xor ax, ax
    lodsb
    mov cx, [bp+.high]
    sub cx, dx
    cmp ax, cx
    ja .fits
    mov cx, ax
.fits:
    add dx, cx
    rep movsb
    pop ds
    add bx, 4
    dec word [bp+.last]
    jmp .next
.done:
    mov [bp+.text], dl
    push ss
    pop ds
    lea si, [bp+.text]
    les di, [bp+.dest]
    mov cx, dx
    inc cx
    rep movsb
    pop ds
    mov sp, bp
    pop bp
    retf 12
