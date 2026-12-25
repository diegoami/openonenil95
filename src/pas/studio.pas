{ The studio library: the whole of original segment 24AC, as Pascal.

  Text cells, small arithmetic, messages on the bottom line, mouse and keyboard, random numbers, files and
  paths, the timer, colours, text in graphics, and the start and end of the program. The game shares it with
  other programs of its makers: some routines have no caller here, and nothing ever loads a font.

  Behaviour, widths and visible order are the original's, names describe the code, addresses are the
  original's. The block moves are inline assembly as they were there: some leave the direction flag set, and
  callers depend on it. A function of the original that returns a string is a procedure GetX here; for the
  comparison src/asm/tp_glue.asm gives it the original's form. }
unit Studio;
{$mode fpc}
{$calling pascal}
{$F+,Q-,R-,S-,B-}
interface

uses
  GameData, GameVars, Borland;

{ A stored screen; the first parameter is where the text page is. }
procedure UnpackScreen(Page: Pointer; const Screen);
procedure GetUpperText(var S: string; const Text: string);
procedure MoveBytes(const Source; var Dest; Count: Word);
{ Exchanges Count bytes, from the first on. }
procedure SwapBytes(var A, B; Count: Word);
procedure FillBytes(var Dest; Count, Value: Word);
procedure FillWords(Dest: Pointer; Count, Value: Word);
function BitSet(Bit, Value: Word): Boolean;
{ Characters of S into every second byte from Cells on; or backwards, the last one at Cells.
  PutTextBack leaves the direction flag set. }
procedure PutText(const S: string; Cells: Pointer);
procedure PutTextBack(const S: string; Cells: Pointer);
{ Colour bytes of Count cells. }
procedure FillColour(Cells: Pointer; Colour: Byte; Count: Word);

procedure LimitInteger(var Value: Integer; Low, High: Integer);
procedure LimitByte(var Value: ShortInt; Low, High: ShortInt);
{ Adds Step to Value and wraps inside Low..High. }
procedure StepWord(var Value: Word; Low, High: Word; Step: Integer);
procedure StepAround(var Value: Byte; Low, High: Byte; Step: Integer);
function Max(A, B: LongInt): LongInt;
function Min(A, B: LongInt): LongInt;

{ The bottom line of the display, kept while a message uses it. }
procedure SaveLine;
procedure RestoreLine;
procedure StopProgram(const S: string80);
{ A message on the bottom line, then a key. }
procedure ShowMessage(const S: string80);

{ Waits for a key and leaves its code in LastKey. }
procedure ReadAnyKey;
function KeyPressed: Boolean;
procedure QueueKey(Code: Word);
{ That long, or until there is a key. }
procedure WaitSeconds(Seconds: Word);

{ 1..N }
function NextRandom(var Seed: Word; N: Word): Word;
function StudioRandom(N: Word): Word;
function OneIn(N: Word): Boolean;
function CoinFlip: Boolean;

{ Files: the result code goes to DiskError, the handle is in FileHandle. }
function CreateFile(const Name: string80): Boolean;
function OpenFile(const Name: string80): Boolean;
procedure CloseFile;
procedure WriteBytes(const Source; Count: Word);
procedure ReadBytes(var Dest; Count: Word);
function ReadWholeFile(const Name: string80; var Dest; Count: Word): Boolean;
function PrinterReady: Boolean;
function IsOnFloppy: Boolean;
{ Folder with drive and final backslash, and a name of eight and three; what is missing is filled in. }
procedure SplitPath(const Path: string80; var Parts: TPathRecord);

{ GetMem and zeros; ends the program when memory is short. }
procedure Reserve(var P: Pointer; Size: Word);
{ 16 colours of 3 bytes. }
procedure SetPalette(const Colours);
procedure InitStudio;

implementation

type
  PWord = ^Word;
  PLongInt = ^LongInt;
  TBytes = array[0..65534] of Byte;
  PBytes = ^TBytes;
  TCells = array[1..2000] of TCell;
  PCells = ^TCells;

const
  { LastKey }
  KeyEnter = 2;
  KeyEscape = 1;
  { Scan codes }
  ScanControl = 29;
  ScanShift = 42;
  ScanRightShift = 54;
  ScanAlt = 56;
  ScanCapsLock = 58;
  ScanNumLock = 69;
  ScanScrollLock = 70;
  ScanInsert = 82;

  NotReady = $98;                    { DiskError }
  LineBytes = 320;                   { a row of dots in low resolution }

function CellAt(Number: Word): Pointer;
begin
  CellAt := @PCells(DisplayPage)^[Number];
end;

function FarPointer(Segment, Offset: Word): Pointer;
begin
  FarPointer := Pointer(LongInt(Segment) shl 16 + Offset);
end;

function Ticks: LongInt;
begin
  Ticks := PLongInt(BiosTicks)^;
end;

{ ---- Blocks and texts ---- }

{ 0000. Position of the first cell, rows, columns; then characters. 255 changes the colour, 0 repeats the last cell. }
procedure UnpackScreen(Page: Pointer; const Screen); assembler; [public, alias: 'UnpackScreen'];
asm
  push ds
  push bp
  cld
  lds si, Screen
  les di, Page
  lodsw
  dec ax
  shl ax, 1
  add di, ax
  xor dx, dx
  xor ax, ax
  lodsb
  mov bx, ax
  lodsb
  mov cx, ax
  shl cx, 1
@Row:
  mov bp, di
  add bp, cx
@Next:
  cmp di, bp
  je @EndOfRow
@Read:
  lodsb
  cmp al, 255
  je @Colour
  cmp al, 0
  je @Repeat
  stosw
  mov dx, ax
  jmp @Next
@EndOfRow:
  dec bx
  cmp bx, 0
  je @Done
  sub di, cx
  add di, 160
  jmp @Row
@Colour:
  lodsb
  mov ah, al
  jmp @Read
@Repeat:
  push cx
  lodsb
  xor cx, cx
  mov cl, al
  mov ax, dx
  rep stosw
  pop cx
  jmp @Next
@Done:
  pop bp
  pop ds
end;

{ 005A. Only a..z. }
procedure GetUpperText(var S: string; const Text: string); [public, alias: 'GetUpperText'];
var
  I: Word;
begin
  asm
    cld
  end;
  S[0] := Text[0];
  for I := 1 to Length(Text) do
    if (Text[I] >= 'a') and (Text[I] <= 'z') then
      S[I] := Chr(Ord(Text[I]) - 32)
    else
      S[I] := Text[I];
end;

procedure RepeatChar(var S: string80; C: Char; Count: Byte); forward;

{ 0098. Text in Width characters, filled up with blanks. }
procedure GetPaddedText(var S: string; const Text: string; Width: Byte); [public, alias: 'GetPaddedText'];
var
  I: Word;
begin
  asm
    cld
  end;
  S[0] := Chr(Width);
  for I := 1 to Width do
    if I <= Length(Text) then
      S[I] := Text[I]
    else
      S[I] := ' ';
end;

{ 00E4. In the middle; an odd blank goes to the end. }
procedure GetCentredText(var S: string; Text: string80; Width: Byte); [public, alias: 'GetCentredText'];
var
  T: string80;
begin
  if Width - Length(Text) < 2 then
    T := ''
  else
    RepeatChar(T, ' ', Byte(Word(Width - Length(Text)) shr 1));
  T := T + Text + T;
  if Length(T) < Width then
    T := T + ' ';
  S := T;
end;

{ 01C2. Blocks may overlap. Moving up it goes backwards and leaves the direction flag set. }
procedure MoveBytes(const Source; var Dest; Count: Word); assembler; [public, alias: 'MoveBytes'];
asm
  push ds
  lds si, Source
  les di, Dest
  mov ax, Count
  mov dx, 0
  mov bx, 2
  div bx
  mov cx, ax
  mov ax, Count
  cld
  cmp si, di
  ja @Forward
  std
  add si, ax
  dec si
  add di, ax
  dec di
  cmp dl, 0
  je @Even
  movsb
@Even:
  dec si
  dec di
  jmp @Move
@Forward:
  cmp dl, 0
  je @Move
  movsb
@Move:
  rep movsw
  pop ds
end;

{ 0203. A Count of 0 is 65536. }
procedure SwapBytes(var A, B; Count: Word); assembler; [public, alias: 'SwapBytes'];
asm
  push ds
  lds si, A
  les di, B
  mov cx, Count
  cld
@Next:
  mov al, es:[di]
  xchg [si], al
  inc si
  stosb
  loop @Next
  pop ds
end;

{ 0222 }
procedure FillBytes(var Dest; Count, Value: Word); assembler; [public, alias: 'FillBytes'];
asm
  mov cx, Count
  push cx
  shr cx, 1
  cld
  les di, Dest
  mov ax, Value
  mov ah, al
  rep stosw
  pop cx
  and cx, 1
  rep stosb
end;

{ 0243 }
procedure FillWords(Dest: Pointer; Count, Value: Word); assembler; [public, alias: 'FillWords'];
asm
  les di, Dest
  mov cx, Count
  mov ax, Value
  cld
  rep stosw
end;

{ 0259. Bits count from 1. }
function BitSet(Bit, Value: Word): Boolean; [public, alias: 'BitSet'];
begin
  BitSet := (Value shr (Word(Bit - 1) and 31)) and 1 <> 0;
end;

{ 0277 }
procedure PutText(const S: string; Cells: Pointer); assembler; [public, alias: 'PutText'];
asm
  push ds
  lds si, S
  les di, Cells
  cld
  xor cx, cx
  lodsb
  mov cl, al
  jcxz @Done
@Next:
  movsb
  inc di
  loop @Next
@Done:
  pop ds
end;

{ 0294 }
procedure PutTextBack(const S: string; Cells: Pointer); assembler; [public, alias: 'PutTextBack'];
asm
  push ds
  lds si, S
  les di, Cells
  xor cx, cx
  mov cl, [si]
  jcxz @Done
  add si, cx
  std
@Next:
  movsb
  dec di
  loop @Next
@Done:
  pop ds
end;

{ 034B }
procedure FillColour(Cells: Pointer; Colour: Byte; Count: Word); assembler; [public, alias: 'FillColour'];
asm
  cmp Count, 0
  jbe @Done
  les di, Cells
  mov al, Colour
  mov cx, Count
  cld
@Next:
  inc di
  stosb
  loop @Next
@Done:
end;

{ ---- Numbers ---- }

{ 03D9 }
procedure LimitInteger(var Value: Integer; Low, High: Integer); [public, alias: 'LimitInteger'];
begin
  if Value < Low then
    Value := Low;
  if Value > High then
    Value := High;
end;

{ 0402 }
procedure LimitByte(var Value: ShortInt; Low, High: ShortInt); [public, alias: 'LimitByte'];
begin
  if Value < Low then
    Value := Low;
  if Value > High then
    Value := High;
end;

{ 042B. The sums are compared with their signs. }
procedure StepWord(var Value: Word; Low, High: Word; Step: Integer); [public, alias: 'StepWord'];
var
  Sum: Integer;
begin
  Sum := Integer(Value + Step);
  if Step > 0 then
  begin
    if Sum > Integer(High) then
      Sum := Integer(Sum - High + Low - 1);
  end
  else if Sum < Integer(Low) then
    Sum := Integer(Sum + High - Low + 1);
  Value := Word(Sum);
end;

{ 048C }
procedure StepAround(var Value: Byte; Low, High: Byte; Step: Integer); [public, alias: 'StepAround'];
var
  W: Word;
begin
  W := Value;
  StepWord(W, Low, High, Step);
  Value := Byte(W);
end;

{ 04C0 }
function Max(A, B: LongInt): LongInt; [public, alias: 'Max'];
begin
  if A > B then
    Max := A
  else
    Max := B;
end;

{ 04FA }
function Min(A, B: LongInt): LongInt; [public, alias: 'Min'];
begin
  if A > B then
    Min := B
  else
    Min := A;
end;

{ ---- The display ---- }

{ 0534 }
procedure RepeatChar(var S: string80; C: Char; Count: Byte); [public, alias: 'RepeatChar'];
begin
  S[0] := Chr(Count);
  FillBytes(S[1], Count, Ord(C));
end;

{ 0D5F. Row 26 hides it. }
procedure PlaceCursor(Row, Column: Byte); [public, alias: 'PlaceCursor'];
var
  R: TRegisters;
begin
  R.AX := $200;
  R.BX := 0;
  R.DX := Row shl 8 + Column;
  Intr($10, R);
end;

{ 1B08: the set/reset register of the VGA, 1B1C: the bit mask, 1B83: the mode. }
procedure SetGraphicsRegister(Number, Value: Byte); assembler;
asm
  mov al, Number
  mov dx, $3CE
  out dx, al
  mov al, Value
  mov dx, $3CF
  out dx, al
end;

procedure SetFillColour(Colour: Byte);
begin
  SetGraphicsRegister(0, Colour);
end;

procedure SetBitMask(Mask: Byte);
begin
  SetGraphicsRegister(8, Mask);
end;

procedure SetWriteMode(Mode: Byte);
begin
  SetGraphicsRegister(5, Mode);
end;

function Dots(Offset: Word): Pointer;
begin
  Dots := @PBytes(GraphicsPage)^[Offset];
end;

{ 1B30 }
procedure ClearRows(Row, Count, Colour: Word); [public, alias: 'ClearRows'];
begin
  if IsLowResolution <> 0 then
    FillBytes(Dots(Word(Row * LineBytes))^, Word(Count * LineBytes), Colour)
  else
  begin
    SetBitMask(255);
    SetFillColour(Byte(Colour));
    FillBytes(Dots(Word(TextColumns * Row))^, Word(TextColumns * Count), 0);
  end;
end;

{ 1B97. Write mode 2 is on: a byte is a colour for the dots of the mask, reading a cell loads the others. }
procedure DrawFontText(const S: string; Font, Dest: Pointer; Columns: Word; Height, Fore, Back: Byte); assembler;
asm
  push ds
  cld
  mov dx, $3CE
  mov al, 8
  out dx, al
  inc dx
  mov bl, Height
  mov bh, Fore
  les di, Dest
  mov al, 255
  out dx, al
  mov al, Back
  mov es:[$FFFF], al                 { a cell off the screen, all dots in the back colour }
  lds si, S
  lodsb
  mov cl, al
  xor ch, ch
  jcxz @Done
@Char:
  lodsb
  mul bl
  push ds
  push si
  push cx
  push di
  lds si, Font
  add si, ax
  mov cl, bl
@Row:
  lodsb
  out dx, al
  mov al, es:[$FFFF]
  mov es:[di], bh
  add di, Columns
  loop @Row
  pop di
  pop cx
  pop si
  pop ds
  inc di
  loop @Char
@Done:
  pop ds
end;

{ 1BE8. A character is its width and eight rows of dots. The rest of Width is cleared, a ninth row with it. }
procedure DrawSmallText(Font: PBytes; const S: string; Fore, Back: Byte; Width: Word; Dest: PBytes);
var
  I, J, At, Glyph, Row, Total: Word;
  Dot, Wide, Shape: Byte;
begin
  asm
    cld
  end;
  Total := 0;
  for I := 1 to Length(S) do
  begin
    Glyph := Ord(S[I]) * 9;
    Wide := Font^[Glyph];
    for J := 1 to 8 do
    begin
      Shape := Font^[Glyph + J];
      At := Total + (J - 1) * LineBytes;
      for Dot := 1 to Wide do
      begin
        if Shape and $80 <> 0 then
          Dest^[At] := Fore
        else
          Dest^[At] := Back;
        Shape := Byte(Shape shl 1);
        Inc(At);
      end;
    end;
    Inc(Total, Wide);
  end;
  if Total >= Width then
    Exit;
  Row := 0;
  for I := 1 to 9 do
  begin
    FillBytes(Dest^[Total + Row], Width - Total, Back);
    Inc(Row, LineBytes);
  end;
end;

{ 1C96 }
procedure DrawLowResolution(S: string80; Fore, Back: Byte; Row, Column, Width: Word); [public, alias: 'DrawLowResolution'];
begin
  if SmallFont <> nil then
    DrawSmallText(PBytes(SmallFont), S, Fore, Back, Width, PBytes(Dots(Word(Row * LineBytes + Column))));
end;

{ 1CEC }
procedure DrawInGraphics(S: string80; Fore, Back: Byte; Row, Column: Word); [public, alias: 'DrawInGraphics'];
begin
  if Length(S) = 0 then
    Exit;
  if IsLowResolution <> 0 then
    DrawLowResolution(S, Fore, Back, Row, Word(Column shl 3), Length(S) shl 3)
  else if FontRows <> nil then
  begin
    SetWriteMode(2);
    DrawFontText(S, FontRows, Dots(Word(TextColumns * Row + Column)), TextColumns, FontHeight, Fore, Back);
    SetWriteMode(0);
  end;
end;

{ 02B2 }
procedure WriteAt(S: string; Colour, Cell: Word); [public, alias: 'WriteAt'];
begin
  if TextRows > 25 then
    DrawInGraphics(S, Colour and 15, Byte(Colour shr 4), Word(Cell div TextColumns * FontHeight), Cell mod TextColumns)
  else
  begin
    FillColour(CellAt(Cell), Byte(Colour), Length(S));
    PutText(S, CellAt(Cell));
  end;
end;

{ 036D }
procedure ClearDisplay; [public, alias: 'ClearDisplay'];
begin
  if TextRows > 25 then
    ClearRows(0, TextRows, 0)
  else
    FillWords(DisplayPage, 2000, $200);
  g_A33A := 1;
end;

{ ---- Messages ---- }

{ 0568 }
procedure SaveLine; [public, alias: 'SaveLine'];
begin
  if (KeepsBottomLine <> 0) and (TextRows = 25) then
    MoveBytes(CellAt(BottomLine)^, KeptLine, SizeOf(KeptLine));
end;

{ 0598 }
procedure RestoreLine; [public, alias: 'RestoreLine'];
begin
  if (KeepsBottomLine <> 0) and (TextRows = 25) then
    MoveBytes(KeptLine, CellAt(BottomLine)^, SizeOf(KeptLine));
end;

{ 05C8 }
procedure WriteBottomLine(Colour: Byte; const S: string80);
var
  T: string;
begin
  if IsLowResolution <> 0 then
    GetPaddedText(T, S, Byte(TextColumns))
  else
    GetCentredText(T, S, Byte(TextColumns));
  WriteAt(T, Colour, BottomLine);
end;

{ 0637 }
procedure Tell(const S: string80); [public, alias: 'Tell'];
begin
  WriteBottomLine(MessageColour, S);
end;

{ 066F }
procedure TellError(const S: string80); [public, alias: 'TellError'];
begin
  SaveLine;
  WriteBottomLine($4F, 'ERROR: ' + S);
  ReadAnyKey;
  RestoreLine;
end;

{ 039D }
function ReportError(Failed: Boolean; const S: string80): Boolean; [public, alias: 'ReportError'];
begin
  asm
    cld
  end;
  if Failed then
    TellError(S);
  ReportError := Failed;
end;

{ 06BE }
procedure StopProgram(const S: string80); [public, alias: 'StopProgram'];
begin
  TellError(S);
  HaltProgram(0);
end;

{ 0702 }
procedure ShowMessage(const S: string80); [public, alias: 'ShowMessage'];
var
  T: string80;
begin
  T := S;
  SaveLine;
  if Length(T) <> 0 then
    T := T + ' : ';
  Tell(T + 'hit any key');
  ReadAnyKey;
  RestoreLine;
end;

{ 0784 }
function Ask(const S: string80): Boolean; [public, alias: 'Ask'];
begin
  SaveLine;
  WriteBottomLine(QuestionColour, S + '? (Y/N)');
  repeat
    ReadAnyKey;
  until Lo(LastKey) in [KeyEscape, Ord('N'), Ord('Y'), Ord('n'), Ord('y')];
  Ask := UpperCase(Chr(Lo(LastKey))) = 'Y';
  RestoreLine;
end;

{ 0802 }
procedure GetNumberText(var S: string; Value: LongInt); [public, alias: 'GetNumberText'];
begin
  StrLong(Value, 0, S, 15);
end;

{ 082F. 0 = not there. }
function LastPlace(C: Char; S: string): Byte; [public, alias: 'LastPlace'];
var
  I: Byte;
begin
  I := Length(S);
  while I > 0 do
  begin
    if S[I] = C then
      Break;
    Dec(I);
  end;
  LastPlace := I;
end;

{ 087E }
procedure RemoveChar(C: Char; var S: string); [public, alias: 'RemoveChar'];
var
  Place: Byte;
begin
  repeat
    Place := Byte(TextPos(C, S));
    if Place > 0 then
      DeleteText(S, Place, 1);
  until Place = 0;
end;

{ ---- Mouse. It works as a key pad: every look moves it back to the middle. ---- }

{ 08C0 }
procedure PlaceMouse(Row, Column: Word; var Mouse: TMouse); [public, alias: 'PlaceMouse'];
var
  R: TRegisters;
begin
  R.AX := 4;
  R.CX := Column;
  R.DX := Row;
  Intr($33, R);
end;

{ 08E5 }
procedure LimitMouse(Top, Bottom, Left, Right: Word);
var
  R: TRegisters;
begin
  R.AX := 7;
  R.CX := Left shl 1;
  R.DX := Right shl 1;
  Intr($33, R);
  R.AX := 8;
  R.CX := Top;
  R.DX := Bottom;
  Intr($33, R);
end;

{ 092B }
procedure InitMouse(var Mouse: TMouse); [public, alias: 'InitMouse'];
var
  R: TRegisters;
begin
  R.AX := 0;
  Intr($33, R);
  Mouse.IsPresent := R.AX = $FFFF;
  Mouse.ButtonCount := Lo(R.BX);
  LimitMouse(0, 479, 0, 639);
  PlaceMouse(100, 100, Mouse);
  Mouse.Ticks := Ticks;
  Mouse.Buttons := 0;
end;

{ 098F. Buttons are Enter, Escape and the space bar, movements the arrow keys. }
procedure ReadMouse(var Mouse: TMouse); [public, alias: 'ReadMouse'];
var
  R: TRegisters;
  IsDue: Boolean;
begin
  if not Mouse.IsPresent then
    Exit;
  R.AX := 3;
  Intr($33, R);
  if Mouse.Buttons = R.BX then
  begin
    IsDue := Ticks - Mouse.Ticks > Integer(ClockRate * Mouse.Delay);
    if IsDue then
      Mouse.Delay := 1;
  end
  else
  begin
    IsDue := True;
    Mouse.Buttons := Lo(R.BX);
    Mouse.Delay := 5;
  end;
  if BitSet(1, R.BX) and IsDue then
    PendingKey := KeyEnter
  else if BitSet(2, R.BX) and IsDue then
    PendingKey := KeyEscape
  else if BitSet(3, R.BX) and IsDue then
    PendingKey := 32
  else if R.CX < 70 then
    PendingKey := 7
  else if R.CX > 130 then
    PendingKey := 8
  else if R.DX < 80 then
    PendingKey := 5
  else if R.DX > 120 then
    PendingKey := 6
  else
    Exit;
  PlaceMouse(100, 100, Mouse);
  Mouse.Ticks := Ticks;
end;

{ ---- Keyboard ---- }

function ReadScanCode: Byte; assembler;
asm
  in al, $60
end;

{ Port 61h, bit 7: the byte is taken. }
procedure AcknowledgeKey; assembler;
asm
  in al, $61
  mov bl, al
  or al, $80
  out $61, al
  mov al, bl
  out $61, al
end;

procedure TurnOver(var Lock: Byte);
begin
  Lock := Ord(Lock = 0);
end;

{ 0AD0. INT 9 instead of the BIOS's. A code is a character, plus $100 with Ctrl and $200 with Alt. }
procedure KeyboardTick; interrupt; [public, alias: 'KeyboardTick'];
var
  Code, Key: Word;
  IsShifted: Boolean;
begin
  asm
    cld
    sti
  end;
  Code := ReadScanCode;
  AcknowledgeKey;
  ScanCode := Code;
  if Code and $7F <= $56 then
    if Code < $80 then
    begin
      KeysDown[Code] := 1;
      case Code of
        ScanCapsLock: TurnOver(CapsLock);
        ScanNumLock: TurnOver(NumLock);
        ScanScrollLock: TurnOver(ScrollLock);
        ScanInsert: TurnOver(InsertLock);
      end;
      IsShifted := (KeysDown[ScanShift] <> 0) or (KeysDown[ScanRightShift] <> 0);
      if (Code >= 71) and (Code <= 83) then
        IsShifted := False
      else if CapsLock <> 0 then
        if (ScanCodeChars[0, Code] >= Ord('a')) and (ScanCodeChars[0, Code] <= Ord('z')) then
          IsShifted := not IsShifted;
      Key := ScanCodeChars[Ord(IsShifted), Code];
      if Key <> 0 then
      begin
        PendingKey := Key;
        if KeysDown[ScanAlt] <> 0 then
          Inc(PendingKey, $200);
        if KeysDown[ScanControl] <> 0 then
          Inc(PendingKey, $100);
      end;
    end
    else
      KeysDown[Code and $7F] := 0;
  asm
    mov al, $20
    out $20, al
  end;
end;

{ 0C17. Keys the program gave itself come first. }
procedure ReadAnyKey; [public, alias: 'ReadAnyKey'];
begin
  if QueuedKeys > 0 then
  begin
    LastKey := KeyQueue[1];
    MoveBytes(KeyQueue[2], KeyQueue[1], 9 * 2);
    Dec(QueuedKeys);
  end
  else
  begin
    repeat
    until KeyPressed;
    LastKey := PendingKey;
    PendingKey := 0;
  end;
  KeyCopy := LastKey;
end;

{ 0C58 }
function KeyPressed: Boolean; [public, alias: 'KeyPressed'];
begin
  ReadMouse(Mouse);
  KeyPressed := (PendingKey > 0) or (QueuedKeys > 0);
end;

{ 0C81. An eleventh is lost. }
procedure QueueKey(Code: Word); [public, alias: 'QueueKey'];
begin
  if QueuedKeys >= 10 then
    Exit;
  Inc(QueuedKeys);
  KeyQueue[QueuedKeys] := Code;
end;

{ 0CA0 }
procedure InitKeyboard;
begin
  QueuedKeys := 0;
  PendingKey := 0;
  LastKey := 0;
  FillBytes(KeysDown, SizeOf(KeysDown), 0);
  GetIntVec(9, OldKeyboardVector);
  SetIntVec(9, @KeyboardTick);
end;

{ ---- Random numbers ---- }

{ 0CDC. One step of the generator, then a draw 1..N: the high word of Seed * N, plus one (mod 65536). }
function NextRandom(var Seed: Word; N: Word): Word; [public, alias: 'Studio_NextRandom'];
begin
  Seed := Word(Seed * $7ABD + $1B0F);
  NextRandom := Word((LongWord(Seed) * N) shr 16) + 1;
end;

{ 0D01 }
function StudioRandom(N: Word): Word; [public, alias: 'Studio_Random'];
begin
  StudioRandom := NextRandom(PWord(StudioSeedPtr)^, N);
end;

{ 0D1C. This and the next define only AL; the original leaves the draw's high byte in AH. }
function OneIn(N: Word): Boolean; [public, alias: 'Studio_OneIn'];
begin
  OneIn := NextRandom(PWord(StudioSeedPtr)^, N) = 1;
end;

{ 0D3F }
function CoinFlip: Boolean; [public, alias: 'Studio_CoinFlip'];
begin
  CoinFlip := NextRandom(PWord(StudioSeedPtr)^, 2) = 1;
end;

{ ---- Files ---- }

{ 0E82 }
procedure TellDiskError(const S: string80; Code: Word); [public, alias: 'TellDiskError'];
var
  T: string;
begin
  asm
    cld
  end;
  if ReportsFiles = 0 then
    Exit;
  case Code of
    0, 1: ;
    2: TellError(S + ' not found');
    3: TellError('Path not found');
    5: TellError('File access denied');
    8: TellError('Not enough memory');
    37: TellError('Write error');
    100: TellError('Disk read error - read beyond end of file');
    101: TellError('Disk is full');
    150: TellError('Disk is write-protected');
    152: TellError('Device not ready');
    153: TellError('Unknown command');
    156: TellError('Disk seek error');
    160: TellError('Device write fault');
    161: TellError('Device read fault');
  else
    GetNumberText(T, Code);
    TellError('Dos error ' + T);
  end;
end;

{ 101C. DOS sets the carry flag for an error. }
procedure KeepResult(var R: TRegisters);
begin
  if Odd(R.Flags) then
  begin
    FileHandle := 0;
    DiskError := R.AX;
  end
  else
  begin
    DiskError := 0;
    FileHandle := R.AX;
  end;
end;

{ 1054 }
procedure CloseFile; [public, alias: 'CloseFile'];
var
  R: TRegisters;
begin
  if FileHandle = 0 then
    Exit;
  R.BX := FileHandle;
  R.AX := $3E00;
  MsDos(R);
end;

{ 10A4. Access: the DOS function and its mode. A drive that is not ready may be tried again. }
procedure AccessFile(const S: string80; Access: Word);
var
  R: TRegisters;
  Name: string;
begin
  if ReportsFiles <> 0 then
    Tell('seeking ' + S);
  Name := S + #0;                                { 0FD6: DOS wants a zero at the end }
  FileName := S;
  repeat
    R.DS := Seg(Name);
    R.DX := Ofs(Name[1]);
    R.CX := 0;
    R.AX := Access;
    MsDos(R);
    KeepResult(R);
    if ReportsFiles = 0 then
      Exit;
    if DiskError <> NotReady then
      TellDiskError(FileName, DiskError);
    if DiskError <> NotReady then
      Exit;
  until not Ask('Drive not ready : Retry disk access');
end;

{ 116A. To the printer (4) less may be written than asked. }
procedure WriteBytes(const Source; Count: Word); [public, alias: 'WriteBytes'];
var
  R: TRegisters;
begin
  if (Count = 0) or (FileHandle = 0) then
    Exit;
  R.DS := Seg(Source);
  R.DX := Ofs(Source);
  R.AX := $4000;
  R.BX := FileHandle;
  R.CX := Count;
  MsDos(R);
  if Odd(R.Flags) then
    DiskError := R.AX
  else if (R.AX <> R.CX) and (FileHandle <> 4) then
    DiskError := 37;
  AfterWrite := '\';
end;

{ 11E1. Nothing read at all counts as everything. }
procedure ReadBytes(var Dest; Count: Word); [public, alias: 'ReadBytes'];
var
  R: TRegisters;
begin
  if (Count = 0) or (FileHandle = 0) then
    Exit;
  R.DS := Seg(Dest);
  R.DX := Ofs(Dest);
  R.AX := $3F00;
  R.BX := FileHandle;
  R.CX := Count;
  MsDos(R);
  BytesRead := R.CX;
  if Odd(R.Flags) then
    DiskError := R.AX;
  if (R.AX <> 0) and (R.AX < R.CX) then
    BytesRead := R.AX;
end;

{ 126D }
function PrinterReady: Boolean; [public, alias: 'PrinterReady'];
var
  R: TRegisters;
  Status: Byte;
begin
  PrinterReady := False;
  R.AX := $200;
  R.DX := 0;
  Intr($17, R);
  Status := Hi(R.AX);
  if (Status and $80 = 0) or (Status and $40 <> 0) or (Status and $20 <> 0) then
    TellError('printer not ready')
  else if Status and 8 <> 0 then
    TellError('printer off line')
  else
    PrinterReady := True;
end;

{ 1304, 12CD. As long as the drive is not ready. }
function CreateFile(const Name: string80): Boolean; [public, alias: 'CreateFile'];
begin
  repeat
    AccessFile(Name, $3C00);
  until DiskError <> NotReady;
  CreateFile := DiskError = 0;
end;

{ 1341 }
function OpenFile(const Name: string80): Boolean; [public, alias: 'OpenFile'];
begin
  AccessFile(Name, $3D02);
  OpenFile := DiskError = 0;
end;

{ 1389 }
function ReadWholeFile(const Name: string80; var Dest; Count: Word): Boolean; [public, alias: 'ReadWholeFile'];
begin
  ReadWholeFile := False;
  if not OpenFile(Name) then
    Exit;
  if ReportsFiles <> 0 then
    Tell('loading ' + Name);
  ReadBytes(Dest, Count);
  ReadWholeFile := True;
  CloseFile;
end;

{ 13FA }
function IsOnFloppy: Boolean; [public, alias: 'IsOnFloppy'];
var
  R: TRegisters;
begin
  R.AX := $1900;
  MsDos(R);
  IsOnFloppy := Lo(R.AX) < 2;
end;

{ 141F }
procedure GetCurrentFolder(var S: string); [public, alias: 'GetCurrentFolder'];
var
  T: string[68];
begin
  GetDir(0, T, 68);
  if T[Length(T)] <> '\' then
    T := T + '\';
  S := T;
end;

{ 1485 }
procedure Reserve(var P: Pointer; Size: Word); [public, alias: 'ReserveMemory'];
begin
  if ReportError(Size > MemoryLeft, 'Out of memory') then
    HaltProgram(0);
  P := TakeMemory(Size);
  FillBytes(P^, Size, 0);
end;

{ 14EE }
procedure SplitPath(const Path: string80; var Parts: TPathRecord); [public, alias: 'SplitPath'];
var
  Name, Folder: string80;
  T, U: string;
  I, Before, Last: Byte;

  { Characters no path has become blanks, and blanks go. }
  procedure Clean;
  begin
    Last := Length(Name);
    I := 1;
    while I <= Last do
    begin
      if not (Name[I] in TKeys(FileNameChars)) then
        Name[I] := ' ';
      Inc(I);
    end;
    RemoveChar(' ', Name);
  end;

  { A drive and a backslash in front, folders before \\ taken away, no wild cards. }
  procedure CompleteFolder;
  begin
    if Folder[2] <> ':' then
    begin
      CopyText(T, CurrentPath.Folder, 1, 2);
      Folder := T + Folder;
    end;
    if Folder[3] <> '\' then
      if Folder[1] = CurrentPath.Folder[1] then
      begin
        CopyText(T, Folder, 3, Length(Folder) - 2);
        Folder := CurrentPath.Folder + T;
      end
      else
        InsertText('\', Folder, 80, 3);
    RemoveChar(':', Folder);
    InsertText(':', Folder, 80, 2);
    repeat
      I := Byte(TextPos('\\', Folder));
      if I > 3 then
      begin
        CopyText(T, Folder, 1, I - 1);
        Before := LastPlace('\', T);
        DeleteText(Folder, Before, I + 1 - Before);
      end
      else if I = 3 then
        DeleteText(Folder, 3, 1);
    until I = 0;
    RemoveChar('*', Folder);
    RemoveChar('?', Folder);
  end;

  { Eight characters, a point and three. }
  procedure CompleteName;
  begin
    if TextPos('.', Name) = 0 then
      if Length(DefaultExtension) <> 0 then
        Name := Name + '.' + DefaultExtension;
    if (Length(Name) = 1) and (Name[1] = '*') then
      Name := '*.*';
    if Name[1] = '.' then
      Name := '*' + Name;
    if Name[Length(Name)] = '.' then
      if Length(DefaultExtension) = 0 then
        Name := Name + '*';
    I := Byte(TextPos('.', Name));
    if (I = 0) and (Length(Name) > 8) then
      Name[0] := #8
    else if I > 8 then
    begin
      CopyText(T, Name, 1, 8);
      CopyText(U, Name, I, Integer(Min(4, Length(Name) - I + 1)));
      Name := T + U;
    end;
  end;

begin
  Name := Path;
  if Length(Name) = 0 then
    Name := '*';
  GetUpperText(T, Name);
  Name := T;
  Clean;
  I := LastPlace('\', Name);
  if I = 0 then
    I := Byte(TextPos(':', Name));
  if I > 0 then
  begin
    CopyText(T, Name, 1, I);
    Folder := T;
    DeleteText(Name, 1, I);
    CompleteFolder;
    Parts.Folder := Folder;
  end
  else
    Parts.Folder := CurrentPath.Folder;
  RemoveChar(':', Name);
  if Length(Name) = 0 then
    Name := CurrentPath.Name
  else
    CompleteName;
  Parts.Name := Name;
end;

{ ---- Timer. The game has its own, matchaux.pas; this one is never started. ---- }

{ 18F7. INT 1Ch }
procedure StudioTick; interrupt; [public, alias: 'StudioTick'];
begin
  if Countdown > 0 then
    Dec(Countdown);
  if StudioTicks = 64 then
    StudioTicks := 1
  else
  begin
    Inc(StudioTicks);
    if Ticks > 0 then
      Dec(PLongInt(BiosTicks)^);
  end;
end;

{ 194F }
procedure HookStudioTick(Hook: Boolean);
begin
  if Hook then
    SetIntVec($1C, @StudioTick)
  else
    SetIntVec($1C, OldTimerTick);
end;

{ 197C }
procedure SetClock(Divisor: Word); assembler; [public, alias: 'SetClock'];
asm
  mov al, $36
  out $43, al
  mov al, byte ptr Divisor
  out $40, al
  mov al, byte ptr Divisor + 1
  out $40, al
end;

{ 1991 }
procedure ResetClock; [public, alias: 'ResetClock'];
begin
  SetClock($FFFF);
  HookStudioTick(False);
  ClockRate := 1;
end;

{ 19A6. The number of ticks is a word. }
procedure WaitSeconds(Seconds: Word); [public, alias: 'WaitSeconds'];
var
  Limit: LongInt;
begin
  Limit := Ticks + Word(ClockRate * Word(Seconds * 18));
  repeat
    if KeyPressed then
      Exit;
  until Ticks > Limit;
end;

{ ---- Colours and modes ---- }

{ 19ED }
procedure SetTextMode; [public, alias: 'SetTextMode'];
var
  R: TRegisters;
begin
  R.AX := 3;
  Intr($10, R);
  TextPage := FarPointer(SegB800, 0);
  DisplayPage := TextPage;
  PlaceCursor(26, 1);
  TextRows := 25;
  BottomLine := 24 * 80 + 1;
  TextColumns := 80;
  StartRows := 25;
  StartColumns := 80;
end;

{ 1AD5 }
procedure SetPalette(const Colours); [public, alias: 'SetPalette'];
var
  R: TRegisters;
begin
  R.AX := $1012;
  R.ES := Seg(Colours);
  R.DX := Ofs(Colours);
  R.CX := 16;
  R.BX := 0;
  Intr($10, R);
end;

{ Function 12h of the display BIOS: a switch, by its number. }
procedure SetSwitch(Number, Value: Byte);
var
  R: TRegisters;
begin
  R.AX := $1200 + Value;
  R.BX := Number;
  Intr($10, R);
end;

{ 1A45. A new mode leaves the palette alone from now on; colours come in blocks of 64. }
procedure SetUpColours; [public, alias: 'SetUpColours'];
var
  R: TRegisters;
begin
  R.AX := $1002;
  R.ES := Seg(ColourMap);
  R.DX := Ofs(ColourMap);
  Intr($10, R);
  SetSwitch($31, 1);
  R.AX := $1013;
  R.BX := 1;
  Intr($10, R);
  MoveBytes(DefaultPalette, Palette, SizeOf(DefaultPalette));
  SetPalette(Palette);
end;

{ 1AB7 }
procedure AllowPalette; [public, alias: 'AllowPalette'];
begin
  SetSwitch($31, 0);
end;

{ 1D87 }
procedure ShowDisplay(IsOn: Boolean); [public, alias: 'ShowDisplay'];
begin
  SetSwitch($36, Ord(not IsOn));
end;

{ ---- Start and end of the program ---- }

{ An 8086 pushes SP after the change, a 286 cannot set the I/O level in real mode. }
function Has386: Boolean; assembler;
asm
  push sp
  pop ax
  cmp ax, sp
  jne @No
  pushf
  pop ax
  or ax, $3000
  push ax
  popf
  pushf
  pop ax
  test ax, $3000
  je @No
  mov al, 1
  jmp @Done
@No:
  mov al, 0
@Done:
end;

{ 1DDA. The page of a VGA keeps what is written to it. }
procedure CheckMachine;
var
  R: TRegisters;
begin
  if not Has386 then
    StopProgram('386 chip (or better) required');
  ShowDisplay(False);
  R.AX := $13;
  Intr($10, R);
  PBytes(GraphicsPage)^[$FF00] := $7A;
  if PBytes(GraphicsPage)^[$FF00] <> $7A then
  begin
    SetTextMode;
    StopProgram('VGA required');
  end;
  ShowDisplay(True);
  SetTextMode;
end;

{ 1E4F }
procedure LeaveScreen; [public, alias: 'LeaveScreen'];
begin
  AllowPalette;
  SetTextMode;
  ClearDisplay;
  PlaceCursor(1, 1);
  if Length(Copyright) <> 0 then
    WriteLine(OutputFile, Copyright);
end;

{ 1E8A. Called by Halt. The game started with BAMI as its parameter leaves the screen as it is. }
procedure StudioExit; [public, alias: 'StudioExit'];
var
  S: string;
begin
  if RestoresTimer <> 0 then
    ResetClock;
  SetIntVec(9, OldKeyboardVector);
  GetParameter(S, 1);
  if not ((Length(S) = 4) and (S[1] = 'B') and (S[2] = 'A') and (S[3] = 'M') and (S[4] = 'I')) then
    LeaveScreen;
  ExitProc := NextExit;
end;

{ 1EEE }
procedure InitStudio; [public, alias: 'Studio_Init'];
var
  S: string;
begin
  Reserve(SparePage, SizeOf(TScreenPage));
  GraphicsPage := FarPointer(SegA000, 0);
  BiosTicks := FarPointer(Seg0040, $6C);
  TextColumns := 80;
  StudioSeedPtr := @RandSeed;
  Randomize;
  GetCurrentFolder(S);
  CurrentPath.Folder := S;
  CurrentPath.Name := '*.*';
  StartPath := CurrentPath;
  Copyright := '(c) new era software';
  NextExit := ExitProc;
  ExitProc := @StudioExit;
  CheckMachine;
  InitMouse(Mouse);
  InitKeyboard;
  SetUpColours;
  FontRows := nil;
  SmallFont := nil;
  ClockRate := 1;
end;

end.
