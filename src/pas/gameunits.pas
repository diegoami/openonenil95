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

{ ---- 01EE, SEASON ---- }

procedure ShowTransferMarket; external name 'ShowTransferMarket';
procedure ShowSquad(Club: Word); external name 'ShowSquad';
procedure UseScout; external name 'UseScout';
procedure ShowStatistics; external name 'ShowStatistics';
procedure StartAtClub(Manager: Word); external name 'StartAtClub';
procedure ShowNewStaff; external name 'ShowNewStaff';
procedure TakeJob(Manager, Club: Word); external name 'TakeJob';
procedure ShowLeagueResults(Week: Word; Once: Byte); external name 'ShowLeagueResults';
procedure ShowLeagueTables(Browse: Byte); external name 'ShowLeagueTables';
procedure ShowCupResults; external name 'ShowCupResults';
procedure DrawClubList(First: Word); external name 'DrawClubList';
procedure PlayWeek; external name 'PlayWeek';

{ ---- 06E4, FINANCE ---- }

procedure ShowTeamHistory(Club: Word); external name 'ShowTeamHistory';

{ ---- 0AB5, MATCH ---- }

procedure EditTactics(Club: Word); external name 'EditTactics';
procedure DrawTeamSheet(Club: Word; Own: Boolean); external name 'DrawTeamSheet';
procedure ShowSkills(var Club: TClub; Mode: Byte); external name 'ShowSkills';
procedure ManageSquad(Mode: Byte); external name 'ManageSquad';

{ ---- 1B51, COMPET ---- }

procedure GetShortYear(var S: string; Year: Word); external name 'GetShortYear';
procedure SaveGame; external name 'SaveGame';
procedure QuitGame; external name 'QuitGame';
function IsManaged(Club: Word): Boolean; external name 'IsManaged';
procedure DrawClubName(Club: Word; Row, Column: Byte); external name 'DrawClubName';
procedure GetMoneyText(var S: string; Amount: LongInt); external name 'GetMoneyText';
procedure GetCompetitionText(var S: string; Kind, Week: Byte); external name 'GetCompetitionText';
procedure DrawResult(Score, Row: Byte; Column: Word); external name 'DrawResult';
function InLeagueNation(Club: Word): Boolean; external name 'InLeagueNation';
function ChooseNation(Nation: Byte): Byte; external name 'ChooseNation';
function Strength(Club: Word): Integer; external name 'Strength';
procedure NextClubView; external name 'NextClubView';
procedure DrawClubView(Club: Word; Mode: Byte); external name 'DrawClubView';
procedure ShowCashflow; external name 'ShowCashflow';
procedure DrawWeekDate(Week: Word; Row: Byte; Column: Word); external name 'DrawWeekDate';
function IsFreeWeek(Club, Week: Word): Boolean; external name 'IsFreeWeek';
procedure ToggleMarked(Club: Word); external name 'ToggleMarked';
procedure ShowWeekFixtures(Week: Word); external name 'ShowWeekFixtures';
procedure Surname(var S: string; Player: Word); external name 'Surname';
procedure ChangeStaffRatings(Club: Word; Change: Integer); external name 'ChangeStaffRatings';
function InjuryRelief(Player: Word): Byte; external name 'InjuryRelief';
procedure MoveSkill(Player: Word); external name 'MoveSkill';
procedure SetPlayerInstructions(Player: Word); external name 'SetPlayerInstructions';
procedure PercentText(var S: string; Part, Whole: LongInt); external name 'PercentText';
function SquadSlot(Player: Word; var Club: TClub): Word; external name 'SquadSlot';
function WouldEmploy(Staff, Club: Word): Boolean; external name 'WouldEmploy';
function NameColour(Player, Position: Word): Word; external name 'NameColour';
procedure PickTeam(var Club: TClub; Number: Word); external name 'PickTeam';
procedure GetBaseName(var S: string); external name 'GetBaseName';
procedure LoadSeason(const Name: string); external name 'LoadSeason';

implementation

end.
