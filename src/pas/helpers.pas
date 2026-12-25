{ The game's helpers: the whole of original unit 231A, as Pascal.

  Text and boxes on a page, prompts, the keyboard, lists, files, the printer, the speaker. Every other
  unit of the game calls this one. The same rules as in matchaux.pas: far entry points, parameters, widths
  and visible effects are the original's, names describe what the code does, addresses are the original's.

  Strings are value parameters where the original copies them. Rows and columns count from 1. A page is passed by reference to its pointer, as the original does. }
unit Helpers;
{$mode fpc}
{$calling pascal}
{$F+,Q-,R-,S-,B-}
interface

uses
  GameData, GameVars, RunTime, Studio;

type
  PScreenPage = ^TScreenPage;
  TNibbles = array[0..1] of Byte;
  TBytes = array[1..80] of Byte;
  PBytes = ^TBytes;

const
  { Codes in LastKey. The arrows, Home, End, PgUp and PgDn are followed by variants of the same keys. }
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

{ Not routines of the original: the key code is tested as a byte in some places and as a word in others. }
function KeyCode: Byte;
procedure SetKeyCode(Code: Byte);

procedure ShowHangOn;
function ReportIf(Report: Boolean; S: string80): Boolean;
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
procedure FillCells(Cells: Pointer; Count, Cell: Word);
procedure DrawRight(S: string; Row, Column: Byte; var Page: PScreenPage);
procedure DrawRightIn(Colour: Byte; S: string; Row, Column: Byte; var Page: PScreenPage);
procedure DrawText(S: string; Row, Column: Byte; var Page: PScreenPage);
procedure DrawTextIn(Colour: Byte; S: string; Row, Column: Byte; var Page: PScreenPage);
procedure ClearBox(Left, Right, Top, Bottom: Byte; var Page: PScreenPage);
procedure ClearBoxIn(Colour, Left, Right, Top, Bottom: Byte; var Page: PScreenPage);
procedure DrawScreen(const Screen; var Page: PScreenPage);
procedure DrawPrompt(Row: Byte; S: string80; var Page: PScreenPage);
function Confirm(S: string80): Boolean;
function RandomNumber(N: Word): Word;
procedure PutKey(Code: Byte);
procedure WaitForKey(Keys: TKeys);
procedure NumberText(var S: string; Value: LongInt);
procedure StopWithMessage(S: string80);
procedure ReadKey;
procedure EditLine(var S: string; High, Left, Right, Row: Byte);
procedure StepByte(var Value: Byte; Last: Integer);
procedure StepByteRound(var Value: Byte; Last: Integer);
procedure StepInteger(var Value: Integer; Last: Word);
procedure ShowAndStep(var Value: Byte; Last: Integer);
procedure ScrollList(var Line: Byte; var Top: Word; Lines, Count: Word);
function RetryAfterError(Stop: Boolean): Boolean;
function WriteBlock(const Source; Count: Word): Boolean;
procedure ReadBlock(var Dest; Count: Word);
function CreateNamedFile(Name: string80): Boolean;
function OpenNamedFile(Name: string80): Boolean;
procedure InitHelpers;

implementation

const
  PrinterHandle = 4;

function KeyCode: Byte;
begin
  KeyCode := Lo(LastKey);
end;

procedure SetKeyCode(Code: Byte);
begin
  TNibbles(LastKey)[0] := Code;
end;

{ ---- Start-up ---- }

{ 1284 }
function LoadFile(Name: string80; var Dest; Count: Word): Boolean;
begin
  LoadFile := ReadWholeFile(Name, Dest, Count);
end;

{ 0008. The 8x16 font of the text mode, by INT 10h/1100h. }
procedure LoadFont;
var
  R: TRegisters;
  Font: array[0..$FFF] of Byte;
begin
  if not LoadFile('1-0.tfn', Font, SizeOf(Font)) then
    Exit;
  R.AX := $1100;
  R.ES := Seg(Font);
  R.BP := Ofs(Font);
  R.CX := 256;
  R.DX := 0;
  R.BX := $1000;
  Intr($10, R);
end;

{ 005E. The file's first colour is skipped, the next 16 are used. }
procedure LoadPalette;
var
  Colours: array[0..255, 0..2] of Byte;
begin
  if LoadFile('1-0.pal', Colours, SizeOf(Colours)) then
    SetPalette(Colours[1]);
end;

{ 12C0 }
procedure InitHelpers; [public, alias: 'InitHelpers'];
begin
  VisiblePage := PScreenPage(DisplayPage);
  WorkPage := PScreenPage(SparePage);
  Reserve(KeptScreen, SizeOf(TScreenPage));
  LoadFont;
  LoadPalette;
end;

{ ---- Bits and nibbles ---- }

{ 00D5. Bits are numbered from 1. }
procedure SetBit(Bit: Word; var Value: Byte); [public, alias: 'SetBit'];
begin
  Value := Byte(Value or Word(1 shl Word(Bit - 1)));
end;

{ 00F8 }
procedure ClearBit(Bit: Word; var Value: Byte); [public, alias: 'ClearBit'];
begin
  Value := Byte(Value and not Word(1 shl Word(Bit - 1)));
end;

{ 011D }
procedure AssignBit(Bit: Word; var Value: Byte; State: Boolean); [public, alias: 'AssignBit'];
begin
  if State then
    SetBit(Bit, Value)
  else
    ClearBit(Bit, Value);
end;

{ 0144 }
procedure ToggleBit(Bit: Word; var Value: Byte); [public, alias: 'ToggleBit'];
begin
  Value := Byte(Value xor Word(1 shl Word(Bit - 1)));
end;

{ 01C5 }
procedure PackNibbles(Pair: Word; var Value: Byte); [public, alias: 'PackNibbles'];
begin
  Value := Byte(Hi(Pair) shl 4 + Lo(Pair));
end;

{ 01E3 }
procedure UnpackNibbles(Value: Byte; var Pair: TNibbles); [public, alias: 'UnpackNibbles'];
begin
  Pair[0] := Value and $F;
  Pair[1] := Value shr 4;
end;

{ ---- Speaker ---- }

{ 022E }
procedure SpeakerOff; [public, alias: 'SpeakerOff'];
begin
  if SoundOff <> 0 then
    Exit;
  asm
    in al, $61
    and al, $FC
    out $61, al
  end;
end;

{ 0240 }
procedure SpeakerOn; [public, alias: 'SpeakerOn'];
begin
  if SoundOff <> 0 then
    Exit;
  asm
    mov al, $B6
    out $43, al
    in al, $61
    or al, 3
    out $61, al
  end;
end;

{ 0256 }
procedure ToggleSound; [public, alias: 'ToggleSound'];
begin
  SpeakerOff;
  SoundOff := Ord(SoundOff = 0);
end;

{ ---- Text on a page ---- }

{ The page by value keeps the address simple enough for Free Pascal: see matchaux.pas. }
function CellAt(Page: PScreenPage; Row, Column: Word): Pointer;
begin
  CellAt := @Page^[Row, Column];
end;

{ 026C }
procedure FillCells(Cells: Pointer; Count, Cell: Word); [public, alias: 'FillCells'];
begin
  FillWords(Cells, Count, Cell);
end;

{ 0283. Ends in Column, in TextColour. }
procedure DrawRight(S: string; Row, Column: Byte; var Page: PScreenPage); [public, alias: 'DrawRight'];
begin
  FillColour(CellAt(Page, Row, Word(Column - Length(S) + 1)), Byte(TextColour), Length(S));
  PutTextBack(S, CellAt(Page, Row, Column));
end;

{ 030C }
procedure DrawRightIn(Colour: Byte; S: string; Row, Column: Byte; var Page: PScreenPage);
  [public, alias: 'DrawRightIn'];
begin
  TextColour := Colour;
  FillColour(CellAt(Page, Row, Word(Column - Length(S) + 1)), Byte(TextColour), Length(S));
  PutTextBack(S, CellAt(Page, Row, Column));
end;

{ 039D }
procedure DrawText(S: string; Row, Column: Byte; var Page: PScreenPage); [public, alias: 'DrawText'];
begin
  FillColour(CellAt(Page, Row, Column), Byte(TextColour), Length(S));
  PutText(S, CellAt(Page, Row, Column));
end;

{ 041B }
procedure DrawTextIn(Colour: Byte; S: string; Row, Column: Byte; var Page: PScreenPage);
  [public, alias: 'DrawTextIn'];
begin
  TextColour := Colour;
  FillColour(CellAt(Page, Row, Column), Byte(TextColour), Length(S));
  PutText(S, CellAt(Page, Row, Column));
end;

{ 0167. An arrow for each end of a list that goes on: before First, and beyond Last. }
procedure ShowMoreMarks(Place, First, Last, Row, Column: Word); [public, alias: 'ShowMoreMarks'];
begin
  if Place > First then
    FillColour(CellAt(WorkPage, Row, Column), $E, 1);
  if Place < Last then
    FillColour(CellAt(WorkPage, Row, Word(Column + 1)), $E, 1);
end;

{ 0203 }
procedure Highlight(Row, Column, Count: Word); [public, alias: 'Highlight'];
begin
  FillColour(CellAt(WorkPage, Row, Column), $70, Count);
end;

{ 04A1 }
procedure ClearBox(Left, Right, Top, Bottom: Byte; var Page: PScreenPage); [public, alias: 'ClearBox'];
var
  Row: Byte;
begin
  for Row := Top to Bottom do
    FillCells(CellAt(Page, Row, Left), Right - Left + 1, Word(TextColour shl 8 + $20));
end;

{ 0507 }
procedure ClearBoxIn(Colour, Left, Right, Top, Bottom: Byte; var Page: PScreenPage); [public, alias: 'ClearBoxIn'];
begin
  TextColour := Colour;
  ClearBox(Left, Right, Top, Bottom, Page);
end;

{ 052F }
procedure DrawScreen(const Screen; var Page: PScreenPage); [public, alias: 'DrawScreen'];
begin
  UnpackScreen(Page, Screen);
end;

{ 0085 }
procedure ShowHangOn; [public, alias: 'ShowHangOn'];
begin
  DrawScreen(HangOnScreen, VisiblePage);
end;

{ 07C9. The original is a function; its callers reach this through NumberString in src/asm/tp_glue.asm. }
procedure NumberText(var S: string; Value: LongInt); [public, alias: 'NumberText'];
begin
  StrLong(Value, 0, S, 20);
end;

{ 0555. A line of 80: the text in the middle, a blank on each side, blocks around it. Blinking when it
  holds '..'; the Y and the N of '? (Y/N)' in another colour. For an empty text the original tests a byte
  its stack held; no caller passes one. }
procedure DrawPrompt(Row: Byte; S: string80; var Page: PScreenPage); [public, alias: 'DrawPrompt'];
var
  Size, Start, Question: Word;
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
  if TextPos('..', S) = 0 then
    DrawTextIn(PromptColour, S, Row, 1, Page)
  else
    DrawTextIn($82, S, Row, 1, Page);
  Question := TextPos('? (Y/N)', S);
  if Question = 0 then
    Exit;
  FillColour(CellAt(Page, Row, Question + 3), AnswerColour, 1);
  FillColour(CellAt(Page, Row, Question + 5), AnswerColour, 1);
end;

{ ---- Keyboard ---- }

{ 0783 }
procedure PutKey(Code: Byte); [public, alias: 'PutKey'];
begin
  QueueKey(Code);
end;

{ 0795 }
procedure WaitForKey(Keys: TKeys); [public, alias: 'WaitForKey'];
begin
  repeat
    ReadKey;
  until Chr(KeyCode) in Keys;
end;

{ 06E5. Escape is no. }
function Confirm(S: string80): Boolean; [public, alias: 'Confirm'];
begin
  SaveLine;
  S := S + '? (Y/N)';
  DrawPrompt(25, S, VisiblePage);
  WaitForKey(TKeys(YesNoKeys));
  Confirm := UpperCase(Chr(KeyCode)) = 'Y';
  RestoreLine;
  SetKeyCode(0);
end;

{ 0869. Characters the printer may not know become blanks. A failed write stops all later ones. }
procedure PrintScreen(Left, Right, Top, Bottom: Byte);
var
  Handle, Row, Column: Word;
  Good: Boolean;
  C: Byte;
begin
  if TextRows = 200 then
    Exit;
  if not PrinterReady then
    Exit;
  if not Confirm('Do you want to print out this screen') then
    Exit;
  SaveLine;
  DiskError := 0;
  Handle := FileHandle;
  FileHandle := PrinterHandle;
  Good := WriteBlock(PrinterLineEnd, 2);
  for Row := Top to Bottom do
  begin
    for Column := Left to Right do
    begin
      C := WorkPage^[Row, Column].Shape;
      if (C < $20) or (C > $80) then
        C := $20;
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
  SetKeyCode(KeyPrint);
end;

{ 099B. The print key prints the page and waits for another key. }
procedure ReadKey; [public, alias: 'ReadKey'];
begin
  repeat
    ReadAnyKey;
    if KeyCode = KeyPrint then
      PrintScreen(1, 80, 1, 24);
  until KeyCode <> KeyPrint;
end;

{ 09BF. Shows a block and the character in turn, three clock ticks each. }
procedure BlinkCursor(Row, Column: Word);
var
  Cell: Word;
  Place: ^Word;
begin
  Place := CellAt(VisiblePage, Row, Column);
  Cell := Place^;
  while not KeyPressed do
    if Odd(Word(BiosTicks^) div 3) then
      Place^ := Cell
    else
      Place^ := (Cell and $F000) or $F02;
  Place^ := Cell;
end;

{ 0C5C. Edits S in place between Left and Right; Enter keeps it, Escape puts the old text back and clears
  LastKey. The first character typed replaces the whole text. The text may be longer than the field. }
procedure EditLine(var S: string; High, Left, Right, Row: Byte); [public, alias: 'EditLine'];
var
  Cursor: Integer;
  Width, Start: Byte;
  Fresh: Boolean;
  Old, Blocks: string;

  { 0A60 }
  procedure ShowField;
  var
    Part: string;
  begin
    TextColour := 6;
    S[1] := UpperCase(S[1]);
    Start := Byte(Max(1, LongInt(Integer(Cursor - Width + 1))));
    if Length(S) > 0 then
    begin
      CopyText(Part, S, Start, Width);
      DrawText(Part, Row, Left, VisiblePage);
    end;
    if Length(S) < Width then
    begin
      Blocks[0] := Chr(Width - Length(S));
      DrawText(Blocks, Row, Left + Length(S), VisiblePage);
    end;
    if Length(S) < Cursor then
      DrawText(' ', Row, Byte(Min(Left + Width - 1, Left + Length(S))), VisiblePage);
  end;

  { 0BBA }
  procedure PutCharacter(C: Char);
  var
    T: string[1];
  begin
    if (High <= Cursor) or ((InsertMode = 0) and (Length(S) >= Cursor)) or (Length(S) >= High) then
      S[Cursor] := C
    else
    begin
      T[0] := #1;
      T[1] := C;
      InsertText(T, S, 255, Cursor);
    end;
    if High = Cursor then
      S[0] := Chr(High);
  end;

begin
  Width := Right - Left;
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
          begin
            S[0] := #1;
            S[1] := UpperCase(Chr(KeyCode));
          end
          else if S[Cursor - 1] = ' ' then
            PutCharacter(UpperCase(Chr(KeyCode)))
          else
            PutCharacter(Chr(KeyCode));
          if High > Cursor then
            Inc(Cursor);
        end;
      KeyDelete:
        DeleteText(S, Cursor, 1);
      KeyBackspace:
        begin
          if Cursor > 1 then
            Dec(Cursor);
          DeleteText(S, Cursor, 1);
        end;
      KeyEscape:
        S := Old;
      KeyInsert:
        InsertMode := Ord(InsertMode = 0);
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
        Cursor := Integer(Min(Length(S) + 1, High));
    end;
    Fresh := False;
  until KeyCode in [KeyEscape, KeyEnter];
  while (S[Length(S)] = ' ') and (Length(S) > 0) do
    Dec(S[0]);
  Cursor := 1;
  ShowField;
  if KeyCode = KeyEscape then
    SetKeyCode(0);
end;

{ ---- Values and lists moved by the arrow keys. LastKey is compared as a word here. ---- }

{ 0E60 }
procedure StepByte(var Value: Byte; Last: Integer); [public, alias: 'StepByte'];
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
      Value := Byte(Last);
  end;
end;

{ 0EC4 }
procedure StepByteRound(var Value: Byte; Last: Integer); [public, alias: 'StepByteRound'];
begin
  case LastKey of
    KeyUp, KeyLeft:
      StepAround(Value, 1, Byte(Last), -1);
    KeyDown, KeyRight:
      StepAround(Value, 1, Byte(Last), 1);
  else
    StepByte(Value, Last);
  end;
end;

{ 0F16 }
procedure StepInteger(var Value: Integer; Last: Word); [public, alias: 'StepInteger'];
begin
  case LastKey of
    KeyUp, KeyLeft:
      if Value > 1 then
        Dec(Value);
    KeyDown, KeyRight:
      if LongInt(Value) < LongInt(Last) then
        Inc(Value);
    KeyHome, KeyPageUp:
      Value := 1;
    KeyEnd, KeyPageDown:
      Value := Integer(Last);
  end;
end;

{ 0F8B }
procedure ShowAndStep(var Value: Byte; Last: Integer); [public, alias: 'ShowAndStep'];
begin
  VisiblePage^ := WorkPage^;
  ReadKey;
  StepByteRound(Value, Last);
end;

{ 0FD7. Line is the cursor's line on the display, Top the entry in the first of Lines lines. }
procedure ScrollList(var Line: Byte; var Top: Word; Lines, Count: Word); [public, alias: 'ScrollList'];
var
  Entry: Word;

  { 0FB6 }
  procedure Move(NewLine: Byte; NewTop: Word);
  begin
    Line := NewLine;
    Top := NewTop;
  end;

begin
  Entry := Word(Line + Top - 1);
  case KeyCode of
    KeyDown:
      if Entry < Count then
        if Line = Lines then
          Move(Line, Word(Top + 1))
        else
          Move(Line + 1, Top);
    KeyUp:
      if Entry > 1 then
        if Line = 1 then
          Move(Line, Word(Top - 1))
        else
          Move(Line - 1, Top);
    KeyPageUp:
      if Top > 1 then
        if Word(Lines + 1) <= Top then
          Move(Line, Word(Top - Lines))
        else
          Move(Line, 1)
      else
        Move(1, Top);
    KeyPageDown:
      if Word(Top + Lines - 1) < Count then
        if Word(Lines * 2 + Top) <= Count then
          Move(Line, Word(Top + Lines))
        else
          Move(Line, Word(Count - Lines + 1))
      else
        Move(Byte(Min(Count, Lines)), Top);
    KeyHome:
      Move(1, 1);
    KeyEnd:
      Move(Byte(Min(Lines, Count)), Word(Max(1, LongInt(Count) - LongInt(Lines) + 1)));
  end;
end;

{ ---- Messages, files, chance ---- }

{ 0098 }
function ReportIf(Report: Boolean; S: string80): Boolean; [public, alias: 'ReportIf'];
begin
  if Report then
    ShowMessage(S);
  ReportIf := Report;
end;

{ 07F6 }
procedure StopWithMessage(S: string80); [public, alias: 'StopWithMessage'];
begin
  StopProgram(S);
end;

{ 1194. True when the operation should be tried again. An error 255 is not asked about. }
function RetryAfterError(Stop: Boolean): Boolean; [public, alias: 'RetryAfterError'];
begin
  RetryAfterError := False;
  if DiskError = 0 then
    Exit;
  if DiskError <> 255 then
    if Confirm('try again') then
    begin
      RetryAfterError := True;
      Exit;
    end;
  if Stop then
    HaltProgram(0);
end;

{ 11E3 }
function WriteBlock(const Source; Count: Word): Boolean; [public, alias: 'WriteBlock'];
begin
  WriteBytes(Source, Count);
  WriteBlock := DiskError = 0;
end;

{ 1208 }
procedure ReadBlock(var Dest; Count: Word); [public, alias: 'ReadBlock'];
begin
  ReadBytes(Dest, Count);
end;

{ 121C }
function CreateNamedFile(Name: string80): Boolean; [public, alias: 'CreateNamedFile'];
begin
  CreateNamedFile := CreateFile(Name);
end;

{ 1250 }
function OpenNamedFile(Name: string80): Boolean; [public, alias: 'OpenNamedFile'];
begin
  OpenNamedFile := OpenFile(Name);
end;

{ 076D }
function RandomNumber(N: Word): Word; [public, alias: 'RandomNumber'];
begin
  RandomNumber := StudioRandom(N);
end;

end.
