; Pitch bounds of the match, original 1994:081B-087A. Matching source, hand-written.
;
; function WithinWxH(Place: packed record Across, Along: ShortInt end): Boolean;
; True when |Along| <= W and |Across| <= H. Both bytes are signed and widened before the absolute
; value, so -128 counts as 128 and is outside. Far, pure, removes its one-word argument.

%macro WITHIN 2                 ; largest |Along|, largest |Across|
.across equ 6
.along  equ 7
.result equ -1
    enter 2, 0
    mov al, [bp+.across]
    cbw
    cwd
    xor ax, dx
    sub ax, dx
    cmp ax, strict word %2
    jg short .outside
    mov al, [bp+.along]
    cbw
    cwd
    xor ax, dx
    sub ax, dx
    cmp ax, strict word %1
    jle short .inside
.outside:
    mov al, 0
    jmp short .done
.inside:
    mov al, 1
.done:
    mov [bp+.result], al
    mov al, [bp+.result]
    leave
    retf 2
%endmacro

Pitch_Within39x9:
    WITHIN 39, 9

Pitch_Within37x8:
    WITHIN 37, 8
