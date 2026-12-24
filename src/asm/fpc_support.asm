; Run-time helpers Free Pascal calls from compiled units. Written for this repository.
bits 16
cpu 286
segment FPCSUP align=16 class=CODE use16

; function fpc_mul_dword(a, b: LongWord): LongWord; and the same for LongInt: the low 32 bits do not
; depend on the sign. Far, removes its arguments, result in DX:AX.
global fpc_mul_dword, fpc_mul_longint
fpc_mul_longint:
fpc_mul_dword:
.b equ 6
.a equ 10
    push bp
    mov bp, sp
    mov ax, [bp+.a+2]
    mul word [bp+.b]
    mov cx, ax
    mov ax, [bp+.a]
    mul word [bp+.b+2]
    add cx, ax
    mov ax, [bp+.a]
    mul word [bp+.b]
    add dx, cx
    pop bp
    retf 8
