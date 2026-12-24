; Typed data. A stored screen is: position (1..2000 in the 80x25 text page), rows, columns, then for
; each row characters, ATTR colour, and REP n (n more of the last character).
%define ATTR 0xFF,
%define REP 0,

%macro SCREEN 4                 ; row, column (from 0), rows, columns
    dw %1 * 80 + %2 + 1
    db %3, %4
%endmacro

%macro PSTR 1-2+                ; string[%1]: length byte, text, zeros
    db %%end - %%text
%%text:
  %if %0 > 1
    db %2
  %endif
%%end:
    times %1 - (%%end - %%text) db 0
%endmacro
