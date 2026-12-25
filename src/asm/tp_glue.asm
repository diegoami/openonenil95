; Calls into the original's code that Pascal under Free Pascal cannot express. Written for this repository.
;
; A Turbo Pascal function that returns a string leaves the address of its result on the stack, and Real is
; Borland's 6-byte type in AX:BX:DX. These far routines give both a plain interface.
bits 16
cpu 286
segment TPGLUE align=16 class=CODE use16
extern NumberText, GetShortYear, GetMoneyText, GetCompetitionText, GetCupTitle, GetBaseName, Surname, PercentText
extern GetUpperText, GetPaddedText, GetCentredText, RepeatChar, GetNumberText, GetCurrentFolder
extern SYSTEM_07E5, SYSTEM_0878, SYSTEM_08A4, SYSTEM_0B91, System_Halt
extern SYSTEM_0A67, SYSTEM_12C6, SYSTEM_12D8, SYSTEM_12DE, SYSTEM_12EC, SYSTEM_12F8, SYSTEM_149C, SYSTEM_1545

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

; procedure CopyText(var Dest: string; const S: string; Index, Count: Integer);
global CopyText
CopyText:
    push bp
    mov bp, sp
    push word [bp+16]
    push word [bp+14]
    push word [bp+12]
    push word [bp+10]
    push word [bp+8]
    push word [bp+6]
    call far SYSTEM_0B91
    mov sp, bp
    pop bp
    retf 12

; procedure HaltProgram(Code: Word); does not return.
global HaltProgram
HaltProgram:
    push bp
    mov bp, sp
    mov ax, [bp+6]
    call far System_Halt

; %1(var S: string; %3 words of arguments) for the original's string function %2.
%macro STRING_FUNCTION 3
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
    retf 4 + 2 * %3
%endmacro

STRING_FUNCTION GetParameter, SYSTEM_08A4, 1

; procedure WriteLine(var F; const S: string); the original's two calls for WriteLn: the first leaves F to the second.
global WriteLine
WriteLine:
    push bp
    mov bp, sp
    push word [bp+12]
    push word [bp+10]
    push word [bp+8]
    push word [bp+6]
    push 0
    call far SYSTEM_0878
    call far SYSTEM_07E5
    mov sp, bp
    pop bp
    retf 8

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
