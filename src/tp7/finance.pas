{ Money, cups, records and transfers: the whole of original unit 06E4, for Turbo Pascal 7.0.

  The week's cash flow of a club, the draws of the domestic and European cups and their screens, the club history, the
  records of a finished season, promotion and relegation, contracts, and the week's transfers.

  Cups have the numbers of CompetitionNames: 3 and 4 are domestic, 6, 7 and 8 European, 6 with a group stage. }
unit Finance;
{$G+,S-,R-,I-,B-,V-}
interface

uses
  Dos, GameData, Studio, Helpers, World, Screens, Compet, MatchAux, Match;

const
  DrawingCup: Byte = 0;              { 1 while a cup draw is shown }
  DivisionStarts: array[1..4] of Byte = (32, 48, 64, 0);  { place before the last three of a division }
  StaffRates: array[0..5] of Byte = (16, 8, 4, 4, 16, 0);  { by TStaff.Kind }
  RadioChances: array[0..5] of Byte = (1, 4, 6, 12, 16, 0);  { one in so many by division }
  TVChances: array[0..5] of Byte = (2, 8, 12, 24, 32, 0);  { one in so many by division }
  { thousands by division and place }
  LeaguePrizes: array[0..4, 1..3] of Byte = (
    (100, 80, 60),
    (70, 50, 30),
    (50, 30, 15),
    (30, 15, 10),
    (20, 10, 5));
  SponsorRates: array[0..5] of Byte = (64, 48, 32, 16, 0, 0);  { thousands by division }
  { the week of a cup's next round by week }
  NextCupWeeks: array[8..46] of Byte =
    (14, 0, 0, 0, 0, 0, 18, 0, 0, 0, 25, 0, 0, 0, 0, 29, 0, 31, 0, 0, 0, 35, 0, 37, 0, 0, 0, 41, 0, 0, 0, 0, 0,
    46, 0, 0, 0, 0, 51);
  { round of a group game by home and away place }
  GroupRounds: array[1..4, 1..4] of Byte = (
    (0, 5, 1, 6),
    (2, 0, 3, 4),
    (4, 6, 0, 2),
    (3, 1, 5, 0));
  Cup3Weeks: array[1..5] of Byte = (14, 18, 25, 31, 37);  { addressed and by round }
  Cup4Weeks: array[1..5] of Byte = (29, 35, 41, 46, 51);  { addressed and by round }
  CupListRows: array[1..5] of Byte = (2, 2, 13, 21, 21);  { by round; single elements }
  CupListColumns: array[1..5] of Byte = (19, 59, 59, 19, 59);  { by round }
  GroupRows: array[0..1] of Byte = (12, 0);  { row above each group }
  CupColumns: array[0..1] of Byte = (74, 69);  { lost finals and wins }
  StreakColumns: array[0..1] of Byte = (51, 57);  { most and now }
  DivisionTops: array[0..5] of Byte = (1, 17, 33, 49, 65, 0);  { first place of a division }
  PlaceShifts: array[0..1] of Byte = (3, 253);  { down or up by three }
  PositionNeeds: array[0..13] of Byte = (3, 3, 5, 3, 3, 4, 4, 3, 3, 4, 3, 3, 4, 4);  { players wanted by position }
  KeeperNeeds: array[0..7] of Byte = (2, 2, 1, 1, 1, 1, 2, 0);  { by division }
  BuyerTries: array[0..1] of Byte = (0, 2);  { after and before week 5 }
  OfferFactors: array[1..4] of Byte = (11, 10, 9, 0);  { tenths of the price }

procedure ReadPageKey;
function StaffSalary(Number: Word): LongInt;
procedure CloseWeek;
procedure DrawDomesticCup(ThisWeek, Cup: Byte);
procedure StartFixtures;
function NextCupWeek(Week: Word): Word;
procedure DrawEuropeanCup(Week: Word; Cup: Byte);
procedure ShowWeekGames(Week: Word; Kind: Byte; Wait: Boolean);
procedure ShowTwoWeeks(Kind: Byte; Wait: Boolean);
procedure ShowCup(Cup: Byte; Wait: Boolean);
procedure ShowTeamHistory(Club: Word);
procedure RecordSeason;
procedure StartNewOrder;
procedure SignPlayer(Player, ClubNo, Slot: Word; var NewSquad: TSquad);
procedure RemovePlayer(Player, Club: Word);
function AskAboutPlayer(var Lower, Upper; Player: Word): Boolean;
procedure AgePlayers;
procedure RaisePrice(Player: Word; var Price: LongInt);
procedure SellListed;
function OfferTrialContract(Player: Word): Boolean;

implementation

const
  Chairman = 4;                      { TStaff.Kind }
  Listed = 2;                        { TPlayerRecord.ContractStatus }

{ 0000 }
procedure ReadPageKey;
begin
  ReadKey;
  if KeyCode in [2, 12] then
    KeyCode := 6
  else if KeyCode in [11, 14..15] then
    KeyCode := 5;
end;

{ ---- The week's money ---- }

{ 0030 }
function CountPlayerSalaries: LongInt;
var
  I, Total: LongInt;
begin
  with GameState^, Clubs^[ManagerClubs[ActiveManager]] do
  begin
    Total := 0;
    for I := 1 to 20 do
    begin
      if Squad[I] <> 0 then
        Inc(Total, WageOf(PlayerRecords^[Squad[I]].Wage));
      if SecondSquad[ActiveManager, I] <> 0 then
        Inc(Total, WageOf(PlayerRecords^[SecondSquad[ActiveManager, I]].Wage));
    end;
    with Fixtures^[ManagerClubs[ActiveManager]][Week] do
      if (Opponent <> 0) and not (Kind in [1..2, 9]) and IsWinner(ManagerClubs[ActiveManager], Week) then
        Managers^[ActiveManager].WinBonuses := Total div 5
      else
        Managers^[ActiveManager].WinBonuses := 0;
    CountPlayerSalaries := Total;
  end;
end;

{ 01DF }
function StaffSalary(Number: Word): LongInt;
var
  Rating: Word;
begin
  with World.Staff^[Number] do
  begin
    Rating := Ability;
    StaffSalary := StaffRates[Kind] * Rating;
  end;
end;

{ 021A }
function CountStaffSalaries: Word;
var
  Total: Word;
  Kind: ShortInt;
begin
  with GameState^ do
  begin
    Total := 0;
    for Kind := 1 to 4 do
      with Clubs^[ManagerClubs[ActiveManager]] do
        Inc(Total, StaffSalary(Staff[Kind]));
    CountStaffSalaries := Total;
  end;
end;

{ 0278 }
procedure CountCoverage;
var
  Club: Word;
begin
  with Managers^[GameState^.ActiveManager] do
  begin
    TVCoverage := 0;
    RadioCoverage := 0;
    Club := ManagerClubs[GameState^.ActiveManager];
    with Fixtures^[Club][GameState^.Week] do
    begin
      if (Opponent = 0) or (Kind in [1..2]) then
        Exit;
      if (Kind <> 0) or OneIn(TVChances[Clubs^[Club].Division]) then
        TVCoverage := 10000;
      if (TVCoverage <> 0) or (Kind <> 0) or OneIn(RadioChances[Clubs^[Club].Division]) then
        RadioCoverage := 1000;
    end;
  end;
end;

{ 0380 }
procedure CountDirectors(Manager: Word);
begin
  with Clubs^[ManagerClubs[Manager]], Managers^[Manager] do
  begin
    HandOut := 0;
    with Fixtures^[ManagerClubs[Manager]][GameState^.Week] do
      if (Opponent = 0) or (Kind in [1..2]) then
        Sundries := 0
      else
        Sundries := Max(500, OverdraftLimit(ManagerClubs[Manager]) div 120 + -7000);
    if Staff[Chairman] = 0 then
      Exit;
    if (Funds < 0) and OneIn((176 - World.Staff^[Staff[Chairman]].Ability + 32) shr 2) then
      HandOut := DirectorsGift(ManagerClubs[Manager])
    else if Funds > 99000000 then
      Inc(Sundries, Funds - 99000000);
  end;
end;

{ 04DB }
procedure CountMaintenance(Manager: Word);
begin
  with Managers^[Manager] do
    GroundMaintenance := GroundCosts(ManagerClubs[Manager]) div 4;
end;

{ 051B }
procedure PayLeaguePrize(Manager: Word);
var
  Prize: LongInt;
begin
  with Clubs^[ManagerClubs[Manager]] do
  begin
    if Place > 3 then
      Exit;
    Prize := LeaguePrizes[Division, Place];
    Inc(Managers^[Manager].PrizeMoney, Prize * 1000);
  end;
end;

{ 0596 }
procedure CountSponsorship(Manager: Word);
var
  Places: Word;
begin
  with Managers^[Manager] do
    if GameState^.Week mod 6 <> 0 then
      Sponsorship := 0
    else
      with Clubs^[ManagerClubs[GameState^.ActiveManager]] do
      begin
        Sponsorship := SponsorRates[Division];
        Sponsorship := Sponsorship * 1000;
        Places := 17 - Place;
        Inc(Sponsorship, Places * 1000);
      end;
end;

{ 067E }
procedure CloseWeek;
var
  I: Word;

  { 0657 }
  procedure CloseEntry(var Shown, Collected: LongInt);
  begin
    Shown := Collected;
    Collected := 0;
  end;

begin
  with GameState^ do
    for I := 1 to ManagerCount do
    begin
      ActiveManager := I;
      if ManagerClubs[I] <> 0 then
        with Managers^[I] do
        begin
          PlayerSalaries := CountPlayerSalaries;
          StaffSalaries := CountStaffSalaries;
          CountSponsorship(ActiveManager);
          CountCoverage;
          CountMaintenance(ActiveManager);
          CountDirectors(ActiveManager);
          if Week = WeekCount then
            PayLeaguePrize(ActiveManager);
          TotalIn := Gate + PrizeMoney + TVCoverage + RadioCoverage + Sponsorship + PlayersSold + HandOut;
          if Funds >= -660 then
            Interest := 0
          else
            Interest := Abs(Funds) div 660;
          TotalOut := Interest + PlayersBought + Contracts + Sundries + GroundMaintenance + PlayerSalaries + StaffSalaries
            + WinBonuses;
          Inc(Funds, -TotalOut + TotalIn);
          CloseEntry(GateShown, Gate);
          CloseEntry(PrizeMoneyShown, PrizeMoney);
          CloseEntry(PlayersSoldShown, PlayersSold);
          CloseEntry(ContractsShown, Contracts);
          CloseEntry(PlayersBoughtShown, PlayersBought);
        end;
      ShowCashflow;
    end;
end;

{ ---- Cup draws ---- }

{ 08A3 }
procedure DrawTies(Count, Week: Word; Cup, Mark: Byte);
var
  I, J: Word;
begin
  for I := 1 to Count shr 1 do
  begin
    for J := 1 to 2 do
    begin
      SwapBytes(Entrants[RandomNumber(Count)], Entrants[Count], 1);
      Dec(Count);
    end;
    SetGame(Entrants[Count + 1], Entrants[Count + 1 + 1], Week, Cup, Mark);
  end;
end;

{ 0AD1 }
procedure DrawDomesticCup(ThisWeek, Cup: Byte);
var
  I, Count, Unused: Word;

  { 0926. Cup 3 starts with the lower divisions, cup 4 with the first clubs of the nation. }
  procedure TakeFirstRound;
  var
    I, Taken: Word;
  begin
    Count := 64;
    if Cup = 3 then
      for I := 17 to 80 do
        Entrants[I - 16] := ClubOrder[I]
    else
    begin
      Taken := 0;
      for I := 1 to ClubCount do
        if InLeagueNation(ClubOrder[I]) then
        begin
          Inc(Taken);
          Entrants[Taken] := ClubOrder[I];
          if Taken = Count then
            I := ClubCount;
        end;
    end;
  end;

  { 09AE }
  procedure RewardClubs;
  var
    I, Gain: Word;
  begin
    Gain := Byte(ThisWeek in [37, 51]) + 1;
    for I := 1 to Count do
      RaiseRating(Entrants[I], Gain);
    if Count = 2 then
      if Cup = 3 then
        MoveBytes(Entrants, GameState^.CupFinalists[1], 2)
      else
        MoveBytes(Entrants, GameState^.CupFinalists[3], 2);
  end;

  { 0A44 }
  procedure TakeWinners(Clubs, Played: Word);
  var
    I, Taken: Word;
  begin
    Count := Clubs;
    Taken := 0;
    for I := 1 to ClubCount do
      with Fixtures^[ClubOrder[I]][Played] do
        if (Opponent <> 0) and (Kind = Cup) and IsWinner(ClubOrder[I], Played) then
        begin
          Inc(Taken);
          Entrants[Taken] := ClubOrder[I];
        end;
    RewardClubs;
  end;

begin
  with GameState^ do
  begin
    if Cup = 3 then
      case ThisWeek of
        8: TakeFirstRound;
        14: TakeWinners(32, 8);
        18: TakeWinners(16, 14);
        25: TakeWinners(8, 18);
        31: TakeWinners(4, 25);
        37: TakeWinners(2, 31);
      end
    else if Cup = 4 then
      case ThisWeek of
        23: TakeFirstRound;
        29: TakeWinners(32, 23);
        35: TakeWinners(16, 29);
        41: TakeWinners(8, 35);
        46: TakeWinners(4, 41);
        51: TakeWinners(2, 46);
      end;
    DrawTies(Count, ThisWeek, Cup, 1);
    if (ThisWeek = 8) or (ThisWeek = 23) then
      Exit;
    DrawingCup := 1;
    ShowCup(Cup, True);
    DrawingCup := 0;
    if ThisWeek in [14, 18, 25, 29, 35, 41] then
      ArrangeFriendlies(ThisWeek);
    for I := 1 to ManagerCount do
      PayCupPrize(I, ThisWeek, Cup);
  end;
end;

{ 0E75. The first rounds of the European cups; the places left over are drawn among foreign clubs. }
procedure StartFixtures;
var
  I, J, Count, Place: Word;
  Taken: array[1..ClubCount] of Byte;
  FromNation: array[1..128] of Byte;

  { 0C23 }
  procedure AddEntrant(Place, Club: Word);
  begin
    Inc(Count);
    Entrants[Place] := Club;
    Taken[Club] := 1;
    Inc(FromNation[ClubNations^[Entrants[Place]]]);
  end;

  { 0C68 }
  procedure AddQualified(Cup: ShortInt);
  var
    I: Word;
  begin
    for I := 1 to ClubCount do
      with Clubs^[ClubOrder[I]] do
        if (EuropeanCup = Cup) and (Taken[ClubOrder[I]] = 0) then
          AddEntrant(Count + 1, ClubOrder[I]);
  end;

  { 0DCC }
  procedure DrawFirstRound(Cup: Byte; PerNation: Word);
  var
    I: Word;

    { 0CD0 }
    procedure AddForeign(PerNation: Word);
    var
      Range: Word;
    begin
      Range := 96;
      while Count < 32 do
      begin
        Place := RandomNumber(Range) + 80;
        if ((Place < 81) or not InLeagueNation(Entrants[Place])) and (Taken[Entrants[Place]] = 0)
          and (FromNation[ClubNations^[Entrants[Place]]] < PerNation) then
          AddEntrant(Count + 1, Entrants[Place]);
        SwapBytes(Entrants[Place], Entrants[Range + 80], 1);
        if Range > 1 then
          Dec(Range)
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
      with Fixtures^[Entrants[I]][10] do
        if Venue and $F = 0 then
          SetGame(Entrants[I], Fixtures^[Entrants[I]][10].Opponent, 12, Cup, 1);
  end;

begin
  if GameState^.Season <> 1 then
    MarkEuropeanClubs;
  FillBytes(ManagerLogs^, SizeOf(TManagerLogs), 0);
  FillBytes(Fixtures^, SizeOf(TFixtures), 0);
  FillBytes(Results^, SizeOf(TResults), 0);
  FillBytes(GroupClubs, SizeOf(GroupClubs), 0);
  FillBytes(GroupTables^, SizeOf(TGroupTables), 0);
  FillBytes(LeagueTable^, SizeOf(TLeagueTable), 0);
  for I := 1 to ClubCount do
    for J := 1 to WeekCount do
      Fixtures^[I][J].Kind := WeekKinds[J];
  Count := 0;
  FillBytes(Taken, SizeOf(Taken), 0);
  MoveBytes(ClubOrder[81], Entrants[81], 96);
  for I := 1 to 4 do
    AddEntrant(I, ClubOrder[I]);
  AddEntrant(5, ClubOrder[17]);
  Count := 5;
  DrawFirstRound(6, 1);
  Count := 0;
  for I := 5 to 8 do
    if Taken[ClubOrder[I]] = 0 then
      AddEntrant(Count + 1, ClubOrder[I]);
  DrawFirstRound(7, 1);
  Count := 0;
  for I := 9 to 16 do
    if Taken[ClubOrder[I]] = 0 then
      AddEntrant(Count + 1, ClubOrder[I]);
  if Taken[ClubOrder[18]] = 0 then
    AddEntrant(Count + 1, ClubOrder[18]);
  DrawFirstRound(8, 2);
end;

{ 102E }
function SecondLegWeek(Week: Word): Word;
begin
  case Week of
    20: SecondLegWeek := 22;
    27: SecondLegWeek := 33;
    39: SecondLegWeek := 43;
    48: SecondLegWeek := 53;
  end;
end;

{ 106A }
function NextCupWeek(Week: Word): Word;
begin
  NextCupWeek := NextCupWeeks[Week];
end;

{ 1384 }
procedure DrawEuropeanCup(Week: Word; Cup: Byte);
var
  Count, I: Word;

  { 1081 }
  procedure TakeAggregateWinners(Clubs, First, Second: Word);
  var
    I, Taken: Word;
  begin
    Count := Clubs;
    Taken := 0;
    for I := 1 to ClubCount do
      with Fixtures^[ClubOrder[I]][First] do
        if (Opponent <> 0) and (Kind = Cup) and IsAggregateWinner(ClubOrder[I], First, Second) then
        begin
          Inc(Taken);
          Entrants[Taken] := ClubOrder[I];
        end;
    for I := 1 to Count do
      RaiseRating(Entrants[I], 4);
    if Count = 2 then
      if Cup = 7 then
        MoveBytes(Entrants, GameState^.EuroFinalists[3], 2)
      else
        MoveBytes(Entrants, GameState^.EuroFinalists[5], 2);
  end;

  { 117C }
  procedure DrawGroupFinal;
  var
    I: Word;
  begin
    Entrants[1] := GroupClubs[GroupOrder[1]];
    Entrants[2] := GroupClubs[GroupOrder[5]];
    SetGame(Entrants[1], Entrants[2], 57, 6, 1);
    MoveBytes(Entrants, GameState^.EuroFinalists[1], 2);
    for I := 1 to 8 do
      RaiseRating(GroupClubs[GroupOrder[I]], GroupTables^[GroupOrder[I]].Points * 2);
  end;

  { 120B }
  procedure DrawGroups;
  var
    Count, J, I: Word;
  begin
    for I := 1 to 8 do
      GroupOrder[I] := I;
    Count := 0;
    for I := 1 to ClubCount do
      with Fixtures^[ClubOrder[I]][20] do
        if (Opponent <> 0) and (Kind = 6) and IsAggregateWinner(ClubOrder[I], 20, 22) then
        begin
          Inc(Count);
          GroupClubs[Count] := ClubOrder[I];
        end;
    Count := 8;
    while Count > 1 do
    begin
      SwapBytes(GroupClubs[RandomNumber(Count)], GroupClubs[Count], 1);
      Dec(Count);
    end;
    for I := 1 to 4 do
      for J := 1 to 4 do
        if GroupRounds[I, J] <> 0 then
        begin
          SetGame(GroupClubs[I], GroupClubs[J], GroupWeeks[GroupRounds[I, J]], 6, 0);
          SetGame(GroupClubs[I + 4], GroupClubs[J + 4], GroupWeeks[GroupRounds[I, J]], 6, 0);
        end;
    for I := 1 to 8 do
      RaiseRating(GroupClubs[I], 4);
  end;

begin
  if (Cup <> 6) or (Week = 20) then
  begin
    case Week of
      20: TakeAggregateWinners(16, 10, 12);
      27: TakeAggregateWinners(8, 20, 22);
      39: TakeAggregateWinners(4, 27, 33);
      48: TakeAggregateWinners(2, 39, 43);
    end;
    if (Week = 48) and (Cup = 7) then
      DrawTies(Count, Week, Cup, 1)
    else
      DrawTies(Count, Week, Cup, 0);
    if (Week <> 48) or (Cup = 8) then
      for I := 1 to Count do
        with Fixtures^[Entrants[I]][Week] do
          if Venue and $F = 0 then
            SetGame(Entrants[I], Opponent, SecondLegWeek(Week), Cup, 1);
  end
  else if Week = 27 then
    DrawGroups
  else
    DrawGroupFinal;
  DrawingCup := 1;
  ShowCup(Cup, True);
  DrawingCup := 0;
  for I := 1 to GameState^.ManagerCount do
    PayCupPrize(I, Week, Cup);
end;

{ ---- Cup screens ---- }

{ 14E6 }
procedure ListWeekGames(Week, SecondWeek: Word; Cup: Byte);
var
  I, Row, Column: Word;
begin
  ClearBoxIn(0, 1, 80, 1, 24, WorkPage);
  DrawTextIn(7, CupTitle(Cup, Week), 2, 1, WorkPage);
  Row := 5;
  Column := 19;
  for I := 1 to ClubCount do
    with Fixtures^[ClubOrder[I]][Week] do
      if (Opponent <> 0) and (Venue and $F = 1) and (Kind = Cup) then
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
  VisiblePage^ := WorkPage^;
end;

{ 15E2 }
procedure ShowWeekGames(Week: Word; Kind: Byte; Wait: Boolean);
begin
  if Wait then
    DrawScreen(ResultsLine, WorkPage);
  ListWeekGames(Week, 0, Kind);
  if Wait then
    ReadKey;
end;

{ 1615 }
procedure ShowTwoWeeks(Kind: Byte; Wait: Boolean);
var
  Unused: array[1..3] of Word;
begin
  if Wait then
    DrawScreen(ResultsLine, WorkPage);
  repeat
    ListWeekGames(10, 12, Kind);
    if not Wait then
      Exit;
    ReadPageKey;
  until KeyCode <> 13;
end;

{ 1650. Mark 2: the opponent of a game already drawn. }
procedure CopyMarks(Week: Word);
var
  I: Word;
begin
  for I := 1 to ClubCount do
    with Fixtures^[ClubOrder[I]][Week] do
      if Venue and $F = 2 then
        Fixtures^[Opponent][Week].Venue := Fixtures^[Opponent][Week].Venue and $F0 + 2;
end;

{ 16EF }
procedure DrawTie(Club, Week, SecondWeek: Word; var Row: Word; Column: Word);
begin
  with Fixtures^[Club][Week] do
  begin
    Inc(Row);
    DrawGame(Club, Week, Row, Column);
    if SecondWeek <> 0 then
      DrawTwoLegs(Club, Week, SecondWeek, Row, Column);
  end;
end;

{ 1B31 }
procedure ShowCup(Cup: Byte; Wait: Boolean);
var
  Unused: Word;

  { 1746 }
  procedure DrawRound(Week, SecondWeek, Row, Column: Word);
  var
    I, Drawn, TitleRow, TitleColumn: Word;
  begin
    Drawn := 0;
    TitleRow := Row - 1;
    TitleColumn := Column - 18;
    for I := 1 to ClubCount do
      with Fixtures^[ClubOrder[I]][Week] do
        if (Opponent <> 0) and (Kind = Cup) and (Venue and $F <> 0) then
        begin
          Inc(Drawn);
          DrawTie(ClubOrder[I], Week, SecondWeek, Row, Column);
          if Venue and $F = 2 then
            Fixtures^[Opponent][Week].Venue := Fixtures^[Opponent][Week].Venue and $F0 + 0;
        end;
    CopyMarks(Week);
    if Drawn > 0 then
      if (Cup <> 6) or (Week in [20, 57]) then
        DrawTextIn(7, CupTitle(Cup, Week), TitleRow, TitleColumn, WorkPage);
  end;

  { 188E }
  procedure ListDomesticCup;
  type
    TCupWeeks = array[1..5] of Byte;
  var
    I: Word;
    Weeks: ^TCupWeeks;
  begin
    with GameState^ do
    begin
      ClearBoxIn(0, 1, 80, 1, 24, WorkPage);
      if Cup = 3 then
        Weeks := @Cup3Weeks
      else
        Weeks := @Cup4Weeks;
      for I := 1 to 5 do
        if (I = 1) or (Weeks^[I - 1] <= Week) then
          DrawRound(Weeks^[I], 0, CupListRows[I], CupListColumns[I]);
    end;
  end;

  { 192D }
  procedure ListEuropeanCup;
  begin
    with GameState^ do
    begin
      ClearBoxIn(0, 1, 80, 1, 24, WorkPage);
      if Week >= 12 then
        DrawRound(20, 22, CupListRows[1], CupListColumns[1]);
      if Week >= 22 then
        DrawRound(27, 33, CupListRows[1], CupListColumns[2]);
      if Week >= 33 then
        DrawRound(39, 43, CupListRows[3], CupListColumns[2]);
      if Week >= 43 then
        if Cup = 7 then
          DrawRound(48, 0, CupListRows[4], CupListColumns[2])
        else
          DrawRound(48, 53, CupListRows[4], CupListColumns[2]);
    end;
  end;

  { 1AAA }
  procedure ListGroupCup;

    { 19F3 }
    procedure ListGroup(First: Word);
    var
      I, J, Row: Word;
    begin
      if GroupClubs[First] = 0 then
        Exit;
      Row := GroupRows[Ord(First = 1)];
      for I := 1 to 6 do
        for J := First to First + 3 do
          with Fixtures^[GroupClubs[J]][GroupWeeks[I]] do
            if Venue and $F = 1 then
            begin
              Inc(Row);
              DrawGame(GroupClubs[J], GroupWeeks[I], Row, CupListColumns[2]);
            end;
    end;

  begin
    ClearBoxIn(0, 1, 80, 1, 24, WorkPage);
    if not Wait and IsGroupWeek(GameState^.Week) then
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
    if Cup in [3..4] then
      ListDomesticCup
    else if Cup = 6 then
      ListGroupCup
    else
      ListEuropeanCup;
    if DrawingCup <> 0 then
      DrawScreen(CupDrawLine, WorkPage)
    else if Wait then
      DrawScreen(ResultsLine, WorkPage);
    VisiblePage^ := WorkPage^;
    if not Wait then
      Exit;
    ReadPageKey;
  until KeyCode <> 13;
end;

{ ---- The end of a season ---- }

{ 1BB4 }
function AnyFinalist: Boolean;
var
  I: Word;
begin
  with GameState^ do
  begin
    AnyFinalist := False;
    for I := 1 to 6 do
      if EuroFinalists[I] <> 0 then
        AnyFinalist := True;
  end;
end;

{ 1C86 }
procedure CollectFinalists;
var
  Unused, I: Word;
  Kept: array[1..6] of Byte;

  { 1BEE }
  function WasFinalist(Club: Word): Boolean;
  var
    I: Word;
  begin
    WasFinalist := False;
    for I := 1 to 6 do
      if Kept[I] = Club then
        WasFinalist := True;
  end;

  { 1C24 }
  procedure GiveExtraPlaces;
  var
    I, Place: Word;
  begin
    with GameState^ do
    begin
      Place := 16;
      for I := 1 to 6 do
        if EuroFinalists[I] <> 0 then
        begin
          while WasFinalist(ClubOrder[Place]) do
            Dec(Place);
          ExtraPlaces[I] := Place;
          Dec(Place);
        end;
    end;
  end;

begin
  with GameState^ do
  begin
    Unused := 0;
    FillBytes(ExtraPlaces, 6, 0);
    MoveBytes(EuroFinalists, Kept, 6);
    for I := 1 to 6 do
      if Clubs^[EuroFinalists[I]].Division = 0 then
        EuroFinalists[I] := 0;
    for I := 1 to 5 do
      if Odd(I) and (EuroFinalists[I] = 0) then
        SwapBytes(EuroFinalists[I], EuroFinalists[I + 1], 1);
    if AnyFinalist then
      GiveExtraPlaces;
  end;
end;

{ 1D4F }
procedure CheckRecordPlayers(Club: Word; var Squad: TSquad);
var
  I: Word;
begin
  for I := 1 to 20 do
    if Squad[I] <> 0 then
      CheckRecords(Squad[I], Club, 0, 0, 0);
end;

{ 1E98 }
procedure ShowTeamHistory(Club: Word);
var
  Line, Side: ShortInt;
  Unused: Word;
  KeptSeason, KeptTotal, KeptGames: TRecordPlayer;

  { 1D94 }
  procedure DrawRecordGame(var Game: TRecordGame; Row: Word);
  begin
    with Game do
    begin
      if Opponent = 0 then
        Exit;
      DrawClubName(0, Row, 61);
      DrawTextIn(DivisionColours[Division], ClubNames^[Opponent], Row, 61, WorkPage);
      DrawResult(Score, Row, 56);
    end;
  end;

  { 1E05 }
  procedure DrawRecordPlayer(var Best: TRecordPlayer; Row: Byte);
  begin
    with Best do
    begin
      if Count = 0 then
        Exit;
      DrawTextIn(PositionColours[Position], Initial + ' ' + PlayerName(Player), Row, 49, WorkPage);
      DrawRight(NumberString(Count), Row, 66, WorkPage);
    end;
  end;

begin
  with ClubHistories^[Club] do
  begin
    DrawScreen(TeamHistoryScreen, WorkPage);
    DrawScreen(EscapeExitsLine, WorkPage);
    for Line := 0 to 4 do
    begin
      DrawTextIn(DivisionColours[Line], DivisionNames[Line], Byte(Line) + 4, 26, WorkPage);
      DrawRight(NumberString(Titles[Line]), Byte(Line) + 4, 46, WorkPage);
    end;
    DrawClubName(Club, 14, 63);
    for Side := 0 to 1 do
    begin
      DrawRight(NumberString(DomesticCups[Side]), 3, CupColumns[Side], WorkPage);
      DrawRight(NumberString(EuropeanCups[Side]), 4, CupColumns[Side], WorkPage);
    end;
    DrawRight(NumberString(MostPoints), 11, 51, WorkPage);
    DrawRight(NumberString(MostGoals), 12, 51, WorkPage);
    for Side := 0 to 1 do
    begin
      DrawRight(NumberString(Wins[Side]), 13, StreakColumns[Side], WorkPage);
      DrawRight(NumberString(Defeats[Side]), 14, StreakColumns[Side], WorkPage);
      DrawRight(NumberString(WithoutWin[Side]), 15, StreakColumns[Side], WorkPage);
      DrawRight(NumberString(WithoutDefeat[Side]), 16, StreakColumns[Side], WorkPage);
    end;
    DrawRecordGame(RecordWin, 7);
    DrawRecordGame(RecordDefeat, 10);
    KeptSeason := TopSeason;
    KeptTotal := TopTotal;
    KeptGames := MostGames;
    CheckRecordPlayers(Club, Clubs^[Club].Squad);
    if IsManaged(Club) then
      CheckRecordPlayers(Club, GameState^.SecondSquad[Byte(ManagerClubs[1] <> Club) + 1]);
    DrawRecordPlayer(TopSeason, 19);
    DrawRecordPlayer(TopTotal, 20);
    DrawRecordPlayer(MostGames, 21);
    TopSeason := KeptSeason;
    TopTotal := KeptTotal;
    MostGames := KeptGames;
  end;
end;

{ 26C3 }
procedure RecordSeason;
var
  I: Word;

  { 2207 }
  procedure RecordCups;
  var
    Cup, Side: ShortInt;
  begin
    with SeasonRecords^[1] do
    begin
      Finalists[3, Ord(IsWinner(GameState^.CupFinalists[1], 37))] := GameState^.CupFinalists[1];
      Finalists[3, Ord(IsWinner(GameState^.CupFinalists[2], 37))] := GameState^.CupFinalists[2];
      Finalists[4, Ord(IsWinner(GameState^.CupFinalists[3], 51))] := GameState^.CupFinalists[3];
      Finalists[4, Ord(IsWinner(GameState^.CupFinalists[4], 51))] := GameState^.CupFinalists[4];
      Finalists[6, Ord(IsWinner(GameState^.EuroFinalists[1], 57))] := GameState^.EuroFinalists[1];
      Finalists[6, Ord(IsWinner(GameState^.EuroFinalists[2], 57))] := GameState^.EuroFinalists[2];
      Finalists[7, Ord(IsWinner(GameState^.EuroFinalists[3], 48))] := GameState^.EuroFinalists[3];
      Finalists[7, Ord(IsWinner(GameState^.EuroFinalists[4], 48))] := GameState^.EuroFinalists[4];
      Finalists[8, Ord(IsAggregateWinner(GameState^.EuroFinalists[5], 48, 53))] := GameState^.EuroFinalists[5];
      Finalists[8, Ord(IsAggregateWinner(GameState^.EuroFinalists[6], 48, 53))] := GameState^.EuroFinalists[6];
      for Cup := 3 to 8 do
        if Cup <> 5 then
          for Side := 0 to 1 do
            FinalColours[Cup, Side] := DivisionColours[Clubs^[Finalists[Cup, Side]].Division];
      for Cup := 3 to 8 do
        if Cup <> 5 then
          for Side := 0 to 1 do
            with ClubHistories^[Finalists[Cup, Side]] do
              if Cup <= 4 then
                Inc(DomesticCups[Side])
              else
                Inc(EuropeanCups[Side]);
    end;
  end;

  { 246E }
  procedure RecordTopThree;
  var
    Division: ShortInt;
  begin
    with SeasonRecords^[1] do
      for Division := 0 to 4 do
      begin
        MoveBytes(ClubOrder[DivisionTops[Division]], TopThree[Division], 3);
        Inc(ClubHistories^[TopThree[Division, 1]].Titles[Division]);
      end;
  end;

  { 24E9 }
  procedure RecordTables;
  var
    I: Word;
  begin
    for I := 1 to ClubCount do
      with LeagueTable^[ClubOrder[I]] do
      begin
        if ClubHistories^[ClubOrder[I]].MostPoints < Points then
          ClubHistories^[ClubOrder[I]].MostPoints := Points;
        if ClubHistories^[ClubOrder[I]].MostGoals < GoalsFor then
          ClubHistories^[ClubOrder[I]].MostGoals := GoalsFor;
      end;
  end;

  { 2593 }
  function CountRounds(Club: Word; Cup: Byte): Word;
  var
    Count, I: Word;
  begin
    Count := 0;
    for I := 1 to WeekCount do
      with Fixtures^[Club][I] do
        if (Kind = Cup) and (Opponent <> 0) then
          Inc(Count);
    CountRounds := Count;
  end;

  { 25E7 }
  procedure RecordManagers;
  var
    I: Word;
    Cup: ShortInt;
  begin
    with SeasonRecords^[1] do
      for I := 1 to GameState^.ManagerCount do
        if ManagerClubs[I] <> 0 then
          with Own[I] do
          begin
            Club := ManagerClubs[I];
            Division := Clubs^[ManagerClubs[I]].Division;
            Place := Clubs^[ManagerClubs[I]].Place;
            for Cup := 3 to 8 do
              if Cup <> 5 then
                CupStages[Cup] := CountRounds(Club, Cup);
          end;
  end;

begin
  MoveBytes(SeasonRecords^[1], SeasonRecords^[2], 29 * SizeOf(TSeasonRecord));
  FillBytes(SeasonRecords^[1], SizeOf(TSeasonRecord), 0);
  SeasonRecords^[1].Year := GameState^.Season + LeagueYear;
  RecordTables;
  RecordCups;
  RecordTopThree;
  RecordManagers;
  for I := 1 to ClubCount do
    CheckRecordPlayers(ClubOrder[I], Clubs^[ClubOrder[I]].Squad);
  with GameState^ do
    for I := 1 to ManagerCount do
      if ManagerClubs[I] <> 0 then
        CheckRecordPlayers(ManagerClubs[ActiveManager], SecondSquad[ActiveManager]);
end;

{ 2B01 }
procedure StartNewOrder;

  { 27AA }
  procedure SwapPlaces(Lower, Upper: Word);
  var
    I: Word;
  begin
    with GameState^ do
    begin
      SwapBytes(Entrants[Upper], Entrants[Lower], 1);
      for I := 1 to 6 do
        if (EuroFinalists[I] = Upper) or (EuroFinalists[I] = Lower) then
        begin
          Inc(EuroFinalists[I], PlaceShifts[Ord(EuroFinalists[I] = Lower)]);
          Exit;
        end;
    end;
  end;

  { 2836 }
  procedure MoveDivisions;
  var
    I, J, Level: Word;
  begin
    with GameState^ do
    begin
      for I := 1 to 6 do
        if EuroFinalists[I] <> 0 then
          for J := 1 to ClubCount do
            if EuroFinalists[I] = Entrants[J] then
            begin
              EuroFinalists[I] := J;
              J := ClubCount;
            end;
      for Level := 1 to 3 do
        for I := 1 to 3 do
          SwapPlaces(DivisionStarts[Level] + I, DivisionStarts[Level] - 3 + I);
    end;
  end;

  { 28E5. Foreign clubs leave the first eighty places. }
  procedure MoveForeignDown;
  var
    I: Word;
    Club: Word;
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
          I := 80;
        end;
    until Done;
  end;

  { 2956 }
  procedure MoveNewcomersUp;
  var
    I, Club, Place: Word;
    Done: Boolean;
  begin
    Place := 17;
    repeat
      Done := True;
      for I := Place + 1 to 96 do
        if (Clubs^[ClubOrder[I]].Division = 0) and InLeagueNation(ClubOrder[I]) then
        begin
          Done := False;
          Club := ClubOrder[I];
          MoveBytes(ClubOrder[17], ClubOrder[18], I - 17);
          ClubOrder[17] := Club;
          Inc(Place);
          I := 96;
        end;
    until Done;
  end;

  { 29E7 }
  procedure FetchNewcomers;
  var
    I, Club: Word;
    Done: Boolean;
  begin
    repeat
      Done := True;
      for I := 97 to ClubCount do
        if InLeagueNation(ClubOrder[I]) and (Clubs^[ClubOrder[I]].Division = 0) then
        begin
          Done := False;
          SwapBytes(ClubOrder[96], ClubOrder[I], 1);
          Club := ClubOrder[96];
          MoveBytes(ClubOrder[17], ClubOrder[18], 79);
          ClubOrder[17] := Club;
          I := ClubCount;
        end;
    until Done;
  end;

  { 2A76 }
  procedure OrderClubs;
  var
    I, Unused, Unused2: Word;
  begin
    with GameState^ do
    begin
      MoveBytes(Entrants, ClubOrder, ClubCount);
      for I := 1 to 6 do
        if EuroFinalists[I] <> 0 then
          SwapBytes(ClubOrder[EuroFinalists[I]], ClubOrder[ExtraPlaces[I]], 1);
      MoveForeignDown;
      MoveNewcomersUp;
      FetchNewcomers;
    end;
  end;

begin
  CollectFinalists;
  MoveBytes(ClubOrder, Entrants, ClubCount);
  MoveDivisions;
  OrderClubs;
end;

{ ---- Transfers ---- }

{ 2B23 }
function NeedsPosition(Club, Wanted: Word): Boolean;
var
  I, Count: Word;
begin
  with Clubs^[Club] do
  begin
    Count := 0;
    for I := 1 to SquadCount do
      with Players^[Squad[I]] do
        if OwnPosition = Wanted then
          Inc(Count);
    NeedsPosition := PositionNeeds[Wanted] > Count;
  end;
end;

{ 2BA1. A club picked at random, or 0 when it has no use for the player. }
function FindBuyer(Player: Word): Word;
type
  PLineUp = ^TLineUp;
  TLineUp = string[13];
var
  Buyer: Word;
  LineUp: PLineUp;
begin
  with Players^[Player] do
  begin
    FindBuyer := 0;
    Buyer := RandomNumber(ClubCount);
    if (Club <> Buyer) and not IsManaged(Buyer) then
      with Clubs^[Buyer] do
        if (SquadLimits[Division] >= SquadCount) and (Abs(177 - Clubs^[Buyer].Rank - (Skill - 80)) < 12) then
        begin
          LineUp := @FormationPositions[ClubFormations[Buyer]];
          if (ClubNations^[Buyer] = ClubNations^[Club]) or (ClubNations^[Buyer] = PlayerNations^[Player]) or OneIn(10) then
            if (Pos(Chr(OwnPosition), LineUp^) <> 0) and NeedsPosition(Buyer, OwnPosition) then
              FindBuyer := Buyer;
        end;
  end;
end;

{ 2CEA }
procedure SignPlayer(Player, ClubNo, Slot: Word; var NewSquad: TSquad);
begin
  with Clubs^[ClubNo] do
  begin
    NewSquad[Slot] := Player;
    Inc(SquadCount);
    Players^[Player].Club := ClubNo;
    with PlayerRecords^[Player] do
    begin
      CareerGames := 0;
      CareerGoals := 0;
    end;
  end;
end;

{ 2D45 }
function NeedsKeeper(Club: Word): Boolean;
var
  I, Count: Word;
begin
  with Clubs^[Club] do
  begin
    Count := 0;
    for I := 1 to 20 do
      if (Squad[I] <> 0) and (Players^[Squad[I]].OwnPosition = 0) then
        Inc(Count);
    NeedsKeeper := KeeperNeeds[Division] > Count;
  end;
end;

{ 2DC6 }
procedure RemovePlayer(Player, Club: Word);
var
  Slot, Other, I: Word;
begin
  with Clubs^[Club] do
  begin
    Slot := SquadSlot(Player, Squad);
    Squad[Slot] := 0;
    if (SquadCount < 14) or ((Players^[Player].Position = 0) and NeedsKeeper(Club)) then
      CreatePlayer(Club, Slot, Players^[Player].Position)
    else
    begin
      if Slot > 11 then
        Other := Slot
      else
      begin
        FillBytes(ReserveByPosition, SizeOf(ReserveByPosition), 0);
        for I := 12 to SquadCount do
          ReserveByPosition[Players^[Squad[I]].OwnPosition] := I;
        Other := FindReserve(Player, Squad);
        if Other = 0 then
          for I := 12 to SquadCount do
            if Squad[I] <> 0 then
              Other := I;
        Players^[Squad[Other]].Position := Players^[Player].Position;
        SwapBytes(Squad[Other], Squad[Slot], 2);
      end;
      if (Other > 11) and (SquadCount > Other) then
        MoveBytes(Squad[Other + 1], Squad[Other], (SquadCount - Other) * 2);
      Squad[SquadCount] := 0;
      Dec(SquadCount);
    end;
  end;
end;

{ 2FB1 }
procedure ShowPlayerNotice(var Lower, Upper; Player: Word);
begin
  with Players^[Player] do
  begin
    OtherPlayerView := 0;
    repeat
      DrawPlayerPanel(Player);
      DrawScreen(Upper, WorkPage);
      DrawScreen(Lower, WorkPage);
      DrawTextIn(NameColour(Player, Position), Chr(PlayerInitials^[Player]), 7, 59, WorkPage);
      DrawText(PlayerName(Player), 7, 61, WorkPage);
      VisiblePage^ := WorkPage^;
      ReadKey;
      if KeyCode = 13 then
        OtherPlayerView := Ord(OtherPlayerView = 0);
    until KeyCode <> 13;
  end;
end;

{ 3082 }
function AskAboutPlayer(var Lower, Upper; Player: Word): Boolean;
begin
  repeat
    ShowPlayerNotice(Lower, Upper, Player);
    KeyCode := Ord(UpCase(Chr(KeyCode)));
  until Chr(KeyCode) in YesNoKeys;
  AskAboutPlayer := KeyCode = Ord('Y');
end;

{ 30CB }
procedure EndContract(Club, Player: Word; var Squad: TSquad; Slot: Word);
begin
  if not AskAboutPlayer(NoLongerYouthScreen, OfferContractLine, Player) then
  begin
    DropPlayer(Squad, Slot);
    Dec(Clubs^[Club].SquadCount);
  end
  else if not MakeContract(Player, 0) then
    PlayerRecords^[Player].ContractStatus := Listed;
end;

{ 32E3 }
procedure AgePlayers;
var
  I: Word;
  Managed: Boolean;

  { 3123 }
  procedure AgeSquad(var Squad: TSquad);
  var
    I, Player: Word;
  begin
    for I := 1 to 20 do
      if Squad[I] <> 0 then
        with PlayerRecords^[Squad[I]], Players^[Squad[I]] do
        begin
          SeasonGames := 0;
          SeasonGoals := 0;
          Inc(Age);
          RestPlayer(Squad[I]);
          Confidence := RandomNumber(32);
          if Age < PeakAge + 6 then
          begin
            if not Managed then
            begin
              MoveSkill(Squad[I]);
              Wage := Skill;
            end
            else if Age = PeakAge + 5 then
              ShowPlayerNotice(IsRetiringScreen, PressAnyKeyLine, Squad[I])
            else if (Age > 17) and (ContractStatus = 1) then
              EndContract(Club, Squad[I], Squad, I);
          end
          else
          begin
            Player := Squad[I];
            if not Managed then
            begin
              CreatePlayer(Club, I, Position);
              ErasePlayer(Player);
            end
            else
            begin
              ShowPlayerNotice(HasRetiredScreen, PressAnyKeyLine, Player);
              DropPlayer(Squad, I);
              Dec(Clubs^[Club].SquadCount);
            end;
          end;
        end;
  end;

begin
  for I := 1 to ClubCount do
  begin
    Managed := IsManaged(ClubOrder[I]);
    if Managed then
      GameState^.ActiveManager := Byte(ClubOrder[I] <> ManagerClubs[1]) + 1;
    AgeSquad(Clubs^[ClubOrder[I]].Squad);
    if Managed then
      AgeSquad(GameState^.SecondSquad[Byte(ClubOrder[I] <> ManagerClubs[1]) + 1]);
  end;
end;

{ 3378 }
procedure OfferSpare(Player: Word);
var
  I: Word;
begin
  with Clubs^[Players^[Player].Club] do
    for I := SquadCount downto 1 do
      if (Squad[I] <> 0) and (Squad[I] <> Player)
        and (Players^[Squad[I]].OwnPosition = Players^[Player].OwnPosition) then
      begin
        PlayerRecords^[Squad[I]].ContractStatus := Listed;
        Exit;
      end;
end;

{ 342F }
procedure RaisePrice(Player: Word; var Price: LongInt);
begin
  if PlayerRecords^[Player].ContractStatus = 0 then
    Price := Price * 4 div 3;
end;

{ 3A1D }
procedure SellListed;
var
  Row, I, Buyer, Seller, Limit, Tries, News: Word;
  Managed: Boolean;

  { 346F }
  procedure DrawTransferNews(Player: Word);
  var
    I: Word;
  begin
    Inc(News);
    if News = 1 then
    begin
      DrawScreen(TransferNewsScreen, WorkPage);
      DrawScreen(PressAnyKeyLine, WorkPage);
      for I := 3 to 14 do
      begin
        DrawClubName(0, I, 33);
        DrawClubName(0, I, 54);
      end;
      Row := 2;
    end;
    if Row >= 14 then
      Exit;
    Inc(Row);
    DrawTextIn(NameColour(Player, Players^[Player].OwnPosition), Chr(PlayerInitials^[Player]), Row, 12, WorkPage);
    DrawText(PlayerName(Player), Row, 14, WorkPage);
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

  { 36EA }
  procedure AskOffer(Player: Word);
  var
    Answered, HasContract, Accepted: Boolean;
    Price: LongInt;
    Manager, Kept: Word;

    { 35FB }
    procedure DrawOffer(var Screen; Column: Word);
    begin
      with Players^[Player] do
      begin
        DrawScreen(Screen, WorkPage);
        Price := PriceOf(Player);
        if not HasContract then
          Price := OfferFactors[RandomNumber(3)] * Price div 10
        else
          RaisePrice(Player, Price);
        DrawTextIn(NameColour(Player, Position), PlayerName(Player), 25, Column, WorkPage);
      end;
    end;

  begin
    with Players^[Player], PlayerRecords^[Player] do
    begin
      KeptScreen^ := WorkPage^;
      Manager := Byte(Club <> ManagerClubs[1]) + 1;
      HasContract := ContractWeeks > 0;
      Accepted := not HasContract;
      Kept := Skill;
      Skill := SkillGuess(Player);
      if HasContract then
        DrawOffer(AgreeToSellLine, 22)
      else
        DrawOffer(LeavingClubLine, 1);
      Skill := Kept;
      repeat
        DrawPlayerPanel(Player);
        DrawScreen(OfferForPlayerScreen, WorkPage);
        DrawClubName(Buyer, 4, 61);
        if not HasContract then
        begin
          DrawScreen(TribunalFeeBox, WorkPage);
          DrawTextIn(11, ' PAY ', 7, 66, WorkPage);
        end;
        DrawTextIn(NameColour(Player, Position), Chr(PlayerInitials^[Player]), 18, 67, WorkPage);
        DrawText(PlayerName(Player), 18, 69, WorkPage);
        TextColour := 112;
        DrawMoney(Price, 12, 76);
        VisiblePage^ := WorkPage^;
        ReadKey;
        KeyCode := Ord(UpCase(Chr(KeyCode)));
        Answered := (KeyCode <> 13) and (not HasContract or (Chr(KeyCode) in YesNoKeys));
        case KeyCode of
          13: OtherPlayerView := Ord(OtherPlayerView = 0);
          89:
            if HasContract then
              Accepted := True;
          78, 1:
            if HasContract then
              Accepted := ReportIf(IsOverdrawn(Manager), 'Your chairman overrules you');
        end;
      until Answered;
      WorkPage^ := KeptScreen^;
      if Accepted then
      begin
        CheckRecords(Player, Players^[Player].Club, 1, Manager, Buyer);
        MovePlayer(Player);
        if SquadSlot(Player, Clubs^[Seller].Squad) <> 0 then
          Clubs^[Seller].Squad[SquadSlot(Player, Clubs^[Seller].Squad)] := 0
        else
          GameState^.SecondSquad[Manager, SquadSlot(Player, GameState^.SecondSquad[Manager])] := 0;
        Dec(Clubs^[Seller].SquadCount);
        Inc(Managers^[Manager].PlayersSold, Price);
        ManagerBlocks^[Manager, 1].Price := Price;
        Position := OwnPosition;
      end;
    end;
  end;

begin
  if TransferCount = 0 then
    Exit;
  News := 0;
  for I := 1 to TransferCount do
  begin
    Tries := 0;
    Managed := IsManaged(Players^[TransferList[I]].Club);
    if Managed then
      Limit := 9
    else
      Limit := BuyerTries[Ord(GameState^.Week < 5)];
    repeat
      Buyer := FindBuyer(TransferList[I]);
      Inc(Tries);
    until (Buyer <> 0) or (Tries >= Limit);
    if Buyer <> 0 then
      if Managed then
        AskOffer(TransferList[I])
      else
      begin
        CheckRecords(TransferList[I], Players^[TransferList[I]].Club, 0, 0, 0);
        MovePlayer(TransferList[I]);
        RemovePlayer(TransferList[I], Seller);
        with Players^[TransferList[I]] do
          Position := OwnPosition;
      end;
  end;
  if News = 0 then
    Exit;
  VisiblePage^ := WorkPage^;
  ReadKey;
end;

{ 3B6B }
function OfferTrialContract(Player: Word): Boolean;
var
  Step, Least: Byte;
begin
  with Players^[Player], PlayerRecords^[Player] do
  begin
    OfferTrialContract := False;
    ContractStatus := 1;
    Wage := Skill;
    Least := SkillGuess(Player);
    Wage := 20;
    Step := Skill;
    DrawScreen(BlankBottomLine, WorkPage);
    repeat
      DrawPlayerPanel(Player);
      DrawScreen(TrialOverScreen, WorkPage);
      DrawTextIn(NameColour(Player, Players^[Player].Position), PlayerName(Player), 6, 59, WorkPage);
      DrawTextIn(14, NumberString(WageOf(Step)), 9, 59, WorkPage);
      VisiblePage^ := WorkPage^;
      ReadKey;
      if KeyCode = 1 then
        Exit;
      if KeyCode = 5 then
        KeyCode := 6
      else if KeyCode = 6 then
        KeyCode := 5
      else if KeyCode = 13 then
        OtherPlayerView := Ord(OtherPlayerView = 0);
      StepByteRound(Step, 255);
    until (KeyCode = 2) and not ReportIf(Step < Least, 'Not enough');
    DrawScreen(WageAcceptedBox, VisiblePage);
    DrawScreen(PressAnyKeyLine, VisiblePage);
    ReadKey;
    Wage := Step;
    OfferTrialContract := True;
  end;
end;

end.
