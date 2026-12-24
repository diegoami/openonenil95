; Register numbers and the RR macro.
; RR mnemonic, destination, source: the "register <- r/m" encoding of a register pair.
; The original's inline assembly uses it where NASM would emit the "r/m <- register" form.
%define RN_ax 0
%define RN_cx 1
%define RN_dx 2
%define RN_bx 3
%define RN_sp 4
%define RN_bp 5
%define RN_si 6
%define RN_di 7
%define RN_al 0
%define RN_cl 1
%define RN_dl 2
%define RN_bl 3
%define RN_ah 4
%define RN_ch 5
%define RN_dh 6
%define RN_bh 7
%define RN_eax 0
%define RW_eax 3
%define RN_ecx 1
%define RW_ecx 3
%define RN_edx 2
%define RW_edx 3
%define RN_ebx 3
%define RW_ebx 3
%define RN_esp 4
%define RW_esp 3
%define RN_ebp 5
%define RW_ebp 3
%define RN_esi 6
%define RW_esi 3
%define RN_edi 7
%define RW_edi 3
%define RW_ax 1
%define RW_cx 1
%define RW_dx 1
%define RW_bx 1
%define RW_sp 1
%define RW_bp 1
%define RW_si 1
%define RW_di 1
%define RW_al 0
%define RW_cl 0
%define RW_dl 0
%define RW_bl 0
%define RW_ah 0
%define RW_ch 0
%define RW_dh 0
%define RW_bh 0
%define RO_add 0x02
%define RO_or  0x0A
%define RO_adc 0x12
%define RO_sbb 0x1A
%define RO_and 0x22
%define RO_sub 0x2A
%define RO_xor 0x32
%define RO_cmp 0x3A
%define RO_mov 0x8A
%macro RR 3
  %if RW_%2 != RW_%3
    %error RR operands differ in size
  %endif
  %if RW_%2 == 3
    db 0x66
  %endif
  db RO_%1 | (RW_%2 & 1), 0xC0 | (RN_%2 << 3) | RN_%3
%endmacro
