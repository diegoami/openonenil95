; The half of our own run-time (src/pas/runtime.pas) that Pascal cannot express: the first instructions of the
; program, interrupt handlers, calls of an interrupt by number, 32-bit division. Written for this repository;
; it takes the place of Borland's System and Dos units in the mixed build. All routines are far and remove their arguments.
bits 16
cpu 286
segment RUNSUP align=16 class=CODE use16
extern DATA_BASE, RandSeed, PrefixSeg, HeapPtr, HeapEnd, StackEnd
extern InstallHandlers, StopAt, System_Halt

UNINITIALISED equ 0xA530        ; the data segment from here on is not in the file
UNINITIALISED_END equ 0xFB80

; procedure InitSystem; DOS has just started the program: ES is its prefix, DS too.
; Sets DS, clears the variables, gives the memory behind the stack to the heap.
global System_Init
System_Init:
    cld
    mov ax, seg DATA_BASE
    mov ds, ax
    mov [PrefixSeg], es
    mov ax, [es:2]              ; the end of the program's memory
    mov [HeapEnd+2], ax
    push ds
    pop es
    mov di, UNINITIALISED
    mov cx, (UNINITIALISED_END - UNINITIALISED) / 2
    xor ax, ax
    rep stosw
    mov [HeapEnd], ax
    mov [HeapPtr], ax
    mov ax, StackEnd
    shr ax, 4
    mov cx, ss
    add ax, cx
    mov [HeapPtr+2], ax
    call far InstallHandlers
    retf

; INT 0, a division by zero or with too large a quotient: run-time error 200 at the interrupted place.
global DivideError
DivideError:
    pop bx
    pop cx
    push 200
    push cx
    push bx
    mov ax, seg DATA_BASE
    mov ds, ax
    cld
    sti
    call far StopAt             ; does not return

; INT 23h, Ctrl-C seen by DOS: the program ends with code 255.
global BreakRequest
BreakRequest:
    push 255
    mov ax, seg DATA_BASE
    mov ds, ax
    cld
    sti
    call far System_Halt        ; does not return

; INT 24h, a device failed. The DOS call in progress returns with carry and 150 + the device's error in AX,
; or FFFFh for functions below 39h; the game knows 152 as "Drive not ready". On the stack: 3 words of DOS, then
; the caller's AX, BX, CX, DX, SI, DI, BP, DS, ES, and its return address with the flags.
global DeviceError
DeviceError:
    sti
    add sp, 3 * 2
    mov bp, sp
    and di, 0x1F
    add di, 150
    cmp byte [bp+1], 0x39
    jae .code
    mov di, 0xFFFF
.code:
    mov [bp], di
    or byte [bp+11*2], 1
    mov ah, 0x54                ; DOS is in order again after any of its higher functions
    int 0x21
    pop ax
    pop bx
    pop cx
    pop dx
    pop si
    pop di
    pop bp
    pop ds
    pop es
    iret

; procedure MsDos(var Registers: TRegisters);
global MsDos
MsDos:
    push bp
    mov bp, sp
    push 0x21
    push word [bp+8]
    push word [bp+6]
    push cs
    call near Intr
    pop bp
    retf 4

; procedure Intr(Number: Byte; var Registers: TRegisters);
; The interrupt instruction is put together on the stack: INT Number / RETF.
global Intr
Intr:
.registers equ 6
.number equ 10
    push bp
    mov bp, sp
    push ds
    push 0x90CB                 ; RETF, NOP
    mov ah, [bp+.number]
    mov al, 0xCD
    push ax
    mov bx, sp
    push cs
    push .back
    push ss
    push bx
    cld
    lds si, [bp+.registers]
    mov ax, [si]
    mov bx, [si+2]
    mov cx, [si+4]
    mov dx, [si+6]
    mov bp, [si+8]
    mov di, [si+12]
    mov es, [si+16]
    push word [si+10]
    mov ds, [si+14]
    pop si
    retf                        ; to the INT, whose RETF comes back here
.back:
    pushf
    push es
    push di
    push bp
    push ds
    push si
    mov bp, sp                  ; SI, DS, BP, DI, ES, flags, INT and RETF, DS, BP, return address, arguments
    cld
    les di, [bp+24]
    stosw
    mov ax, bx
    stosw
    mov ax, cx
    stosw
    mov ax, dx
    stosw
    mov ax, [bp+4]
    stosw
    mov ax, [bp]
    stosw
    mov ax, [bp+6]
    stosw
    mov ax, [bp+2]
    stosw
    mov ax, [bp+8]
    stosw
    mov ax, [bp+10]
    stosw
    add sp, 16
    pop ds
    pop bp
    retf 6

; procedure SetIntVec(Number: Byte; Vector: Pointer); leaves the direction flag alone, as the original does.
global SetIntVec
SetIntVec:
    push bp
    mov bp, sp
    push ds
    lds dx, [bp+6]
    mov al, [bp+10]
    mov ah, 0x25
    int 0x21
    pop ds
    pop bp
    retf 6

; procedure Randomize; DOS's time of day: hour and minute in the low word, seconds in the high one.
global System_Randomize
System_Randomize:
    mov ah, 0x2C
    int 0x21
    mov [RandSeed+2], dx
    mov [RandSeed], cx
    retf

; function fpc_div_longint(Divisor, Dividend: LongInt): LongInt; Free Pascal calls it for `div`.
; Rounds towards zero. Zero as divisor, or a quotient of 2^31, is the processor's INT 0.
global fpc_div_longint
fpc_div_longint:
.dividend equ 6
.divisor equ 10
    push bp
    mov bp, sp
    push si
    push di
    mov ax, [bp+.dividend]
    mov dx, [bp+.dividend+2]
    mov cx, [bp+.divisor]
    mov bx, [bp+.divisor+2]
    or dx, dx
    jns .dividend_positive
    neg dx
    neg ax
    sbb dx, 0
.dividend_positive:
    or bx, bx
    jns .divisor_positive
    neg bx
    neg cx
    sbb bx, 0
.divisor_positive:
    or bx, bx
    jnz .long
    mov si, ax                  ; a divisor of one word: high word first, then the remainder with the low word
    mov ax, dx
    xor dx, dx
    div cx
    xchg ax, si
    div cx
    mov dx, si
    jmp .sign
.long:                          ; halve both until the divisor fits a word; the quotient is right or one too large
    mov si, cx
    mov di, bx
.halve:
    shr dx, 1
    rcr ax, 1
    shr di, 1
    rcr si, 1
    or di, di
    jnz .halve
    div si
    mov si, ax                  ; the quotient; is quotient * divisor above the dividend?
    mul bx
    mov di, ax
    mov ax, si
    mul cx
    add dx, di
    mov bx, [bp+.dividend]
    mov cx, [bp+.dividend+2]
    or cx, cx
    jns .compare
    neg cx
    neg bx
    sbb cx, 0
.compare:
    sub bx, ax
    sbb cx, dx
    sbb si, 0
    mov ax, si
    xor dx, dx
.sign:
    mov cx, [bp+.dividend+2]
    xor cx, [bp+.divisor+2]
    js .negative
    or dx, dx
    jns .done
    xor cx, cx                  ; 2^31 is not a LongInt
    div cx
.negative:
    neg dx
    neg ax
    sbb dx, 0
.done:
    pop di
    pop si
    pop bp
    retf 8

; function TakeDigit(var Value: LongWord): Word; Value mod 10; leaves Value div 10.
global TakeDigit
TakeDigit:
    push bp
    mov bp, sp
    les bx, [bp+6]
    mov cx, 10
    xor dx, dx
    mov ax, [es:bx+2]
    div cx
    mov [es:bx+2], ax
    mov ax, [es:bx]
    div cx
    mov [es:bx], ax
    mov ax, dx
    pop bp
    retf 4

; procedure WritePort(Port: Word; Value: Byte);
global WritePort
WritePort:
    push bp
    mov bp, sp
    mov dx, [bp+8]
    mov al, [bp+6]
    out dx, al
    pop bp
    retf 4
