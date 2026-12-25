{ The studio library, original segment 24AC, for Turbo Pascal 7.0. Compiled, it is the original byte for byte
  apart from the addresses the linker gives (tools/turbo.py).

  Text cells, small arithmetic, messages on the bottom line, mouse and keyboard, random numbers, files and paths,
  the timer, colours, text in graphics, the start and end of the program. src/pas/studio.pas is the same library for
  Free Pascal. Names are ours; addresses are the original's. Pieces of code given as numbers were so in the original:
  another assembler made them, as their encodings show. }
unit Studio;
{$G+,S-,R-,I-,B-,V-}
interface

uses
  Dos, Crt;

type
  String3 = string[3];
  String12 = string[12];
  String15 = string[15];
  String68 = string[68];
  String80 = string[80];
  TCells = array[1..2000] of Word;                      { character and colour }
  PCells = ^TCells;
  TBytes = array[0..65520] of Byte;
  PBytes = ^TBytes;
  PLongInt = ^LongInt;
  PWord = ^Word;
  TPalette = array[1..3] of Byte;
  TPathRecord = record
    Folder: String68;
    Name: String12;
  end;
  TMouse = record
    Ticks: LongInt;                                     { when it moved last }
    ButtonCount: Byte;
    Buttons: Byte;                                      { held at the last look }
    Delay: Byte;                                        { ticks before a held button counts again }
    IsPresent: Boolean;
  end;

const
  MessageColour: Byte = $1F;
  QuestionColour: Byte = $1F;
  KeepsBottomLine: Boolean = True;
  { Used by the season unit: to the other line of a pair. }
  DownUp: array[Boolean] of ShortInt = (1, -1);
  DisplayCleared: Word = 0;                             { never read }
  Unknown1: LongInt = 0;
  { Plain and shifted characters by scan code. The values of the tables are in src/gen/DATA.asm; no code depends on them. }
  ScanCodeChars: array[Boolean, 1..86] of Byte = (
    (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
     0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
     0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
    (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
     0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
     0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0));
  CapsLock: Boolean = False;
  NumLock: Boolean = False;
  InsertLock: Boolean = False;
  ScrollLock: Boolean = False;
  Unknown2: Boolean = False;
  ReportsFiles: Boolean = True;
  DefaultExtension: String3 = '';
  Unknown3: Word = 0;
  WrittenPath: TPathRecord = (Folder: ''; Name: '');    { the name is set by every write; never read }
  RestoresTimer: Boolean = False;
  UnknownPalette: array[0..15] of TPalette = (
    (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0),
    (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0));
  DefaultPalette: array[0..15] of TPalette = (
    (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0),
    (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0));
  FileNameChars: set of Char = ['0'..'9'];
  StudioTicks: Word = 1;
  ColourMap: array[0..16] of Byte = (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 0);

var
  TextPage, DisplayPage, SparePage: PCells;
  BiosTicks: PLongInt;
  Unknown5: array[1..6] of Byte;
  Copyright: String80;
  BottomLine: Word;                                     { number of its first cell }
  StudioSeedPtr: PWord;
  LastKey, KeyCopy, PendingKey, QueuedKeys: Word;
  KeyQueue: array[1..10] of Word;
  KeysDown: array[1..86] of Boolean;
  OldKeyboardVector: Pointer;
  ScanCode, BytesRead, DiskError, FileHandle: Word;
  Unknown6: Word;
  FileName: String80;
  Unknown7: array[1..130] of Byte;
  StartPath: TPathRecord;                               { never read }
  Unknown8: TPathRecord;
  CurrentPath: TPathRecord;
  Unknown9: Word;
  OldTimerTick: Pointer;                                { never set }
  Countdown: Word;
  ClockRate: Byte;                                      { BiosTicks counts so many times faster }
  TextColumns: Word;
  IsLowResolution: Boolean;                             { 320 columns of a byte for each dot; never set }
  GraphicsPage: PBytes;
  Unknown10: LongInt;
  FontHeight: Byte;                                     { never set }
  FontRows, SmallFont: PBytes;                          { never loaded }
  Unknown11: array[1..5248] of Byte;
  Palette: array[0..255] of TPalette;
  TextRows, StartRows, StartColumns: Word;
  KeptLine: array[1..80] of Word;
  Mouse: TMouse;
  NextExit: Pointer;

{ A stored screen; Page is where the text page is. }
procedure UnpackScreen(var Page, Screen);
function UpperText(S: string): string;
function PaddedText(S: String80; Width: Byte): String80;
function CentredText(S: String80; Width: Byte): String80;
procedure MoveBytes(var Source, Dest; Count: Word);
procedure SwapBytes(var A, B; Count: Word);
procedure FillBytes(var Dest; Count, Value: Word);
procedure FillWords(var Dest; Count, Value: Word);
{ Bits count from 1. }
function BitSet(Bit, Value: Word): Boolean;
{ Characters of S into every second byte from Cells on; or backwards. }
procedure PutText(var S: string; var Cells);
procedure PutTextBack(var S: string; var Cells);
procedure WriteAt(S: string; Colour, Cell: Word);
procedure FillColour(var Cells; Colour: Byte; Count: Word);
procedure ClearDisplay;
function ReportError(Failed: Boolean; S: String80): Boolean;
procedure LimitInteger(var Value: Integer; Low, High: Integer);
procedure LimitByte(var Value: ShortInt; Low, High: ShortInt);
{ Adds Step to Value and wraps inside Low..High. }
procedure StepWord(var Value: Integer; Low, High, Step: Integer);
procedure StepAround(var Value: Byte; Low, High: Byte; Step: Integer);
function Max(A, B: LongInt): LongInt;
function Min(A, B: LongInt): LongInt;
function RepeatedChar(C: Char; Count: Byte): String80;
{ The bottom line, kept while a message uses it. }
procedure SaveLine;
procedure RestoreLine;
procedure Tell(S: String80);
procedure TellError(S: String80);
procedure StopProgram(S: String80);
procedure ShowMessage(S: String80);
function Ask(S: String80): Boolean;
function LongText(Value: LongInt): String15;
function LastPlace(C: Char; S: string): Byte;
procedure RemoveChar(C: Char; var S: string);
procedure PlaceMouse(Row, Column: Word; var Mouse: TMouse);
procedure InitMouse(var Mouse: TMouse);
procedure ReadMouse(var Mouse: TMouse);
procedure ReadAnyKey;
function KeyPressed: Boolean;
procedure QueueKey(Code: Word);
{ 1..N }
function NextRandom(var Seed: Word; N: Word): Word;
function StudioRandom(N: Word): Word;
function OneIn(N: Word): Boolean;
function CoinFlip: Boolean;
{ Row 26 hides it. }
procedure PlaceCursor(Row, Column: Byte);
procedure TellDiskError(S: String80; Code: Word);
procedure CloseFile;
procedure WriteBytes(var Source; Count: Word);
procedure ReadBytes(var Dest; Count: Word);
function PrinterReady: Boolean;
procedure CreateAnyway(S: String80);
function CreateFile(S: String80): Boolean;
function OpenFile(S: String80): Boolean;
function ReadWholeFile(S: String80; var Dest; Count: Word): Boolean;
function IsOnFloppy: Boolean;
function CurrentFolder: String68;
procedure Reserve(var P: Pointer; Size: Word);
procedure SplitPath(Path: String80; var Parts: TPathRecord);
procedure SetClock(Divisor: Word);
procedure ResetClock;
procedure WaitSeconds(Seconds: Word);
procedure SetTextMode;
procedure SetUpColours;
procedure AllowPalette;
procedure SetPalette(var Colours);
procedure SetFillColour(Colour: Byte);
procedure SetBitMask(Mask: Byte);
procedure ClearRows(Row, Count, Colour: Word);
procedure SetWriteMode(Mode: Byte);
procedure DrawLowResolution(S: String80; Fore, Back: Byte; Row, Column, Width: Word);
procedure DrawInGraphics(S: String80; Fore, Back: Byte; Row, Column: Word);
procedure ShowDisplay(IsOn: Boolean);
procedure LeaveScreen;

implementation

const
  { Keys }
  Enter = 2;
  Escape = 1;
  { DiskError }
  NotReady = $98;

{ 0000. Position of the first cell, rows, columns; then characters. 255 changes the colour, 0 repeats the last cell. }
procedure UnpackScreen(var Page, Screen);
begin
  inline(
    $1E/                { push ds }
    $FC/                { cld }
    $C5/$76/<Screen/    { lds si, Screen }
    $C4/$7E/<Page/      { les di, Page }
    $AD/                { lodsw }
    $48/                { dec ax }
    $D1/$E0/            { shl ax, 1 }
    $01/$C7/            { add di, ax }
    $33/$D2/            { xor dx, dx }
    $33/$C0/            { xor ax, ax }
    $AC/                { lodsb }
    $8B/$D8/            { mov bx, ax }
    $AC/                { lodsb }
    $89/$C1/            { mov cx, ax }
    $D1/$E1/            { shl cx, 1 }
    $55/                { push bp }
    $8B/$EF/            { Row: mov bp, di }
    $03/$E9/            { add bp, cx }
    $39/$EF/            { Next: cmp di, bp }
    $74/$0E/            { je EndOfRow }
    $AC/                { Read: lodsb }
    $3C/$FF/            { cmp al, 255 }
    $74/$17/            { je Colour }
    $3C/$00/            { cmp al, 0 }
    $74/$18/            { je Repeat }
    $AB/                { stosw }
    $8B/$D0/            { mov dx, ax }
    $EB/$EE/            { jmp Next }
    $4B/                { EndOfRow: dec bx }
    $83/$FB/$00/        { cmp bx, 0 }
    $74/$1A/            { je Done }
    $29/$CF/            { sub di, cx }
    $81/$C7/$A0/$00/    { add di, 160 }
    $EB/$DC/            { jmp Row }
    $AC/                { Colour: lodsb }
    $88/$C4/            { mov ah, al }
    $EB/$DF/            { jmp Read }
    $51/                { Repeat: push cx }
    $AC/                { lodsb }
    $33/$C9/            { xor cx, cx }
    $88/$C1/            { mov cl, al }
    $8B/$C2/            { mov ax, dx }
    $F3/$AB/            { rep stosw }
    $59/                { pop cx }
    $EB/$CE/            { jmp Next }
    $5D/                { Done: pop bp }
    $1F);               { pop ds }
end;

{ 005A }
function UpperText(S: string): string;
begin
  inline(
    $1E/                { push ds }
    $C5/$76/$06/        { lds si, S; not its copy }
    $C4/$7E/$0A/         { les di, the result }
    $FC/                { cld }
    $AC/                { lodsb }
    $AA/                { stosb }
    $88/$C1/            { mov cl, al }
    $32/$ED/            { xor ch, ch }
    $E3/$0E/            { jcxz Done }
    $AC/                { Next: lodsb }
    $3C/$61/            { cmp al, 97 }
    $72/$06/            { jb Store }
    $3C/$7A/            { cmp al, 122 }
    $77/$02/            { ja Store }
    $2C/$20/            { sub al, 32 }
    $AA/                { Store: stosb }
    $E2/$F2/            { loop Next }
    $1F);               { Done: pop ds }
end;

{ 0098. Filled up with blanks, or cut. }
function PaddedText(S: String80; Width: Byte): String80;
begin
  asm
    push ds
    lds si, [bp+8]
    les di, @Result
    mov cl, Width
    cld
    xor ch, ch
    xor dl, dl
    mov al, cl
    stosb
    lodsb
    cmp cl, al
    jb @Copy
    mov dl, cl
    mov cl, al
    sub dl, al
  @Copy:
    rep movsb
    mov cl, dl
    mov al, ' '
    rep stosb
    pop ds
  end;
end;

{ 00E4. An odd blank goes to the end. }
function CentredText(S: String80; Width: Byte): String80;
var
  T: String80;
begin
  if Width - Length(S) < 2 then
    T := ''
  else
    T := RepeatedChar(' ', (Width - Length(S)) shr 1);
  T := T + S + T;
  if Length(T) < Width then
    T := T + ' ';
  CentredText := T;
end;

{ 01C2. Blocks may overlap; moving up it goes backwards and leaves the direction flag set. }
procedure MoveBytes(var Source, Dest; Count: Word);
begin
  inline(
    $1E/                { push ds }
    $C5/$B6/Source/     { lds si, Source }
    $C4/$BE/Dest/       { les di, Dest }
    $8B/$86/Count/      { mov ax, Count }
    $BA/$00/$00/        { mov dx, 0 }
    $BB/$02/$00/        { mov bx, 2 }
    $F7/$F3/            { div bx }
    $8B/$C8/            { mov cx, ax }
    $8B/$86/Count/      { mov ax, Count }
    $FC/                { cld }
    $3B/$F7/            { cmp si, di }
    $77/$11/            { ja Forward }
    $FD/                { std }
    $03/$F0/            { add si, ax }
    $4E/                { dec si }
    $03/$F8/            { add di, ax }
    $4F/                { dec di }
    $80/$FA/$00/        { cmp dl, 0 }
    $74/$01/            { je Even }
    $A4/                { movsb }
    $4E/                { Even: dec si }
    $4F/                { dec di }
    $EB/$06/            { jmp Move }
    $80/$FA/$00/        { Forward: cmp dl, 0 }
    $74/$01/            { je Move }
    $A4/                { movsb }
    $F3/$A5/            { Move: rep movsw }
    $1F);               { pop ds }
end;

{ 0203 }
procedure SwapBytes(var A, B; Count: Word);
begin
  inline(
    $1E/                { push ds }
    $C5/$B6/A/          { lds si, A }
    $C4/$BE/B/          { les di, B }
    $8B/$8E/Count/      { mov cx, Count }
    $FC/                { cld }
    $26/$8A/$05/        { Next: mov al, es:[di] }
    $86/$04/            { xchg [si], al }
    $46/                { inc si }
    $AA/                { stosb }
    $E2/$F7/            { loop Next }
    $1F);               { pop ds }
end;

{ 0222 }
procedure FillBytes(var Dest; Count, Value: Word);
begin
  inline(
    $8B/$8E/Count/      { mov cx, Count }
    $51/                { push cx }
    $D1/$E9/            { shr cx, 1 }
    $FC/                { cld }
    $C4/$BE/Dest/       { les di, Dest }
    $8B/$86/Value/      { mov ax, Value }
    $88/$C4/            { mov ah, al }
    $F3/$AB/            { rep stosw }
    $59/                { pop cx }
    $83/$E1/$01/        { and cx, 1 }
    $F3/$AA);           { rep stosb }
end;

{ 0243 }
procedure FillWords(var Dest; Count, Value: Word);
begin
  inline(
    $C4/$BE/Dest/       { les di, Dest }
    $8B/$8E/Count/      { mov cx, Count }
    $8B/$86/Value/      { mov ax, Value }
    $FC/                { cld }
    $F2/$AB);           { repne stosw }
end;

{ 0259 }
function BitSet(Bit, Value: Word): Boolean;
begin
  BitSet := Boolean((Value shr (Bit - 1)) and 1);
end;

{ 0277 }
procedure PutText(var S: string; var Cells);
begin
  inline(
    $1E/                { push ds }
    $C5/$B6/S/          { lds si, S }
    $C4/$BE/Cells/      { les di, Cells }
    $FC/                { cld }
    $33/$C9/            { xor cx, cx }
    $AC/                { lodsb }
    $88/$C1/            { mov cl, al }
    $E3/$04/            { jcxz Done }
    $A4/                { Next: movsb }
    $47/                { inc di }
    $E2/$FC/            { loop Next }
    $1F);               { Done: pop ds }
end;

{ 0294 }
procedure PutTextBack(var S: string; var Cells);
begin
  inline(
    $1E/                { push ds }
    $C5/$B6/S/          { lds si, S }
    $C4/$BE/Cells/      { les di, Cells }
    $33/$C9/            { xor cx, cx }
    $8A/$0C/            { mov cl, [si] }
    $E3/$07/            { jcxz Done }
    $01/$CE/            { add si, cx }
    $FD/                { std }
    $A4/                { Next: movsb }
    $4F/                { dec di }
    $E2/$FC/            { loop Next }
    $1F);               { Done: pop ds }
end;

{ 02B2 }
procedure WriteAt(S: string; Colour, Cell: Word);
begin
  if TextRows > 25 then
    DrawInGraphics(S, Colour and 15, Colour shr 4, Cell div TextColumns * FontHeight, Cell mod TextColumns)
  else
  begin
    FillColour(DisplayPage^[Cell], Colour, Length(S));
    PutText(S, DisplayPage^[Cell]);
  end;
end;

{ 034B }
procedure FillColour(var Cells; Colour: Byte; Count: Word);
begin
  if Count > 0 then
    inline(
      $1E/              { push ds }
      $C4/$BE/Cells/    { les di, Cells }
      $8A/$86/Colour/   { mov al, Colour }
      $8B/$8E/Count/    { mov cx, Count }
      $FC/              { cld }
      $E3/$04/          { jcxz Done }
      $47/              { Next: inc di }
      $AA/              { stosb }
      $E2/$FC/          { loop Next }
      $1F);             { Done: pop ds }
end;

{ 036D }
procedure ClearDisplay;
begin
  if TextRows > 25 then
    ClearRows(0, TextRows, 0)
  else
    FillWords(DisplayPage^, 2000, $200);
  DisplayCleared := 1;
end;

{ 039D }
function ReportError(Failed: Boolean; S: String80): Boolean;
begin
  if Failed then
    TellError(S);
  ReportError := Failed;
end;

{ 03D9 }
procedure LimitInteger(var Value: Integer; Low, High: Integer);
begin
  if Value < Low then
    Value := Low;
  if Value > High then
    Value := High;
end;

{ 0402 }
procedure LimitByte(var Value: ShortInt; Low, High: ShortInt);
begin
  if Value < Low then
    Value := Low;
  if Value > High then
    Value := High;
end;

{ 042B }
procedure StepWord(var Value: Integer; Low, High, Step: Integer);
begin
  if Step > 0 then
  begin
    if Value + Step <= High then
      Inc(Value, Step)
    else
      Value := Value + Step - High + Low - 1;
  end
  else if Value + Step >= Low then
    Inc(Value, Step)
  else
    Value := Value + Step + High - Low + 1;
end;

{ 048C }
procedure StepAround(var Value: Byte; Low, High: Byte; Step: Integer);
var
  W: Integer;
begin
  W := Value;
  StepWord(W, Low, High, Step);
  Value := W;
end;

{ 04C0 }
function Max(A, B: LongInt): LongInt;
begin
  if A > B then
    Max := A
  else
    Max := B;
end;

{ 04FA }
function Min(A, B: LongInt): LongInt;
begin
  if A > B then
    Min := B
  else
    Min := A;
end;

{ 0534 }
function RepeatedChar(C: Char; Count: Byte): String80;
var
  S: String80;
begin
  S[0] := Chr(Count);
  FillBytes(S[1], Count, Ord(C));
  RepeatedChar := S;
end;

{ 0568 }
procedure SaveLine;
begin
  if KeepsBottomLine and (TextRows = 25) then
    MoveBytes(DisplayPage^[BottomLine], KeptLine, SizeOf(KeptLine));
end;

{ 0598 }
procedure RestoreLine;
begin
  if KeepsBottomLine and (TextRows = 25) then
    MoveBytes(KeptLine, DisplayPage^[BottomLine], SizeOf(KeptLine));
end;

{ 05C8 }
procedure WriteBottomLine(Colour: Byte; S: String80);
begin
  if IsLowResolution then
    WriteAt(PaddedText(S, TextColumns), Colour, BottomLine)
  else
    WriteAt(CentredText(S, TextColumns), Colour, BottomLine);
end;

{ 0637 }
procedure Tell(S: String80);
begin
  WriteBottomLine(MessageColour, S);
end;

{ 066F }
procedure TellError(S: String80);
begin
  SaveLine;
  WriteBottomLine($4F, 'ERROR: ' + S);
  ReadAnyKey;
  RestoreLine;
end;

{ 06BE }
procedure StopProgram(S: String80);
begin
  TellError(S);
  Halt;
end;

{ 0702 }
procedure ShowMessage(S: String80);
begin
  SaveLine;
  if S <> '' then
    S := S + ' : ';
  Tell(S + 'hit any key');
  ReadAnyKey;
  RestoreLine;
end;

{ 0784 }
function Ask(S: String80): Boolean;
begin
  SaveLine;
  WriteBottomLine(QuestionColour, S + '? (Y/N)');
  repeat
    ReadAnyKey;
  until Lo(LastKey) in [Escape, Ord('N'), Ord('Y'), Ord('n'), Ord('y')];
  Ask := UpCase(Chr(LastKey)) = 'Y';
  RestoreLine;
end;

{ 0802 }
function LongText(Value: LongInt): String15;
var
  S: String15;
begin
  Str(Value, S);
  LongText := S;
end;

{ 082F. 0 = not there. }
function LastPlace(C: Char; S: string): Byte;
var
  I: Byte;
begin
  I := Length(S);
  while (I > 0) and (S[I] <> C) do
    Dec(I);
  LastPlace := I;
end;

{ 087E }
procedure RemoveChar(C: Char; var S: string);
var
  Place: Byte;
begin
  repeat
    Place := Pos(C, S);
    if Place > 0 then
      Delete(S, Place, 1);
  until Place = 0;
end;

{ 08C0 }
procedure PlaceMouse(Row, Column: Word; var Mouse: TMouse);
var
  R: Registers;
begin
  R.AX := 4;
  R.CX := Column;
  R.DX := Row;
  Intr($33, R);
end;

{ 08E5 }
procedure LimitMouse(Top, Bottom, Left, Right: Word);
var
  R: Registers;
begin
  R.AX := 7;
  R.CX := Left * 2;
  R.DX := Right * 2;
  Intr($33, R);
  R.AX := 8;
  R.CX := Top;
  R.DX := Bottom;
  Intr($33, R);
end;

{ 092B }
procedure InitMouse(var Mouse: TMouse);
var
  R: Registers;
begin
  R.AX := 0;
  Intr($33, R);
  Mouse.IsPresent := R.AX = $FFFF;
  Mouse.ButtonCount := R.BL;
  LimitMouse(0, 479, 0, 639);
  PlaceMouse(100, 100, Mouse);
  Mouse.Ticks := BiosTicks^;
  Mouse.Buttons := 0;
end;

{ 098F. The mouse as a key pad: buttons are Enter, Escape and the space bar, movements the arrow keys, and
  every look moves it back to the middle. }
procedure ReadMouse(var Mouse: TMouse);
var
  R: Registers;
  Unused: Word;
  IsDue: Boolean;
begin
  if not Mouse.IsPresent then
    Exit;
  R.AX := 3;
  Intr($33, R);
  if Mouse.Buttons = R.BX then
  begin
    IsDue := BiosTicks^ - Mouse.Ticks > Mouse.Delay * ClockRate;
    if IsDue then
      Mouse.Delay := 1;
  end
  else
  begin
    IsDue := True;
    Mouse.Buttons := R.BL;
    Mouse.Delay := 5;
  end;
  if BitSet(1, R.BX) and IsDue then
    PendingKey := Enter
  else if BitSet(2, R.BX) and IsDue then
    PendingKey := Escape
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
  Mouse.Ticks := BiosTicks^;
end;

{ 0AD0. INT 9 instead of the BIOS's. A code is a character, plus $100 with Ctrl and $200 with Alt. }
procedure KeyboardTick; interrupt;
var
  Code, Control: Word;
  IsShifted: Boolean;
begin
  asm
    sti
  end;
  Code := Port[$60];
  Control := Port[$61];
  Port[$61] := Control or $80;
  Port[$61] := Control;
  ScanCode := Code;
  if Code and $7F <= 86 then
    if Code < $80 then
    begin
      KeysDown[Code] := True;
      case Code of
        58: CapsLock := not CapsLock;
        69: NumLock := not NumLock;
        70: ScrollLock := not ScrollLock;
        82: InsertLock := not InsertLock;
      end;
      IsShifted := KeysDown[42] or KeysDown[54];
      if (Code >= 71) and (Code <= 83) then
        IsShifted := False
      else if CapsLock and (ScanCodeChars[False, Code] in [Ord('a')..Ord('z')]) then
        IsShifted := not IsShifted;
      Code := ScanCodeChars[IsShifted, Code];
      if Code <> 0 then
      begin
        PendingKey := Code;
        if KeysDown[56] then
          Inc(PendingKey, $200);
        if KeysDown[29] then
          Inc(PendingKey, $100);
      end;
    end
    else
      KeysDown[Code and $7F] := False;
  Port[$20] := $20;
end;

{ 0C17. Keys the program gave itself come first. }
procedure ReadAnyKey;
begin
  if QueuedKeys > 0 then
  begin
    LastKey := KeyQueue[1];
    MoveBytes(KeyQueue[2], KeyQueue[1], 18);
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
function KeyPressed: Boolean;
begin
  ReadMouse(Mouse);
  KeyPressed := (PendingKey > 0) or (QueuedKeys > 0);
end;

{ 0C81. An eleventh is lost. }
procedure QueueKey(Code: Word);
begin
  if QueuedKeys < 10 then
  begin
    Inc(QueuedKeys);
    KeyQueue[QueuedKeys] := Code;
  end;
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

{ 0CDC. Seed := Seed * 7ABDh + 1B0Fh; the high word of Seed * N, plus one. }
function NextRandom(var Seed: Word; N: Word): Word;
begin
  asm
    push ds
    lds si, Seed
    push ds
    push si
    lodsw
    mov bx, 7ABDh
    mul bx
    add ax, 1B0Fh
    pop di
    pop es
    stosw
    mul N
    pop ds
    inc dx
    mov @Result, dx
  end;
end;

{ 0D01 }
function StudioRandom(N: Word): Word;
begin
  StudioRandom := NextRandom(StudioSeedPtr^, N);
end;

{ 0D1C }
function OneIn(N: Word): Boolean;
begin
  OneIn := NextRandom(StudioSeedPtr^, N) = 1;
end;

{ 0D3F }
function CoinFlip: Boolean;
begin
  CoinFlip := NextRandom(StudioSeedPtr^, 2) = 1;
end;

{ 0D5F }
procedure PlaceCursor(Row, Column: Byte);
var
  R: Registers;
begin
  R.AH := 2;
  R.BH := 0;
  R.DH := Row;
  R.DL := Column;
  Intr($10, R);
end;

{ 0E82 }
procedure TellDiskError(S: String80; Code: Word);
begin
  if ReportsFiles then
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
      TellError('Dos error ' + LongText(Code));
    end;
end;

{ 0FD6. DOS wants a zero at the end. }
procedure CopyWithZero(S: String80; var Dest);
begin
  MoveBytes(S[1], Dest, Length(S));
  TBytes(Dest)[Length(S)] := 0;
end;

{ 101C. DOS sets the carry flag for an error. }
procedure KeepResult(var R: Registers);
begin
  with R do
    if Flags and 1 = 1 then
    begin
      FileHandle := 0;
      DiskError := AX;
    end
    else
    begin
      DiskError := 0;
      FileHandle := AX;
    end;
end;

{ 1054 }
procedure CloseFile;
var
  R: Registers;
begin
  if FileHandle = 0 then
    Exit;
  R.BX := FileHandle;
  R.AH := $3E;
  MsDos(R);
end;

{ 10A4. Access: the DOS function and its mode. A drive that is not ready may be tried again. }
procedure AccessFile(S: String80; Access: Word);
var
  R: Registers;
  Name: array[0..255] of Char;
begin
  if ReportsFiles then
    Tell('seeking ' + S);
  CopyWithZero(S, Name);
  FileName := S;
  repeat
    R.DS := Seg(Name);
    R.DX := Ofs(Name);
    R.CX := 0;
    R.AX := Access;
    MsDos(R);
    KeepResult(R);
    if not ReportsFiles then
      Exit;
    if DiskError <> NotReady then
      TellDiskError(FileName, DiskError);
  until (DiskError <> NotReady) or not Ask('Drive not ready : Retry disk access');
end;

{ 116A. To the printer (4) less may be written than asked. }
procedure WriteBytes(var Source; Count: Word);
var
  R: Registers;
begin
  if (Count = 0) or (FileHandle = 0) then
    Exit;
  R.DS := Seg(Source);
  R.DX := Ofs(Source);
  R.AH := $40;
  R.BX := FileHandle;
  R.CX := Count;
  MsDos(R);
  if R.Flags and 1 = 1 then
    DiskError := R.AX
  else if (R.AX <> R.CX) and (FileHandle <> 4) then
    DiskError := 37;
  WrittenPath.Name := '\';
end;

{ 11E1. Nothing read at all counts as everything. }
procedure ReadBytes(var Dest; Count: Word);
var
  R: Registers;
begin
  if (Count = 0) or (FileHandle = 0) then
    Exit;
  R.DS := Seg(Dest);
  R.DX := Ofs(Dest);
  R.AH := $3F;
  R.BX := FileHandle;
  R.CX := Count;
  MsDos(R);
  BytesRead := R.CX;
  if R.Flags and 1 = 1 then
    DiskError := R.AX;
  if (R.AX <> 0) and (R.AX < R.CX) then
    BytesRead := R.AX;
end;

{ 126D }
function PrinterReady: Boolean;
var
  R: Registers;
begin
  PrinterReady := False;
  R.AH := 2;
  R.DX := 0;
  Intr($17, R);
  if (R.AH and $80 = 0) or (R.AH and $40 = $40) or (R.AH and $20 = $20) then
    TellError('printer not ready')
  else if R.AH and 8 = 8 then
    TellError('printer off line')
  else
    PrinterReady := True;
end;

{ 12CD. As long as the drive is not ready. }
procedure CreateAnyway(S: String80);
begin
  repeat
    AccessFile(S, $3C00);
  until DiskError <> NotReady;
end;

{ 1304 }
function CreateFile(S: String80): Boolean;
begin
  CreateAnyway(S);
  CreateFile := DiskError = 0;
end;

{ 1341 }
function OpenFile(S: String80): Boolean;
begin
  AccessFile(S, $3D02);
  OpenFile := DiskError = 0;
end;

{ 1389 }
function ReadWholeFile(S: String80; var Dest; Count: Word): Boolean;
begin
  ReadWholeFile := False;
  if OpenFile(S) then
  begin
    if ReportsFiles then
      Tell('loading ' + S);
    ReadBytes(Dest, Count);
    ReadWholeFile := True;
    CloseFile;
  end;
end;

{ 13FA }
function IsOnFloppy: Boolean;
var
  R: Registers;
begin
  R.AH := $19;
  MsDos(R);
  IsOnFloppy := R.AL < 2;
end;

{ 141F }
function CurrentFolder: String68;
var
  S: String68;
begin
  GetDir(0, S);
  if S[Length(S)] <> '\' then
    S := S + '\';
  CurrentFolder := S;
end;

{ 1485 }
procedure Reserve(var P: Pointer; Size: Word);
begin
  if ReportError(Size > MaxAvail, 'Out of memory') then
    Halt;
  GetMem(P, Size);
  FillBytes(P^, Size, 0);
end;

{ 14EE. Folder with drive and final backslash, and a name of eight and three; what is missing is filled in. }
procedure SplitPath(Path: String80; var Parts: TPathRecord);
var
  I, J: Byte;
  Folder: String80;
begin
  if Path = '' then
    Path := '*';
  Path := UpperText(Path);
  for I := 1 to Length(Path) do
    if not (Path[I] in FileNameChars) then
      Path[I] := ' ';
  RemoveChar(' ', Path);
  I := LastPlace('\', Path);
  if I = 0 then
    I := Pos(':', Path);
  if I > 0 then
  begin
    Folder := Copy(Path, 1, I);
    Delete(Path, 1, I);
    if Folder[2] <> ':' then
      Folder := Copy(CurrentPath.Folder, 1, 2) + Folder;
    if Folder[3] <> '\' then
      if Folder[1] = CurrentPath.Folder[1] then
        Folder := CurrentPath.Folder + Copy(Folder, 3, Length(Folder) - 2)
      else
        Insert('\', Folder, 3);
    RemoveChar(':', Folder);
    Insert(':', Folder, 2);
    repeat
      I := Pos('\\', Folder);
      if I > 3 then
      begin
        J := LastPlace('\', Copy(Folder, 1, I - 1));
        Delete(Folder, J, I + 1 - J);
      end
      else if I = 3 then
        Delete(Folder, 3, 1);
    until I = 0;
    RemoveChar('*', Folder);
    RemoveChar('?', Folder);
    Parts.Folder := Folder;
  end
  else
    Parts.Folder := CurrentPath.Folder;
  RemoveChar(':', Path);
  if Path = '' then
    Path := CurrentPath.Name
  else
  begin
    if (Pos('.', Path) = 0) and (DefaultExtension <> '') then
      Path := Path + '.' + DefaultExtension;
    if Path = '*' then
      Path := '*.*';
    if Path[1] = '.' then
      Path := '*' + Path;
    if (Path[Length(Path)] = '.') and (DefaultExtension = '') then
      Path := Path + '*';
    I := Pos('.', Path);
    if (I = 0) and (Length(Path) > 8) then
      Path[0] := #8
    else if I > 8 then
      Path := Copy(Path, 1, 8) + Copy(Path, I, Min(4, Length(Path) - I + 1));
  end;
  Parts.Name := Path;
end;

{ 18F7. INT 1Ch; never started, the game has its own. }
procedure StudioTick; interrupt;
begin
  if Countdown > 0 then
    Dec(Countdown);
  if StudioTicks = 64 then
    StudioTicks := 1
  else
  begin
    Inc(StudioTicks);
    if BiosTicks^ > 0 then
      Dec(BiosTicks^);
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
procedure SetClock(Divisor: Word);
begin
  Port[$43] := $36;
  Port[$40] := Lo(Divisor);
  Port[$40] := Hi(Divisor);
end;

{ 1991 }
procedure ResetClock;
begin
  SetClock($FFFF);
  HookStudioTick(False);
  ClockRate := 1;
end;

{ 19A6 }
procedure WaitSeconds(Seconds: Word);
var
  Limit: LongInt;
begin
  Limit := BiosTicks^ + Seconds * 18 * ClockRate;
  repeat
  until KeyPressed or (BiosTicks^ > Limit);
end;

{ 19ED }
procedure SetTextMode;
var
  R: Registers;
begin
  R.AX := 3;
  Intr($10, R);
  TextPage := Ptr(SegB800, 0);
  DisplayPage := TextPage;
  PlaceCursor(26, 1);
  TextRows := 25;
  BottomLine := 24 * 80 + 1;
  TextColumns := 80;
  StartRows := 25;
  StartColumns := 80;
end;

{ 1A45. A new mode leaves the palette alone from now on; colours come in blocks of 64. }
procedure SetUpColours;
var
  R: Registers;
begin
  R.AH := $10;
  R.AL := 2;
  R.ES := Seg(ColourMap);
  R.DX := Ofs(ColourMap);
  Intr($10, R);
  R.AH := $12;
  R.BL := $31;
  R.AL := 1;
  Intr($10, R);
  R.AH := $10;
  R.AL := $13;
  R.BL := 1;
  R.BH := 0;
  Intr($10, R);
  MoveBytes(DefaultPalette, Palette[1], SizeOf(DefaultPalette));
  SetPalette(Palette[1]);
end;

{ 1AB7 }
procedure AllowPalette;
var
  R: Registers;
begin
  R.AH := $12;
  R.BL := $31;
  R.AL := 0;
  Intr($10, R);
end;

{ 1AD5. 16 colours of 3 bytes. }
procedure SetPalette(var Colours);
var
  R: Registers;
begin
  R.AH := $10;
  R.AL := $12;
  R.ES := Seg(Colours);
  R.DX := Ofs(Colours);
  R.CX := 16;
  R.BX := 0;
  Intr($10, R);
end;

{ 1B08. Registers of the VGA. }
procedure SetFillColour(Colour: Byte);
begin
  Port[$3CE] := 0;
  Port[$3CF] := Colour;
end;

{ 1B1C }
procedure SetBitMask(Mask: Byte);
begin
  Port[$3CE] := 8;
  Port[$3CF] := Mask;
end;

{ 1B30 }
procedure ClearRows(Row, Count, Colour: Word);
begin
  if IsLowResolution then
    FillBytes(GraphicsPage^[Row * 320], Count * 320, Colour)
  else
  begin
    SetBitMask(255);
    SetFillColour(Colour);
    FillBytes(GraphicsPage^[TextColumns * Row], TextColumns * Count, 0);
  end;
end;

{ 1B83 }
procedure SetWriteMode(Mode: Byte);
begin
  Port[$3CE] := 5;
  Port[$3CF] := Mode;
end;

{ 1B97. Write mode 2 is on: a byte is a colour for the dots of the mask, reading a cell loads the others. }
procedure DrawFontText(var S: string; var Font, Dest; Columns: Word; Height, Fore, Back: Byte); assembler;
asm
  push ds
  cld
  mov dx, 3CEh
  mov al, 8
  out dx, al
  inc dx
  mov bl, Height
  mov bh, Fore
  les di, Dest
  mov al, 0FFh
  out dx, al
  mov al, Back
  mov es:[0FFFFh], al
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
  mov al, es:[0FFFFh]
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
procedure DrawSmallText(var Font; var S: string; Fore, Back: Byte; Width: Word; var Dest);
var
  Total, Row, I: Word;
begin
  Total := 0;
  asm
    push ds
    les di, Dest
    lds si, S
    mov dl, Fore
    mov dh, Back
    cld
    lodsb
    xor ah, ah
    mov cx, ax
    jcxz @Done
  @Char:
    lodsb
    push di
    push ds
    push si
    push cx
    xor bx, bx
    mov ds, bx
    lds si, Font
    xor ch, ch
    mov cl, 9
    mul cl
    add si, ax
    lodsb
    xor ah, ah
    add Total, ax
    mov ah, al
    dec cx
  @Row:
    lodsb
    mov bl, al
    push cx
    xor ch, ch
    mov cl, ah
    push di
  @Dot:
    test bl, 80h
    je @Back
    mov al, dl
    stosb
    jmp @Shift
  @Back:
    mov al, dh
    stosb
  @Shift:
    shl bl, 1
    loop @Dot
    pop di
    add di, 320
    pop cx
    loop @Row
    pop cx
    pop si
    pop ds
    pop di
    mov al, ah
    xor ah, ah
    add di, ax
    loop @Char
  @Done:
    pop ds
  end;
  Row := 0;
  if Total < Width then
    for I := 1 to 9 do
    begin
      FillBytes(TBytes(Dest)[Total + Row], Width - Total, Back);
      Inc(Row, 320);
    end;
end;

{ 1C96 }
procedure DrawLowResolution(S: String80; Fore, Back: Byte; Row, Column, Width: Word);
begin
  if SmallFont <> nil then
    DrawSmallText(SmallFont^, S, Fore, Back, Width, GraphicsPage^[Row * 320 + Column]);
end;

{ 1CEC }
procedure DrawInGraphics(S: String80; Fore, Back: Byte; Row, Column: Word);
begin
  if Length(S) > 0 then
    if IsLowResolution then
      DrawLowResolution(S, Fore, Back, Row, Column * 8, Length(S) * 8)
    else if FontRows <> nil then
    begin
      SetWriteMode(2);
      DrawFontText(S, FontRows^, GraphicsPage^[TextColumns * Row + Column], TextColumns, FontHeight, Fore, Back);
      SetWriteMode(0);
    end;
end;

{ 1D87 }
procedure ShowDisplay(IsOn: Boolean);
var
  R: Registers;
begin
  R.AH := $12;
  R.AL := Byte(not IsOn);
  R.BL := $36;
  Intr($10, R);
end;

{ 1DDA. An 8086 pushes SP after the change, a 286 cannot set the I/O level in real mode; the page of a VGA keeps what
  is written to it. }
procedure CheckMachine;
var
  R: Registers;
  Has386: Boolean;
begin
  Has386 := False;
  asm
    push sp
    pop ax
    cmp ax, sp
    jne @Done
    pushf
    pop ax
    or ax, 3000h
    push ax
    popf
    pushf
    pop ax
    test ax, 3000h
    je @Done
    mov Has386, 1
  @Done:
  end;
  if not Has386 then
    StopProgram('386 chip (or better) required');
  ShowDisplay(False);
  R.AX := $13;
  Intr($10, R);
  GraphicsPage^[$FF00] := $7A;
  if GraphicsPage^[$FF00] <> $7A then
  begin
    SetTextMode;
    StopProgram('VGA required');
  end;
  ShowDisplay(True);
  SetTextMode;
end;

{ 1E4F }
procedure LeaveScreen;
begin
  AllowPalette;
  SetTextMode;
  ClearDisplay;
  PlaceCursor(1, 1);
  if Copyright <> '' then
    Writeln(Copyright);
end;

{ 1E8A. Called by Halt. The game started with BAMI as its parameter leaves the screen as it is. }
procedure StudioExit; far;
begin
  if RestoresTimer then
    ResetClock;
  SetIntVec(9, OldKeyboardVector);
  if ParamStr(1) <> 'BAMI' then
    LeaveScreen;
  ExitProc := NextExit;
end;

{ 1EEE }
begin
  Reserve(Pointer(SparePage), 4000);
  GraphicsPage := Ptr(SegA000, 0);
  BiosTicks := Ptr(Seg0040, $6C);
  TextColumns := 80;
  StudioSeedPtr := @RandSeed;
  Randomize;
  CurrentPath.Folder := CurrentFolder;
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
end.
