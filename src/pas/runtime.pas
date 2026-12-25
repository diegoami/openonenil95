{ The run-time of the mixed build: our own code in the place of Borland's System, Dos and Crt units.

  Only what the game calls, and only what it can see of it. The original's routines are Borland's work, not the
  game's, and are not reproduced: src/gen holds them as disassembly for the exact build. The addresses are those of
  the routines replaced; tools/runtime_cases.py compares the two. The rest is in src/asm/interrupts.asm.

  Not here because the game never asks for it: giving memory back, reading and writing Pascal files, the
  6-byte Real, Delay, windows, overlays. Borland's Crt measures at the start how fast the computer is, for
  Delay, and fails with a run-time error 200 on a fast one; the game has no Delay, and this unit measures nothing. }
unit RunTime;
{$mode fpc}
{$calling pascal}
{$F+,Q-,R-,S-,B-}
interface

uses
  GameData, GameVars;

type
  string20 = string[20];
  string11 = string[11];
  string80 = string[80];
  TKeys = set of Char;
  { Registers for Intr, in the order the game's records have them. }
  TRegisters = packed record
    AX, BX, CX, DX, BP, SI, DI, DS, ES, Flags: Word;
  end;
  { DOS's record of a directory search; the name as a Pascal string. }
  TSearchRec = packed record
    Fill: array[1..21] of Byte;
    Attributes: Byte;
    Time, Size: LongInt;
    Name: string[12];
  end;

function FarPointer(Segment, Offset: Word): Pointer;

{ ---- Start and end ---- }

{ The first call of the program. }
procedure InitSystem; external name 'System_Init';
procedure InitCrt;
{ Runs the exit procedures and ends the program. }
procedure HaltProgram(Code: Word);

{ ---- Interrupts and DOS ---- }

procedure MsDos(var Registers: TRegisters); external name 'MsDos';
procedure Intr(Number: Byte; var Registers: TRegisters); external name 'Intr';
procedure GetIntVec(Number: Byte; var Vector: Pointer);
procedure SetIntVec(Number: Byte; Vector: Pointer); external name 'SetIntVec';
{ Both leave their result in DosError. }
procedure FindFirst(const Pattern: string; Attributes: Word; var Found: TSearchRec);
procedure FindNext(var Found: TSearchRec);
{ Drive 0 is the current one. At most High characters. }
procedure GetDir(Drive: Byte; var S: string; High: Word);
{ Number: from 1 on. }
procedure GetParameter(var S: string; Number: Word);
{ The time of day as RandSeed. }
procedure Randomize; external name 'System_Randomize';

{ ---- Memory. Nothing is ever given back. ---- }

{ What TakeMemory can still give. }
function MemoryLeft: LongInt;
function TakeMemory(Size: Word): Pointer;

{ ---- Text ---- }

function UpperCase(C: Char): Char;
{ 0 = not there. }
function TextPos(const Part, S: string): Integer;
{ Copy as a procedure. }
procedure CopyText(var Dest: string; const S: string; Index, Count: Integer);
procedure InsertText(const Part: string; var S: string; High: Word; Index: Integer);
procedure DeleteText(var S: string; Index, Count: Integer);
procedure StrLong(Value: LongInt; Width: Integer; var S: string; High: Word);
{ S and a new line at the cursor of the text display. }
procedure WriteLine(const S: string);

{ ---- Sound ---- }

{ Divisor of the speaker's timer for a note: 2 to the power of (15 - Octave) + (11 - Note) / 12, rounded. }
function NoteDivisor(Octave, Note: Word): Word;

implementation

{ Borland's text routines leave the direction flag clear and some callers of the game rely on it. }
procedure ClearDirection; assembler; nostackframe;
asm
  cld
end;

const
  { Interrupts the program takes over and gives back at its end: division, Ctrl-C, a device that failed. }
  HandledCount = 3;
  Handled: array[1..HandledCount] of Byte = (0, $23, $24);
  { 2 to the power of 30 + (11 - Note) / 12 }
  NotePitches: array[0..11] of LongWord = (
    2026954652, 1913190429, 1805811301, 1704458901, 1608794974, 1518500250,
    1433273380, 1352829926, 1276901417, 1205234447, 1137589835, 1073741824);

procedure DivideError; external name 'DivideError';
procedure BreakRequest; external name 'BreakRequest';
procedure DeviceError; external name 'DeviceError';
function TakeDigit(var Value: LongWord): Word; external name 'TakeDigit';
procedure WritePort(Port: Word; Value: Byte); external name 'WritePort';

type
  TProcedure = procedure;
  PBytes = ^TBytes;
  PString = ^string;
  TBytes = array[0..$FFFE] of Byte;

function FarPointer(Segment, Offset: Word): Pointer;
begin
  FarPointer := Pointer(LongInt(Segment) shl 16 + Offset);
end;

{ ---- Start and end ---- }

procedure InstallHandlers; [public, alias: 'InstallHandlers'];
var
  I: Word;
begin
  for I := 1 to HandledCount do
    GetIntVec(Handled[I], SavedVectors[I - 1]);
  SetIntVec(0, @DivideError);
  SetIntVec($23, @BreakRequest);
  SetIntVec($24, @DeviceError);
end;

{ 244A:000D. A text mode, its size, and the colours the display had at the start. }
procedure InitCrt; [public, alias: 'Crt_Init'];
var
  R: TRegisters;
begin
  R.AX := $0F00;
  Intr($10, R);
  if not (Lo(R.AX) in [0..3, 7]) then
  begin
    R.AX := 3;
    Intr($10, R);
    R.AX := $0F00;
    Intr($10, R);
  end;
  WindowLeft := 0;
  WindowTop := 0;
  WindowRight := Hi(R.AX) - 1;
  R.AX := $1130;
  R.BX := 0;
  R.DX := 0;
  Intr($10, R);
  WindowBottom := Lo(R.DX);
  if WindowBottom = 0 then                      { not an EGA or VGA }
    WindowBottom := 24;
  R.AX := $0800;
  R.BX := 0;
  Intr($10, R);
  CrtColour := Hi(R.AX) and $7F;
end;

procedure WriteText(const S: string);
var
  R: TRegisters;
  I: Word;
begin
  for I := 1 to Length(S) do
  begin
    R.AX := $0600;
    R.DX := Ord(S[I]);
    MsDos(R);
  end;
end;

procedure WriteHex(Value: Word);
var
  I, Digit: Word;
  S: string[4];
begin
  S[0] := #4;
  for I := 4 downto 1 do
  begin
    Digit := Value and 15;
    if Digit > 9 then
      Inc(Digit, 7);
    S[I] := Chr(Digit + 48);
    Value := Value shr 4;
  end;
  WriteText(S);
end;

{ An exit procedure may set ExitProc to the next one, or halt again. }
procedure EndProgram;
var
  R: TRegisters;
  Next: Pointer;
  I: Word;
  S: string[3];
begin
  while ExitProc <> nil do
  begin
    Next := ExitProc;
    ExitProc := nil;
    TProcedure(Next)();
  end;
  for I := 1 to HandledCount do
    SetIntVec(Handled[I], SavedVectors[I - 1]);
  if ErrorAddr <> nil then
  begin
    StrLong(ExitCode, 0, S, 3);
    WriteText('Runtime error ');
    WriteText(S);
    WriteText(' at ');
    WriteHex(Seg(ErrorAddr^));
    WriteText(':');
    WriteHex(Ofs(ErrorAddr^));
    WriteText('.'#13#10);
  end;
  R.AX := $4C00 + Lo(ExitCode);
  MsDos(R);
end;

{ 26B9:0116 }
procedure HaltProgram(Code: Word); [public, alias: 'System_Halt'];
begin
  ExitCode := Code;
  ErrorAddr := nil;
  EndProgram;
end;

{ A run-time error. The address is kept as the linker's map has it, wherever DOS loaded the program. }
procedure StopAt(Code: Word; Place: Pointer); [public, alias: 'StopAt'];
begin
  ExitCode := Code;
  ErrorAddr := FarPointer(Seg(Place^) - PrefixSeg - 16, Ofs(Place^));
  EndProgram;
end;

{ ---- Interrupts and DOS ---- }

{ 26A8:007C }
procedure GetIntVec(Number: Byte; var Vector: Pointer); [public, alias: 'GetIntVec'];
var
  R: TRegisters;
begin
  R.AX := $3500 + Number;
  MsDos(R);
  Vector := FarPointer(R.ES, R.BX);
end;

{ Calls DOS with Found as the place for what a search finds. DOS ends the name with a zero. }
procedure Search(var R: TRegisters; var Found: TSearchRec);
var
  Transfer: TRegisters;
  I, Count: Word;
  Name: PBytes;
begin
  Transfer.AX := $1A00;
  Transfer.DS := Seg(Found);
  Transfer.DX := Ofs(Found);
  MsDos(Transfer);
  MsDos(R);
  if Odd(R.Flags) then
  begin
    DosError := R.AX;
    Exit;
  end;
  DosError := 0;
  Name := @Found.Name;
  Count := 0;
  while Name^[Count] <> 0 do
    Inc(Count);
  for I := Count downto 1 do
    Name^[I] := Name^[I - 1];
  Name^[0] := Count;
end;

{ 26A8:0000 }
procedure FindFirst(const Pattern: string; Attributes: Word; var Found: TSearchRec); [public, alias: 'FindFirst'];
var
  R: TRegisters;
  Name: string[80];
begin
  CopyText(Name, Pattern, 1, 79);
  Name[Length(Name) + 1] := #0;
  R.AX := $4E00;
  R.CX := Attributes;
  R.DS := Seg(Name);
  R.DX := Ofs(Name[1]);
  Search(R, Found);
end;

{ 26A8:003E }
procedure FindNext(var Found: TSearchRec); [public, alias: 'FindNext'];
var
  R: TRegisters;
begin
  R.AX := $4F00;
  Search(R, Found);
end;

{ 26B9:092C }
procedure GetDir(Drive: Byte; var S: string; High: Word); [public, alias: 'GetDir'];
var
  R: TRegisters;
  Folder: array[0..67] of Char;
  I: Word;
begin
  if Drive = 0 then
  begin
    R.AX := $1900;
    MsDos(R);
    Drive := Lo(R.AX) + 1;
  end;
  Folder[0] := Chr(Drive + 64);
  Folder[1] := ':';
  Folder[2] := '\';
  R.AX := $4700;
  R.DX := Drive;
  R.DS := Seg(Folder);
  R.SI := Ofs(Folder[3]);
  MsDos(R);
  if Odd(R.Flags) then
    Folder[3] := #0;
  I := 0;
  while (I < High) and (Folder[I] <> #0) do
  begin
    S[I + 1] := Folder[I];
    Inc(I);
  end;
  S[0] := Chr(I);
end;

{ 26B9:08A4. Everything up to a blank separates. }
procedure GetParameter(var S: string; Number: Word); [public, alias: 'GetParameter'];
var
  Line: PString;
  I, Count: Word;
begin
  ClearDirection;
  Line := FarPointer(PrefixSeg, $80);
  I := 1;
  repeat
    Count := 0;
    while (I <= Length(Line^)) and (Line^[I] <= ' ') do
      Inc(I);
    while (I <= Length(Line^)) and (Line^[I] > ' ') do
    begin
      Inc(Count);
      if Number = 1 then
        S[Count] := Line^[I];
      Inc(I);
    end;
    Dec(Number);
  until (Number = 0) or (Count = 0);
  S[0] := Chr(Count);
end;

{ ---- Memory ---- }

{ 26B9:0303 }
function MemoryLeft: LongInt; [public, alias: 'MemoryLeft'];
begin
  MemoryLeft := LongInt(Seg(HeapEnd^) - Seg(HeapPtr^)) shl 4 + Ofs(HeapEnd^) - Ofs(HeapPtr^);
end;

{ 26B9:028A. Blocks are multiples of 8 bytes; an address has an offset of 0 or 8. The callers ask MemoryLeft first. }
function TakeMemory(Size: Word): Pointer; [public, alias: 'TakeMemory'];
var
  Rest: LongInt;
  Next: Word;
begin
  TakeMemory := nil;
  if Size = 0 then
    Exit;
  Rest := (LongInt(Size) + 7) and not LongInt(7);
  if Rest > MemoryLeft then
    StopAt(203, @TakeMemory);
  TakeMemory := HeapPtr;
  Next := Word(Rest and 15) + Ofs(HeapPtr^);
  HeapPtr := FarPointer(Seg(HeapPtr^) + Word(Rest shr 4) + Next shr 4, Next and 15);
end;

{ ---- Text ---- }

{ 26B9:1986 }
function UpperCase(C: Char): Char; [public, alias: 'UpperLetter'];
begin
  if (C >= 'a') and (C <= 'z') then
    C := Chr(Ord(C) - 32);
  UpperCase := C;
end;

{ 26B9:0BFE }
function TextPos(const Part, S: string): Integer; [public, alias: 'TextPos'];
var
  Start, I: Integer;
begin
  ClearDirection;
  TextPos := 0;
  if Length(Part) = 0 then
    Exit;
  for Start := 1 to Length(S) - Length(Part) + 1 do
  begin
    I := 1;
    while (I <= Length(Part)) and (S[Start + I - 1] = Part[I]) do
      Inc(I);
    if I > Length(Part) then
    begin
      TextPos := Start;
      Exit;
    end;
  end;
end;

{ 26B9:0B91. Dest may be S. }
procedure CopyText(var Dest: string; const S: string; Index, Count: Integer); [public, alias: 'CopyText'];
var
  I: Integer;
begin
  ClearDirection;
  if Index < 1 then
    Index := 1;
  if Index > Length(S) then
    Count := 0
  else if Count > Length(S) - Index + 1 then
    Count := Length(S) - Index + 1;
  if Count < 0 then
    Count := 0;
  for I := 1 to Count do
    Dest[I] := S[Index + I - 1];
  Dest[0] := Chr(Count);
end;

{ 26B9:0C9C. What goes beyond High is lost. }
procedure InsertText(const Part: string; var S: string; High: Word; Index: Integer); [public, alias: 'InsertText'];
var
  Before, After, T: string;
begin
  ClearDirection;
  if Index < 1 then
    Index := 1;
  CopyText(Before, S, 1, Index - 1);
  CopyText(After, S, Index, 255);
  T := Before + Part + After;
  CopyText(S, T, 1, High);
end;

{ 26B9:0CFB }
procedure DeleteText(var S: string; Index, Count: Integer); [public, alias: 'DeleteText'];
var
  I, Last: Integer;
begin
  if (Count <= 0) or (Index <= 0) or (Index > 255) then
    Exit;
  ClearDirection;
  if Index > Length(S) then
    Exit;
  if Count > Length(S) - Index + 1 then
    Count := Length(S) - Index + 1;
  Last := Length(S) - Count;
  for I := Index to Last do
    S[I] := S[I + Count];
  S[0] := Chr(Last);
end;

{ 26B9:190A. On the right of Width; a number longer than High loses its end. }
procedure StrLong(Value: LongInt; Width: Integer; var S: string; High: Word); [public, alias: 'StrLong'];
var
  Rest: LongWord;
  Digits: array[1..11] of Char;
  First, Count, I: Integer;
begin
  ClearDirection;
  if Value < 0 then
    Rest := LongWord(-Value)
  else
    Rest := LongWord(Value);
  First := 12;
  repeat
    Dec(First);
    Digits[First] := Chr(48 + TakeDigit(Rest));
  until Rest = 0;
  if Value < 0 then
  begin
    Dec(First);
    Digits[First] := '-';
  end;
  Count := 12 - First;
  if Count > Integer(High) then
    Count := High;
  if Width > Integer(High) then
    Width := High;
  if Width < Count then
    Width := Count;
  for I := 1 to Width - Count do
    S[I] := ' ';
  for I := 1 to Count do
    S[Width - Count + I] := Digits[First + I - 1];
  S[0] := Chr(Width);
end;

type
  { The BIOS's variables at 0040:0000. }
  PDisplayData = ^TDisplayData;
  TDisplayData = packed record
    Unused1: array[0..$48] of Byte;
    Mode: Byte;                                 { 49h }
    Columns: Word;
    Unused2: array[$4C..$4F] of Byte;
    Column, Row: Byte;                          { 50h, of page 0 }
    Unused3: array[$52..$62] of Byte;
    CursorPort: Word;                           { 63h }
  end;

{ 26B9:0878 and 07E5, with 244A:0511 behind them. }
procedure WriteLine(const S: string); [public, alias: 'WriteLine'];
var
  Display: PDisplayData;
  Cells: PBytes;
  I, Row, Column, Cell: Word;

  { At the end of the display it moves up by a line. }
  procedure NextLine;
  var
    R: TRegisters;
  begin
    Column := WindowLeft;
    if Row < WindowBottom then
      Inc(Row)
    else
    begin
      R.AX := $0601;
      R.BX := CrtColour shl 8;
      R.CX := WindowTop shl 8 + WindowLeft;
      R.DX := WindowBottom shl 8 + WindowRight;
      Intr($10, R);
    end;
  end;

begin
  Display := FarPointer(Seg0040, 0);
  if Display^.Mode = 7 then
    Cells := FarPointer(SegB000, 0)
  else
    Cells := FarPointer(SegB800, 0);
  Row := Display^.Row;
  Column := Display^.Column;
  for I := 1 to Length(S) do
  begin
    Cell := 2 * (Row * Lo(Display^.Columns) + Column);
    Cells^[Cell] := Ord(S[I]);
    Cells^[Cell + 1] := CrtColour;
    if Column < WindowRight then
      Inc(Column)
    else
      NextLine;
  end;
  NextLine;
  Display^.Row := Row;
  Display^.Column := Column;
  Cell := Row * Lo(Display^.Columns) + Column;
  WritePort(Display^.CursorPort, $E);
  WritePort(Display^.CursorPort + 1, Hi(Cell));
  WritePort(Display^.CursorPort, $F);
  WritePort(Display^.CursorPort + 1, Lo(Cell));
end;

{ ---- Sound ---- }

{ 1994:017C-01CF computes it in Borland's 6-byte Real, with the same results for 16 octaves of 12 notes. }
function NoteDivisor(Octave, Note: Word): Word; [public, alias: 'NoteDivisor'];
var
  Pitch: LongWord;
  I: Word;
begin
  if Octave > 15 then
    StopAt(205, @NoteDivisor);                  { too large for a Real }
  Pitch := NotePitches[Note];
  for I := 1 to Octave + 14 do
    Pitch := Pitch shr 1;
  NoteDivisor := Word((Pitch + 1) shr 1);
end;

end.
