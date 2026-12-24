{ Clubs, players and competitions: the whole of original unit 1B51, as Pascal.

  League files and saved games, names and results on the screen, the views of a club, grounds and money,
  games and their weeks, prices, strength, squads and new players, contracts, honours. The other units call
  it for most of what they show. The rules of matchaux.pas and helpers.pas hold: behaviour, widths, random
  draws and visible order are the original's, names describe the code, addresses are the original's.

  A function of the original that returns a string is a procedure GetX here; src/asm/tp_glue.asm gives it
  the original's form for the units that are still machine code. }
unit Compet;
{$mode fpc}
{$calling pascal}
{$F+,Q-,R-,S-,B-}
interface

uses
  GameData, GameVars, StudioLib, Helpers;

{ Files and the start }
procedure GetShortYear(var S: string; Year: Word);
procedure InitGameFiles;
{ Asks for a saved game; False: a new one was begun. }
function OpenGame: Boolean;
procedure SaveGame;
procedure QuitGame;
procedure GetBaseName(var S: string);
procedure SaveSeason;
procedure LoadSeason(const Name: string);

{ Names, results and competitions }
function NationRating(Nation: Byte): Word;
function IsManaged(Club: Word): Boolean;
function ClubColour(Club: Word): Byte;
procedure DrawClubName(Club: Word; Row, Column: Byte);
procedure DrawClubRight(Club: Word; Row, Column: Byte);
procedure GetMoneyText(var S: string; Amount: LongInt);
procedure DrawMoney(Amount: LongInt; Row: Byte; Column: Word);
procedure GetCupTitle(var S: string; Kind: Byte; Week: Word);
procedure GetCompetitionText(var S: string; Kind, Week: Byte);
procedure DrawResult(Score, Row: Byte; Column: Word);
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
procedure DrawStaffRight(Number: Word; Row: Byte; Column: Word);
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
procedure DrawWeekDate(Week: Word; Row: Byte; Column: Word);
{ Mark: the high nibble of Venue. }
procedure SetGame(ClubA, ClubB, Week, Kind, Mark: Byte);
procedure ArrangeFriendlies(Week: Word);
procedure SetUpLeague;
function IsFreeWeek(Club, Week: Word): Boolean;
procedure ToggleMarked(Club: Word);
procedure ListGames(Week: Word);
procedure ShowWeekFixtures(Week: Word);
procedure PrepareResults(Week: Word);

{ Players }
procedure Surname(var S: string; Player: Word);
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
function PlayerStrength(Player: Word; Strict: Boolean): Integer;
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
procedure PercentText(var S: string; Part, Whole: LongInt);
function NameColour(Player, Position: Word): Word;
function IsAboveClub(Player, Club: Word): Boolean;
function IsTooGood(Player, Club: Word): Boolean;

{ Squads and contracts }
function SquadSlot(Player: Word; var Club: TClub): Word;
function FreeSlot(var Squad: TSquad): Word;
function IsSquadFull(Manager: Word): Boolean;
function HasEnoughPlayers(Manager: Word): Boolean;
procedure TakeTrialist(Manager, Club: Word);
procedure CreatePlayer(Club, Slot: Word; Position: Byte);
procedure SetUpPlayers;
procedure AddTransfer(Player, Club, Manager: Word; Other: Byte);
{ Sold: also a line in the transfer history of Manager. }
procedure CheckRecords(Player, Club: Word; Sold: Byte; Manager, Buyer: Word);
procedure GiveContract(Player: Word; Weeks, Wage: Byte; Star: Boolean);
procedure SetContract(Player: Word);
procedure OfferForSale(Player: Word);
procedure ErasePlayer(Player: Word);
procedure DropPlayer(var Squad: TSquad; Slot: Word);
procedure LeaveSquad(Manager: Word);
procedure PickTeam(var Club: TClub; Number: Word);

{ Staff and honours }
function WouldEmploy(Number, Club: Word): Boolean;
procedure EverySixthWeek;
procedure ShowHonours(Manager: Word; Cup: Byte);
procedure EveryNinthWeek;
procedure AwardCup(Club, Week: Word);
procedure MarkEuropeanClubs;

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

type
  string10 = string[10];
  string12 = string[12];
  string15 = string[15];
  TFlags = array[0..ClubCount] of Byte;
  TWords = array[0..1] of Word;
  PWord = ^Word;
  PByteArray = ^TByteArray;
  TByteArray = array[0..32766] of Byte;
  TLine = array[1..80] of TCell;
  { Borland's record of a directory search. }
  TSearchRec = packed record
    Fill: array[1..21] of Byte;
    Attributes: Byte;
    Time, Size: LongInt;
    Name: string12;
  end;

{ The lower units' routines that only this unit uses. }
procedure FindFirst(const Pattern: string; Attributes: Word; var Found: TSearchRec); external name 'DOSUNIT_0000';
procedure FindNext(var Found: TSearchRec); external name 'DOSUNIT_003E';
{ The current drive is A or B. }
function IsOnFloppy: Boolean; external name 'STUDIO_13FA';
procedure SplitPath(const Path: string; var Parts: TPathRecord); external name 'STUDIO_14EE';
procedure GetUpperText(var S: string; const Text: string); external name 'GetUpperText';

procedure ShowWorkPage;
begin
  VisiblePage^ := WorkPage^;
end;

procedure ShowBottomLine;
begin
  MoveBytes(WorkPage^[25], VisiblePage^[25], SizeOf(TLine));
end;

function SquadOf(Club: Word): PSquad;
begin
  SquadOf := @Clubs^[Club].Squad;
end;

function ReserveSquad(Manager: Word): PSquad;
begin
  ReserveSquad := @GameState^.SecondSquad[Manager];
end;

function FixtureOf(Club, Week: Word): PFixture;
begin
  FixtureOf := @Fixtures^[Club][Week];
end;

function ResultOf(Club, Week: Word): Byte;
begin
  ResultOf := Results^[Club][Week];
end;

{ The high nibble of Venue: 0 not played, 8 the winner of a tie. }
function MarkOf(Club, Week: Word): Byte;
begin
  MarkOf := FixtureOf(Club, Week)^.Venue shr 4;
end;

{ Ability of a member of a club's staff. }
function AbilityAt(Club: Word; Kind: Byte): Byte;
var
  C: PClub;
begin
  C := @Clubs^[Club];
  AbilityAt := Staff^[C^.Staff[Kind]].Ability;
end;

{ Sign-extended: club 0 reads whatever lies 65,536 bytes behind the clubs, as in the original. }
function DivisionOf(Club: Word): Integer;
begin
  DivisionOf := Clubs^[Club].Division;
end;

function IsGoalkeeper(Player: Word): Boolean;
begin
  IsGoalkeeper := Players^[Player].OwnPosition = 0;
end;

{ ---- League files and saved games ---- }

{ 0000 }
function NationRating(Nation: Byte): Word; [public, alias: 'NationRating'];
begin
  if Nation > 32 then
    NationRating := 97
  else
    NationRating := NationRatings[Nation];
end;

{ 0055 }
procedure OpenLeagueFile(Name: string20);
begin
  DrawScreen(Screen_0E8A, VisiblePage);
  if not OpenNamedFile(Name) then
    StopWithMessage('Cannot load file "' + Name + '" - program terminated - ');
end;

{ 00C1 }
procedure GetShortYear(var S: string; Year: Word); [public, alias: 'GetShortYear'];
var
  T: string10;
begin
  NumberText(T, Year mod 100);
  if Length(T) = 1 then
    T := '0' + T;
  S := T;
end;

{ 013C. Four letters of the nation, a dash and the year. }
procedure NameLeagueFile;
var
  S: string15;
  Year: string10;
  Place: Integer;
begin
  if LeagueNation = 2 then
    S := 'TRIA'
  else
    GetUpperText(S, NationNames[LeagueNation]);
  Place := TextPos('.', S);
  while Place <> 0 do
  begin
    S[Place] := ' ';
    Place := TextPos('.', S);
  end;
  while TextPos(' ', S) <> 0 do
    DeleteText(S, TextPos(' ', S), 1);
  while Length(S) < 4 do
    S := S + '-';
  S[5] := '-';
  S[0] := #5;
  GetShortYear(Year, LeagueYear);
  LeaguePath := S + Year + '.DAT';
end;

{ 03A5. The saved games of the folder, to choose from. }
procedure ChooseSavedGame;
var
  Count, I: Word;
  Row: Byte;
  Found: TSearchRec;
  Names: array[1..40] of string12;

  { 0258 }
  procedure AddName;
  begin
    Inc(Count);
    CopyText(Names[Count], Found.Name, 1, TextPos('.', Found.Name) - 1);
  end;

  { 02A9 }
  procedure FindNames(Pattern: string12);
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
    HaltProgram(0);
  end
  else if Count = 1 then
    Choose(1)
  else
  begin
    repeat
      DrawScreen(Screen_8238, WorkPage);
      DrawScreen(Screen_4366, WorkPage);
      Row := 14;
      for I := SavesTop to SavesTop + 8 do
        if I <= Count then
        begin
          Inc(Row);
          DrawTextIn($1F, Names[I], Row, 28, WorkPage);
        end;
      Highlight(SavesLine + 14, 27, 18);
      ShowWorkPage;
      ReadKey;
      ScrollList(SavesLine, SavesTop, 9, Count);
    until KeyCode = KeyEnter;
    Choose(SavesLine + SavesTop - 1);
  end;
end;

{ 05D8. The league files of the folder. }
procedure ChooseLeague;
var
  Count, I: Word;
  Row: Byte;
  Found: TSearchRec;
  Nations: array[1..40] of Byte;
  Years: array[1..40] of Word;
  S, Year: string10;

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
  procedure FindFiles(Pattern: string12);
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
    HaltProgram(0);
  end
  else
  begin
    repeat
      DrawScreen(Screen_8238, WorkPage);
      Row := 14;
      for I := LeaguesTop to LeaguesTop + 8 do
        if I <= Count then
        begin
          Inc(Row);
          DrawTextIn($1F, NationNames[Nations[I]], Row, 28, WorkPage);
          NumberText(S, Word(Years[I] - 1));
          GetShortYear(Year, Years[I]);
          DrawTextIn($17, S + '/' + Year, Row, 37, WorkPage);
        end;
      Highlight(LeaguesLine + 14, 27, 18);
      ShowWorkPage;
      ReadKey;
      ScrollList(LeaguesLine, LeaguesTop, 9, Count);
    until KeyCode = KeyEnter;
    Choose;
  end;
end;

{ 0730. Everything in the league file, in its order. }
procedure LoadLeague(Choose: Boolean);
var
  I: Word;
  P: ^TPlayer;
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
    P := @Players^[I];
    ReadBlock(P^.Age, 1);
    ReadBlock(P^.PeakSkill, 1);
  end;
  CloseFile;
  FillBytes(GameState^.WatchMatch, 5, 1);        { and the four options }
  ClearBoxIn(16, 26, 63, 14, 25, WorkPage);
end;

{ 091D. Reads or writes the saved game, block by block. The first game loaded is read twice: once for the
  nation and year of its league file, again after that file. }
function TransferGame(Load: Boolean): Boolean;
var
  Good: Boolean;

  { 08D9 }
  procedure Transfer(var Data; Size: Word);
  begin
    if Load then
      ReadBlock(Data, Size)
    else if Good then
      Good := WriteBlock(Data, Size);
  end;

begin
  Good := True;
  DrawPrompt(25, SaveLoadWords[Ord(Load)] + '.....', VisiblePage);
  Transfer(LeagueNation, 1);
  Transfer(LeagueYear, 2);
  if (HeaderOnly <> 0) and Load then
  begin
    HeaderOnly := 0;
    CloseFile;
    TransferGame := True;
    Exit;
  end;
  Transfer(Players^, SizeOf(TPlayer) * (PlayerCount + 1));
  Transfer(PlayerRecords^, Word(LongInt(SizeOf(TPlayerRecord)) * (PlayerCount + 1)));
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
  Transfer(PWord(StudioSeedPtr)^, 2);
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
  DrawScreen(Screen_0EC6, WorkPage);
  ShowBottomLine;
  CopyText(SavePath, GamePath.Name, 1, TextPos('.', GamePath.Name) - 1);
  EditLine(SavePath, 80, 36, 45, 25);
  SplitPath(SavePath + '.1-0', GamePath);
  SavePath := GamePath.Folder + GamePath.Name;
end;

{ 0BA1 }
procedure AskPlayerCount;
begin
  repeat
    DrawScreen(Screen_7B96, WorkPage);
    DrawTextIn(5, PlayerCountWords[Ord(PlayersAsked = 2)], 24, 36, WorkPage);
    Highlight(21, PlayersAskedColumns[Ord(PlayersAsked = 2)], 7);
    ShowAndStep(PlayersAsked, 2);
    if KeyCode = KeyEnter then
      GameState^.ManagerCount := PlayersAsked
    else if KeyCode = KeyEscape then
      HaltProgram(0);
  until GameState^.ManagerCount <> 0;
end;

{ 0C3A }
function OpenAndTransfer(Load, Choose: Boolean): Boolean;
var
  Done: Boolean;
begin
  if Choose then
    ChooseSavedGame;
  Done := False;
  if Lo(g_DE8A) = 1 then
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
function OpenGame: Boolean; [public, alias: 'OpenGame'];
var
  Load: Boolean;
begin
  DrawScreen(Screen_6734, WorkPage);
  ShowWorkPage;
  Load := Confirm('Do you want to load a saved game');
  if not Load then
  begin
    AskGameName;
    LoadLeague(True);
  end
  else
  begin
    while not OpenAndTransfer(True, True) do
      if not RetryAfterError(True) then
        Break;
    LoadLeague(False);
    while not OpenAndTransfer(True, False) do
      if not RetryAfterError(True) then
        Break;
  end;
  if not Load then
    AskPlayerCount;
  OpenGame := Load;
end;

{ 0D48 }
procedure SaveGame; [public, alias: 'SaveGame'];
begin
  while not OpenAndTransfer(False, False) do
    if not RetryAfterError(False) then
      Break;
end;

{ 0DA0 }
procedure QuitGame; [public, alias: 'QuitGame'];
begin
  if not Confirm('Are you sure you want to quit') then
    Exit;
  if GameState^.Options[2] or Confirm('Do you want to save this game') then
    SaveGame;
  HaltProgram(0);
end;

{ ---- Names and money ---- }

{ 0DDA }
function IsManaged(Club: Word): Boolean; [public, alias: 'IsManaged'];
begin
  IsManaged := (ManagerClubs[1] = Club) or (ManagerClubs[2] = Club);
end;

{ 0E02 }
function ClubColour(Club: Word): Byte; [public, alias: 'ClubColour'];
begin
  if IsManaged(Club) then
    ClubColour := 15
  else
    ClubColour := DivisionColours[DivisionOf(Club)];
end;

{ 0E43 }
procedure DrawClubName(Club: Word; Row, Column: Byte); [public, alias: 'DrawClubName'];
begin
  DrawTextIn(9, DashLine, Row, Column, WorkPage);
  if Club <> 0 then
  begin
    TextColour := ClubColour(Club);
    DrawText(ClubNames^[Club], Row, Column, WorkPage);
  end;
end;

{ 0E9B }
procedure DrawClubRight(Club: Word; Row, Column: Byte); [public, alias: 'DrawClubRight'];
begin
  DrawRightIn(9, DashLine, Row, Column, WorkPage);
  if Club <> 0 then
  begin
    TextColour := ClubColour(Club);
    DrawRight(ClubNames^[Club], Row, Column, WorkPage);
  end;
end;

{ 0EF5. With commas between the thousands. }
procedure GetMoneyText(var S: string; Amount: LongInt); [public, alias: 'GetMoneyText'];
var
  T: string20;
  I, Digits: Word;
begin
  NumberText(T, Amount);
  Digits := 0;
  for I := Length(T) downto 1 do
  begin
    Inc(Digits);
    if (Digits = 3) and (I <> 1) and (T[I - 1] <> '-') then
    begin
      InsertText(',', T, 20, I);
      Digits := 0;
    end;
  end;
  S := T;
end;

{ 0F7E. Digits two columns apart up to Column, a comma between them. }
procedure DrawMoney(Amount: LongInt; Row: Byte; Column: Word); [public, alias: 'DrawMoney'];
var
  S: string20;
  I: Word;
  Comma: Byte;
begin
  MoneyColours[0] := Lo(TextColour);
  GetMoneyText(S, Amount);
  for I := Length(S) downto 1 do
  begin
    Comma := Ord(S[I] = ',');
    DrawTextIn(MoneyColours[Comma], S[I], Row, Byte(Comma + Column), WorkPage);
    if Comma = 0 then
      Dec(Column, 2);
  end;
end;

{ 100F. Defenders, midfielders and forwards fit to play. }
procedure GetFormationText(var S: string; Club: Word);
var
  Rows: array[0..3] of Byte;
  I, Player: Word;
  Defence, Midfield, Attack: string10;
begin
  FillBytes(Rows, 4, 0);
  for I := 1 to 11 do
  begin
    Player := SquadOf(Club)^[I];
    if not CannotPlay(Player) then
      Inc(Rows[PositionRows[Players^[Player].Position]]);
  end;
  NumberText(Defence, Rows[1]);
  NumberText(Midfield, Rows[2]);
  NumberText(Attack, Rows[3]);
  S := Defence + '-' + Midfield + '-' + Attack;
end;

{ ---- Competitions and results ---- }

{ 1211. Only the final of cup 7 is called so; the others have no name for the round. }
procedure GetCupTitle(var S: string; Kind: Byte; Week: Word); [public, alias: 'GetCupTitle'];
var
  Round: string15;

  { 1122 }
  procedure FindRound;
  begin
    Round := '';
    case Week of
      8, 10, 12, 23:
        Round := 'Round 1';
      14, 20, 22, 29:
        Round := 'Round 2';
      18, 35:
        Round := 'Round 3';
      25, 27, 33, 41:
        Round := 'Quarter Finals';
      31, 39, 43, 46:
        Round := 'Semi Finals';
      37, 48, 51, 53, 57:
        if Kind = 7 then
          Round := 'Final';
    end;
  end;

begin
  FindRound;
  S := CompetitionNames[ShortInt(Kind)] + ' ' + Round;
end;

{ 138B }
procedure GetCompetitionText(var S: string; Kind, Week: Byte); [public, alias: 'GetCompetitionText'];
var
  T: string20;
  Round: string10;

  { 1294 }
  procedure FindRound;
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
  if (WeekKinds[Week] = 5) and (Kind >= 6) and (Kind <= 8) then
    if Week <= 22 then
      T := T + WeekLabels[Week]
    else
    begin
      FindRound;
      T := T + Round;
    end;
  if T[Length(T)] = ' ' then
    Dec(T[0]);
  S := T;
end;

{ 14A2 }
procedure DrawResult(Score, Row: Byte; Column: Word); [public, alias: 'DrawResult'];
var
  Goals: TNibbles;
  S: string10;
begin
  UnpackNibbles(Score, Goals);
  if Goals[0] <> Goals[1] then
    TextColour := ResultColours[Ord(Goals[0] > Goals[1])]
  else
    TextColour := 6;
  NumberText(S, Goals[0]);
  DrawRight(S, Row, Byte(Column), WorkPage);
  NumberText(S, Goals[1]);
  DrawText(S, Row, Byte(Column + 2), WorkPage);
end;

{ 152F. A tick at the winner of a tie. }
procedure DrawWinnerMark(Club, Week: Word; Row: Byte; Column: Word);
begin
  if MarkOf(Club, Week) = 8 then
    DrawText(Tick, Row, Byte(Column - 2), WorkPage)
  else if MarkOf(FixtureOf(Club, Week)^.Opponent, Week) = 8 then
    DrawText(Tick, Row, Byte(Column + 4), WorkPage);
end;

{ 15DD }
procedure DrawGame(Club, Week, Row, Column: Word); [public, alias: 'DrawGame'];
begin
  DrawClubRight(Club, Byte(Row), Byte(Column - 3));
  DrawClubName(FixtureOf(Club, Week)^.Opponent, Byte(Row), Byte(Column + 5));
  DrawTextIn(5, 'v', Byte(Row), Byte(Column + 1), WorkPage);
  if MarkOf(Club, Week) > 1 then
  begin
    DrawResult(ResultOf(Club, Week), Byte(Row), Column);
    DrawWinnerMark(Club, Week, Byte(Row), Column);
  end;
end;

{ 1695 }
function IsWinner(Club, Week: Word): Boolean; [public, alias: 'IsWinner'];
var
  Goals: TNibbles;
begin
  UnpackNibbles(ResultOf(Club, Week), Goals);
  IsWinner := (Goals[0] > Goals[1]) or (MarkOf(Club, Week) = 8);
end;

{ 16F8 }
function IsGroupWeek(Week: Word): Boolean; [public, alias: 'IsGroupWeek'];
begin
  IsGroupWeek := (WeekKinds[Week] = 5) and (Week > 22) and (Week < 57);
end;

{ 1722 }
function IsDraw(Club, Week: Word): Boolean; [public, alias: 'IsDraw'];
var
  Goals: TNibbles;
begin
  UnpackNibbles(ResultOf(Club, Week), Goals);
  IsDraw := Goals[0] = Goals[1];
end;

{ 1759 }
procedure AddLegs(Club, Week, SecondWeek: Word; var Total: TNibbles); [public, alias: 'AddLegs'];
var
  Goals: TNibbles;
begin
  UnpackNibbles(ResultOf(Club, Week), Goals);
  Total := Goals;
  UnpackNibbles(ResultOf(Club, SecondWeek), Goals);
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
  DrawResult(Score, Byte(Row), Column);
  DrawWinnerMark(Club, SecondWeek, Byte(Row), Column);
end;

{ 181B }
procedure DrawTwoLegs(Club, Week, SecondWeek: Word; var Row: Word; Column: Word); [public, alias: 'DrawTwoLegs'];
begin
  Inc(Row);
  DrawTextIn(5, '1st leg:  v', Byte(Row), Byte(Column - 17), WorkPage);
  DrawText('2nd leg:  v', Byte(Row), Byte(Column), WorkPage);
  if MarkOf(Club, Week) > 1 then
    DrawResult(ResultOf(Club, Week), Byte(Row), Column - 8);
  if MarkOf(Club, SecondWeek) > 1 then
  begin
    DrawResult(ResultOf(FixtureOf(Club, Week)^.Opponent, SecondWeek), Byte(Row), Column + 9);
    DrawAggregate(Club, Week, SecondWeek, Row - 1, Column);
  end;
end;

{ 192D, 19EB. The leg played away (0) or at home (1). }
function LegAt(Club, Week, SecondWeek: Word; Home: Byte): Word;
begin
  if FixtureOf(Club, Week)^.Venue and $F = Home then
    LegAt := Week
  else
    LegAt := SecondWeek;
end;

{ Goals away from home: the club's own, and those against it at home. }
procedure CountAwayGoals(Club, Week, SecondWeek: Word; var Own, Against: Byte);
begin
  Own := ResultOf(Club, LegAt(Club, Week, SecondWeek, 0)) and $F;
  Against := ResultOf(Club, LegAt(Club, Week, SecondWeek, 1)) shr 4;
end;

{ 197C }
function IsLevelOnAwayGoals(Club, Week, SecondWeek: Word): Boolean; [public, alias: 'IsLevelOnAwayGoals'];
var
  Total: TNibbles;
  Own, Against: Byte;
begin
  AddLegs(Club, Week, SecondWeek, Total);
  CountAwayGoals(Club, Week, SecondWeek, Own, Against);
  IsLevelOnAwayGoals := (Total[0] = Total[1]) and (Own = Against);
end;

{ 1A3A }
function IsAggregateWinner(Club, Week, SecondWeek: Word): Boolean; [public, alias: 'IsAggregateWinner'];
var
  Total: TNibbles;
  Own, Against: Byte;
begin
  AddLegs(Club, Week, SecondWeek, Total);
  CountAwayGoals(Club, Week, SecondWeek, Own, Against);
  IsAggregateWinner := (Total[0] > Total[1])
    or ((Total[0] = Total[1]) and (Own > Against))
    or (IsLevelOnAwayGoals(Club, Week, SecondWeek) and (MarkOf(Club, SecondWeek) = 8));
end;

{ 1AEE }
function InLeagueNation(Club: Word): Boolean; [public, alias: 'InLeagueNation'];
begin
  InLeagueNation := ClubNations^[Club] = LeagueNation;
end;

{ 1BF9. Pages of sixteen nations. }
function ChooseNation(Nation: Byte): Byte; [public, alias: 'ChooseNation'];
var
  Top: Word;
  Line: Byte;

  { 1B12 }
  procedure FindPage;
  begin
    Top := 1;
    Line := 1;
    if Nation <> 0 then
    begin
      Line := Byte((Nation - 1) mod 16 + 1);
      Top := Nation - Line + 1;
    end;
  end;

  { 1B5B }
  procedure ShowPage;
  var
    I, Row: Word;
  begin
    DrawScreen(Screen_7076, WorkPage);
    TextColour := 2;
    Row := 4;
    for I := Top to Top + 15 do
    begin
      DrawText(NationNames[I], Byte(Row), 58, WorkPage);
      Inc(Row);
    end;
    Highlight(Line + 3, 57, 17);
    ShowMoreMarks(Line + Top - 1, 1, 132, 21, 58);
  end;

begin
  DrawScreen(Screen_6322, WorkPage);
  FindPage;
  repeat
    ShowPage;
    ShowWorkPage;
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
  ChooseNation := Byte(Line + Top - 1);
end;

{ ---- Staff and players by name ---- }

{ 1CDE }
procedure DrawStaffRating(Number: Word; Row, Column: Byte); [public, alias: 'DrawStaffRating'];
var
  Kind, Grade: Byte;
  Ability: Word;
  S: string15;
begin
  Kind := Byte(Max(Staff^[Number].Kind, 1));               { a manager is rated like an assistant }
  Ability := Staff^[Number].Ability;
  if Ability > 176 then
    Ability := 176;
  if (Number = 958) and (LeagueNation = 9) then
    S := 'Large chin'
  else
  begin
    if Kind <> Assistant then
      Grade := StaffGrades[ShortInt(Kind)][(Integer(Ability) - 1) div 16 + 1]
    else
      Grade := AssistantGrades[(Integer(Ability) - 1) div 8 + 1];
    S := RatingWords[Grade];
  end;
  S[1] := UpperCase(S[1]);
  DrawRight(S, Row, Column, WorkPage);
end;

{ 1DF0 }
procedure DrawStaffRight(Number: Word; Row: Byte; Column: Word); [public, alias: 'DrawStaffRight'];
begin
  DrawRight(StaffNames^[Number], Row, Byte(Column), WorkPage);
  DrawRight(Chr(StaffInitials^[Number]), Row, Byte(Column - Length(StaffNames^[Number]) - 1), WorkPage);
end;

{ 1E54 }
procedure DrawStaffName(Number: Word; Row: Byte; Column: Word); [public, alias: 'DrawStaffName'];
begin
  DrawText(Chr(StaffInitials^[Number]), Row, Byte(Column), WorkPage);
  DrawText(StaffNames^[Number], Row, Byte(Column + 2), WorkPage);
end;

{ 1EA6 }
procedure ShowClubStaff(Club: Word);
var
  Kind, Row: Byte;
  Number: Word;
  C: PClub;
begin
  C := @Clubs^[Club];
  DrawScreen(Screen_39AA, WorkPage);
  DrawClubName(Club, 2, 34);
  Row := 4;
  for Kind := Manager_ to Chairman do
  begin
    Number := C^.Staff[Kind];
    if Number <> 0 then
    begin
      DrawStaffRight(Number, Row, 53);
      DrawRight(NationNames[StaffNations^[Number]], Byte(Row + 1), 53, WorkPage);
      DrawStaffRating(Number, Byte(Row + 2), 53);
    end;
    Inc(Row, 4);
  end;
end;

{ 443C }
procedure Surname(var S: string; Player: Word); [public, alias: 'Surname'];
var
  T: string10;
  First, Next: Word;
begin
  First := PlayerNameOffsets^[Player];
  Next := PlayerNameOffsets^[Player + 1];
  MoveBytes(PByteArray(PlayerNamePool)^[First], T[1], Next - First);
  T[0] := Chr(Next - First);
  S := T;
end;

{ 1F51 }
procedure DrawListedPlayer(Player, Row, Column: Word); [public, alias: 'DrawListedPlayer'];
var
  P: ^TPlayer;
  S: string10;
begin
  P := @Players^[Player];
  if Player = 0 then
    Exit;
  DrawTextIn(Byte(NameColour(Player, P^.Position)), Chr(PlayerInitials^[Player]), Byte(Row), Byte(Column), WorkPage);
  Surname(S, Player);
  DrawText(S, Byte(Row), Byte(Column + 2), WorkPage);
  DrawTextIn(PositionColours[P^.Position], Chr(PositionLetters[P^.Position]), Byte(Row), Byte(Column + 14), WorkPage);
end;

{ ---- Tables ---- }

{ 2261 }
procedure CountLeagueGame(Club, Week: Word); [public, alias: 'CountLeagueGame'];
var
  Goals: TNibbles;
  Opponent: Word;
  Home, Guest: ^TTableRow;

  { 206F. The longest runs of a club and of its division. }
  procedure KeepRuns(Club: Word);
  var
    H: ^TClubHistory;
    Division: ShortInt;

    { 2011 }
    procedure Keep(Games: Byte; Kind: Word);
    begin
      if GameState^.FormGames[Division, Kind] < Games then
      begin
        GameState^.FormClubs[Division, Kind] := Byte(Club);
        GameState^.FormGames[Division, Kind] := Games;
      end;
    end;

  begin
    H := @ClubHistories^[Club];
    Division := DivisionOf(Club);
    if H^.Wins[1] > H^.Wins[0] then
      H^.Wins[0] := H^.Wins[1];
    if H^.Defeats[1] > H^.Defeats[0] then
      H^.Defeats[0] := H^.Defeats[1];
    if H^.WithoutWin[1] > H^.WithoutWin[0] then
      H^.WithoutWin[0] := H^.WithoutWin[1];
    if H^.WithoutDefeat[1] > H^.WithoutDefeat[0] then
      H^.WithoutDefeat[0] := H^.WithoutDefeat[1];
    Keep(H^.Wins[1], 1);
    Keep(H^.Defeats[1], 2);
    Keep(H^.WithoutWin[1], 3);
    Keep(H^.WithoutDefeat[1], 4);
  end;

  { 219F }
  procedure CountWin(Winner, Loser: Word);
  var
    H: ^TClubHistory;
    C: PClub;
  begin
    H := @ClubHistories^[Winner];
    Inc(H^.Wins[1]);
    Inc(H^.WithoutDefeat[1]);
    H^.WithoutWin[1] := 0;
    H^.Defeats[1] := 0;
    H := @ClubHistories^[Loser];
    Inc(H^.Defeats[1]);
    Inc(H^.WithoutWin[1]);
    H^.Wins[1] := 0;
    H^.WithoutDefeat[1] := 0;
    C := @Clubs^[Winner];
    Inc(C^.RecentPoints, 2);
  end;

  procedure CountDraw(Club: Word);
  var
    H: ^TClubHistory;
    C: PClub;
  begin
    H := @ClubHistories^[Club];
    Inc(H^.WithoutDefeat[1]);
    Inc(H^.WithoutWin[1]);
    H^.Defeats[1] := 0;
    H^.Wins[1] := 0;
    C := @Clubs^[Club];
    Inc(C^.RecentPoints);
  end;

begin
  UnpackNibbles(ResultOf(Club, Week), Goals);
  Opponent := FixtureOf(Club, Week)^.Opponent;
  Home := @LeagueTable^[Club];
  Guest := @LeagueTable^[Opponent];
  Inc(Home^.Played);
  Inc(Guest^.Played);
  Inc(Home^.GoalsFor, Goals[0]);
  Inc(Guest^.GoalsAgainst, Goals[0]);
  Inc(Home^.GoalsAgainst, Goals[1]);
  Inc(Guest^.GoalsFor, Goals[1]);
  if Goals[0] > Goals[1] then
  begin
    CountWin(Club, Opponent);
    Inc(Home^.HomeWins);
    Inc(Home^.Points, PointsForWin);
    Inc(Guest^.AwayLosses);
  end
  else if Goals[0] = Goals[1] then
  begin
    CountDraw(Club);
    CountDraw(Opponent);
    Inc(Home^.HomeDraws);
    Inc(Home^.Points);
    Inc(Guest^.AwayDraws);
    Inc(Guest^.Points);
  end
  else
  begin
    CountWin(Opponent, Club);
    Inc(Guest^.AwayWins);
    Inc(Guest^.Points, PointsForWin);
    Inc(Home^.HomeLosses);
  end;
  KeepRuns(Club);
  KeepRuns(Opponent);
end;

{ 2423. A win is always two points here. }
procedure CountGroupGame(Club, Week: Word); [public, alias: 'CountGroupGame'];
var
  Goals: TNibbles;
  I, HomePlace, GuestPlace: Word;
  Home, Guest: ^TTableRow;
begin
  UnpackNibbles(ResultOf(Club, Week), Goals);
  for I := 1 to 8 do
    if GroupClubs[I] = Club then
      HomePlace := I;
  for I := 1 to 8 do
    if FixtureOf(Club, Week)^.Opponent = GroupClubs[I] then
      GuestPlace := I;
  Home := @GroupTables^[HomePlace];
  Guest := @GroupTables^[GuestPlace];
  Inc(Home^.Played);
  Inc(Guest^.Played);
  Inc(Home^.GoalsFor, Goals[0]);
  Inc(Guest^.GoalsAgainst, Goals[0]);
  Inc(Home^.GoalsAgainst, Goals[1]);
  Inc(Guest^.GoalsFor, Goals[1]);
  if Goals[0] > Goals[1] then
  begin
    Inc(Home^.HomeWins);
    Inc(Home^.Points, 2);
    Inc(Guest^.AwayLosses);
  end
  else if Goals[0] = Goals[1] then
  begin
    Inc(Home^.HomeDraws);
    Inc(Home^.Points);
    Inc(Guest^.AwayDraws);
    Inc(Guest^.Points);
  end
  else
  begin
    Inc(Home^.HomeLosses);
    Inc(Guest^.AwayWins);
    Inc(Guest^.Points, 2);
  end;
end;

{ ---- A club's worth, its ground and its crowd ---- }

{ 25BB. Before the first table a club's place is taken from its first player's Nature. }
function Strength(Club: Word): Integer; [public, alias: 'Strength'];
var
  C: PClub;
  Place: Integer;
begin
  C := @Clubs^[Club];
  if C^.Place = 0 then
    Place := Players^[C^.Squad[1]].Nature
  else
    Place := C^.Place;
  Strength := 193 - C^.Rank - Place;
end;

{ 261D }
function ClubTarget(Club: Word): Word; [public, alias: 'ClubTarget'];
begin
  ClubTarget := Word(17 - Clubs^[Club].Place + TargetBases[DivisionOf(Club)]);
end;

{ 2660. A thousand for each thousand places. }
function GroundCosts(Club: Word): LongInt; [public, alias: 'GroundCosts'];
begin
  GroundCosts := LongInt(GroundSizes[Club]) * 1000;
end;

function SupportStep(Club: Word): Word;
begin
  SupportStep := Word(Min(11, Support[Club] div 18));
end;

{ 2695. How many come for the sake of a club. }
function FollowersOf(Club: Word): LongInt;
var
  Fixture: PFixture;
  Weight, Place: Word;
  Amount: LongInt;
  Extra: Word;
begin
  Fixture := FixtureOf(Club, GameState^.Week);
  if Competitive = 0 then
    Weight := 8
  else if Fixture^.Kind = 0 then
    Weight := 12
  else
    Weight := 15;
  Extra := RandomNumber(999);
  Amount := CrowdFactors[Ord(Fixture^.Venue and $F <> 0), SupportStep(Club)];
  Amount := Amount * Support[Club] * Weight;
  Place := Clubs^[Club].Place;
  FollowersOf := Amount * Integer(31 - Place) div 30 + Extra;
end;

{ 27AE. The crowd of the match, and the managers' share of the gate. }
procedure CountCrowd; [public, alias: 'CountCrowd'];
var
  Fixture: PFixture;
  Manager, Limit, Extra: Word;

  procedure CountGate(Manager: Word);
  var
    Price, Thousands: LongInt;
    M: ^TManager;
    Logs: ^TManagerLog;
    Log: ^TWeekLog;
  begin
    Price := TicketPrices[DivisionOf(MatchClubs[1])];
    Price := Price + TicketExtras[ShortInt(Fixture^.Kind)];
    M := @Managers^[Manager];
    M^.Gate := Crowd * Price div 2;
    Thousands := Crowd div 1000;
    Logs := @ManagerLogs^[Manager];
    Log := @Logs^[GameState^.Week];
    Log^.Club := ManagerClubs[Manager];
    Log^.Thousands := Byte(Thousands);
    Log^.Rest := Word(Crowd - Thousands * 1000);
  end;

begin
  Fixture := FixtureOf(MatchClubs[1], GameState^.Week);
  Crowd := FollowersOf(MatchClubs[0]);
  Crowd := Crowd + FollowersOf(MatchClubs[1]);
  if Fixture^.Venue and $F = 1 then
  begin
    if GroundCosts(MatchClubs[1]) < Crowd then
    begin
      Extra := RandomNumber(50);
      Crowd := GroundCosts(MatchClubs[1]) + 1 - Extra;
    end;
  end
  else
  begin
    Limit := NeutralCrowds[Ord((Fixture^.Kind = 3) or (Fixture^.Kind = 4))];
    if Limit < Crowd div 1000 then
    begin
      Extra := RandomNumber(500);
      Crowd := LongInt(Limit) * 1000 - Extra;
    end;
  end;
  for Manager := 1 to 2 do
    if (ManagerClubs[Manager] = MatchClubs[1]) or (ManagerClubs[Manager] = MatchClubs[0]) then
      CountGate(Manager);
end;

{ 29DC. Between seasons the grounds of the first three divisions grow. }
procedure GrowGrounds; [public, alias: 'GrowGrounds'];
var
  Club: Word;
  Division: ShortInt;
begin
  for Club := 1 to ClubCount do
    if not IsManaged(Club) then
    begin
      Division := DivisionOf(Club);
      if Division < 3 then
        if GroundTargets[Division] > GroundSizes[Club] then
          Inc(GroundSizes[Club], 5);
    end;
end;

{ 35D3. Funds with the transfers of the week. }
function AvailableMoney(Manager: Word): LongInt;
var
  M: ^TManager;
begin
  M := @Managers^[Manager];
  AvailableMoney := M^.Funds - M^.PlayersBought - M^.Contracts + M^.PlayersSold;
end;

{ 2D19. One week of building; Ins on the cash flow screen orders it. }
procedure StepGroundWork(Manager: Word);
var
  M: ^TManager;
  S: string10;
  Club: Word;

  { 2A2F }
  procedure ShowNotice(const Screen);
  begin
    DrawScreen(Screen, WorkPage);
    TextColour := 15;
    DrawStaffName(GameState^.ManagerStaff[Manager], 25, 1);
    ShowWorkPage;
  end;

  { 2AA3 }
  procedure OrderGround;
  var
    Thousands, Costs: LongInt;
    Most, Choice: Byte;
    S: string20;
  begin
    Most := Byte(150 - GroundSizes[Club]);
    Thousands := Most;
    while AvailableMoney(Manager) - Thousands * ThousandPlaces < -OverdraftLimit(Club) do
      Dec(Thousands);
    Most := Byte(Thousands);
    Thousands := 1;
    repeat
      Choice := Byte(Thousands);
      DrawScreen(Screen_331E, WorkPage);
      GetMoneyText(S, Thousands * 1000);
      DrawTextIn(11, S, 25, 16, WorkPage);
      GetMoneyText(S, Thousands * ThousandPlaces);
      DrawText(S, 25, 42, WorkPage);
      VisiblePage^[25] := WorkPage^[25];
      ReadKey;
      if KeyCode = KeyUp then                    { up is more }
        SetKeyCode(KeyDown)
      else if KeyCode = KeyDown then
        SetKeyCode(KeyUp);
      StepByteRound(Choice, Most);
      Thousands := Choice;
      if KeyCode = KeyEscape then
        Exit;
    until KeyCode = KeyEnter;
    ShowMessage('Ok...improvements will take a few months');
    M^.GroundExtension := Word(Thousands);
    Costs := Thousands * ThousandPlaces;
    Dec(M^.Funds, Costs);
    Inc(M^.GroundMaintenance, Costs);
    Inc(M^.TotalOut, Costs);
    M^.ExtensionWeeks := 29;
  end;

begin
  M := @Managers^[Manager];
  Club := ManagerClubs[Manager];
  if Club = 0 then
    Exit;
  SaveLine;
  if M^.ExtensionWeeks > 0 then
  begin
    Dec(M^.ExtensionWeeks);
    if M^.ExtensionWeeks = 0 then
    begin
      ShowNotice(Screen_32DA);
      WaitForKey([Chr(KeyEscape)]);
      Inc(GroundSizes[Club], Byte(M^.GroundExtension));
      M^.GroundExtension := 0;
    end
    else if KeyCode = KeyInsert then
    begin
      NumberText(S, M^.ExtensionWeeks);
      ShowMessage('Your stadium will be ready in ' + S + ' weeks');
    end;
  end
  else if KeyCode = KeyInsert then
    if not ReportIf(GroundSizes[Club] >= 150, 'Your stadium is as big as it''s going to get!!') then
      if not ReportIf(AvailableMoney(Manager) - ThousandPlaces <= -OverdraftLimit(Club), 'You don''t have enough money') then
        OrderGround;
  RestoreLine;
end;

{ ---- The club panel ---- }

{ 2E5A }
procedure ShowClubDetails(Club: Word; Mode: Byte);
var
  I: Word;
  C: PClub;
  S: string10;

  procedure DrawNumber(Value: LongInt; Row: Byte);
  begin
    NumberText(S, Value);
    DrawRight(S, Row, 53, WorkPage);
  end;

begin
  C := @Clubs^[Club];
  DrawScreen(Screen_23D8, WorkPage);
  for I := 1 to 3 do
    DrawTextIn(KitColours[Club, I - 1], #2, 6, KitColumns[I], WorkPage);
  DrawClubRight(Club, 4, 53);
  DrawRight(NationNames[ClubNations^[Club]], 8, 53, WorkPage);
  DrawRight(DivisionNames[C^.Division], 10, 53, WorkPage);
  DrawNumber(C^.Place, 12);
  DrawNumber(GroundCosts(Club), 14);
  DrawRight(RatingWords[SupportGrades[SupportStep(Club)]], 16, 53, WorkPage);
  DrawNumber(C^.SquadCount, 18);
  if (Mode <> 0) or IsManaged(Club) or (GameState^.JobOffers[1] = Club) or (GameState^.JobOffers[2] = Club) then
  begin
    DrawScreen(Screen_2522, WorkPage);
    TextColour := $70;
    if IsManaged(Club) then
      DrawMoney(Managers^[Ord(ManagerClubs[1] <> Club) + 1].Funds, 20, 54)
    else
      DrawMoney(StartingFunds(Club), 20, 54);
    DrawMoney(OverdraftLimit(Club), 22, 54);
  end;
end;

{ 3068 }
procedure NextClubView; [public, alias: 'NextClubView'];
begin
  SetKeyCode(KeyDown);
  StepByteRound(ClubView, 3);
end;

{ 307E. Always divided by eleven. }
procedure AverageTeam(Club: Word);
var
  I, Player: Word;
  R: ^TPlayerRecord;
begin
  TeamConfidence := 0;
  TeamFitness := 0;
  TeamHardness := 0;
  TeamEnergy := 0;
  for I := 1 to 11 do
  begin
    Player := SquadOf(Club)^[I];
    if CannotPlay(Player) then
      Continue;
    R := @PlayerRecords^[Player];
    Inc(TeamConfidence, Word(Min(R^.Confidence, 32)));
    if R^.Energy > 0 then
      Inc(TeamFitness, Word(R^.Fitness));
    Inc(TeamHardness, Hardness(Player));
    Inc(TeamEnergy, Word(R^.Energy));
  end;
  TeamConfidence := TeamConfidence div 11;
  TeamFitness := TeamFitness div 11;
  TeamHardness := TeamHardness div 11;
  TeamEnergy := TeamEnergy div 11;
  if TeamConfidence < 1 then
    TeamConfidence := 1;
end;

{ 317F. A bar for each line, and what the eleven would cost. }
procedure ShowTeamStrength(Club: Word);
var
  I, Player: Word;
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
  begin
    Player := SquadOf(Club)^[I];
    if Player <> 0 then
      if Players^[Player].Age > 17 then
        Value := Value + PriceOf(Player);
  end;
  TextColour := $70;
  DrawMoney(Value, 14, 54);
end;

{ 3283 }
procedure ShowTeamView(Club: Word); [public, alias: 'ShowTeamView'];
var
  I: Word;
  S: string10;
begin
  ClubView := 3;
  DrawScreen(Screen_3B82, WorkPage);
  DrawClubName(Club, 1, 23);
  for I := 1 to 8 do
    DrawRight(TacticsWords[I, Ord(BitSet(I, Clubs^[Club].Tactics))], Byte(I + 15), 53, WorkPage);
  GetFormationText(S, Club);
  DrawRight(S, 2, 53, WorkPage);
  AverageTeam(Club);
  DrawRight(RatingWords[ConfidenceGrades[TeamConfidence]], 4, 53, WorkPage);
  DrawRight(RatingWords[FitnessGrades[TeamFitness]], 5, 53, WorkPage);
  DrawRight(RatingWords[EnergyGrades[TeamEnergy]], 6, 53, WorkPage);
  DrawRight(RatingWords[HardnessGrades[TeamHardness]], 7, 53, WorkPage);
  ShowTeamStrength(Club);
end;

{ 33BA }
procedure DrawClubView(Club: Word; Mode: Byte); [public, alias: 'DrawClubView'];
begin
  DrawScreen(Screen_132E, WorkPage);
  DrawScreen(Screen_6346, WorkPage);
  case ClubView of
    1: ShowClubDetails(Club, Mode);
    2: ShowClubStaff(Club);
    3: ShowTeamView(Club);
  end;
end;

{ ---- Money ---- }

{ 3411 }
procedure PayCupPrize(Manager, Week: Word; Cup: Byte); [public, alias: 'PayCupPrize'];
var
  Fixture: PFixture;
begin
  if ManagerClubs[Manager] = 0 then
    Exit;
  Fixture := FixtureOf(ManagerClubs[Manager], Week);
  if (Fixture^.Opponent <> 0) and (Fixture^.Kind = Cup) then
    Inc(Managers^[Manager].PrizeMoney, LongInt(CupPrizes[ShortInt(Fixture^.Kind)]) * 1000);
end;

{ 34DB }
function StartingFunds(Club: Word): LongInt; [public, alias: 'StartingFunds'];
var
  Value: LongInt;
begin
  Value := LongInt(AbilityAt(Club, Chairman)) * 2;
  Value := Value + Support[Club] + Strength(Club);
  StartingFunds := Value * 800;
end;

{ 3555 }
function ClubValue(Club: Word): LongInt;
begin
  ClubValue := LongInt(Integer(AbilityAt(Club, Chairman) + Strength(Club)) div 2) * 10000;
end;

{ 35AE }
function OverdraftLimit(Club: Word): LongInt; [public, alias: 'OverdraftLimit'];
begin
  OverdraftLimit := ClubValue(Club) * 2;
end;

{ 3615 }
function IsOverdrawn(Manager: Word): Boolean; [public, alias: 'IsOverdrawn'];
var
  Money: LongInt;
begin
  IsOverdrawn := False;
  if ManagerClubs[Manager] = 0 then
    Exit;
  Money := AvailableMoney(Manager);
  if Money < 0 then
    IsOverdrawn := -Money > OverdraftLimit(ManagerClubs[Manager]);
end;

{ 36EA. Everybody with a contract goes on the transfer list. }
procedure SettleDebt(Manager: Word); [public, alias: 'SettleDebt'];
var
  Count: Word;
  Line: TLine;

  { 3674 }
  procedure ListAll(var Squad: TSquad);
  var
    I, Player: Word;
    R: ^TPlayerRecord;
  begin
    for I := 1 to 20 do
    begin
      Player := Squad[I];
      if Player = 0 then
        Continue;
      if Players^[Player].Age <= 17 then
        Continue;
      R := @PlayerRecords^[Player];
      if (R^.ContractWeeks > 0) and (R^.ContractStatus <> Listed) then
      begin
        R^.ContractStatus := Listed;
        Inc(Count);
      end;
    end;
  end;

begin
  Count := 0;
  ListAll(SquadOf(ManagerClubs[Manager])^);
  ListAll(ReserveSquad(Manager)^);
  if Count = 0 then
    Exit;
  MoveBytes(VisiblePage^[25], Line, SizeOf(Line));
  DrawScreen(Screen_2E6A, WorkPage);
  DrawClubName(ManagerClubs[Manager], 25, 1);
  ShowBottomLine;
  WaitForKey([Chr(KeyEscape)]);
  MoveBytes(Line, VisiblePage^[25], SizeOf(Line));
end;

{ 37D5 }
function IsMoneyRefused(Manager: Word; Price: LongInt): Boolean; [public, alias: 'IsMoneyRefused'];
begin
  IsMoneyRefused := ReportIf(AvailableMoney(Manager) - Price < -OverdraftLimit(ManagerClubs[Manager]) - 20000,
    'Your chairman won''t release the money');
end;

{ 382A }
function DirectorsGift(Club: Word): LongInt; [public, alias: 'DirectorsGift'];
begin
  DirectorsGift := ClubValue(Club) div 4;
end;

{ 384F }
procedure ShowCashflow; [public, alias: 'ShowCashflow'];
var
  Club: Word;
  M: ^TManager;
begin
  Club := ManagerClubs[GameState^.ActiveManager];
  if Club = 0 then
    Exit;
  DrawScreen(Screen_7CC4, WorkPage);
  DrawClubName(Club, 2, 21);
  M := @Managers^[GameState^.ActiveManager];
  TextColour := $70;
  DrawMoney(M^.GateShown, 6, 38);
  DrawMoney(M^.PrizeMoneyShown, 8, 38);
  DrawMoney(M^.TVCoverage, 10, 38);
  DrawMoney(M^.RadioCoverage, 12, 38);
  DrawMoney(M^.PlayersSoldShown, 14, 38);
  DrawMoney(M^.Sponsorship, 16, 38);
  DrawMoney(M^.HandOut, 18, 38);
  DrawMoney(M^.TotalIn, 20, 38);
  TextColour := $40;
  DrawMoney(M^.PlayerSalaries, 4, 79);
  DrawMoney(M^.WinBonuses, 6, 79);
  DrawMoney(M^.StaffSalaries, 8, 79);
  DrawMoney(M^.GroundMaintenance, 10, 79);
  DrawMoney(M^.PlayersBoughtShown, 12, 79);
  DrawMoney(M^.ContractsShown, 14, 79);
  DrawMoney(M^.Interest, 16, 79);
  DrawMoney(M^.Sundries, 18, 79);
  DrawMoney(M^.TotalOut, 20, 79);
  TextColour := $50;
  DrawMoney(OverdraftLimit(Club), 23, 79);
  DrawMoney(M^.Funds, 23, 38);
  ShowWorkPage;
  ReadKey;
  StepGroundWork(GameState^.ActiveManager);
end;

{ ---- Games and weeks ---- }

{ 3A62. The next week blinks. }
procedure DrawWeekDate(Week: Word; Row: Byte; Column: Word); [public, alias: 'DrawWeekDate'];
var
  S: string10;
begin
  DrawTextIn(Byte(g_0DA2[Ord(WeekKinds[Week] = 0)] + Ord(GameState^.Week + 1 = Week) * 128),
    MonthNames[WeekMonths[Week]], Row, Byte(Column - 4), WorkPage);
  if WeekDays[Week] <> 0 then
  begin
    NumberText(S, WeekDays[Week]);
    DrawText(S, Row, Byte(Column), WorkPage);
  end;
end;

{ 3AF9. Late rounds of the cups are on neutral ground. }
procedure SetGame(ClubA, ClubB, Week, Kind, Mark: Byte); [public, alias: 'SetGame'];
var
  Neutral: Boolean;
  Fixture: PFixture;
begin
  Neutral := ((Kind = 3) and (Week > 25)) or ((Kind = 4) and (Week > 41)) or ((Kind = 6) and (Week = 57))
    or ((Kind = 7) and (Week = 48));
  Fixture := FixtureOf(ClubA, Week);
  Fixture^.Opponent := ClubB;
  Fixture^.Kind := Kind;
  Fixture^.Venue := Byte(HomeMarks[Ord(Neutral)] + Mark shl 4);
  Fixture := FixtureOf(ClubB, Week);
  Fixture^.Opponent := ClubA;
  Fixture^.Kind := Kind;
  Fixture^.Venue := Byte(AwayMarks[Ord(Neutral)] + Mark shl 4);
end;

{ ClubOrder by rank, with six groups of eight clubs changed over (3BE2). }
procedure ShuffleRanks(const Order: TClubBytes);
var
  I, Way: Word;
begin
  for I := 1 to ClubCount do
    ClubOrder[Clubs^[Order[I]].Rank] := Order[I];
  Way := RandomNumber(3);
  for I := 1 to 6 do
    SwapBytes(ClubOrder[ShuffleFrom[Way, I]], ClubOrder[ShuffleTo[Way, I]], 8);
end;

{ 3CCD. One round of friendlies for the clubs without a game. }
procedure ArrangeFriendlies(Week: Word); [public, alias: 'ArrangeFriendlies'];
var
  Order: TClubBytes;
  A, B, Group, ClubA, ClubB, Round: Word;

  { 3C45 }
  function Accepts: Boolean;
  begin
    Accepts := False;
    if not GameState^.Options[3] then
      Exit;
    SaveLine;
    DrawScreen(Screen_26D0, WorkPage);
    DrawClubRight(ClubA, 25, 49);
    DrawClubName(ClubB, 25, 53);
    DrawWeekDate(Week, 25, 29);
    ShowBottomLine;
    WaitForKey([Chr(KeyEscape)]);
    RestoreLine;
    Accepts := True;
  end;

begin
  MoveBytes(ClubOrder, Order, SizeOf(Order));
  ShuffleRanks(Order);
  Round := RandomNumber(30);
  for A := 1 to 16 do
    for B := 1 to 16 do
      if (Meetings[A, B] <> 0) and (Meetings[A, B] = Round) then
        for Group := 1 to 11 do
        begin
          ClubA := ClubOrder[GroupStarts[Group] + A];
          ClubB := ClubOrder[GroupStarts[Group] + B];
          if (DivisionOf(ClubA) >= 5) and (DivisionOf(ClubB) >= 5) then
            Continue;
          if (FixtureOf(ClubA, Week)^.Opponent = 0) and (FixtureOf(ClubB, Week)^.Opponent = 0) then
            if (not IsManaged(ClubA) and not IsManaged(ClubB)) or Accepts then
              SetGame(Byte(ClubA), Byte(ClubB), Byte(Week), 2, 0);
        end;
  MoveBytes(Order, ClubOrder, SizeOf(ClubOrder));
end;

{ 3F79. Four weeks of friendlies by rank, then thirty rounds in each of the five divisions. }
procedure SetUpLeague; [public, alias: 'SetUpLeague'];
var
  A, B, Group, Manager: Word;

  { 3E6F }
  procedure SetUpFriendlies;
  var
    Order: TClubBytes;
    A, B, Group, Week: Word;
  begin
    MoveBytes(ClubOrder, Order, SizeOf(Order));
    ShuffleRanks(Order);
    for Week := 1 to 4 do
      for A := 1 to 16 do
        for B := 1 to 16 do
          if (Meetings[A, B] <> 0) and (Meetings[A, B] = FriendlyRounds[Week]) then
            for Group := 1 to 11 do
              SetGame(ClubOrder[GroupStarts[Group] + A], ClubOrder[GroupStarts[Group] + B], Byte(Week), 1, 0);
    MoveBytes(Order, ClubOrder, SizeOf(ClubOrder));
  end;

begin
  SetUpFriendlies;
  for A := 1 to 16 do
    for B := 1 to 16 do
      if Meetings[A, B] <> 0 then
        for Group := 1 to 5 do
          SetGame(ClubOrder[GroupStarts[Group] + A], ClubOrder[GroupStarts[Group] + B], LeagueWeeks[Meetings[A, B]], 0, 0);
  for Manager := 1 to 2 do
    if ManagerClubs[Manager] <> 0 then
      Clubs^[ManagerClubs[Manager]].Marked := 1;
end;

{ 403F }
function IsFreeWeek(Club, Week: Word): Boolean; [public, alias: 'IsFreeWeek'];
begin
  IsFreeWeek := (Week = WeekCount) or (FixtureOf(Club, Week)^.Opponent = 0);
end;

{ 4079. A club and its next opponent; the managers' own games stay marked. }
procedure ToggleMarked(Club: Word); [public, alias: 'ToggleMarked'];
var
  Opponent: Word;
  C: PClub;
begin
  if IsFreeWeek(Club, GameState^.Week + 1) then
    Exit;
  Opponent := FixtureOf(Club, GameState^.Week + 1)^.Opponent;
  asm
    cld                              { as after the sets the original builds here }
  end;
  if IsManaged(Lo(Club)) or IsManaged(Opponent) then
    Exit;
  C := @Clubs^[Club];
  C^.Marked := Ord(C^.Marked = 0);
  C := @Clubs^[Opponent];
  C^.Marked := Ord(C^.Marked = 0);
end;

{ 417A. Each game of the week once, by a club that is not away: in Entrants. }
procedure ListGames(Week: Word); [public, alias: 'ListGames'];
var
  Done: TFlags;
  I, Club: Word;
  Fixture: PFixture;
begin
  TransferCount := 0;
  FillBytes(Done[1], ClubCount, 0);
  for I := 1 to ClubCount do
  begin
    Club := ClubOrder[I];
    Fixture := FixtureOf(Club, Week);
    if (Fixture^.Opponent <> 0) and (Fixture^.Venue and $F <> 0) and (Done[Club] = 0) then
    begin
      Done[Club] := 1;
      Done[Fixture^.Opponent] := 1;
      Inc(TransferCount);
      Entrants[TransferCount] := Byte(Club);
    end;
  end;
end;

{ 785F. The league's games, by name within each division. }
procedure PrepareResults(Week: Word); [public, alias: 'PrepareResults'];
var
  I: Word;

  function NameAt(Place: Word): PShortString;
  begin
    NameAt := @ClubNames^[Entrants[Place]];
  end;

  { As the original's comparison of strings. }
  function IsBefore(const A, B: string): Boolean;
  var
    I: Word;
  begin
    for I := 1 to Min(Length(A), Length(B)) do
      if A[I] <> B[I] then
      begin
        IsBefore := A[I] < B[I];
        Exit;
      end;
    IsBefore := Length(A) < Length(B);
  end;

  { 7767. GameName holds the middle name; the inner sorts overwrite it. }
  procedure Sort(First, Last: Word);
  var
    I, J: Word;
    Kept: Byte;
  begin
    I := First;
    J := Last;
    GameName := NameAt(Word(First + Last) shr 1)^;
    repeat
      while IsBefore(NameAt(I)^, GameName) do
        Inc(I);
      while IsBefore(GameName, NameAt(J)^) do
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
      Sort(First, J);
    if I < Last then
      Sort(I, Last);
  end;

begin
  ListGames(Week);
  for I := 1 to 5 do
    Sort(LeagueStarts[I], LeagueStarts[I] + 7);
end;

{ 4237 }
procedure ShowWeekFixtures(Week: Word); [public, alias: 'ShowWeekFixtures'];
var
  Line: Byte;
  I, Row, Top, Place, Club: Word;
  S: string20;
begin
  if Word(Week + 1) > WeekCount then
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
    DrawScreen(Screen_2906, WorkPage);
    DrawScreen(Screen_4342, WorkPage);
    NumberText(S, Week);
    DrawRightIn(11, S, 2, 24, WorkPage);
    Row := 6;
    Place := Line + Top - 1;
    for I := Top to Top + 15 do
      if I <= TransferCount then
      begin
        NumberText(S, I);
        DrawRightIn(5, S, Byte(Row), 17, WorkPage);
        Club := Entrants[I];
        if Clubs^[Club].Marked <> 0 then
          DrawTextIn(14, Tick, Byte(Row), 19, WorkPage);
        DrawGame(Club, Week, Row, 39);
        GetCompetitionText(S, FixtureOf(Club, Week)^.Kind, Byte(Week));
        DrawTextIn(5, S, Byte(Row), 62, WorkPage);
        Inc(Row);
      end;
    DrawScreen(Screen_1CFC, WorkPage);
    Highlight(Line + 5, 19, 1);
    ShowMoreMarks(Place, 1, TransferCount, 23, 22);
    ShowWorkPage;
    ReadKey;
    if KeyCode = KeyEnter then
      ToggleMarked(Entrants[Place])
    else
      ScrollList(Line, Top, 16, TransferCount);
  until KeyCode = KeyEscape;
end;

{ ---- Scorers ---- }

{ 449D }
procedure AddToList(Number: Word); [public, alias: 'AddToList'];
begin
  if TransferCount >= 400 then
    Exit;
  Inc(TransferCount);
  TransferList[TransferCount] := Number;
end;

{ 45F4 }
procedure FindTopScorers(var First: Word); [public, alias: 'FindTopScorers'];
var
  I, Club: Word;

  function GoalsAt(Place: Word): Word;
  begin
    GoalsAt := PlayerRecords^[TransferList[Place]].SeasonGoals;
  end;

  { 44BD. Most goals first. }
  procedure Sort(First, Last: Word);
  var
    I, J, Kept, Middle: Word;
  begin
    I := First;
    J := Last;
    Middle := GoalsAt(Word(First + Last) shr 1);
    repeat
      while GoalsAt(I) > Middle do
        Inc(I);
      while GoalsAt(J) < Middle do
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
        if not IsGoalkeeper(Squad[I]) then
          AddToList(Squad[I]);
  end;

begin
  TransferCount := 0;
  for I := First to First + 15 do
  begin
    Club := ClubOrder[I];
    ListOutfield(SquadOf(Club)^);
    if Club = ManagerClubs[1] then
      ListOutfield(ReserveSquad(1)^)
    else if Club = ManagerClubs[2] then
      ListOutfield(ReserveSquad(2)^);
  end;
  Sort(1, TransferCount);
  MoveBytes(TransferList, TopScorers[DivisionOf(ClubOrder[First]), 1], 40);
  Inc(First, 16);
end;

{ ---- What a player is worth and can do ---- }

{ 46B9. In a real match one of them is for the goalkeeper only. }
function ReplacementsLeft(Side: ShortInt): Word; [public, alias: 'ReplacementsLeft'];
begin
  ReplacementsLeft := Word(SubstitutesLeft[Side] + Competitive - KeeperReplaced[Side]);
end;

{ 46EC. Bars for 22 skills: Skill in the shape of position and Nature. }
procedure DrawPlayerRecord(Player: Word); [public, alias: 'DrawPlayerRecord'];
var
  P: ^TPlayer;
  I, Size, Part: Word;
begin
  DrawScreen(Screen_1D5E, WorkPage);
  if Player = 0 then
    Exit;
  P := @Players^[Player];
  TextColour := $70;
  Size := P^.Skill + 1;
  for I := 1 to 22 do
  begin
    Part := SkillShapes[P^.Nature, SkillsByPosition[P^.OwnPosition, I]];
    Part := Word(Part * Size) shr 8;
    FillColour(@WorkPage^[I + 1, 22], Lo(TextColour), Part);
  end;
end;

{ 479C }
function WageOf(Step: Word): LongInt; [public, alias: 'WageOf'];
begin
  WageOf := LongInt(MoneySteps[Step]) * 2;
end;

{ 47BD. Falls by a sixteenth for each year after 28, or 31 for a goalkeeper. }
function PriceOf(Player: Word): LongInt; [public, alias: 'PriceOf'];
var
  P: ^TPlayer;
  Limit: Integer;
  Sixteenths: Word;
  Value: LongInt;
begin
  P := @Players^[Player];
  Limit := PriceAges[Ord(P^.OwnPosition = 0)];
  if Limit < P^.Age then
    Sixteenths := Word(Max(16 - (P^.Age - Limit), 0))
  else
    Sixteenths := 16;
  Value := P^.Skill;
  Value := Value + DivisionValues[DivisionOf(P^.Club)];
  if Value < 0 then
    Value := 0;
  if P^.OwnPosition <> 0 then
    if P^.Age <= P^.PeakAge + 2 then
      Value := Value + PlayerRecords^[Player].CareerGoals div 10;
  Value := Min(256, Value * Sixteenths div 16);
  PriceOf := LongInt(MoneySteps[Word(Value)]) * 1000;
end;

{ 4937 }
function SkillGuess(Player: Word): Byte; [public, alias: 'SkillGuess'];
var
  More, Less: Word;
  Value: Integer;
begin
  More := RandomNumber(6);
  Less := RandomNumber(6);
  Value := Integer(Players^[Player].Skill + More - Less);
  if Value > 255 then
    Value := 255
  else if Value < 4 then
    Value := 4;
  SkillGuess := Byte(Value);
end;

{ 4997 }
function CoachingBonus(Club: Word): Word; [public, alias: 'CoachingBonus'];
begin
  CoachingBonus := AbilityAt(Club, Manager_) shr 5 + AbilityAt(Club, Assistant) shr 4 + 16;
end;

{ 49EF. Of a club's manager and assistant. }
procedure ChangeStaffRatings(Club: Word; Change: Integer); [public, alias: 'ChangeStaffRatings'];
var
  Kind: Byte;
  Number: Word;
  Value: Integer;
  C: PClub;
begin
  C := @Clubs^[Club];
  for Kind := Manager_ to Assistant do
  begin
    Number := C^.Staff[Kind];
    if Number = 0 then
      Continue;
    Value := Integer(Staff^[Number].Ability + Change);
    if Value < 1 then
      Value := 1
    else if Value > 176 then
      Value := 176;
    Staff^[Number].Ability := Byte(Value);
  end;
end;

{ 4A7C }
procedure RaiseRating(Club, Gain: Word); [public, alias: 'RaiseRating'];
var
  C: PClub;
begin
  C := @Clubs^[Club];
  Inc(C^.RecentPoints, Byte(Gain));
  Inc(C^.Rating, Byte(Gain));
  ChangeStaffRatings(Club, Integer(Gain));
end;

{ 4AAA. 0..256: skill, energy and confidence, half of it out of position. An over-confident outfield player
  gains nothing from it; a goalkeeper gains 16, or with Strict loses a part. }
function PlayerStrength(Player: Word; Strict: Boolean): Integer; [public, alias: 'PlayerStrength'];
var
  Value: Integer;
  R: ^TPlayerRecord;
begin
  PlayerStrength := 0;
  if CannotPlay(Player) then
    Exit;
  R := @PlayerRecords^[Player];
  Value := Players^[Player].Skill + R^.Energy - 62;
  if R^.Confidence < 32 then
    Inc(Value, R^.Confidence)
  else if IsGoalkeeper(Player) then
    if Strict then
      Dec(Value, Value div ConfidentLosses[1])
    else
      Inc(Value, 16);
  if Value < 0 then
    Value := 0
  else if Value > 256 then
    Value := 256;
  if IsOutOfPosition(Player) then
    Value := Value div 2;
  PlayerStrength := Value;
end;

{ 4BAA }
procedure DrawStrength(Player, Row, Column: Word); [public, alias: 'DrawStrength'];
var
  Grade: Word;
begin
  Grade := Word(PlayerStrength(Player, True)) shr 4;
  if Grade > 16 then
    Grade := 16;
  if (Grade = 0) and CannotPlay(Player) then
    DrawText('Can''t play', Byte(Row), Byte(Column), WorkPage)
  else if Players^[Player].Age < 18 then
    DrawText('too young to tell', Byte(Row), Byte(Column), WorkPage)
  else
  begin
    DrawText(RatingWords[StrengthGrades[Grade]], Byte(Row), Byte(Column), WorkPage);
    FillColour(@WorkPage^[Row, Column], $70, Grade);
  end;
end;

{ 4C6C }
procedure DrawPerformance(Value: Integer; Row, Column: Word); [public, alias: 'DrawPerformance'];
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
  DrawTextIn(6, RatingWords[PerformanceGrades[Grade]], Byte(Row), Byte(Column), WorkPage);
  FillColour(@WorkPage^[Row, Column], $70, Grade);
end;

{ 4D22. Inches. The difference between players comes from the letters of the surnames: the player's number
  is used as a place in their pool. }
function HeightOf(Player: Word): Word; [public, alias: 'HeightOf'];
begin
  HeightOf := Heights[Players^[Player].OwnPosition] + PByteArray(PlayerNamePool)^[Player] mod 6;
end;

{ 4D6C. A youth is softer by three for each year under 18. }
function Hardness(Player: Word): Byte; [public, alias: 'Hardness'];
var
  P: ^TPlayer;
  Value: Integer;
begin
  P := @Players^[Player];
  if P^.Age < 18 then
  begin
    Value := P^.Nature - 1 - (18 - P^.Age) * 3;
    Hardness := Byte(Max(Value, 0));
  end
  else
    Hardness := Byte(P^.Nature - Ord(Odd(P^.PeakSkill)));
end;

{ 4DE1. By the player's number and position. }
function IsRightFooted(Player: Word): Boolean; [public, alias: 'IsRightFooted'];
begin
  IsRightFooted := RightFeet[FootKinds[Player mod 3], Players^[Player].OwnPosition] <> 0;
end;

{ 4E1F. 0..7; half of it under 21. A negative difference gives a very large number, as in the original. }
function Leadership(Player: Word): Word; [public, alias: 'Leadership'];
var
  P: ^TPlayer;
  Value: Integer;
begin
  P := @Players^[Player];
  Value := Integer(P^.PeakSkill - P^.Nature) mod 8;
  if P^.Age < 21 then
    Value := Integer(Word(Value) shr 1);
  Leadership := Word(Value);
end;

{ 4E65. Outfield players mind the wrong side only, goalkeepers and goal everything. }
function IsOutOfPosition(Player: Word): Boolean; [public, alias: 'IsOutOfPosition'];
var
  Position: Byte;
begin
  Position := Players^[Player].Position;
  case Position of
    3, 7, 10:
      if IsRightFooted(Player) then
      begin
        IsOutOfPosition := True;
        Exit;
      end;
    4, 8, 11:
      if not IsRightFooted(Player) then
      begin
        IsOutOfPosition := True;
        Exit;
      end;
  end;
  IsOutOfPosition := (Position = 0) <> IsGoalkeeper(Player);
end;

{ 4EE9 }
function CannotPlay(Player: Word): Boolean; [public, alias: 'CannotPlay'];
var
  R: ^TPlayerRecord;
begin
  R := @PlayerRecords^[Player];
  CannotPlay := (Player = 0) or (R^.Energy < 1) or BitSet(Suspended, R^.Flags) or BitSet(SentOff, R^.Flags)
    or BitSet(Away, R^.Flags) or BitSet(Substituted, R^.Flags);
end;

{ 4F6B. The slot of the reserve who suits Position best, or 0. The wrong foot halves it. }
function BestReserve(var Squad: TSquad; Last, Position: Word): Word; [public, alias: 'BestReserve'];
var
  I, Best, Value, BestValue: Word;
  Side: Integer;
begin
  Best := 0;
  BestValue := 0;
  Side := TextPos(Chr(Position), SidedPositions);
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
procedure AddUpTeam(Club, Side: Word; AtHome: Boolean); [public, alias: 'AddUpTeam'];
var
  I, Player, Bonus, Value: Word;
  Line: Byte;
begin
  Bonus := CoachingBonus(Club);
  for I := 0 to 3 do
    LineStrengths[I, Side] := 0;
  for I := 1 to 11 do
  begin
    Player := SquadOf(Club)^[I];
    if Player = 0 then
      Continue;
    Value := Word(PlayerStrength(Player, False));
    if Value <> 0 then
      Inc(Value, Bonus);
    Line := PositionLines[Players^[Player].Position];
    if Line < 4 then
      Inc(LineStrengths[Line, Side], Value)
    else
    begin
      Value := Value shr 1;
      Inc(LineStrengths[Line - 3, Side], Value);
      Inc(LineStrengths[Line - 2, Side], Value);
    end;
  end;
  if AtHome then
    for I := 0 to 3 do
      Inc(LineStrengths[I, Side], LineStrengths[I, Side] div HomeParts[Ord(DivisionOf(Club) = 0)]);
end;

{ 51E4. Full skill for four years from the peak age, less before and after. }
procedure MoveSkill(Player: Word); [public, alias: 'MoveSkill'];
var
  P: ^TPlayer;
  Years: Integer;
begin
  P := @Players^[Player];
  if (P^.Age >= P^.PeakAge) and (P^.Age <= P^.PeakAge + 3) then
  begin
    P^.Skill := P^.PeakSkill;
    Exit;
  end;
  if P^.Age > P^.PeakAge + 3 then
    Years := P^.Age - P^.PeakAge - 3
  else
    Years := (P^.PeakAge - P^.Age) shr 1;
  P^.Skill := Byte(Word(P^.PeakSkill * (16 - Integer(Min(15, Years)))) shr 4);
end;

{ 52BB }
procedure SetPeakAge(Player: Word);
var
  P: ^TPlayer;
  Less, More: Word;
begin
  P := @Players^[Player];
  Less := RandomNumber(3);
  More := RandomNumber(3);
  P^.PeakAge := Byte(PeakAges[Ord(P^.OwnPosition = 0)] + More - Less);
  while P^.PeakAge + 6 < P^.Age do
    Inc(P^.PeakAge);
end;

{ 5326 }
procedure GiveSafeOrders(Player: Word); [public, alias: 'GiveSafeOrders'];
var
  R: ^TPlayerRecord;
begin
  R := @PlayerRecords^[Player];
  SetBit(8, R^.Orders);
  ClearBit(4, R^.Orders);
end;

{ 535B }
procedure SetPlayerInstructions(Player: Word); [public, alias: 'SetPlayerInstructions'];
var
  R: ^TPlayerRecord;
begin
  R := @PlayerRecords^[Player];
  if Hardness(Player) < 4 then
    GiveSafeOrders(Player);
  case Players^[Player].Position of
    0, 1, 3, 4:
      begin
        SetBit(5, R^.Orders);
        SetBit(1, R^.Orders);
      end;
    2:
      begin
        SetBit(5, R^.Orders);
        SetBit(6, R^.Orders);
        SetBit(2, R^.Orders);
      end;
  end;
end;

{ 5406 }
procedure RestPlayer(Player: Word); [public, alias: 'RestPlayer'];
var
  P: ^TPlayer;
  R: ^TPlayerRecord;
begin
  P := @Players^[Player];
  R := @PlayerRecords^[Player];
  if P^.Age > P^.PeakAge + 4 then
    R^.Fitness := ShortInt(RandomNumber(25))
  else
    R^.Fitness := ShortInt(RandomNumber(32));
  R^.Energy := R^.Fitness;
  R^.Injury := 0;
end;

{ 5476. Games and goals of the years before the game began; the player's number is the random seed. }
procedure MakeUpCareer(Player: Word);
var
  P: ^TPlayer;
  R: ^TPlayerRecord;
  Year, Less, More: Word;
  Goals: Integer;
begin
  P := @Players^[Player];
  R := @PlayerRecords^[Player];
  PWord(StudioSeedPtr)^ := Player;
  R^.CareerGames := 0;
  R^.CareerGoals := 0;
  for Year := 20 to P^.Age do
    if CoinFlip then
      Inc(R^.CareerGames, RandomNumber(32));
  if R^.CareerGames = 0 then
    Exit;
  if P^.OwnPosition = 0 then
  begin
    Less := RandomNumber(R^.CareerGames shr 1);
    More := RandomNumber(R^.CareerGames);
    R^.CareerGoals := Word(R^.CareerGames + More - Less);
  end
  else
  begin
    Goals := R^.CareerGames div GamesPerGoal[P^.OwnPosition];
    Less := RandomNumber(Word(Goals div 2));
    More := RandomNumber(Word(Goals));
    Goals := Integer(Goals + More - Less);
    if Goals > 0 then
      R^.CareerGoals := Goals;
  end;
end;

{ 5594. Part of Whole with two decimals, not a percentage: 1.50 for three goals in two games. }
procedure PercentText(var S: string; Part, Whole: LongInt); [public, alias: 'PercentText'];
var
  Value, Units: LongInt;
  T, First: string10;
begin
  if Part = 0 then
    Value := 0
  else
    Value := Part * 100 div Max(Whole, 1);
  Units := Value div 100;
  StrLong(Value - Units * 100, 2, T, 10);
  if T[1] = ' ' then
    T[1] := '0';
  NumberText(First, Units);
  T := First + '.' + T;
  S := T;
end;

{ ---- Squads and new players ---- }

{ The position a formation has for a slot of the squad. }
function PositionFor(Club, Slot: Word): Byte;
begin
  if Slot >= 14 then
    Slot := BenchPlaces[Slot];
  PositionFor := FormationPositions[ClubFormations[Club], Slot];
end;

{ 5647. The league file gives age and peak skill; the rest is drawn, with the player's number as the seed. }
procedure SetUpSquad(Club: Word);
var
  I, Player, More, Less: Word;
  C: PClub;
  P: ^TPlayer;
  R: ^TPlayerRecord;
begin
  C := @Clubs^[Club];
  for I := 1 to C^.SquadCount do
  begin
    Player := C^.Squad[I];
    P := @Players^[Player];
    R := @PlayerRecords^[Player];
    PWord(StudioSeedPtr)^ := Player;
    P^.Club := Byte(Club);
    P^.OwnPosition := PositionFor(P^.Club, I);
    P^.Position := P^.OwnPosition;
    P^.Nature := Byte(RandomNumber(16));
    if P^.Age = 0 then
    begin
      More := RandomNumber(7);
      Less := RandomNumber(7);
      P^.Age := Byte(TypicalAges[Ord(P^.OwnPosition = 0)] + More - Less);
    end;
    SetPeakAge(Player);
    if ResetSkills <> 0 then
      P^.PeakSkill := Byte(256 - C^.Rank);
    MoveSkill(Player);
    R^.Wage := P^.Skill;
    R^.Confidence := ShortInt(RandomNumber(32));
    if OneIn(C^.SquadCount) then
      R^.ContractStatus := Listed
    else
      SetContract(Player);
    Dec(R^.ContractWeeks, Byte(RandomNumber(57)));
    if P^.Skill > StarSkill then
      SetBit(International, R^.Flags);
    SetPlayerInstructions(Player);
    RestPlayer(Player);
    MakeUpCareer(Player);
  end;
end;

{ 59A1. 0..13, or 255. }
function ChoosePosition(Limited: Boolean): Byte;
var
  I: Word;

  { 5902 }
  function HasEnoughTrialists: Boolean;
  var
    Count: Word;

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

  begin
    Count := 0;
    CountTrialists(SquadOf(ManagerClubs[GameState^.ActiveManager])^);
    CountTrialists(ReserveSquad(GameState^.ActiveManager)^);
    HasEnoughTrialists := Count >= 11;
  end;

begin
  ChoosePosition := 255;
  if ReportIf(Limited and HasEnoughTrialists, 'Your chairman thinks you have enough trialists') then
    Exit;
  DrawScreen(Screen_145E, WorkPage);
  repeat
    DrawScreen(Screen_136A, WorkPage);
    for I := 0 to 13 do
      DrawTextIn(PositionColours[I], PositionNames[I], Byte(I + 5), 60, WorkPage);
    Highlight(TrialistLine + 4, 59, 20);
    ShowWorkPage;
    ReadKey;
    StepByteRound(TrialistLine, 14);
    if KeyCode = KeyEscape then
      Exit;
  until KeyCode = KeyEnter;
  ChoosePosition := Byte(TrialistLine - 1);
end;

{ 5A7D }
function FreeTrialist: Word;
var
  Player: Word;
begin
  Player := RandomNumber(400) + LastYouth;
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
  I, J, Player: Word;
  C: PClub;
begin
  C := @Clubs^[Club];
  for I := 1 to 3 do
  begin
    Player := Word((C^.Feeders[I] - 1) * 20);
    for J := 1 to 20 do
    begin
      Inc(Player);
      if Players^[Player].Club = 0 then
      begin
        FreePlayer := Player;
        Exit;
      end;
    end;
  end;
  Player := RandomNumber(LastYouth) - 1;
  while Players^[Player].Club <> 0 do
  begin
    Inc(Player);
    if Player > LastYouth then
      Player := 1;
  end;
  FreePlayer := Player;
end;

{ 5B70 }
procedure SetNewForm(Player: Word);
var
  R: ^TPlayerRecord;
begin
  R := @PlayerRecords^[Player];
  R^.Confidence := ShortInt(RandomNumber(32));
  R^.Fitness := ShortInt(RandomNumber(16) + 8);
  R^.Energy := R^.Fitness;
end;

{ 5BAF }
function SquadSlot(Player: Word; var Club: TClub): Word; [public, alias: 'SquadSlot'];
var
  I: Word;
begin
  SquadSlot := 0;
  for I := 1 to 20 do
    if Club.Squad[I] = Player then
    begin
      SquadSlot := I;
      Exit;
    end;
end;

{ 5BEA }
function FreeSlot(var Squad: TSquad): Word; [public, alias: 'FreeSlot'];
var
  I: Word;
begin
  FreeSlot := 0;
  for I := 1 to 20 do
    if Squad[I] = 0 then
    begin
      FreeSlot := I;
      Exit;
    end;
end;

{ 5C3C }
function IsSquadFull(Manager: Word): Boolean; [public, alias: 'IsSquadFull'];
var
  Full: Boolean;
begin
  Full := (FreeSlot(SquadOf(ManagerClubs[Manager])^) = 0) and (FreeSlot(ReserveSquad(Manager)^) = 0);
  if Full then
    ShowMessage('You have a full squad');
  IsSquadFull := Full;
end;

{ 5D08. 22 to 37 professionals, by the chairman. }
function HasEnoughPlayers(Manager: Word): Boolean; [public, alias: 'HasEnoughPlayers'];
var
  Count, Club: Word;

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
  Count := 0;
  Club := ManagerClubs[Manager];
  CountPlayers(SquadOf(Club)^);
  CountPlayers(ReserveSquad(Manager)^);
  HasEnoughPlayers := Count >= (Integer(AbilityAt(Club, Chairman)) - 1) div 16 + 22;
end;

{ 5D9D }
function NewInitial: Byte;
begin
  NewInitial := InitialLetters[RandomNumber(InitialCount)];
end;

procedure EmptyPlayer(Player: Word);
begin
  FillBytes(Players^[Player], SizeOf(TPlayer), 0);
  FillBytes(PlayerRecords^[Player], SizeOf(TPlayerRecord), 0);
end;

{ 5DBA. The position asked for decides which one he is best at. }
procedure TakeTrialist(Manager, Club: Word); [public, alias: 'TakeTrialist'];
var
  Player, Value, Need, Slot, FromScout: Word;
  Position, Asked: Byte;
  Side: Integer;
  Found: Boolean;
  P: ^TPlayer;
  R: ^TPlayerRecord;
  Squad: PSquad;
  C: PClub;
begin
  NewTrialist := 0;
  if IsSquadFull(Manager) then
    Exit;
  Position := ChoosePosition(True);
  if Position = 255 then
    Exit;
  Player := FreeTrialist;
  P := @Players^[Player];
  R := @PlayerRecords^[Player];
  C := @Clubs^[Club];
  Asked := Position;
  if Position <> 0 then
  begin
    Need := RandomNumber(5) + 9;
    Side := TextPos(Chr(Position), SidedPositions);
    Found := False;
    repeat
      Value := RandomNumber(13);
      P^.OwnPosition := Byte(Value);             { IsRightFooted looks at it }
      if PositionSuits[Position, Value] >= Need then
        if (Side = 0) or ((Side > 3) = IsRightFooted(Player)) then
          Found := True;
    until Found;
    Position := Byte(Value);
  end;
  if not InLeagueNation(ManagerClubs[Manager]) then
    PlayerNations^[Player] := ClubNations^[ManagerClubs[Manager]];
  PlayerInitials^[Player] := NewInitial;
  EmptyPlayer(Player);
  Squad := ReserveSquad(Manager);
  Slot := FreeSlot(Squad^);
  if Slot = 0 then
  begin
    Squad := @C^.Squad;
    Slot := FreeSlot(Squad^);
  end;
  Squad^[Slot] := Player;
  P^.Club := Byte(Club);
  P^.OwnPosition := Position;
  P^.Position := Asked;
  P^.Nature := Byte(RandomNumber(16));
  if P^.OwnPosition = 0 then
    P^.Age := 17
  else
    P^.Age := Byte(RandomNumber(3) + 14);
  SetPeakAge(Player);
  if OneIn(SurpriseOdds[DivisionOf(P^.Club)]) then
    Value := RandomNumber(176)
  else
  begin
    FromScout := RandomNumber(AbilityAt(Club, Scout));
    Value := RandomNumber(177 - C^.Rank) + FromScout;
  end;
  P^.PeakSkill := Byte((Value + 79) div 2);
  MoveSkill(Player);
  Dec(P^.Skill, Byte(RandomNumber(P^.Skill shr 1)));
  SetNewForm(Player);
  R^.Wage := 20;
  R^.ContractStatus := Trialist;
  SetPlayerInstructions(Player);
  Inc(C^.SquadCount);
  NewTrialist := Player;
end;

{ 60B1 }
procedure CreatePlayer(Club, Slot: Word; Position: Byte); [public, alias: 'CreatePlayer'];
var
  Player, Less, More: Word;
  P: ^TPlayer;
begin
  Player := FreePlayer(Club);
  PlayerInitials^[Player] := NewInitial;
  EmptyPlayer(Player);
  SquadOf(Club)^[Slot] := Player;
  P := @Players^[Player];
  P^.Club := Byte(Club);
  P^.OwnPosition := Position;
  P^.Position := Position;
  P^.Nature := Byte(RandomNumber(16));
  Less := RandomNumber(3);
  More := RandomNumber(2);
  P^.Age := Byte(NewAges[Ord(P^.OwnPosition = 0)] + More - Less);
  SetPeakAge(Player);
  P^.PeakSkill := Byte(256 - Clubs^[Club].Rank);
  MoveSkill(Player);
  SetNewForm(Player);
  SetContract(Player);
  SetPlayerInstructions(Player);
end;

{ 61C5. Twenty numbers for each club. }
procedure SetUpPlayers; [public, alias: 'SetUpPlayers'];
var
  Club, I, Before: Word;
  C: PClub;
begin
  Before := 0;
  for Club := 1 to ClubCount do
  begin
    C := @Clubs^[Club];
    C^.SquadCount := SquadLimits[C^.Division];
    for I := 1 to C^.SquadCount do
      C^.Squad[I] := Before + I;
    SetUpSquad(Club);
    Inc(Before, 20);
  end;
end;

{ ---- Records, contracts and leaving ---- }

{ 6291. The first line of the history is the newest. }
procedure AddTransfer(Player, Club, Manager: Word; Other: Byte); [public, alias: 'AddTransfer'];
var
  T: ^TTransfer;
  P: ^TPlayer;
  R: ^TPlayerRecord;
begin
  P := @Players^[Player];
  R := @PlayerRecords^[Player];
  MoveBytes(ManagerBlocks^[Manager][0], ManagerBlocks^[Manager][1], 499 * SizeOf(TTransfer));
  T := @ManagerBlocks^[Manager][1];
  T^.Initial := Chr(PlayerInitials^[Player]);
  T^.Player := Player;
  T^.Kind := Ord(ManagerClubs[Manager] = Club);
  T^.Club := Other;
  T^.Age := P^.Age;
  T^.Games := R^.CareerGames;
  T^.Goals := R^.CareerGoals;
  T^.Position := P^.OwnPosition;
  T^.Season := GameState^.Season;
  T^.Week := GameState^.Week;
end;

{ 6388 }
procedure CheckRecords(Player, Club: Word; Sold: Byte; Manager, Buyer: Word); [public, alias: 'CheckRecords'];
var
  H: ^TClubHistory;
  R: ^TPlayerRecord;

  { 6249 }
  procedure Keep(var Best: TRecordPlayer; Count: Word);
  begin
    if Count <= Best.Count then
      Exit;
    Best.Initial := Chr(PlayerInitials^[Player]);
    Best.Player := Player;
    Best.Count := Count;
    Best.Position := Players^[Player].OwnPosition;
  end;

begin
  H := @ClubHistories^[Club];
  R := @PlayerRecords^[Player];
  Keep(H^.MostGames, R^.CareerGames);
  if Sold <> 0 then
    AddTransfer(Player, Club, Manager, Byte(Buyer));
  if IsGoalkeeper(Player) then
    Exit;
  Keep(H^.TopSeason, R^.SeasonGoals);
  Keep(H^.TopTotal, R^.CareerGoals);
end;

{ 6448 }
procedure GiveContract(Player: Word; Weeks, Wage: Byte; Star: Boolean); [public, alias: 'GiveContract'];
var
  R: ^TPlayerRecord;
begin
  R := @PlayerRecords^[Player];
  R^.ContractStatus := 0;
  R^.ContractWeeks := Weeks;
  R^.Wage := Wage;
  AssignBit(International, R^.Flags, Star);
end;

{ 6498. One year for the old, longer ones for the young. }
procedure SetContract(Player: Word); [public, alias: 'SetContract'];
var
  P: ^TPlayer;
  Seasons: Word;
begin
  P := @Players^[Player];
  if P^.Age > P^.PeakAge + 2 then
    Seasons := 1
  else if P^.Age < 22 then
    Seasons := RandomNumber(2) + 2
  else if P^.Age < 25 then
    Seasons := RandomNumber(3) + 1
  else if P^.Age <= P^.PeakAge + 1 then
    Seasons := RandomNumber(2) + 1
  else
    Seasons := RandomNumber(4);
  GiveContract(Player, ContractLengths[Seasons], P^.Skill, P^.Skill > StarSkill);
end;

{ 662F }
procedure OfferForSale(Player: Word); [public, alias: 'OfferForSale'];
var
  S: string10;
begin
  if Player = 0 then
    Exit;
  if PlayerRecords^[Player].ContractStatus = Listed then
    Exit;
  if ReportIf(Players^[Player].Age < 18, 'You can''t sell youth players') then
    Exit;
  Surname(S, Player);
  if not Confirm('Sell ' + S) then
    Exit;
  ShowMessage(S + ' has been placed on the transfer market');
  PlayerRecords^[Player].ContractStatus := Listed;
end;

{ 66CB }
procedure ErasePlayer(Player: Word); [public, alias: 'ErasePlayer'];
begin
  EmptyPlayer(Player);
end;

{ 66FE }
procedure DropPlayer(var Squad: TSquad; Slot: Word); [public, alias: 'DropPlayer'];
begin
  ErasePlayer(Squad[Slot]);
  Squad[Slot] := 0;
end;

{ 682C. When a manager goes, the club's squad becomes a computer club's: one squad of the usual size. }
procedure LeaveSquad(Manager: Word); [public, alias: 'LeaveSquad'];
var
  Club, I, J, Slot, Player: Word;
  C: PClub;
  P: ^TPlayer;
  R: ^TPlayerRecord;
  Reserves: PSquad;

  { 6727 }
  procedure Drop(var Squad: TSquad; Slot: Word);
  begin
    DropPlayer(Squad, Slot);
    Dec(C^.SquadCount);
  end;

  { 674C }
  procedure Add(Slot: Word; Position: Byte);
  begin
    CreatePlayer(Club, Slot, Position);
    Inc(C^.SquadCount);
  end;

  { 6776. While there are too many, those under 19 or without a contract go. }
  procedure Thin(var Squad: TSquad);
  var
    I: Word;
  begin
    for I := 1 to 20 do
      if SquadLimits[C^.Division] <= C^.SquadCount then
        if Squad[I] <> 0 then
          if (Players^[Squad[I]].Age < 19) or (PlayerRecords^[Squad[I]].ContractWeeks = 0) then
            Drop(Squad, I);
  end;

begin
  Club := ManagerClubs[Manager];
  C := @Clubs^[Club];
  Reserves := ReserveSquad(Manager);
  C^.Tactics := FormationTactics[ClubFormations[Club]];
  Thin(Reserves^);
  Thin(C^.Squad);
  for I := 1 to 20 do
    if Reserves^[I] <> 0 then
    begin
      Slot := FreeSlot(C^.Squad);
      if Slot <> 0 then
      begin
        C^.Squad[Slot] := Reserves^[I];
        Reserves^[I] := 0;
      end;
    end;
  for I := 1 to 20 do
    if Reserves^[I] <> 0 then
      Drop(Reserves^, I);
  for J := 2 to 20 do                            { empty slots to the end }
    for I := 20 downto J do
      if C^.Squad[I - 1] = 0 then
        SwapBytes(C^.Squad[I - 1], C^.Squad[I], 2);
  for I := 1 to 13 do
    if C^.Squad[I] = 0 then
      Add(I, PositionFor(Club, I));
  for I := 14 to SquadLimits[C^.Division] do
    if C^.Squad[I] = 0 then
      Add(I, PositionFor(Club, I));
  for I := 1 to C^.SquadCount do
  begin
    P := @Players^[C^.Squad[I]];
    P^.Position := P^.OwnPosition;
  end;
  PickTeam(C^, Club);
  if not IsGoalkeeper(C^.Squad[1]) then
  begin
    Add(C^.SquadCount + 1, 0);
    SwapBytes(C^.Squad[C^.SquadCount], C^.Squad[1], 2);
  end;
  for I := 1 to C^.SquadCount do
  begin
    Player := C^.Squad[I];
    P := @Players^[Player];
    if I < 12 then
      P^.Position := PositionFor(Club, I);
    R := @PlayerRecords^[Player];
    R^.Orders := 0;
    if R^.ContractWeeks > 0 then
    begin
      if R^.ContractStatus = Listed then
        R^.ContractStatus := 0;
    end
    else if P^.Age < 18 then
      SetContract(Player);
  end;
end;

{ ---- Staff, internationals and honours ---- }

{ 6BAC. Not his last club, not one of the first three, not one with a better manager. }
function WouldEmploy(Number, Club: Word): Boolean; [public, alias: 'WouldEmploy'];
var
  S: ^TStaff;
begin
  S := @Staff^[Number];
  WouldEmploy := (S^.LastClub <> Club) and (Clubs^[Club].Place > 3)
    and (AbilityAt(Club, Manager_) < Max(S^.Ability, 32)) and not IsManaged(Club);
end;

{ 6DB5. Up to five of a manager's best foreigners leave for a week. }
procedure EverySixthWeek; [public, alias: 'EverySixthWeek'];
var
  Manager, Count: Word;
  Nation: Byte;

  { 6C45 }
  procedure CallUp(var Squad: TSquad);
  var
    I, Player: Word;
    R: ^TPlayerRecord;
  begin
    for I := 1 to 20 do
    begin
      Player := Squad[I];
      if (Player = 0) or (Count >= 5) then
        Continue;
      R := @PlayerRecords^[Player];
      if PlayerNations^[Player] <> Nation then
        if Players^[Player].Skill > RandomNumber(100) + StarSkill then
          if (R^.Energy > 0) and BitSet(International, R^.Flags) then
          begin
            SetBit(Away, R^.Flags);
            Inc(Count);
          end;
    end;
  end;

  { 6D81, 6D25. In random order. }
  procedure CallUpAtRandom(var Squad: TSquad);
  var
    Kept: TSquad;
    I, A, B: Word;
  begin
    Kept := Squad;
    for I := 1 to 10 do
    begin
      A := RandomNumber(20);
      B := RandomNumber(20);
      SwapBytes(Squad[A], Squad[B], 2);
    end;
    CallUp(Squad);
    Squad := Kept;
  end;

begin
  for Manager := 1 to 2 do
    if ManagerClubs[Manager] <> 0 then
    begin
      Count := 0;
      Nation := ClubNations^[ManagerClubs[Manager]];
      CallUpAtRandom(SquadOf(ManagerClubs[Manager])^);
      CallUpAtRandom(ReserveSquad(Manager)^);
    end;
end;

{ 6EC0. Cup 0: the league. }
procedure ShowHonours(Manager: Word; Cup: Byte); [public, alias: 'ShowHonours'];
var
  C: PClub;
  Before: ShortInt;
  S: string80;

  { 6E20 }
  procedure Congratulate(S: string80);
  begin
    DrawScreen(Screen_2B70, WorkPage);
    DrawClubName(ManagerClubs[Manager], 1, 1);
    DrawScreen(Screen_4EDA, WorkPage);
    DrawTextIn(15, S, 23, 1, WorkPage);
    ShowWorkPage;
    ReadKey;
  end;

begin
  C := @Clubs^[ManagerClubs[Manager]];
  if Cup <> 0 then
  begin
    GetCupTitle(S, Cup, GameState^.Week);
    Congratulate(OnWinningText + 'THE ' + S);
    Exit;
  end;
  Before := SeasonRecords^[1].Own[Manager].Division;
  if (Before = C^.Division) and (C^.Place = 1) then
  begin
    if C^.Division = 0 then
      Congratulate(OnWinningText + 'THE ' + DivisionNames[C^.Division])
    else
      Congratulate(OnWinningText + DivisionNames[C^.Division]);
  end
  else if Before > C^.Division then
    Congratulate('ON GAINING PROMOTION');
end;

{ 70A5. The managers of the month. }
procedure EveryNinthWeek; [public, alias: 'EveryNinthWeek'];
var
  First, I, Most: Word;
  Division: Byte;
  C: PClub;

  { 6FD1 }
  procedure ShowManagers;
  var
    Division: Byte;
  begin
    DrawScreen(Screen_716A, WorkPage);
    DrawScreen(Screen_4EDA, WorkPage);
    for Division := 0 to 4 do
    begin
      DrawTextIn(DivisionColours[Division], DivisionNames[Division], Byte(Division + 19), 15, WorkPage);
      DrawClubName(GameState^.MonthClubs[Division], Byte(Division + 19), 51);
      DrawText(StaffNames^[GameState^.MonthManagers[Division]], Byte(Division + 19), 32, WorkPage);
    end;
    ShowWorkPage;
    ReadKey;
  end;

begin
  First := 1;
  for Division := 0 to 4 do
  begin
    Most := 0;
    for I := First to First + 15 do
    begin
      C := @Clubs^[ClubOrder[I]];
      if C^.RecentPoints > Most then
      begin
        Most := C^.RecentPoints;
        GameState^.MonthClubs[Division] := ClubOrder[I];
        GameState^.MonthManagers[Division] := C^.Staff[Manager_];
      end;
    end;
    Inc(First, 16);
    ChangeStaffRatings(GameState^.MonthClubs[Division], 4);
  end;
  for I := 1 to ClubCount do
  begin
    C := @Clubs^[I];
    C^.RecentPoints := 0;
  end;
  ShowManagers;
end;

{ 718B. Brown injured, magenta suspended, red away; else his position's colour. }
function NameColour(Player, Position: Word): Word; [public, alias: 'NameColour'];
var
  R: ^TPlayerRecord;
begin
  R := @PlayerRecords^[Player];
  if R^.Energy = 0 then
    NameColour := 6
  else if BitSet(Suspended, R^.Flags) or BitSet(SentOff, R^.Flags) then
    NameColour := 5
  else if BitSet(Away, R^.Flags) then
    NameColour := 4
  else
    NameColour := PositionColours[Position];
end;

{ 7316. Club: one of the finalists. }
procedure AwardCup(Club, Week: Word); [public, alias: 'AwardCup'];

  { 7217. The winner plays in European cup Next. }
  procedure Award(Cup, Next: Byte; Gain: Word);
  var
    Winner: Word;
    Won: Boolean;
    C: PClub;
  begin
    if Cup = 8 then
      Won := IsAggregateWinner(Club, 48, 53)
    else
      Won := IsWinner(Club, Week);
    if Won then
      Winner := Club
    else
      Winner := FixtureOf(Club, Week)^.Opponent;
    RaiseRating(Winner, Gain);
    C := @Clubs^[Winner];
    C^.EuropeanCup := Next;
    if IsManaged(Winner) then
    begin
      ShowHonours(Ord(ManagerClubs[1] <> Winner) + 1, Cup);
      PayCupPrize(Ord(ManagerClubs[1] <> Winner) + 1, Week, Cup);
    end;
  end;

begin
  case GameState^.Week of
    37: Award(3, 8, 2);
    51: Award(4, 7, 2);
    48: Award(7, 7, 4);
    53: Award(8, 8, 4);
    57: Award(6, 6, 6);
  end;
end;

{ 73F0. A cup's lost finalist gets its place when the winner plays in a better one, or as champion. }
procedure MarkEuropeanClubs; [public, alias: 'MarkEuropeanClubs'];
var
  Winner: Word;

  function CupOf(Club: Word): ShortInt;
  begin
    CupOf := ShortInt(Clubs^[Club].EuropeanCup);
  end;

  { 7373. The best club of the league, from the second on, without a place. }
  procedure MarkNext(Cup: Byte);
  var
    I: Word;
  begin
    I := 18;
    while CupOf(ClubOrder[I]) <= ShortInt(Cup) do
      Inc(I);
    Clubs^[ClubOrder[I]].EuropeanCup := Cup;
  end;

  { 73B9 }
  procedure MarkFinalist(Kind, Cup: Byte);
  var
    Club: Word;
  begin
    Club := SeasonRecords^[1].Finalists[Kind, 0];
    if CupOf(Club) > ShortInt(Cup) then
      Clubs^[Club].EuropeanCup := Cup;
  end;

begin
  Winner := SeasonRecords^[1].Finalists[4, 1];
  if (CupOf(Winner) = 6) or (ClubOrder[17] = Winner) then
    MarkFinalist(4, 7);
  Winner := SeasonRecords^[1].Finalists[3, 1];
  if (CupOf(Winner) < 8) or (ClubOrder[17] = Winner) then
    MarkFinalist(3, 8);
  if CupOf(ClubOrder[18]) <= 8 then
    MarkNext(8);
end;

{ 76B8. Sorts the eleven by the positions they are to play and keeps the places of the formation. The order
  of equals differs: a manager's players stay as they stood. }
procedure PickTeam(var Club: TClub; Number: Word); [public, alias: 'PickTeam'];
var
  I: Word;
  Places: array[1..11] of Byte;

  function PositionAt(Slot: Word): Byte;
  begin
    PositionAt := Players^[Club.Squad[Slot]].Position;
  end;

  procedure Swap(A, B: Word);
  begin
    SwapBytes(Places[A], Places[B], 1);
    SwapBytes(Club.Squad[A], Club.Squad[B], 2);
  end;

  { 7482 }
  procedure Sort(First, Last: Word);
  var
    I, J: Word;
    Middle: Byte;
  begin
    I := First;
    J := Last;
    Middle := PositionAt(Word(First + Last) shr 1);
    repeat
      while PositionAt(I) < Middle do
        Inc(I);
      while PositionAt(J) > Middle do
        Dec(J);
      if I <= J then
      begin
        Swap(I, J);
        Inc(I);
        Dec(J);
      end;
    until I > J;
    if First < J then
      Sort(First, J);
    if I < Last then
      Sort(I, Last);
  end;

  { 75C9 }
  procedure SortInOrder(First, Last: Word);
  var
    I, J: Word;
  begin
    for I := First + 1 to Last do
      for J := Last downto I do
        if PositionAt(J) < PositionAt(J - 1) then
          Swap(J, J - 1);
  end;

begin
  for I := 1 to 11 do
  begin
    Places[I] := PositionAt(I);
    if Club.Squad[I] = 0 then
      Players^[0].Position := 14;                { an empty slot goes last }
  end;
  if IsManaged(Number) then
    SortInOrder(1, 11)
  else
    Sort(1, 11);
  for I := 1 to 11 do
    Players^[Club.Squad[I]].Position := Places[I];
end;

{ ---- Finished seasons as files, and the start ---- }

{ 789B }
procedure GetBaseName(var S: string); [public, alias: 'GetBaseName'];
var
  T: string15;
begin
  CopyText(T, GamePath.Name, 1, TextPos('.', GamePath.Name) - 1);
  S := T;
end;

{ 78D2. The saved game's name with the year as extension. }
procedure SaveSeason; [public, alias: 'SaveSeason'];
var
  Path: TPathRecord;
  Save: string80;
  Name: string15;
  Year: string10;
begin
  Dec(GameState^.Week);
  Save := SavePath;
  Path := GamePath;
  GetBaseName(Name);
  GetShortYear(Year, Word(GameState^.Season + LeagueYear - 1));
  GamePath.Name := Name + '.' + Year;
  SavePath := GamePath.Folder + GamePath.Name;
  SaveGame;
  GamePath := Path;
  SavePath := Save;
  GameState^.Week := WeekCount;
end;

{ 799E }
procedure LoadSeason(const Name: string); [public, alias: 'LoadSeason'];
var
  Path: TPathRecord;
  Save: string80;
begin
  Save := SavePath;
  Path := GamePath;
  GamePath.Name := Name;
  SavePath := GamePath.Folder + GamePath.Name;
  while not OpenAndTransfer(True, False) do
    if not RetryAfterError(False) then
      Break;
  GamePath := Path;
  SavePath := Save;
end;

{ 7A5A }
function IsAboveClub(Player, Club: Word): Boolean; [public, alias: 'IsAboveClub'];
begin
  IsAboveClub := Players^[Player].Skill - 80 > Strength(Club);
end;

{ 7AA4 }
function IsTooGood(Player, Club: Word): Boolean; [public, alias: 'IsTooGood'];
begin
  IsTooGood := Players^[Player].Skill - 96 > 177 - Clubs^[Club].Rank;
end;

{ 7B1F }
procedure InitGameFiles; [public, alias: 'InitGameFiles'];
begin
  GamePath.Name := 'save1.1-0';
  if IsOnFloppy then
  begin
    ShowMessage('Type install to install to hard disk');
    HaltProgram(0);
  end;
end;

end.
