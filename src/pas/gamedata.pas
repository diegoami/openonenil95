{ The records of One-Nil 95, declared once.

  tools/records.py reads the declarations below for the generated disassembly, for the checks on the
  95 executable and save, and for the size table; Free Pascal compiles this unit and checks the sizes.
  Sizes and strides come from the code that indexes the arrays. A field has a meaning only where a
  95 save or a 95 run shows it (docs/r2-data.md); a field that is not understood is called UnknownNN,
  NN being its offset in hexadecimal. }
unit GameData;
{$mode fpc}
{$packrecords 1}
interface

const
  PlayerCount = 3920;
  ClubCount = 176;
  WeekCount = 58;
  StaffCount = 1000;

type
  TPlayer = packed record            { 8 bytes }
    Club: Byte;                      { 0 = none; equals the club whose squad lists him }
    Age: Byte;                       { from the league file }
    PeakAge: Byte;                   { 22..32; he retires six years later, 06E4:3199 }
    PeakSkill: Byte;                 { from the league file; Skill at the peak age, 1B51:51E4 }
    Skill: Byte;                     { one number for the price and the wage, 1B51:47BD }
    Nature: Byte;                    { 1..16, drawn once; hardness, leadership and skills come from it, 1B51:4D6C }
    Position: Byte;                  { index of PositionNames; 0 = goalkeeper }
    OwnPosition: Byte;               { index of PositionNames; equal to Position in the 95 save }
  end;

  TPlayerRecord = packed record      { 15 bytes }
    CareerGames: Word;
    CareerGoals: Word;               { conceded, for a goalkeeper }
    SeasonGames: Byte;               { counted with CareerGames, 1994:186C }
    SeasonGoals: Byte;               { counted with CareerGoals, 1994:1B5F }
    Confidence: ShortInt;            { 1..32; above 16 confident on the scout screen, 01EE:11C0 }
    Fitness: ShortInt;               { 1..32; above 8 fit on the scout screen, 01EE:1243 }
    Energy: ShortInt;                { 0..32, on the details screen; 0 = injured, 0AB5:8D6F }
    Wage: Byte;                      { a step of the wage table, 06E4:3C49 and 1B51:479C }
    Orders: Byte;                    { bits 1..4 his own instructions, 5..8 that they are his own, 0AB5:8B0B }
    Flags: Byte;                     { by bit: 1 international class, 2 away for his country, 3 substituted, 4 yellow card before,
                                       5 booked, 6 sent off, 7 marks a man, 8 suspended, 0AB5:8D6F }
    ContractWeeks: Byte;             { one less after each week played }
    ContractStatus: Byte;            { index of ContractStatusNames; 2 = listed }
    Injury: ShortInt;                { counts down while Energy is 0, 1994:1394 }
  end;

  TSquad = array[1..20] of Word;     { player numbers; 0 = empty }

  PSquad = ^TSquad;

  TClub = packed record              { 62 bytes }
    Squad: TSquad;
    Staff: array[0..4] of Word;      { manager, assistant, physio, scout, chairman }
    SquadCount: Byte;
    Rank: Byte;                      { 1..176, the strongest first, 1B51:3CEC }
    Rating: Byte;                    { the higher, the better the rank; 0 after ranking, 01EE:21F0 }
    RecentPoints: Byte;              { since the managers of the month were chosen, 1B51:70A5 }
    Place: Byte;                     { in its division, from 1 }
    Division: ShortInt;              { index of DivisionNames }
    EuropeanCup: ShortInt;           { 6, 7 or 8: qualified for it, 06E4:0C87 }
    Tactics: Byte;                   { a bit for each of TacticsWords }
    Marked: Byte;                    { its games stand out in the lists; the managers' clubs and next opponents }
    Feeders: array[1..3] of Byte;    { clubs of the same nation, 01EE:2B18; new players take their numbers, 1B51:5ABF }
  end;

  PClub = ^TClub;

  TTableRow = packed record          { 12 bytes: a club's row in a league or group table }
    { The columns of the league table, 01EE:44D1. }
    Played: Byte;
    Points: Byte;
    HomeWins, AwayWins: Byte;
    HomeDraws, AwayDraws: Byte;
    HomeLosses, AwayLosses: Byte;
    GoalsFor: Word;
    GoalsAgainst: Word;
  end;

  TFixture = packed record           { 3 bytes }
    Kind: Byte;                      { index of CompetitionNames }
    Opponent: Byte;                  { club number; the opponent's entry for the week names this club }
    Venue: Byte;                     { low nibble 0 away, 1 home; high nibble 4 once played }
  end;
  PFixture = ^TFixture;
  TClubFixtures = array[1..WeekCount] of TFixture;
  TClubResults = array[1..WeekCount] of Byte;     { goals for in the low nibble, against in the high }

  TManagerTarget = packed record     { 3 bytes: what a manager started with, 01EE:29CE }
    Value: Byte;
    Weeks: Byte;                     { up to 20 }
    Week: Byte;                      { when he came }
  end;
  { The switches of the scout screen by its line: 1..8 price, 9..22 position, 23..28 age, 29 search,
    30, 31 hardness, 32, 33 confidence, 34, 35 fitness, 36, 37 nation. }
  TScoutLines = array[1..37] of Byte;

  TGameState = packed record         { 247 bytes }
    Week: Byte;                      { weeks played }
    Season: Byte;                    { the year shown is LeagueYear + Season - 2, 0005:1267 }
    MatchDelay: Byte;                { ticks between two steps of a match, 0..30; 0 = as fast as possible, 0AB5:78B7 }
    ManagerCount: Byte;              { 1 or 2 human managers }
    ActiveManager: Byte;             { 1 or 2 }
    ManagerStaff: array[1..2] of Word;            { staff numbers }
    EuroFinalists: array[1..6] of Byte;           { clubs, two each for the cups 6, 7 and 8 }
    CupFinalists: array[1..4] of Byte;            { two each for the cups 3 and 4 }
    ExtraPlaces: array[1..6] of Byte;             { places in ClubOrder the finalists move to, 06E4:1C24 }
    JobOffers: array[1..2] of Byte;  { club that offers a manager a job; 0 = none, 0005:01EA }
    Targets: array[1..2] of TManagerTarget;
    MonthClubs: array[0..4] of Byte;              { managers of the month by division, 1B51:70A5 }
    MonthManagers: array[0..4] of Word;
    { Current form, 01EE:1BCA: by division, consecutive wins, defeats, games without a win, without defeat. }
    FormClubs: array[0..4, 1..4] of Byte;
    FormGames: array[0..4, 1..4] of Byte;
    SecondSquad: array[1..2] of TSquad;           { a manager's further player list }
    ScoutSearch: array[1..2] of TScoutLines;
    WatchMatch: Boolean;
    Options: array[1..4] of Boolean; { sacking, auto save, friendlies, auto player select }
  end;

  TManager = packed record           { 94 bytes }
    GroundExtension: Word;           { thousands being built, 1B51:2AA3 }
    ExtensionWeeks: Word;
    { The lines of the cash flow screen, 1B51:384F. A week's money is collected in the first field of a
      pair and moved to the second, the one shown, when the week closes, 06E4:0657. }
    StaffSalaries: Word;
    TVCoverage: LongInt;
    RadioCoverage: LongInt;
    Sponsorship: LongInt;
    HandOut: LongInt;                { from the directors }
    Sundries: LongInt;
    Gate, GateShown: LongInt;
    PrizeMoney, PrizeMoneyShown: LongInt;
    PlayersSold, PlayersSoldShown: LongInt;
    PlayersBought, PlayersBoughtShown: LongInt;
    Contracts, ContractsShown: LongInt;
    Interest: LongInt;
    GroundMaintenance: LongInt;
    PlayerSalaries: LongInt;
    WinBonuses: LongInt;
    Funds: LongInt;
    TotalIn: LongInt;
    TotalOut: LongInt;
  end;

  TStaff = packed record             { 4 bytes }
    Club: Byte;
    LastClub: Byte;                  { 0 = none, 01EE:3098 }
    Ability: Byte;                   { times a rate by Kind is the salary, 06E4:01DF }
    Kind: ShortInt;                  { 0 manager, 1 assistant, 2 physio, 3 scout, 4 chairman }
  end;

  TRecordGame = packed record        { 4 bytes }
    Opponent: Byte;                  { 0 = none }
    Division: ShortInt;
    Score: Byte;                     { two nibbles }
    Unknown03: Byte;
  end;
  TRecordPlayer = packed record      { 6 bytes }
    Player: Word;
    Count: Word;                     { 0 = none }
    Initial: Char;
    Position: Byte;
  end;
  { The lines of the club history screen, 06E4:1E98. In pairs, 0 is the most ever and 1 is now. }
  TClubHistory = packed record       { 46 bytes }
    Titles: array[0..4] of Byte;     { by division }
    DomesticCups: array[0..1] of Byte;            { lost finals, wins }
    EuropeanCups: array[0..1] of Byte;
    MostPoints: Byte;
    MostGoals: Word;
    Wins: array[0..1] of Byte;       { consecutive }
    Defeats: array[0..1] of Byte;
    WithoutWin: array[0..1] of Byte;
    WithoutDefeat: array[0..1] of Byte;
    RecordWin: TRecordGame;
    RecordDefeat: TRecordGame;
    TopSeason: TRecordPlayer;        { goals in a season }
    TopTotal: TRecordPlayer;         { goals }
    MostGames: TRecordPlayer;
  end;
  { A manager's own season: one of the two in TSeasonRecord. }
  TOwnSeason = packed record         { 9 bytes }
    Division: ShortInt;
    Place: Byte;
    Club: Byte;                      { 0 = no club }
    CupStages: array[3..8] of Byte;  { round reached by competition; 0 = did not play }
  end;
  { The honours of a finished season, as 0005:17DC shows them. Cups have the numbers of CompetitionNames. }
  TSeasonRecord = packed record      { 59 bytes }
    Finalists: array[3..8, 0..1] of Byte;         { clubs; 1 is the winner }
    FinalColours: array[3..8, 0..1] of Byte;
    TopThree: array[0..4, 1..3] of Byte;          { clubs by division; [0, 1] = 0: season not finished }
    Year: Word;                      { of the league file, plus the season's number }
    Own: array[1..2] of TOwnSeason;
  end;
  TWeekLog = packed record           { 4 bytes: a manager's game of a week }
    Thousands: Byte;                 { an amount, Thousands * 1000 + Rest }
    Rest: Word;
    Club: Byte;
  end;
  TManagerLog = array[1..WeekCount] of TWeekLog;
  TTransfer = packed record          { 18 bytes: a line of a manager's transfer history }
    Initial: Char;
    Player: Word;
    Kind: ShortInt;                  { index of SaleWords }
    Club: Byte;
    AgeThen: Byte;                   { below 15: not shown }
    Position: Byte;
    Price: LongInt;
    Games: Word;
    Goals: Word;                     { conceded, for a goalkeeper }
    Season: Word;                    { 0 = empty line }
    Week: Byte;
  end;
  TManagerBlock = array[0..500] of TTransfer;
  TClubName = string[15];
  TStaffName = string[10];

  TScorer = packed record            { a row of the match statistics }
    Player: Word;                    { 0 = none }
    Minute: Byte;                    { above 128: penalty or own goal, minute + 128 }
  end;

  { A place on the pitch in display steps from the centre, as the match packs it into one word. }
  TPlace = packed record
    Across, Along: ShortInt;
  end;
  { One of the 22 on the pitch: 1..11 for the first club, 12..22 for the second. }
  TMatchPlayer = packed record       { 25 bytes }
    Place, Shown: TPlace;
    Cell: Word;                      { character and colour }
    Pose: Byte;
    Number: Byte;
    Target: TPlace;                  { where he goes }
    Home, Offset: TPlace;            { his place in the formation, seen from his own goal, and the way from it }
    Player: Word;
    Step: Byte;                      { across - and +, along - and +, 5 = stays }
    Wait: Byte;
    Bonus: Byte;                     { experience, coaching and the captain }
    Task: Byte;
    Marked: Word;                    { the opponent he marks; 0 = none }
    IsMisplaced: Boolean;
    Steps: Word;                     { until he tires }
  end;
  { A linesman, or the flag: the first part of TMarker. }
  TSign = packed record              { 7 bytes }
    Place, Shown: TPlace;
    Cell: Word;
    Unknown06: Byte;
  end;
  TReferee = packed record           { 9 bytes }
    Sign: TSign;
    Target: TPlace;
  end;
  TComment = packed record           { 6 bytes }
    Text: Byte;                      { index of CommentaryTexts; 255 = the end }
    Player, Other: Word;
    Side: ShortInt;
  end;
  { A character cell that moves over the pitch: a player of the display, or the ball. }
  TMarker = packed record            { 15 bytes }
    Place: TPlace;
    Shown: TPlace;                   { where it was drawn last }
    Cell: Word;                      { character and colour }
    Unknown06: Byte;
    AcrossStep: Integer;             { -2..2 }
    AlongStep: Integer;
    Steps: Word;                     { left to go }
    IsMoving: Byte;
    IsHigh: Byte;
  end;

  PMarker = ^TMarker;
  TCell = packed record
    Shape, Colour: Byte;
  end;
  TScreenPage = array[1..25, 1..80] of TCell;     { the 80x25 text page }
  TPathRecord = packed record        { a DOS path split by the studio library }
    Folder: string[68];
    Name: string[12];
  end;

  { What the studio library remembers of the mouse. }
  TMouse = packed record             { 8 bytes }
    Ticks: LongInt;                  { when it moved last, 24AC:0AB3 }
    ButtonCount: Byte;
    Buttons: Byte;                   { held at the last look }
    Delay: Byte;                     { ticks before a held button counts again }
    IsPresent: Boolean;
  end;

  { The blocks Allocate_World reserves and the save writes; sizes checked in both places. }
  TPlayers = array[0..PlayerCount] of TPlayer;
  TPlayerRecords = array[0..PlayerCount] of TPlayerRecord;
  TClubs = array[1..ClubCount] of TClub;
  TLeagueTable = array[1..ClubCount] of TTableRow;
  TFixtures = array[1..ClubCount] of TClubFixtures;
  TResults = array[1..ClubCount] of TClubResults;
  TGroupTables = array[1..8] of TTableRow;
  TSeasonRecords = array[1..30] of TSeasonRecord;
  TClubHistories = array[1..ClubCount] of TClubHistory;
  TManagers = array[1..2] of TManager;
  TStaffTable = array[0..StaffCount] of TStaff;
  TStaffNames = array[0..StaffCount] of TStaffName;
  TStaffBytes = array[0..StaffCount] of Byte;
  TManagerLogs = array[1..2] of TManagerLog;
  TManagerBlocks = array[1..2] of TManagerBlock;
  TPlayerBytes = array[0..PlayerCount] of Byte;
  TPlayerNameOffsets = array[0..PlayerCount + 1] of Word;
  TClubNames = array[1..ClubCount] of TClubName;
  TClubBytes = array[1..ClubCount] of Byte;

implementation

{$if SizeOf(TPlayer) <> 8} {$fatal TPlayer} {$endif}
{$if SizeOf(TPlayerRecord) <> 15} {$fatal TPlayerRecord} {$endif}
{$if SizeOf(TClub) <> 62} {$fatal TClub} {$endif}
{$if SizeOf(TTableRow) <> 12} {$fatal TTableRow} {$endif}
{$if SizeOf(TClubFixtures) <> 174} {$fatal TClubFixtures} {$endif}
{$if SizeOf(TGameState) <> 247} {$fatal TGameState} {$endif}
{$if SizeOf(TManager) <> 94} {$fatal TManager} {$endif}
{$if SizeOf(TMatchPlayer) <> 25} {$fatal TMatchPlayer} {$endif}
{$if SizeOf(TComment) <> 6} {$fatal TComment} {$endif}
{$if SizeOf(TScorer) <> 3} {$fatal TScorer} {$endif}
{$if SizeOf(TMarker) <> 15} {$fatal TMarker} {$endif}
{$if SizeOf(TScreenPage) <> 4000} {$fatal TScreenPage} {$endif}
{$if SizeOf(TClubHistory) <> 46} {$fatal TClubHistory} {$endif}
{$if SizeOf(TSeasonRecord) <> 59} {$fatal TSeasonRecord} {$endif}
{$if SizeOf(TManagerLog) <> 232} {$fatal TManagerLog} {$endif}
{$if SizeOf(TManagerBlock) <> 9018} {$fatal TManagerBlock} {$endif}
{$if SizeOf(TMouse) <> 8} {$fatal TMouse} {$endif}
{$if SizeOf(TStaff) <> 4} {$fatal TStaff} {$endif}

end.
