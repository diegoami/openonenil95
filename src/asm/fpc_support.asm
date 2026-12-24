; Run-time helpers Free Pascal calls from compiled units. Written for this repository.
bits 16
cpu 286
segment FPCSUP align=16 class=CODE use16

; function fpc_mul_dword(a, b: LongWord): LongWord; far, removes its arguments. Low 32 bits in DX:AX.
global fpc_mul_dword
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
