; function Clamp1To32(Value: ShortInt): ShortInt; original 1994:0DAE-0DD4. Matching source, hand-written.
; The comparison is signed: 80h-FFh are below 1 and become 1. Far, pure, removes its argument.
Clamp1To32:
.value  equ 6
.result equ -1
    enter 2, 0
    cmp byte [bp+.value], 1
    jge short .upper
    mov byte [bp+.value], 1
    jmp short .done
.upper:
    cmp byte [bp+.value], 32
    jle short .done
    mov byte [bp+.value], 32
.done:
    mov al, [bp+.value]
    mov [bp+.result], al
    mov al, [bp+.result]
    leave
    retf 2
