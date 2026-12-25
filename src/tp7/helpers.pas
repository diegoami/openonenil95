{ The game's helpers, original segment 231A, for Turbo Pascal 7.0: text and boxes on a page, prompts, the keyboard,
  lists, files, the printer, the speaker. Every other unit of the game uses this one. Names are ours; addresses are the
  original's. }
unit Helpers;
{$G+,S-,R-,I-,B-,V-}
interface

uses
  Dos, GameData, Studio;

type
  String20 = string[20];
  TScreenPage = GameData.TScreenPage;
  PScreenPage = ^TScreenPage;
  TKeys = set of Char;
  TNibbles = array[0..1] of Byte;

const
  { Keys }
  KeyEscape = 1;
  KeyEnter = 2;
  KeyUp = 5;
  KeyDown = 6;
  KeyLeft = 7;
  KeyRight = 8;
  KeyHome = 9;
  KeyEnd = 10;
  KeyPageUp = 11;
  KeyPageDown = 12;
  KeyInsert = 13;
  KeyDelete = 14;
  KeyBackspace = 15;
  KeyPrint = $CD;

  PromptColour: Byte = 3;
  AnswerColour: Byte = 135;
  Unknown1: array[1..34] of Byte =
    (2, 0, 224, 31, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
  YesNoKeys: TKeys = [#1, 'N', 'Y', 'n', 'y'];
  SwitchMarks: array[Boolean] of Char = ('x', '√');
  SoundOff: Boolean = True;
  HangOnScreen: record           { 5 rows 11, columns 30..50 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..59] of Char;
  end = (Cell: 830; Rows: 5; Columns: 21;
    A:
      #255#4'┌─'#0#18'┐' +
      '│'#255#142' '#0#18#255#4'│' +
      '│'#255#142' '#255#14' '#255#142'HANG ON A TICK '#0#2#255#4'│' +
      '│'#255#142' '#0#18#255#4'│' +
      '└─'#0#18'┘');
  PrinterLineEnd: array[1..2] of Char = (#13, #10);
  PrinterFormFeed: array[1..2] of Char = (#12, #0);
  InsertMode: Boolean = True;

var
  VisiblePage, WorkPage, KeptScreen: PScreenPage;
  TextColour: Word;
  UnusedLine: array[1..80] of Word;  { nothing refers to it }
  KeyCode: Byte absolute LastKey;

procedure ShowHangOn;
function ReportIf(Report: Boolean; S: String80): Boolean;
{ Bits are numbered from 1. }
procedure SetBit(Bit: Word; var Value: Byte);
procedure ClearBit(Bit: Word; var Value: Byte);
procedure AssignBit(Bit: Word; var Value: Byte; State: Boolean);
procedure ToggleBit(Bit: Word; var Value: Byte);
procedure ShowMoreMarks(Place, First, Last, Row, Column: Word);
procedure PackNibbles(Pair: Word; var Value: Byte);
procedure UnpackNibbles(Value: Byte; var Pair: TNibbles);
procedure Highlight(Row, Column, Count: Word);
procedure SpeakerOff;
procedure SpeakerOn;
procedure ToggleSound;
procedure FillCells(var Cells; Count, Cell: Word);
{ Text ending in Column, in TextColour; the others start there. }
procedure DrawRight(S: string; Row, Column: Byte; var Page: PScreenPage);
procedure DrawRightIn(Colour: Byte; S: string; Row, Column: Byte; var Page: PScreenPage);
procedure DrawText(S: string; Row, Column: Byte; var Page: PScreenPage);
procedure DrawTextIn(Colour: Byte; S: string; Row, Column: Byte; var Page: PScreenPage);
procedure ClearBox(Left, Right, Top, Bottom: Byte; var Page: PScreenPage);
procedure ClearBoxIn(Colour, Left, Right, Top, Bottom: Byte; var Page: PScreenPage);
procedure DrawScreen(var Screen; var Page: PScreenPage);
procedure DrawPrompt(Row: Byte; S: String80; var Page: PScreenPage);
function Confirm(S: String80): Boolean;
function RandomNumber(N: Word): Word;
procedure PutKey(Code: Byte);
procedure WaitForKey(Keys: TKeys);
function NumberString(Value: LongInt): String20;
procedure StopWithMessage(S: String80);
procedure ReadKey;
procedure EditLine(var S: string; High, Left, Right, Row: Byte);
procedure StepByte(var Value: Byte; Last: Integer);
procedure StepByteRound(var Value: Byte; Last: Integer);
procedure StepInteger(var Value: Integer; Last: Word);
procedure ShowAndStep(var Value: Byte; Last: Integer);
procedure ScrollList(var Line: Byte; var Top: Word; Lines, Count: Word);
function RetryAfterError(Stop: Boolean): Boolean;
function WriteBlock(var Source; Count: Word): Boolean;
procedure ReadBlock(var Dest; Count: Word);
function CreateNamedFile(Name: String80): Boolean;
function OpenNamedFile(Name: String80): Boolean;
function LoadFile(Name: String80; var Dest; Count: Word): Boolean;

implementation

{ 0008. The 8x16 font of the text mode. }
procedure LoadFont;
var
  R: Registers;
  Font: array[0..$FFF] of Byte;
begin
  if LoadFile('1-0.tfn', Font, SizeOf(Font)) then
  begin
    R.AH := $11;
    R.AL := 0;
    R.ES := Seg(Font);
    R.BP := Ofs(Font);
    R.CX := 256;
    R.DX := 0;
    R.BL := 0;
    R.BH := 16;
    Intr($10, R);
  end;
end;

{ 005E. The file's first colour is skipped, the next 16 are used. }
procedure LoadPalette;
var
  Colours: array[0..255] of TPalette;
begin
  if LoadFile('1-0.pal', Colours, SizeOf(Colours)) then
    SetPalette(Colours[1]);
end;

{ 0085 }
procedure ShowHangOn;
begin
  DrawScreen(HangOnScreen, VisiblePage);
end;

{ 0098 }
function ReportIf(Report: Boolean; S: String80): Boolean;
begin
  ReportIf := Report;
  if Report then
    ShowMessage(S);
end;

{ 00D5 }
procedure SetBit(Bit: Word; var Value: Byte);
begin
  Value := Value or 1 shl (Bit - 1);
end;

{ 00F8 }
procedure ClearBit(Bit: Word; var Value: Byte);
begin
  Value := Value and not (1 shl (Bit - 1));
end;

{ 011D }
procedure AssignBit(Bit: Word; var Value: Byte; State: Boolean);
begin
  if State then
    SetBit(Bit, Value)
  else
    ClearBit(Bit, Value);
end;

{ 0144 }
procedure ToggleBit(Bit: Word; var Value: Byte);
begin
  Value := Value xor 1 shl (Bit - 1);
end;

{ 0167. An arrow for each end of a list that goes on: before First, and beyond Last. }
procedure ShowMoreMarks(Place, First, Last, Row, Column: Word);
begin
  if Place > First then
    FillColour(WorkPage^[Row, Column], $E, 1);
  if Place < Last then
    FillColour(WorkPage^[Row, Column + 1], $E, 1);
end;

{ 01C5 }
procedure PackNibbles(Pair: Word; var Value: Byte);
begin
  Value := Lo(Pair) + Hi(Pair) shl 4;
end;

{ 01E3 }
procedure UnpackNibbles(Value: Byte; var Pair: TNibbles);
begin
  Pair[0] := Value and $F;
  Pair[1] := (Value and $F0) shr 4;
end;

{ 0203 }
procedure Highlight(Row, Column, Count: Word);
begin
  FillColour(WorkPage^[Row, Column], $70, Count);
end;

{ 022E }
procedure SpeakerOff;
begin
  if not SoundOff then
    asm
      in al, 61h
      and al, 0FCh
      out 61h, al
    end;
end;

{ 0240 }
procedure SpeakerOn;
begin
  if not SoundOff then
    asm
      mov al, 0B6h
      out 43h, al
      in al, 61h
      or al, 3
      out 61h, al
    end;
end;

{ 0256 }
procedure ToggleSound;
begin
  SpeakerOff;
  SoundOff := not SoundOff;
end;

{ 026C }
procedure FillCells(var Cells; Count, Cell: Word);
begin
  FillWords(Cells, Count, Cell);
end;

{ 0283 }
procedure DrawRight(S: string; Row, Column: Byte; var Page: PScreenPage);
begin
  FillColour(Page^[Row, Column - Length(S) + 1], TextColour, Length(S));
  PutTextBack(S, Page^[Row, Column]);
end;

{ 030C }
procedure DrawRightIn(Colour: Byte; S: string; Row, Column: Byte; var Page: PScreenPage);
begin
  TextColour := Colour;
  FillColour(Page^[Row, Column - Length(S) + 1], TextColour, Length(S));
  PutTextBack(S, Page^[Row, Column]);
end;

{ 039D }
procedure DrawText(S: string; Row, Column: Byte; var Page: PScreenPage);
begin
  FillColour(Page^[Row, Column], TextColour, Length(S));
  PutText(S, Page^[Row, Column]);
end;

{ 041B }
procedure DrawTextIn(Colour: Byte; S: string; Row, Column: Byte; var Page: PScreenPage);
begin
  TextColour := Colour;
  FillColour(Page^[Row, Column], TextColour, Length(S));
  PutText(S, Page^[Row, Column]);
end;

{ 04A1 }
procedure ClearBox(Left, Right, Top, Bottom: Byte; var Page: PScreenPage);
var
  Row: Byte;
begin
  for Row := Top to Bottom do
    FillCells(Page^[Row, Left], Right - Left + 1, TextColour shl 8 + $20);
end;

{ 0507 }
procedure ClearBoxIn(Colour, Left, Right, Top, Bottom: Byte; var Page: PScreenPage);
begin
  TextColour := Colour;
  ClearBox(Left, Right, Top, Bottom, Page);
end;

{ 052F }
procedure DrawScreen(var Screen; var Page: PScreenPage);
begin
  UnpackScreen(Page^, Screen);
end;

{ 0555. A line of 80: the text in the middle, a blank on each side, blocks around it. Blinking when it holds
  '..'; the Y and the N of '? (Y/N)' in another colour. }
procedure DrawPrompt(Row: Byte; S: String80; var Page: PScreenPage);
var
  Size, Start, Question, Unused: Word;
begin
  if S[1] <> ' ' then
    S := ' ' + S;
  S := S + ' ';
  Size := Length(S);
  FillBytes(S[Size + 1], 80 - Size, $FE);
  Start := (80 - Size) shr 1 + 1;
  MoveBytes(S[1], S[Start], Size);
  FillBytes(S[1], Start - 1, $FE);
  S[0] := #80;
  if Pos('..', S) = 0 then
    DrawTextIn(PromptColour, S, Row, 1, Page)
  else
    DrawTextIn($82, S, Row, 1, Page);
  Question := Pos('? (Y/N)', S);
  if Question = 0 then
    Exit;
  FillColour(Page^[Row, Question + 3], AnswerColour, 1);
  FillColour(Page^[Row, Question + 5], AnswerColour, 1);
end;

{ 06E5. Escape is no. }
function Confirm(S: String80): Boolean;
begin
  SaveLine;
  S := S + '? (Y/N)';
  DrawPrompt(25, S, VisiblePage);
  WaitForKey(YesNoKeys);
  Confirm := UpCase(Chr(KeyCode)) = 'Y';
  RestoreLine;
  KeyCode := 0;
end;

{ 076D }
function RandomNumber(N: Word): Word;
begin
  RandomNumber := StudioRandom(N);
end;

{ 0783 }
procedure PutKey(Code: Byte);
begin
  QueueKey(Code);
end;

{ 0795 }
procedure WaitForKey(Keys: TKeys);
begin
  repeat
    ReadKey;
  until Chr(KeyCode) in Keys;
end;

{ 07C9 }
function NumberString(Value: LongInt): String20;
var
  S: String20;
begin
  Str(Value, S);
  NumberString := S;
end;

{ 07F6 }
procedure StopWithMessage(S: String80);
begin
  StopProgram(S);
end;

{ 0869. Characters the printer may not know become blanks. A failed write stops all later ones. }
procedure PrintScreen(Left, Right, Top, Bottom: Byte); far;
var
  Handle, Column, Row: Word;
  Unused: string[127];
  C: Byte;
  Good: Boolean;
begin
  if (TextRows = 200) or not PrinterReady or not Confirm('Do you want to print out this screen') then
    Exit;
  SaveLine;
  DiskError := 0;
  Handle := FileHandle;
  FileHandle := 4;
  Good := WriteBlock(PrinterLineEnd, 2);
  for Row := Top to Bottom do
  begin
    for Column := Left to Right do
    begin
      C := WorkPage^[Row, Column].Shape;
      if (C < 32) or (C > $80) then
        C := 32;
      if Good then
        Good := WriteBlock(C, 1);
    end;
    if Good then
      Good := WriteBlock(PrinterLineEnd, 2);
  end;
  if Good then
    Good := WriteBlock(PrinterFormFeed, 1);
  if not Good then
    ShowMessage('something''s up with the printer');
  FileHandle := Handle;
  RestoreLine;
  KeyCode := KeyPrint;
end;

{ 099B. The print key prints the page and waits for another key. }
procedure ReadKey;
begin
  repeat
    ReadAnyKey;
    if KeyCode = KeyPrint then
      PrintScreen(1, 80, 1, 24);
  until KeyCode <> KeyPrint;
end;

{ 0C5C. Edits S in place between Left and Right; Enter keeps it, Escape puts the old text back and clears LastKey.
  The first character typed replaces the whole text. The text may be longer than the field. }
procedure EditLine(var S: string; High, Left, Right, Row: Byte);
var
  Unused, Start: Byte;
  Cursor: Integer;
  Old, Blocks: string;
  Fresh: Boolean;

  { 09BF. Shows a block and the character in turn, three clock ticks each. }
  procedure BlinkCursor(Row, Column: Word);
  var
    Cell: Word;
  begin
    Cell := Word(VisiblePage^[Row, Column]);
    while not KeyPressed do
      if Odd(Word(BiosTicks^) div 3) then
        Word(VisiblePage^[Row, Column]) := Cell
      else
        Word(VisiblePage^[Row, Column]) := (Cell and $F000) or $F02;
    Word(VisiblePage^[Row, Column]) := Cell;
  end;

  { 0A60 }
  procedure ShowField;
  begin
    TextColour := 6;
    S[1] := UpCase(S[1]);
    Start := Max(Cursor - Right + 1, 1);
    if Length(S) > 0 then
      DrawText(Copy(S, Start, Right), Row, Left, VisiblePage);
    if Length(S) < Right then
    begin
      Blocks[0] := Chr(Right - Length(S));
      DrawText(Blocks, Row, Left + Length(S), VisiblePage);
    end;
    if Length(S) < Cursor then
      DrawText(' ', Row, Min(Left + Right - 1, Left + Length(S)), VisiblePage);
  end;

  { 0BBA }
  procedure PutCharacter(C: Char);
  begin
    if (High > Cursor) and (InsertMode or (Length(S) < Cursor)) and (Length(S) < High) then
      Insert(C, S, Cursor)
    else
      S[Cursor] := C;
    if High = Cursor then
      S[0] := Chr(High);
  end;

begin
  Right := Right - Left;                                { the width from now on }
  FillBytes(Blocks[1], 255, $B1);
  Old := S;
  Cursor := 1;
  Fresh := True;
  repeat
    ShowField;
    BlinkCursor(Row, Left + Cursor - Start);
    ReadKey;
    case KeyCode of
      $20..$7E:
        begin
          if Fresh then
            S := UpCase(Chr(KeyCode))
          else if S[Cursor - 1] = ' ' then
            PutCharacter(UpCase(Chr(KeyCode)))
          else
            PutCharacter(Chr(KeyCode));
          if High > Cursor then
            Inc(Cursor);
        end;
      KeyDelete:
        Delete(S, Cursor, 1);
      KeyBackspace:
        begin
          if Cursor > 1 then
            Dec(Cursor);
          Delete(S, Cursor, 1);
        end;
      KeyEscape:
        S := Old;
      KeyInsert:
        InsertMode := not InsertMode;
      KeyLeft:
        if Cursor > 1 then
        begin
          Dec(Cursor);
          if Length(S) = Cursor then
            if S[Cursor] = ' ' then
              Dec(S[0]);
        end;
      KeyRight:
        if High > Cursor then
        begin
          if Length(S) + 1 = Cursor then
            PutCharacter(' ');
          Inc(Cursor);
        end;
      KeyHome:
        Cursor := 1;
      KeyEnd:
        Cursor := Min(Length(S) + 1, High);
    end;
    Fresh := False;
  until KeyCode in [KeyEscape, KeyEnter];
  while (S[Length(S)] = ' ') and (Length(S) > 0) do
    Dec(S[0]);
  Cursor := 1;
  ShowField;
  if KeyCode = KeyEscape then
    KeyCode := 0;
end;

{ 0E60 }
procedure StepByte(var Value: Byte; Last: Integer);
begin
  case LastKey of
    KeyUp, KeyLeft:
      if Value > 1 then
        Dec(Value);
    KeyDown, KeyRight:
      if Value < Last then
        Inc(Value);
    KeyHome, KeyPageUp:
      Value := 1;
    KeyEnd, KeyPageDown:
      Value := Last;
  end;
end;

{ 0EC4 }
procedure StepByteRound(var Value: Byte; Last: Integer);
begin
  case LastKey of
    KeyUp, KeyLeft:
      StepAround(Value, 1, Last, -1);
    KeyDown, KeyRight:
      StepAround(Value, 1, Last, 1);
  else
    StepByte(Value, Last);
  end;
end;

{ 0F16 }
procedure StepInteger(var Value: Integer; Last: Word);
begin
  case LastKey of
    KeyUp, KeyLeft:
      if Value > 1 then
        Dec(Value);
    KeyDown, KeyRight:
      if Value < Last then
        Inc(Value);
    KeyHome, KeyPageUp:
      Value := 1;
    KeyEnd, KeyPageDown:
      Value := Last;
  end;
end;

{ 0F8B }
procedure ShowAndStep(var Value: Byte; Last: Integer);
begin
  VisiblePage^ := WorkPage^;
  ReadKey;
  StepByteRound(Value, Last);
end;

{ 0FD7. Line is the cursor's line on the display, Top the entry in the first of Lines lines. }
procedure ScrollList(var Line: Byte; var Top: Word; Lines, Count: Word);
var
  Entry: Word;

  { 0FB6 }
  procedure Move(NewLine, NewTop: Word);
  begin
    Line := NewLine;
    Top := NewTop;
  end;

begin
  Entry := Line + Top - 1;
  case KeyCode of
    KeyDown:
      if Entry < Count then
        if Line = Lines then
          Move(Line, Top + 1)
        else
          Move(Line + 1, Top);
    KeyUp:
      if Entry > 1 then
        if Line = 1 then
          Move(Line, Top - 1)
        else
          Move(Line - 1, Top);
    KeyPageUp:
      if Top > 1 then
        if Lines + 1 <= Top then
          Move(Line, Top - Lines)
        else
          Move(Line, 1)
      else
        Move(1, Top);
    KeyPageDown:
      if Top + Lines - 1 < Count then
        if Lines * 2 + Top <= Count then
          Move(Line, Top + Lines)
        else
          Move(Line, Count - Lines + 1)
      else
        Move(Min(Count, Lines), Top);
    KeyHome:
      Move(1, 1);
    KeyEnd:
      Move(Min(Lines, Count), Max(1, -LongInt(Lines) + 1 + Count));
  end;
end;

{ 1194. True when the operation should be tried again. An error 255 is not asked about. }
function RetryAfterError(Stop: Boolean): Boolean;
begin
  RetryAfterError := DiskError <> 0;
  if DiskError = 0 then
    Exit;
  if (DiskError <> 255) and Confirm('try again') then
    RetryAfterError := True
  else if Stop then
    Halt
  else
    RetryAfterError := False;
end;

{ 11E3 }
function WriteBlock(var Source; Count: Word): Boolean;
begin
  WriteBytes(Source, Count);
  WriteBlock := DiskError = 0;
end;

{ 1208 }
procedure ReadBlock(var Dest; Count: Word);
begin
  ReadBytes(Dest, Count);
end;

{ 121C }
function CreateNamedFile(Name: String80): Boolean;
begin
  CreateNamedFile := CreateFile(Name);
end;

{ 1250 }
function OpenNamedFile(Name: String80): Boolean;
begin
  OpenNamedFile := OpenFile(Name);
end;

{ 1284 }
function LoadFile(Name: String80; var Dest; Count: Word): Boolean;
begin
  LoadFile := ReadWholeFile(Name, Dest, Count);
end;

{ 12C0 }
begin
  VisiblePage := PScreenPage(DisplayPage);
  WorkPage := PScreenPage(SparePage);
  Reserve(Pointer(KeptScreen), SizeOf(TScreenPage));
  LoadFont;
  LoadPalette;
end.
