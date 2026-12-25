; Calls into the original's code that Pascal under Free Pascal cannot express. Written for this repository.
;
; A Turbo Pascal function that returns a string leaves the address of its result on the stack, and Real is
; Borland's 6-byte type in AX:BX:DX. These far routines give both a plain interface.
bits 16
cpu 286
segment TPGLUE align=16 class=CODE use16
extern NumberText, GetShortYear, GetMoneyText, GetCompetitionText, GetCupTitle, GetBaseName, Surname, PercentText
extern GetUpperText, GetPaddedText, GetCentredText, RepeatChar, GetNumberText, GetCurrentFolder, CopyText, GetParameter

; function NumberString(Value: LongInt): string; the original's 231A:07C9, for the original's callers:
; the address of the result stays on the stack. The work is done by NumberText in helpers.pas.
global NumberString
NumberString:
    push bp
    mov bp, sp
    push word [bp+12]
    push word [bp+10]
    push word [bp+8]
    push word [bp+6]
    call far NumberText
    mov sp, bp
    pop bp
    retf 4

; The other way round, for the comparison with the original: string function %1 with %3 words of arguments, the work
; done by procedure %2(var S: string; ...). The address of the result stays on the stack, as in NumberString.
%macro ORIGINAL_FUNCTION 3
global %1
%1:
    push bp
    mov bp, sp
%assign %%at 8 + 2 * %3
%rep %3 + 2
    push word [bp+%%at]
%assign %%at %%at - 2
%endrep
    call far %2
    mov sp, bp
    pop bp
    retf 2 * %3
%endmacro

ORIGINAL_FUNCTION ShortYear, GetShortYear, 1
ORIGINAL_FUNCTION MoneyText, GetMoneyText, 2
ORIGINAL_FUNCTION CompetitionText, GetCompetitionText, 2
ORIGINAL_FUNCTION CupTitle, GetCupTitle, 2
ORIGINAL_FUNCTION BaseName, GetBaseName, 0
ORIGINAL_FUNCTION PlayerName, Surname, 1
ORIGINAL_FUNCTION PercentString, PercentText, 4
ORIGINAL_FUNCTION UpperText, GetUpperText, 2
ORIGINAL_FUNCTION PaddedText, GetPaddedText, 3
ORIGINAL_FUNCTION CentredText, GetCentredText, 3
ORIGINAL_FUNCTION RepeatedChar, RepeatChar, 2
ORIGINAL_FUNCTION LongText, GetNumberText, 2
ORIGINAL_FUNCTION CurrentFolder, GetCurrentFolder, 0
ORIGINAL_FUNCTION CopyString, CopyText, 4
ORIGINAL_FUNCTION ParameterText, GetParameter, 1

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

; procedure fpc_shortstr_to_shortstr(out Dest: string; High: Integer; const S: string);
; An assignment: S is cut at High.
global fpc_shortstr_to_shortstr
fpc_shortstr_to_shortstr:
    push bp
    mov bp, sp
    push ds
    cld
    lds si, [bp+6]
    les di, [bp+12]
    xor ax, ax
    lodsb
    cmp ax, [bp+10]
    jbe .fits
    mov ax, [bp+10]
.fits:
    stosb
    mov cx, ax
    rep movsb
    pop ds
    pop bp
    retf 10

; procedure fpc_shortstr_concat(var Dest: string; High: Integer; const A, B: string);
global fpc_shortstr_concat
fpc_shortstr_concat:
    push bp
    mov bp, sp
    sub sp, 8
    mov ax, [bp+10]             ; an array of the two addresses for the general routine
    mov [bp-8], ax
    mov ax, [bp+12]
    mov [bp-6], ax
    mov ax, [bp+6]
    mov [bp-4], ax
    mov ax, [bp+8]
    mov [bp-2], ax
    push word [bp+18]
    push word [bp+16]
    push word [bp+14]
    push ss
    lea ax, [bp-8]
    push ax
    push 1
    push cs
    call near fpc_shortstr_concat_multi
    mov sp, bp
    pop bp
    retf 14
