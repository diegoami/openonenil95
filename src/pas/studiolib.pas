{ Declarations of the original's lower units: the studio library, Dos and System. No code.

  They are the original's machine code, called by label. Free Pascal's own System unit supplies types only:
  nothing of its run-time library is linked, so text functions come from here. }
unit StudioLib;
{$mode fpc}
{$calling pascal}
{$F+}
interface

type
  string20 = string[20];
  string11 = string[11];
  string80 = string[80];
  TKeys = set of Char;
  { Registers for Intr, as Borland's Dos unit lays them out. }
  TRegisters = packed record
    AX, BX, CX, DX, BP, SI, DI, DS, ES, Flags: Word;
  end;

{ ---- 24AC, the studio library ---- }

{ A stored screen; the first parameter is where the text page is. }
procedure UnpackScreen(Page: Pointer; const Screen); external name 'STUDIO_0000';
procedure MoveBytes(const Source; var Dest; Count: Word); external name 'STUDIO_01C2';
{ Exchanges Count bytes, from the first on. }
procedure SwapBytes(var A, B; Count: Word); external name 'STUDIO_0203';
procedure FillBytes(var Dest; Count, Value: Word); external name 'STUDIO_0222';
procedure FillWords(Dest: Pointer; Count, Value: Word); external name 'STUDIO_0243';
function BitSet(Bit, Value: Word): Boolean; external name 'STUDIO_0259';
{ Characters of S into every second byte from Cells on; or backwards, the last one at Cells.
  PutTextBack leaves the direction flag set. }
procedure PutText(const S: string; Cells: Pointer); external name 'STUDIO_0277';
procedure PutTextBack(const S: string; Cells: Pointer); external name 'STUDIO_0294';
{ Colour bytes of Count cells. }
procedure FillColour(Cells: Pointer; Colour: Byte; Count: Word); external name 'STUDIO_034B';
{ Adds Step to Value and wraps inside Low..High. }
procedure StepAround(var Value: Byte; Low, High: Byte; Step: Integer); external name 'STUDIO_048C';
{ The same for words, one at a time; the others only limit. }
procedure StepWord(var Value: Word; Low, High: Word; Step: Integer); external name 'STUDIO_042B';
procedure LimitInteger(var Value: Integer; Low, High: Integer); external name 'STUDIO_03D9';
procedure LimitByte(var Value: ShortInt; Low, High: ShortInt); external name 'STUDIO_0402';
function Max(A, B: LongInt): LongInt; external name 'STUDIO_04C0';
function Min(A, B: LongInt): LongInt; external name 'STUDIO_04FA';
{ The bottom line of the display, kept while a message uses it. }
procedure SaveLine; external name 'STUDIO_0568';
procedure RestoreLine; external name 'STUDIO_0598';
procedure StopProgram(const S: string); external name 'STUDIO_06BE';
{ A message on the bottom line, then a key. }
procedure ShowMessage(const S: string); external name 'STUDIO_0702';
{ Waits for a key and leaves its code in LastKey. }
procedure ReadAnyKey; external name 'STUDIO_0C17';
function KeyPressed: Boolean; external name 'STUDIO_0C58';
procedure QueueKey(Code: Word); external name 'STUDIO_0C81';
function StudioRandom(N: Word): Word; external name 'Studio_Random';
function CoinFlip: Boolean; external name 'Studio_CoinFlip';
function OneIn(N: Word): Boolean; external name 'Studio_OneIn';
{ That long, or until there is a key. }
procedure WaitSeconds(Seconds: Word); external name 'STUDIO_19A6';
{ Files: the result code goes to DiskError, the handle is in FileHandle. }
procedure WriteBytes(const Source; Count: Word); external name 'STUDIO_116A';
procedure ReadBytes(var Dest; Count: Word); external name 'STUDIO_11E1';
function PrinterReady: Boolean; external name 'STUDIO_126D';
{ A stored text in capitals, wrapped in src/asm/tp_glue.asm. }
procedure GetUpperText(var S: string; const Text: string); external name 'GetUpperText';
function CreateFile(const Name: string): Boolean; external name 'STUDIO_1304';
procedure CloseFile; external name 'CloseFile';
function OpenFile(const Name: string): Boolean; external name 'STUDIO_1341';
function ReadWholeFile(const Name: string; var Dest; Count: Word): Boolean; external name 'STUDIO_1389';
{ GetMem and zeros; ends the program when memory is short. }
procedure Reserve(var P: Pointer; Size: Word); external name 'ReserveMemory';
{ 16 colours of 3 bytes. }
procedure SetPalette(const Colours); external name 'STUDIO_1AD5';

{ ---- 26A8, Dos ---- }

procedure GetIntVec(Number: Byte; var Vector: Pointer); external name 'DOSUNIT_007C';
procedure SetIntVec(Number: Byte; Vector: Pointer); external name 'DOSUNIT_0094';
procedure Intr(Number: Byte; var Registers: TRegisters); external name 'DOSUNIT_00B2';

{ ---- 26B9, System. Halt is wrapped in src/asm/tp_glue.asm: the original takes the code in AX. ---- }

procedure HaltProgram(Code: Word); external name 'HaltProgram';
function UpperCase(C: Char): Char; external name 'SYSTEM_1986';
function TextPos(const Part, S: string): Integer; external name 'SYSTEM_0BFE';
procedure InsertText(const Part: string; var S: string; High: Word; Index: Integer); external name 'SYSTEM_0C9C';
procedure DeleteText(var S: string; Index, Count: Integer); external name 'SYSTEM_0CFB';
{ Copy as a procedure, wrapped in src/asm/tp_glue.asm. }
procedure CopyText(var Dest: string; const S: string; Index, Count: Integer); external name 'CopyText';
procedure StrLong(Value: LongInt; Width: Integer; var S: string; High: Word); external name 'SYSTEM_190A';

implementation

end.
