{ Clubs, players and competitions: the whole of original unit 1B51, as Pascal.

  League files and saved games, names and results on the screen, the views of a club, grounds and money,
  games and their weeks, prices, strength, squads and new players, contracts, honours. The other units call
  it for most of what they show. The rules of matchaux.pas and helpers.pas hold: behaviour, widths, random
  draws and visible order are the original's, names describe the code, addresses are the original's.

  A function of the original that returns a string is a procedure GetX here; src/asm/tp_glue.asm gives it
  the original's form for the units that are still machine code. }
unit Compet;
{$G+,S-,R-,I-,B-,V-}
interface

uses
  Dos, GameData, Studio, Helpers, World, Screens;

type
  String10 = string[10];
  String30 = string[30];

{ Files and the start }
function ShortYear(Year: Word): String10;
{ Asks for a saved game; False: a new one was begun. }
function OpenGame: Boolean;
function FormationText(Club: Word): String10;
function OpenAndTransfer(Load, Choose: Boolean): Boolean;
procedure LoadLeague(Choose: Boolean);
procedure ShowClubStaff(Club: Word);
procedure StepGroundWork(Manager: Word);
procedure ShowClubDetails(Club: Word; Mode: Byte);
procedure AverageTeam(Club: Word);
procedure ShowTeamStrength(Club: Word);
function AvailableMoney(Manager: Word): LongInt;
function ClubValue(Club: Word): LongInt;
procedure SetPeakAge(Player: Word);
procedure SetUpSquad(ClubNo: Word);
function ChoosePosition(Limited: Boolean): Byte;
procedure SaveGame;
procedure QuitGame;
function BaseName: String15;
procedure SaveSeason;
procedure LoadSeason(Name: String12);

{ Names, results and competitions }
function NationRating(Nation: Byte): Word;
function IsManaged(Club: Word): Boolean;
function ClubColour(Club: Word): Byte;
procedure DrawClubName(Club, Row, Column: Word);
procedure DrawClubRight(Club, Row, Column: Word);
function MoneyText(Amount: LongInt): String20;
procedure DrawMoney(Amount: LongInt; Row: Byte; Column: Word);
function CupTitle(Kind, Week: Byte): String30;
function CompetitionText(Kind, Week: Byte): String20;
procedure DrawResult(Score, Row, Column: Word);
{ Opponents and result of a game; the second also moves Row on to the line of the legs. }
procedure DrawGame(Club, Week, Row, Column: Word);
procedure DrawTwoLegs(Club, Week, SecondWeek: Word; var Row: Word; Column: Word);
function IsWinner(Club, Week: Word): Boolean;
function IsGroupWeek(Week: Word): Boolean;
function IsDraw(Club, Week: Word): Boolean;
procedure AddLegs(Club, Week, SecondWeek: Word; var Total: TNibbles);
function IsLevelOnAwayGoals(Club, Week, SecondWeek: Word): Boolean;
function IsAggregateWinner(Club, Week, SecondWeek: Word): Boolean;
function InLeagueNation(Club: Word): Boolean;
function ChooseNation(Nation: Byte): Byte;
procedure DrawStaffRating(Number: Word; Row, Column: Byte);
procedure DrawStaffRight(Number, Row, Column: Word);
procedure DrawStaffName(Number: Word; Row: Byte; Column: Word);
procedure DrawListedPlayer(Player, Row, Column: Word);
procedure CountLeagueGame(Club, Week: Word);
procedure CountGroupGame(Club, Week: Word);

{ Clubs, grounds and money }
function Strength(Club: Word): Integer;
function ClubTarget(Club: Word): Word;
function GroundCosts(Club: Word): LongInt;
procedure CountCrowd;
procedure GrowGrounds;
procedure NextClubView;
procedure ShowTeamView(Club: Word);
{ Mode 0: money only of a manager's club or one that offers him a job. }
procedure DrawClubView(Club: Word; Mode: Byte);
procedure PayCupPrize(Manager, Week: Word; Cup: Byte);
function StartingFunds(Club: Word): LongInt;
function OverdraftLimit(Club: Word): LongInt;
function IsOverdrawn(Manager: Word): Boolean;
procedure SettleDebt(Manager: Word);
function IsMoneyRefused(Manager: Word; Price: LongInt): Boolean;
function DirectorsGift(Club: Word): LongInt;
procedure ShowCashflow;

{ Games }
procedure DrawWeekDate(Week, Row, Column: Word);
{ Mark: the high nibble of Venue. }
procedure SetGame(ClubA, ClubB, Week, Cup, Mark: Byte);
procedure ArrangeFriendlies(Week: Word);
procedure SetUpLeague;
function IsFreeWeek(Club, Week: Word): Boolean;
procedure ToggleMarked(Club: Word);
procedure ListGames(Week: Word);
procedure ShowWeekFixtures(Week: Word);
procedure PrepareResults(Week: Word);

{ Players }
function PlayerName(Player: Word): String10;
procedure AddToList(Number: Word);
{ First: the first club of a division in ClubOrder; moves on to the next division. }
procedure FindTopScorers(var First: Word);
function ReplacementsLeft(Side: ShortInt): Word;
procedure DrawPlayerRecord(Player: Word);
function WageOf(Step: Word): LongInt;
function PriceOf(Player: Word): LongInt;
function SkillGuess(Player: Word): Byte;
function CoachingBonus(Club: Word): Word;
procedure ChangeStaffRatings(Club: Word; Change: Integer);
procedure RaiseRating(Club, Gain: Word);
{ Strict: an over-confident goalkeeper loses too. }
function PlayerStrength(Player: Word; Strict: Boolean): Word;
procedure DrawStrength(Player, Row, Column: Word);
procedure DrawPerformance(Value: Integer; Row, Column: Word);
function HeightOf(Player: Word): Word;
function Hardness(Player: Word): Byte;
function IsRightFooted(Player: Word): Boolean;
function Leadership(Player: Word): Word;
function IsOutOfPosition(Player: Word): Boolean;
function CannotPlay(Player: Word): Boolean;
function BestReserve(var Squad: TSquad; Last, Position: Word): Word;
procedure AddUpTeam(Club, Side: Word; AtHome: Boolean);
procedure MoveSkill(Player: Word);
procedure GiveSafeOrders(Player: Word);
procedure SetPlayerInstructions(Player: Word);
procedure RestPlayer(Player: Word);
function PercentString(Part, Whole: LongInt): String10;
function NameColour(Player, Place: Word): Byte;
function IsAboveClub(Player, ClubNo: Word): Boolean;
function IsTooGood(Player, ClubNo: Word): Boolean;

{ Squads and contracts }
function SquadSlot(Player: Word; var Squad: TSquad): Word;
function FreeSlot(var Squad: TSquad): Word;
function IsSquadFull(Manager: Word): Boolean;
function HasEnoughPlayers(Manager: Word): Boolean;
procedure TakeTrialist(Manager, ClubNo: Word);
procedure CreatePlayer(ClubNo, Slot, NewPosition: Word);
procedure SetUpPlayers;
procedure AddTransfer(NewPlayer, ClubNo, Manager, Other: Word);
{ Sold: also a line in the transfer history of Manager. }
procedure CheckRecords(Player, Club: Word; Sold: Byte; Manager, Buyer: Word);
procedure GiveContract(Player, Weeks, NewWage: Word; Star: Boolean);
procedure SetContract(Player: Word);
procedure OfferForSale(Player: Word);
procedure ErasePlayer(Player: Word);
procedure DropPlayer(var Squad: TSquad; Slot: Word);
procedure LeaveSquad(Manager: Word);
procedure PickTeam(var Squad: TSquad; Number: Word);

{ Staff and honours }
function WouldEmploy(Number, ClubNo: Word): Boolean;
procedure EverySixthWeek;
procedure ShowHonours(Manager: Word; Cup: Byte);
procedure EveryNinthWeek;
procedure AwardCup(Club, Week: Word);
procedure MarkEuropeanClubs;

const
  ClubView: Byte = 3;                { 1..3, stepped }
  IsMatchOn: Byte = 0;
  { the formation place whose position a player beyond the first 13 gets }
  BenchPlaces: array[14..20] of Byte = (6, 3, 11, 5, 1, 9, 12);
  SidedPositions: string[7] = #3#7#10#4#8#11;  { positions of the left (first three) and the right side, searched }
  WeekColours: array[0..1] of Byte = (5, 7);
  ResetSkills: Byte = 0;             { 0 in the file; else new players' peak skill comes from the club's rank }
  { how well a player of the second position plays the first }
  PositionSuits: array[0..13, 0..13] of Byte = (
    (14, 11, 13, 12, 12, 9, 8, 7, 6, 5, 4, 4, 3, 2),
    (2, 14, 13, 11, 11, 12, 10, 9, 9, 6, 5, 4, 3, 3),
    (2, 13, 14, 11, 11, 12, 10, 9, 9, 6, 5, 4, 3, 3),
    (2, 13, 12, 14, 7, 11, 10, 9, 4, 6, 8, 3, 3, 3),
    (2, 13, 12, 7, 14, 11, 10, 4, 9, 6, 3, 8, 3, 3),
    (2, 9, 8, 10, 10, 14, 13, 12, 12, 7, 4, 4, 3, 3),
    (2, 9, 8, 10, 10, 13, 14, 12, 12, 7, 4, 4, 3, 3),
    (2, 9, 10, 11, 6, 12, 13, 14, 7, 8, 10, 2, 4, 3),
    (2, 9, 10, 6, 11, 12, 13, 7, 14, 8, 2, 10, 4, 3),
    (2, 7, 3, 4, 4, 8, 9, 10, 10, 14, 13, 13, 12, 11),
    (2, 7, 3, 10, 3, 4, 5, 11, 3, 12, 14, 6, 3, 13),
    (2, 8, 3, 3, 10, 5, 6, 3, 11, 12, 7, 14, 4, 13),
    (2, 8, 11, 6, 6, 3, 4, 5, 5, 13, 3, 3, 14, 13),
    (2, 4, 3, 5, 5, 6, 7, 8, 8, 13, 12, 12, 11, 14));
  NationRatings: array[1..32] of Byte =
    (50, 89, 108, 97, 50, 97, 84, 75, 100, 75, 115, 117, 89, 97, 65, 119, 50, 50, 65, 105, 65, 97, 106, 100, 97,
    110, 97, 89, 97, 113, 60, 105);
  LoadingLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..23] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7'-'#0#34#255#2' '#255#130'loading '#255#7'-'#0#35);
const
  SavesLine: Byte = 1;               { line of the list of saved games }
  SavesTop: Word = 1;                { first entry shown }
  LeaguesLine: Byte = 1;             { line of the list of league files }
  LeaguesTop: Word = 1;              { first entry shown }
  SaveLoadWords: array[0..1] of string[10] = ('Saving', 'Loading');
  HeaderOnly: Byte = 1;              { 1 until the league of the first loaded game is known }
  NewGameNameLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..57] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#3'Please enter name of new game '#0#2':'#255#2' '#0#10#255#5'.1-0'#255#2' '#0#3#255#3' ■'#0#26);
const
  PlayersAsked: Byte = 1;            { 1 or 2 managers in a new game }
  PlayersAskedColumns: array[0..1] of Byte = (33, 41);
  PlayerCountWords: array[0..1] of string[3] = ('ONE', 'TWO');
  DashLine: string[15] = '---------------';
  MoneyColours: array[0..1] of Byte = (1, 7);  { of a digit and a comma }
  { 0 goalkeeper, 1 defence, 2 midfield, 3 attack }
  PositionRows: array[0..13] of Byte = (0, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 3, 3);
  CompetitionNames: array[0..10] of string[15] =
    ('League match', 'Friendly', 'Friendly', 'League Cup', 'FA Cup', 'Euro cups', 'Eurpn Cup', 'Cup Win.',
    'UEFA Cup', 'Testimonial', 'End of season');
  ResultColours: array[0..1] of Byte = (2, 15);  { lost and won }
  { index of RatingWords by ability, also of managers }
  AssistantGrades: array[1..22] of Byte =
    (1, 48, 75, 65, 136, 61, 62, 49, 137, 51, 52, 63, 77, 102, 53, 69, 54, 55, 56, 71, 30, 64);
  { index of RatingWords by kind and ability }
  StaffGrades: array[2..4, 0..11] of Byte = (
    (46, 65, 66, 67, 51, 16, 67, 69, 70, 55, 71, 72),
    (73, 74, 75, 76, 52, 77, 78, 79, 80, 81, 82, 83),
    (84, 51, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94));
  TargetBases: array[0..5] of Byte = (64, 48, 32, 16, 0, 0);  { by division }
  { by venue and the club's Support }
  CrowdFactors: array[0..1, 0..11] of Byte = (
    (1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 4),
    (10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 20));
  { no reference found }
  raw_103A: array[1..58] of Byte =
    (8, 8, 9, 9, 15, 12, 12, 13, 12, 20, 12, 20, 12, 15, 12, 12, 12, 20, 12, 25, 12, 25, 15, 12, 20, 12, 25, 12,
    20, 12, 40, 12, 25, 12, 16, 12, 70, 12, 50, 12, 25, 12, 50, 12, 12, 50, 12, 80, 12, 12, 80, 12, 80, 12, 12,
    12, 100, 0);
  TicketPrices: array[0..7] of Byte = (6, 5, 5, 5, 5, 5, 6, 0);  { by division }
  TicketExtras: array[0..9] of ShortInt = (-1, -2, -2, 0, 0, 0, 2, 1, 1, 0);  { by competition }
  NeutralCrowds: array[0..1] of Byte = (110, 75);  { most spectators in thousands; 1 for the domestic cups }
  GroundTargets: array[0..2] of Byte = (40, 12, 8);  { size in thousands by division }
  KitColumns: array[1..3] of Byte = (49, 51, 53);
  CupPrizes: array[3..8] of Word = (25, 40, 0, 100, 75, 75);  { thousands by competition }
  MonthNames: array[1..10] of string[3] = ('Aug', 'Spt', 'Oct', 'Nov', 'Dec', 'Jan', 'Feb', 'Mch', 'Apr', 'May');
  raw_10C4: array[1..4] of Byte = (0, 0, 0, 0);  { no reference found }
  { index of MonthNames }
  WeekMonths: array[1..58] of Byte =
    (1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4, 5, 5, 5, 5, 5,
    5, 6, 6, 6, 6, 6, 6, 7, 7, 7, 7, 7, 8, 8, 8, 8, 8, 9, 9, 9, 9, 11);
  { day of the month; 0 = none }
  WeekDays: array[1..58] of Byte =
    (3, 7, 10, 14, 17, 21, 24, 27, 31, 4, 7, 11, 14, 18, 21, 25, 28, 30, 5, 9, 12, 16, 19, 26, 30, 2, 6, 9, 16,
    23, 30, 7, 11, 14, 18, 21, 26, 4, 8, 11, 18, 25, 29, 1, 8, 15, 22, 26, 6, 13, 20, 27, 31, 3, 10, 17, 24, 0);
  HomeMarks: array[0..1] of Byte = (1, 2);  { Venue of the first club; 1 on neutral ground }
  AwayMarks: array[0..1] of Byte = (0, 2);  { Venue of the second club }
  { places in ClubOrder that change with ShuffleTo }
  ShuffleFrom: array[1..3, 1..6] of Byte = (
    (1, 33, 73, 89, 121, 169),
    (9, 41, 65, 97, 129, 161),
    (1, 17, 49, 73, 105, 137));
  ShuffleTo: array[1..3, 1..6] of Byte = (
    (17, 49, 41, 105, 137, 129),
    (25, 57, 33, 113, 145, 137),
    (33, 41, 65, 97, 121, 153));
  { the round in which place a is at home to place b }
  Meetings: array[1..16, 1..16] of Byte = (
    (0, 7, 1, 5, 9, 13, 27, 21, 30, 3, 14, 11, 17, 23, 25, 19),
    (22, 0, 24, 28, 2, 6, 20, 14, 8, 26, 30, 4, 10, 16, 18, 12),
    (16, 9, 0, 7, 11, 15, 29, 23, 2, 5, 18, 13, 19, 25, 27, 21),
    (20, 13, 22, 0, 15, 4, 18, 27, 6, 24, 26, 2, 8, 29, 16, 10),
    (24, 17, 26, 30, 0, 8, 22, 1, 10, 28, 4, 6, 12, 3, 20, 14),
    (28, 21, 30, 19, 23, 0, 11, 5, 14, 17, 12, 25, 1, 7, 9, 3),
    (12, 5, 14, 3, 7, 26, 0, 19, 28, 1, 10, 9, 30, 21, 23, 17),
    (6, 29, 8, 12, 16, 20, 4, 0, 22, 10, 28, 18, 24, 15, 2, 26),
    (15, 23, 17, 21, 25, 29, 13, 7, 0, 19, 1, 27, 3, 9, 11, 5),
    (18, 11, 20, 9, 13, 2, 16, 25, 4, 0, 22, 15, 6, 27, 29, 23),
    (29, 15, 3, 11, 19, 27, 25, 13, 16, 7, 0, 23, 5, 2, 21, 9),
    (26, 19, 28, 17, 21, 10, 24, 3, 12, 30, 8, 0, 14, 5, 7, 1),
    (2, 25, 4, 23, 27, 16, 15, 9, 18, 21, 20, 29, 0, 11, 13, 7),
    (8, 1, 10, 14, 18, 22, 6, 30, 24, 12, 17, 20, 26, 0, 4, 28),
    (10, 3, 12, 1, 5, 24, 8, 17, 26, 14, 6, 22, 28, 19, 0, 30),
    (4, 27, 6, 25, 29, 18, 2, 11, 20, 8, 24, 16, 22, 13, 15, 0));
  { places in ClubOrder before each group of sixteen }
  GroupStarts: array[1..12] of Byte = (0, 16, 32, 48, 64, 80, 96, 112, 128, 144, 160, 0);
  FriendlyRounds: array[1..4] of Byte = (28, 15, 4, 12);  { rounds of Meetings played before the season }
  DivisionValues: array[0..5] of ShortInt = (0, 0, 0, -10, -20, -30);  { added to a player's skill for his price }
  raw_127A: array[1..10] of Byte = (0, 0, 1, 1, 2, 3, 4, 5, 1, 0);  { no reference found }
  PriceAges: array[0..1] of Byte = (28, 31);  { age from which the price falls; 1 for goalkeepers }
  ConfidentLosses: array[0..1] of Byte = (8, 16);  { part an over-confident player loses }
  PerformanceGrades: array[1..8] of Byte = (48, 51, 16, 18, 53, 54, 56, 60);  { index of RatingWords }
  Heights: array[0..13] of Byte = (71, 68, 71, 67, 67, 67, 68, 67, 67, 67, 65, 65, 71, 67);  { inches by position }
  { 1 = right-footed, by position }
  RightFeet: array[0..1, 0..13] of Byte = (
    (1, 1, 1, 0, 1, 1, 1, 0, 1, 1, 0, 1, 1, 1),
    (0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1, 0, 0));
  FootKinds: array[0..3] of Byte = (0, 1, 0, 0);  { row of RightFeet, by the player's number }
  { 0..3 a line of LineStrengths; 4 and 5 half in two lines }
  PositionLines: array[0..13] of Byte = (0, 1, 1, 4, 4, 2, 2, 2, 2, 5, 5, 5, 3, 3);
  HomeParts: array[0..1] of Byte = (16, 64);  { the part a home side gains; 1 for the first division }
  PeakAges: array[0..1] of Byte = (26, 29);  { 1 for goalkeepers }
  GamesPerGoal: array[1..14] of Byte = (10, 8, 9, 9, 6, 6, 6, 6, 4, 4, 4, 3, 3, 0);  { by position }
  TypicalAges: array[0..1] of Byte = (25, 28);  { 1 for goalkeepers }
  TrialistLine: Byte = 1;            { line of the list of positions }
  InitialLetters: string[21] = 'ABCDEFGHIJKLMNOPRSTVW';  { initials of new players and 5DA9 }
  raw_12F8: array[1..18] of Byte = (0, 3, 8, 130, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);  { no reference found }
  { by division: one in so many trialists is of any quality }
  SurpriseOdds: array[0..7] of Byte = (255, 32, 8, 4, 3, 3, 255, 0);
  NewAges: array[0..1] of Byte = (21, 24);  { 1 for goalkeepers }
  ContractLengths: array[1..4] of Byte = (58, 116, 174, 232);  { weeks, one to four seasons }
  OnWinningText: string[15] = 'ON WINNING ';
  LeagueStarts: array[1..6] of Byte = (1, 9, 17, 25, 33, 0);  { first entry of a division in Entrants }

var
  TeamConfidence: Word;              { averages of the eleven }
  TeamFitness: Word;
  TeamEnergy: Word;
  TeamHardness: Word;
  TransferList: array[1..400] of Word;  { players offered }
  Entrants: TClubBytes;              { clubs of a cup round, or a copy of ClubOrder }
  TopScorers: array[0..4, 1..20] of Word;  { five divisions of twenty words; stride 40 }
  LineStrengths: array[0..3, 0..1] of Word;  { of the two sides }
  NewTrialist: Word;                 { the trialist just taken; 0 = none }
  TransferCount: Word;               { entries of TransferList }
  raw_D688: array[1..4] of Byte;     { no reference found }
  LeaguePath: string[80];            { name of the league file }
  Competitive: Byte;                 { 0 in the friendly of the test week; then games and goals are not counted, 1A78 }
  KeeperReplaced: array[0..1] of Byte;  { by side }
  SubstitutesLeft: array[0..1] of Byte;  { by side }
  IsSubstitutionAsked: Byte;
  MatchClubs: array[0..1] of Word;   { the two club numbers of the match }
  Crowd: LongInt;
  GamePath: TPathRecord;             { 82-byte record of the path splitter }
  SavePath: string[80];              { the file of the saved game }

implementation

const
  { TPlayerRecord.Flags }
  International = 1;
  Away = 2;
  Substituted = 3;
  SentOff = 6;
  Suspended = 8;

  Listed = 2;                        { TPlayerRecord.ContractStatus }
  Trialist = 3;
  StarSkill = 180;                   { above it: international class }

  Manager_ = 0;                      { TStaff.Kind }
  Assistant = 1;
  Scout = 3;
  Chairman = 4;

  LastYouth = $DC0;                  { computer clubs' numbers; the rest up to PlayerCount is for trialists }
  ThousandPlaces = 500000;           { the price of them }
  Tick = #251;
  HidesMoney = False;                { the code for it is in the program }

type
  TFlags = array[0..ClubCount] of Byte;
  TWords = array[0..1] of Word;
  PWord = ^Word;
  PByteArray = ^TByteArray;
  TByteArray = array[0..32766] of Byte;
  TLine = array[1..80] of TCell;
  { TTableRow with its games by where they were played: 1 at home, 2 away. }
  TRowCounts = record
    Played, Points: Byte;
    Wins, Draws, Losses: array[1..2] of Byte;
    GoalsFor, GoalsAgainst: Word;
  end;

{ The current drive is A or B. }

{ 0000 }
function NationRating(Nation: Byte): Word;
begin
  if Nation > 32 then
    NationRating := 97
  else
    NationRating := NationRatings[Nation];
end;

{ 0055 }
procedure OpenLeagueFile(Name: String20);
begin
  DrawScreen(LoadingLine, VisiblePage);
  if not OpenNamedFile(Name) then
    StopWithMessage('Cannot load file "' + Name + '" - program terminated - ');
end;

{ 00C1 }
function ShortYear(Year: Word): String10;
var
  T: String10;
begin
  T := NumberString(Year mod 100);
  if Length(T) = 1 then
    T := '0' + T;
  ShortYear := T;
end;

{ 013C. Four letters of the nation, a dash and the year. }
procedure NameLeagueFile;
var
  S: String15;
  Unused: String15;
  Place: Integer;
begin
  if LeagueNation = 2 then
    S := 'TRIA'
  else
    S := UpperText(NationNames[LeagueNation]);
  Place := Pos('.', S);
  while Place <> 0 do
  begin
    S[Place] := ' ';
    Place := Pos('.', S);
  end;
  while Pos(' ', S) <> 0 do
    Delete(S, Pos(' ', S), 1);
  while Length(S) < 4 do
    S := S + '-';
  S[5] := '-';
  S[0] := #5;
  LeaguePath := S + ShortYear(LeagueYear) + '.DAT';
end;

{ 03A5. The saved games of the folder, to choose from. }
procedure ChooseSavedGame;
var
  Count, I, Row: Word;
  UnusedText: String15;
  Found: SearchRec;
  Names: array[1..40] of String12;

  { 0258 }
  procedure AddName;
  begin
    Inc(Count);
    Names[Count] := Copy(Found.Name, 1, Pos('.', Found.Name) - 1);
  end;

  { 02A9 }
  procedure FindNames(Pattern: String12);
  begin
    FindFirst(Pattern, $20, Found);
    while (DosError = 0) and (Count < 40) do
    begin
      AddName;
      FindNext(Found);
    end;
  end;

  { 030C }
  procedure Choose(I: Word);
  begin
    SplitPath(Names[I] + '.1-0', GamePath);
    SavePath := GamePath.Folder + GamePath.Name;
  end;

begin
  DrawPrompt(25, 'Looking for saved games...', VisiblePage);
  Count := 0;
  FindNames('*.1-0');
  if Count = 0 then
  begin
    ShowMessage('Cannot find any saved games');
    Halt;
  end
  else if Count = 1 then
    Choose(1)
  else
  begin
    repeat
      DrawScreen(ChooseGameBox, WorkPage);
      DrawScreen(SavedGameLabel, WorkPage);
      Row := 14;
      for I := SavesTop to SavesTop + 8 do
        if I <= Count then
        begin
          Inc(Row);
          DrawTextIn($1F, Names[I], Row, 28, WorkPage);
        end;
      Highlight(SavesLine + 14, 27, 18);
      VisiblePage^ := WorkPage^;
      ReadKey;
      ScrollList(SavesLine, SavesTop, 9, Count);
      if KeyCode = KeyEnter then
      begin
        Choose(SavesLine + SavesTop - 1);
        Exit;
      end;
    until False;
  end;
end;

{ 0730. Everything in the league file, in its order. }
procedure LoadLeague(Choose: Boolean);
var
  I: Word;
  Unused: LongInt;

  { 05D8. The league files of the folder. }
  procedure ChooseLeague;
  var
    Count, I, Row: Word;
    UnusedText: String15;
    Found: SearchRec;
    Nations: array[1..40] of Byte;
    Years: array[1..40] of Word;

    { 04BB }
    procedure AddFile;
    begin
      if OpenNamedFile(Found.Name) then
      begin
        Inc(Count);
        ReadBlock(Nations[Count], 1);
        ReadBlock(Years[Count], 2);
      end;
      CloseFile;
    end;

    { 050B }
    procedure Choose;
    begin
      LeagueYear := Years[LeaguesLine + LeaguesTop - 1];
      LeagueNation := Nations[LeaguesLine + LeaguesTop - 1];
    end;

    { 0541 }
    procedure FindFiles(Pattern: String12);
    begin
      FindFirst(Pattern, $20, Found);
      while (DosError = 0) and (Count < 40) do
      begin
        AddFile;
        FindNext(Found);
      end;
    end;

  begin
    DrawPrompt(25, 'Finding data files...', VisiblePage);
    Count := 0;
    FindFiles('*.DAT');
    if Count = 1 then
      Choose
    else if Count = 0 then
    begin
      ShowMessage('Cannot find any data files');
      Halt;
    end
    else
    begin
      repeat
        DrawScreen(ChooseGameBox, WorkPage);
        Row := 14;
        for I := LeaguesTop to LeaguesTop + 8 do
          if I <= Count then
          begin
            Inc(Row);
            DrawTextIn($1F, NationNames[Nations[I]], Row, 28, WorkPage);
            DrawTextIn($17, NumberString(Years[I] - 1) + '/' + ShortYear(Years[I]), Row, 37, WorkPage);
          end;
        Highlight(LeaguesLine + 14, 27, 18);
        VisiblePage^ := WorkPage^;
        ReadKey;
        ScrollList(LeaguesLine, LeaguesTop, 9, Count);
        if KeyCode = KeyEnter then
        begin
          Choose;
          Exit;
        end;
      until False;
    end;
  end;

begin
  ClearBoxIn(16, 1, 80, 25, 25, WorkPage);
  if Choose then
    ChooseLeague;
  NameLeagueFile;
  OpenLeagueFile(LeaguePath);
  ReadBlock(LeagueNation, 1);
  ReadBlock(LeagueYear, 2);
  ReadBlock(PointsForWin, 1);
  ReadBlock(PlayerNamePoolLast, 2);
  ReadBlock(DivisionNames, SizeOf(DivisionNames));
  ReadBlock(ClubNames^, SizeOf(TClubNames));
  ReadBlock(ClubNations^, SizeOf(TClubBytes));
  ReadBlock(ClubOrder, SizeOf(ClubOrder));
  ReadBlock(StaffInitials^, SizeOf(TStaffBytes));
  ReadBlock(StaffNames^, SizeOf(TStaffNames));
  ReadBlock(StaffNations^, SizeOf(TStaffBytes));
  Reserve(Pointer(PlayerNamePool), PlayerNamePoolLast + 1);
  ReadBlock(PlayerNamePool^, PlayerNamePoolLast + 1);
  ReadBlock(PlayerNameOffsets^, SizeOf(TPlayerNameOffsets));
  ReadBlock(PlayerInitials^, SizeOf(TPlayerBytes));
  ReadBlock(PlayerNations^, SizeOf(TPlayerBytes));
  ReadBlock(ClubFormations, SizeOf(ClubFormations));
  ReadBlock(Support, SizeOf(Support));
  ReadBlock(KitColours, SizeOf(KitColours));
  ReadBlock(GroundSizes, SizeOf(GroundSizes));
  for I := 1 to PlayerCount do
  begin
    with Players^[I] do
    begin
      ReadBlock(Age, 1);
      ReadBlock(PeakSkill, 1);
    end;
  end;
  CloseFile;
  FillBytes(GameState^.WatchMatch, 5, 1);        { and the four options }
  ClearBoxIn(16, 26, 63, 14, 25, WorkPage);
end;

{ 091D. Reads or writes the saved game, block by block. The first game loaded is read twice: once for the
  nation and year of its league file, again after that file. }
function TransferGame(Load: Boolean): Boolean;
var
  Good, Unused: Boolean;

  { 08D9 }
  procedure Transfer(var Data; Size: Word);
  begin
    if Load then
      ReadBlock(Data, Size)
    else if Good then
      Good := WriteBlock(Data, Size);
  end;

begin
  TransferGame := True;
  Good := True;
  DrawPrompt(25, SaveLoadWords[Ord(Load)] + '.....', VisiblePage);
  Transfer(LeagueNation, 1);
  Transfer(LeagueYear, 2);
  if (HeaderOnly <> 0) and Load then
  begin
    HeaderOnly := 0;
    CloseFile;
    Exit;
  end;
  Transfer(Players^, SizeOf(TPlayer) * (PlayerCount + 1));
  Transfer(PlayerRecords^, LongInt(SizeOf(TPlayerRecord)) * (PlayerCount + 1));
  Transfer(Clubs^, SizeOf(TClubs));
  Transfer(LeagueTable^, SizeOf(TLeagueTable));
  Transfer(Fixtures^, SizeOf(TFixtures));
  Transfer(Results^, SizeOf(TResults));
  Transfer(GameState^, SizeOf(TGameState));
  Transfer(ClubOrder, SizeOf(ClubOrder));
  Transfer(GroupClubs, SizeOf(GroupClubs));
  Transfer(GroupOrder, SizeOf(GroupOrder));
  Transfer(GroupTables^, SizeOf(TGroupTables));
  Transfer(ManagerClubs, SizeOf(ManagerClubs));
  Transfer(StudioSeedPtr^, 2);
  Transfer(SeasonRecords^, SizeOf(TSeasonRecords));
  Transfer(ClubHistories^, SizeOf(TClubHistories));
  Transfer(Managers^, SizeOf(TManagers));
  Transfer(Staff^, SizeOf(TStaffTable));
  Transfer(StaffInitials^, SizeOf(TStaffBytes));
  Transfer(StaffNames^, SizeOf(TStaffNames));
  Transfer(StaffNations^, SizeOf(TStaffBytes));
  Transfer(PlayerInitials^, SizeOf(TPlayerBytes));
  Transfer(Support, SizeOf(Support));
  Transfer(GroundSizes, SizeOf(GroundSizes));
  Transfer(ManagerLogs^, SizeOf(TManagerLogs));
  Transfer(PointsForWin, 1);
  Transfer(ManagerBlocks^, SizeOf(TManagerBlocks));
  CloseFile;
  TransferGame := Good;
end;

{ 0AE5 }
procedure AskGameName;
begin
  DrawScreen(NewGameNameLine, WorkPage);
  MoveBytes(WorkPage^[25], VisiblePage^[25], 160);
  SavePath := Copy(GamePath.Name, 1, Pos('.', GamePath.Name) - 1);
  EditLine(SavePath, 80, 36, 45, 25);
  SplitPath(SavePath + '.1-0', GamePath);
  SavePath := GamePath.Folder + GamePath.Name;
end;

{ 0BA1 }
procedure AskPlayerCount;
begin
  with GameState^ do
  repeat
    DrawScreen(PlayerCountBox, WorkPage);
    DrawTextIn(5, PlayerCountWords[Ord(PlayersAsked = 2)], 24, 36, WorkPage);
    Highlight(21, PlayersAskedColumns[Ord(PlayersAsked = 2)], 7);
    ShowAndStep(PlayersAsked, 2);
    case KeyCode of
      KeyEnter: ManagerCount := PlayersAsked;
      KeyEscape: Halt;
    end;
  until ManagerCount <> 0;
end;

{ 0C3A }
function OpenAndTransfer(Load, Choose: Boolean): Boolean;
var
  Done: Boolean;
begin
  if Choose then
    ChooseSavedGame;
  Done := False;
  if Lo(KeyCopy) = 1 then
    DiskError := 255
  else if Load then
    Done := OpenNamedFile(SavePath)
  else
    Done := CreateNamedFile(SavePath);
  if Done then
    Done := TransferGame(Load);
  OpenAndTransfer := Done;
end;

{ 0CBB }
function OpenGame: Boolean;
var
  Load: Boolean;
  Unused: Word;
begin
  if False then                { the original keeps an empty string here that nothing uses }
    ShowMessage('');
  DrawScreen(TitleScreen, WorkPage);
  VisiblePage^ := WorkPage^;
  Load := Confirm('Do you want to load a saved game');
  if not Load then
  begin
    AskGameName;
    LoadLeague(True);
  end
  else
  begin
    repeat
    until OpenAndTransfer(True, True) or not RetryAfterError(True);
    LoadLeague(False);
    repeat
    until OpenAndTransfer(True, False) or not RetryAfterError(True);
  end;
  if not Load then
    AskPlayerCount;
  OpenGame := Load;
end;

{ 0D48 }
procedure SaveGame;
begin
  repeat
  until OpenAndTransfer(False, False) or not RetryAfterError(False);
end;

{ 0DA0 }
procedure QuitGame;
begin
  if not Confirm('Are you sure you want to quit') then
    Exit;
  if GameState^.Options[2] or Confirm('Do you want to save this game') then
    SaveGame;
  Halt;
end;

{ 0DDA }
function IsManaged(Club: Word): Boolean;
begin
  IsManaged := (ManagerClubs[1] = Club) or (ManagerClubs[2] = Club);
end;

{ 0E02 }
function ClubColour(Club: Word): Byte;
begin
  with Clubs^[Club] do
    if IsManaged(Club) then
      ClubColour := 15
    else
      ClubColour := DivisionColours[Division];
end;

{ 0E43 }
procedure DrawClubName(Club, Row, Column: Word);
begin
  DrawTextIn(9, DashLine, Row, Column, WorkPage);
  if Club = 0 then
    Exit;
  TextColour := ClubColour(Club);
  DrawText(ClubNames^[Club], Row, Column, WorkPage);
end;

{ 0E9B }
procedure DrawClubRight(Club, Row, Column: Word);
begin
  DrawRightIn(9, DashLine, Row, Column, WorkPage);
  if Club = 0 then
    Exit;
  TextColour := ClubColour(Club);
  DrawRight(ClubNames^[Club], Row, Column, WorkPage);
end;

{ 0EF5. With commas between the thousands. }
function MoneyText(Amount: LongInt): String20;
var
  I, Digits: Word;
  T: String20;
begin
  T := NumberString(Amount);
  Digits := 0;
  for I := Length(T) downto 1 do
  begin
    Inc(Digits);
    if (Digits = 3) and (I - 1 <> 0) and (T[I - 1] <> '-') then
    begin
      Insert(',', T, I);
      Digits := 0;
    end;
  end;
  MoneyText := T;
end;

{ 0F7E. Digits two columns apart up to Column, a comma between them. }
procedure DrawMoney(Amount: LongInt; Row: Byte; Column: Word);
var
  S: String20;
  I: Word;
  Comma: Byte;
begin
  MoneyColours[0] := Lo(TextColour);
  S := MoneyText(Amount);
  for I := Length(S) downto 1 do
  begin
    Comma := Ord(S[I] = ',');
    DrawTextIn(MoneyColours[ShortInt(Comma)], S[I], Row, Comma + Column, WorkPage);
    if Comma = 0 then
      Dec(Column, 2);
  end;
end;

{ 100F. Defenders, midfielders and forwards fit to play. }
function FormationText(Club: Word): String10;
var
  Rows: array[0..3] of Byte;
  I: Word;
begin
  with Clubs^[Club] do
  begin
    LongInt(Rows) := 0;
    for I := 1 to 11 do
      if not CannotPlay(Squad[I]) then
        Inc(Rows[PositionRows[Players^[Squad[I]].Position]]);
    FormationText := NumberString(Rows[1]) + '-' + NumberString(Rows[2]) + '-' + NumberString(Rows[3]);
  end;
end;

{ 1211. Only the final of cup 7 is called so; the others have no name for the round. }
function CupTitle(Kind, Week: Byte): String30;

  { 1122 }
  function Round: String15;
  begin
    Round := '';
    case Week of
      10, 12, 8, 23:
        Round := 'Round 1';
      20, 22, 14, 29:
        Round := 'Round 2';
      18, 35:
        Round := 'Round 3';
      27, 33, 25, 41:
        Round := 'Quarter Finals';
      39, 43, 31, 46:
        Round := 'Semi Finals';
      48, 53, 37, 51, 57:
        if Kind = 7 then
          Round := 'Final';
    end;
  end;

begin
  CupTitle := CompetitionNames[ShortInt(Kind)] + ' ' + Round;
end;

{ 138B }
function CompetitionText(Kind, Week: Byte): String20;
var
  T: String20;

  { 1294 }
  function Round: String10;
  begin
    Round := '';
    if Kind <> 6 then
      case Week of
        27: Round := 'QF L#1';
        33: Round := 'QF L#2';
        39: Round := 'SF L#1';
        43: Round := 'SF L#2';
        48:
          if Kind = 7 then
            Round := 'Final'
          else
            Round := 'Final L#1';
        53: Round := 'Final L#2';
      end
    else if Week <> 57 then
      Round := 'Group'
    else
      Round := 'Final';
  end;

begin
  T := CompetitionNames[ShortInt(Kind)] + ' ';
  if WeekKinds[Week] = Kind then
    T := T + WeekLabels[Week];
  if (WeekKinds[Week] = 5) and (Kind in [6..8]) then
    if Week <= 22 then
      T := T + WeekLabels[Week]
    else
    begin
      T := T + Round;
    end;
  if T[Length(T)] = ' ' then
    Dec(T[0]);
  CompetitionText := T;
end;

{ 14A2 }
procedure DrawResult(Score, Row, Column: Word);
var
  Goals: TNibbles;
begin
  UnpackNibbles(Score, Goals);
  if Goals[0] <> Goals[1] then
    TextColour := ResultColours[Ord(Goals[0] > Goals[1])]
  else
    TextColour := 6;
  DrawRight(NumberString(Goals[0]), Row, Column, WorkPage);
  DrawText(NumberString(Goals[1]), Row, Column + 2, WorkPage);
end;

{ 152F. A tick at the winner of a tie. }
procedure DrawWinnerMark(Club, Week, Row, Column: Word);
begin
  if ((Fixtures^[Club][Week].Venue and $F0) shr 4) = 8 then
    DrawText(Tick, Row, Column - 2, WorkPage)
  else if ((Fixtures^[Fixtures^[Club][Week].Opponent][Week].Venue and $F0) shr 4) = 8 then
    DrawText(Tick, Row, Column + 4, WorkPage);
end;

{ 15DD }
procedure DrawGame(Club, Week, Row, Column: Word);
begin
  DrawClubRight(Club, Row, Column - 3);
  DrawClubName(Fixtures^[Club][Week].Opponent, Row, Column + 5);
  DrawTextIn(5, 'v', Row, Column + 1, WorkPage);
  if ((Fixtures^[Club][Week].Venue and $F0) shr 4) > 1 then
  begin
    DrawResult(Results^[Club][Week], Row, Column);
    DrawWinnerMark(Club, Week, Row, Column);
  end;
end;

{ 1695 }
function IsWinner(Club, Week: Word): Boolean;
var
  Goals: TNibbles;
begin
  UnpackNibbles(Results^[Club][Week], Goals);
  IsWinner := (Goals[0] > Goals[1]) or (((Fixtures^[Club][Week].Venue and $F0) shr 4) = 8);
end;

{ 16F8 }
function IsGroupWeek(Week: Word): Boolean;
begin
  IsGroupWeek := (WeekKinds[Week] = 5) and (Week > 22) and (Week < 57);
end;

{ 1722 }
function IsDraw(Club, Week: Word): Boolean;
var
  Goals: TNibbles;
begin
  UnpackNibbles(Results^[Club][Week], Goals);
  IsDraw := Goals[0] = Goals[1];
end;

{ 1759 }
procedure AddLegs(Club, Week, SecondWeek: Word; var Total: TNibbles);
var
  Goals: TNibbles;
begin
  UnpackNibbles(Results^[Club][Week], Goals);
  Total[0] := Goals[0];
  Total[1] := Goals[1];
  UnpackNibbles(Results^[Club][SecondWeek], Goals);
  Inc(Total[0], Goals[0]);
  Inc(Total[1], Goals[1]);
end;

{ 17BD }
procedure DrawAggregate(Club, Week, SecondWeek, Row, Column: Word);
var
  Total: TNibbles;
  Score: Byte;
begin
  AddLegs(Club, Week, SecondWeek, Total);
  PackNibbles(Word(Total), Score);
  DrawResult(Score, Row, Column);
  DrawWinnerMark(Club, SecondWeek, Row, Column);
end;

{ 181B }
procedure DrawTwoLegs(Club, Week, SecondWeek: Word; var Row: Word; Column: Word);
begin
  with Fixtures^[Club][Week] do
  begin
    Inc(Row);
    DrawTextIn(5, '1st leg:  v', Row, Column - 17, WorkPage);
    DrawText('2nd leg:  v', Row, Column, WorkPage);
    if (Venue and $F0) shr 4 > 1 then
      DrawResult(Results^[Club][Week], Row, Column - 8);
    if (Fixtures^[Club][SecondWeek].Venue and $F0) shr 4 > 1 then
    begin
      DrawResult(Results^[Opponent][SecondWeek], Row, Column + 9);
      DrawAggregate(Club, Week, SecondWeek, Row - 1, Column);
    end;
  end;
end;

{ 197C }
function IsLevelOnAwayGoals(Club, Week, SecondWeek: Word): Boolean;
var
  Total: TNibbles;

  { 192D. The leg played away (0) or at home (1). }
  function LegAt(Home: Word): Word;
  begin
    with Fixtures^[Club][Week] do
    if Venue and $F = Home then
      LegAt := Week
    else
      LegAt := SecondWeek;
  end;

begin
  AddLegs(Club, Week, SecondWeek, Total);
  IsLevelOnAwayGoals := (Total[0] = Total[1]) and (Results^[Club][LegAt(0)] and $F = (Results^[Club][LegAt(1)] and
    $F0) shr 4);
end;

{ 1A3A }
function IsAggregateWinner(Club, Week, SecondWeek: Word): Boolean;
var
  Total: TNibbles;

  { 19EB. The leg played away (0) or at home (1). }
  function LegAt(Home: Word): Word;
  begin
    with Fixtures^[Club][Week] do
    if Venue and $F = Home then
      LegAt := Week
    else
      LegAt := SecondWeek;
  end;

begin
  AddLegs(Club, Week, SecondWeek, Total);
  IsAggregateWinner := (Total[0] > Total[1])
    or ((Total[0] = Total[1]) and (Results^[Club][LegAt(0)] and $F > (Results^[Club][LegAt(1)] and $F0) shr 4))
    or (IsLevelOnAwayGoals(Club, Week, SecondWeek) and (((Fixtures^[Club][SecondWeek].Venue and $F0) shr 4) = 8));
end;

{ 1AEE }
function InLeagueNation(Club: Word): Boolean;
begin
  InLeagueNation := ClubNations^[Club] = LeagueNation;
end;

{ 1BF9. Pages of sixteen nations. }
function ChooseNation(Nation: Byte): Byte;
var
  Top: Word;
  Line: Byte;

  { 1B12 }
  procedure FindPage;
  begin
    Top := 1;
    Line := 1;
    if Nation = 0 then
      Exit;
    Line := (Nation - 1) mod 16 + 1;
    Top := Nation - Line + 1;
  end;

  { 1B5B }
  procedure ShowPage;
  var
    I, Row: Word;
  begin
    DrawScreen(NationListScreen, WorkPage);
    TextColour := 2;
    Row := 4;
    for I := Top to Top + 15 do
    begin
      DrawText(NationNames[Lo(I)], Row, 58, WorkPage);
      Inc(Row);
    end;
    Highlight(Line + 3, 57, 17);
    ShowMoreMarks(Line + Top - 1, 1, 132, 21, 58);
  end;

begin
  DrawScreen(EscapeExitsLine, WorkPage);
  ChooseNation := 0;
  FindPage;
  repeat
    ShowPage;
    VisiblePage^ := WorkPage^;
    ReadKey;
    case KeyCode of
      KeyUp, KeyLeft:
        if Line > 1 then
          Dec(Line)
        else if Top > 16 then
        begin
          Dec(Top, 16);
          Line := 16;
        end;
      KeyDown, KeyRight:
        if Line < 16 then
          Inc(Line)
        else if Top < 113 then
        begin
          Inc(Top, 16);
          Line := 1;
        end;
      KeyPageUp:
        if Top > 16 then
          Dec(Top, 16);
      KeyPageDown:
        if Top < 113 then
          Inc(Top, 16);
      KeyHome:
        begin
          Top := 1;
          Line := 1;
        end;
      KeyEnd:
        begin
          Top := 113;
          Line := 16;
        end;
    end;
  until KeyCode = KeyEnter;
  ChooseNation := Line + Top - 1;
end;

{ 1CDE }
procedure DrawStaffRating(Number: Word; Row, Column: Byte);
var
  Line: Byte;
  Points: Word;
  S: String15;
begin
  with World.Staff^[Number] do
  begin
    Line := Max(Byte(Kind), 1);                               { a manager is rated like an assistant }
    Points := Ability;
    if Points > 176 then
      Points := 176;
    if (Number = 958) and (LeagueNation = 9) then
      S := 'Large chin'
    else if Line <> Assistant then
      S := RatingWords[StaffGrades[ShortInt(Line)][(Points + LongInt(-1)) div 16 + 1]]
    else
      S := RatingWords[AssistantGrades[(Points + LongInt(-1)) div 8 + 1]];
    S[1] := UpCase(S[1]);
    DrawRight(S, Row, Column, WorkPage);
  end;
end;

{ 1DF0 }
procedure DrawStaffRight(Number, Row, Column: Word);
begin
  DrawRight(StaffNames^[Number], Row, Column, WorkPage);
  DrawRight(Chr(StaffInitials^[Number]), Row, Column - (Length(StaffNames^[Number]) + 1), WorkPage);
end;

{ 1E54 }
procedure DrawStaffName(Number: Word; Row: Byte; Column: Word);
begin
  DrawText(Chr(StaffInitials^[Number]), Row, Column, WorkPage);
  DrawText(StaffNames^[Number], Row, Column + 2, WorkPage);
end;

{ 1EA6 }
procedure ShowClubStaff(Club: Word);
var
  Kind: ShortInt;
  Row, Number: Word;
begin
  with Clubs^[Club] do
  begin
    DrawScreen(ClubStaffScreen, WorkPage);
    DrawClubName(Club, 2, 34);
    Row := 4;
    for Kind := Manager_ to Chairman do
    begin
      Number := Staff[Kind];
      if Number <> 0 then
      begin
        DrawStaffRight(Number, Row, 53);
        DrawRight(NationNames[StaffNations^[Number]], Row + 1, 53, WorkPage);
        DrawStaffRating(Number, Row + 2, 53);
      end;
      Inc(Row, 4);
    end;
  end;
end;

{ 1F51 }
procedure DrawListedPlayer(Player, Row, Column: Word);
begin
  with Players^[Player] do
  begin
    if Player = 0 then
      Exit;
    DrawTextIn(NameColour(Player, Position), Chr(PlayerInitials^[Player]), Row, Column, WorkPage);
    DrawText(PlayerName(Player), Row, Column + 2, WorkPage);
    DrawTextIn(PositionColours[Position], Chr(PositionLetters[Position]), Row, Column + 14, WorkPage);
  end;
end;

{ 2261 }
procedure CountLeagueGame(Club, Week: Word);
var
  Goals: TNibbles;
  Opponent: Word;

  { 206F. The longest runs of a club and of its division. }
  procedure KeepRuns(Club: Word);

    { 2011 }
    procedure Keep(Games, Kind: Word);
    begin
      with Clubs^[Club] do
      begin
        GameState^.FormClubs[Division, Kind] := Club;
        GameState^.FormGames[Division, Kind] := Games;
      end;
    end;

  begin
    with ClubHistories^[Club] do
    begin
      if Wins[1] > Wins[0] then
        Wins[0] := Wins[1];
      if Defeats[1] > Defeats[0] then
        Defeats[0] := Defeats[1];
      if WithoutWin[1] > WithoutWin[0] then
        WithoutWin[0] := WithoutWin[1];
      if WithoutDefeat[1] > WithoutDefeat[0] then
        WithoutDefeat[0] := WithoutDefeat[1];
      with GameState^, Clubs^[Club] do
      begin
        if FormGames[Division, 1] < Wins[1] then
          Keep(Wins[1], 1);
        if FormGames[Division, 2] < Defeats[1] then
          Keep(Defeats[1], 2);
        if FormGames[Division, 3] < WithoutWin[1] then
          Keep(WithoutWin[1], 3);
        if FormGames[Division, 4] < WithoutDefeat[1] then
          Keep(WithoutDefeat[1], 4);
      end;
    end;
  end;

  { 219F. Where: 1 at home, 2 away. }
  procedure CountWin(Winner, Loser, WinnerWhere, LoserWhere: Word);
  begin
    Inc(ClubHistories^[Winner].Wins[1]);
    Inc(ClubHistories^[Winner].WithoutDefeat[1]);
    ClubHistories^[Winner].WithoutWin[1] := 0;
    ClubHistories^[Winner].Defeats[1] := 0;
    Inc(ClubHistories^[Loser].Defeats[1]);
    Inc(ClubHistories^[Loser].WithoutWin[1]);
    ClubHistories^[Loser].Wins[1] := 0;
    ClubHistories^[Loser].WithoutDefeat[1] := 0;
    Inc(TRowCounts(LeagueTable^[Winner]).Wins[WinnerWhere]);
    Inc(LeagueTable^[Winner].Points, PointsForWin);
    Inc(Clubs^[Winner].RecentPoints, 2);
    Inc(TRowCounts(LeagueTable^[Loser]).Losses[LoserWhere]);
  end;

begin
  UnpackNibbles(Results^[Club][Week], Goals);
  Opponent := Fixtures^[Club][Week].Opponent;
  Inc(LeagueTable^[Club].Played);
  Inc(LeagueTable^[Opponent].Played);
  Inc(LeagueTable^[Club].GoalsFor, Goals[0]);
  Inc(LeagueTable^[Opponent].GoalsAgainst, Goals[0]);
  Inc(LeagueTable^[Club].GoalsAgainst, Goals[1]);
  Inc(LeagueTable^[Opponent].GoalsFor, Goals[1]);
  if Goals[0] > Goals[1] then
    CountWin(Club, Opponent, 1, 2)
  else if Goals[0] = Goals[1] then
  begin
    Inc(ClubHistories^[Club].WithoutDefeat[1]);
    Inc(ClubHistories^[Opponent].WithoutDefeat[1]);
    Inc(ClubHistories^[Club].WithoutWin[1]);
    Inc(ClubHistories^[Opponent].WithoutWin[1]);
    ClubHistories^[Club].Defeats[1] := 0;
    ClubHistories^[Opponent].Defeats[1] := 0;
    ClubHistories^[Club].Wins[1] := 0;
    ClubHistories^[Opponent].Wins[1] := 0;
    Inc(LeagueTable^[Club].HomeDraws);
    Inc(LeagueTable^[Club].Points);
    Inc(Clubs^[Club].RecentPoints);
    Inc(LeagueTable^[Opponent].AwayDraws);
    Inc(LeagueTable^[Opponent].Points);
    Inc(Clubs^[Opponent].RecentPoints);
  end
  else
    CountWin(Opponent, Club, 2, 1);
  KeepRuns(Club);
  KeepRuns(Opponent);
end;

{ 2423. A win is always two points here. }
procedure CountGroupGame(Club, Week: Word);
var
  Goals: TNibbles;
  I, GuestPlace, HomePlace: Word;
begin
  UnpackNibbles(Results^[Club][Week], Goals);
  for I := 1 to 8 do
    if GroupClubs[I] = Club then
      HomePlace := I;
  for I := 1 to 8 do
    if Fixtures^[Club][Week].Opponent = GroupClubs[I] then
      GuestPlace := I;
  Inc(GroupTables^[HomePlace].Played);
  Inc(GroupTables^[GuestPlace].Played);
  Inc(GroupTables^[HomePlace].GoalsFor, Goals[0]);
  Inc(GroupTables^[GuestPlace].GoalsAgainst, Goals[0]);
  Inc(GroupTables^[HomePlace].GoalsAgainst, Goals[1]);
  Inc(GroupTables^[GuestPlace].GoalsFor, Goals[1]);
  if Goals[0] > Goals[1] then
  begin
    Inc(GroupTables^[HomePlace].HomeWins);
    Inc(GroupTables^[HomePlace].Points, 2);
    Inc(GroupTables^[GuestPlace].AwayLosses);
  end
  else if Goals[0] = Goals[1] then
  begin
    Inc(GroupTables^[HomePlace].HomeDraws);
    Inc(GroupTables^[HomePlace].Points);
    Inc(GroupTables^[GuestPlace].AwayDraws);
    Inc(GroupTables^[GuestPlace].Points);
  end
  else
  begin
    Inc(GroupTables^[HomePlace].HomeLosses);
    Inc(GroupTables^[GuestPlace].AwayWins);
    Inc(GroupTables^[GuestPlace].Points, 2);
  end;
end;

{ 25BB. Before the first table a club's place is taken from its first player's Nature. }
function Strength(Club: Word): Integer;
var
  Standing: Word;
begin
  with Clubs^[Club] do
  begin
    if Place = 0 then
      Standing := Players^[Squad[1]].Nature
    else
      Standing := Place;
    Strength := 177 - Rank + 16 - Standing;
  end;
end;

{ 261D }
function ClubTarget(Club: Word): Word;
begin
  with Clubs^[Club] do
    ClubTarget := 17 - Place + TargetBases[Division];
end;

{ 2660. A thousand for each thousand places. }
function GroundCosts(Club: Word): LongInt;
var
  Size: LongInt;
begin
  Size := GroundSizes[Club];
  GroundCosts := Size * 1000;
end;

{ 2695. How many come for the sake of a club. }
function FollowersOf(Club: Word): LongInt;
var
  Fans, Amount: LongInt;
  Weight: Word;
begin
  with Clubs^[Club], Fixtures^[Club][GameState^.Week] do
  begin
    Fans := Support[Club];
    if Competitive = 0 then
      Weight := 8
    else if Kind = 0 then
      Weight := 12
    else
      Weight := 15;
    Amount := CrowdFactors[Ord(Venue and $F <> 0), Min(11, Fans div 18)] * Fans * Weight * (31 - Place) div 30
      + Integer(RandomNumber(999));
    FollowersOf := Amount;
  end;
end;

{ 27AE. The crowd of the match, and the managers' share of the gate. }
procedure CountCrowd;
var
  Price: LongInt;
  Manager: Word;
begin
  with Fixtures^[MatchClubs[1]][GameState^.Week] do
  begin
    Crowd := FollowersOf(MatchClubs[1]) + FollowersOf(MatchClubs[0]);
    if Venue and $F = 1 then
    begin
      if GroundCosts(MatchClubs[1]) < Crowd then
        Crowd := GroundCosts(MatchClubs[1]) + 1 - Integer(RandomNumber(50));
    end
    else if NeutralCrowds[Ord(Kind in [3..4])] < Crowd div 1000 then
    begin
      Crowd := NeutralCrowds[Ord(Kind in [3..4])];
      Crowd := Crowd * 1000 - Integer(RandomNumber(500));
    end;
    for Manager := 1 to 2 do
      if (ManagerClubs[Manager] = MatchClubs[1]) or (ManagerClubs[Manager] = MatchClubs[0]) then
        with Managers^[Manager], ManagerLogs^[Manager][GameState^.Week] do
        begin
          Price := TicketPrices[Clubs^[MatchClubs[1]].Division];
          Inc(Price, TicketExtras[ShortInt(Kind)]);
          Gate := Crowd * Price div 2;
          Club := ManagerClubs[Manager];
          Thousands := Crowd div 1000;
          Rest := Crowd mod 1000;
        end;
  end;
end;

{ 29DC. Between seasons the grounds of the first three divisions grow. }
procedure GrowGrounds;
var
  Club: Word;
begin
  for Club := 1 to ClubCount do
    if not IsManaged(Club) then
      with Clubs^[Club] do
        if Division < 3 then
          if GroundTargets[Division] > GroundSizes[Club] then
            Inc(GroundSizes[Club], 5);
end;

{ 2D19. One week of building; Ins on the cash flow screen orders it. }
procedure StepGroundWork(Manager: Word);

  { 2A2F }
  procedure ShowNotice(var Screen);
  begin
    DrawScreen(Screen, WorkPage);
    TextColour := 15;
    DrawStaffName(GameState^.ManagerStaff[Manager], 25, 1);
    VisiblePage^ := WorkPage^;
  end;

  { 2AA3 }
  procedure OrderGround;
  var
    Thousands: LongInt;
    Most, Choice: Byte;
  begin
    with Managers^[Manager] do
    begin
      Thousands := 1;
      Most := 150 - GroundSizes[ManagerClubs[Manager]];
      Thousands := Most;
      while -Thousands * ThousandPlaces + AvailableMoney(Manager) < -OverdraftLimit(ManagerClubs[Manager]) do
        Dec(Thousands);
      Most := Thousands;
      Thousands := 1;
      repeat
        Choice := Thousands;
        DrawScreen(ExtendStadiumLine, WorkPage);
        DrawTextIn(11, MoneyText(Thousands * 1000), 25, 16, WorkPage);
        DrawText(MoneyText(Thousands * ThousandPlaces), 25, 42, WorkPage);
        VisiblePage^[25] := WorkPage^[25];
        ReadKey;
        if KeyCode = KeyUp then                         { up is more }
          KeyCode := KeyDown
        else if KeyCode = KeyDown then
          KeyCode := KeyUp;
        StepByteRound(Choice, Most);
        Thousands := Choice;
        if KeyCode = KeyEscape then
          Exit;
      until KeyCode = KeyEnter;
      ShowMessage('Ok...improvements will take a few months');
      GroundExtension := Thousands;
      Dec(Funds, Thousands * ThousandPlaces);
      Inc(GroundMaintenance, Thousands * ThousandPlaces);
      Inc(TotalOut, Thousands * ThousandPlaces);
      ExtensionWeeks := 29;
    end;
  end;

begin
  with Managers^[Manager], GameState^ do
    if ManagerClubs[Manager] <> 0 then
    begin
      SaveLine;
      if ExtensionWeeks > 0 then
      begin
        Dec(ExtensionWeeks);
        if ExtensionWeeks = 0 then
        begin
          ShowNotice(StadiumCompletedLine);
          WaitForKey([Chr(KeyEscape)]);
          Inc(GroundSizes[ManagerClubs[Manager]], GroundExtension);
          GroundExtension := 0;
        end
        else if KeyCode = KeyInsert then
          ShowMessage('Your stadium will be ready in ' + NumberString(ExtensionWeeks) + ' weeks');
      end
      else if KeyCode = KeyInsert then
        if not ReportIf(GroundSizes[ManagerClubs[Manager]] >= 150,
          'Your stadium is as big as it''s going to get!!') then
          if not ReportIf(AvailableMoney(Manager) - ThousandPlaces <= -OverdraftLimit(ManagerClubs[Manager]),
            'You don''t have enough money') then
            OrderGround;
      RestoreLine;
    end;
end;

{ 2E5A }
procedure ShowClubDetails(Club: Word; Mode: Byte);
var
  I: Word;
begin
  with Clubs^[Club] do
  begin
    DrawScreen(ClubDetailsScreen, WorkPage);
    for I := 1 to 3 do
      DrawTextIn(KitColours[Club, I], #2, 6, KitColumns[I], WorkPage);
    DrawClubRight(Club, 4, 53);
    DrawRight(NationNames[ClubNations^[Club]], 8, 53, WorkPage);
    DrawRight(DivisionNames[Division], 10, 53, WorkPage);
    DrawRight(NumberString(Place), 12, 53, WorkPage);
    DrawRight(NumberString(GroundCosts(Club)), 14, 53, WorkPage);
    DrawRight(RatingWords[SupportGrades[Min(11, Support[Club] div 18)]], 16, 53, WorkPage);
    DrawRight(NumberString(SquadCount), 18, 53, WorkPage);
    with GameState^ do
      if HidesMoney or ((Mode = 0) and not IsManaged(Club) and (JobOffers[1] <> Club) and (JobOffers[2] <> Club)) then
        Exit;
    DrawScreen(CashAvailableBox, WorkPage);
    TextColour := $70;
    if IsManaged(Club) then
      DrawMoney(Managers^[Byte(ManagerClubs[1] <> Club) + 1].Funds, 20, 54)
    else
      DrawMoney(StartingFunds(Club), 20, 54);
    DrawMoney(OverdraftLimit(Club), 22, 54);
  end;
end;

{ 3068 }
procedure NextClubView;
begin
  KeyCode := KeyDown;
  StepByteRound(ClubView, 3);
end;

{ 307E. Always divided by eleven. }
procedure AverageTeam(Club: Word);
var
  I: Word;
begin
  with Clubs^[Club] do
  begin
    TeamConfidence := 0;
    TeamFitness := 0;
    TeamHardness := 0;
    TeamEnergy := 0;
    for I := 1 to 11 do
      if not CannotPlay(Squad[I]) then
        with PlayerRecords^[Squad[I]] do
        begin
          Inc(TeamConfidence, Min(Confidence, 32));
          if Energy > 0 then
            Inc(TeamFitness, Fitness);
          Inc(TeamHardness, Hardness(Squad[I]));
          Inc(TeamEnergy, Energy);
        end;
    TeamConfidence := TeamConfidence div 11;
    TeamFitness := TeamFitness div 11;
    TeamHardness := TeamHardness div 11;
    TeamEnergy := TeamEnergy div 11;
    if TeamConfidence < 1 then
      TeamConfidence := 1;
  end;
end;

{ 317F. A bar for each line, and what the eleven would cost. }
procedure ShowTeamStrength(Club: Word);
var
  I: Word;
  Value: LongInt;
begin
  AddUpTeam(Club, 1, False);
  for I := 1 to 3 do
    LineStrengths[I, 1] := LineStrengths[I, 1] shr 2;
  for I := 0 to 3 do
  begin
    if LineStrengths[I, 1] > 256 then
      LineStrengths[I, 1] := 256;
    Highlight(I + 9, 39, LineStrengths[I, 1] shr 4);
  end;
  Value := 0;
  for I := 1 to 11 do
    with Clubs^[Club] do
      if Squad[I] <> 0 then
        if Players^[Squad[I]].Age > 17 then
          Inc(Value, PriceOf(Squad[I]));
  TextColour := $70;
  DrawMoney(Value, 14, 54);
end;

{ 3283 }
procedure ShowTeamView(Club: Word);
var
  I: Word;
begin
  with Clubs^[Club] do
  begin
    ClubView := 3;
    DrawScreen(TeamViewScreen, WorkPage);
    DrawClubName(Club, 1, 23);
    for I := 1 to 8 do
      DrawRight(TacticsWords[I, Ord(BitSet(I, Tactics))], I + 15, 53, WorkPage);
    DrawRight(FormationText(Club), 2, 53, WorkPage);
    AverageTeam(Club);
    DrawRight(RatingWords[ConfidenceGrades[TeamConfidence]], 4, 53, WorkPage);
    DrawRight(RatingWords[FitnessGrades[TeamFitness]], 5, 53, WorkPage);
    DrawRight(RatingWords[EnergyGrades[TeamEnergy]], 6, 53, WorkPage);
    DrawRight(RatingWords[HardnessGrades[TeamHardness]], 7, 53, WorkPage);
    ShowTeamStrength(Club);
  end;
end;

{ 33BA }
procedure DrawClubView(Club: Word; Mode: Byte);
begin
  DrawScreen(ClubKeysLine, WorkPage);
  DrawScreen(EscapeExitsLabel, WorkPage);
  if ClubView = 1 then
    ShowClubDetails(Club, Mode)
  else if ClubView = 2 then
    ShowClubStaff(Club)
  else if ClubView = 3 then
    ShowTeamView(Club);
end;

{ 3411 }
procedure PayCupPrize(Manager, Week: Word; Cup: Byte);
var
  Prize: LongInt;
begin
  if (ManagerClubs[Manager] = 0) or (Fixtures^[ManagerClubs[Manager]][Week].Opponent = 0)
    or (Fixtures^[ManagerClubs[Manager]][Week].Kind <> Cup) then
    Exit;
  Prize := CupPrizes[ShortInt(Fixtures^[ManagerClubs[Manager]][Week].Kind)];
  Prize := Prize * 1000;
  Inc(Managers^[Manager].PrizeMoney, Prize);
end;

{ 34DB }
function StartingFunds(Club: Word): LongInt;
var
  Value: LongInt;
begin
  Value := World.Staff^[Clubs^[Club].Staff[Chairman]].Ability;
  Value := Value * 2;
  Inc(Value, Support[Club] + Strength(Club));
  StartingFunds := Value * 800;
end;

{ 3555 }
function ClubValue(Club: Word): LongInt;
var
  Value: LongInt;
begin
  Value := (World.Staff^[Clubs^[Club].Staff[Chairman]].Ability + Strength(Club)) div 2;
  ClubValue := Value * 10000;
end;

{ 35AE }
function OverdraftLimit(Club: Word): LongInt;
begin
  OverdraftLimit := ClubValue(Club) * 2;
end;

{ 35D3. Funds with the transfers of the week. }
function AvailableMoney(Manager: Word): LongInt;
begin
  with Managers^[Manager] do
  begin
    AvailableMoney := Funds - PlayersBought - Contracts + PlayersSold;
  end;
end;

{ 3615 }
function IsOverdrawn(Manager: Word): Boolean;
begin
  IsOverdrawn := (ManagerClubs[Manager] <> 0) and (AvailableMoney(Manager) < 0)
    and (Abs(AvailableMoney(Manager)) > OverdraftLimit(ManagerClubs[Manager]));
end;

{ 36EA. Everybody with a contract goes on the transfer list. }
procedure SettleDebt(Manager: Word);
var
  Count: Word;
  Line: TLine;

  { 3674 }
  procedure ListAll(var Squad: TSquad);
  var
    I: Word;
  begin
    for I := 1 to 20 do
      if Squad[I] <> 0 then
        if Players^[Squad[I]].Age > 17 then
          with PlayerRecords^[Squad[I]] do
            if (ContractWeeks > 0) and (ContractStatus <> Listed) then
            begin
              ContractStatus := Listed;
              Inc(Count);
            end;
  end;

begin
  Count := 0;
  ListAll(Clubs^[ManagerClubs[Manager]].Squad);
  ListAll(GameState^.SecondSquad[Manager]);
  if Count = 0 then
    Exit;
  MoveBytes(VisiblePage^[25], Line, SizeOf(Line));
  DrawScreen(SquadListedLine, WorkPage);
  DrawClubName(ManagerClubs[Manager], 25, 1);
  MoveBytes(WorkPage^[25], VisiblePage^[25], 160);
  WaitForKey([Chr(KeyEscape)]);
  MoveBytes(Line, VisiblePage^[25], SizeOf(Line));
end;

{ 37D5 }
function IsMoneyRefused(Manager: Word; Price: LongInt): Boolean;
begin
  IsMoneyRefused := ReportIf(AvailableMoney(Manager) - Price < -OverdraftLimit(ManagerClubs[Manager]) - 20000,
    'Your chairman won''t release the money');
end;

{ 382A }
function DirectorsGift(Club: Word): LongInt;
begin
  DirectorsGift := ClubValue(Club) div 4;
end;

{ 384F }
procedure ShowCashflow;
begin
  with GameState^ do
  if ManagerClubs[ActiveManager] <> 0 then
  begin
  DrawScreen(CashFlowScreen, WorkPage);
  DrawClubName(ManagerClubs[ActiveManager], 2, 21);
  with Managers^[ActiveManager] do
  begin
    TextColour := $70;
    DrawMoney(GateShown, 6, 38);
    DrawMoney(PrizeMoneyShown, 8, 38);
    DrawMoney(TVCoverage, 10, 38);
    DrawMoney(RadioCoverage, 12, 38);
    DrawMoney(PlayersSoldShown, 14, 38);
    DrawMoney(Sponsorship, 16, 38);
    DrawMoney(HandOut, 18, 38);
    DrawMoney(TotalIn, 20, 38);
    TextColour := $40;
    DrawMoney(PlayerSalaries, 4, 79);
    DrawMoney(WinBonuses, 6, 79);
    DrawMoney(StaffSalaries, 8, 79);
    DrawMoney(GroundMaintenance, 10, 79);
    DrawMoney(PlayersBoughtShown, 12, 79);
    DrawMoney(ContractsShown, 14, 79);
    DrawMoney(Interest, 16, 79);
    DrawMoney(Sundries, 18, 79);
    DrawMoney(TotalOut, 20, 79);
    TextColour := $50;
    DrawMoney(OverdraftLimit(ManagerClubs[ActiveManager]), 23, 79);
    DrawMoney(Funds, 23, 38);
    VisiblePage^ := WorkPage^;
    ReadKey;
    StepGroundWork(ActiveManager);
  end;
  end;
end;

{ 3A62. The next week blinks. }
procedure DrawWeekDate(Week, Row, Column: Word);
begin
  DrawTextIn(WeekColours[Ord(WeekKinds[Week] = 0)] + Byte(GameState^.Week + 1 = Week) * 128,
    MonthNames[WeekMonths[Week]], Row, Column - 4, WorkPage);
  if WeekDays[Week] <> 0 then
    DrawText(NumberString(WeekDays[Week]), Row, Column, WorkPage);
end;

{ 3AF9. Late rounds of the cups are on neutral ground. }
procedure SetGame(ClubA, ClubB, Week, Cup, Mark: Byte);
var
  Neutral: Boolean;
begin
  Neutral := ((Cup = 3) and (Week > 25)) or ((Cup = 4) and (Week > 41)) or ((Cup = 6) and (Week = 57))
    or ((Cup = 7) and (Week = 48));
  with Fixtures^[ClubA][Week] do
  begin
    Opponent := ClubB;
    Kind := Cup;
    Venue := HomeMarks[Ord(Neutral)] + Mark shl 4;
  end;
  with Fixtures^[ClubB][Week] do
  begin
    Opponent := ClubA;
    Kind := Cup;
    Venue := AwayMarks[Ord(Neutral)] + Mark shl 4;
  end;
end;

{ 3BE2. Six pairs of groups of eight clubs change places. }
procedure ShuffleGroups;
var
  I, Way: Word;
begin
  Way := RandomNumber(3);
  for I := 1 to 6 do
    SwapBytes(ClubOrder[ShuffleFrom[Way, I]], ClubOrder[ShuffleTo[Way, I]], 8);
end;

{ 3C45 }
function AcceptsFriendly(ClubA, ClubB, Week: Word): Boolean;
var
  Unused: Word;
begin
  AcceptsFriendly := False;
  if not GameState^.Options[3] then
    Exit;
  SaveLine;
  DrawScreen(FriendlyArrangedLine, WorkPage);
  DrawClubRight(ClubA, 25, 49);
  DrawClubName(ClubB, 25, 53);
  DrawWeekDate(Week, 25, 29);
  MoveBytes(WorkPage^[25], VisiblePage^[25], 160);
  WaitForKey([Chr(KeyEscape)]);
  RestoreLine;
  AcceptsFriendly := True;
end;

{ 3CCD. One round of friendlies for the clubs without a game. }
procedure ArrangeFriendlies(Week: Word);
var
  A, B, Group, Round, ClubA, ClubB: Word;
  Order: TClubBytes;
begin
  MoveBytes(ClubOrder, Order, SizeOf(Order));
  for A := 1 to ClubCount do
    ClubOrder[Clubs^[Order[A]].Rank] := Order[A];
  ShuffleGroups;
  Round := RandomNumber(30);
  for A := 1 to 16 do
    for B := 1 to 16 do
      if (Meetings[A, B] <> 0) and (Meetings[A, B] = Round) then
        for Group := 1 to 11 do
        begin
          ClubA := ClubOrder[GroupStarts[Group] + A];
          ClubB := ClubOrder[GroupStarts[Group] + B];
          if ((Clubs^[ClubA].Division < 5) or (Clubs^[ClubB].Division < 5)) and (Fixtures^[ClubA][Week].Opponent = 0)
            and (Fixtures^[ClubB][Week].Opponent = 0)
            and ((not IsManaged(ClubA) and not IsManaged(ClubB)) or AcceptsFriendly(ClubA, ClubB, Week)) then
            SetGame(ClubA, ClubB, Week, 2, 0);
        end;
  MoveBytes(Order, ClubOrder, SizeOf(ClubOrder));
end;

{ 3F79. Four weeks of friendlies by rank, then thirty rounds in each of the five divisions. }
procedure SetUpLeague;
var
  A, B, Group, Unused: Word;

  { 3E6F }
  procedure SetUpFriendlies;
  var
    A, B, Group, Week: Word;
    Order: TClubBytes;
  begin
    MoveBytes(ClubOrder, Order, SizeOf(Order));
    for A := 1 to ClubCount do
      ClubOrder[Clubs^[Order[A]].Rank] := Order[A];
    ShuffleGroups;
    Week := 0;
    while Week < 4 do
    begin
      Inc(Week);
      for A := 1 to 16 do
        for B := 1 to 16 do
          if (Meetings[A, B] <> 0) and (Meetings[A, B] = FriendlyRounds[Week]) then
            for Group := 1 to 11 do
              SetGame(ClubOrder[GroupStarts[Group] + A], ClubOrder[GroupStarts[Group] + B], Week, 1, 0);
    end;
    MoveBytes(Order, ClubOrder, SizeOf(ClubOrder));
  end;

begin
  SetUpFriendlies;
  for A := 1 to 16 do
    for B := 1 to 16 do
      if Meetings[A, B] <> 0 then
        for Group := 1 to 5 do
          SetGame(ClubOrder[GroupStarts[Group] + A], ClubOrder[GroupStarts[Group] + B], LeagueWeeks[Meetings[A,
            B]], 0, 0);
  for A := 1 to 2 do
    if ManagerClubs[A] <> 0 then
      Clubs^[ManagerClubs[A]].Marked := 1;
end;

{ 403F }
function IsFreeWeek(Club, Week: Word): Boolean;
begin
  IsFreeWeek := (Week = WeekCount) or (Fixtures^[Club][Week].Opponent = 0);
end;

{ 4079. A club and its next opponent; the managers' own games stay marked. }
procedure ToggleMarked(Club: Word);
var
  Rival: Word;
begin
  with GameState^ do
  begin
    if IsFreeWeek(Club, Week + 1) then
      Exit;
    Rival := Fixtures^[Club][Week + 1].Opponent;
    if (Club in [ManagerClubs[1], ManagerClubs[2]]) or (Rival in [ManagerClubs[1], ManagerClubs[2]]) then
      Exit;
    Clubs^[Club].Marked := Ord(Clubs^[Club].Marked = 0);
    with Clubs^[Rival] do
      Marked := Ord(Marked = 0);
  end;
end;

{ 417A. Each game of the week once, by a club that is not away: in Entrants. }
procedure ListGames(Week: Word);
var
  Done: array[1..ClubCount] of Byte;
  I: Word;
begin
  TransferCount := 0;
  FillBytes(Done, SizeOf(Done), 0);
  for I := 1 to ClubCount do
    with Fixtures^[ClubOrder[I]][Week] do
      if (Opponent <> 0) and (Venue and $F <> 0) and (Done[ClubOrder[I]] = 0) then
      begin
        Done[ClubOrder[I]] := 1;
        Done[Opponent] := 1;
        Inc(TransferCount);
        Entrants[TransferCount] := ClubOrder[I];
      end;
end;

{ 4237 }
procedure ShowWeekFixtures(Week: Word);
var
  Line: Byte;
  I, Row, Top, Place: Word;
begin
  if (Week + 1) > WeekCount then
    Exit;
  if WeekKinds[Week] = 0 then
    PrepareResults(Week)
  else
    ListGames(Week);
  if TransferCount = 0 then
    Exit;
  Top := 1;
  Line := 1;
  repeat
    DrawScreen(WeekFixturesScreen, WorkPage);
    DrawScreen(GameNameBox, WorkPage);
    DrawRightIn(11, NumberString(Week), 2, 24, WorkPage);
    Row := 6;
    Place := Line + Top - 1;
    for I := Top to Top + 15 do
      if I <= TransferCount then
      begin
        DrawRightIn(5, NumberString(I), Row, 17, WorkPage);
        with Fixtures^[Entrants[I]][Week] do
        begin
          if Clubs^[Entrants[I]].Marked <> 0 then
            DrawTextIn(14, Tick, Row, 19, WorkPage);
          DrawGame(Entrants[I], Week, Row, 39);
          DrawTextIn(5, CompetitionText(Kind, Week), Row, 62, WorkPage);
        end;
        Inc(Row);
      end;
    DrawScreen(WatchLabel, WorkPage);
    Highlight(Line + 5, 19, 1);
    ShowMoreMarks(Place, 1, TransferCount, 23, 22);
    VisiblePage^ := WorkPage^;
    ReadKey;
    case KeyCode of
      KeyEnter: ToggleMarked(Entrants[Place]);
    else
      ScrollList(Line, Top, 16, TransferCount);
    end;
  until KeyCode = KeyEscape;
end;

{ 443C }
function PlayerName(Player: Word): String10;
var
  T: String10;
  First, Next: Word;
begin
  First := PlayerNameOffsets^[Player];
  Next := PlayerNameOffsets^[Player + 1];
  MoveBytes(PByteArray(PlayerNamePool)^[First], T[1], Next - First);
  T[0] := Chr(Next - First);
  PlayerName := T;
end;

{ 449D }
procedure AddToList(Number: Word);
begin
  if TransferCount < 400 then
  begin
    Inc(TransferCount);
    TransferList[TransferCount] := Number;
  end;
end;

{ 45F4 }
procedure FindTopScorers(var First: Word);
var
  I, Unused: Word;

  { 44BD. Most goals first. }
  procedure Sort(First, Last: Word);
  var
    I, J, Kept, Middle: Word;
  begin
    I := First;
    J := Last;
    Middle := PlayerRecords^[TransferList[(First + Last) shr 1]].SeasonGoals;
    repeat
      while PlayerRecords^[TransferList[I]].SeasonGoals > Middle do
        Inc(I);
      while PlayerRecords^[TransferList[J]].SeasonGoals < Middle do
        Dec(J);
      if I <= J then
      begin
        Kept := TransferList[I];
        TransferList[I] := TransferList[J];
        TransferList[J] := Kept;
        Inc(I);
        Dec(J);
      end;
    until I > J;
    if First < J then
      Sort(First, J);
    if I < Last then
      Sort(I, Last);
  end;

  { 459B }
  procedure ListOutfield(var Squad: TSquad);
  var
    I: Word;
  begin
    for I := 1 to 20 do
      if Squad[I] <> 0 then
        if not (Players^[Squad[I]].OwnPosition = 0) then
          AddToList(Squad[I]);
  end;

begin
  TransferCount := 0;
  for I := First to First + 15 do
  begin
    ListOutfield(Clubs^[ClubOrder[I]].Squad);
    if ClubOrder[I] = ManagerClubs[1] then
    begin
      with GameState^ do
        ListOutfield(SecondSquad[1])
    end
    else if ClubOrder[I] = ManagerClubs[2] then
      with GameState^ do
        ListOutfield(SecondSquad[2]);
  end;
  Sort(1, TransferCount);
  MoveBytes(TransferList, TopScorers[Clubs^[ClubOrder[First]].Division, 1], 40);
  Inc(First, 16);
end;

{ 46B9. In a real match one of them is for the goalkeeper only. }
function ReplacementsLeft(Side: ShortInt): Word;
begin
  ReplacementsLeft := SubstitutesLeft[Side] + Competitive - KeeperReplaced[Side];
end;

{ 46EC. Bars for 22 skills: Skill in the shape of position and Nature. }
procedure DrawPlayerRecord(Player: Word);
var
  Size, Part, I: Word;
begin
  DrawScreen(PlayerSkillsScreen, WorkPage);
  if Player = 0 then
    Exit;
  with Players^[Player] do
  begin
    TextColour := $70;
    Size := Skill;
    Inc(Size);
    for I := 1 to 22 do
    begin
      Part := SkillShapes[Nature, SkillsByPosition[OwnPosition, I]];
      Part := (Part * Size) shr 8;
      FillColour(WorkPage^[I + 1, 22], Lo(TextColour), Part);
    end;
  end;
end;

{ 479C }
function WageOf(Step: Word): LongInt;
begin
  WageOf := MoneySteps[Step] * 2;
end;

{ 47BD. Falls by a sixteenth for each year after 28, or 31 for a goalkeeper. }
function PriceOf(Player: Word): LongInt;
var
  Unused, Value: LongInt;
  Sixteenths: Word;
begin
  with Players^[Player], PlayerRecords^[Player] do
  begin
    if PriceAges[Ord(OwnPosition = 0)] < Age then
      Sixteenths := Max(16 - (Age - PriceAges[Ord(OwnPosition = 0)]), 0)
    else
      Sixteenths := 16;
    Value := Skill;
    Inc(Value, DivisionValues[Clubs^[Club].Division]);
    if Value < 0 then
      Value := 0;
    with Clubs^[Club] do
      if (OwnPosition <> 0) and (Age <= PeakAge + 2) then
        Inc(Value, CareerGoals div 10);
    Value := Min(256, Value * Sixteenths div 16);
    Value := MoneySteps[Value];
    Value := Value * 1000;
    PriceOf := Value;
  end;
end;

{ 4937 }
function SkillGuess(Player: Word): Byte;
var
  Value: Integer;
begin
  with Players^[Player] do
  begin
    Value := Skill + -Integer(RandomNumber(6)) + Integer(RandomNumber(6));
    if Value > 255 then
      Value := 255
    else if Value < 4 then
      Value := 4;
    SkillGuess := Value;
  end;
end;

{ 4997 }
function CoachingBonus(Club: Word): Word;
begin
  with Clubs^[Club] do
    CoachingBonus := World.Staff^[Staff[Manager_]].Ability shr 5 + 16 + World.Staff^[Staff[Assistant]].Ability shr 4;
end;

{ 49EF. Of a club's manager and assistant. }
procedure ChangeStaffRatings(Club: Word; Change: Integer);
var
  Value: Integer;
  Kind: ShortInt;
begin
  with Clubs^[Club] do
    for Kind := Manager_ to Assistant do
      if Staff[Kind] <> 0 then
        with World.Staff^[Staff[Kind]] do
        begin
          Value := Ability;
          Inc(Value, Change);
          if Value < 1 then
            Value := 1
          else if Value > 176 then
            Value := 176;
          Ability := Value;
        end;
end;

{ 4A7C }
procedure RaiseRating(Club, Gain: Word);
begin
  with Clubs^[Club] do
  begin
    Inc(RecentPoints, Gain);
    Inc(Rating, Gain);
    ChangeStaffRatings(Club, Gain);
  end;
end;

{ 4AAA. 0..256: skill, energy and confidence, half of it out of position. An over-confident outfield player
  gains nothing from it; a goalkeeper gains 16, or with Strict loses a part. }
function PlayerStrength(Player: Word; Strict: Boolean): Word;
var
  Value, Unused: Integer;
begin
  with Players^[Player], PlayerRecords^[Player] do
  begin
    if CannotPlay(Player) then
    begin
      PlayerStrength := 0;
      Exit;
    end;
    Value := -62 + Skill + Energy;
    if Confidence < 32 then
      Inc(Value, Confidence)
    else if Strict and (OwnPosition = 0) then
      Dec(Value, Value div ConfidentLosses[Ord(OwnPosition = 0)])
    else if OwnPosition = 0 then
      Inc(Value, 16);
    if Value < 0 then
      Value := 0
    else if Value > 256 then
      Value := 256;
    if IsOutOfPosition(Player) then
      Value := Value div 2;
    PlayerStrength := Value;
  end;
end;

{ 4BAA }
procedure DrawStrength(Player, Row, Column: Word);
var
  Grade: Word;
begin
  Grade := PlayerStrength(Player, True) shr 4;
  if Grade > 16 then
    Grade := 16;
  if (Grade = 0) and CannotPlay(Player) then
    DrawText('Can''t play', Row, Column, WorkPage)
  else if Players^[Player].Age < 18 then
    DrawText('too young to tell', Row, Column, WorkPage)
  else
  begin
    DrawText(RatingWords[StrengthGrades[Grade]], Row, Column, WorkPage);
    FillColour(WorkPage^[Row, Column], $70, Grade);
  end;
end;

{ 4C6C }
procedure DrawPerformance(Value: Integer; Row, Column: Word);
var
  Grade: Word;
begin
  if Value < -50 then
    Grade := 1
  else if Value < 0 then
    Grade := 2
  else if Value < 20 then
    Grade := 3
  else if Value < 40 then
    Grade := 4
  else if Value < 80 then
    Grade := 5
  else if Value < 150 then
    Grade := 6
  else if Value < 300 then
    Grade := 7
  else
    Grade := 8;
  DrawTextIn(6, RatingWords[PerformanceGrades[Grade]], Row, Column, WorkPage);
  FillColour(WorkPage^[Row, Column], $70, Grade);
end;

{ 4D22. Inches. The difference between players comes from the letters of the surnames: the player's number
  is used as a place in their pool. }
function HeightOf(Player: Word): Word;
begin
  with Players^[Player] do
    HeightOf := Heights[OwnPosition] + PByteArray(PlayerNamePool)^[Player] mod 6;
end;

{ 4D6C. A youth is softer by three for each year under 18. }
function Hardness(Player: Word): Byte;
var
  Value: Integer;
begin
  with Players^[Player] do
  begin
    if Age < 18 then
    begin
      Value := Nature - 1;
      Dec(Value, (18 - Age) * 3);
      Hardness := Max(Value, 0);
    end
    else
      Hardness := Nature - Byte(Odd(PeakSkill));
  end;
end;

{ 4DE1. By the player's number and position. }
function IsRightFooted(Player: Word): Boolean;
begin
  with Players^[Player] do
    IsRightFooted := Boolean(RightFeet[FootKinds[Player mod 3], OwnPosition]);
end;

{ 4E1F. 0..7; half of it under 21. A negative difference gives a very large number, as in the original. }
function Leadership(Player: Word): Word;
var
  Value: Integer;
begin
  with Players^[Player] do
  begin
    Value := (PeakSkill - Nature) mod 8;
    if Age < 21 then
      Value := Value shr 1;
    Leadership := Value;
  end;
end;

{ 4E65. Outfield players mind the wrong side only, goalkeepers and goal everything. }
function IsOutOfPosition(Player: Word): Boolean;
begin
  with Players^[Player] do
    IsOutOfPosition := (IsRightFooted(Player) and (Position in [3, 7, 10]))
      or (not IsRightFooted(Player) and (Position in [4, 8, 11]))
      or ((Position = 0) and (OwnPosition <> 0)) or ((OwnPosition = 0) and (Position <> 0));
end;

{ 4EE9 }
function CannotPlay(Player: Word): Boolean;
begin
  with PlayerRecords^[Player] do
  begin
    CannotPlay := (Player = 0) or (Energy < 1) or BitSet(Suspended, Flags) or BitSet(SentOff, Flags)
      or BitSet(Away, Flags) or BitSet(Substituted, Flags);
  end;
end;

{ 4F6B. The slot of the reserve who suits Position best, or 0. The wrong foot halves it. }
function BestReserve(var Squad: TSquad; Last, Position: Word): Word;
var
  Best, I, BestValue, Value, Side: Word;
begin
  Best := 0;
  BestValue := 0;
  Side := Pos(Chr(Position), SidedPositions);
  for I := 12 to Last do
    if not CannotPlay(Squad[I]) then
    begin
      Value := PositionSuits[Position, Players^[Squad[I]].OwnPosition];
      if Side > 0 then
        if (Side > 3) <> IsRightFooted(Squad[I]) then
          Value := Value shr 1;
      if Value > BestValue then
      begin
        Best := I;
        BestValue := Value;
      end;
    end;
  BestReserve := Best;
end;

{ 504B. The four lines of a team; wide players count half in two of them. }
procedure AddUpTeam(Club, Side: Word; AtHome: Boolean);
var
  I, Bonus, Value: Word;
begin
  with Clubs^[Club] do
  begin
    Bonus := CoachingBonus(Club);
    for I := 0 to 3 do
      LineStrengths[I, Side] := 0;
    for I := 1 to 11 do
      if Squad[I] <> 0 then
        with Players^[Squad[I]] do
        begin
          Value := PlayerStrength(Squad[I], False);
          if Value <> 0 then
            Inc(Value, Bonus);
          if PositionLines[Position] < 4 then
            Inc(LineStrengths[PositionLines[Position], Side], Value)
          else
          begin
            Value := Value shr 1;
            Inc(LineStrengths[PositionLines[Position] - 3, Side], Value);
            Inc(LineStrengths[PositionLines[Position] - 2, Side], Value);
          end;
        end;
    if AtHome then
      for I := 0 to 3 do
        Inc(LineStrengths[I, Side], LineStrengths[I, Side] div HomeParts[Ord(Division = 0)]);
  end;
end;

{ 51E4. Full skill for four years from the peak age, less before and after. }
procedure MoveSkill(Player: Word);
var
  Sixteenths, Peak: Word;
begin
  with Players^[Player] do
    if (Age >= PeakAge) and (Age <= PeakAge + 3) then
      Skill := PeakSkill
    else
    begin
      Peak := PeakSkill;
      if Age > PeakAge + 3 then
        Sixteenths := 16 - Min(15, Age - (PeakAge + 3))
      else
        Sixteenths := 16 - Min(15, (PeakAge - Age) shr 1);
      Skill := Peak * Sixteenths shr 4;
    end;
end;

{ 52BB }
procedure SetPeakAge(Player: Word);
begin
  with Players^[Player] do
  begin
    PeakAge := PeakAges[Ord(OwnPosition = 0)] + Integer(RandomNumber(3)) - Integer(RandomNumber(3));
    while PeakAge + 6 < Age do
      Inc(PeakAge);
  end;
end;

{ 5326 }
procedure GiveSafeOrders(Player: Word);
begin
  with PlayerRecords^[Player] do
  begin
    SetBit(8, Orders);
    ClearBit(4, Orders);
  end;
end;

{ 535B }
procedure SetPlayerInstructions(Player: Word);
begin
  with PlayerRecords^[Player], Players^[Player] do
  begin
    if Hardness(Player) < 4 then
      GiveSafeOrders(Player);
    if Position in [0..1, 3..4] then
    begin
      SetBit(5, Orders);
      SetBit(1, Orders);
    end
    else if Position = 2 then
    begin
      SetBit(5, Orders);
      SetBit(6, Orders);
      SetBit(2, Orders);
    end;
  end;
end;

{ 5406 }
procedure RestPlayer(Player: Word);
begin
  with Players^[Player] do
  begin
    with PlayerRecords^[Player] do
    begin
      if Age > PeakAge + 4 then
        Fitness := RandomNumber(25)
      else
        Fitness := RandomNumber(32);
      Energy := Fitness;
      Injury := 0;
    end;
  end;
end;

{ 5476. Games and goals of the years before the game began; the player's number is the random seed. }
procedure MakeUpCareer(Player: Word);
var
  Year: Word;
  Goals: Integer;
begin
  with Players^[Player], PlayerRecords^[Player] do
  begin
    StudioSeedPtr^ := Player;
    CareerGames := 0;
    CareerGoals := 0;
    for Year := 20 to Age do
      if CoinFlip then
        Inc(CareerGames, RandomNumber(32));
    if CareerGames > 0 then
      if OwnPosition = 0 then
        CareerGoals := CareerGames + Integer(RandomNumber(CareerGames)) - Integer(RandomNumber(CareerGames shr 1))
      else
      begin
        Goals := CareerGames div GamesPerGoal[OwnPosition];
        Goals := Integer(RandomNumber(Goals)) + Goals - Integer(RandomNumber(Goals div 2));
        if Goals > 0 then
          CareerGoals := Goals;
      end;
  end;
end;

{ 5594. Part of Whole with two decimals, not a percentage: 1.50 for three goals in two games. }
function PercentString(Part, Whole: LongInt): String10;
var
  Value: LongInt;
  T: String10;
begin
  if Part = 0 then
    Value := 0
  else
    Value := Part * 100 div Max(Whole, 1);
  Str(Value mod 100:2, T);
  if T[1] = ' ' then
    T[1] := '0';
  PercentString := NumberString(Value div 100) + '.' + T;
end;

{ 5647. The league file gives age and peak skill; the rest is drawn, with the player's number as the seed. }
procedure SetUpSquad(ClubNo: Word);
var
  I: Word;
begin
  with Clubs^[ClubNo] do
    for I := 1 to SquadCount do
      with Players^[Squad[I]] do
      begin
        StudioSeedPtr^ := Squad[I];
        Club := ClubNo;
        if I < 14 then
          OwnPosition := FormationPositions[ClubFormations[Club], I]
        else
          OwnPosition := FormationPositions[ClubFormations[Club], BenchPlaces[I]];
        Position := OwnPosition;
        Nature := RandomNumber(16);
        if Age = 0 then
          Age := TypicalAges[Ord(OwnPosition = 0)] - RandomNumber(7) + RandomNumber(7);
        SetPeakAge(Squad[I]);
        if ResetSkills <> 0 then
          PeakSkill := 176 - Rank + 80;
        MoveSkill(Squad[I]);
        PlayerRecords^[Squad[I]].Wage := Skill;
        PlayerRecords^[Squad[I]].Confidence := RandomNumber(32);
        if OneIn(SquadCount) then
          PlayerRecords^[Squad[I]].ContractStatus := Listed
        else
          SetContract(Squad[I]);
        Dec(PlayerRecords^[Squad[I]].ContractWeeks, RandomNumber(57));
        if Skill > StarSkill then
          SetBit(International, PlayerRecords^[Squad[I]].Flags);
        SetPlayerInstructions(Squad[I]);
        RestPlayer(Squad[I]);
        MakeUpCareer(Squad[I]);
      end;
end;

{ 59A1. 0..13, or 255. }
function ChoosePosition(Limited: Boolean): Byte;
var
  I, Count: Word;

  { 58B6 }
  procedure CountTrialists(var Squad: TSquad);
  var
    I: Word;
  begin
    for I := 1 to 20 do
      if Squad[I] <> 0 then
        if PlayerRecords^[Squad[I]].ContractStatus = Trialist then
          Inc(Count);
  end;

  { 5902 }
  function HasEnoughTrialists: Boolean;
  begin
    with GameState^ do
    begin
      Count := 0;
      CountTrialists(Clubs^[ManagerClubs[ActiveManager]].Squad);
      CountTrialists(SecondSquad[ActiveManager]);
      HasEnoughTrialists := Count >= 11;
    end;
  end;

begin
  ChoosePosition := 255;
  if ReportIf(Limited and HasEnoughTrialists, 'Your chairman thinks you have enough trialists') then
    Exit;
  DrawScreen(BlankBottomLine, WorkPage);
  repeat
    DrawScreen(TrialPositionScreen, WorkPage);
    for I := 0 to 13 do
      DrawTextIn(PositionColours[I], PositionNames[I], I + 5, 60, WorkPage);
    Highlight(TrialistLine + 5 - 1, 59, 20);
    VisiblePage^ := WorkPage^;
    ReadKey;
    StepByteRound(TrialistLine, 14);
    if KeyCode = KeyEscape then
      Exit;
  until KeyCode = KeyEnter;
  ChoosePosition := TrialistLine - 1;
end;

{ 5A7D }
function FreeTrialist: Word;
var
  Player: Word;
begin
  Player := RandomNumber(400);
  Inc(Player, LastYouth);
  while Players^[Player].Club <> 0 do
  begin
    Inc(Player);
    if Player > PlayerCount then
      Player := LastYouth + 1;
  end;
  FreeTrialist := Player;
end;

{ 5ABF. A free number, with its name, of one of the feeder clubs, or any. }
function FreePlayer(Club: Word): Word;
var
  J, I, Before: Word;
begin
  with Clubs^[Club] do
  begin
    for I := 1 to 3 do
    begin
      Before := 0;
      Before := (Feeders[I] - 1) * 20 + Before;
      for J := 1 to 20 do
        if Players^[J + Before].Club = 0 then
        begin
          FreePlayer := J + Before;
          Exit;
        end;
    end;
    I := RandomNumber(LastYouth) - 1;
    while Players^[I].Club <> 0 do
    begin
      Inc(I);
      if I > LastYouth then
        I := 1;
    end;
    FreePlayer := I;
  end;
end;

{ 5B70 }
procedure SetNewForm(Player: Word);
begin
  with PlayerRecords^[Player] do
  begin
    Confidence := RandomNumber(32);
    Fitness := RandomNumber(16) + 8;
    Energy := Fitness;
  end;
end;

{ 5BAF }
function SquadSlot(Player: Word; var Squad: TSquad): Word;
var
  I: Word;
begin
  SquadSlot := 0;
  for I := 1 to 20 do
    if Squad[I] = Player then
    begin
      SquadSlot := I;
      Exit;
    end;
end;

{ 5BEA }
function FreeSlot(var Squad: TSquad): Word;
var
  I: Word;
begin
  FreeSlot := 0;
  for I := 1 to 20 do
    if Squad[I] = 0 then
    begin
      FreeSlot := I;
      I := 20;
    end;
end;

{ 5C3C }
function IsSquadFull(Manager: Word): Boolean;
var
  Full: Boolean;
begin
  Full := (FreeSlot(Clubs^[ManagerClubs[Manager]].Squad) = 0) and (FreeSlot(GameState^.SecondSquad[Manager]) = 0);
  if Full then
    ShowMessage('You have a full squad');
  IsSquadFull := Full;
end;

{ 5D08. 22 to 37 professionals, by the chairman. }
function HasEnoughPlayers(Manager: Word): Boolean;
var
  Count, Unused, Club: Word;

  { 5C9E }
  procedure CountPlayers(var Squad: TSquad);
  var
    I: Word;
  begin
    for I := 1 to 20 do
      if Squad[I] <> 0 then
        if Players^[Squad[I]].Age > 17 then
          if PlayerRecords^[Squad[I]].ContractWeeks > 0 then
            Inc(Count);
  end;

begin
  with GameState^ do
  begin
    Count := 0;
    Club := ManagerClubs[Manager];
    CountPlayers(Clubs^[Club].Squad);
    CountPlayers(SecondSquad[Manager]);
    HasEnoughPlayers := Count >= (World.Staff^[Clubs^[Club].Staff[Chairman]].Ability + -1) div 16 + 2 + 20;
  end;
end;

{ 5D9D }
function NewInitial: Byte;
begin
  NewInitial := Ord(InitialLetters[RandomNumber(Length(InitialLetters))]);
end;

{ 5DBA. The position asked for decides which one he is best at. }
procedure TakeTrialist(Manager, ClubNo: Word);
var
  Player, Unused, Side: Word;
  NewPosition, Need, Asked: ShortInt;
  Found: Boolean;
  Value: Integer;
begin
  NewTrialist := 0;
  if IsSquadFull(Manager) then
    Exit;
  NewPosition := ChoosePosition(True);
  if NewPosition = -1 then
    Exit;
  Player := FreeTrialist;
  Asked := NewPosition;
  if NewPosition <> 0 then
  begin
    Need := RandomNumber(5) + 9;
    Side := Pos(Chr(NewPosition), SidedPositions);
    Found := False;
    repeat
      Value := RandomNumber(13);
      Players^[Player].OwnPosition := Value;             { IsRightFooted looks at it }
      if PositionSuits[NewPosition, Value] >= Need then
        if (Side = 0) or ((Side > 3) = IsRightFooted(Player)) then
        begin
          NewPosition := Value;
          Found := True;
        end;
    until Found;
  end;
  if not InLeagueNation(ManagerClubs[Manager]) then
    PlayerNations^[Player] := ClubNations^[ManagerClubs[Manager]];
  PlayerInitials^[Player] := NewInitial;
  FillBytes(Players^[Player], SizeOf(TPlayer), 0);
  FillBytes(PlayerRecords^[Player], SizeOf(TPlayerRecord), 0);
  with Clubs^[ClubNo] do
    if FreeSlot(GameState^.SecondSquad[Manager]) <> 0 then
      GameState^.SecondSquad[Manager][FreeSlot(GameState^.SecondSquad[Manager])] := Player
    else
      Squad[FreeSlot(Squad)] := Player;
  with Players^[Player] do
  begin
    Club := ClubNo;
    OwnPosition := NewPosition;
    Position := Asked;
    Nature := RandomNumber(16);
    if OwnPosition = 0 then
      Age := 17
    else
      Age := RandomNumber(3) + 14;
    SetPeakAge(Player);
    if OneIn(SurpriseOdds[Clubs^[Club].Division]) then
      Value := RandomNumber(176)
    else
      Value := RandomNumber(177 - Clubs^[ClubNo].Rank)
        + RandomNumber(World.Staff^[Clubs^[ClubNo].Staff[Scout]].Ability);
    Value := (Value + 79) div 2;
    PeakSkill := Value;
    MoveSkill(Player);
    Dec(Skill, RandomNumber(Skill shr 1));
    SetNewForm(Player);
    with PlayerRecords^[Player] do
    begin
      Wage := 20;
      ContractStatus := Trialist;
    end;
    SetPlayerInstructions(Player);
    Inc(Clubs^[ClubNo].SquadCount);
    NewTrialist := Player;
  end;
end;

{ 60B1 }
procedure CreatePlayer(ClubNo, Slot, NewPosition: Word);
var
  Player: Word;
begin
  Player := FreePlayer(ClubNo);
  PlayerInitials^[Player] := NewInitial;
  FillBytes(Players^[Player], SizeOf(TPlayer), 0);
  FillBytes(PlayerRecords^[Player], SizeOf(TPlayerRecord), 0);
  with Clubs^[ClubNo] do
    Squad[Slot] := Player;
  with Players^[Player] do
  begin
    Club := ClubNo;
    OwnPosition := NewPosition;
    Position := NewPosition;
    Nature := RandomNumber(16);
    Age := NewAges[Ord(OwnPosition = 0)] + RandomNumber(2) - RandomNumber(3);
    SetPeakAge(Player);
    PeakSkill := 176 - Clubs^[ClubNo].Rank + 80;
    MoveSkill(Player);
    SetNewForm(Player);
    SetContract(Player);
    SetPlayerInstructions(Player);
  end;
end;

{ 61C5. Twenty numbers for each club. }
procedure SetUpPlayers;
var
  I, Club, Before, Unused: Word;
begin
  Before := 0;
  for Club := 1 to ClubCount do
  begin
    with Clubs^[Club] do
    begin
      SquadCount := SquadLimits[Division];
      for I := 1 to SquadCount do
        Squad[I] := Before + I;
      SetUpSquad(Club);
      Inc(Before, 20);
    end;
  end;
end;

{ 6249 }
procedure KeepRecordPlayer(var Best: TRecordPlayer; NewPlayer, NewCount: Word);
begin
  with Best do
  begin
    Initial := Chr(PlayerInitials^[NewPlayer]);
    Player := NewPlayer;
    Count := NewCount;
    Position := Players^[NewPlayer].OwnPosition;
  end;
end;

{ 6291. The first line of the history is the newest. }
procedure AddTransfer(NewPlayer, ClubNo, Manager, Other: Word);
begin
  with Players^[NewPlayer] do
  begin
    with PlayerRecords^[NewPlayer] do
    begin
      MoveBytes(ManagerBlocks^[Manager][0], ManagerBlocks^[Manager][1], 499 * SizeOf(TTransfer));
      with ManagerBlocks^[Manager][1] do
      begin
        Initial := Chr(PlayerInitials^[NewPlayer]);
        Player := NewPlayer;
        Kind := Ord(ManagerClubs[Manager] = ClubNo);
        Club := Other;
        AgeThen := Age;
        Games := CareerGames;
        Goals := CareerGoals;
        Position := OwnPosition;
        Season := GameState^.Season;
        Week := GameState^.Week;
      end;
    end;
  end;
end;

{ 6388 }
procedure CheckRecords(Player, Club: Word; Sold: Byte; Manager, Buyer: Word);
begin
  with ClubHistories^[Club], PlayerRecords^[Player] do
  begin
    if CareerGames > MostGames.Count then
      KeepRecordPlayer(MostGames, Player, CareerGames);
    if Sold <> 0 then
      AddTransfer(Player, Club, Manager, Buyer);
    if Players^[Player].OwnPosition = 0 then
      Exit;
    if SeasonGoals > TopSeason.Count then
      KeepRecordPlayer(TopSeason, Player, SeasonGoals);
    if CareerGoals > TopTotal.Count then
      KeepRecordPlayer(TopTotal, Player, CareerGoals);
  end;
end;

{ 6448 }
procedure GiveContract(Player, Weeks, NewWage: Word; Star: Boolean);
begin
  with PlayerRecords^[Player] do
  begin
    ContractStatus := 0;
    ContractWeeks := Weeks;
    Wage := NewWage;
    if Star then
      SetBit(International, Flags)
    else
      ClearBit(International, Flags);
  end;
end;

{ 6498. One year for the old, longer ones for the young. }
procedure SetContract(Player: Word);
begin
  with Players^[Player], PlayerRecords^[Player] do
    if Age > PeakAge + 2 then
      GiveContract(Player, ContractLengths[1], Skill, Skill > StarSkill)
    else if Age < 22 then
      GiveContract(Player, ContractLengths[RandomNumber(2) + 2], Skill, Skill > StarSkill)
    else if Age < 25 then
      GiveContract(Player, ContractLengths[RandomNumber(3) + 1], Skill, Skill > StarSkill)
    else if (Age <= PeakAge) or (Age = PeakAge + 1) then
      GiveContract(Player, ContractLengths[RandomNumber(2) + 1], Skill, Skill > StarSkill)
    else
      GiveContract(Player, ContractLengths[RandomNumber(4)], Skill, Skill > StarSkill);
end;

{ 662F }
procedure OfferForSale(Player: Word);
begin
  if (Player = 0) or (PlayerRecords^[Player].ContractStatus = Listed)
    or ReportIf(Players^[Player].Age < 18, 'You can''t sell youth players') or not Confirm('Sell ' + PlayerName(Player)) then
    Exit;
  ShowMessage(PlayerName(Player) + ' has been placed on the transfer market');
  PlayerRecords^[Player].ContractStatus := Listed;
end;

{ 66CB }
procedure ErasePlayer(Player: Word);
begin
  FillBytes(Players^[Player], SizeOf(TPlayer), 0);
  FillBytes(PlayerRecords^[Player], SizeOf(TPlayerRecord), 0);
end;

{ 66FE }
procedure DropPlayer(var Squad: TSquad; Slot: Word);
begin
  ErasePlayer(Squad[Slot]);
  Squad[Slot] := 0;
end;

{ 682C. When a manager goes, the club's squad becomes a computer club's: one squad of the usual size. }
procedure LeaveSquad(Manager: Word);
var
  ClubNo, I, J, Unused: Word;

  { 6727 }
  procedure DropOne(var Squad: TSquad; Slot: Word);
  begin
    DropPlayer(Squad, Slot);
    Dec(Clubs^[ClubNo].SquadCount);
  end;

  { 674C }
  procedure AddOne(Slot, Position: Word);
  begin
    CreatePlayer(ClubNo, Slot, Position);
    Inc(Clubs^[ClubNo].SquadCount);
  end;

  { 6776. While there are too many, those under 19 or without a contract go. }
  procedure ThinSquad(var Reserves: TSquad);
  var
    I: Word;
  begin
    with Clubs^[ClubNo] do
      for I := 1 to 20 do
        if SquadLimits[Division] <= SquadCount then
          if Reserves[I] <> 0 then
            with Players^[Reserves[I]], PlayerRecords^[Reserves[I]] do
              if (Age < 19) or (ContractWeeks = 0) then
                DropOne(Reserves, I);
  end;

begin
  with GameState^ do
  begin
    ClubNo := ManagerClubs[Manager];
    with Clubs^[ClubNo] do
    begin
      Tactics := FormationTactics[ClubFormations[ClubNo]];
      ThinSquad(SecondSquad[Manager]);
      ThinSquad(Squad);
      for I := 1 to 20 do
        if SecondSquad[Manager][I] <> 0 then
          if FreeSlot(Squad) <> 0 then
          begin
            Squad[FreeSlot(Squad)] := SecondSquad[Manager][I];
            SecondSquad[Manager][I] := 0;
          end;
      for I := 1 to 20 do
        if SecondSquad[Manager][I] <> 0 then
          DropOne(SecondSquad[Manager], I);
      for J := 2 to 20 do                            { empty slots to the end }
        for I := 20 downto J do
          if Squad[I - 1] = 0 then
            SwapBytes(Squad[I - 1], Squad[I], 2);
      for I := 1 to 13 do
        if Squad[I] = 0 then
          AddOne(I, FormationPositions[ClubFormations[ClubNo], I]);
      for I := 14 to SquadLimits[Division] do
        if Squad[I] = 0 then
          AddOne(I, FormationPositions[ClubFormations[ClubNo], BenchPlaces[I]]);
      for I := 1 to SquadCount do
        with Players^[Squad[I]] do
          Position := OwnPosition;
      PickTeam(Squad, ClubNo);
      if Players^[Squad[1]].OwnPosition <> 0 then
      begin
        AddOne(SquadCount + 1, 0);
        SwapBytes(Squad[SquadCount], Squad[1], 2);
      end;
      for I := 1 to SquadCount do
        with Players^[Squad[I]] do
        begin
          if I < 12 then
            Position := FormationPositions[ClubFormations[ClubNo], I];
          with PlayerRecords^[Squad[I]] do
          begin
            Orders := 0;
            if (ContractWeeks > 0) and (ContractStatus = Listed) then
              ContractStatus := 0
            else if ContractWeeks = 0 then
              if Age < 18 then
                SetContract(Squad[I]);
          end;
        end;
    end;
  end;
end;

{ 6BAC. Not his last club, not one of the first three, not one with a better manager. }
function WouldEmploy(Number, ClubNo: Word): Boolean;
begin
  with World.Staff^[Number], Clubs^[ClubNo] do
    WouldEmploy := (LastClub <> ClubNo) and (Place > 3)
      and (World.Staff^[Staff[Manager_]].Ability < Max(Ability, 32)) and not IsManaged(ClubNo);
end;

{ 6DB5. Up to five of a manager's best foreigners leave for a week. }
procedure EverySixthWeek;
var
  Count, Manager: Word;
  Nation: Byte;
  Kept: TSquad;

  { 6C45 }
  procedure CallUp(var Squad: TSquad);
  var
    I: Word;
  begin
    for I := 1 to 20 do
      if (Squad[I] <> 0) and (Count < 5) then
        with Players^[Squad[I]], PlayerRecords^[Squad[I]] do
          if (PlayerNations^[Squad[I]] <> Nation) and (Skill > Integer(RandomNumber(100)) + StarSkill)
            and (Energy > 0) and BitSet(International, Flags) then
          begin
            SetBit(Away, Flags);
            Inc(Count);
          end;
  end;

  { 6D25 }
  procedure ShuffleSquad(var Squad: TSquad);
  var
    I: Word;
  begin
    MoveBytes(Squad, Kept, SizeOf(Kept));
    for I := 1 to 10 do
      SwapBytes(Squad[RandomNumber(20)], Squad[RandomNumber(20)], 2);
  end;

  { 6D81 }
  procedure CallUpAtRandom(var Squad: TSquad);
  begin
    ShuffleSquad(Squad);
    CallUp(Squad);
    MoveBytes(Kept, Squad, SizeOf(Kept));
  end;

begin
  for Manager := 1 to 2 do
    if ManagerClubs[Manager] <> 0 then
    begin
      Count := 0;
      Nation := ClubNations^[ManagerClubs[Manager]];
      CallUpAtRandom(Clubs^[ManagerClubs[Manager]].Squad);
      CallUpAtRandom(GameState^.SecondSquad[Manager]);
    end;
end;

{ 6EC0. Cup 0: the league. }
procedure ShowHonours(Manager: Word; Cup: Byte);

  { 6E20 }
  procedure Congratulate(S: String80);
  begin
    DrawScreen(CongratulationsScreen, WorkPage);
    DrawClubName(ManagerClubs[Manager], 1, 1);
    DrawScreen(PressAnyKeyLine, WorkPage);
    DrawTextIn(15, S, 23, 1, WorkPage);
    VisiblePage^ := WorkPage^;
    ReadKey;
  end;

begin
  with Clubs^[ManagerClubs[Manager]] do
  begin
    if Cup <> 0 then
    begin
      Congratulate(OnWinningText + 'THE ' + CupTitle(Cup, GameState^.Week));
      Exit;
    end;
    if (SeasonRecords^[1].Own[Manager].Division = Division) and (Place = 1) then
    begin
      if Division = 0 then
        Congratulate(OnWinningText + 'THE ' + DivisionNames[Division])
      else
        Congratulate(OnWinningText + DivisionNames[Division]);
    end
    else if SeasonRecords^[1].Own[Manager].Division > Division then
      Congratulate('ON GAINING PROMOTION');
  end;
end;

{ 6FD1 }
procedure ShowMonthManagers;
var
  Level: ShortInt;
begin
  DrawScreen(ManagerOfTheMonthBox, WorkPage);
  DrawScreen(PressAnyKeyLine, WorkPage);
  for Level := 0 to 4 do
    with GameState^ do
    begin
      DrawTextIn(DivisionColours[Level], DivisionNames[Level], Byte(Level) + 19, 15, WorkPage);
      DrawClubName(MonthClubs[Level], Byte(Level) + 19, 51);
      DrawText(StaffNames^[MonthManagers[Level]], Byte(Level) + 19, 32, WorkPage);
    end;
  VisiblePage^ := WorkPage^;
  ReadKey;
end;

{ 70A5. The managers of the month. }
procedure EveryNinthWeek;
var
  Most, I, First: Word;
  Level: ShortInt;
begin
  First := 1;
  for Level := 0 to 4 do
  begin
    Most := 0;
    for I := First to First + 15 do
      with Clubs^[ClubOrder[I]] do
        if RecentPoints > Most then
        begin
          Most := RecentPoints;
          GameState^.MonthClubs[Level] := ClubOrder[I];
          GameState^.MonthManagers[Level] := Clubs^[ClubOrder[I]].Staff[Manager_];
        end;
    Inc(First, 16);
    ChangeStaffRatings(GameState^.MonthClubs[Level], 4);
  end;
  for I := 1 to ClubCount do
    Clubs^[I].RecentPoints := 0;
  ShowMonthManagers;
end;

{ 718B. Brown injured, magenta suspended, red away; else his position's colour. }
function NameColour(Player, Place: Word): Byte;
begin
  with PlayerRecords^[Player], Players^[Player] do
  begin
    if Energy = 0 then
      NameColour := 6
    else if BitSet(Suspended, Flags) or BitSet(SentOff, Flags) then
      NameColour := 5
    else if BitSet(Away, Flags) then
      NameColour := 4
    else
      NameColour := PositionColours[Place];
  end;
end;

{ 7316. Club: one of the finalists. }
procedure AwardCup(Club, Week: Word);

  { 7217. The winner plays in European cup Next. }
  procedure AwardWinner(Cup, Next: Byte; Gain: Word);
  var
    Winner: Word;
  begin
    if Cup = 8 then
      if IsAggregateWinner(Club, 48, 53) then
        Winner := Club
      else
        Winner := Fixtures^[Club][Week].Opponent
    else if IsWinner(Club, Week) then
      Winner := Club
    else
      Winner := Fixtures^[Club][Week].Opponent;
    RaiseRating(Winner, Gain);
    with Clubs^[Winner] do
    begin
      EuropeanCup := Next;
      if IsManaged(Winner) then
      begin
        ShowHonours(Byte(ManagerClubs[1] <> Winner) + 1, Cup);
        PayCupPrize(Byte(ManagerClubs[1] <> Winner) + 1, Week, Cup);
      end;
    end;
  end;

begin
  with GameState^ do
    case Week of
      37: AwardWinner(3, 8, 2);
      51: AwardWinner(4, 7, 2);
      48: AwardWinner(7, 7, 4);
      53: AwardWinner(8, 8, 4);
      57: AwardWinner(6, 6, 6);
    end;
end;

{ 73F0. A cup's lost finalist gets its place when the winner plays in a better one, or as champion. }
procedure MarkEuropeanClubs;
var
  Winner: Word;

  { 7373. The best club of the league, from the second on, without a place. }
  procedure MarkNextClub(Cup: ShortInt);
  var
    I: Word;
  begin
    I := 18;
    while Clubs^[ClubOrder[I]].EuropeanCup <= Cup do
      Inc(I);
    Clubs^[ClubOrder[I]].EuropeanCup := Cup;
  end;

  { 73B9 }
  procedure MarkFinalist(Kind, Cup: ShortInt);
  begin
    with SeasonRecords^[1], Clubs^[Finalists[Kind, 0]] do
      if EuropeanCup > Cup then
        EuropeanCup := Cup;
  end;

begin
  with SeasonRecords^[1] do
  begin
    Winner := Finalists[4, 1];
    with Clubs^[Winner] do
      if (EuropeanCup = 6) or (ClubOrder[17] = Winner) then
        MarkFinalist(4, 7);
    Winner := Finalists[3, 1];
    with Clubs^[Winner] do
      if (EuropeanCup < 8) or (ClubOrder[17] = Winner) then
        MarkFinalist(3, 8);
    with Clubs^[ClubOrder[18]] do
      if EuropeanCup <= 8 then
        MarkNextClub(8);
  end;
end;

{ 76B8. Sorts the eleven by the positions they are to play and keeps the places of the formation. The order
  of equals differs: a manager's players stay as they stood. }
procedure PickTeam(var Squad: TSquad; Number: Word);
var
  Places: array[1..11] of Byte;
  I: Word;

  { 7482 }
  procedure SortTeam(First, Last: Word);
  var
    I, J, Kept, Middle: Word;
  begin
    I := First;
    J := Last;
    Middle := Players^[Squad[(First + Last) shr 1]].Position;
    repeat
      while Players^[Squad[I]].Position < Middle do
        Inc(I);
      while Players^[Squad[J]].Position > Middle do
        Dec(J);
      if I <= J then
      begin
        Kept := Squad[I];
        Squad[I] := Squad[J];
        Squad[J] := Kept;
        SwapBytes(Places[I], Places[J], 1);
        Inc(I);
        Dec(J);
      end;
    until I > J;
    if First < J then
      SortTeam(First, J);
    if I < Last then
      SortTeam(I, Last);
  end;

  { 75C9 }
  procedure SortTeamInOrder(First, Last: Word);
  var
    I, J: Word;
  begin
    for I := First + 1 to Last do
      for J := Last downto I do
        with Players^[Squad[J - 1]] do
          if Players^[Squad[J]].Position < Position then
          begin
            SwapBytes(Places[J], Places[J - 1], 1);
            SwapBytes(Squad[J], Squad[J - 1], 2);
          end;
  end;

begin
  for I := 1 to 11 do
    with Players^[Squad[I]] do
    begin
      Places[I] := Position;
      if Squad[I] = 0 then
        Position := 14;                { an empty slot goes last }
    end;
  if IsManaged(Number) then
    SortTeamInOrder(1, 11)
  else
    SortTeam(1, 11);
  for I := 1 to 11 do
    with Players^[Squad[I]] do
      Position := Places[I];
end;

{ 785F. The league's games, by name within each division. }
procedure PrepareResults(Week: Word);
var
  I, Unused: Word;

  { 7767 }
  procedure SortEntrants(First, Last: Word);
  var
    I, J, Kept: Word;
  begin
    I := First;
    J := Last;
    GameName := ClubNames^[Entrants[(First + Last) div 2]];
    repeat
      while ClubNames^[Entrants[I]] < GameName do
        Inc(I);
      while GameName < ClubNames^[Entrants[J]] do
        Dec(J);
      if I <= J then
      begin
        Kept := Entrants[I];
        Entrants[I] := Entrants[J];
        Entrants[J] := Kept;
        Inc(I);
        Dec(J);
      end;
    until I > J;
    if First < J then
      SortEntrants(First, J);
    if I < Last then
      SortEntrants(I, Last);
  end;

begin
  ListGames(Week);
  for I := 1 to 5 do
    SortEntrants(LeagueStarts[I], LeagueStarts[I] + 7);
end;

{ 789B }
function BaseName: String15;
begin
  BaseName := Copy(GamePath.Name, 1, Pos('.', GamePath.Name) - 1);
end;

{ 78D2. The saved game's name with the year as extension. }
procedure SaveSeason;
var
  Path: TPathRecord;
  Save: String80;
begin
  with GameState^ do
  begin
    Dec(Week);
    Save := SavePath;
    Path := GamePath;
    GamePath.Name := BaseName + '.' + ShortYear(Season + LeagueYear - 1);
    SavePath := GamePath.Folder + GamePath.Name;
    SaveGame;
    GamePath := Path;
    SavePath := Save;
    Week := WeekCount;
  end;
end;

{ 799E }
procedure LoadSeason(Name: String12);
var
  Path: TPathRecord;
  Save: String80;
begin
  with GameState^ do
  begin
    Save := SavePath;
  Path := GamePath;
  GamePath.Name := Name;
  SavePath := GamePath.Folder + GamePath.Name;
  repeat
  until OpenAndTransfer(True, False) or not RetryAfterError(False);
  GamePath := Path;
  SavePath := Save;
  end;
end;

{ 7A5A }
function IsAboveClub(Player, ClubNo: Word): Boolean;
begin
  with Players^[Player], Clubs^[ClubNo] do
    IsAboveClub := -80 + Skill > Strength(ClubNo);
end;

{ 7AA4 }
function IsTooGood(Player, ClubNo: Word): Boolean;
begin
  with Players^[Player] do
    IsTooGood := -96 + Skill > 177 - Clubs^[ClubNo].Rank;
end;

{ 7B1F }
begin
  GamePath.Name := 'save1.1-0';
  if IsOnFloppy then
  begin
    ShowMessage('Type install to install to hard disk');
    Halt;
  end;
end.
