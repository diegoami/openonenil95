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
  Dos, Crt, GameData, Studio, Helpers, World, Screens;

type
  String10 = string[10];
  String30 = string[30];

{ Files and the start }
function ShortYear(Year: Word): String10;
procedure InitGameFiles;
{ Asks for a saved game; False: a new one was begun. }
function OpenGame: Boolean;
procedure SaveGame;
procedure QuitGame;
function BaseName: String15;
procedure SaveSeason;
procedure LoadSeason(Name: string);

{ Names, results and competitions }
function NationRating(Nation: Byte): Word;
function IsManaged(Club: Word): Boolean;
function ClubColour(Club: Word): Byte;
procedure DrawClubName(Club: Word; Row, Column: Byte);
procedure DrawClubRight(Club: Word; Row, Column: Byte);
function MoneyText(Amount: LongInt): String20;
procedure DrawMoney(Amount: LongInt; Row: Byte; Column: Word);
function CupTitle(Kind: Byte; Week: Word): String30;
function CompetitionText(Kind, Week: Byte): String20;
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
function PercentString(Part, Whole: LongInt): String10;
function NameColour(Player, Position: Word): Word;
function IsAboveClub(Player, Club: Word): Boolean;
function IsTooGood(Player, Club: Word): Boolean;

{ Squads and contracts }
function SquadSlot(Player: Word; var Club: TClub): Word;
function FreeSlot(var Squad: TSquad): Word;
function IsSquadFull(Manager: Word): Boolean;
function HasEnoughPlayers(Manager: Word): Boolean;
procedure TakeTrialist(Manager, ClubNo: Word);
procedure CreatePlayer(ClubNo, Slot: Word; NewPosition: Byte);
procedure SetUpPlayers;
procedure AddTransfer(NewPlayer, ClubNo, Manager: Word; Other: Byte);
{ Sold: also a line in the transfer history of Manager. }
procedure CheckRecords(Player, Club: Word; Sold: Byte; Manager, Buyer: Word);
procedure GiveContract(Player: Word; Weeks, NewWage: Byte; Star: Boolean);
procedure SetContract(Player: Word);
procedure OfferForSale(Player: Word);
procedure ErasePlayer(Player: Word);
procedure DropPlayer(var Squad: TSquad; Slot: Word);
procedure LeaveSquad(Manager: Word);
procedure PickTeam(var Club: TClub; Number: Word);

{ Staff and honours }
function WouldEmploy(Number, ClubNo: Word): Boolean;
procedure EverySixthWeek;
procedure ShowHonours(Manager: Word; Cup: Byte);
procedure EveryNinthWeek;
procedure AwardCup(Club, Week: Word);
procedure MarkEuropeanClubs;

const
  {$CONSTANTS 0D90 132E}

var
  {$VARIABLES D1D4 D790}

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
  TFlags = array[0..ClubCount] of Byte;
  TWords = array[0..1] of Word;
  PWord = ^Word;
  PByteArray = ^TByteArray;
  TByteArray = array[0..32766] of Byte;
  TLine = array[1..80] of TCell;

{ The current drive is A or B. }

function AvailableMoney(Manager: Word): LongInt; forward;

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
  DrawScreen(Screen_0E8A, VisiblePage);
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
  Year: String10;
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
  Count, I: Word;
  Row: Byte;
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
      VisiblePage^ := WorkPage^;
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
  Found: SearchRec;
  Nations: array[1..40] of Byte;
  Years: array[1..40] of Word;
  S, Year: String10;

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
      DrawScreen(Screen_8238, WorkPage);
      Row := 14;
      for I := LeaguesTop to LeaguesTop + 8 do
        if I <= Count then
        begin
          Inc(Row);
          DrawTextIn($1F, NationNames[Nations[I]], Row, 28, WorkPage);
          S := NumberString(Years[I] - 1);
          DrawTextIn($17, S + '/' + ShortYear(Years[I]), Row, 37, WorkPage);
        end;
      Highlight(LeaguesLine + 14, 27, 18);
      VisiblePage^ := WorkPage^;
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
  MoveBytes(WorkPage^[25], VisiblePage^[25], 160);
  SavePath := Copy(GamePath.Name, 1, Pos('.', GamePath.Name) - 1);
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
      Halt;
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
begin
  DrawScreen(Screen_6734, WorkPage);
  VisiblePage^ := WorkPage^;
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
procedure SaveGame;
begin
  while not OpenAndTransfer(False, False) do
    if not RetryAfterError(False) then
      Break;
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
  if IsManaged(Club) then
    ClubColour := 15
  else
    ClubColour := DivisionColours[Clubs^[Club].Division];
end;

{ 0E43 }
procedure DrawClubName(Club: Word; Row, Column: Byte);
begin
  DrawTextIn(9, DashLine, Row, Column, WorkPage);
  if Club <> 0 then
  begin
    TextColour := ClubColour(Club);
    DrawText(ClubNames^[Club], Row, Column, WorkPage);
  end;
end;

{ 0E9B }
procedure DrawClubRight(Club: Word; Row, Column: Byte);
begin
  DrawRightIn(9, DashLine, Row, Column, WorkPage);
  if Club <> 0 then
  begin
    TextColour := ClubColour(Club);
    DrawRight(ClubNames^[Club], Row, Column, WorkPage);
  end;
end;

{ 0EF5. With commas between the thousands. }
function MoneyText(Amount: LongInt): String20;
var
  T: String20;
  I, Digits: Word;
begin
  T := NumberString(Amount);
  Digits := 0;
  for I := Length(T) downto 1 do
  begin
    Inc(Digits);
    if (Digits = 3) and (I <> 1) and (T[I - 1] <> '-') then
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
    DrawTextIn(MoneyColours[Comma], S[I], Row, Comma + Column, WorkPage);
    if Comma = 0 then
      Dec(Column, 2);
  end;
end;

{ 100F. Defenders, midfielders and forwards fit to play. }
function FormationText(Club: Word): String10;
var
  Rows: array[0..3] of Byte;
  I, Player: Word;
  Defence, Midfield, Attack: String10;
begin
  FillBytes(Rows, 4, 0);
  for I := 1 to 11 do
  begin
    Player := Clubs^[Club].Squad[I];
    if not CannotPlay(Player) then
      Inc(Rows[PositionRows[Players^[Player].Position]]);
  end;
  Defence := NumberString(Rows[1]);
  Midfield := NumberString(Rows[2]);
  FormationText := Defence + '-' + Midfield + '-' + NumberString(Rows[3]);
end;

{ 1211. Only the final of cup 7 is called so; the others have no name for the round. }
function CupTitle(Kind: Byte; Week: Word): String30;
var
  Round: String15;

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
  CupTitle := CompetitionNames[Kind] + ' ' + Round;
end;

{ 138B }
function CompetitionText(Kind, Week: Byte): String20;
var
  T: String20;
  Round: String10;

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
  T := CompetitionNames[Kind] + ' ';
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
  CompetitionText := T;
end;

{ 14A2 }
procedure DrawResult(Score, Row: Byte; Column: Word);
var
  Goals: TNibbles;
  S: String10;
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
procedure DrawWinnerMark(Club, Week: Word; Row: Byte; Column: Word);
begin
  if (Fixtures^[Club][Week].Venue shr 4) = 8 then
    DrawText(Tick, Row, Column - 2, WorkPage)
  else if (Fixtures^[Fixtures^[Club][Week].Opponent][Week].Venue shr 4) = 8 then
    DrawText(Tick, Row, Column + 4, WorkPage);
end;

{ 15DD }
procedure DrawGame(Club, Week, Row, Column: Word);
begin
  DrawClubRight(Club, Row, Column - 3);
  DrawClubName(Fixtures^[Club][Week].Opponent, Row, Column + 5);
  DrawTextIn(5, 'v', Row, Column + 1, WorkPage);
  if (Fixtures^[Club][Week].Venue shr 4) > 1 then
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
  IsWinner := (Goals[0] > Goals[1]) or ((Fixtures^[Club][Week].Venue shr 4) = 8);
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
  Total := Goals;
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
  Inc(Row);
  DrawTextIn(5, '1st leg:  v', Row, Column - 17, WorkPage);
  DrawText('2nd leg:  v', Row, Column, WorkPage);
  if (Fixtures^[Club][Week].Venue shr 4) > 1 then
    DrawResult(Results^[Club][Week], Row, Column - 8);
  if (Fixtures^[Club][SecondWeek].Venue shr 4) > 1 then
  begin
    DrawResult(Results^[Fixtures^[Club][Week].Opponent][SecondWeek], Row, Column + 9);
    DrawAggregate(Club, Week, SecondWeek, Row - 1, Column);
  end;
end;

{ 197C }
function IsLevelOnAwayGoals(Club, Week, SecondWeek: Word): Boolean;
var
  Total: TNibbles;
  Own, Against: Byte;

  { 192D. The leg played away (0) or at home (1). }
  function LegAt(Home: Word): Word;
  begin
    if Fixtures^[Club][Week].Venue and $F = Home then
      LegAt := Week
    else
      LegAt := SecondWeek;
  end;

begin
  AddLegs(Club, Week, SecondWeek, Total);
  Own := Results^[Club][LegAt(0)] and $F;
  Against := Results^[Club][LegAt(1)] shr 4;
  IsLevelOnAwayGoals := (Total[0] = Total[1]) and (Own = Against);
end;

{ 1A3A }
function IsAggregateWinner(Club, Week, SecondWeek: Word): Boolean;
var
  Total: TNibbles;
  Own, Against: Byte;

  { 19EB. The leg played away (0) or at home (1). }
  function LegAt(Home: Word): Word;
  begin
    if Fixtures^[Club][Week].Venue and $F = Home then
      LegAt := Week
    else
      LegAt := SecondWeek;
  end;

begin
  AddLegs(Club, Week, SecondWeek, Total);
  Own := Results^[Club][LegAt(0)] and $F;
  Against := Results^[Club][LegAt(1)] shr 4;
  IsAggregateWinner := (Total[0] > Total[1])
    or ((Total[0] = Total[1]) and (Own > Against))
    or (IsLevelOnAwayGoals(Club, Week, SecondWeek) and ((Fixtures^[Club][SecondWeek].Venue shr 4) = 8));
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
    if Nation <> 0 then
    begin
      Line := (Nation - 1) mod 16 + 1;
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
      DrawText(NationNames[I], Row, 58, WorkPage);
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
  Kind, Grade: Byte;
  Ability: Word;
  S: String15;
begin
  Kind := Max(World.Staff^[Number].Kind, 1);               { a manager is rated like an assistant }
  Ability := World.Staff^[Number].Ability;
  if Ability > 176 then
    Ability := 176;
  if (Number = 958) and (LeagueNation = 9) then
    S := 'Large chin'
  else
  begin
    if Kind <> Assistant then
      Grade := StaffGrades[Kind][(Ability - 1) div 16 + 1]
    else
      Grade := AssistantGrades[(Ability - 1) div 8 + 1];
    S := RatingWords[Grade];
  end;
  S[1] := UpCase(S[1]);
  DrawRight(S, Row, Column, WorkPage);
end;

{ 1DF0 }
procedure DrawStaffRight(Number: Word; Row: Byte; Column: Word);
begin
  DrawRight(StaffNames^[Number], Row, Column, WorkPage);
  DrawRight(Chr(StaffInitials^[Number]), Row, Column - Length(StaffNames^[Number]) - 1, WorkPage);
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
  Kind, Row: Byte;
  Number: Word;
begin
  with Clubs^[Club] do
  begin
    DrawScreen(Screen_39AA, WorkPage);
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
var
  S: String10;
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
  var
    NewDivision: ShortInt;

    { 2011 }
    procedure Keep(Games: Byte; Kind: Word);
    begin
      if GameState^.FormGames[NewDivision, Kind] < Games then
      begin
        GameState^.FormClubs[NewDivision, Kind] := Club;
        GameState^.FormGames[NewDivision, Kind] := Games;
      end;
    end;

  begin
    with ClubHistories^[Club] do
    begin
      NewDivision := Clubs^[Club].Division;
      if Wins[1] > Wins[0] then
        Wins[0] := Wins[1];
      if Defeats[1] > Defeats[0] then
        Defeats[0] := Defeats[1];
      if WithoutWin[1] > WithoutWin[0] then
        WithoutWin[0] := WithoutWin[1];
      if WithoutDefeat[1] > WithoutDefeat[0] then
        WithoutDefeat[0] := WithoutDefeat[1];
      Keep(Wins[1], 1);
      Keep(Defeats[1], 2);
      Keep(WithoutWin[1], 3);
      Keep(WithoutDefeat[1], 4);
    end;
  end;

  { 219F }
  procedure CountWin(Winner, Loser: Word);
  begin
    with ClubHistories^[Winner] do
    begin
      Inc(Wins[1]);
      Inc(WithoutDefeat[1]);
      WithoutWin[1] := 0;
      Defeats[1] := 0;
    end;
    with ClubHistories^[Loser] do
    begin
      Inc(Defeats[1]);
      Inc(WithoutWin[1]);
      Wins[1] := 0;
      WithoutDefeat[1] := 0;
      with Clubs^[Winner] do
      begin
        Inc(RecentPoints, 2);
      end;
    end;
  end;

  procedure CountDraw(Club: Word);
  begin
    with ClubHistories^[Club] do
    begin
      Inc(WithoutDefeat[1]);
      Inc(WithoutWin[1]);
      Defeats[1] := 0;
      Wins[1] := 0;
      with Clubs^[Club] do
      begin
        Inc(RecentPoints);
      end;
    end;
  end;

begin
  UnpackNibbles(Results^[Club][Week], Goals);
  Opponent := Fixtures^[Club][Week].Opponent;
  with LeagueTable^[Club] do
  begin
    with LeagueTable^[Opponent] do
    begin
      Inc(Played);
      Inc(Played);
      Inc(GoalsFor, Goals[0]);
      Inc(GoalsAgainst, Goals[0]);
      Inc(GoalsAgainst, Goals[1]);
      Inc(GoalsFor, Goals[1]);
      if Goals[0] > Goals[1] then
      begin
        CountWin(Club, Opponent);
        Inc(HomeWins);
        Inc(Points, PointsForWin);
        Inc(AwayLosses);
      end
      else if Goals[0] = Goals[1] then
      begin
        CountDraw(Club);
        CountDraw(Opponent);
        Inc(HomeDraws);
        Inc(Points);
        Inc(AwayDraws);
        Inc(Points);
      end
      else
      begin
        CountWin(Opponent, Club);
        Inc(AwayWins);
        Inc(Points, PointsForWin);
        Inc(HomeLosses);
      end;
      KeepRuns(Club);
      KeepRuns(Opponent);
    end;
  end;
end;

{ 2423. A win is always two points here. }
procedure CountGroupGame(Club, Week: Word);
var
  Goals: TNibbles;
  I, HomePlace, GuestPlace: Word;
begin
  UnpackNibbles(Results^[Club][Week], Goals);
  for I := 1 to 8 do
    if GroupClubs[I] = Club then
      HomePlace := I;
  for I := 1 to 8 do
    if Fixtures^[Club][Week].Opponent = GroupClubs[I] then
      GuestPlace := I;
  with GroupTables^[HomePlace] do
  begin
    with GroupTables^[GuestPlace] do
    begin
      Inc(Played);
      Inc(Played);
      Inc(GoalsFor, Goals[0]);
      Inc(GoalsAgainst, Goals[0]);
      Inc(GoalsAgainst, Goals[1]);
      Inc(GoalsFor, Goals[1]);
      if Goals[0] > Goals[1] then
      begin
        Inc(HomeWins);
        Inc(Points, 2);
        Inc(AwayLosses);
      end
      else if Goals[0] = Goals[1] then
      begin
        Inc(HomeDraws);
        Inc(Points);
        Inc(AwayDraws);
        Inc(Points);
      end
      else
      begin
        Inc(HomeLosses);
        Inc(AwayWins);
        Inc(Points, 2);
      end;
    end;
  end;
end;

{ 25BB. Before the first table a club's place is taken from its first player's Nature. }
function Strength(Club: Word): Integer;
var
  NewPlace: Integer;
begin
  with Clubs^[Club] do
  begin
    if Place = 0 then
      NewPlace := Players^[Squad[1]].Nature
    else
      NewPlace := Place;
    Strength := 193 - Rank - NewPlace;
  end;
end;

{ 261D }
function ClubTarget(Club: Word): Word;
begin
  ClubTarget := 17 - Clubs^[Club].Place + TargetBases[Clubs^[Club].Division];
end;

{ 2660. A thousand for each thousand places. }
function GroundCosts(Club: Word): LongInt;
begin
  GroundCosts := LongInt(GroundSizes[Club]) * 1000;
end;

{ 2695. How many come for the sake of a club. }
function FollowersOf(Club: Word): LongInt;
var
  Fixture: PFixture;
  Weight, Place: Word;
  Amount: LongInt;
  Extra: Word;
begin
  with Fixtures^[Club][GameState^.Week] do
  begin
    if Competitive = 0 then
      Weight := 8
    else if Kind = 0 then
      Weight := 12
    else
      Weight := 15;
    Extra := RandomNumber(999);
    Amount := CrowdFactors[Ord(Venue and $F <> 0), Min(11, Support[Club] div 18)];
    Amount := Amount * Support[Club] * Weight;
    Place := Clubs^[Club].Place;
    FollowersOf := Amount * (31 - Place) div 30 + Extra;
  end;
end;

{ 27AE. The crowd of the match, and the managers' share of the gate. }
procedure CountCrowd;
var
  Fixture: PFixture;
  Manager, Limit, Extra: Word;

  procedure CountGate(Manager: Word);
  var
    Price, NewThousands: LongInt;
    Logs: ^TManagerLog;
  begin
    Price := TicketPrices[Clubs^[MatchClubs[1]].Division];
    Price := Price + TicketExtras[Fixture^.Kind];
    with Managers^[Manager] do
    begin
      Gate := Crowd * Price div 2;
      NewThousands := Crowd div 1000;
      Logs := @ManagerLogs^[Manager];
      with Logs^[GameState^.Week] do
      begin
        Club := ManagerClubs[Manager];
        Thousands := NewThousands;
        Rest := Crowd - NewThousands * 1000;
      end;
    end;
  end;

begin
  with Fixtures^[MatchClubs[1]][GameState^.Week] do
  begin
    Crowd := FollowersOf(MatchClubs[0]);
    Crowd := Crowd + FollowersOf(MatchClubs[1]);
    if Venue and $F = 1 then
    begin
      if GroundCosts(MatchClubs[1]) < Crowd then
      begin
        Extra := RandomNumber(50);
        Crowd := GroundCosts(MatchClubs[1]) + 1 - Extra;
      end;
    end
    else
    begin
      Limit := NeutralCrowds[Ord((Kind = 3) or (Kind = 4))];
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
end;

{ 29DC. Between seasons the grounds of the first three divisions grow. }
procedure GrowGrounds;
var
  Club: Word;
  Division: ShortInt;
begin
  for Club := 1 to ClubCount do
    if not IsManaged(Club) then
    begin
      Division := Clubs^[Club].Division;
      if Division < 3 then
        if GroundTargets[Division] > GroundSizes[Club] then
          Inc(GroundSizes[Club], 5);
    end;
end;

{ 2D19. One week of building; Ins on the cash flow screen orders it. }
procedure StepGroundWork(Manager: Word);
var
  M: ^TManager;
  S: String10;
  Club: Word;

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
    Thousands, Costs: LongInt;
    Most, Choice: Byte;
    S: String20;
  begin
    Most := 150 - GroundSizes[Club];
    Thousands := Most;
    while AvailableMoney(Manager) - Thousands * ThousandPlaces < -OverdraftLimit(Club) do
      Dec(Thousands);
    Most := Thousands;
    Thousands := 1;
    repeat
      Choice := Thousands;
      DrawScreen(Screen_331E, WorkPage);
      DrawTextIn(11, MoneyText(Thousands * 1000), 25, 16, WorkPage);
      DrawText(MoneyText(Thousands * ThousandPlaces), 25, 42, WorkPage);
      VisiblePage^[25] := WorkPage^[25];
      ReadKey;
      if KeyCode = KeyUp then                    { up is more }
        KeyCode := KeyDown
      else if KeyCode = KeyDown then
        KeyCode := KeyUp;
      StepByteRound(Choice, Most);
      Thousands := Choice;
      if KeyCode = KeyEscape then
        Exit;
    until KeyCode = KeyEnter;
    ShowMessage('Ok...improvements will take a few months');
    M^.GroundExtension := Thousands;
    Costs := Thousands * ThousandPlaces;
    Dec(M^.Funds, Costs);
    Inc(M^.GroundMaintenance, Costs);
    Inc(M^.TotalOut, Costs);
    M^.ExtensionWeeks := 29;
  end;

begin
  with Managers^[Manager] do
  begin
    Club := ManagerClubs[Manager];
    if Club = 0 then
      Exit;
    SaveLine;
    if ExtensionWeeks > 0 then
    begin
      Dec(ExtensionWeeks);
      if ExtensionWeeks = 0 then
      begin
        ShowNotice(Screen_32DA);
        WaitForKey([Chr(KeyEscape)]);
        Inc(GroundSizes[Club], GroundExtension);
        GroundExtension := 0;
      end
      else if KeyCode = KeyInsert then
      begin
        ShowMessage('Your stadium will be ready in ' + NumberString(ExtensionWeeks) + ' weeks');
      end;
    end
    else if KeyCode = KeyInsert then
      if not ReportIf(GroundSizes[Club] >= 150, 'Your stadium is as big as it''s going to get!!') then
        if not ReportIf(AvailableMoney(Manager) - ThousandPlaces <= -OverdraftLimit(Club),
          'You don''t have enough money') then
          OrderGround;
    RestoreLine;
  end;
end;

{ 2E5A }
procedure ShowClubDetails(Club: Word; Mode: Byte);
var
  I: Word;
  S: String10;

  procedure DrawNumber(Value: LongInt; Row: Byte);
  begin
    DrawRight(NumberString(Value), Row, 53, WorkPage);
  end;

begin
  with Clubs^[Club] do
  begin
    DrawScreen(Screen_23D8, WorkPage);
    for I := 1 to 3 do
      DrawTextIn(KitColours[Club, I - 1], #2, 6, KitColumns[I], WorkPage);
    DrawClubRight(Club, 4, 53);
    DrawRight(NationNames[ClubNations^[Club]], 8, 53, WorkPage);
    DrawRight(DivisionNames[Division], 10, 53, WorkPage);
    DrawNumber(Place, 12);
    DrawNumber(GroundCosts(Club), 14);
    DrawRight(RatingWords[SupportGrades[Min(11, Support[Club] div 18)]], 16, 53, WorkPage);
    DrawNumber(SquadCount, 18);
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
  I, Player: Word;
begin
  TeamConfidence := 0;
  TeamFitness := 0;
  TeamHardness := 0;
  TeamEnergy := 0;
  for I := 1 to 11 do
  begin
    Player := Clubs^[Club].Squad[I];
    if CannotPlay(Player) then
      Continue;
    with PlayerRecords^[Player] do
    begin
      Inc(TeamConfidence, Min(Confidence, 32));
      if Energy > 0 then
        Inc(TeamFitness, Fitness);
      Inc(TeamHardness, Hardness(Player));
      Inc(TeamEnergy, Energy);
    end;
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
    Player := Clubs^[Club].Squad[I];
    if Player <> 0 then
      if Players^[Player].Age > 17 then
        Value := Value + PriceOf(Player);
  end;
  TextColour := $70;
  DrawMoney(Value, 14, 54);
end;

{ 3283 }
procedure ShowTeamView(Club: Word);
var
  I: Word;
  S: String10;
begin
  ClubView := 3;
  DrawScreen(Screen_3B82, WorkPage);
  DrawClubName(Club, 1, 23);
  for I := 1 to 8 do
    DrawRight(TacticsWords[I, Ord(BitSet(I, Clubs^[Club].Tactics))], I + 15, 53, WorkPage);
  DrawRight(FormationText(Club), 2, 53, WorkPage);
  AverageTeam(Club);
  DrawRight(RatingWords[ConfidenceGrades[TeamConfidence]], 4, 53, WorkPage);
  DrawRight(RatingWords[FitnessGrades[TeamFitness]], 5, 53, WorkPage);
  DrawRight(RatingWords[EnergyGrades[TeamEnergy]], 6, 53, WorkPage);
  DrawRight(RatingWords[HardnessGrades[TeamHardness]], 7, 53, WorkPage);
  ShowTeamStrength(Club);
end;

{ 33BA }
procedure DrawClubView(Club: Word; Mode: Byte);
begin
  DrawScreen(Screen_132E, WorkPage);
  DrawScreen(Screen_6346, WorkPage);
  case ClubView of
    1: ShowClubDetails(Club, Mode);
    2: ShowClubStaff(Club);
    3: ShowTeamView(Club);
  end;
end;

{ 3411 }
procedure PayCupPrize(Manager, Week: Word; Cup: Byte);
var
  Fixture: PFixture;
begin
  if ManagerClubs[Manager] = 0 then
    Exit;
  with Fixtures^[ManagerClubs[Manager]][Week] do
  begin
    if (Opponent <> 0) and (Kind = Cup) then
      Inc(Managers^[Manager].PrizeMoney, LongInt(CupPrizes[Kind]) * 1000);
  end;
end;

{ 34DB }
function StartingFunds(Club: Word): LongInt;
var
  Value: LongInt;
begin
  Value := LongInt(World.Staff^[Clubs^[Club].Staff[Chairman]].Ability) * 2;
  Value := Value + Support[Club] + Strength(Club);
  StartingFunds := Value * 800;
end;

{ 3555 }
function ClubValue(Club: Word): LongInt;
begin
  ClubValue := LongInt((World.Staff^[Clubs^[Club].Staff[Chairman]].Ability + Strength(Club)) div 2) * 10000;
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
procedure SettleDebt(Manager: Word);
var
  Count: Word;
  Line: TLine;

  { 3674 }
  procedure ListAll(var Squad: TSquad);
  var
    I, Player: Word;
  begin
    for I := 1 to 20 do
    begin
      Player := Squad[I];
      if Player = 0 then
        Continue;
      if Players^[Player].Age <= 17 then
        Continue;
      with PlayerRecords^[Player] do
      begin
        if (ContractWeeks > 0) and (ContractStatus <> Listed) then
        begin
          ContractStatus := Listed;
          Inc(Count);
        end;
      end;
    end;
  end;

begin
  Count := 0;
  ListAll(Clubs^[ManagerClubs[Manager]].Squad);
  ListAll(GameState^.SecondSquad[Manager]);
  if Count = 0 then
    Exit;
  MoveBytes(VisiblePage^[25], Line, SizeOf(Line));
  DrawScreen(Screen_2E6A, WorkPage);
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
var
  Club: Word;
begin
  Club := ManagerClubs[GameState^.ActiveManager];
  if Club = 0 then
    Exit;
  DrawScreen(Screen_7CC4, WorkPage);
  DrawClubName(Club, 2, 21);
  with Managers^[GameState^.ActiveManager] do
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
    DrawMoney(OverdraftLimit(Club), 23, 79);
    DrawMoney(Funds, 23, 38);
    VisiblePage^ := WorkPage^;
    ReadKey;
    StepGroundWork(GameState^.ActiveManager);
  end;
end;

{ 3A62. The next week blinks. }
procedure DrawWeekDate(Week: Word; Row: Byte; Column: Word);
var
  S: String10;
begin
  DrawTextIn(g_0DA2[Ord(WeekKinds[Week] = 0)] + Ord(GameState^.Week + 1 = Week) * 128,
    MonthNames[WeekMonths[Week]], Row, Column - 4, WorkPage);
  if WeekDays[Week] <> 0 then
  begin
    DrawText(NumberString(WeekDays[Week]), Row, Column, WorkPage);
  end;
end;

{ 3AF9. Late rounds of the cups are on neutral ground. }
procedure SetGame(ClubA, ClubB, Week, Kind, Mark: Byte);
var
  Neutral: Boolean;
  Fixture: PFixture;
begin
  Neutral := ((Kind = 3) and (Week > 25)) or ((Kind = 4) and (Week > 41)) or ((Kind = 6) and (Week = 57))
    or ((Kind = 7) and (Week = 48));
  with Fixtures^[ClubA][Week] do
  begin
    Opponent := ClubB;
    Kind := Kind;
    Venue := HomeMarks[Ord(Neutral)] + Mark shl 4;
  end;
  with Fixtures^[ClubB][Week] do
  begin
    Opponent := ClubA;
    Kind := Kind;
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

{ 3CCD. One round of friendlies for the clubs without a game. }
procedure ArrangeFriendlies(Week: Word);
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
    MoveBytes(WorkPage^[25], VisiblePage^[25], 160);
    WaitForKey([Chr(KeyEscape)]);
    RestoreLine;
    Accepts := True;
  end;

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
          if (Clubs^[ClubA].Division >= 5) and (Clubs^[ClubB].Division >= 5) then
            Continue;
          if (Fixtures^[ClubA][Week].Opponent = 0) and (Fixtures^[ClubB][Week].Opponent = 0) then
            if (not IsManaged(ClubA) and not IsManaged(ClubB)) or Accepts then
              SetGame(ClubA, ClubB, Week, 2, 0);
        end;
  MoveBytes(Order, ClubOrder, SizeOf(ClubOrder));
end;

{ 3F79. Four weeks of friendlies by rank, then thirty rounds in each of the five divisions. }
procedure SetUpLeague;
var
  A, B, Group, Manager: Word;

  { 3E6F }
  procedure SetUpFriendlies;
  var
    Order: TClubBytes;
    A, B, Group, Week: Word;
  begin
    MoveBytes(ClubOrder, Order, SizeOf(Order));
    for A := 1 to ClubCount do
      ClubOrder[Clubs^[Order[A]].Rank] := Order[A];
    ShuffleGroups;
    for Week := 1 to 4 do
      for A := 1 to 16 do
        for B := 1 to 16 do
          if (Meetings[A, B] <> 0) and (Meetings[A, B] = FriendlyRounds[Week]) then
            for Group := 1 to 11 do
              SetGame(ClubOrder[GroupStarts[Group] + A], ClubOrder[GroupStarts[Group] + B], Week, 1, 0);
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
  for Manager := 1 to 2 do
    if ManagerClubs[Manager] <> 0 then
      Clubs^[ManagerClubs[Manager]].Marked := 1;
end;

{ 403F }
function IsFreeWeek(Club, Week: Word): Boolean;
begin
  IsFreeWeek := (Week = WeekCount) or (Fixtures^[Club][Week].Opponent = 0);
end;

{ 4079. A club and its next opponent; the managers' own games stay marked. }
procedure ToggleMarked(Club: Word);
var
  Opponent: Word;
begin
  if IsFreeWeek(Club, GameState^.Week + 1) then
    Exit;
  Opponent := Fixtures^[Club][GameState^.Week + 1].Opponent;
  asm
    cld                              { as after the sets the original builds here }
  end;
  if IsManaged(Lo(Club)) or IsManaged(Opponent) then
    Exit;
  with Clubs^[Club] do
  begin
    Marked := Ord(Marked = 0);
  end;
  with Clubs^[Opponent] do
  begin
    Marked := Ord(Marked = 0);
  end;
end;

{ 417A. Each game of the week once, by a club that is not away: in Entrants. }
procedure ListGames(Week: Word);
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
    with Fixtures^[Club][Week] do
    begin
      if (Opponent <> 0) and (Venue and $F <> 0) and (Done[Club] = 0) then
      begin
        Done[Club] := 1;
        Done[Opponent] := 1;
        Inc(TransferCount);
        Entrants[TransferCount] := Club;
      end;
    end;
  end;
end;

{ 4237 }
procedure ShowWeekFixtures(Week: Word);
var
  Line: Byte;
  I, Row, Top, Place, Club: Word;
  S: String20;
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
    DrawScreen(Screen_2906, WorkPage);
    DrawScreen(Screen_4342, WorkPage);
    DrawRightIn(11, NumberString(Week), 2, 24, WorkPage);
    Row := 6;
    Place := Line + Top - 1;
    for I := Top to Top + 15 do
      if I <= TransferCount then
      begin
        DrawRightIn(5, NumberString(I), Row, 17, WorkPage);
        Club := Entrants[I];
        if Clubs^[Club].Marked <> 0 then
          DrawTextIn(14, Tick, Row, 19, WorkPage);
        DrawGame(Club, Week, Row, 39);
        DrawTextIn(5, CompetitionText(Fixtures^[Club][Week].Kind, Week), Row, 62, WorkPage);
        Inc(Row);
      end;
    DrawScreen(Screen_1CFC, WorkPage);
    Highlight(Line + 5, 19, 1);
    ShowMoreMarks(Place, 1, TransferCount, 23, 22);
    VisiblePage^ := WorkPage^;
    ReadKey;
    if KeyCode = KeyEnter then
      ToggleMarked(Entrants[Place])
    else
      ScrollList(Line, Top, 16, TransferCount);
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
  if TransferCount >= 400 then
    Exit;
  Inc(TransferCount);
  TransferList[TransferCount] := Number;
end;

{ 45F4 }
procedure FindTopScorers(var First: Word);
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
    Middle := GoalsAt((First + Last) shr 1);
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
        if not (Players^[Squad[I]].OwnPosition = 0) then
          AddToList(Squad[I]);
  end;

begin
  TransferCount := 0;
  for I := First to First + 15 do
  begin
    Club := ClubOrder[I];
    ListOutfield(Clubs^[Club].Squad);
    if Club = ManagerClubs[1] then
      ListOutfield(GameState^.SecondSquad[1])
    else if Club = ManagerClubs[2] then
      ListOutfield(GameState^.SecondSquad[2]);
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
  I, Size, Part: Word;
begin
  DrawScreen(Screen_1D5E, WorkPage);
  if Player = 0 then
    Exit;
  with Players^[Player] do
  begin
    TextColour := $70;
    Size := Skill + 1;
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
  WageOf := LongInt(MoneySteps[Step]) * 2;
end;

{ 47BD. Falls by a sixteenth for each year after 28, or 31 for a goalkeeper. }
function PriceOf(Player: Word): LongInt;
var
  Limit: Integer;
  Sixteenths: Word;
  Value: LongInt;
begin
  with Players^[Player] do
  begin
    Limit := PriceAges[Ord(OwnPosition = 0)];
    if Limit < Age then
      Sixteenths := Max(16 - (Age - Limit), 0)
    else
      Sixteenths := 16;
    Value := Skill;
    Value := Value + DivisionValues[Clubs^[Club].Division];
    if Value < 0 then
      Value := 0;
    if OwnPosition <> 0 then
      if Age <= PeakAge + 2 then
        Value := Value + PlayerRecords^[Player].CareerGoals div 10;
    Value := Min(256, Value * Sixteenths div 16);
    PriceOf := LongInt(MoneySteps[Value]) * 1000;
  end;
end;

{ 4937 }
function SkillGuess(Player: Word): Byte;
var
  More, Less: Word;
  Value: Integer;
begin
  More := RandomNumber(6);
  Less := RandomNumber(6);
  Value := Players^[Player].Skill + More - Less;
  if Value > 255 then
    Value := 255
  else if Value < 4 then
    Value := 4;
  SkillGuess := Value;
end;

{ 4997 }
function CoachingBonus(Club: Word): Word;
begin
  CoachingBonus := World.Staff^[Clubs^[Club].Staff[Manager_]].Ability shr 5 +
    World.Staff^[Clubs^[Club].Staff[Assistant]].Ability shr 4 + 16;
end;

{ 49EF. Of a club's manager and assistant. }
procedure ChangeStaffRatings(Club: Word; Change: Integer);
var
  Kind: Byte;
  Number: Word;
  Value: Integer;
begin
  with Clubs^[Club] do
  begin
    for Kind := Manager_ to Assistant do
    begin
      Number := Staff[Kind];
      if Number = 0 then
        Continue;
      Value := World.Staff^[Number].Ability + Change;
      if Value < 1 then
        Value := 1
      else if Value > 176 then
        Value := 176;
      World.Staff^[Number].Ability := Value;
    end;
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
function PlayerStrength(Player: Word; Strict: Boolean): Integer;
var
  Value: Integer;
begin
  PlayerStrength := 0;
  if CannotPlay(Player) then
    Exit;
  with PlayerRecords^[Player] do
  begin
    Value := Players^[Player].Skill + Energy - 62;
    if Confidence < 32 then
      Inc(Value, Confidence)
    else if (Players^[Player].OwnPosition = 0) then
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
  HeightOf := Heights[Players^[Player].OwnPosition] + PByteArray(PlayerNamePool)^[Player] mod 6;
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
      Value := Nature - 1 - (18 - Age) * 3;
      Hardness := Max(Value, 0);
    end
    else
      Hardness := Nature - Ord(Odd(PeakSkill));
  end;
end;

{ 4DE1. By the player's number and position. }
function IsRightFooted(Player: Word): Boolean;
begin
  IsRightFooted := RightFeet[FootKinds[Player mod 3], Players^[Player].OwnPosition] <> 0;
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
  IsOutOfPosition := (Position = 0) <> (Players^[Player].OwnPosition = 0);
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
  I, Best, Value, BestValue: Word;
  Side: Integer;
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
  I, Player, Bonus, Value: Word;
  Line: Byte;
begin
  Bonus := CoachingBonus(Club);
  for I := 0 to 3 do
    LineStrengths[I, Side] := 0;
  for I := 1 to 11 do
  begin
    Player := Clubs^[Club].Squad[I];
    if Player = 0 then
      Continue;
    Value := PlayerStrength(Player, False);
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
      Inc(LineStrengths[I, Side], LineStrengths[I, Side] div HomeParts[Ord(Clubs^[Club].Division = 0)]);
end;

{ 51E4. Full skill for four years from the peak age, less before and after. }
procedure MoveSkill(Player: Word);
var
  Years: Integer;
begin
  with Players^[Player] do
  begin
    if (Age >= PeakAge) and (Age <= PeakAge + 3) then
    begin
      Skill := PeakSkill;
      Exit;
    end;
    if Age > PeakAge + 3 then
      Years := Age - PeakAge - 3
    else
      Years := (PeakAge - Age) shr 1;
    Skill := (PeakSkill * (16 - (Min(15, Years)))) shr 4;
  end;
end;

{ 52BB }
procedure SetPeakAge(Player: Word);
var
  Less, More: Word;
begin
  with Players^[Player] do
  begin
    Less := RandomNumber(3);
    More := RandomNumber(3);
    PeakAge := PeakAges[Ord(OwnPosition = 0)] + More - Less;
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
  with PlayerRecords^[Player] do
  begin
    if Hardness(Player) < 4 then
      GiveSafeOrders(Player);
    case Players^[Player].Position of
      0, 1, 3, 4:
        begin
          SetBit(5, Orders);
          SetBit(1, Orders);
        end;
      2:
        begin
          SetBit(5, Orders);
          SetBit(6, Orders);
          SetBit(2, Orders);
        end;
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
  Year, Less, More: Word;
  Goals: Integer;
begin
  with Players^[Player] do
  begin
    with PlayerRecords^[Player] do
    begin
      PWord(StudioSeedPtr)^ := Player;
      CareerGames := 0;
      CareerGoals := 0;
      for Year := 20 to Age do
        if CoinFlip then
          Inc(CareerGames, RandomNumber(32));
      if CareerGames = 0 then
        Exit;
      if OwnPosition = 0 then
      begin
        Less := RandomNumber(CareerGames shr 1);
        More := RandomNumber(CareerGames);
        CareerGoals := CareerGames + More - Less;
      end
      else
      begin
        Goals := CareerGames div GamesPerGoal[OwnPosition];
        Less := RandomNumber(Goals div 2);
        More := RandomNumber(Goals);
        Goals := Goals + More - Less;
        if Goals > 0 then
          CareerGoals := Goals;
      end;
    end;
  end;
end;

{ 5594. Part of Whole with two decimals, not a percentage: 1.50 for three goals in two games. }
function PercentString(Part, Whole: LongInt): String10;
var
  Value, Units: LongInt;
  T, First: String10;
begin
  if Part = 0 then
    Value := 0
  else
    Value := Part * 100 div Max(Whole, 1);
  Units := Value div 100;
  Str(Value - Units * 100:2, T);
  if T[1] = ' ' then
    T[1] := '0';
  T := NumberString(Units) + '.' + T;
  PercentString := T;
end;

{ 5647. The league file gives age and peak skill; the rest is drawn, with the player's number as the seed. }
procedure SetUpSquad(ClubNo: Word);
var
  I, Player, More, Less: Word;
begin
  with Clubs^[ClubNo] do
  begin
    for I := 1 to SquadCount do
    begin
      Player := Squad[I];
      with Players^[Player] do
      begin
        with PlayerRecords^[Player] do
        begin
          PWord(StudioSeedPtr)^ := Player;
          Club := ClubNo;
          OwnPosition := FormationPositions[ClubFormations[Club], I];
          Position := OwnPosition;
          Nature := RandomNumber(16);
          if Age = 0 then
          begin
            More := RandomNumber(7);
            Less := RandomNumber(7);
            Age := TypicalAges[Ord(OwnPosition = 0)] + More - Less;
          end;
          SetPeakAge(Player);
          if ResetSkills <> 0 then
            PeakSkill := 256 - Rank;
          MoveSkill(Player);
          Wage := Skill;
          Confidence := RandomNumber(32);
          if OneIn(SquadCount) then
            ContractStatus := Listed
          else
            SetContract(Player);
          Dec(ContractWeeks, RandomNumber(57));
          if Skill > StarSkill then
            SetBit(International, Flags);
          SetPlayerInstructions(Player);
          RestPlayer(Player);
          MakeUpCareer(Player);
        end;
      end;
    end;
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
    CountTrialists(Clubs^[ManagerClubs[GameState^.ActiveManager]].Squad);
    CountTrialists(GameState^.SecondSquad[GameState^.ActiveManager]);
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
      DrawTextIn(PositionColours[I], PositionNames[I], I + 5, 60, WorkPage);
    Highlight(TrialistLine + 4, 59, 20);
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
begin
  with Clubs^[Club] do
  begin
    for I := 1 to 3 do
    begin
      Player := (Feeders[I] - 1) * 20;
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
function SquadSlot(Player: Word; var Club: TClub): Word;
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
function FreeSlot(var Squad: TSquad): Word;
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
  CountPlayers(Clubs^[Club].Squad);
  CountPlayers(GameState^.SecondSquad[Manager]);
  HasEnoughPlayers := Count >= (World.Staff^[Clubs^[Club].Staff[Chairman]].Ability - 1) div 16 + 22;
end;

{ 5D9D }
function NewInitial: Byte;
begin
  NewInitial := InitialLetters[RandomNumber(InitialCount)];
end;

{ 5DBA. The position asked for decides which one he is best at. }
procedure TakeTrialist(Manager, ClubNo: Word);
var
  Player, Value, Need, Slot, FromScout: Word;
  NewPosition, Asked: Byte;
  Side: Integer;
  Found: Boolean;
  NewSquad: PSquad;
begin
  NewTrialist := 0;
  if IsSquadFull(Manager) then
    Exit;
  NewPosition := ChoosePosition(True);
  if NewPosition = 255 then
    Exit;
  Player := FreeTrialist;
  with Players^[Player] do
  begin
    with PlayerRecords^[Player] do
    begin
      with Clubs^[ClubNo] do
      begin
        Asked := NewPosition;
        if NewPosition <> 0 then
        begin
          Need := RandomNumber(5) + 9;
          Side := Pos(Chr(NewPosition), SidedPositions);
          Found := False;
          repeat
            Value := RandomNumber(13);
            OwnPosition := Value;             { IsRightFooted looks at it }
            if PositionSuits[NewPosition, Value] >= Need then
              if (Side = 0) or ((Side > 3) = IsRightFooted(Player)) then
                Found := True;
          until Found;
          NewPosition := Value;
        end;
        if not InLeagueNation(ManagerClubs[Manager]) then
          PlayerNations^[Player] := ClubNations^[ManagerClubs[Manager]];
        PlayerInitials^[Player] := NewInitial;
        FillBytes(Players^[Player], SizeOf(TPlayer), 0);
        FillBytes(PlayerRecords^[Player], SizeOf(TPlayerRecord), 0);
        NewSquad := @GameState^.SecondSquad[Manager];
        Slot := FreeSlot(NewSquad^);
        if Slot = 0 then
        begin
          NewSquad := @Squad;
          Slot := FreeSlot(NewSquad^);
        end;
        NewSquad^[Slot] := Player;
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
        begin
          FromScout := RandomNumber(World.Staff^[Clubs^[ClubNo].Staff[Scout]].Ability);
          Value := RandomNumber(177 - Rank) + FromScout;
        end;
        PeakSkill := (Value + 79) div 2;
        MoveSkill(Player);
        Dec(Skill, RandomNumber(Skill shr 1));
        SetNewForm(Player);
        Wage := 20;
        ContractStatus := Trialist;
        SetPlayerInstructions(Player);
        Inc(SquadCount);
        NewTrialist := Player;
      end;
    end;
  end;
end;

{ 60B1 }
procedure CreatePlayer(ClubNo, Slot: Word; NewPosition: Byte);
var
  Player, Less, More: Word;
begin
  Player := FreePlayer(ClubNo);
  PlayerInitials^[Player] := NewInitial;
  FillBytes(Players^[Player], SizeOf(TPlayer), 0);
  FillBytes(PlayerRecords^[Player], SizeOf(TPlayerRecord), 0);
  Clubs^[ClubNo].Squad[Slot] := Player;
  with Players^[Player] do
  begin
    Club := ClubNo;
    OwnPosition := NewPosition;
    Position := NewPosition;
    Nature := RandomNumber(16);
    Less := RandomNumber(3);
    More := RandomNumber(2);
    Age := NewAges[Ord(OwnPosition = 0)] + More - Less;
    SetPeakAge(Player);
    PeakSkill := 256 - Clubs^[ClubNo].Rank;
    MoveSkill(Player);
    SetNewForm(Player);
    SetContract(Player);
    SetPlayerInstructions(Player);
  end;
end;

{ 61C5. Twenty numbers for each club. }
procedure SetUpPlayers;
var
  Club, I, Before: Word;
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

{ 6291. The first line of the history is the newest. }
procedure AddTransfer(NewPlayer, ClubNo, Manager: Word; Other: Byte);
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
        Age := Age;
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
  with ClubHistories^[Club] do
  begin
    with PlayerRecords^[Player] do
    begin
      Keep(MostGames, CareerGames);
      if Sold <> 0 then
        AddTransfer(Player, Club, Manager, Buyer);
      if (Players^[Player].OwnPosition = 0) then
        Exit;
      Keep(TopSeason, SeasonGoals);
      Keep(TopTotal, CareerGoals);
    end;
  end;
end;

{ 6448 }
procedure GiveContract(Player: Word; Weeks, NewWage: Byte; Star: Boolean);
begin
  with PlayerRecords^[Player] do
  begin
    ContractStatus := 0;
    ContractWeeks := Weeks;
    Wage := NewWage;
    AssignBit(International, Flags, Star);
  end;
end;

{ 6498. One year for the old, longer ones for the young. }
procedure SetContract(Player: Word);
var
  Seasons: Word;
begin
  with Players^[Player] do
  begin
    if Age > PeakAge + 2 then
      Seasons := 1
    else if Age < 22 then
      Seasons := RandomNumber(2) + 2
    else if Age < 25 then
      Seasons := RandomNumber(3) + 1
    else if Age <= PeakAge + 1 then
      Seasons := RandomNumber(2) + 1
    else
      Seasons := RandomNumber(4);
    GiveContract(Player, ContractLengths[Seasons], Skill, Skill > StarSkill);
  end;
end;

{ 662F }
procedure OfferForSale(Player: Word);
var
  S: String10;
begin
  if Player = 0 then
    Exit;
  if PlayerRecords^[Player].ContractStatus = Listed then
    Exit;
  if ReportIf(Players^[Player].Age < 18, 'You can''t sell youth players') then
    Exit;
  S := PlayerName(Player);
  if not Confirm('Sell ' + S) then
    Exit;
  ShowMessage(S + ' has been placed on the transfer market');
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
  ClubNo, I, J, Slot, Player: Word;
  C: PClub;
  Reserves: PSquad;

  { 6727 }
  procedure Drop(var NewSquad: TSquad; Slot: Word);
  begin
    DropPlayer(NewSquad, Slot);
    Dec(C^.SquadCount);
  end;

  { 674C }
  procedure Add(Slot: Word; NewPosition: Byte);
  begin
    CreatePlayer(ClubNo, Slot, NewPosition);
    Inc(C^.SquadCount);
  end;

  { 6776. While there are too many, those under 19 or without a contract go. }
  procedure Thin(var NewSquad: TSquad);
  var
    I: Word;
  begin
    for I := 1 to 20 do
      if SquadLimits[C^.Division] <= C^.SquadCount then
        if NewSquad[I] <> 0 then
          if (Players^[NewSquad[I]].Age < 19) or (PlayerRecords^[NewSquad[I]].ContractWeeks = 0) then
            Drop(NewSquad, I);
  end;

begin
  ClubNo := ManagerClubs[Manager];
  C := @Clubs^[ClubNo];
  Reserves := @GameState^.SecondSquad[Manager];
  C^.Tactics := FormationTactics[ClubFormations[ClubNo]];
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
      Add(I, FormationPositions[ClubFormations[ClubNo], I]);
  for I := 14 to SquadLimits[C^.Division] do
    if C^.Squad[I] = 0 then
      Add(I, FormationPositions[ClubFormations[ClubNo], I]);
  for I := 1 to C^.SquadCount do
  begin
    with Players^[C^.Squad[I]] do
    begin
      Position := OwnPosition;
    end;
  end;
  PickTeam(C^, ClubNo);
  if not (Players^[C^.Squad[1]].OwnPosition = 0) then
  begin
    Add(C^.SquadCount + 1, 0);
    SwapBytes(C^.Squad[C^.SquadCount], C^.Squad[1], 2);
  end;
  for I := 1 to C^.SquadCount do
  begin
    Player := C^.Squad[I];
    with Players^[Player] do
    begin
      if I < 12 then
        Position := FormationPositions[ClubFormations[ClubNo], I];
      with PlayerRecords^[Player] do
      begin
        Orders := 0;
        if ContractWeeks > 0 then
        begin
          if ContractStatus = Listed then
            ContractStatus := 0;
        end
        else if Age < 18 then
          SetContract(Player);
      end;
    end;
  end;
end;

{ 6BAC. Not his last club, not one of the first three, not one with a better manager. }
function WouldEmploy(Number, ClubNo: Word): Boolean;
begin
  with World.Staff^[Number] do
  begin
    WouldEmploy := (LastClub <> ClubNo) and (Clubs^[ClubNo].Place > 3)
      and (World.Staff^[Clubs^[ClubNo].Staff[Manager_]].Ability < Max(Ability, 32)) and not IsManaged(ClubNo);
  end;
end;

{ 6DB5. Up to five of a manager's best foreigners leave for a week. }
procedure EverySixthWeek;
var
  Manager, Count: Word;
  Nation: Byte;

  { 6C45 }
  procedure CallUp(var Squad: TSquad);
  var
    I, Player: Word;
  begin
    for I := 1 to 20 do
    begin
      Player := Squad[I];
      if (Player = 0) or (Count >= 5) then
        Continue;
      with PlayerRecords^[Player] do
      begin
        if PlayerNations^[Player] <> Nation then
          if Players^[Player].Skill > RandomNumber(100) + StarSkill then
            if (Energy > 0) and BitSet(International, Flags) then
            begin
              SetBit(Away, Flags);
              Inc(Count);
            end;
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
      CallUpAtRandom(Clubs^[ManagerClubs[Manager]].Squad);
      CallUpAtRandom(GameState^.SecondSquad[Manager]);
    end;
end;

{ 6EC0. Cup 0: the league. }
procedure ShowHonours(Manager: Word; Cup: Byte);
var
  Before: ShortInt;
  S: String80;

  { 6E20 }
  procedure Congratulate(S: String80);
  begin
    DrawScreen(Screen_2B70, WorkPage);
    DrawClubName(ManagerClubs[Manager], 1, 1);
    DrawScreen(Screen_4EDA, WorkPage);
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
    Before := SeasonRecords^[1].Own[Manager].Division;
    if (Before = Division) and (Place = 1) then
    begin
      if Division = 0 then
        Congratulate(OnWinningText + 'THE ' + DivisionNames[Division])
      else
        Congratulate(OnWinningText + DivisionNames[Division]);
    end
    else if Before > Division then
      Congratulate('ON GAINING PROMOTION');
  end;
end;

{ 70A5. The managers of the month. }
procedure EveryNinthWeek;
var
  First, I, Most: Word;
  NewDivision: Byte;

  { 6FD1 }
  procedure ShowManagers;
  var
    NewDivision: Byte;
  begin
    DrawScreen(Screen_716A, WorkPage);
    DrawScreen(Screen_4EDA, WorkPage);
    for NewDivision := 0 to 4 do
    begin
      DrawTextIn(DivisionColours[NewDivision], DivisionNames[NewDivision], NewDivision + 19, 15, WorkPage);
      DrawClubName(GameState^.MonthClubs[NewDivision], NewDivision + 19, 51);
      DrawText(StaffNames^[GameState^.MonthManagers[NewDivision]], NewDivision + 19, 32, WorkPage);
    end;
    VisiblePage^ := WorkPage^;
    ReadKey;
  end;

begin
  First := 1;
  for NewDivision := 0 to 4 do
  begin
    Most := 0;
    for I := First to First + 15 do
    begin
      with Clubs^[ClubOrder[I]] do
      begin
        if RecentPoints > Most then
        begin
          Most := RecentPoints;
          GameState^.MonthClubs[NewDivision] := ClubOrder[I];
          GameState^.MonthManagers[NewDivision] := Staff[Manager_];
        end;
      end;
    end;
    Inc(First, 16);
    ChangeStaffRatings(GameState^.MonthClubs[NewDivision], 4);
  end;
  for I := 1 to ClubCount do
  begin
    with Clubs^[I] do
    begin
      RecentPoints := 0;
    end;
  end;
  ShowManagers;
end;

{ 718B. Brown injured, magenta suspended, red away; else his position's colour. }
function NameColour(Player, Position: Word): Word;
begin
  with PlayerRecords^[Player] do
  begin
    if Energy = 0 then
      NameColour := 6
    else if BitSet(Suspended, Flags) or BitSet(SentOff, Flags) then
      NameColour := 5
    else if BitSet(Away, Flags) then
      NameColour := 4
    else
      NameColour := PositionColours[Position];
  end;
end;

{ 7316. Club: one of the finalists. }
procedure AwardCup(Club, Week: Word);

  { 7217. The winner plays in European cup Next. }
  procedure Award(Cup, Next: Byte; Gain: Word);
  var
    Winner: Word;
    Won: Boolean;
  begin
    if Cup = 8 then
      Won := IsAggregateWinner(Club, 48, 53)
    else
      Won := IsWinner(Club, Week);
    if Won then
      Winner := Club
    else
      Winner := Fixtures^[Club][Week].Opponent;
    RaiseRating(Winner, Gain);
    with Clubs^[Winner] do
    begin
      EuropeanCup := Next;
      if IsManaged(Winner) then
      begin
        ShowHonours(Ord(ManagerClubs[1] <> Winner) + 1, Cup);
        PayCupPrize(Ord(ManagerClubs[1] <> Winner) + 1, Week, Cup);
      end;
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
procedure MarkEuropeanClubs;
var
  Winner: Word;

  function CupOf(Club: Word): ShortInt;
  begin
    CupOf := Clubs^[Club].EuropeanCup;
  end;

  { 7373. The best club of the league, from the second on, without a place. }
  procedure MarkNext(Cup: Byte);
  var
    I: Word;
  begin
    I := 18;
    while CupOf(ClubOrder[I]) <= Cup do
      Inc(I);
    Clubs^[ClubOrder[I]].EuropeanCup := Cup;
  end;

  { 73B9 }
  procedure MarkFinalist(Kind, Cup: Byte);
  var
    Club: Word;
  begin
    Club := SeasonRecords^[1].Finalists[Kind, 0];
    if CupOf(Club) > Cup then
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
procedure PickTeam(var Club: TClub; Number: Word);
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
    Middle := PositionAt((First + Last) shr 1);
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

{ 785F. The league's games, by name within each division. }
procedure PrepareResults(Week: Word);
var
  I: Word;

  { 7758 }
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
var
  T: String15;
begin
  BaseName := Copy(GamePath.Name, 1, Pos('.', GamePath.Name) - 1);
end;

{ 78D2. The saved game's name with the year as extension. }
procedure SaveSeason;
var
  Path: TPathRecord;
  Save: String80;
  Name: String15;
  Year: String10;
begin
  Dec(GameState^.Week);
  Save := SavePath;
  Path := GamePath;
  Name := BaseName;
  GamePath.Name := Name + '.' + ShortYear(GameState^.Season + LeagueYear - 1);
  SavePath := GamePath.Folder + GamePath.Name;
  SaveGame;
  GamePath := Path;
  SavePath := Save;
  GameState^.Week := WeekCount;
end;

{ 799E }
procedure LoadSeason(Name: string);
var
  Path: TPathRecord;
  Save: String80;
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
function IsAboveClub(Player, Club: Word): Boolean;
begin
  IsAboveClub := Players^[Player].Skill - 80 > Strength(Club);
end;

{ 7AA4 }
function IsTooGood(Player, Club: Word): Boolean;
begin
  IsTooGood := Players^[Player].Skill - 96 > 177 - Clubs^[Club].Rank;
end;

{ 7B1F }
procedure InitGameFiles;
begin
  GamePath.Name := 'save1.1-0';
  if IsOnFloppy then
  begin
    ShowMessage('Type install to install to hard disk');
    Halt;
  end;
end;

end.
