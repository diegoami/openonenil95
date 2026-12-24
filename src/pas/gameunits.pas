{ Routines of game units that are still the original's machine code, by label. No code.

  A declaration leaves this file when its unit is ported. src/asm/tp_glue.asm wraps the string functions:
  a Turbo Pascal function leaves the address of its string result on the stack. }
unit GameUnits;
{$mode fpc}
{$calling pascal}
{$F+}
interface

uses
  GameData;

{ ---- 0AB5, MATCH ---- }

procedure InitMatchPages; external name 'InitMatchPages';
procedure PlayGames(Week: Word); external name 'PlayGames';
procedure EditTactics(Club: Word); external name 'EditTactics';
procedure DrawTeamSheet(Club: Word; Own: Boolean); external name 'DrawTeamSheet';
procedure ShowSkills(var Club: TClub; Mode: Byte); external name 'ShowSkills';
procedure ManageSquad(Mode: Byte); external name 'ManageSquad';
procedure DrawPlayerPanel(Player: Word); external name 'DrawPlayerPanel';
function FindReserve(Player: Word; var Club: TClub): Word; external name 'FindReserve';
{ Price: 0, or what was paid for him. }
function MakeContract(Player: Word; Price: LongInt): Boolean; external name 'MakeContract';

implementation

end.
