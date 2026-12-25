{ Money, cups, records and transfers: the whole of original unit 06E4, as Pascal.

  The week's cash flow of a club, the draws of the domestic and European cups and their screens, the club
  history, the records of a finished season, promotion and relegation, contracts, and the week's transfers.
  The rules of matchaux.pas and helpers.pas hold: behaviour, widths, random draws and visible order are the
  original's, names describe the code, addresses are the original's.

  Cups have the numbers of CompetitionNames: 3 and 4 are domestic, 6, 7 and 8 European, 6 with a group stage. }
unit Finance;
{$mode fpc}
{$calling pascal}
{$F+,Q-,R-,S-,B-}
interface

uses
  GameData;

procedure ReadPageKey;
function StaffSalary(Number: Word): LongInt;
procedure CloseWeek;
procedure DrawDomesticCup(Week, Cup: Byte);
procedure StartFixtures;
function NextCupWeek(Week: Word): Word;
procedure DrawEuropeanCup(Week: Word; Cup: Byte);
procedure ShowWeekGames(Week: Word; Kind: Byte; Wait: Boolean);
procedure ShowTwoWeeks(Kind: Byte; Wait: Boolean);
procedure ShowCup(Cup: Byte; Wait: Boolean);
procedure ShowTeamHistory(Club: Word);
procedure RecordSeason;
procedure StartNewOrder;
procedure SignPlayer(Player, Club, Slot: Word; var Squad: TSquad);
procedure RemovePlayer(Player, Club: Word);
function AskAboutPlayer(const Lower, Upper; Player: Word): Boolean;
procedure AgePlayers;
procedure RaisePrice(Player: Word; var Price: LongInt);
procedure SellListed;
function OfferTrialContract(Player: Word): Boolean;

implementation

uses
  GameVars, RunTime, Studio, Helpers, MatchAux, Compet, MatchDay;

const
  LastWeek = 58;

procedure ShowWorkPage;
begin
  VisiblePage^ := WorkPage^;
end;

function ActiveClub: Word;
begin
  ActiveClub := ManagerClubs[GameState^.ActiveManager];
end;

function OpponentOf(Club, Week: Word): Byte;
begin
  OpponentOf := Fixtures^[Club, Week].Opponent;
end;

function KindOf(Club, Week: Word): Byte;
begin
  KindOf := Fixtures^[Club, Week].Kind;
end;

function FixtureOf(Club, Week: Word): PFixture;
begin
  FixtureOf := @Fixtures^[Club, Week];
end;

function DivisionOf(Club: Word): ShortInt;
begin
  DivisionOf := Clubs^[Club].Division;
end;

{ 0 away, 1 at home, 2 marked for a list. }
function Ground(Club, Week: Word): Byte;
begin
  Ground := Fixtures^[Club, Week].Venue and $F;
end;

{ ---- Keys of the paged screens ---- }

{ 0000. Enter and PgDn go on, PgUp, Delete and Backspace go back. }
procedure ReadPageKey; [public, alias: 'ReadPageKey'];
begin
  ReadKey;
  case KeyCode of
    KeyEnter, KeyPageDown:
      SetKeyCode(KeyDown);
    KeyPageUp, KeyDelete, KeyBackspace:
      SetKeyCode(KeyUp);
  end;
end;

{ ---- The week's cash flow ---- }

{ 0030. Wages of both squads. A win in a cup or the league costs a fifth of them as bonuses. }
function CountPlayerSalaries: LongInt;
var
  Sum, Bonus: LongInt;
  Money: ^TManager;
  I, Manager, Club, Week: Word;
  Kind: Byte;
  Squad, Second: ^TSquad;

  procedure Add(Player: Word);
  begin
    if Player <> 0 then
      Inc(Sum, WageOf(PlayerRecords^[Player].Wage));
  end;

begin
  Club := ActiveClub;
  Squad := @Clubs^[Club].Squad;
  Manager := GameState^.ActiveManager;
  Second := @GameState^.SecondSquad[Manager];
  Sum := 0;
  for I := 1 to 20 do
  begin
    Add(Squad^[I]);
    Add(Second^[I]);
  end;
  Week := GameState^.Week;
  Kind := KindOf(Club, Week);
  Bonus := 0;
  if (OpponentOf(Club, Week) <> 0) and not (Kind in [1, 2, 9]) then
    if IsWinner(Club, Week) then
      Bonus := Sum div 5;
  Money := @Managers^[Manager];
  Money^.WinBonuses := Bonus;
  CountPlayerSalaries := Sum;
end;

{ 01DF }
function StaffSalary(Number: Word): LongInt; [public, alias: 'StaffSalary'];
var
  Rate, Ability: LongInt;
begin
  Ability := Staff^[Number].Ability;
  Rate := StaffRates[ShortInt(Staff^[Number].Kind)];
  StaffSalary := Rate * Ability;
end;

{ 021A }
function CountStaffSalaries: Word;
var
  Sum: Word;
  Kind: ShortInt;
  Club: PClub;
begin
  Club := @Clubs^[ActiveClub];
  Sum := 0;
  for Kind := 1 to 4 do
    Sum := Word(Sum + StaffSalary(Club^.Staff[Kind]));
  CountStaffSalaries := Sum;
end;

{ 0278. Every cup game is on television. }
procedure CountCoverage;
var
  Money: ^TManager;
  Fixture: PFixture;
  Club, Week: Word;
begin
  Money := @Managers^[GameState^.ActiveManager];
  Money^.TVCoverage := 0;
  Money^.RadioCoverage := 0;
  Club := ActiveClub;
  Week := GameState^.Week;
  Fixture := FixtureOf(Club, Week);
  if (Fixture^.Opponent = 0) or (Fixture^.Kind in [1, 2]) then
    Exit;
  if (Fixture^.Kind <> 0) or OneIn(TVChances[DivisionOf(Club)]) then
    Money^.TVCoverage := 10000;
  if (Money^.TVCoverage <> 0) or (Fixture^.Kind <> 0) or OneIn(RadioChances[DivisionOf(Club)]) then
    Money^.RadioCoverage := 1000;
end;

{ 0380. A club in debt may get help, the more likely the better the chairman. Funds above 99 million go away. }
procedure CountDirectors(Manager: Word);
var
  Money: ^TManager;
  Club, Week, Chairman: Word;
  Kind: Byte;
begin
  Club := ManagerClubs[Manager];
  Week := GameState^.Week;
  Money := @Managers^[Manager];
  Money^.HandOut := 0;
  Kind := KindOf(Club, Week);
  if (OpponentOf(Club, Week) = 0) or (Kind in [1, 2]) then
    Money^.Sundries := 0
  else
    Money^.Sundries := Max(500, OverdraftLimit(Club) div 120 - 7000);
  Chairman := Clubs^[Club].Staff[4];
  if Chairman = 0 then
    Exit;
  if Money^.Funds < 0 then
    if OneIn(Word($B0 - Staff^[Chairman].Ability + $20) shr 2) then
    begin
      Money^.HandOut := DirectorsGift(Club);
      Exit;
    end;
  if Money^.Funds > 99000000 then
    Inc(Money^.Sundries, Money^.Funds - 99000000);
end;

{ 04DB }
procedure CountMaintenance(Manager: Word);
begin
  Managers^[Manager].GroundMaintenance := GroundCosts(ManagerClubs[Manager]) div 4;
end;

{ 051B }
procedure PayLeaguePrize(Manager: Word);
var
  Club: Word;
  Prize: LongInt;
begin
  Club := ManagerClubs[Manager];
  if Clubs^[Club].Place > 3 then
    Exit;
  Prize := LeaguePrizes[DivisionOf(Club), Clubs^[Club].Place];
  Inc(Managers^[Manager].PrizeMoney, Prize * 1000);
end;

{ 0596 }
procedure CountSponsorship(Manager: Word);
var
  Club: Word;
  Money: LongInt;
begin
  if GameState^.Week mod 6 <> 0 then
  begin
    Managers^[Manager].Sponsorship := 0;
    Exit;
  end;
  Club := ActiveClub;
  Money := SponsorRates[DivisionOf(Club)];
  Money := Money * 1000 + Word((17 - Clubs^[Club].Place) * 1000);
  Managers^[Manager].Sponsorship := Money;
end;

{ 067E. Funds below -660 cost interest. Shows each manager's cash flow, also to one without a club. }
procedure CloseWeek; [public, alias: 'CloseWeek'];
var
  Manager: Word;
  Money: ^TManager;

  { 0657 }
  procedure CloseEntry(var Shown, Collected: LongInt);
  begin
    Shown := Collected;
    Collected := 0;
  end;

begin
  for Manager := 1 to GameState^.ManagerCount do
  begin
    GameState^.ActiveManager := Byte(Manager);
    if ManagerClubs[Manager] <> 0 then
    begin
      Money := @Managers^[Manager];
      Money^.PlayerSalaries := CountPlayerSalaries;
      Money^.StaffSalaries := CountStaffSalaries;
      CountSponsorship(GameState^.ActiveManager);
      CountCoverage;
      CountMaintenance(GameState^.ActiveManager);
      CountDirectors(GameState^.ActiveManager);
      if GameState^.Week = LastWeek then
        PayLeaguePrize(GameState^.ActiveManager);
      Money^.TotalIn := Money^.Gate + Money^.PrizeMoney + Money^.TVCoverage + Money^.RadioCoverage + Money^.Sponsorship
        + Money^.PlayersSold + Money^.HandOut;
      if Money^.Funds >= -660 then
        Money^.Interest := 0
      else
        Money^.Interest := Abs(Money^.Funds) div 660;
      Money^.TotalOut := Money^.Interest + Money^.PlayersBought + Money^.Contracts + Money^.Sundries
        + Money^.GroundMaintenance + Money^.PlayerSalaries + Money^.StaffSalaries + Money^.WinBonuses;
      Inc(Money^.Funds, Money^.TotalIn - Money^.TotalOut);
      CloseEntry(Money^.GateShown, Money^.Gate);
      CloseEntry(Money^.PrizeMoneyShown, Money^.PrizeMoney);
      CloseEntry(Money^.PlayersSoldShown, Money^.PlayersSold);
      CloseEntry(Money^.ContractsShown, Money^.Contracts);
      CloseEntry(Money^.PlayersBoughtShown, Money^.PlayersBought);
    end;
    ShowCashflow;
  end;
end;

{ ---- Cup draws ---- }

{ 08A3. The clubs of Entrants[1..Count] in random pairs, drawn from the end. }
procedure DrawTies(Count: Word; Week, Cup, Mark: Byte);
var
  Tie, I: Word;
begin
  for Tie := 1 to Count shr 1 do
  begin
    for I := 1 to 2 do
    begin
      SwapBytes(Entrants[RandomNumber(Count)], Entrants[Count], 1);
      Dec(Count);
    end;
    SetGame(Entrants[Count + 1], Entrants[Count + 2], Week, Cup, Mark);
  end;
end;

{ 0AD1. Draws a round of cup 3 or 4 from the winners of the last one and shows it. }
procedure DrawDomesticCup(Week, Cup: Byte); [public, alias: 'DrawDomesticCup'];
var
  Manager, Count: Word;

  { 0926. Cup 3 without the first division, cup 4 with the first 64 clubs of the nation. }
  procedure TakeFirstRound;
  var
    I, N: Word;
  begin
    Count := 64;
    if Cup = 3 then
    begin
      for I := 17 to 80 do
        Entrants[I - 16] := ClubOrder[I];
      Exit;
    end;
    N := 0;
    for I := 1 to ClubCount do
      if InLeagueNation(ClubOrder[I]) then
      begin
        Inc(N);
        Entrants[N] := ClubOrder[I];
        if N = Count then
          Exit;
      end;
  end;

  { 09AE }
  procedure RewardClubs;
  var
    I, Gain: Word;
  begin
    Gain := Ord((Week = 37) or (Week = 51)) + 1;
    for I := 1 to Count do
      RaiseRating(Entrants[I], Gain);
    if Count = 2 then
      if Cup = 3 then
        MoveBytes(Entrants, GameState^.CupFinalists[1], 2)
      else
        MoveBytes(Entrants, GameState^.CupFinalists[3], 2);
  end;

  { 0A44 }
  procedure TakeWinners(Clubs_, Played: Word);
  var
    I, N, Club: Word;
  begin
    Count := Clubs_;
    N := 0;
    for I := 1 to ClubCount do
    begin
      Club := ClubOrder[I];
      if OpponentOf(Club, Played) <> 0 then
        if KindOf(Club, Played) = Cup then
          if IsWinner(Club, Played) then
          begin
            Inc(N);
            Entrants[N] := ClubOrder[I];
          end;
    end;
    RewardClubs;
  end;

begin
  if Cup = 3 then
    case Week of
      8: TakeFirstRound;
      14: TakeWinners(32, 8);
      18: TakeWinners(16, 14);
      25: TakeWinners(8, 18);
      31: TakeWinners(4, 25);
      37: TakeWinners(2, 31);
    end
  else if Cup = 4 then
    case Week of
      23: TakeFirstRound;
      29: TakeWinners(32, 23);
      35: TakeWinners(16, 29);
      41: TakeWinners(8, 35);
      46: TakeWinners(4, 41);
      51: TakeWinners(2, 46);
    end;
  DrawTies(Count, Week, Cup, 1);
  if (Week = 8) or (Week = 23) then
    Exit;
  DrawingCup := 1;
  ShowCup(Cup, True);
  DrawingCup := 0;
  case Week of
    14, 18, 25, 29, 35, 41: ArrangeFriendlies(Week);
  end;
  for Manager := 1 to GameState^.ManagerCount do
    PayCupPrize(Manager, Week, Cup);
end;

{ 0E75. Empties the season's records and draws the first rounds of the European cups, 32 clubs each in two legs.
  The best clubs of the league go to the cups by their place in ClubOrder; no club enters two. }
procedure StartFixtures; [public, alias: 'StartFixtures'];
var
  I, J, Count, Pick: Word;
  Entered: array[1..ClubCount] of Byte;
  FromNation: array[1..128] of Byte;

  { 0C23 }
  procedure AddEntrant(Place, Club: Word);
  var
    Nation: Byte;
  begin
    Inc(Count);
    Entrants[Place] := Byte(Club);
    Entered[Club] := 1;
    Nation := ClubNations^[Club];
    Inc(FromNation[Nation]);
  end;

  { 0DCC }
  procedure DrawFirstRound(Cup: Byte; PerNation: Word);
  var
    I, Club: Word;

    { 0C68 }
    procedure AddQualified(Cup: Byte);
    var
      I, Club: Word;
    begin
      for I := 1 to ClubCount do
      begin
        Club := ClubOrder[I];
        if Clubs^[Club].EuropeanCup = Cup then
          if Entered[Club] = 0 then
            AddEntrant(Count + 1, Club);
      end;
    end;

    { 0CD0. Random clubs from place 81 on, at most PerNation of a nation, never of the league's nation. }
    procedure AddForeign(PerNation: Word);
    var
      Left: Word;
      Club, Nation: Byte;
    begin
      Left := 96;
      while Count < 32 do
      begin
        Pick := Word(RandomNumber(Left) + 80);
        Club := Entrants[Pick];
        if (Pick < 81) or not InLeagueNation(Club) then
          if Entered[Club] = 0 then
          begin
            Nation := ClubNations^[Club];
            if FromNation[Nation] < PerNation then
              AddEntrant(Count + 1, Club);
          end;
        SwapBytes(Entrants[Pick], Entrants[Left + 80], 1);
        if Left > 1 then
          Dec(Left)
        else
          Exit;
      end;
    end;

  begin
    AddQualified(Cup);
    FillBytes(FromNation, SizeOf(FromNation), 0);
    AddForeign(PerNation);
    if Count < 32 then
      AddForeign(32);
    DrawTies(32, 10, Cup, 0);
    for I := 1 to 32 do
    begin
      Club := Entrants[I];
      if Ground(Club, 10) = 0 then
        SetGame(Entrants[I], OpponentOf(Club, 10), 12, Cup, 1);
    end;
  end;

begin
  if GameState^.Season <> 1 then
    MarkEuropeanClubs;
  FillBytes(ManagerLogs^, SizeOf(TManagerLogs), 0);
  FillBytes(Fixtures^, SizeOf(TFixtures), 0);
  FillBytes(Results^, SizeOf(TResults), 0);
  FillBytes(GroupClubs, 8, 0);
  FillBytes(GroupTables^, SizeOf(TGroupTables), 0);
  FillBytes(LeagueTable^, SizeOf(TLeagueTable), 0);
  for I := 1 to ClubCount do
    for J := 1 to WeekCount do
      Fixtures^[I, J].Kind := WeekKinds[J];
  Count := 0;
  FillBytes(Entered, SizeOf(Entered), 0);
  MoveBytes(ClubOrder[81], Entrants[81], 96);
  for I := 1 to 4 do
    AddEntrant(I, ClubOrder[I]);
  AddEntrant(5, ClubOrder[17]);
  Count := 5;
  DrawFirstRound(6, 1);
  Count := 0;
  for I := 5 to 8 do
    if Entered[ClubOrder[I]] = 0 then
      AddEntrant(Count + 1, ClubOrder[I]);
  DrawFirstRound(7, 1);
  Count := 0;
  for I := 9 to 16 do
    if Entered[ClubOrder[I]] = 0 then
      AddEntrant(Count + 1, ClubOrder[I]);
  if Entered[ClubOrder[18]] = 0 then
    AddEntrant(Count + 1, ClubOrder[18]);
  DrawFirstRound(8, 2);
end;

{ 106A }
function NextCupWeek(Week: Word): Word; [public, alias: 'NextCupWeek'];
begin
  NextCupWeek := NextCupWeeks[Week];
end;

{ 1384. The rounds after the first. Cup 6 has groups from week 27 on; cup 7 has a single final, cup 8 two legs. }
procedure DrawEuropeanCup(Week: Word; Cup: Byte); [public, alias: 'DrawEuropeanCup'];
var
  Count, I: Word;
  Fixture: PFixture;

  { 1081 }
  procedure TakeAggregateWinners(Clubs_, First, Second: Word);
  var
    I, N, Club: Word;
  begin
    Count := Clubs_;
    N := 0;
    for I := 1 to ClubCount do
    begin
      Club := ClubOrder[I];
      if OpponentOf(Club, First) <> 0 then
        if KindOf(Club, First) = Cup then
          if IsAggregateWinner(Club, First, Second) then
          begin
            Inc(N);
            Entrants[N] := ClubOrder[I];
          end;
    end;
    for I := 1 to Count do
      RaiseRating(Entrants[I], 4);
    if Count = 2 then
      if Cup = 7 then
        MoveBytes(Entrants, GameState^.EuroFinalists[3], 2)
      else
        MoveBytes(Entrants, GameState^.EuroFinalists[5], 2);
  end;

  { 102E. For another week the original returns what the stack held; it is not called with one. }
  function SecondLegWeek(Week: Word): Word;
  begin
    case Week of
      20: SecondLegWeek := 22;
      27: SecondLegWeek := 33;
      39: SecondLegWeek := 43;
      48: SecondLegWeek := 53;
    end;
  end;

  { 117C }
  procedure DrawGroupFinal;
  var
    I, Group: Word;
  begin
    Entrants[1] := GroupClubs[GroupOrder[1]];
    Entrants[2] := GroupClubs[GroupOrder[5]];
    SetGame(Entrants[1], Entrants[2], 57, 6, 1);
    MoveBytes(Entrants, GameState^.EuroFinalists[1], 2);
    for I := 1 to 8 do
    begin
      Group := GroupOrder[I];
      RaiseRating(GroupClubs[Group], GroupTables^[Group].Points * 2);
    end;
  end;

  { 120B }
  procedure DrawGroups;
  var
    N, Away, Home, Club: Word;
    Round: Byte;
  begin
    for Home := 1 to 8 do
      GroupOrder[Home] := Byte(Home);
    N := 0;
    for Home := 1 to ClubCount do
    begin
      Club := ClubOrder[Home];
      if OpponentOf(Club, 20) <> 0 then
        if KindOf(Club, 20) = 6 then
          if IsAggregateWinner(Club, 20, 22) then
          begin
            Inc(N);
            GroupClubs[N] := ClubOrder[Home];
          end;
    end;
    N := 8;
    while N > 1 do
    begin
      SwapBytes(GroupClubs[RandomNumber(N)], GroupClubs[N], 1);
      Dec(N);
    end;
    for Home := 1 to 4 do
      for Away := 1 to 4 do
      begin
        Round := GroupRounds[Home, Away];
        if Round <> 0 then
        begin
          SetGame(GroupClubs[Home], GroupClubs[Away], GroupWeeks[Round], 6, 0);
          SetGame(GroupClubs[Home + 4], GroupClubs[Away + 4], GroupWeeks[Round], 6, 0);
        end;
      end;
    for Home := 1 to 8 do
      RaiseRating(GroupClubs[Home], 4);
  end;

begin
  if (Cup = 6) and (Week <> 20) then
  begin
    if Week = 27 then
      DrawGroups
    else
      DrawGroupFinal;
  end
  else
  begin
    case Week of
      20: TakeAggregateWinners(16, 10, 12);
      27: TakeAggregateWinners(8, 20, 22);
      39: TakeAggregateWinners(4, 27, 33);
      48: TakeAggregateWinners(2, 39, 43);
    end;
    DrawTies(Count, Byte(Week), Cup, Ord((Week = 48) and (Cup = 7)));
    if (Week <> 48) or (Cup = 8) then
      for I := 1 to Count do
      begin
        Fixture := FixtureOf(Entrants[I], Week);
        if Fixture^.Venue and $F = 0 then
          SetGame(Entrants[I], Fixture^.Opponent, Byte(SecondLegWeek(Week)), Cup, 1);
      end;
  end;
  DrawingCup := 1;
  ShowCup(Cup, True);
  DrawingCup := 0;
  for I := 1 to GameState^.ManagerCount do
    PayCupPrize(I, Week, Cup);
end;

{ ---- Cup screens ---- }

{ 14E6. The games of a week, sixteen in a column; with SecondWeek both legs. }
procedure ListWeekGames(Week, SecondWeek: Word; Kind: Byte);
var
  I, Row, Column, Club: Word;
  S: string;
begin
  ClearBoxIn(0, 1, 80, 1, 24, WorkPage);
  GetCupTitle(S, Kind, Week);
  DrawTextIn(7, S, 2, 1, WorkPage);
  Row := 5;
  Column := 19;
  for I := 1 to ClubCount do
  begin
    Club := ClubOrder[I];
    if OpponentOf(Club, Week) <> 0 then
      if Ground(Club, Week) = 1 then
        if KindOf(Club, Week) = Kind then
        begin
          Inc(Row);
          if Row > 21 then
          begin
            Row := 6;
            Column := 59;
          end;
          DrawGame(ClubOrder[I], Week, Row, Column);
          if SecondWeek <> 0 then
            DrawTwoLegs(ClubOrder[I], Week, SecondWeek, Row, Column);
        end;
  end;
  ShowWorkPage;
end;

{ 15E2 }
procedure ShowWeekGames(Week: Word; Kind: Byte; Wait: Boolean); [public, alias: 'ShowWeekGames'];
begin
  if Wait then
    DrawScreen(ResultsLine, WorkPage);
  ListWeekGames(Week, 0, Kind);
  if Wait then
    ReadKey;
end;

{ 1615. Insert draws it again. }
procedure ShowTwoWeeks(Kind: Byte; Wait: Boolean); [public, alias: 'ShowTwoWeeks'];
begin
  if Wait then
    DrawScreen(ResultsLine, WorkPage);
  repeat
    ListWeekGames(10, 12, Kind);
    if not Wait then
      Exit;
    ReadPageKey;
  until KeyCode <> KeyInsert;
end;

{ 1B31. All rounds of a cup so far. }
procedure ShowCup(Cup: Byte; Wait: Boolean); [public, alias: 'ShowCup'];

  { 1746. Marks the listed ties (Venue 2 for 0) while it runs, so that each is drawn once. }
  procedure DrawRound(Week, SecondWeek, Row, Column: Word);
  var
    I, Count, TitleRow, TitleColumn: Word;
    Fixture, Other: PFixture;
    S: string;

    { 1650 }
    procedure CopyMarks(Week: Word);
    var
      I: Word;
      Fixture: PFixture;
    begin
      for I := 1 to ClubCount do
      begin
        Fixture := FixtureOf(ClubOrder[I], Week);
        if Fixture^.Venue and $F = 2 then
        begin
          Fixture := FixtureOf(Fixture^.Opponent, Week);
          Fixture^.Venue := Fixture^.Venue and $F0 + 2;
        end;
      end;
    end;

    { 16EF }
    procedure DrawTie(Club, Week, SecondWeek: Word; var Row: Word; Column: Word);
    begin
      Inc(Row);
      DrawGame(Club, Week, Row, Column);
      if SecondWeek <> 0 then
        DrawTwoLegs(Club, Week, SecondWeek, Row, Column);
    end;

  begin
    Count := 0;
    TitleRow := Row - 1;
    TitleColumn := Column - 18;
    for I := 1 to ClubCount do
    begin
      Fixture := FixtureOf(ClubOrder[I], Week);
      if Fixture^.Opponent <> 0 then
        if Fixture^.Kind = Cup then
          if Fixture^.Venue and $F <> 0 then
          begin
            Inc(Count);
            DrawTie(ClubOrder[I], Week, SecondWeek, Row, Column);
            if Fixture^.Venue and $F = 2 then
            begin
              Other := FixtureOf(Fixture^.Opponent, Week);
              Other^.Venue := Other^.Venue and $F0;
            end;
          end;
    end;
    CopyMarks(Week);
    if Count > 0 then
      if (Cup <> 6) or (Week = 20) or (Week = 57) then
      begin
        GetCupTitle(S, Cup, Week);
        DrawTextIn(7, S, Byte(TitleRow), Byte(TitleColumn), WorkPage);
      end;
  end;

  { 188E. A round is shown once the one before it has been played. }
  procedure ListDomesticCup;
  var
    Round: Word;
    Weeks: ^TBytes;
  begin
    ClearBoxIn(0, 1, 80, 1, 24, WorkPage);
    if Cup = 3 then
      Weeks := @Cup3Weeks
    else
      Weeks := @Cup4Weeks;
    for Round := 1 to 5 do
    begin
      if Round <> 1 then
        if Weeks^[Round - 1] > GameState^.Week then
          Continue;
      DrawRound(Weeks^[Round], 0, CupListRows[Round], CupListColumns[Round]);
    end;
  end;

  { 192D }
  procedure ListEuropeanCup;
  begin
    ClearBoxIn(0, 1, 80, 1, 24, WorkPage);
    if GameState^.Week >= 12 then
      DrawRound(20, 22, CupListRows[1], CupListColumns[1]);
    if GameState^.Week >= 22 then
      DrawRound(27, 33, CupListRows[1], CupListColumns[2]);
    if GameState^.Week >= 33 then
      DrawRound(39, 43, CupListRows[3], CupListColumns[2]);
    if GameState^.Week >= 43 then
      if Cup = 7 then
        DrawRound(48, 0, CupListRows[4], CupListColumns[2])
      else
        DrawRound(48, 53, CupListRows[4], CupListColumns[2]);
  end;

  { 1AAA }
  procedure ListGroupCup;

    { 19F3 }
    procedure ListGroup(First: Word);
    var
      Round, I, Row, Club, Week: Word;
    begin
      if GroupClubs[First] = 0 then
        Exit;
      Row := GroupRows[Ord(First = 1)];
      for Round := 1 to 6 do
        for I := First to First + 3 do
        begin
          Club := GroupClubs[I];
          Week := GroupWeeks[Round];
          if Ground(Club, Week) = 1 then
          begin
            Inc(Row);
            DrawGame(Club, Week, Row, CupListColumns[2]);
          end;
        end;
    end;

  begin
    ClearBoxIn(0, 1, 80, 1, 24, WorkPage);
    if not Wait then
      if IsGroupWeek(GameState^.Week) then
        DrawScreen(GroupTablesNextLabel, WorkPage);
    DrawRound(20, 22, CupListRows[1], CupListColumns[1]);
    ListGroup(1);
    ListGroup(5);
    if GameState^.Week >= 53 then
      DrawRound(57, 0, 23, CupListColumns[1]);
  end;

begin
  repeat
    TextColour := 7;
    if (Cup >= 3) and (Cup <= 4) then
      ListDomesticCup
    else if Cup = 6 then
      ListGroupCup
    else
      ListEuropeanCup;
    if DrawingCup <> 0 then
      DrawScreen(CupDrawLine, WorkPage)
    else if Wait then
      DrawScreen(ResultsLine, WorkPage);
    ShowWorkPage;
    if not Wait then
      Exit;
    ReadPageKey;
  until KeyCode <> KeyInsert;
end;

{ ---- Records ---- }

{ 1D4F }
procedure CheckRecordPlayers(Club: Word; var Squad: TSquad);
var
  I: Word;
begin
  for I := 1 to 20 do
    if Squad[I] <> 0 then
      CheckRecords(Squad[I], Club, 0, 0, 0);
end;

{ 1E98. The players' records are brought up to date for the screen only. }
procedure ShowTeamHistory(Club: Word); [public, alias: 'ShowTeamHistory'];
var
  I: ShortInt;
  Manager: Word;
  History: ^TClubHistory;
  TopSeason, TopTotal, MostGames: TRecordPlayer;

  procedure DrawNumber(Number: Word; Row, Column: Byte);
  var
    S: string;
  begin
    NumberText(S, Number);
    DrawRight(S, Row, Column, WorkPage);
  end;

  { 1D94 }
  procedure DrawRecordGame(var Game: TRecordGame; Row: Word);
  begin
    if Game.Opponent = 0 then
      Exit;
    DrawClubName(0, Byte(Row), 61);
    DrawTextIn(DivisionColours[ShortInt(Game.Division)], ClubNames^[Game.Opponent], Byte(Row), 61, WorkPage);
    DrawResult(Game.Score, Byte(Row), 56);
  end;

  { 1E05 }
  procedure DrawRecordPlayer(var Best: TRecordPlayer; Row: Byte);
  var
    S, Name: string;
  begin
    if Best.Count = 0 then
      Exit;
    S[0] := #1;
    S[1] := Best.Initial;
    Surname(Name, Best.Player);
    S := S + ' ' + Name;
    DrawTextIn(PositionColours[Best.Position], S, Row, 49, WorkPage);
    DrawNumber(Best.Count, Row, 66);
  end;

begin
  History := @ClubHistories^[Club];
  DrawScreen(TeamHistoryScreen, WorkPage);
  DrawScreen(EscapeExitsLine, WorkPage);
  for I := 0 to 4 do
  begin
    DrawTextIn(DivisionColours[I], DivisionNames[I], Byte(I + 4), 26, WorkPage);
    DrawNumber(History^.Titles[I], Byte(I + 4), 46);
  end;
  DrawClubName(Club, 14, 63);
  for I := 0 to 1 do
  begin
    DrawNumber(History^.DomesticCups[I], 3, CupColumns[I]);
    DrawNumber(History^.EuropeanCups[I], 4, CupColumns[I]);
  end;
  DrawNumber(History^.MostPoints, 11, 51);
  DrawNumber(History^.MostGoals, 12, 51);
  for I := 0 to 1 do
  begin
    DrawNumber(History^.Wins[I], 13, StreakColumns[I]);
    DrawNumber(History^.Defeats[I], 14, StreakColumns[I]);
    DrawNumber(History^.WithoutWin[I], 15, StreakColumns[I]);
    DrawNumber(History^.WithoutDefeat[I], 16, StreakColumns[I]);
  end;
  DrawRecordGame(History^.RecordWin, 7);
  DrawRecordGame(History^.RecordDefeat, 10);
  TopSeason := History^.TopSeason;
  TopTotal := History^.TopTotal;
  MostGames := History^.MostGames;
  CheckRecordPlayers(Club, Clubs^[Club].Squad);
  if IsManaged(Club) then
  begin
    Manager := Ord(ManagerClubs[1] <> Club) + 1;
    CheckRecordPlayers(Club, GameState^.SecondSquad[Manager]);
  end;
  DrawRecordPlayer(History^.TopSeason, 19);
  DrawRecordPlayer(History^.TopTotal, 20);
  DrawRecordPlayer(History^.MostGames, 21);
  History^.TopSeason := TopSeason;
  History^.TopTotal := TopTotal;
  History^.MostGames := MostGames;
  asm
    cld                              { as the original's copies leave it; DrawRight had set it }
  end;
end;

{ 26C3. The newest season is SeasonRecords[1]; the others move back. }
procedure RecordSeason; [public, alias: 'RecordSeason'];
var
  I, Club, Manager: Word;

  { 2207 }
  procedure RecordCups;
  var
    Season: ^TSeasonRecord;
    History: ^TClubHistory;
    Cup, Side: ShortInt;
    Club: Word;
  begin
    Season := @SeasonRecords^[1];
    for Side := 1 to 2 do
      Season^.Finalists[3, Ord(IsWinner(GameState^.CupFinalists[Side], 37))] := GameState^.CupFinalists[Side];
    for Side := 3 to 4 do
      Season^.Finalists[4, Ord(IsWinner(GameState^.CupFinalists[Side], 51))] := GameState^.CupFinalists[Side];
    for Side := 1 to 2 do
      Season^.Finalists[6, Ord(IsWinner(GameState^.EuroFinalists[Side], 57))] := GameState^.EuroFinalists[Side];
    for Side := 3 to 4 do
      Season^.Finalists[7, Ord(IsWinner(GameState^.EuroFinalists[Side], 48))] := GameState^.EuroFinalists[Side];
    for Side := 5 to 6 do
      Season^.Finalists[8, Ord(IsAggregateWinner(GameState^.EuroFinalists[Side], 48, 53))] := GameState^.EuroFinalists[Side];
    for Cup := 3 to 8 do
      if Cup <> 5 then
        for Side := 0 to 1 do
        begin
          Club := Season^.Finalists[Cup, Side];
          Season^.FinalColours[Cup, Side] := DivisionColours[DivisionOf(Club)];
        end;
    for Cup := 3 to 8 do
      if Cup <> 5 then
        for Side := 0 to 1 do
        begin
          History := @ClubHistories^[Season^.Finalists[Cup, Side]];
          if Cup <= 4 then
            Inc(History^.DomesticCups[Side])
          else
            Inc(History^.EuropeanCups[Side]);
        end;
  end;

  { 246E }
  procedure RecordTopThree;
  var
    Division: ShortInt;
    Club: Word;
  begin
    for Division := 0 to 4 do
    begin
      MoveBytes(ClubOrder[DivisionTops[Division]], SeasonRecords^[1].TopThree[Division, 1], 3);
      Club := SeasonRecords^[1].TopThree[Division, 1];
      Inc(ClubHistories^[Club].Titles[Division]);
    end;
  end;

  { 24E9 }
  procedure RecordTables;
  var
    I, Club: Word;
    Row: ^TTableRow;
    History: ^TClubHistory;
  begin
    for I := 1 to ClubCount do
    begin
      Club := ClubOrder[I];
      Row := @LeagueTable^[Club];
      History := @ClubHistories^[Club];
      if History^.MostPoints < Row^.Points then
        History^.MostPoints := Row^.Points;
      if History^.MostGoals < Row^.GoalsFor then
        History^.MostGoals := Row^.GoalsFor;
    end;
  end;

  { 25E7 }
  procedure RecordManagers;
  var
    Manager, Club: Word;
    Own: ^TOwnSeason;
    Cup: ShortInt;

    { 2593 }
    function CountRounds(Club: Word; Cup: Byte): Word;
    var
      Week, Count: Word;
    begin
      Count := 0;
      for Week := 1 to WeekCount do
        if KindOf(Club, Week) = Cup then
          if OpponentOf(Club, Week) <> 0 then
            Inc(Count);
      CountRounds := Count;
    end;

  begin
    for Manager := 1 to GameState^.ManagerCount do
    begin
      Club := ManagerClubs[Manager];
      if Club = 0 then
        Continue;
      Own := @SeasonRecords^[1].Own[Manager];
      Own^.Club := Byte(Club);
      Own^.Division := DivisionOf(Club);
      Own^.Place := Clubs^[Club].Place;
      for Cup := 3 to 8 do
        if Cup <> 5 then
          Own^.CupStages[Cup] := Byte(CountRounds(Own^.Club, Byte(Cup)));
    end;
  end;

begin
  MoveBytes(SeasonRecords^[1], SeasonRecords^[2], 29 * SizeOf(TSeasonRecord));
  FillBytes(SeasonRecords^[1], SizeOf(TSeasonRecord), 0);
  SeasonRecords^[1].Year := Word(GameState^.Season + LeagueYear);
  RecordTables;
  RecordCups;
  RecordTopThree;
  RecordManagers;
  for I := 1 to ClubCount do
  begin
    Club := ClubOrder[I];
    CheckRecordPlayers(Club, Clubs^[Club].Squad);
  end;
  { The original means each manager's second squad here but takes the active manager's every time. }
  for I := 1 to GameState^.ManagerCount do
    if ManagerClubs[I] <> 0 then
    begin
      Manager := GameState^.ActiveManager;
      CheckRecordPlayers(ManagerClubs[Manager], GameState^.SecondSquad[Manager]);
    end;
end;

{ ---- Promotion and relegation ---- }

{ 1BB4 }
function AnyFinalist: Boolean;
var
  I: Word;
begin
  AnyFinalist := False;
  for I := 1 to 6 do
    if GameState^.EuroFinalists[I] <> 0 then
      AnyFinalist := True;
end;

{ 1C86. The European finalists that are not in the first division get the last places above 17. From here on
  EuroFinalists holds only those, later their places in the new order. }
procedure CollectFinalists;
var
  I: Word;
  Old: array[1..6] of Byte;

  { 1BEE }
  function WasFinalist(Club: Word): Boolean;
  var
    I: Word;
  begin
    WasFinalist := False;
    for I := 1 to 6 do
      if Old[I] = Club then
        WasFinalist := True;
  end;

  { 1C24 }
  procedure GiveExtraPlaces;
  var
    I, Place: Word;
  begin
    Place := 16;
    for I := 1 to 6 do
      if GameState^.EuroFinalists[I] <> 0 then
      begin
        while WasFinalist(ClubOrder[Place]) do
          Dec(Place);
        GameState^.ExtraPlaces[I] := Byte(Place);
        Dec(Place);
      end;
  end;

begin
  FillBytes(GameState^.ExtraPlaces, 6, 0);
  MoveBytes(GameState^.EuroFinalists, Old, 6);
  for I := 1 to 6 do
    if DivisionOf(GameState^.EuroFinalists[I]) = 0 then
      GameState^.EuroFinalists[I] := 0;
  for I := 1 to 5 do
    if Odd(I) then
      if GameState^.EuroFinalists[I] = 0 then
        SwapBytes(GameState^.EuroFinalists[I], GameState^.EuroFinalists[I + 1], 1);
  if AnyFinalist then
    GiveExtraPlaces;
end;

{ 2836. The last three of a division change places with the first three of the next, in a copy of ClubOrder. }
procedure MoveDivisions;
var
  I, J, Division: Word;

  { 27AA }
  procedure SwapPlaces(Lower, Upper: Word);
  var
    I: Word;
    Place: Byte;
  begin
    SwapBytes(Entrants[Upper], Entrants[Lower], 1);
    for I := 1 to 6 do
    begin
      Place := GameState^.EuroFinalists[I];
      if (Place = Upper) or (Place = Lower) then
      begin
        GameState^.EuroFinalists[I] := Byte(Place + PlaceShifts[Ord(Place = Lower)]);
        Break;                       { a second finalist at these two places stays where it was }
      end;
    end;
  end;

begin
  for I := 1 to 6 do
    if GameState^.EuroFinalists[I] <> 0 then
      for J := 1 to ClubCount do
        if GameState^.EuroFinalists[I] = Entrants[J] then
        begin
          GameState^.EuroFinalists[I] := Byte(J);
          Break;
        end;
  for Division := 1 to 3 do
    for I := 1 to 3 do
      SwapPlaces(DivisionStarts[Division] + I, DivisionStarts[Division] + I - 3);
end;

{ 28E5 }
procedure MoveForeignDown;
var
  I: Word;
  Club: Byte;
  Done: Boolean;
begin
  repeat
    Done := True;
    for I := 17 to 80 do
      if not InLeagueNation(ClubOrder[I]) then
      begin
        Done := False;
        Club := ClubOrder[I];
        MoveBytes(ClubOrder[I + 1], ClubOrder[I], 96 - I);
        ClubOrder[96] := Club;
        Break;
      end;
  until Done;
end;

{ 2956 }
procedure MoveNewcomersUp;
var
  I, Place: Word;
  Club: Byte;
  Done: Boolean;
begin
  Place := 17;
  repeat
    Done := True;
    for I := Place + 1 to 96 do
    begin
      Club := ClubOrder[I];
      if DivisionOf(Club) = 0 then
        if InLeagueNation(Club) then
        begin
          Done := False;
          MoveBytes(ClubOrder[17], ClubOrder[18], I - 17);
          ClubOrder[17] := Club;
          Inc(Place);
          Break;
        end;
    end;
  until Done;
end;

{ 29E7 }
procedure FetchNewcomers;
var
  I, Club: Word;
  Last: Byte;
  Done: Boolean;
begin
  repeat
    Done := True;
    for I := 97 to ClubCount do
      if InLeagueNation(ClubOrder[I]) then
      begin
        Club := ClubOrder[I];
        if DivisionOf(Club) = 0 then
        begin
          Done := False;
          SwapBytes(ClubOrder[96], ClubOrder[I], 1);
          Last := ClubOrder[96];
          MoveBytes(ClubOrder[17], ClubOrder[18], 79);
          ClubOrder[17] := Last;
          Break;
        end;
      end;
  until Done;
end;

{ 2A76 }
procedure OrderClubs;
var
  I: Word;
begin
  MoveBytes(Entrants, ClubOrder, ClubCount);
  for I := 1 to 6 do
    if GameState^.EuroFinalists[I] <> 0 then
      SwapBytes(ClubOrder[GameState^.EuroFinalists[I]], ClubOrder[GameState^.ExtraPlaces[I]], 1);
  MoveForeignDown;
  MoveNewcomersUp;
  FetchNewcomers;
end;

{ 2B01 }
procedure StartNewOrder; [public, alias: 'StartNewOrder'];
begin
  CollectFinalists;
  MoveBytes(ClubOrder, Entrants, ClubCount);
  MoveDivisions;
  OrderClubs;
end;

{ ---- Squads ---- }

{ 2B23 }
function NeedsPosition(Club, Position: Word): Boolean;
var
  I, Count, Player: Word;
  C: PClub;
begin
  C := @Clubs^[Club];
  Count := 0;
  for I := 1 to C^.SquadCount do
  begin
    Player := C^.Squad[I];
    if Players^[Player].OwnPosition = Position then
      Inc(Count);
  end;
  NeedsPosition := PositionNeeds[Position] > Count;
end;

{ 2BA1. One random club, 0 if it does not want him. }
function FindBuyer(Player: Word): Word;
var
  P: ^TPlayer;
  Buyer: Word;
  C: ^TClub;
  Positions: PShortString;
  S: string[1];
  Nation: Byte;
begin
  FindBuyer := 0;
  P := @Players^[Player];
  Buyer := RandomNumber(ClubCount);
  if P^.Club = Buyer then
    Exit;
  if IsManaged(Buyer) then
    Exit;
  C := @Clubs^[Buyer];
  if SquadLimits[C^.Division] < C^.SquadCount then
    Exit;
  if Abs(Integer(177 - C^.Rank - (P^.Skill - 80))) >= 12 then
    Exit;
  Positions := @FormationPositions[ClubFormations[Buyer], 0];
  Nation := ClubNations^[Buyer];
  if Nation <> ClubNations^[P^.Club] then
    if Nation <> PlayerNations^[Player] then
      if not OneIn(10) then
        Exit;
  S[0] := #1;
  S[1] := Chr(P^.OwnPosition);
  if TextPos(S, Positions^) <> 0 then
    if NeedsPosition(Buyer, P^.OwnPosition) then
      FindBuyer := Buyer;
end;

{ 2CEA }
procedure SignPlayer(Player, Club, Slot: Word; var Squad: TSquad); [public, alias: 'SignPlayer'];
begin
  Squad[Slot] := Player;
  Inc(Clubs^[Club].SquadCount);
  Players^[Player].Club := Byte(Club);
  PlayerRecords^[Player].CareerGames := 0;
  PlayerRecords^[Player].CareerGoals := 0;
end;

{ 2D45 }
function NeedsKeeper(Club: Word): Boolean;
var
  I, Count, Player: Word;
  C: PClub;
begin
  C := @Clubs^[Club];
  Count := 0;
  for I := 1 to 20 do
  begin
    Player := C^.Squad[I];
    if Player <> 0 then
      if Players^[Player].OwnPosition = 0 then
        Inc(Count);
  end;
  NeedsKeeper := KeeperNeeds[C^.Division] > Count;
end;

{ 2DC6. A small squad, or one short of goalkeepers, gets a new player for him. Else a reserve takes over. }
procedure RemovePlayer(Player, Club: Word); [public, alias: 'RemovePlayer'];
var
  C: ^TClub;
  Slot, Reserve, I, Other: Word;
begin
  C := @Clubs^[Club];
  Slot := SquadSlot(Player, C^);
  C^.Squad[Slot] := 0;
  if (C^.SquadCount < 14) or ((Players^[Player].Position = 0) and NeedsKeeper(Club)) then
  begin
    CreatePlayer(Club, Slot, Players^[Player].Position);
    Exit;
  end;
  if Slot > 11 then
    Reserve := Slot
  else
  begin
    FillBytes(ReserveByPosition, 14, 0);
    for I := 12 to C^.SquadCount do
    begin
      Other := C^.Squad[I];
      ReserveByPosition[Players^[Other].OwnPosition] := Byte(I);
    end;
    Reserve := FindReserve(Player, C^);
    if Reserve = 0 then
      for I := 12 to C^.SquadCount do
        if C^.Squad[I] <> 0 then
          Reserve := I;
    Other := C^.Squad[Reserve];
    Players^[Other].Position := Players^[Player].Position;
    SwapBytes(C^.Squad[Reserve], C^.Squad[Slot], 2);
  end;
  if Reserve > 11 then
    if C^.SquadCount > Reserve then
      MoveBytes(C^.Squad[Reserve + 1], C^.Squad[Reserve], (C^.SquadCount - Reserve) * 2);
  C^.Squad[C^.SquadCount] := 0;
  Dec(C^.SquadCount);
end;

{ ---- A year older, contracts ---- }

{ 2FB1. Insert switches the player panel. }
procedure ShowPlayerNotice(const Lower, Upper; Player: Word);
var
  S: string;
begin
  OtherPlayerView := 0;
  repeat
    DrawPlayerPanel(Player);
    DrawScreen(Upper, WorkPage);
    DrawScreen(Lower, WorkPage);
    S[0] := #1;
    S[1] := Chr(PlayerInitials^[Player]);
    DrawTextIn(Byte(NameColour(Player, Players^[Player].Position)), S, 7, 59, WorkPage);
    Surname(S, Player);
    DrawText(S, 7, 61, WorkPage);
    ShowWorkPage;
    ReadKey;
    if KeyCode = KeyInsert then
      OtherPlayerView := Ord(OtherPlayerView = 0);
  until KeyCode <> KeyInsert;
end;

{ 3082 }
function AskAboutPlayer(const Lower, Upper; Player: Word): Boolean; [public, alias: 'AskAboutPlayer'];
begin
  repeat
    ShowPlayerNotice(Lower, Upper, Player);
    SetKeyCode(Ord(UpperCase(Chr(KeyCode))));
  until Chr(KeyCode) in TKeys(YesNoKeys);
  AskAboutPlayer := KeyCode = Ord('Y');
end;

{ 32E3 }
procedure AgePlayers; [public, alias: 'AgePlayers'];
var
  I, Club, Manager: Word;
  Managed: Boolean;

  { 3123 }
  procedure AgeSquad(var Squad: TSquad);
  var
    I, Player: Word;
    P: ^TPlayer;
    R: ^TPlayerRecord;

    { 30CB }
    procedure EndContract(Club, Player: Word; var Squad: TSquad; Slot: Word);
    begin
      if AskAboutPlayer(NoLongerYouthScreen, OfferContractLine, Player) then
      begin
        if not MakeContract(Player, 0) then
          PlayerRecords^[Player].ContractStatus := 2;
      end
      else
      begin
        DropPlayer(Squad, Slot);
        Dec(Clubs^[Club].SquadCount);
      end;
    end;

  begin
    for I := 1 to 20 do
    begin
      Player := Squad[I];
      if Player = 0 then
        Continue;
      R := @PlayerRecords^[Player];
      P := @Players^[Player];
      R^.SeasonGames := 0;
      R^.SeasonGoals := 0;
      Inc(P^.Age);
      RestPlayer(Player);
      R^.Confidence := ShortInt(RandomNumber(32));
      if P^.Age < P^.PeakAge + 6 then
      begin
        if not Managed then
        begin
          MoveSkill(Player);
          R^.Wage := P^.Skill;
        end
        else if P^.Age = P^.PeakAge + 5 then
          ShowPlayerNotice(IsRetiringScreen, PressAnyKeyLine, Player)
        else if P^.Age > 17 then
          if R^.ContractStatus = 1 then
            EndContract(P^.Club, Player, Squad, I);
      end
      else if not Managed then
      begin
        CreatePlayer(P^.Club, I, P^.Position);
        ErasePlayer(Player);
      end
      else
      begin
        ShowPlayerNotice(HasRetiredScreen, PressAnyKeyLine, Player);
        DropPlayer(Squad, I);
        Dec(Clubs^[P^.Club].SquadCount);
      end;
    end;
  end;

begin
  for I := 1 to ClubCount do
  begin
    Club := ClubOrder[I];
    Managed := IsManaged(Club);
    Manager := Ord(ManagerClubs[1] <> Club) + 1;
    if Managed then
      GameState^.ActiveManager := Byte(Manager);
    AgeSquad(Clubs^[Club].Squad);
    if Managed then
      AgeSquad(GameState^.SecondSquad[Manager]);
  end;
end;

{ 3B6B. Up and Down change the wage; the player wants about what he is worth. }
function OfferTrialContract(Player: Word): Boolean; [public, alias: 'OfferTrialContract'];
var
  P: ^TPlayer;
  R: ^TPlayerRecord;
  Wanted, Offer: Byte;
  S: string;
begin
  P := @Players^[Player];
  R := @PlayerRecords^[Player];
  OfferTrialContract := False;
  R^.ContractStatus := 1;
  R^.Wage := P^.Skill;
  Wanted := SkillGuess(Player);
  R^.Wage := 20;
  Offer := P^.Skill;
  DrawScreen(BlankBottomLine, WorkPage);
  repeat
    repeat
      DrawPlayerPanel(Player);
      DrawScreen(TrialOverScreen, WorkPage);
      Surname(S, Player);
      DrawTextIn(Byte(NameColour(Player, P^.Position)), S, 6, 59, WorkPage);
      NumberText(S, WageOf(Offer));
      DrawTextIn($E, S, 9, 59, WorkPage);
      ShowWorkPage;
      ReadKey;
      if KeyCode = KeyEscape then
        Exit;
      if KeyCode = KeyUp then
        SetKeyCode(KeyDown)
      else if KeyCode = KeyDown then
        SetKeyCode(KeyUp)
      else if KeyCode = KeyInsert then
        OtherPlayerView := Ord(OtherPlayerView = 0);
      StepByteRound(Offer, 255);
    until KeyCode = KeyEnter;
  until not ReportIf(Offer < Wanted, 'Not enough');
  DrawScreen(WageAcceptedBox, VisiblePage);
  DrawScreen(PressAnyKeyLine, VisiblePage);
  ReadKey;
  R^.Wage := Offer;
  OfferTrialContract := True;
end;

{ ---- Transfers ---- }

{ 3378 }
procedure OfferSpare(Player: Word);
var
  I, Other: Word;
  Club: PClub;
begin
  Club := @Clubs^[Players^[Player].Club];
  for I := Club^.SquadCount downto 1 do
  begin
    Other := Club^.Squad[I];
    if (Other <> 0) and (Other <> Player) then
      if Players^[Other].OwnPosition = Players^[Player].OwnPosition then
      begin
        PlayerRecords^[Other].ContractStatus := 2;
        Exit;
      end;
  end;
end;

{ 342F }
procedure RaisePrice(Player: Word; var Price: LongInt); [public, alias: 'RaisePrice'];
begin
  if PlayerRecords^[Player].ContractStatus = 0 then
    Price := Price * 4 div 3;
end;

{ 3A1D. Every player of TransferList meets random clubs. A manager is asked first when the contract still runs. }
procedure SellListed; [public, alias: 'SellListed'];
var
  Row: Byte;
  I, Buyer, Seller, Tries, Limit, News, Player: Word;
  Managed: Boolean;

  { 346F. The first twelve sales are listed. }
  procedure DrawTransferNews(Player: Word);
  var
    I: Word;
    S: string;
  begin
    Inc(News);
    if News = 1 then
    begin
      DrawScreen(TransferNewsScreen, WorkPage);
      DrawScreen(PressAnyKeyLine, WorkPage);
      for I := 3 to 14 do
      begin
        DrawClubName(0, Byte(I), 33);
        DrawClubName(0, Byte(I), 54);
      end;
      Row := 2;
    end;
    if Row >= 14 then
      Exit;
    Inc(Row);
    S[0] := #1;
    S[1] := Chr(PlayerInitials^[Player]);
    DrawTextIn(Byte(NameColour(Player, Players^[Player].OwnPosition)), S, Row, 12, WorkPage);
    Surname(S, Player);
    DrawText(S, Row, 14, WorkPage);
    DrawClubName(Seller, Row, 33);
    DrawClubName(Buyer, Row, 54);
  end;

  { 3576 }
  procedure MovePlayer(Player: Word);
  begin
    Seller := Players^[Player].Club;
    DrawTransferNews(Player);
    SignPlayer(Player, Buyer, Clubs^[Buyer].SquadCount + 1, Clubs^[Buyer].Squad);
    SetContract(Player);
    if (Players^[Player].OwnPosition = 0) or CoinFlip then
      OfferSpare(Player);
  end;

  { 36EA. Without a contract he goes for a lower price and nobody is asked. The chairman may overrule a no. }
  procedure AskOffer(Player: Word);
  var
    P: ^TPlayer;
    HasContract, Sold, Done: Boolean;
    Manager, Slot: Word;
    Skill: Byte;
    Price: LongInt;
    S: string;

    { 35FB }
    procedure DrawOffer(const Screen; Column: Byte);
    var
      Factor: LongInt;
      S: string;
    begin
      DrawScreen(Screen, WorkPage);
      Price := PriceOf(Player);
      if not HasContract then
      begin
        Factor := OfferFactors[RandomNumber(3)];
        Price := Factor * Price div 10;
      end
      else
        RaisePrice(Player, Price);
      Surname(S, Player);
      DrawTextIn(Byte(NameColour(Player, Players^[Player].Position)), S, 25, Column, WorkPage);
    end;

  begin
    P := @Players^[Player];
    PScreenPage(KeptScreen)^ := WorkPage^;
    Manager := Ord(P^.Club <> ManagerClubs[1]) + 1;
    HasContract := PlayerRecords^[Player].ContractWeeks > 0;
    Sold := not HasContract;
    Skill := P^.Skill;
    P^.Skill := SkillGuess(Player);
    if HasContract then
      DrawOffer(AgreeToSellLine, 22)
    else
      DrawOffer(LeavingClubLine, 1);
    P^.Skill := Skill;
    repeat
      DrawPlayerPanel(Player);
      DrawScreen(OfferForPlayerScreen, WorkPage);
      DrawClubName(Buyer, 4, 61);
      if not HasContract then
      begin
        DrawScreen(TribunalFeeBox, WorkPage);
        DrawTextIn($B, ' PAY ', 7, 66, WorkPage);
      end;
      S[0] := #1;
      S[1] := Chr(PlayerInitials^[Player]);
      DrawTextIn(Byte(NameColour(Player, P^.Position)), S, 18, 67, WorkPage);
      Surname(S, Player);
      DrawText(S, 18, 69, WorkPage);
      TextColour := $70;
      DrawMoney(Price, 12, 76);
      ShowWorkPage;
      ReadKey;
      SetKeyCode(Ord(UpperCase(Chr(KeyCode))));
      Done := (KeyCode <> KeyInsert) and (not HasContract or (Chr(KeyCode) in TKeys(YesNoKeys)));
      if KeyCode = KeyInsert then
        OtherPlayerView := Ord(OtherPlayerView = 0)
      else if KeyCode = Ord('Y') then
      begin
        if HasContract then
          Sold := True;
      end
      else if (KeyCode = Ord('N')) or (KeyCode = KeyEscape) then
        if HasContract then
          Sold := ReportIf(IsOverdrawn(Manager), 'Your chairman overrules you');
    until Done;
    WorkPage^ := PScreenPage(KeptScreen)^;
    if not Sold then
      Exit;
    CheckRecords(Player, P^.Club, 1, Manager, Buyer);
    MovePlayer(Player);
    Slot := SquadSlot(Player, Clubs^[Seller]);
    if Slot <> 0 then
      Clubs^[Seller].Squad[Slot] := 0
    else
    begin
      Slot := SquadSlot(Player, PClub(@GameState^.SecondSquad[Manager])^);
      GameState^.SecondSquad[Manager][Slot] := 0;
    end;
    Dec(Clubs^[Seller].SquadCount);
    Inc(Managers^[Manager].PlayersSold, Price);
    ManagerBlocks^[Manager, 1].Price := Price;
    P^.Position := P^.OwnPosition;
  end;

begin
  if TransferCount = 0 then
    Exit;
  News := 0;
  for I := 1 to TransferCount do
  begin
    Player := TransferList[I];
    Tries := 0;
    Managed := IsManaged(Players^[Player].Club);
    if Managed then
      Limit := 9
    else
      Limit := BuyerTries[Ord(GameState^.Week < 5)];
    repeat
      Buyer := FindBuyer(Player);
      Inc(Tries);
    until (Buyer <> 0) or (Tries >= Limit);
    if Buyer <> 0 then
      if Managed then
        AskOffer(Player)
      else
      begin
        CheckRecords(Player, Players^[Player].Club, 0, 0, 0);
        MovePlayer(Player);
        RemovePlayer(Player, Seller);
        Players^[Player].Position := Players^[Player].OwnPosition;
      end;
  end;
  if News <> 0 then
  begin
    ShowWorkPage;
    ReadKey;
  end;
end;

end.
