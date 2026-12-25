{ Declarations of Borland's run-time: its Dos and System units. No code.

  They are the original's machine code, called by label. Free Pascal's own System unit supplies types only:
  nothing of its run-time library is linked, so text functions come from here. }
unit Borland;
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

{ ---- 26A8, Dos ---- }

procedure GetIntVec(Number: Byte; var Vector: Pointer); external name 'DOSUNIT_007C';
procedure SetIntVec(Number: Byte; Vector: Pointer); external name 'DOSUNIT_0094';
procedure MsDos(var Registers: TRegisters); external name 'DOSUNIT_00A7';
procedure Intr(Number: Byte; var Registers: TRegisters); external name 'DOSUNIT_00B2';

{ ---- 26B9, System. Halt and string functions are wrapped in src/asm/tp_glue.asm. ---- }

procedure HaltProgram(Code: Word); external name 'HaltProgram';
procedure Randomize; external name 'System_Randomize';
{ The largest block GetMem can give. }
function MemoryLeft: LongInt; external name 'SYSTEM_0303';
function TakeMemory(Size: Word): Pointer; external name 'SYSTEM_028A';
{ Drive 0 is the current one. }
procedure GetDir(Drive: Byte; var S: string; High: Word); external name 'SYSTEM_092C';
procedure GetParameter(var S: string; Number: Word); external name 'GetParameter';
procedure WriteLine(var F; const S: string); external name 'WriteLine';
function UpperCase(C: Char): Char; external name 'SYSTEM_1986';
function TextPos(const Part, S: string): Integer; external name 'SYSTEM_0BFE';
procedure InsertText(const Part: string; var S: string; High: Word; Index: Integer); external name 'SYSTEM_0C9C';
procedure DeleteText(var S: string; Index, Count: Integer); external name 'SYSTEM_0CFB';
{ Copy as a procedure. }
procedure CopyText(var Dest: string; const S: string; Index, Count: Integer); external name 'CopyText';
procedure StrLong(Value: LongInt; Width: Integer; var S: string; High: Word); external name 'SYSTEM_190A';

implementation

end.
