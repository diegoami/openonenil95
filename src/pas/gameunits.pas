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

{ ---- 1B51, COMPET ---- }

procedure GetShortYear(var S: string; Year: Word); external name 'GetShortYear';
procedure InitGameFiles; external name 'InitGameFiles';
{ Asks for a saved game; False: a new one was begun. }
function OpenGame: Boolean; external name 'OpenGame';
procedure SaveGame; external name 'SaveGame';
procedure QuitGame; external name 'QuitGame';
function IsManaged(Club: Word): Boolean; external name 'IsManaged';
procedure DrawClubName(Club: Word; Row, Column: Byte); external name 'DrawClubName';
procedure GetMoneyText(var S: string; Amount: LongInt); external name 'GetMoneyText';
procedure GetCompetitionText(var S: string; Kind, Week: Byte); external name 'GetCompetitionText';
procedure DrawResult(Score, Row: Byte; Column: Word); external name 'DrawResult';
procedure DrawMoney(Amount: LongInt; Row: Byte; Column: Word); external name 'DrawMoney';
procedure GetCupTitle(var S: string; Kind: Byte; Week: Word); external name 'GetCupTitle';
{ Opponents and result of a game; the second also moves Row on to the line of the legs. }
procedure DrawGame(Club, Week, Row, Column: Word); external name 'DrawGame';
procedure DrawTwoLegs(Club, Week, SecondWeek: Word; var Row: Word; Column: Word); external name 'DrawTwoLegs';
function IsWinner(Club, Week: Word): Boolean; external name 'IsWinner';
function IsGroupWeek(Week: Word): Boolean; external name 'IsGroupWeek';
function IsAggregateWinner(Club, Week, SecondWeek: Word): Boolean; external name 'IsAggregateWinner';
function GroundCosts(Club: Word): LongInt; external name 'GroundCosts';
procedure PayCupPrize(Manager, Week: Word; Cup: Byte); external name 'PayCupPrize';
function OverdraftLimit(Club: Word): LongInt; external name 'OverdraftLimit';
function IsOverdrawn(Manager: Word): Boolean; external name 'IsOverdrawn';
function DirectorsGift(Club: Word): LongInt; external name 'DirectorsGift';
{ Mark: the high nibble of Venue. }
procedure SetGame(ClubA, ClubB, Week, Kind, Mark: Byte); external name 'SetGame';
procedure ArrangeFriendlies(Week: Word); external name 'ArrangeFriendlies';
function WageOf(Step: Word): LongInt; external name 'WageOf';
function PriceOf(Player: Word): LongInt; external name 'PriceOf';
function SkillGuess(Player: Word): Byte; external name 'SkillGuess';
procedure RaiseRating(Club, Gain: Word); external name 'RaiseRating';
procedure RestPlayer(Player: Word); external name 'RestPlayer';
procedure CreatePlayer(Club, Slot: Word; Position: Byte); external name 'CreatePlayer';
{ Sold: also a line in the transfer history of Manager. }
procedure CheckRecords(Player, Club: Word; Sold: Byte; Manager, Buyer: Word); external name 'CheckRecords';
procedure SetContract(Player: Word); external name 'SetContract';
procedure ErasePlayer(Player: Word); external name 'ErasePlayer';
procedure DropPlayer(var Squad: TSquad; Slot: Word); external name 'DropPlayer';
procedure MarkEuropeanClubs; external name 'MarkEuropeanClubs';
function NationRating(Nation: Byte): Word; external name 'NationRating';
function ClubColour(Club: Word): Byte; external name 'ClubColour';
procedure DrawClubRight(Club: Word; Row, Column: Byte); external name 'DrawClubRight';
procedure DrawStaffRating(Staff: Word; Row, Column: Byte); external name 'DrawStaffRating';
procedure DrawStaffRight(Staff: Word; Row: Byte; Column: Word); external name 'DrawStaffRight';
procedure DrawStaffName(Staff: Word; Row: Byte; Column: Word); external name 'DrawStaffName';
procedure DrawListedPlayer(Player, Row, Column: Word); external name 'DrawListedPlayer';
function ClubTarget(Club: Word): Word; external name 'ClubTarget';
procedure GrowGrounds; external name 'GrowGrounds';
function StartingFunds(Club: Word): LongInt; external name 'StartingFunds';
procedure SettleDebt(Manager: Word); external name 'SettleDebt';
function IsMoneyRefused(Manager: Word; Price: LongInt): Boolean; external name 'IsMoneyRefused';
procedure SetUpLeague; external name 'SetUpLeague';
procedure AddToList(Number: Word); external name 'AddToList';
{ First: the first club of a division in ClubOrder; moves on to the next division. }
procedure FindTopScorers(var First: Word); external name 'FindTopScorers';
function FreeSlot(var Squad: TSquad): Word; external name 'FreeSlot';
function IsSquadFull(Manager: Word): Boolean; external name 'IsSquadFull';
function HasEnoughPlayers(Manager: Word): Boolean; external name 'HasEnoughPlayers';
procedure SetUpPlayers; external name 'SetUpPlayers';
procedure AddTransfer(Player, Club, Manager: Word; Other: Byte); external name 'AddTransfer';
procedure LeaveSquad(Manager: Word); external name 'LeaveSquad';
procedure EverySixthWeek; external name 'EverySixthWeek';
procedure ShowHonours(Manager: Word; Cup: Byte); external name 'ShowHonours';
procedure EveryNinthWeek; external name 'EveryNinthWeek';
procedure PrepareResults(Week: Word); external name 'PrepareResults';
procedure SaveSeason; external name 'SaveSeason';
function IsTooGood(Player, Club: Word): Boolean; external name 'IsTooGood';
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
function Hardness(Player: Word): Byte; external name 'Hardness';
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
