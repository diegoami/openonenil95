{ The season: the whole of original unit 01EE, for Turbo Pascal 7.0.

  The transfer market, a club's squad and the scout, the statistics, divisions, ranks and ratings, the staff, managers
  and their jobs, a new game, the results and tables, and the week. }
unit Season;
{$G+,S-,R-,I-,B-,V-}
interface

uses
  Dos, GameData, Studio, Helpers, World, Screens, Compet, MatchAux, Match, Finance;

const
  StaffScopeNames: array[0..2] of string[8] = ('FOREIGN', 'DOMESTIC', 'SCOUT');
  OfferSteps: array[5..12] of LongInt = (1000, -1000, 1000, -1000, 100000, -100000, 10000, -10000);  { by key code }
  OtherManager: array[1..2] of Byte = (2, 1);  { 2 for 1 and 1 for 2 }
  ScoutMarks: array[0..1] of Byte = (120, 251);  { a cross and a tick }
  ScoutColours: array[0..1] of Byte = (4, 14);
  { by line of the scout screen }
  ScoutRows: array[1..38] of Byte =
    (6, 8, 10, 12, 14, 16, 18, 20, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 6, 8, 10, 12, 14, 16, 21,
    6, 7, 11, 12, 16, 17, 21, 22, 0);
  { line to the left }
  ScoutLeft: array[1..38] of Byte =
    (30, 31, 32, 33, 34, 35, 36, 37, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 8, 9, 11, 13, 15, 17, 19, 22, 23,
    24, 25, 26, 28, 28, 29, 29, 0);
  { line to the right }
  ScoutRight: array[1..38] of Byte =
    (9, 11, 13, 15, 17, 19, 21, 22, 23, 23, 24, 24, 25, 25, 26, 26, 27, 27, 28, 28, 29, 29, 30, 31, 32, 33, 34,
    34, 37, 1, 2, 3, 4, 5, 6, 7, 8, 0);
  ScoutColumns: array[1..38] of Byte =
    (3, 3, 3, 3, 3, 3, 3, 3, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 51, 51, 51, 51, 51, 51, 53,
    63, 63, 63, 63, 63, 63, 63, 63, 0);
  ScoutWidths: array[1..37] of Byte =
    (22, 22, 22, 22, 22, 22, 22, 22, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 9, 9, 9, 9, 9, 9,
    6, 14, 14, 14, 14, 14, 14, 14, 14);
  ScoutLine: Byte = 1;               { line of the scout screen, then of the list }
  AgeLimits: array[1..8] of Byte = (18, 21, 24, 27, 30, 33, 255, 0);
  PriceLimits: array[1..9] of LongInt = (0, 150000, 300000, 500000, 750000, 1000000, 2000000, 4000000, 100000000);
  ManagerBeside: array[1..2] of Byte = (2, 1);
  MoveRows: array[0..1] of Byte = (5, 16);
  MoveColumns: array[0..5] of Byte = (6, 33, 60, 6, 33, 0);  { by division }
  SupportBase: array[0..7] of Byte = (220, 200, 185, 180, 178, 178, 200, 0);  { by division }
  RatingSteps: array[1..16] of Byte = (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 16, 0);
  RaisedPlaces: set of Char = [#30..' ', '.'..'0', '>'..'@'];  { a set of places in ClubOrder }
  LoweredPlaces: set of Char = ['!'..'#', '1'..'3', 'A'..'C'];  { a set of places in ClubOrder }
  FirstStaff: array[0..4] of Word = (1, 201, 401, 601, 801);  { by kind }
  StaffTop: Word = 1;
  StaffLine: Byte = 1;
  StaffKind: ShortInt = 1;           { 1 assistant, 2 physio, 3 scout }
  StaffBefore: array[1..3] of Word = (200, 400, 600);  { number before the first of a kind }
  StaffGroupTitles: array[1..3] of string[12] = (' Assistants ', ' Physios ', ' Scouts ');
  StaffSwapPlaces: array[1..4] of Byte = (16, 32, 48, 0);  { before sixteen clubs whose staff may change }
  FirstEuropeanCups: array[17..20] of Byte = (6, 7, 8, 8);  { by place in ClubOrder at the start of a game }
  DivisionFirst: array[1..6] of Byte = (1, 9, 17, 25, 33, 0);  { first line of a division in Entrants }
  GroupTableRows: array[0..1] of Byte = (17, 8);
  { first week a page of the cup results is there }
  CupPageWeeks: array[1..12] of Byte = (0, 8, 0, 23, 0, 12, 0, 12, 0, 12, 22, 0);
  CupPageCups: array[1..10] of Byte = (3, 3, 4, 4, 8, 8, 7, 7, 6, 6);
  FirstRoundWeeks: array[0..1] of Byte = (8, 23);  { cups 3 and 4 }

procedure ShowTransferMarket;
procedure ShowSquad(Club: Word);
procedure UseScout;
procedure ShowStatistics;
procedure SetDivisions;
procedure StartAtClub(Manager: Word);
procedure ShowNewStaff;
procedure LeaveClub(Manager: Word);
procedure TakeJob(Manager, ClubNo: Word);
procedure SetUpNewGame;
procedure ShowLeagueResults(Week: Word; Once: Boolean);
procedure ShowLeagueTables(Browse: Boolean);
procedure ShowCupResults;
procedure DrawClubList(First: Word);
procedure PlayWeek;

implementation

const
  Scout = 3;                         { TStaff.Kind }
  Chairman = 4;
  Listed = 2;                        { TPlayerRecord.ContractStatus }

type
  { TScoutLines by its groups: TScoutLines[29] is Search, the lines after it are Others. }
  TScoutChoice = record
    Prices: array[1..8] of Boolean;
    Positions: array[0..13] of Boolean;
    Ages: array[1..6] of Boolean;
    Search: Boolean;
    Others: array[1..8] of Boolean;  { in pairs: hardness, confidence, fitness, nation }
  end;
  TScoutSwitches = array[1..37] of Boolean;

{ ---- The transfer market ---- }

{ 01B2. The players on offer this week. }
procedure ListForSale;
var
  I, J: Word;
  Others: array[0..ClubCount] of Byte;

  { 0000. A week of a manager's contracts. }
  procedure StepContracts(var Squad: TSquad);
  var
    I: Word;
  begin
    for I := 1 to 20 do
      if Squad[I] <> 0 then
        with PlayerRecords^[Squad[I]], Players^[Squad[I]] do
        begin
          if (ContractStatus = Listed) and (Odd(Nature) = Odd(GameState^.Week))
            and (Squad[I] <> MenOfTheMatch[Byte(Club <> ManagerClubs[1]) + 1]) and (Energy > 0) then
            AddToList(Squad[I]);
          if ContractWeeks > 0 then
          begin
            Dec(ContractWeeks);
            if ContractWeeks = 10 then
            begin
              if AskAboutPlayer(ContractEndingScreen, OfferContractLine, Squad[I]) then
                MakeContract(Squad[I], 0);
            end
            else if ContractWeeks = 0 then
              if (Age < 18) and not OfferTrialContract(Squad[I]) then
              begin
                DropPlayer(Squad, I);
                Dec(Clubs^[ManagerClubs[GameState^.ActiveManager]].SquadCount);
              end
              else if (Age > 17) and not MakeContract(Squad[I], 0) then
                ContractStatus := Listed;
          end;
        end;
  end;

begin
  FillBytes(Others, SizeOf(Others), 1);
  Others[ManagerClubs[1]] := 0;
  Others[ManagerClubs[2]] := 0;
  TransferCount := 0;
  for I := 1 to GameState^.ManagerCount do
    if ManagerClubs[I] <> 0 then
    begin
      GameState^.ActiveManager := I;
      if MenOfTheMatch[I] <> 0 then
        AddToList(MenOfTheMatch[I]);
      StepContracts(Clubs^[ManagerClubs[I]].Squad);
      StepContracts(GameState^.SecondSquad[I]);
    end;
  for I := 1 to ClubCount do
    with Clubs^[ClubOrder[I]] do
      if Others[ClubOrder[I]] <> 0 then
        for J := 1 to 20 do
          if Squad[J] <> 0 then
            with PlayerRecords^[Squad[J]] do
            begin
              if (ContractStatus = Listed) and (Energy > 0)
                and (Odd(Players^[Squad[J]].Nature) = Odd(GameState^.Week)) then
                AddToList(Squad[J]);
              if ContractWeeks > 0 then
              begin
                Dec(ContractWeeks);
                if ContractWeeks = 0 then
                  if OneIn(SquadCount) or IsTooGood(Squad[J], ClubOrder[I]) then
                    ContractStatus := Listed
                  else
                    SetContract(Squad[J]);
              end;
            end;
end;

{ 0572. Abroad: the clubs of the divisions, else all others. }
procedure FillMarket(Home: Word);
var
  I, Unused, Unused2: Word;

  { 03BD. By position. }
  procedure SortList(First, Last: Word);
  var
    I, J, Kept, Middle: Word;
  begin
    I := First;
    J := Last;
    Middle := Players^[TransferList[(First + Last) shr 1]].OwnPosition;
    repeat
      while Players^[TransferList[I]].OwnPosition < Middle do
        Inc(I);
      while Players^[TransferList[J]].OwnPosition > Middle do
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
      SortList(First, J);
    if I < Last then
      SortList(I, Last);
  end;

  { 04A4 }
  procedure AddSquad(var Squad: TSquad);
  var
    I, Own: Word;
  begin
    Own := ManagerClubs[GameState^.ActiveManager];
    for I := 1 to 20 do
      if Squad[I] <> 0 then
        if (Players^[Squad[I]].Club <> Own) and (Players^[Squad[I]].Age > 17)
          and ((PlayerRecords^[Squad[I]].ContractStatus = Listed) or (PlayerRecords^[Squad[I]].ContractWeeks = 0)) then
          AddToList(Squad[I]);
  end;

begin
  TransferCount := 0;
  TransferList[1] := 0;
  for I := 1 to ClubCount do
    if (Clubs^[ClubOrder[I]].Division in [1..5]) = Boolean(Home) then
    begin
      AddSquad(Clubs^[ClubOrder[I]].Squad);
      if ClubOrder[I] = ManagerClubs[1] then
        AddSquad(GameState^.SecondSquad[1])
      else if ClubOrder[I] = ManagerClubs[2] then
        AddSquad(GameState^.SecondSquad[2]);
    end;
  if TransferCount > 1 then
    SortList(1, TransferCount);
end;

{ 0626 }
procedure DrawList(First, Scope: Word);
var
  I, Row: Word;
begin
  Row := 4;
  DrawScreen(TransferListScreen, WorkPage);
  DrawTextIn(7, StaffScopeNames[Scope], 2, 60, WorkPage);
  if First > 0 then
    for I := First to First + 19 do
      if I <= TransferCount then
      begin
        DrawListedPlayer(TransferList[I], Row, 60);
        Inc(Row);
      end;
end;

{ 06A2. His club needs him. }
function RefusesToJoin(Player: Word): Boolean;
begin
  with Players^[Player] do
    RefusesToJoin := not IsManaged(Club) and (Clubs^[Club].SquadCount < SquadLimits[Clubs^[Club].Division]);
end;

{ 070C }
function RaisedPrice(Player, ClubNo: Word): LongInt;
var
  Kept, Raised: Word;
begin
  with Players^[Player], Clubs^[ClubNo] do
  begin
    Kept := Skill;
    Raised := Skill;
    Raised := Raised + (Skill + -80) - Strength(ClubNo);
    Skill := Min(255, Raised);
    Skill := SkillGuess(Player);
    RaisedPrice := PriceOf(Player);
    Skill := Kept;
  end;
end;

{ 0B1F }
procedure MakeOffer(Player: Word);
var
  Price, Offer: LongInt;
  Done: Boolean;
  Kept: Word;

  { 07CC }
  function TryToBuy: Boolean;
  var
    Accepted: Boolean;
    Other, Seller, Buyer: Word;
  begin
    with Players^[Player] do
    begin
      Other := OtherManager[GameState^.ActiveManager];
      if Club = ManagerClubs[Other] then
        Accepted := Confirm('Do you accept, ' + StaffNames^[GameState^.ManagerStaff[Other]])
      else
      begin
        Accepted := Offer >= Price;
        Other := 0;
      end;
      if not Accepted then
        DrawScreen(BidRefusedLine, WorkPage)
      else
      begin
        Accepted := MakeContract(Player, Offer);
        Done := True;
      end;
      if Accepted then
      begin
        Seller := Club;
        CheckRecords(Player, Players^[Player].Club, 1, GameState^.ActiveManager, Players^[Player].Club);
        Inc(Managers^[GameState^.ActiveManager].PlayersBought, Offer);
        ManagerBlocks^[GameState^.ActiveManager, 1].Price := Offer;
        if Other <> 0 then
        begin
          Inc(Managers^[Other].PlayersSold, Offer);
          AddTransfer(Player, ManagerClubs[Other], Other, ManagerClubs[GameState^.ActiveManager]);
          ManagerBlocks^[Other, 1].Price := Offer;
        end;
        Buyer := ManagerClubs[GameState^.ActiveManager];
        if FreeSlot(Clubs^[Buyer].Squad) > 0 then
          SignPlayer(Player, Buyer, FreeSlot(Clubs^[Buyer].Squad), Clubs^[Buyer].Squad)
        else
          SignPlayer(Player, Buyer, FreeSlot(GameState^.SecondSquad[GameState^.ActiveManager]),
            GameState^.SecondSquad[GameState^.ActiveManager]);
        if Other = 0 then
          RemovePlayer(Player, Seller)
        else
          with Clubs^[ManagerClubs[Other]] do
          begin
            if SquadSlot(Player, Squad) <> 0 then
              Squad[SquadSlot(Player, Squad)] := 0
            else
              GameState^.SecondSquad[GameState^.ActiveManager,
                SquadSlot(Player, GameState^.SecondSquad[GameState^.ActiveManager])] := 0;
            Dec(SquadCount);
          end;
      end;
      TryToBuy := Accepted;
    end;
  end;

begin
  with Players^[Player] do
  begin
    if Skill + -80 < Strength(ManagerClubs[GameState^.ActiveManager]) then
    begin
      Kept := Skill;
      Skill := SkillGuess(Player);
      Price := PriceOf(Player);
      Skill := Kept;
    end
    else
      Price := RaisedPrice(Player, ManagerClubs[GameState^.ActiveManager]);
    RaisePrice(Player, Price);
    Offer := PriceOf(Player);
    OtherPlayerView := 0;
    DrawPlayerPanel(Player);
    DrawScreen(BlankBottomLine, WorkPage);
    Done := False;
    repeat
      if Done then
        Exit;
      DrawScreen(BidScreen, WorkPage);
      DrawScreen(GiveUpBidLine, WorkPage);
      TextColour := 112;
      DrawMoney(Offer, 12, 76);
      VisiblePage^ := WorkPage^;
      ReadKey;
      if KeyCode = 1 then
        Exit;
      if KeyCode in [5..12] then
      begin
        DrawScreen(BlankBottomLine, WorkPage);
        Inc(Offer, OfferSteps[KeyCode]);
        if Offer > 99999999 then
          Offer := 99999999
        else if Offer < 0 then
          Offer := 0;
      end
      else if KeyCode = 13 then
      begin
        OtherPlayerView := Ord(OtherPlayerView = 0);
        DrawPlayerPanel(Player);
      end;
    until (KeyCode = 2) and not IsMoneyRefused(GameState^.ActiveManager, Offer) and TryToBuy;
  end;
end;

{ 0D49 }
procedure BuyPlayer(Player: Word);
begin
  if not (IsSquadFull(GameState^.ActiveManager)
    or ReportIf(HasEnoughPlayers(GameState^.ActiveManager), 'Your chairman thinks you have enough players')
    or ReportIf(RefusesToJoin(Player), PlayerName(Player) + ' doesn''t want to join you')) then
    MakeOffer(Player);
end;

{ 0DB2 }
procedure ShowList(Top, Line, Scope: Word; var Done: Boolean);
var
  Place: Word;
begin
  DrawList(Top, Scope);
  Place := Top + Line - 1;
  ShowMoreMarks(Place, 1, TransferCount, 24, 60);
  Highlight(Line + 3, 59, 14);
  if TransferCount = 0 then
    DrawPlayerPanel(0)
  else
    DrawPlayerPanel(TransferList[Place]);
  DrawScreen(TransferMarketKeysLine, WorkPage);
  if Scope = 2 then
  begin
    DrawScreen(NoLeaguesKeyLabel, WorkPage);
    DrawScreen(NoTransfersTitle, WorkPage);
  end;
  VisiblePage^ := WorkPage^;
  ReadKey;
  Done := KeyCode = 1;
  if KeyCode = 13 then
    OtherPlayerView := Ord(OtherPlayerView = 0);
end;

{ 0EA4 }
procedure ShowTransferMarket;
var
  Top, Place: Word;
  Line, Home: Byte;
  Done: Boolean;

  { 0E7D }
  procedure RefillMarket;
  begin
    Top := 1;
    Line := 1;
    ShowHangOn;
    FillMarket(Home);
  end;

begin
  with GameState^ do
  begin
    if ManagerClubs[ActiveManager] = 0 then
      Exit;
    Home := Byte(Clubs^[ManagerClubs[ActiveManager]].Division in [1..4]);
    RefillMarket;
    repeat
      Place := Line + Top - 1;
      ShowList(Top, Line, Home, Done);
      case KeyCode of
        2:
          if TransferCount > 0 then
          begin
            BuyPlayer(TransferList[Place]);
            if Players^[TransferList[Place]].Club = ManagerClubs[ActiveManager] then
              RefillMarket;
          end;
        7, 8:
          begin
            Home := Home xor 1;
            RefillMarket;
          end;
      else
        ScrollList(Line, Top, 20, TransferCount);
      end;
    until Done;
  end;
end;

{ 0F98 }
procedure ShowSquad(Club: Word);
var
  Done: Boolean;
  Mode: Byte;
begin
  with Clubs^[Club] do
  begin
    if (ArchiveOpen <> 0) or (ManagerClubs[GameState^.ActiveManager] = Club)
      or (ManagerClubs[GameState^.ActiveManager] = 0) then
      Mode := 0
    else
      Mode := 2;
    repeat
      ShowSkills(Squad, Mode);
      Done := KeyCode = 1;
      if (KeyCode = 2) and (Mode = 2) and (Squad[SkillsLine] <> 0) then
        BuyPlayer(Squad[SkillsLine]);
    until Done;
  end;
end;

{ ---- The scout ---- }

{ 1569 }
procedure UseScout;
var
  I, OwnClub, Top, Player, Unused: Word;
  Done: Boolean;
  Lines: ^TScoutSwitches;
  Unused2: LongInt;

  { 1324 }
  function FitsSearch(Player: Word): Boolean;

    { 1043 }
    function FitsNation: Boolean;
    begin
      with TScoutChoice(GameState^.ScoutSearch[GameState^.ActiveManager]) do
        FitsNation := (Others[7] and (PlayerNations^[Player] = LeagueNation))
          or (Others[8] and (PlayerNations^[Player] <> LeagueNation));
    end;

    { 10B1 }
    function FitsAge: Boolean;
    var
      I: Word;
    begin
      with Players^[Player], TScoutChoice(GameState^.ScoutSearch[GameState^.ActiveManager]) do
      begin
        FitsAge := False;
        for I := 1 to 7 do
          if Ages[I] and (Age >= AgeLimits[I]) and (AgeLimits[I + 1] > Age) then
          begin
            FitsAge := True;
            Exit;
          end;
      end;
    end;

    { 113B }
    function FitsHardness: Boolean;
    begin
      with TScoutChoice(GameState^.ScoutSearch[GameState^.ActiveManager]) do
        FitsHardness := (Others[1] and (Hardness(Player) < 9)) or (Others[2] and (Hardness(Player) >= 9));
    end;

    { 119D }
    function FitsConfidence: Boolean;
    begin
      with PlayerRecords^[Player], TScoutChoice(GameState^.ScoutSearch[GameState^.ActiveManager]) do
        FitsConfidence := (Others[3] and (Confidence < 17)) or (Others[4] and (Confidence >= 17));
    end;

    { 1207 }
    function FitsFitness: Boolean;
    begin
      with PlayerRecords^[Player], TScoutChoice(GameState^.ScoutSearch[GameState^.ActiveManager]) do
        FitsFitness := (Others[5] and ((Energy = 0) or (Fitness < 9))) or (Others[6] and (Fitness >= 9));
    end;

    { 1278 }
    function FitsPrice: Boolean;
    var
      I: Word;
    begin
      with Players^[Player], TScoutChoice(GameState^.ScoutSearch[GameState^.ActiveManager]) do
      begin
        FitsPrice := False;
        for I := 1 to 9 do
          if Prices[I] and (PriceOf(Player) >= PriceLimits[I]) and (PriceLimits[I + 1] > PriceOf(Player)) then
          begin
            FitsPrice := True;
            Exit;
          end;
      end;
    end;

  begin
    with Players^[Player], TScoutChoice(GameState^.ScoutSearch[GameState^.ActiveManager]) do
      FitsSearch := (Club <> OwnClub) and Positions[OwnPosition] and FitsNation and FitsAge and FitsHardness
        and FitsConfidence and FitsFitness and FitsPrice;
  end;

  { 13BD }
  procedure SearchPlayers;
  var
    I, J: Word;
  begin
    TransferCount := 0;
    Top := 1;
    ScoutLine := 1;
    for J := 1 to ClubCount do
      if ClubOrder[J] <> OwnClub then
        for I := 1 to 20 do
          with Clubs^[ClubOrder[J]] do
            if Squad[I] <> 0 then
              if FitsSearch(Squad[I]) then
                AddToList(Squad[I]);
    if ManagerClubs[ManagerBeside[GameState^.ActiveManager]] <> 0 then
      with GameState^ do
        for I := 1 to 20 do
          if SecondSquad[ManagerBeside[ActiveManager], I] <> 0 then
            if FitsSearch(SecondSquad[ManagerBeside[ActiveManager], I]) then
              AddToList(SecondSquad[ManagerBeside[ActiveManager], I]);
  end;

begin
  with GameState^, TScoutChoice(ScoutSearch[ActiveManager]) do
  begin
    OwnClub := ManagerClubs[ActiveManager];
    if (OwnClub = 0) or ReportIf(Clubs^[OwnClub].Staff[Scout] = 0, 'You don''t have a scout') then
      Exit;
    Done := False;
    Lines := @ScoutSearch[ActiveManager];
    repeat
      ScoutLine := 29;
      Lines^[ScoutLine] := False;
      DrawScreen(EscapeExitsLine, WorkPage);
      repeat
        DrawScreen(ScoutScreen, WorkPage);
        for I := 0 to 13 do
          DrawTextIn(PositionColours[I], PositionNames[I], ScoutRows[I + 9], ScoutColumns[I + 9] + 1, WorkPage);
        for I := 1 to 8 do
          DrawTextIn(ScoutColours[Ord(Others[I])], Chr(ScoutMarks[Ord(Others[I])]), ScoutRows[I + 29], 78, WorkPage);
        for I := 0 to 13 do
          DrawTextIn(ScoutColours[Ord(Positions[I])], Chr(ScoutMarks[Ord(Positions[I])]), ScoutRows[I + 9], 49, WorkPage);
        for I := 1 to 8 do
          DrawTextIn(ScoutColours[Ord(Prices[I])], Chr(ScoutMarks[Ord(Prices[I])]), ScoutRows[I], 26, WorkPage);
        for I := 1 to 6 do
          DrawTextIn(ScoutColours[Ord(Ages[I])], Chr(ScoutMarks[Ord(Ages[I])]), ScoutRows[I + 22], 61, WorkPage);
        Highlight(ScoutRows[ScoutLine], ScoutColumns[ScoutLine], ScoutWidths[ScoutLine]);
        VisiblePage^ := WorkPage^;
        ReadKey;
        if KeyCode = 7 then
          ScoutLine := ScoutLeft[ScoutLine]
        else if KeyCode = 8 then
          ScoutLine := ScoutRight[ScoutLine]
        else if KeyCode = 1 then
          Exit
        else
          StepByteRound(ScoutLine, 37);
        if KeyCode = 2 then
        begin
          Lines^[ScoutLine] := not Lines^[ScoutLine];
          if ScoutLine in [30..37] then
            if Integer(Lines^[ScoutLine - Byte(Odd(ScoutLine))]) = 0 then   { of a pair one stays on }
              Lines^[ScoutLine + DownUp[not Odd(ScoutLine)]] := True;
        end;
      until Lines^[29];
      SearchPlayers;
      if not ReportIf(TransferCount = 0, 'There are no players fitting these conditions') then
        repeat
          ShowList(Top, ScoutLine, 2, Done);
          if KeyCode <> 2 then
            ScrollList(ScoutLine, Top, 20, TransferCount)
          else if TransferCount > 0 then
          begin
            Player := TransferList[ScoutLine + Top - 1];
            BuyPlayer(Player);
            if Players^[Player].Club = ManagerClubs[GameState^.ActiveManager] then
              SearchPlayers;
          end;
        until Done;
    until False;
  end;
end;

{ ---- Statistics ---- }

{ 1D7A }
procedure ShowStatistics;
var
  Division: Byte;
  First: Word;

  { 19B7 }
  procedure DrawLeagueStatistics;
  var
    I, First: Word;
    BestClubs, BestValues: array[1..8] of Word;
    Level: ShortInt;

    { 198E }
    procedure KeepBest(Club, Row, Value: Word);
    begin
      BestClubs[Row] := Club;
      BestValues[Row] := Value;
    end;

  begin
    First := (Division - 1) * 16 + 1;
    FillBytes(BestValues, SizeOf(BestValues), 0);
    FillBytes(BestClubs, SizeOf(BestClubs), 0);
    BestValues[2] := 255;
    BestValues[3] := 255;
    for I := First to First + 15 do
      with LeagueTable^[ClubOrder[I]] do
      begin
        if GoalsFor > BestValues[1] then
          KeepBest(ClubOrder[I], 1, GoalsFor);
        if GoalsFor < BestValues[2] then
          KeepBest(ClubOrder[I], 2, GoalsFor);
        if GoalsAgainst < BestValues[3] then
          KeepBest(ClubOrder[I], 3, GoalsAgainst);
        if GoalsAgainst > BestValues[4] then
          KeepBest(ClubOrder[I], 4, GoalsAgainst);
        if HomeWins > BestValues[5] then
          KeepBest(ClubOrder[I], 5, HomeWins);
        if HomeLosses > BestValues[6] then
          KeepBest(ClubOrder[I], 6, HomeLosses);
        if AwayWins > BestValues[7] then
          KeepBest(ClubOrder[I], 7, AwayWins);
        if AwayLosses > BestValues[8] then
          KeepBest(ClubOrder[I], 8, AwayLosses);
      end;
    for I := 1 to 8 do
      if BestClubs[I] <> 0 then
      begin
        DrawClubName(BestClubs[I], I + 5, 62);
        DrawRight(NumberString(BestValues[I]), I + 5, 80, WorkPage);
      end;
    Level := Division - 1;
    for I := 1 to 4 do
      with GameState^ do
        if FormClubs[Level, I] <> 0 then
        begin
          DrawClubName(FormClubs[Level, I], I + 16, 62);
          DrawRight(NumberString(FormGames[Level, I]), I + 16, 80, WorkPage);
        end;
  end;

  { 1C5B }
  procedure DrawTopScorers(Level: ShortInt);
  var
    I, Player: Word;
  begin
    for I := 1 to 20 do
    begin
      Player := TopScorers[Level, I];
      DrawTextIn(PositionColours[Players^[Player].Position], Chr(PositionLetters[Players^[Player].Position]), I + 3, 4,
        WorkPage);
      DrawText(PlayerName(Player), I + 3, 6, WorkPage);
      DrawRight(NumberString(PlayerRecords^[Player].SeasonGoals), I + 3, 36, WorkPage);
      DrawClubName(Players^[Player].Club, I + 3, 18);
    end;
  end;

begin
  with GameState^ do
  begin
    if ReportIf(Week < 9, 'Not available until after league match #4') then
      Exit;
    ShowHangOn;
    First := 1;
    for Division := 1 to 5 do
      FindTopScorers(First);
    Division := 1;
    if ManagerClubs[ActiveManager] <> 0 then
      Division := Byte(Clubs^[ManagerClubs[ActiveManager]].Division) + 1;
    repeat
      DrawScreen(StatisticsScreen, WorkPage);
      DrawScreen(EscapeExitsLine, WorkPage);
      DrawTextIn(DivisionColours[ShortInt(Division - 1)], DivisionNames[ShortInt(Division - 1)], 1, 41, WorkPage);
      DrawTopScorers(Division - 1);
      DrawLeagueStatistics;
      VisiblePage^ := WorkPage^;
      ReadKey;
      if KeyCode = 2 then
        KeyCode := 6
      else if KeyCode in [14..15] then
        KeyCode := 5;
      StepByteRound(Division, 5);
    until KeyCode = 1;
  end;
end;

{ ---- Divisions, ranks and ratings ---- }

{ 2142 }
procedure SetDivisions;
type
  TMoves = array[0..6, 1..6] of Byte;
var
  Promoted, Relegated: TMoves;
  PromotedCounts, RelegatedCounts: array[0..6] of Byte;

  { 1EAA }
  procedure SetDivision(First, Last: Word; Level: ShortInt);
  var
    I, NextPlace: Word;
    Old: ShortInt;
  begin
    NextPlace := 1;
    for I := First to Last do
      with Clubs^[ClubOrder[I]] do
      begin
        Old := Division;
        if (Level = 5) and not InLeagueNation(ClubOrder[I]) then
          Division := 6
        else
          Division := Level;
        if Division < 5 then
          Place := NextPlace
        else
          Place := 0;
        Inc(NextPlace);
        if (GameState^.Season <> 1) and (Old <> Division) then
          if Old > Division then
          begin
            Inc(PromotedCounts[Division]);
            Promoted[Division, PromotedCounts[Division]] := ClubOrder[I];
          end
          else
          begin
            Inc(RelegatedCounts[Old]);
            Relegated[Old, RelegatedCounts[Old]] := ClubOrder[I];
          end;
      end;
  end;

  { 1FF2 }
  procedure ShowMoves(var Moves: TMoves; var Screen);
  var
    Level, Kept: ShortInt;
    I, Row: Word;
  begin
    repeat
      DrawScreen(Screen, WorkPage);
      DrawScreen(PressAnyKeyLabel, WorkPage);
      for Level := 0 to 4 do
      begin
        Row := MoveRows[Ord(Level >= 3)];
        DrawTextIn(DivisionColours[Level], DivisionNames[Level], Row - 1, MoveColumns[Level], WorkPage);
        for I := 1 to 6 do
          if Moves[Level, I] <> 0 then
            with Clubs^[Moves[Level, I]] do
            begin
              Inc(Row);
              Kept := Division;
              Division := Level;             { DrawClubName takes its colour }
              DrawClubName(Moves[Level, I], Row, MoveColumns[Level]);
              Division := Kept;
            end;
      end;
      VisiblePage^ := WorkPage^;
      ReadPageKey;
    until KeyCode <> 13;
  end;

begin
  FillBytes(Promoted, SizeOf(Promoted), 0);
  FillBytes(Relegated, SizeOf(Relegated), 0);
  FillBytes(PromotedCounts, SizeOf(PromotedCounts), 0);
  FillBytes(RelegatedCounts, SizeOf(RelegatedCounts), 0);
  SetDivision(1, 16, 0);
  SetDivision(17, 32, 1);
  SetDivision(33, 48, 2);
  SetDivision(49, 64, 3);
  SetDivision(65, 80, 4);
  SetDivision(81, 96, 5);
  SetDivision(97, 176, 6);
  if GameState^.Season = 1 then
    Exit;
  ShowMoves(Promoted, PromotedScreen);
  ShowMoves(Relegated, RelegatedScreen);
end;

{ 22CE }
procedure RankClubs;
var
  I: Word;

  { 21F0 }
  procedure SortByRating(First, Last: Word);
  var
    I, J, Kept, Middle: Word;
  begin
    I := First;
    J := Last;
    Middle := Clubs^[ClubOrder[(First + Last) shr 1]].Rating;
    repeat
      while Clubs^[ClubOrder[I]].Rating > Middle do
        Inc(I);
      while Clubs^[ClubOrder[J]].Rating < Middle do
        Dec(J);
      if I <= J then
      begin
        Kept := ClubOrder[I];
        ClubOrder[I] := ClubOrder[J];
        ClubOrder[J] := Kept;
        Inc(I);
        Dec(J);
      end;
    until I > J;
    if First < J then
      SortByRating(First, J);
    if I < Last then
      SortByRating(I, Last);
  end;

begin
  MoveBytes(ClubOrder, Entrants, ClubCount);
  SortByRating(1, ClubCount);
  for I := 1 to ClubCount do
    with Clubs^[ClubOrder[I]] do
      Rank := I;
  SwapBytes(Entrants, ClubOrder, ClubCount);
end;

{ 232F }
procedure StepSupport;
var
  I: Word;
begin
  for I := 1 to ClubCount do
    with Clubs^[ClubOrder[I]] do
      if GameState^.Season <> 1 then
        Support[ClubOrder[I]] := (Support[ClubOrder[I]] * 3 + 3 + (SupportBase[Division] - Rank)) shr 2;
end;

{ 23B9. To manager, when he is the better. }
procedure PromoteAssistant(Club: Word);
begin
  with Clubs^[Club] do
  begin
    if IsManaged(Club) or (Staff[1] = 0) or (Staff[0] = 0)
      or (World.Staff^[Staff[1]].Ability <= World.Staff^[Staff[0]].Ability) then
      Exit;
    SwapBytes(StaffInitials^[Staff[1]], StaffInitials^[Staff[0]], 1);
    SwapBytes(StaffNames^[Staff[1]], StaffNames^[Staff[0]], SizeOf(TStaffName));
    SwapBytes(World.Staff^[Staff[1]], World.Staff^[Staff[0]], SizeOf(TStaff));
    SwapBytes(StaffNations^[Staff[1]], StaffNations^[Staff[0]], 1);
    World.Staff^[Staff[0]].Kind := 0;
    World.Staff^[Staff[1]].Kind := 1;
  end;
end;

{ 24E4 }
procedure ReviewStaff;
var
  I: Word;
  Old: Integer;
begin
  for I := 1 to ClubCount do
    PromoteAssistant(ClubOrder[I]);
  for I := 1 to ClubCount do
    if Clubs^[I].Staff[Chairman] <> 0 then
      with World.Staff^[Clubs^[I].Staff[Chairman]], Clubs^[I] do
      begin
        Old := Ability;
        Ability := Max(1, (Old * 3 + 3 + (177 - Rank)) div 4 + Integer(RandomNumber(32)) - Integer(RandomNumber(32)));
      end;
end;

{ 25FD }
procedure RateClubs;
var
  I: Word;

  { 25BC }
  procedure AddRating(Club, Points: Word);
  begin
    if Clubs^[Club].Rating + Points > 255 then
      Clubs^[Club].Rating := 255
    else
      Inc(Clubs^[Club].Rating, Points);
  end;

begin
  for I := 1 to 16 do
    if InLeagueNation(ClubOrder[I]) then
      AddRating(ClubOrder[I], 129 - I + RatingSteps[RandomNumber(15)] shr 1)
    else
      AddRating(ClubOrder[I], 129 - I + RatingSteps[RandomNumber(15)]);
  for I := 17 to 80 do
    if Chr(I) in RaisedPlaces then
      AddRating(ClubOrder[I], 129 - I - 6)
    else if Chr(I) in LoweredPlaces then
      AddRating(ClubOrder[I], 129 - I + 6)
    else
      AddRating(ClubOrder[I], 129 - I);
  for I := 81 to 96 do
    if InLeagueNation(ClubOrder[I]) then
      AddRating(ClubOrder[I], 129 - I)
    else
      AddRating(ClubOrder[I], NationRating(ClubNations^[ClubOrder[I]]) + RatingSteps[RandomNumber(15)]);
  for I := 97 to ClubCount do
    AddRating(ClubOrder[I], NationRating(ClubNations^[ClubOrder[I]]) + RatingSteps[RandomNumber(15)]);
  RankClubs;
  for I := 1 to ClubCount do
    Clubs^[I].Rating := 0;
end;

{ ---- A season begins ---- }

{ 27E1 }
procedure StartAtClub(Manager: Word);
var
  I: Word;
begin
  with Clubs^[ManagerClubs[Manager]] do
    for I := 1 to 20 do
      if Squad[I] <> 0 then
        with PlayerRecords^[Squad[I]] do
          Confidence := Max(Confidence div 2, 1);
  FillBytes(Managers^[Manager], SizeOf(TManager), 0);
  Managers^[Manager].Funds := StartingFunds(ManagerClubs[Manager]);
  with GameState^.Targets[Manager] do
  begin
    Week := GameState^.Week + 1;
    Weeks := 0;
    Value := ClubTarget(ManagerClubs[Manager]);
  end;
end;

{ 28E1 }
function StaffColour(Number: Word): Word;
begin
  with World.Staff^[Number] do
    if Club = 0 then
      StaffColour := 7
    else
      StaffColour := ClubColour(Club);
end;

{ 291E }
procedure SackManager(Manager: Word);
var
  Club: Word;
begin
  with GameState^ do
  begin
    DrawScreen(YouAreSackedScreen, WorkPage);
    DrawScreen(PressAnyKeyLine, WorkPage);
    VisiblePage^ := WorkPage^;
    ReadKey;
    Club := ManagerClubs[Manager];
    DrawTextIn(StaffColour(ManagerStaff[Manager]), StaffNames^[ManagerStaff[Manager]], 1, 1, WorkPage);
    Clubs^[Club].Marked := 0;
    LeaveClub(Manager);
    ManagerClubs[Manager] := 0;
    PromoteAssistant(Club);
  end;
end;

{ 29CE. The rating that is halved belongs to the wrong number: that of a club, read far behind ManagerClubs. }
procedure JudgeManager(Manager: Word);
begin
  if not GameState^.Options[1] then
    Exit;
  if ManagerClubs[Manager] = 0 then
    Exit;
  with GameState^.Targets[Manager] do
    if Weeks < 20 then
      Inc(Weeks)
    else if GameState^.Week = Week then
      Value := ClubTarget(ManagerClubs[Manager])
    else if GameState^.Week = WeekCount then
      if (Value > Integer(ClubTarget(ManagerClubs[Manager])) + 5) and (Clubs^[ManagerClubs[Manager]].Place > 3) then
      begin
        SackManager(Manager);
        with World.Staff^[ManagerClubs[GameState^.ManagerStaff[Manager]]] do
          Ability := Ability shr 1 + 1;
      end;
end;

{ 2AB4 }
procedure ShowSuccess;
var
  I, Unused, Unused2: Word;
begin
  for I := 1 to GameState^.ManagerCount do
    if ManagerClubs[I] <> 0 then
      with Clubs^[ManagerClubs[I]] do
        if Division > 4 then
          SackManager(I)
        else
          ShowHonours(I, 0);
end;

{ 2B18. Three clubs of its nation for each club, by which FreePlayer finds the names of new players. }
procedure ChooseFeeders;
var
  ByNation: array[1..20, 1..128] of Byte;
  Own: array[1..100] of Byte;
  Counts: array[1..128] of Byte;
  I, J: Word;
begin
  FillBytes(ByNation, SizeOf(ByNation), 0);
  FillBytes(Counts, SizeOf(Counts), 0);
  for I := 1 to ClubCount do
  begin
    with Clubs^[I] do
      FillBytes(Feeders, 3, 0);
    Inc(Counts[ClubNations^[I]]);
    if InLeagueNation(I) then
      Own[Counts[ClubNations^[I]]] := I
    else
      ByNation[Counts[ClubNations^[I]], ClubNations^[I]] := I;
  end;
  for I := 1 to ClubCount do
    with Clubs^[I] do
      if InLeagueNation(I) then
        for J := 1 to 3 do
          Feeders[J] := Own[RandomNumber(Counts[ClubNations^[I]])]
      else
        for J := 1 to 3 do
          Feeders[J] := ByNation[RandomNumber(Counts[ClubNations^[I]]), ClubNations^[I]];
end;

{ 2CD1 }
procedure StartSeason;
var
  I: Word;
begin
  GameState^.Week := 0;
  Inc(GameState^.Season);
  if GameState^.Season <> 1 then
    RecordSeason
  else
    Randomize;
  StartFixtures;
  if GameState^.Season <> 1 then
    StartNewOrder;
  SetUpLeague;
  SetDivisions;
  if GameState^.Season <> 1 then
    ShowSuccess;
  if GameState^.Season = 1 then
    SetUpPlayers
  else
    AgePlayers;
  DrawDomesticCup(8, 3);
  DrawDomesticCup(23, 4);
  for I := 1 to ClubCount do
    with Clubs^[ClubOrder[I]] do
      EuropeanCup := 10;
  StepSupport;
  if GameState^.Season <> 1 then
  begin
    GrowGrounds;
    ReviewStaff;
  end;
  ChooseFeeders;
end;

{ ---- Staff ---- }

{ 2D98 }
function SigningCost(Number: Word): LongInt;
begin
  with World.Staff^[Number] do
    if Club = 0 then
      SigningCost := 0
    else
      SigningCost := StaffSalary(Number) * 58;
end;

{ 2DDA }
procedure ReleaseStaff(Number, ClubNo: Word);
begin
  if Number = 0 then
    Exit;
  with World.Staff^[Number] do
  begin
    LastClub := Club;
    Club := 0;
    Clubs^[ClubNo].Staff[Kind] := 0;
  end;
end;

{ 2E1C }
procedure EngageStaff(Number, ClubNo: Word);
begin
  with World.Staff^[Number] do
  begin
    if Club <> 0 then
      LastClub := Club;
    Club := ClubNo;
    Clubs^[ClubNo].Staff[Kind] := Number;
  end;
end;

{ 2E68 }
function FindFreeStaff(Kind: ShortInt): Word;
var
  Number: Word;
begin
  with GameState^ do
  begin
    Number := FirstStaff[Kind] + Integer(RandomNumber(199)) - 1;
    while (World.Staff^[Number].Club <> 0) or (Number = ManagerStaff[1]) or (Number = ManagerStaff[2]) do
    begin
      Inc(Number);
      if FirstStaff[Kind] + 199 < Number then
        Number := FirstStaff[Kind];
    end;
    FindFreeStaff := Number;
  end;
end;

{ 3524 }
procedure ShowNewStaff;
var
  Place: Word;
  Done: Boolean;

  { 2EFA. By the rank of their clubs, then those without one. }
  procedure FillStaffList;
  var
    I: Word;
  begin
    ShowHangOn;
    TransferCount := 0;
    FillBytes(Entrants, ClubCount, 0);
    for I := 1 to ClubCount do
      Entrants[Clubs^[I].Rank] := I;
    for I := 1 to ClubCount do
      with Clubs^[Entrants[I]] do
        if Staff[StaffKind] <> 0 then
          AddToList(Staff[StaffKind]);
    for I := StaffBefore[StaffKind] + 1 to StaffBefore[StaffKind] + 200 do
      if World.Staff^[I].Club = 0 then
        AddToList(I);
  end;

  { 2FF3 }
  procedure DrawStaff(Number: Word);
  begin
    with World.Staff^[Number] do
    begin
      TextColour := StaffColour(Number);
      DrawStaffRight(Number, 5, 75);
      DrawRight(NationNames[StaffNations^[Number]], 7, 75, WorkPage);
      DrawStaffRating(Number, 9, 75);
      if Club = 0 then
        DrawRight('Unemployed', 11, 75, WorkPage)
      else
        DrawClubRight(Club, 11, 75);
      if LastClub = 0 then
        DrawRight('None', 13, 75, WorkPage)
      else
        DrawClubRight(LastClub, 13, 75);
      TextColour := 112;
      DrawMoney(StaffSalary(Number), 15, 76);
      DrawMoney(SigningCost(Number), 17, 76);
    end;
  end;

  { 311D }
  procedure HireStaff(Number: Word);
  var
    Old: Word;
  begin
    with GameState^ do
    begin
      if ReportIf((World.Staff^[Number].LastClub = ManagerClubs[ActiveManager]) or ((World.Staff^[Number].Club <> 0)
        and (Strength(World.Staff^[Number].Club) > Strength(ManagerClubs[ActiveManager]))),
        StaffNames^[Number] + ' is not interested in joining you')
        or not Confirm(StaffNames^[Number] + ' agrees to join you. Okay') then
        Exit;
      Inc(Managers^[ActiveManager].Contracts, SigningCost(Number));
      Old := World.Staff^[Number].Club;
      with Clubs^[ManagerClubs[ActiveManager]] do
        if Staff[World.Staff^[Number].Kind] <> 0 then
          ReleaseStaff(Staff[World.Staff^[Number].Kind], ManagerClubs[ActiveManager]);
      EngageStaff(Number, ManagerClubs[ActiveManager]);
      if Old <> 0 then
        EngageStaff(FindFreeStaff(World.Staff^[Number].Kind), Old);
    end;
  end;

  { 32DE }
  procedure SackStaff(Number: Word);
  begin
    with GameState^ do
      if Confirm('Sack ' + StaffNames^[Number]) then
        ReleaseStaff(Number, ManagerClubs[ActiveManager]);
  end;

  { 3332 }
  function NextStaffKind: ShortInt;
  begin
    if StaffKind < 3 then
      NextStaffKind := Succ(StaffKind)
    else
      NextStaffKind := 1;
  end;

  { 3352 }
  function PreviousStaffKind: ShortInt;
  begin
    if StaffKind > 1 then
      PreviousStaffKind := Pred(StaffKind)
    else
      PreviousStaffKind := 3;
  end;

  { 3377 }
  procedure DrawStaffList;
  var
    I, Row: Word;
  begin
    DrawScreen(StaffListScreen, WorkPage);
    Row := 4;
    for I := StaffTop to StaffTop + 19 do
    begin
      DrawTextIn(StaffColour(TransferList[I]), Chr(StaffInitials^[TransferList[I]]), Row, 11, WorkPage);
      DrawText(StaffNames^[TransferList[I]], Row, 13, WorkPage);
      Inc(Row);
    end;
    Highlight(StaffLine + 3, 10, 14);
    Place := StaffLine + StaffTop - 1;
    if World.Staff^[TransferList[Place]].Club = ManagerClubs[GameState^.ActiveManager] then
      DrawTextIn(11, 'SACK', 23, 44, WorkPage);
    DrawTextIn(StaffColour(TransferList[Place]), StaffNames^[TransferList[Place]], 23, 49, WorkPage);
    DrawTextIn(7, StaffGroupTitles[NextStaffKind], 21, 43, WorkPage);
    DrawText(StaffGroupTitles[PreviousStaffKind], 22, 43, WorkPage);
    DrawTextIn(112, StaffGroupTitles[StaffKind], 2, 61, WorkPage);
    ShowMoreMarks(StaffLine + StaffTop - 1, 1, 200, 24, 11);
  end;

begin
  FillStaffList;
  repeat
    DrawStaffList;
    DrawStaff(TransferList[Place]);
    DrawScreen(EscapeExitsLine, WorkPage);
    VisiblePage^ := WorkPage^;
    ReadKey;
    Done := KeyCode = 1;
    case KeyCode of
      8, 13:
        begin
          KeyCode := 6;
          StepByteRound(Byte(StaffKind), 3);
          FillStaffList;
        end;
      7, 14, 15:
        begin
          KeyCode := 5;
          StepByteRound(Byte(StaffKind), 3);
          FillStaffList;
        end;
      2:
        if World.Staff^[TransferList[Place]].Club = ManagerClubs[GameState^.ActiveManager] then
          SackStaff(TransferList[Place])
        else
          HireStaff(TransferList[Place]);
    else
      ScrollList(StaffLine, StaffTop, 20, 200);
    end;
  until Done;
end;

{ ---- Managers ---- }

{ 3622 }
function FindEmployer(Manager: Word): Word;
var
  Place, First: Word;
begin
  FindEmployer := 0;
  Place := RandomNumber(80);
  First := Place;
  repeat
    if WouldEmploy(GameState^.ManagerStaff[Manager], ClubOrder[Place]) then
    begin
      FindEmployer := ClubOrder[Place];
      Exit;
    end;
    if Place < 80 then
      Inc(Place)
    else
      Place := 1;
  until First = Place;
end;

{ 368A }
procedure LeaveClub(Manager: Word);
begin
  LeaveSquad(Manager);
  ReleaseStaff(GameState^.ManagerStaff[Manager], ManagerClubs[Manager]);
  EngageStaff(FindFreeStaff(0), ManagerClubs[Manager]);
end;

{ 37A6 }
procedure SwapStaffAmongClubs;
var
  ClubA, ClubB, Unused, Unused2: Word;
  Group, Kind: ShortInt;

  { 36E5 }
  procedure SwapStaff(Kind: ShortInt; NumberA, NumberB: Word);
  var
    Managed: Boolean;
  begin
    Managed := IsManaged(ClubB);
    if Managed then
      ShowMessage(ClubNames^[ClubB] + ': your assistant has joined ' + ClubNames^[ClubA]);
    ReleaseStaff(NumberA, ClubA);
    ReleaseStaff(NumberB, ClubB);
    EngageStaff(NumberB, ClubA);
    if not Managed then
      EngageStaff(FindFreeStaff(Kind), ClubB);
    PromoteAssistant(ClubA);
    if not Managed then
      PromoteAssistant(ClubB);
  end;

begin
  for Group := 1 to 3 do
    for Kind := 0 to 1 do
    begin
      ClubA := ClubOrder[StaffSwapPlaces[Group] + (RandomNumber(8) + 8)];
      ClubB := ClubOrder[StaffSwapPlaces[Group] + (RandomNumber(8) + 16)];
      with Clubs^[ClubA] do
        if (World.Staff^[Staff[Kind]].Ability < World.Staff^[Clubs^[ClubB].Staff[Kind]].Ability) and not IsManaged(ClubA)
          and (not IsManaged(ClubB) or (Kind = 1)) then
          SwapStaff(Kind, Staff[Kind], Clubs^[ClubB].Staff[Kind]);
    end;
end;

{ 38C0 }
procedure TakeJob(Manager, ClubNo: Word);
var
  Old: Word;
begin
  with GameState^ do
  begin
    Old := ManagerClubs[Manager];
    if Old <> 0 then
      LeaveClub(Manager);
    ReleaseStaff(Clubs^[ClubNo].Staff[0], ClubNo);
    EngageStaff(ManagerStaff[Manager], ClubNo);
    ManagerClubs[Manager] := ClubNo;
    if Old <> 0 then
      PromoteAssistant(Old);
    StartAtClub(Manager);
  end;
end;

{ 3A66 }
procedure OfferJobs;
var
  I: Word;

  { 3930 }
  procedure DrawJobScreen(Manager: Word; var Screen; Column: Word);
  var
    Unused: Word;
  begin
    with GameState^ do
    begin
      DrawScreen(Screen, WorkPage);
      TextColour := 15;
      DrawStaffName(ManagerStaff[Manager], 25, 4);
      DrawClubName(JobOffers[Manager], 25, Column + 4);
      if @Screen = @JobOfferLine then
      begin
        TextColour := ClubColour(JobOffers[Manager]) + 128;
        DrawStaffName(Clubs^[JobOffers[Manager]].Staff[Chairman], 25, 19);
      end;
      VisiblePage^ := WorkPage^;
    end;
  end;

  { 39F7 }
  procedure TellAboutJob(Manager: Word);
  begin
    DrawJobScreen(Manager, JobOfferLine, 48);
    WaitForKey([Chr(KeyEscape)]);
  end;

  { 3A21 }
  function AskAboutJob(Manager: Word): Boolean;
  begin
    DrawJobScreen(Manager, JoinQuestionLine, 35);
    repeat
      ReadKey;
    until UpCase(Chr(KeyCode)) in ['N', 'Y'];
    AskAboutJob := UpCase(Chr(KeyCode)) = 'Y';
  end;

begin
  with GameState^ do
    for I := 1 to ManagerCount do
      if JobOffers[I] <> 0 then
      begin
        if AskAboutJob(I) then
          TakeJob(I, JobOffers[I]);
        JobOffers[I] := 0;
      end
      else if (Week < 55) and (((ManagerClubs[I] = 0) and OneIn(5))
        or ((Week > 6) and OneIn(176 - World.Staff^[ManagerStaff[I]].Ability + 32))) then
      begin
        JobOffers[I] := FindEmployer(I);
        if JobOffers[I] <> 0 then
          TellAboutJob(I);
      end;
end;

{ ---- A new game ---- }

{ 3CB1 }
procedure CreateStaff;
var
  First: Word;
  Kind: ShortInt;

  { 3B5C. Two hundred of each kind, the first 176 with a club. }
  procedure CreateStaffKind(First: Word; NewKind: ShortInt);
  var
    I, ClubNo: Word;
  begin
    ClubNo := 1;
    for I := First to First + 199 do
      with World.Staff^[I] do
      begin
        Kind := NewKind;
        if ClubNo <= ClubCount then
          Club := ClubNo
        else
          Club := 0;
        if Club <> 0 then
          Clubs^[Club].Staff[Kind] := I;
        if Club = 0 then
          Ability := RandomNumber(44)
        else
        begin
          if Kind = 1 then
            Ability := Max(1, 177 - Clubs^[Club].Rank + -32 + Integer(RandomNumber(32)) - Integer(RandomNumber(32)))
          else
            Ability := Max(1, 177 - Clubs^[Club].Rank + Integer(RandomNumber(32)) - Integer(RandomNumber(32)));
          if Ability > 176 then
            Ability := 176;
        end;
        Inc(ClubNo);
      end;
  end;

begin
  First := 1;
  Kind := 0;
  repeat
    CreateStaffKind(First, Kind);
    Inc(First, 200);
    Inc(Kind);
  until First > 1000;
end;

{ 3CDA }
procedure SetUpNewGame;
var
  I: Word;
begin
  ManagerClubs[1] := 0;
  ManagerClubs[2] := 0;
  GameState^.ActiveManager := 1;
  GameState^.MatchDelay := 7;
  for I := 17 to 20 do
    with Clubs^[ClubOrder[I]] do
      EuropeanCup := FirstEuropeanCups[I];
  for I := 1 to ClubCount do
    with Clubs^[ClubOrder[I]] do
      Tactics := FormationTactics[ClubFormations[ClubOrder[I]]];
  with GameState^, TScoutChoice(ScoutSearch[1]) do
  begin
    FillBytes(Others, SizeOf(Others), 1);
    Ages[3] := True;
    Ages[4] := True;
    Positions[13] := True;
    Prices[5] := True;
    GameState^.ScoutSearch[2] := GameState^.ScoutSearch[1];
  end;
  RateClubs;
  CreateStaff;
  StartSeason;
end;

{ ---- Results and tables ---- }

{ 3DD9 }
procedure DrawLeagueWeek(Week, First: Word);
var
  I, Row: Word;
begin
  DrawScreen(LeagueResultsScreen, WorkPage);
  DrawTextIn(14, WeekLabels[Week], 3, 10, WorkPage);
  with Clubs^[Entrants[First]] do
    DrawTextIn(DivisionColours[Division], DivisionNames[Division], 5, 21, WorkPage);
  Row := 4;
  for I := First to First + 7 do
    with Fixtures^[Entrants[I]][Week] do
      if (Kind = 0) and (Venue and $F = 1) then
      begin
        Inc(Row, 2);
        DrawGame(Entrants[I], Week, Row, 38);
      end;
end;

{ 3EE3 }
procedure ShowLeagueResults(Week: Word; Once: Boolean);
var
  Division: Byte;
begin
  if ReportIf(WeekKinds[Week] <> 0, 'No league results to see') then
    Exit;
  PrepareResults(Week);
  if ManagerClubs[GameState^.ActiveManager] = 0 then
    Division := 1
  else
    Division := Byte(Clubs^[ManagerClubs[GameState^.ActiveManager]].Division) + 1;
  if Once then
    DrawScreen(PressAnyKeyLine, WorkPage)
  else
    DrawScreen(LeagueResultsKeysLine, WorkPage);
  repeat
    DrawLeagueWeek(Week, DivisionFirst[Division]);
    VisiblePage^ := WorkPage^;
    ReadPageKey;
    StepByteRound(Division, 5);
  until (KeyCode = 1) or (Once and (KeyCode <> 13));
end;

{ 41EC }
procedure SortGroups;
var
  I, First: Word;

  { 3FC3 }
  procedure SortGroup(First, Last: Word);
  var
    I, J, Kept, Middle: Word;
  begin
    I := First;
    J := Last;
    Middle := GroupTables^[GroupOrder[(First + Last) shr 1]].Points;
    repeat
      while GroupTables^[GroupOrder[I]].Points > Middle do
        Inc(I);
      while GroupTables^[GroupOrder[J]].Points < Middle do
        Dec(J);
      if I <= J then
      begin
        Kept := GroupOrder[I];
        GroupOrder[I] := GroupOrder[J];
        GroupOrder[J] := Kept;
        Inc(I);
        Dec(J);
      end;
    until I > J;
    if First < J then
      SortGroup(First, J);
    if I < Last then
      SortGroup(I, Last);
  end;

  { 40A1. By goal difference, then by goals. }
  procedure SortGroupTies(First, Last: Word);
  var
    I, J: Word;
  begin
    for I := First + 1 to Last do
      for J := Last downto I do
        with GroupTables^[GroupOrder[J - 1]] do
          if GroupTables^[GroupOrder[J]].Points = Points then
            if (ShortInt(GoalsFor - GoalsAgainst)
              < ShortInt(GroupTables^[GroupOrder[J]].GoalsFor - GroupTables^[GroupOrder[J]].GoalsAgainst))
              or ((ShortInt(GoalsFor - GoalsAgainst)
              = ShortInt(GroupTables^[GroupOrder[J]].GoalsFor - GroupTables^[GroupOrder[J]].GoalsAgainst))
              and (GroupTables^[GroupOrder[J]].GoalsFor > GoalsFor)) then
              SwapBytes(GroupOrder[J], GroupOrder[J - 1], 1);
  end;

begin
  First := 1;
  for I := 1 to 2 do
  begin
    SortGroup(First, First + 3);
    SortGroupTies(First, First + 3);
    Inc(First, 4);
  end;
end;

{ 4450 }
procedure SortTables;
var
  I, Level, First, NextPlace: Word;

  { 4227 }
  procedure SortTable(First, Last: Word);
  var
    I, J, Kept, Middle: Word;
  begin
    I := First;
    J := Last;
    Middle := LeagueTable^[ClubOrder[(First + Last) shr 1]].Points;
    repeat
      while LeagueTable^[ClubOrder[I]].Points > Middle do
        Inc(I);
      while LeagueTable^[ClubOrder[J]].Points < Middle do
        Dec(J);
      if I <= J then
      begin
        Kept := ClubOrder[I];
        ClubOrder[I] := ClubOrder[J];
        ClubOrder[J] := Kept;
        Inc(I);
        Dec(J);
      end;
    until I > J;
    if First < J then
      SortTable(First, J);
    if I < Last then
      SortTable(I, Last);
  end;

  { 4305 }
  procedure SortTableTies(First, Last: Word);
  var
    I, J: Word;
  begin
    for I := First + 1 to Last do
      for J := Last downto I do
        with LeagueTable^[ClubOrder[J - 1]] do
          if LeagueTable^[ClubOrder[J]].Points = Points then
            if (ShortInt(GoalsFor - GoalsAgainst)
              < ShortInt(LeagueTable^[ClubOrder[J]].GoalsFor - LeagueTable^[ClubOrder[J]].GoalsAgainst))
              or ((ShortInt(GoalsFor - GoalsAgainst)
              = ShortInt(LeagueTable^[ClubOrder[J]].GoalsFor - LeagueTable^[ClubOrder[J]].GoalsAgainst))
              and (LeagueTable^[ClubOrder[J]].GoalsFor > GoalsFor)) then
              SwapBytes(ClubOrder[J], ClubOrder[J - 1], 1);
  end;

begin
  First := 1;
  for Level := 1 to 5 do
  begin
    SortTable(First, First + 15);
    SortTableTies(First, First + 15);
    NextPlace := 0;
    for I := First to First + 15 do
      with Clubs^[ClubOrder[I]] do
      begin
        Inc(NextPlace);
        Place := NextPlace;
      end;
    Inc(First, 16);
  end;
end;

{ 44D1 }
procedure DrawTableRow(var Row: TTableRow; Club, Line: Word);
begin
  with Row do
  begin
    DrawClubName(Club, Line, 7);
    DrawRight(NumberString(Played), Line, 26, WorkPage);
    DrawRight(NumberString(HomeWins), Line, 31, WorkPage);
    DrawRight(NumberString(HomeDraws), Line, 36, WorkPage);
    DrawRight(NumberString(HomeLosses), Line, 41, WorkPage);
    DrawRight(NumberString(AwayWins), Line, 46, WorkPage);
    DrawRight(NumberString(AwayDraws), Line, 51, WorkPage);
    DrawRight(NumberString(AwayLosses), Line, 56, WorkPage);
    DrawRight(NumberString(GoalsFor), Line, 62, WorkPage);
    DrawRight(NumberString(GoalsAgainst), Line, 68, WorkPage);
    DrawRight(NumberString(Points), Line, 74, WorkPage);
  end;
end;

{ 467A }
procedure DrawTable(First: Word);
var
  Row, I: Word;
begin
  DrawScreen(LeagueTableScreen, WorkPage);
  Row := 4;
  with Clubs^[ClubOrder[First]] do
    DrawTextIn(DivisionColours[Division], DivisionNames[Division], Row - 2, 7, WorkPage);
  for I := First to First + 15 do
  begin
    DrawTableRow(LeagueTable^[ClubOrder[I]], ClubOrder[I], Row);
    Inc(Row);
  end;
  VisiblePage^ := WorkPage^;
end;

{ 4743 }
procedure ShowLeagueTables(Browse: Boolean);
var
  Division: Byte;
begin
  with GameState^ do
  begin
    if ManagerClubs[ActiveManager] = 0 then
      Division := 1
    else
      Division := Byte(Clubs^[ManagerClubs[ActiveManager]].Division) + 1;
    if Browse then
      DrawScreen(LeagueTablesKeysLine, WorkPage)
    else
      DrawScreen(PressAnyKeyLine, WorkPage);
    repeat
      DrawTable((Division - 1) * 16 + 1);
      ReadPageKey;
      if (KeyCode <> 13) and not Browse then
        KeyCode := 1
      else
        StepByteRound(Division, 5);
    until KeyCode = 1;
  end;
end;

{ 487C }
procedure ShowGroupTables(Wait: Boolean);

  { 47EE }
  procedure DrawGroupTable(First: Word);
  var
    I, Row: Word;
  begin
    Row := GroupTableRows[Ord(First = 1)];
    if GroupClubs[1] <> 0 then
      for I := First to First + 3 do
        with GroupTables^[GroupOrder[I]] do
        begin
          DrawTableRow(GroupTables^[GroupOrder[I]], GroupClubs[GroupOrder[I]], Row);
          Inc(Row);
        end;
  end;

begin
  repeat
    DrawScreen(GroupTablesScreen, WorkPage);
    DrawGroupTable(1);
    DrawGroupTable(5);
    if Wait then
      DrawScreen(PressAnyKeyLine, WorkPage);
    VisiblePage^ := WorkPage^;
    if not Wait then
      Exit;
    ReadPageKey;
  until KeyCode <> 13;
end;

{ 48DB }
procedure ShowCupResults;
var
  Page: Byte;
begin
  with GameState^ do
  begin
    Page := 1;
    DrawScreen(CupResultsKeysLine, WorkPage);
    repeat
      if Page = 11 then
        ShowGroupTables(False)
      else if not Odd(Page) then
        ShowCup(CupPageCups[Page], False)
      else if Page <= 3 then
        ShowWeekGames(FirstRoundWeeks[Ord(Page = 3)], CupPageCups[Page], False)
      else
        ShowTwoWeeks(CupPageCups[Page], False);
      ReadPageKey;
      case UpCase(Chr(KeyCode)) of
        'L': Page := 1;
        'F': Page := 3;
        'U': Page := 5;
        'C': Page := 7;
        'E': Page := 9;
      end;
      StepByteRound(Page, 11);
      while CupPageWeeks[Page] > Week do
        if KeyCode in [10, 12] then
          Page := 1
        else
          StepByteRound(Page, 11);
    until KeyCode = 1;
  end;
end;

{ 49EE }
procedure DrawClubList(First: Word);
var
  I, Row: Word;
begin
  DrawScreen(ClubListScreen, WorkPage);
  Row := 5;
  with Clubs^[ClubOrder[First]] do
    DrawTextIn(DivisionColours[Division], DivisionNames[Division], Row - 2, 3, WorkPage);
  for I := First to First + 15 do
  begin
    DrawClubName(ClubOrder[I], Row, 3);
    Inc(Row);
  end;
end;

{ ---- The week ---- }

{ 4CD8 }
procedure PlayWeek;
var
  I, Unused: Word;

  { 4A8F }
  procedure DrawEuropeanRound(Week: Word; Champions: Boolean);
  begin
    if Champions then
      DrawEuropeanCup(Week, 6);
    DrawEuropeanCup(Week, 7);
    DrawEuropeanCup(Week, 8);
    if Week in [10..22] then
      ArrangeFriendlies(Week);
  end;

  { 4ACD }
  procedure ShowWeekResults;
  var
    Cup: Byte;
    I: Word;
  begin
    with GameState^ do
    begin
      if WeekKinds[Week] = 0 then
      begin
        SortTables;
        for I := 1 to ManagerCount do
          if ManagerClubs[I] <> 0 then
          begin
            ActiveManager := I;
            if (I = 1) or (Clubs^[ManagerClubs[1]].Division <> Clubs^[ManagerClubs[2]].Division) then
            begin
              ShowLeagueResults(Week, True);
              ShowLeagueTables(False);
            end;
          end;
      end
      else if IsGroupWeek(Week) then
        SortGroups;
      if WeekKinds[Week] = 3 then
      begin
        if Week < 14 then
          ShowWeekGames(Week, 3, True)
        else
          ShowCup(3, True);
      end
      else if WeekKinds[Week] = 4 then
      begin
        if Week < 29 then
          ShowWeekGames(Week, 4, True)
        else
          ShowCup(4, True);
      end
      else if WeekKinds[Week] = 5 then
        if Week < 20 then
          for Cup := 6 to 8 do
            ShowTwoWeeks(Cup, True)
        else if Week = 57 then
          ShowCup(6, True)
        else
          for Cup := 6 to 8 do
            if (Cup <> 7) or (Week <= 48) then
            begin
              ShowCup(Cup, True);
              if (Cup = 6) and IsGroupWeek(Week) then
                ShowGroupTables(True);
            end;
    end;
  end;

begin
  with GameState^ do
  begin
    ShowHangOn;
    ActiveManager := 1;
    Inc(Week);
    if WeekKinds[Week] = 0 then
    begin
      FillBytes(FormClubs, SizeOf(FormClubs), 0);
      FillBytes(FormGames, SizeOf(FormGames), 0);
    end;
    PlayGames(Week);
    ShowWeekResults;
    if (WeekKinds[Week] in [3..4]) and (Week <> 37) and (Week <> 51) then
      DrawDomesticCup(NextCupWeek(Week), WeekKinds[Week])
    else if Week = 12 then
      DrawEuropeanRound(20, True)
    else if Week = 22 then
      DrawEuropeanRound(27, True)
    else if Week = 33 then
      DrawEuropeanRound(39, False)
    else if Week = 43 then
      DrawEuropeanRound(48, False)
    else if Week = 53 then
      DrawEuropeanCup(57, 6);
    CloseWeek;
    for I := 1 to 2 do
      StepSecondSquad(I);
    RecoverIdleClubs;
    ListForSale;
    SellListed;
    for I := 1 to 2 do
      if IsOverdrawn(I) then
        SettleDebt(I);
    if Week mod 6 = 0 then
      EverySixthWeek;
    if Week = WeekCount then
    begin
      if Confirm('Do you want to save ' + 'the full seasonal information') then
        SaveSeason;
      for I := 1 to 2 do
        JudgeManager(I);
      RateClubs;
      StartSeason;
    end
    else
      for I := 1 to 2 do
        JudgeManager(I);
    OfferJobs;
    if Week in [9, 18, 25, 31, 37, 43, 48, 53, 57] then
    begin
      EveryNinthWeek;
      if (Week > 9) and (Week < 48) then
        SwapStaffAmongClubs;
    end;
    ActiveManager := 1;
    { The clubs whose next game stands out: the managers' own and all in a final. }
    for I := 1 to ClubCount do
      Clubs^[I].Marked := Ord((ManagerClubs[1] = I) or (ManagerClubs[2] = I)
        or ((Fixtures^[I][Week + 1].Kind in [3..4, 6]) and (Week + 1 in [37, 51, 57])));
  end;
end;

end.
