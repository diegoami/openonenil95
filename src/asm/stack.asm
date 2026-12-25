; The stack segment: 16,384 bytes, the compiler's default ({$M 16384,0,655360}).
bits 16
segment STACK align=16 class=STACK use16
    resb 0x4000
global StackEnd
StackEnd:
