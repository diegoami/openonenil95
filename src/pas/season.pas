{ The season: the whole of original unit 01EE, as Pascal.

  The week the main menu plays, the start of a season, league and group tables, the transfer market and the
  scout, staff, sackings and job offers, ratings and ranks of the clubs. The rules of matchaux.pas and
  helpers.pas hold: behaviour, widths, random draws and visible order are the original's, names describe the
  code, addresses are the original's. }
unit Season;
{$mode fpc}
{$calling pascal}
{$F+,Q-,R-,S-,B-}
interface

procedure ShowTransferMarket;
procedure ShowSquad(Club: Word);
procedure UseScout;
procedure ShowStatistics;
procedure SetDivisions;
procedure StartAtClub(Manager: Word);
procedure ShowNewStaff;
procedure LeaveClub(Manager: Word);
procedure TakeJob(Manager, Club: Word);
procedure SetUpNewGame;
procedure ShowLeagueResults(Week: Word; Once: Boolean);
procedure ShowLeagueTables(Browse: Boolean);
procedure ShowCupResults;
procedure DrawClubList(First: Word);
procedure PlayWeek;

implementation

uses
  GameData, GameVars, RunTime, Studio, Helpers, MatchAux, Finance, Compet, MatchDay;

const
  Listed = 2;                        { TPlayerRecord.ContractStatus }
  LastWeek = 58;

  Manager_ = 0;                      { TStaff.Kind }
  Assistant = 1;
  Chairman = 4;

type
  TFlags = array[0..ClubCount] of Byte;
  { Up to six clubs by division. }
  TMoves = array[0..6, 1..6] of Byte;

{ A long question in src/gen/TEXTS.asm, see config/texts.tsv: whether to keep the finished season as a file. }
procedure SaveSeasonText; external name 'SaveSeasonText';

procedure ShowWorkPage;
begin
  VisiblePage^ := WorkPage^;
end;

function ActiveClub: Word;
begin
  ActiveClub := ManagerClubs[GameState^.ActiveManager];
end;

function ClubAt(Place: Word): PClub;
begin
  ClubAt := @Clubs^[ClubOrder[Place]];
end;

function SquadOf(Club: Word): PSquad;
begin
  SquadOf := @Clubs^[Club].Squad;
end;

{ The place of a kind of staff at a club. }
function PostAt(Club: Word; Kind: ShortInt): PWord;
var
  C: PClub;
begin
  C := @Clubs^[Club];
  PostAt := @C^.Staff[Kind];
end;

function ReserveSquad(Manager: Word): PSquad;
begin
  ReserveSquad := @GameState^.SecondSquad[Manager];
end;

{ The first division shown to the active manager: his own, or the first. }
function StartDivision: Byte;
begin
  if ActiveClub = 0 then
    StartDivision := 1
  else
    StartDivision := Byte(Clubs^[ActiveClub].Division + 1);
end;

{ ---- Contracts, and who is for sale in a week ---- }

{ 01B2. Each listed player comes into the list every other week. }
procedure ListForSale;
var
  I, J, Club, Player: Word;
  Computer: TFlags;
  Squad: PSquad;
  R: ^TPlayerRecord;

  { The player's week: odd and even ones take turns. }
  function HasTurn(Player: Word): Boolean;
  begin
    HasTurn := Odd(Players^[Player].Nature) = Odd(GameState^.Week);
  end;

  { 0000 }
  procedure StepContracts(var Squad: TSquad);
  var
    I, Player, Best: Word;
    P: ^TPlayer;
    R: ^TPlayerRecord;
  begin
    for I := 1 to 20 do
    begin
      Player := Squad[I];
      if Player = 0 then
        Continue;
      R := @PlayerRecords^[Player];
      P := @Players^[Player];
      if R^.ContractStatus = Listed then
        if HasTurn(Player) then
        begin
          Best := MenOfTheMatch[Ord(P^.Club <> ManagerClubs[1]) + 1];
          if Player <> Best then
            if R^.Energy > 0 then
              AddToList(Player);
        end;
      if R^.ContractWeeks > 0 then
      begin
        Dec(R^.ContractWeeks);
        if R^.ContractWeeks = 10 then
        begin
          if AskAboutPlayer(ContractEndingScreen, OfferContractLine, Player) then
            MakeContract(Player, 0);
        end
        else if R^.ContractWeeks = 0 then
        begin
          if P^.Age < 18 then
            if not OfferTrialContract(Player) then
            begin
              DropPlayer(Squad, I);
              Dec(Clubs^[ActiveClub].SquadCount);
              Continue;
            end;
          if P^.Age > 17 then
            if not MakeContract(Player, 0) then
              R^.ContractStatus := Listed;
        end;
      end;
    end;
  end;

begin
  FillBytes(Computer, SizeOf(Computer), 1);
  Computer[ManagerClubs[1]] := 0;
  Computer[ManagerClubs[2]] := 0;
  TransferCount := 0;
  for I := 1 to GameState^.ManagerCount do
    if ManagerClubs[I] <> 0 then
    begin
      GameState^.ActiveManager := Byte(I);
      if MenOfTheMatch[I] <> 0 then
        AddToList(MenOfTheMatch[I]);
      StepContracts(SquadOf(ManagerClubs[I])^);
      StepContracts(ReserveSquad(I)^);
    end;
  for I := 1 to ClubCount do
  begin
    Club := ClubOrder[I];
    if Computer[Club] = 0 then
      Continue;
    Squad := SquadOf(Club);
    for J := 1 to 20 do
    begin
      Player := Squad^[J];
      if Player = 0 then
        Continue;
      R := @PlayerRecords^[Player];
      if R^.ContractStatus = Listed then
        if R^.Energy > 0 then
          if HasTurn(Player) then
            AddToList(Player);
      if R^.ContractWeeks > 0 then
      begin
        Dec(R^.ContractWeeks);
        if R^.ContractWeeks = 0 then
          if OneIn(Clubs^[Club].SquadCount) or IsTooGood(Player, Club) then
            R^.ContractStatus := Listed
          else
            SetContract(Player);
      end;
    end;
  end;
end;

{ ---- The transfer market ---- }

{ 03BD, inside 0572: quicksort of TransferList[Low..High] by position. }
procedure SortList(Low, High: Word);
var
  I, J, Player: Word;
  Middle: Byte;
begin
  I := Low;
  J := High;
  Middle := Players^[TransferList[Word(Low + High) shr 1]].OwnPosition;
  repeat
    while Players^[TransferList[I]].OwnPosition < Middle do
      Inc(I);
    while Players^[TransferList[J]].OwnPosition > Middle do
      Dec(J);
    if I <= J then
    begin
      Player := TransferList[I];
      TransferList[I] := TransferList[J];
      TransferList[J] := Player;
      Inc(I);
      Dec(J);
    end;
  until I > J;
  if Low < J then
    SortList(Low, J);
  if I < High then
    SortList(I, High);
end;

{ 0572. The players for sale of the league's clubs or of the foreign ones: listed, or without a contract. }
procedure FillMarket(Domestic: Byte);
var
  I, Club: Word;
  C: PClub;

  { 04A4 }
  procedure AddSquad(var Squad: TSquad);
  var
    I, Club, Player: Word;
    R: ^TPlayerRecord;
  begin
    Club := ActiveClub;
    for I := 1 to 20 do
    begin
      Player := Squad[I];
      if Player <> 0 then
        if Players^[Player].Club <> Club then
          if Players^[Player].Age > 17 then
          begin
            R := @PlayerRecords^[Player];
            if (R^.ContractStatus = Listed) or (R^.ContractWeeks = 0) then
              AddToList(Player);
          end;
    end;
  end;

begin
  TransferCount := 0;
  TransferList[1] := 0;
  for I := 1 to ClubCount do
  begin
    C := ClubAt(I);
    if Ord((C^.Division >= 1) and (C^.Division <= 5)) = Domestic then
    begin
      Club := ClubOrder[I];
      AddSquad(C^.Squad);
      if Club = ManagerClubs[1] then
        AddSquad(ReserveSquad(1)^)
      else if Club = ManagerClubs[2] then
        AddSquad(ReserveSquad(2)^);
    end;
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

{ 06A2. A computer club below its number of players keeps him. }
function RefusesToJoin(Player: Word): Boolean;
var
  Club: Word;
begin
  Club := Players^[Player].Club;
  RefusesToJoin := not IsManaged(Club) and (Clubs^[Club].SquadCount < SquadLimits[Clubs^[Club].Division]);
end;

{ 070C. The better the player for the club, the more he costs. }
function RaisedPrice(Player, Club: Word): LongInt;
var
  P: ^TPlayer;
  Skill: Byte;
  Raised: Integer;
begin
  P := @Players^[Player];
  Skill := P^.Skill;
  Raised := P^.Skill;
  Raised := Raised + P^.Skill - Strength(Club) - 80;
  P^.Skill := Byte(Min(255, Raised));
  P^.Skill := SkillGuess(Player);
  RaisedPrice := PriceOf(Player);
  P^.Skill := Skill;
end;

{ 0B1F. The keys 5 to 12 change the offer by the steps of OfferSteps. }
procedure MakeOffer(Player: Word);
var
  P: ^TPlayer;
  Offer, Price: LongInt;
  Skill: Byte;
  Done: Boolean;

  { 07CC. A manager's player: the other manager decides. Else the price does. }
  function TryToBuy: Boolean;
  var
    Bought: Boolean;
    Other, Seller, Buyer, Slot: Word;
    P: ^TPlayer;
    Club: PClub;
    S: string;
  begin
    P := @Players^[Player];
    Other := OtherManager[GameState^.ActiveManager];
    if P^.Club = ManagerClubs[Other] then
    begin
      S := 'Do you accept, ' + StaffNames^[GameState^.ManagerStaff[Other]];
      Bought := Confirm(S);
    end
    else
    begin
      Bought := Offer >= Price;
      Other := 0;
    end;
    if not Bought then
      DrawScreen(BidRefusedLine, WorkPage)
    else
    begin
      Bought := MakeContract(Player, Offer);
      Done := True;
    end;
    if Bought then
    begin
      Seller := P^.Club;
      CheckRecords(Player, P^.Club, 1, GameState^.ActiveManager, P^.Club);
      Inc(Managers^[GameState^.ActiveManager].PlayersBought, Offer);
      ManagerBlocks^[GameState^.ActiveManager, 1].Price := Offer;
      if Other <> 0 then
      begin
        Inc(Managers^[Other].PlayersSold, Offer);
        AddTransfer(Player, ManagerClubs[Other], Other, ManagerClubs[GameState^.ActiveManager]);
        ManagerBlocks^[Other, 1].Price := Offer;
      end;
      Buyer := ActiveClub;
      Slot := FreeSlot(SquadOf(Buyer)^);
      if Slot > 0 then
        SignPlayer(Player, Buyer, Slot, SquadOf(Buyer)^)
      else
      begin
        Slot := FreeSlot(ReserveSquad(GameState^.ActiveManager)^);
        SignPlayer(Player, Buyer, Slot, ReserveSquad(GameState^.ActiveManager)^);
      end;
      if Other = 0 then
        RemovePlayer(Player, Seller)
      else
      begin
        Club := @Clubs^[ManagerClubs[Other]];
        Slot := SquadSlot(Player, Club^);
        if Slot <> 0 then
          Club^.Squad[Slot] := 0
        else
        begin
          { The original looks in the buyer's own second squad, where he has just been entered at best. }
          Buyer := GameState^.ActiveManager;
          Slot := SquadSlot(Player, PClub(ReserveSquad(Buyer))^);
          GameState^.SecondSquad[Buyer][Slot] := 0;
        end;
        Dec(Club^.SquadCount);
      end;
    end;
    TryToBuy := Bought;
  end;

begin
  P := @Players^[Player];
  if P^.Skill - 80 < Strength(ActiveClub) then
  begin
    Skill := P^.Skill;
    P^.Skill := SkillGuess(Player);
    Price := PriceOf(Player);
    P^.Skill := Skill;
  end
  else
    Price := RaisedPrice(Player, ActiveClub);
  RaisePrice(Player, Price);
  Offer := PriceOf(Player);
  OtherPlayerView := 0;
  DrawPlayerPanel(Player);
  DrawScreen(BlankBottomLine, WorkPage);
  Done := False;
  repeat
    repeat
      if Done then
        Exit;
      DrawScreen(BidScreen, WorkPage);
      DrawScreen(GiveUpBidLine, WorkPage);
      TextColour := $70;
      DrawMoney(Offer, 12, 76);
      ShowWorkPage;
      ReadKey;
      if KeyCode = KeyEscape then
        Exit;
      case KeyCode of
        KeyUp..KeyPageDown:
          begin
            DrawScreen(BlankBottomLine, WorkPage);
            Inc(Offer, OfferSteps[KeyCode]);
            if Offer > 99999999 then
              Offer := 99999999
            else if Offer < 0 then
              Offer := 0;
          end;
        KeyInsert:
          begin
            OtherPlayerView := Ord(OtherPlayerView = 0);
            DrawPlayerPanel(Player);
          end;
      end;
    until KeyCode = KeyEnter;
    if IsMoneyRefused(GameState^.ActiveManager, Offer) then
      Continue;
    if TryToBuy then
      Exit;
  until False;
end;

{ 0D49 }
procedure BuyPlayer(Player: Word);
var
  S: string;
begin
  if IsSquadFull(GameState^.ActiveManager) then
    Exit;
  if ReportIf(HasEnoughPlayers(GameState^.ActiveManager), 'Your chairman thinks you have enough players') then
    Exit;
  Surname(S, Player);
  S := S + ' doesn''t want to join you';
  if ReportIf(RefusesToJoin(Player), S) then
    Exit;
  MakeOffer(Player);
end;

{ 0DB2 }
procedure ShowList(Top, Line, Scope: Word; var Done: Boolean);
var
  Entry: Word;
begin
  DrawList(Top, Scope);
  Entry := Word(Top + Line - 1);
  ShowMoreMarks(Entry, 1, TransferCount, 24, 60);
  Highlight(Line + 3, 59, 14);
  if TransferCount = 0 then
    DrawPlayerPanel(0)
  else
    DrawPlayerPanel(TransferList[Entry]);
  DrawScreen(TransferMarketKeysLine, WorkPage);
  if Scope = 2 then
  begin
    DrawScreen(NoLeaguesKeyLabel, WorkPage);
    DrawScreen(NoTransfersTitle, WorkPage);
  end;
  ShowWorkPage;
  ReadKey;
  Done := KeyCode = KeyEscape;
  if KeyCode = KeyInsert then
    OtherPlayerView := Ord(OtherPlayerView = 0);
end;

{ 0EA4. Left and Right change between the league's clubs and the foreign ones. }
procedure ShowTransferMarket; [public, alias: 'ShowTransferMarket'];
var
  Top, Entry: Word;
  Line, Scope: Byte;
  Done: Boolean;
  Division: ShortInt;

  { 0E7D }
  procedure RefillMarket;
  begin
    Top := 1;
    Line := 1;
    ShowHangOn;
    FillMarket(Scope);
  end;

begin
  if ActiveClub = 0 then
    Exit;
  Division := Clubs^[ActiveClub].Division;
  Scope := Ord((Division >= 1) and (Division <= 4));
  RefillMarket;
  repeat
    Entry := Word(Line + Top - 1);
    ShowList(Top, Line, Scope, Done);
    if KeyCode = KeyEnter then
    begin
      if TransferCount > 0 then
      begin
        BuyPlayer(TransferList[Entry]);
        if Players^[TransferList[Entry]].Club = ActiveClub then
          RefillMarket;
      end;
    end
    else if (KeyCode = KeyLeft) or (KeyCode = KeyRight) then
    begin
      Scope := Scope xor 1;
      RefillMarket;
    end
    else
      ScrollList(Line, Top, 20, TransferCount);
  until Done;
end;

{ 0F98. A manager can buy from the squad of another club. }
procedure ShowSquad(Club: Word); [public, alias: 'ShowSquad'];
var
  Mode: Word;
  Done: Boolean;
  Player: Word;
begin
  if (ArchiveOpen = 0) and (ActiveClub <> Club) and (ActiveClub <> 0) then
    Mode := 2
  else
    Mode := 0;
  repeat
    ShowSkills(Clubs^[Club], Byte(Mode));
    Done := KeyCode = KeyEscape;
    if KeyCode = KeyEnter then
      if Mode = 2 then
      begin
        Player := SquadOf(Club)^[SkillsLine];
        if Player <> 0 then
          BuyPlayer(Player);
      end;
  until Done;
end;

{ ---- The scout ---- }

{ 1569 }
procedure UseScout; [public, alias: 'UseScout'];
var
  Lines: ^TScoutLines;
  I, Club, Top, Player: Word;
  Done: Boolean;

  { 1324. A player fits when each group of switches has one that he fits. }
  function FitsSearch(Player: Word): Boolean;
  var
    P: ^TPlayer;
    R: ^TPlayerRecord;

    { 1043 }
    function FitsNation: Boolean;
    begin
      FitsNation := ((Lines^[36] <> 0) and (PlayerNations^[Player] = LeagueNation))
        or ((Lines^[37] <> 0) and (PlayerNations^[Player] <> LeagueNation));
    end;

    { 10B1. The seventh turn asks the search switch, which is on, about ages from 255 up. }
    function FitsAge: Boolean;
    var
      I: Word;
    begin
      FitsAge := False;
      for I := 1 to 7 do
        if Lines^[22 + I] <> 0 then
          if (P^.Age >= AgeLimits[I]) and (P^.Age < AgeLimits[I + 1]) then
          begin
            FitsAge := True;
            Exit;
          end;
    end;

    { 113B }
    function FitsHardness: Boolean;
    begin
      FitsHardness := ((Lines^[30] <> 0) and (Hardness(Player) < 9))
        or ((Lines^[31] <> 0) and (Hardness(Player) >= 9));
    end;

    { 119D }
    function FitsConfidence: Boolean;
    begin
      FitsConfidence := ((Lines^[32] <> 0) and (R^.Confidence < 17)) or ((Lines^[33] <> 0) and (R^.Confidence >= 17));
    end;

    { 1207 }
    function FitsFitness: Boolean;
    begin
      FitsFitness := ((Lines^[34] <> 0) and ((R^.Energy = 0) or (R^.Fitness < 9)))
        or ((Lines^[35] <> 0) and (R^.Fitness >= 9));
    end;

    { 1278. The ninth turn asks the first position switch about prices no player has. }
    function FitsPrice: Boolean;
    var
      I: Word;
      Price: LongInt;
    begin
      FitsPrice := False;
      Price := PriceOf(Player);
      for I := 1 to 9 do
        if Lines^[I] <> 0 then
          if (Price >= PriceLimits[I]) and (Price < PriceLimits[I + 1]) then
          begin
            FitsPrice := True;
            Exit;
          end;
    end;

  begin
    P := @Players^[Player];
    R := @PlayerRecords^[Player];
    FitsSearch := (P^.Club <> Club) and (Lines^[9 + P^.OwnPosition] <> 0) and FitsNation and FitsAge and FitsHardness
      and FitsConfidence and FitsFitness and FitsPrice;
  end;

  { 13BD. The own squad is left out, the other manager's second squad looked through at the end. }
  procedure SearchPlayers;
  var
    I, J, Other, Player: Word;
    Squad: PSquad;
  begin
    TransferCount := 0;
    Top := 1;
    ScoutLine := 1;
    for J := 1 to ClubCount do
    begin
      if ClubOrder[J] = Club then
        Continue;
      Squad := SquadOf(ClubOrder[J]);
      for I := 1 to 20 do
      begin
        Player := Squad^[I];
        if Player <> 0 then
          if FitsSearch(Player) then
            AddToList(Player);
      end;
    end;
    Other := ManagerBeside[GameState^.ActiveManager];
    if ManagerClubs[Other] = 0 then
      Exit;
    Squad := ReserveSquad(Other);
    for I := 1 to 20 do
    begin
      Player := Squad^[I];
      if Player <> 0 then
        if FitsSearch(Player) then
          AddToList(Player);
    end;
  end;

  procedure DrawSwitch(Line: Word; Column: Byte);
  var
    S: string[1];
  begin
    S[0] := #1;
    S[1] := Chr(ScoutMarks[Lines^[Line]]);
    DrawTextIn(ScoutColours[Lines^[Line]], S, ScoutRows[Line], Column, WorkPage);
  end;

begin
  Lines := @GameState^.ScoutSearch[GameState^.ActiveManager];
  Club := ActiveClub;
  if Club = 0 then
    Exit;
  if ReportIf(Clubs^[Club].Staff[3] = 0, 'You don''t have a scout') then
    Exit;
  Done := False;
  repeat
    ScoutLine := 29;
    Lines^[ScoutLine] := 0;
    DrawScreen(EscapeExitsLine, WorkPage);
    repeat
      DrawScreen(ScoutScreen, WorkPage);
      for I := 0 to 13 do
        DrawTextIn(PositionColours[I], PositionNames[I], ScoutRows[I + 9], Byte(ScoutColumns[I + 9] + 1), WorkPage);
      for I := 1 to 8 do
        DrawSwitch(29 + I, 78);
      for I := 0 to 13 do
        DrawSwitch(9 + I, 49);
      for I := 1 to 8 do
        DrawSwitch(I, 26);
      for I := 1 to 6 do
        DrawSwitch(22 + I, 61);
      Highlight(ScoutRows[ScoutLine], ScoutColumns[ScoutLine], ScoutWidths[ScoutLine]);
      ShowWorkPage;
      ReadKey;
      if KeyCode = KeyLeft then
        ScoutLine := ScoutLeft[ScoutLine]
      else if KeyCode = KeyRight then
        ScoutLine := ScoutRight[ScoutLine]
      else if KeyCode = KeyEscape then
        Exit
      else
        StepByteRound(ScoutLine, 37);
      if KeyCode = KeyEnter then
      begin
        I := ScoutLine;
        Lines^[I] := Ord(Lines^[I] = 0);
        { One of a pair stays on: with the upper one off, a key on either switches the other one on. }
        if (I >= 30) and (I <= 37) then
          if Lines^[I - Ord(Odd(I))] = 0 then
            Lines^[I + DownUp[Ord(not Odd(I))]] := 1;
      end;
    until Lines^[29] <> 0;
    SearchPlayers;
    if ReportIf(TransferCount = 0, 'There are no players fitting these conditions') then
      Continue;
    repeat
      ShowList(Top, ScoutLine, 2, Done);
      if KeyCode <> KeyEnter then
        ScrollList(ScoutLine, Top, 20, TransferCount)
      else if TransferCount > 0 then
      begin
        Player := TransferList[Word(ScoutLine + Top - 1)];
        BuyPlayer(Player);
        if Players^[Player].Club = ActiveClub then
          SearchPlayers;
      end;
    until Done;
  until False;
end;

{ ---- Statistics ---- }

{ 1D7A }
procedure ShowStatistics; [public, alias: 'ShowStatistics'];
var
  Page: Byte;
  First: Word;

  procedure DrawNumber(Number: Word; Row, Column: Byte);
  var
    S: string;
  begin
    NumberText(S, Number);
    DrawRight(S, Row, Column, WorkPage);
  end;

  { 1C5B }
  procedure DrawTopScorers(Division: Byte);
  var
    I, Player: Word;
    S: string;
  begin
    for I := 1 to 20 do
    begin
      Player := TopScorers[ShortInt(Division), I];
      S[0] := #1;
      S[1] := Chr(PositionLetters[Players^[Player].Position]);
      DrawTextIn(PositionColours[Players^[Player].Position], S, Byte(I + 3), 4, WorkPage);
      Surname(S, Player);
      DrawText(S, Byte(I + 3), 6, WorkPage);
      DrawNumber(PlayerRecords^[Player].SeasonGoals, Byte(I + 3), 36);
      DrawClubName(Players^[Player].Club, Byte(I + 3), 18);
    end;
  end;

  { 19B7 }
  procedure DrawLeagueStatistics;
  var
    I, Club: Word;
    Best, Value: array[1..8] of Word;
    Row: ^TTableRow;
    Division: ShortInt;

    { 198E }
    procedure KeepBest(Line, Number: Word);
    begin
      Best[Line] := Club;
      Value[Line] := Number;
    end;

  begin
    I := Page * 16 - 15;
    FillBytes(Value, SizeOf(Value), 0);
    FillBytes(Best, SizeOf(Best), 0);
    Value[2] := 255;
    Value[3] := 255;
    for I := I to I + 15 do
    begin
      Club := ClubOrder[I];
      Row := @LeagueTable^[Club];
      if Row^.GoalsFor > Value[1] then
        KeepBest(1, Row^.GoalsFor);
      if Row^.GoalsFor < Value[2] then
        KeepBest(2, Row^.GoalsFor);
      if Row^.GoalsAgainst < Value[3] then
        KeepBest(3, Row^.GoalsAgainst);
      if Row^.GoalsAgainst > Value[4] then
        KeepBest(4, Row^.GoalsAgainst);
      if Row^.HomeWins > Value[5] then
        KeepBest(5, Row^.HomeWins);
      if Row^.HomeLosses > Value[6] then
        KeepBest(6, Row^.HomeLosses);
      if Row^.AwayWins > Value[7] then
        KeepBest(7, Row^.AwayWins);
      if Row^.AwayLosses > Value[8] then
        KeepBest(8, Row^.AwayLosses);
    end;
    for I := 1 to 8 do
      if Best[I] <> 0 then
      begin
        DrawClubName(Best[I], Byte(I + 5), 62);
        DrawNumber(Value[I], Byte(I + 5), 80);
      end;
    Division := ShortInt(Page - 1);
    for I := 1 to 4 do
      if GameState^.FormClubs[Division, I] <> 0 then
      begin
        DrawClubName(GameState^.FormClubs[Division, I], Byte(I + 16), 62);
        DrawNumber(GameState^.FormGames[Division, I], Byte(I + 16), 80);
      end;
  end;

begin
  if ReportIf(GameState^.Week < 9, 'Not available until after league match #4') then
    Exit;
  ShowHangOn;
  First := 1;
  for Page := 1 to 5 do
    FindTopScorers(First);
  Page := StartDivision;
  repeat
    DrawScreen(StatisticsScreen, WorkPage);
    DrawScreen(EscapeExitsLine, WorkPage);
    DrawTextIn(DivisionColours[ShortInt(Page - 1)], DivisionNames[ShortInt(Page - 1)], 1, 41, WorkPage);
    DrawTopScorers(Page - 1);
    DrawLeagueStatistics;
    ShowWorkPage;
    ReadKey;
    if KeyCode = KeyEnter then
      SetKeyCode(KeyDown)
    else if (KeyCode = KeyDelete) or (KeyCode = KeyBackspace) then
      SetKeyCode(KeyUp);
    StepByteRound(Page, 5);
  until KeyCode = KeyEscape;
end;

{ ---- Divisions, ratings and ranks ---- }

{ 2142. Divisions and places from ClubOrder; from the second season on the clubs that moved are shown. }
procedure SetDivisions; [public, alias: 'SetDivisions'];
var
  Promoted, Relegated: TMoves;
  PromotedCount, RelegatedCount: array[0..6] of Byte;

  { 1EAA }
  procedure SetDivision(First, Last: Word; Division: ShortInt);
  var
    I, Place: Word;
    Old: ShortInt;
    C: PClub;
  begin
    Place := 1;
    for I := First to Last do
    begin
      C := ClubAt(I);
      Old := C^.Division;
      if (Division = 5) and not InLeagueNation(ClubOrder[I]) then
        C^.Division := 6
      else
        C^.Division := Division;
      if C^.Division < 5 then
        C^.Place := Byte(Place)
      else
        C^.Place := 0;
      Inc(Place);
      if GameState^.Season <> 1 then
        if Old <> C^.Division then
          if Old > C^.Division then
          begin
            Inc(PromotedCount[C^.Division]);
            Promoted[C^.Division, PromotedCount[C^.Division]] := ClubOrder[I];
          end
          else
          begin
            Inc(RelegatedCount[Old]);
            Relegated[Old, RelegatedCount[Old]] := ClubOrder[I];
          end;
    end;
  end;

  { 1FF2. Each club in the colour of the division it is listed under. }
  procedure ShowMoves(var Moves: TMoves; const Title);
  var
    Division, Old: ShortInt;
    I, Row: Word;
    Club: Byte;
    C: PClub;
  begin
    repeat
      DrawScreen(Title, WorkPage);
      DrawScreen(PressAnyKeyLabel, WorkPage);
      for Division := 0 to 4 do
      begin
        Row := MoveRows[Ord(Division >= 3)];
        DrawTextIn(DivisionColours[Division], DivisionNames[Division], Byte(Row - 1), MoveColumns[Division], WorkPage);
        for I := 1 to 6 do
        begin
          Club := Moves[Division, I];
          if Club <> 0 then
          begin
            C := @Clubs^[Club];
            Inc(Row);
            Old := C^.Division;
            C^.Division := Division;
            DrawClubName(Club, Byte(Row), MoveColumns[Division]);
            C^.Division := Old;
          end;
        end;
      end;
      ShowWorkPage;
      ReadPageKey;
    until KeyCode <> KeyInsert;
  end;

begin
  FillBytes(Promoted, SizeOf(Promoted), 0);
  FillBytes(Relegated, SizeOf(Relegated), 0);
  FillBytes(PromotedCount, 7, 0);
  FillBytes(RelegatedCount, 7, 0);
  SetDivision(1, 16, 0);
  SetDivision(17, 32, 1);
  SetDivision(33, 48, 2);
  SetDivision(49, 64, 3);
  SetDivision(65, 80, 4);
  SetDivision(81, 96, 5);
  SetDivision(97, ClubCount, 6);
  if GameState^.Season = 1 then
    Exit;
  ShowMoves(Promoted, PromotedScreen);
  ShowMoves(Relegated, RelegatedScreen);
end;

{ 21F0, inside 22CE: quicksort of ClubOrder[Low..High], the best rating first. }
procedure SortByRating(Low, High: Word);
var
  I, J: Word;
  Middle, Club: Byte;
begin
  I := Low;
  J := High;
  Middle := ClubAt(Word(Low + High) shr 1)^.Rating;
  repeat
    while ClubAt(I)^.Rating > Middle do
      Inc(I);
    while ClubAt(J)^.Rating < Middle do
      Dec(J);
    if I <= J then
    begin
      Club := ClubOrder[I];
      ClubOrder[I] := ClubOrder[J];
      ClubOrder[J] := Club;
      Inc(I);
      Dec(J);
    end;
  until I > J;
  if Low < J then
    SortByRating(Low, J);
  if I < High then
    SortByRating(I, High);
end;

{ 22CE }
procedure RankClubs;
var
  I: Word;
begin
  MoveBytes(ClubOrder, Entrants, ClubCount);
  SortByRating(1, ClubCount);
  for I := 1 to ClubCount do
    ClubAt(I)^.Rank := Byte(I);
  SwapBytes(Entrants, ClubOrder, ClubCount);
end;

{ 232F. A quarter of the way to what division and rank call for. }
procedure StepSupport;
var
  I, Club, Sum: Word;
  C: PClub;
begin
  for I := 1 to ClubCount do
    if GameState^.Season <> 1 then
    begin
      Club := ClubOrder[I];
      C := ClubAt(I);
      Sum := Word(Support[Club] * 3 + SupportBase[C^.Division] - C^.Rank + 3);
      Support[Club] := Byte(Sum shr 2);
    end;
end;

{ 23B9. The two exchange name and ability; the club keeps the staff numbers. }
procedure PromoteAssistant(Club: Word);
var
  First, Second: Word;
begin
  if IsManaged(Club) then
    Exit;
  First := Clubs^[Club].Staff[Manager_];
  Second := Clubs^[Club].Staff[Assistant];
  if (Second = 0) or (First = 0) then
    Exit;
  if Staff^[Second].Ability <= Staff^[First].Ability then
    Exit;
  SwapBytes(StaffInitials^[Second], StaffInitials^[First], 1);
  SwapBytes(StaffNames^[Second], StaffNames^[First], SizeOf(TStaffName));
  SwapBytes(Staff^[Second], Staff^[First], SizeOf(TStaff));
  SwapBytes(StaffNations^[Second], StaffNations^[First], 1);
  Staff^[First].Kind := Manager_;
  Staff^[Second].Kind := Assistant;
end;

{ 24E4 }
procedure ReviewStaff;
var
  Club, First, Second: Word;
  Ability: Word;
  Sum: Integer;
  S: ^TStaff;
begin
  for Club := 1 to ClubCount do
    PromoteAssistant(ClubOrder[Club]);
  for Club := 1 to ClubCount do
    if Clubs^[Club].Staff[Chairman] <> 0 then
    begin
      S := @Staff^[Clubs^[Club].Staff[Chairman]];
      Ability := S^.Ability;
      Sum := Integer(Ability * 3 + 177 - Clubs^[Club].Rank + 3) div 4;
      First := RandomNumber(32);
      Second := RandomNumber(32);
      S^.Ability := Byte(Max(1, Integer(Sum + Second - First)));
    end;
end;

{ 25FD. Ratings by place in ClubOrder with some luck, then the ranks; the ratings start again from 0. }
procedure RateClubs;
var
  I: Word;

  { 25BC }
  procedure AddRating(Club, Points: Word);
  var
    C: PClub;
  begin
    C := @Clubs^[Club];
    if Word(C^.Rating + Points) > 255 then
      C^.Rating := 255
    else
      C^.Rating := Byte(C^.Rating + Points);
  end;

  procedure AddByNation;
  var
    Base, Nation: Byte;
  begin
    Nation := ClubNations^[ClubOrder[I]];
    Base := NationRating(Nation);
    AddRating(ClubOrder[I], Base + RatingSteps[RandomNumber(15)]);
  end;

begin
  for I := 1 to 16 do
    if InLeagueNation(ClubOrder[I]) then
      AddRating(ClubOrder[I], 129 - I + RatingSteps[RandomNumber(15)] shr 1)
    else
      AddRating(ClubOrder[I], 129 - I + RatingSteps[RandomNumber(15)]);
  for I := 17 to 80 do
    if Chr(I) in TKeys(RaisedPlaces) then
      AddRating(ClubOrder[I], 123 - I)
    else if Chr(I) in TKeys(LoweredPlaces) then
      AddRating(ClubOrder[I], 135 - I)
    else
      AddRating(ClubOrder[I], 129 - I);
  for I := 81 to 96 do
    if InLeagueNation(ClubOrder[I]) then
      AddRating(ClubOrder[I], 129 - I)
    else
      AddByNation;
  for I := 97 to ClubCount do
    AddByNation;
  RankClubs;
  for I := 1 to ClubCount do
    Clubs^[I].Rating := 0;
end;

{ ---- Staff ---- }

{ 28E1 }
function StaffColour(Number: Word): Word;
begin
  if Staff^[Number].Club = 0 then
    StaffColour := 7
  else
    StaffColour := ClubColour(Staff^[Number].Club);
end;

{ 2D98 }
function SigningCost(Number: Word): LongInt;
begin
  if Staff^[Number].Club = 0 then
    SigningCost := 0
  else
    SigningCost := StaffSalary(Number) * 58;
end;

{ 2DDA }
procedure ReleaseStaff(Number, Club: Word);
var
  S: ^TStaff;
begin
  if Number = 0 then
    Exit;
  S := @Staff^[Number];
  S^.LastClub := S^.Club;
  S^.Club := 0;
  PostAt(Club, ShortInt(S^.Kind))^ := 0;
end;

{ 2E1C }
procedure EngageStaff(Number, Club: Word);
var
  S: ^TStaff;
begin
  S := @Staff^[Number];
  if S^.Club <> 0 then
    S^.LastClub := S^.Club;
  S^.Club := Byte(Club);
  PostAt(Club, ShortInt(S^.Kind))^ := Number;
end;

{ 2E68 }
function FindFreeStaff(Kind: Byte): Word;
var
  Number: Word;
begin
  Number := Word(FirstStaff[ShortInt(Kind)] + RandomNumber(199) - 1);
  while (Staff^[Number].Club <> 0) or (Number = GameState^.ManagerStaff[1]) or (Number = GameState^.ManagerStaff[2]) do
  begin
    Inc(Number);
    if Word(FirstStaff[ShortInt(Kind)] + 199) < Number then
      Number := FirstStaff[ShortInt(Kind)];
  end;
  FindFreeStaff := Number;
end;

{ 3524. Assistants, physios and scouts: first those of the clubs by rank, then the unemployed. }
procedure ShowNewStaff; [public, alias: 'ShowNewStaff'];
var
  Entry: Word;
  Done: Boolean;

  { 2EFA }
  procedure FillStaffList;
  var
    I, First, Club: Word;
    C: PClub;
  begin
    ShowHangOn;
    TransferCount := 0;
    FillBytes(Entrants, ClubCount, 0);
    for I := 1 to ClubCount do
      Entrants[Clubs^[I].Rank] := Byte(I);
    for I := 1 to ClubCount do
    begin
      Club := Entrants[I];
      C := @Clubs^[Club];
      if C^.Staff[ShortInt(StaffKind)] <> 0 then
        AddToList(C^.Staff[ShortInt(StaffKind)]);
    end;
    First := StaffBefore[ShortInt(StaffKind)] + 1;
    for I := First to First + 199 do
      if Staff^[I].Club = 0 then
        AddToList(I);
  end;

  { 3332 }
  function NextStaffKind: Byte;
  begin
    if ShortInt(StaffKind) < 3 then
      NextStaffKind := StaffKind + 1
    else
      NextStaffKind := 1;
  end;

  { 3352 }
  function PreviousStaffKind: Byte;
  begin
    if ShortInt(StaffKind) > 1 then
      PreviousStaffKind := StaffKind - 1
    else
      PreviousStaffKind := 3;
  end;

  { 3377 }
  procedure DrawStaffList;
  var
    I, Row, Number: Word;
    S: string[1];
  begin
    DrawScreen(StaffListScreen, WorkPage);
    Row := 4;
    for I := StaffTop to StaffTop + 19 do
    begin
      Number := TransferList[I];
      S[0] := #1;
      S[1] := Chr(StaffInitials^[Number]);
      DrawTextIn(Byte(StaffColour(Number)), S, Byte(Row), 11, WorkPage);
      DrawText(StaffNames^[Number], Byte(Row), 13, WorkPage);
      Inc(Row);
    end;
    Highlight(StaffLine + 3, 10, 14);
    Entry := Word(StaffLine + StaffTop - 1);
    Number := TransferList[Entry];
    if Staff^[Number].Club = ActiveClub then
      DrawTextIn($B, 'SACK', 23, 44, WorkPage);
    DrawTextIn(Byte(StaffColour(Number)), StaffNames^[Number], 23, 49, WorkPage);
    DrawTextIn(7, StaffGroupTitles[NextStaffKind], 21, 43, WorkPage);
    DrawText(StaffGroupTitles[PreviousStaffKind], 22, 43, WorkPage);
    DrawTextIn($70, StaffGroupTitles[ShortInt(StaffKind)], 2, 61, WorkPage);
    ShowMoreMarks(Word(StaffLine + StaffTop - 1), 1, 200, 24, 11);
  end;

  { 2FF3 }
  procedure DrawStaff(Number: Word);
  begin
    TextColour := StaffColour(Number);
    DrawStaffRight(Number, 5, 75);
    DrawRight(NationNames[StaffNations^[Number]], 7, 75, WorkPage);
    DrawStaffRating(Number, 9, 75);
    if Staff^[Number].Club = 0 then
      DrawRight('Unemployed', 11, 75, WorkPage)
    else
      DrawClubRight(Staff^[Number].Club, 11, 75);
    if Staff^[Number].LastClub = 0 then
      DrawRight('None', 13, 75, WorkPage)
    else
      DrawClubRight(Staff^[Number].LastClub, 13, 75);
    TextColour := $70;
    DrawMoney(StaffSalary(Number), 15, 76);
    DrawMoney(SigningCost(Number), 17, 76);
  end;

  { 311D. His old club gets an unemployed one. }
  procedure HireStaff(Number: Word);
  var
    Refuses: Boolean;
    OldClub, Own, Current: Word;
    Kind: ShortInt;
    S: string;
  begin
    Refuses := Staff^[Number].LastClub = ActiveClub;
    if not Refuses then
      if Staff^[Number].Club <> 0 then
        Refuses := Strength(Staff^[Number].Club) > Strength(ActiveClub);
    S := StaffNames^[Number] + ' is not interested in joining you';
    if ReportIf(Refuses, S) then
      Exit;
    S := StaffNames^[Number] + ' agrees to join you. Okay';
    if not Confirm(S) then
      Exit;
    Inc(Managers^[GameState^.ActiveManager].Contracts, SigningCost(Number));
    OldClub := Staff^[Number].Club;
    Own := ActiveClub;
    Kind := ShortInt(Staff^[Number].Kind);
    Current := PostAt(Own, Kind)^;
    if Current <> 0 then
      ReleaseStaff(Current, Own);
    EngageStaff(Number, Own);
    if OldClub <> 0 then
      EngageStaff(FindFreeStaff(Staff^[Number].Kind), OldClub);
  end;

  { 32DE }
  procedure SackStaff(Number: Word);
  var
    S: string;
  begin
    S := 'Sack ' + StaffNames^[Number];
    if Confirm(S) then
      ReleaseStaff(Number, ActiveClub);
  end;

begin
  FillStaffList;
  repeat
    DrawStaffList;
    DrawStaff(TransferList[Entry]);
    DrawScreen(EscapeExitsLine, WorkPage);
    ShowWorkPage;
    ReadKey;
    Done := KeyCode = KeyEscape;
    case KeyCode of
      KeyRight, KeyInsert:
        begin
          SetKeyCode(KeyDown);
          StepByteRound(StaffKind, 3);
          FillStaffList;
        end;
      KeyLeft, KeyDelete, KeyBackspace:
        begin
          SetKeyCode(KeyUp);
          StepByteRound(StaffKind, 3);
          FillStaffList;
        end;
      KeyEnter:
        if Staff^[TransferList[Entry]].Club = ActiveClub then
          SackStaff(TransferList[Entry])
        else
          HireStaff(TransferList[Entry]);
    else
      ScrollList(StaffLine, StaffTop, 20, 200);
    end;
  until Done;
end;

{ 3CB1. Two hundred of each kind, the first 176 with a club. }
procedure CreateStaff;
var
  First: Word;
  Kind: Byte;

  { 3B5C }
  procedure CreateStaffKind(First: Word; Kind: Byte);
  var
    I, Club: Word;
    S: ^TStaff;

    function RandomAbility(Base: Word): Byte;
    var
      Less, More: Word;
    begin
      Less := RandomNumber(32);
      More := RandomNumber(32);
      RandomAbility := Byte(Max(1, Integer(Base - Clubs^[S^.Club].Rank + More - Less)));
    end;

  begin
    Club := 1;
    for I := First to First + 199 do
    begin
      S := @Staff^[I];
      S^.Kind := Kind;
      if Club <= ClubCount then
        S^.Club := Byte(Club)
      else
        S^.Club := 0;
      if S^.Club <> 0 then
        PostAt(S^.Club, ShortInt(Kind))^ := I;
      if S^.Club = 0 then
        S^.Ability := Byte(RandomNumber(44))
      else
      begin
        if S^.Kind = Assistant then
          S^.Ability := RandomAbility(145)
        else
          S^.Ability := RandomAbility(177);
        if S^.Ability > 176 then
          S^.Ability := 176;
      end;
      Inc(Club);
    end;
  end;

begin
  First := 1;
  Kind := 0;
  repeat
    CreateStaffKind(First, Kind);
    Inc(First, 200);
    Inc(Kind);
  until First > StaffCount;
end;

{ 37A6. Six times a club of the better half of a division may take manager or assistant of one of the worse half. }
procedure SwapStaffAmongClubs;
var
  Better, Worse, First, Second: Word;
  Division, Kind: ShortInt;

  { 36E5 }
  procedure SwapStaff(Kind: Byte; Old, New: Word);
  var
    Managed: Boolean;
    S: string;
  begin
    Managed := IsManaged(Worse);
    if Managed then
    begin
      S := ClubNames^[Worse] + ': your assistant has joined ' + ClubNames^[Better];
      ShowMessage(S);
    end;
    ReleaseStaff(Old, Better);
    ReleaseStaff(New, Worse);
    EngageStaff(New, Better);
    if not Managed then
      EngageStaff(FindFreeStaff(Kind), Worse);
    PromoteAssistant(Better);
    if not Managed then
      PromoteAssistant(Worse);
  end;

begin
  for Division := 1 to 3 do
    for Kind := 0 to 1 do
    begin
      Better := ClubOrder[StaffSwapPlaces[Division] + RandomNumber(8) + 8];
      Worse := ClubOrder[StaffSwapPlaces[Division] + RandomNumber(8) + 16];
      First := PostAt(Better, Kind)^;
      Second := PostAt(Worse, Kind)^;
      if Staff^[First].Ability < Staff^[Second].Ability then
        if not IsManaged(Better) then
          if not IsManaged(Worse) or (Kind = 1) then
            SwapStaff(Byte(Kind), First, Second);
    end;
end;

{ ---- Managers and their jobs ---- }

{ 27E1. The players' confidence is halved. }
procedure StartAtClub(Manager: Word); [public, alias: 'StartAtClub'];
var
  Squad: PSquad;
  R: ^TPlayerRecord;
  I: Word;
  T: ^TManagerTarget;
begin
  Squad := SquadOf(ManagerClubs[Manager]);
  for I := 1 to 20 do
    if Squad^[I] <> 0 then
    begin
      R := @PlayerRecords^[Squad^[I]];
      R^.Confidence := ShortInt(Max(1, R^.Confidence div 2));
    end;
  FillBytes(Managers^[Manager], SizeOf(TManager), 0);
  Managers^[Manager].Funds := StartingFunds(ManagerClubs[Manager]);
  T := @GameState^.Targets[Manager];
  T^.Week := GameState^.Week + 1;
  T^.Weeks := 0;
  T^.Value := Byte(ClubTarget(ManagerClubs[Manager]));
end;

{ 368A. The club gets an unemployed manager. }
procedure LeaveClub(Manager: Word); [public, alias: 'LeaveClub'];
begin
  LeaveSquad(Manager);
  ReleaseStaff(GameState^.ManagerStaff[Manager], ManagerClubs[Manager]);
  EngageStaff(FindFreeStaff(Manager_), ManagerClubs[Manager]);
end;

{ 38C0 }
procedure TakeJob(Manager, Club: Word); [public, alias: 'TakeJob'];
var
  Old: Word;
begin
  Old := ManagerClubs[Manager];
  if Old <> 0 then
    LeaveClub(Manager);
  ReleaseStaff(Clubs^[Club].Staff[Manager_], Club);
  EngageStaff(GameState^.ManagerStaff[Manager], Club);
  ManagerClubs[Manager] := Byte(Club);
  if Old <> 0 then
    PromoteAssistant(Old);
  StartAtClub(Manager);
end;

{ 291E }
procedure SackManager(Manager: Word);
var
  Club, Number: Word;
begin
  DrawScreen(YouAreSackedScreen, WorkPage);
  DrawScreen(PressAnyKeyLine, WorkPage);
  ShowWorkPage;
  ReadKey;
  Club := ManagerClubs[Manager];
  Number := GameState^.ManagerStaff[Manager];
  DrawTextIn(Byte(StaffColour(Number)), StaffNames^[Number], 1, 1, WorkPage);
  Clubs^[Club].Marked := 0;
  LeaveClub(Manager);
  ManagerClubs[Manager] := 0;
  PromoteAssistant(Club);
end;

{ 29CE. After twenty weeks, once a year in the week he came, the target is set anew; at the end of a season a
  manager six below it goes, unless his club is among the first three. The target falls with division and place. }
procedure JudgeManager(Manager: Word);
var
  T: ^TManagerTarget;
  Number: Word;
  S: ^TStaff;
begin
  if not GameState^.Options[1] then
    Exit;
  if ManagerClubs[Manager] = 0 then
    Exit;
  T := @GameState^.Targets[Manager];
  if T^.Weeks < 20 then
    Inc(T^.Weeks)
  else if GameState^.Week = T^.Week then
    T^.Value := Byte(ClubTarget(ManagerClubs[Manager]))
  else if GameState^.Week = LastWeek then
    if Integer(T^.Value) > Integer(ClubTarget(ManagerClubs[Manager]) + 5) then
      if Clubs^[ManagerClubs[Manager]].Place > 3 then
      begin
        SackManager(Manager);
        { The original halves the ability of somebody else: it takes the byte the staff number finds behind
          ManagerClubs for a staff number. }
        Number := GameState^.ManagerStaff[Manager];
        S := @Staff^[PBytes(@ManagerClubs)^[Number]];
        S^.Ability := S^.Ability shr 1 + 1;
      end;
end;

{ 2AB4 }
procedure ShowSuccess;
var
  Manager: Word;
begin
  for Manager := 1 to GameState^.ManagerCount do
    if ManagerClubs[Manager] <> 0 then
      if Clubs^[ManagerClubs[Manager]].Division > 4 then
        SackManager(Manager)
      else
        ShowHonours(Manager, 0);
end;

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

{ 3A66. An offer of last week is answered now, unasked ones come at random. }
procedure OfferJobs;
var
  Manager: Word;

  { 3930 }
  procedure DrawJobScreen(Manager: Word; const Screen; Column: Word);
  var
    Club: Byte;
  begin
    DrawScreen(Screen, WorkPage);
    TextColour := $F;
    DrawStaffName(GameState^.ManagerStaff[Manager], 25, 4);
    Club := GameState^.JobOffers[Manager];
    DrawClubName(Club, 25, Byte(Column + 4));
    if @Screen = Pointer(@JobOfferLine) then
    begin
      TextColour := Byte(ClubColour(Club)) + $80;
      DrawStaffName(Clubs^[Club].Staff[Chairman], 25, 19);
    end;
    ShowWorkPage;
  end;

  { 39F7 }
  procedure TellAboutJob(Manager: Word);
  begin
    DrawJobScreen(Manager, JobOfferLine, 48);
    WaitForKey([Chr(KeyEscape)]);
  end;

  { 3A21 }
  function AskAboutJob(Manager: Word): Boolean;
  var
    C: Char;
  begin
    DrawJobScreen(Manager, JoinQuestionLine, 35);
    repeat
      ReadKey;
      C := UpperCase(Chr(KeyCode));
    until (C = 'N') or (C = 'Y');
    AskAboutJob := C = 'Y';
  end;

  function GetsOffer: Boolean;
  begin
    GetsOffer := True;
    if ManagerClubs[Manager] = 0 then
      if OneIn(5) then
        Exit;
    if GameState^.Week > 6 then
      if OneIn(208 - Staff^[GameState^.ManagerStaff[Manager]].Ability) then
        Exit;
    GetsOffer := False;
  end;

begin
  for Manager := 1 to GameState^.ManagerCount do
    if GameState^.JobOffers[Manager] <> 0 then
    begin
      if AskAboutJob(Manager) then
        TakeJob(Manager, GameState^.JobOffers[Manager]);
      GameState^.JobOffers[Manager] := 0;
    end
    else if GameState^.Week < 55 then
      if GetsOffer then
      begin
        GameState^.JobOffers[Manager] := Byte(FindEmployer(Manager));
        if GameState^.JobOffers[Manager] <> 0 then
          TellAboutJob(Manager);
      end;
end;

{ ---- The start of a season ---- }

{ 2B18. Three random clubs of the same nation for each club, perhaps the same or itself. }
procedure ChooseFeeders;
var
  Own: array[1..100] of Byte;
  Others: array[1..20, 1..128] of Byte;
  Count: array[1..128] of Byte;
  Club, I: Word;
  Nation: Byte;
  C: PClub;
begin
  FillBytes(Others, SizeOf(Others), 0);
  FillBytes(Count, SizeOf(Count), 0);
  for Club := 1 to ClubCount do
  begin
    FillBytes(Clubs^[Club].Feeders, 3, 0);
    Nation := ClubNations^[Club];
    Inc(Count[Nation]);
    if InLeagueNation(Club) then
      Own[Count[Nation]] := Byte(Club)
    else
      Others[Count[Nation], Nation] := Byte(Club);
  end;
  for Club := 1 to ClubCount do
  begin
    C := @Clubs^[Club];
    Nation := ClubNations^[Club];
    if InLeagueNation(Club) then
    begin
      for I := 1 to 3 do
        C^.Feeders[I] := Own[RandomNumber(Count[Nation])];
    end
    else
      for I := 1 to 3 do
        C^.Feeders[I] := Others[RandomNumber(Count[Nation]), Nation];
  end;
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
    ClubAt(I)^.EuropeanCup := 10;
  StepSupport;
  if GameState^.Season <> 1 then
  begin
    GrowGrounds;
    ReviewStaff;
  end;
  ChooseFeeders;
end;

{ 3CDA. The places 17 to 20 start with European cups of their own. }
procedure SetUpNewGame; [public, alias: 'SetUpNewGame'];
var
  I: Word;
  C: PClub;
  Lines: ^TScoutLines;
begin
  ManagerClubs[1] := 0;
  ManagerClubs[2] := 0;
  GameState^.ActiveManager := 1;
  GameState^.MatchDelay := 7;
  for I := 17 to 20 do
  begin
    C := ClubAt(I);
    C^.EuropeanCup := FirstEuropeanCups[I];
  end;
  for I := 1 to ClubCount do
  begin
    C := ClubAt(I);
    C^.Tactics := FormationTactics[ClubFormations[ClubOrder[I]]];
  end;
  Lines := @GameState^.ScoutSearch[1];
  FillBytes(Lines^[30], 8, 1);
  Lines^[25] := 1;
  Lines^[26] := 1;
  Lines^[22] := 1;
  Lines^[5] := 1;
  GameState^.ScoutSearch[2] := Lines^;
  RateClubs;
  CreateStaff;
  StartSeason;
end;

{ ---- Tables ---- }

{ 3FC3, inside 41EC }
procedure SortGroup(Low, High: Word);
var
  I, J: Word;
  Middle, Place: Byte;

  function PointsAt(Place: Word): Byte;
  begin
    PointsAt := GroupTables^[GroupOrder[Place]].Points;
  end;

begin
  I := Low;
  J := High;
  Middle := PointsAt(Word(Low + High) shr 1);
  repeat
    while PointsAt(I) > Middle do
      Inc(I);
    while PointsAt(J) < Middle do
      Dec(J);
    if I <= J then
    begin
      Place := GroupOrder[I];
      GroupOrder[I] := GroupOrder[J];
      GroupOrder[J] := Place;
      Inc(I);
      Dec(J);
    end;
  until I > J;
  if Low < J then
    SortGroup(Low, J);
  if I < High then
    SortGroup(I, High);
end;

{ With equal points: better goal difference, then more goals. The difference is compared as a signed byte. }
function IsAhead(var A, B: TTableRow): Boolean;
var
  DifferenceA, DifferenceB: ShortInt;
begin
  IsAhead := False;
  if A.Points <> B.Points then
    Exit;
  DifferenceA := ShortInt(A.GoalsFor - A.GoalsAgainst);
  DifferenceB := ShortInt(B.GoalsFor - B.GoalsAgainst);
  IsAhead := (DifferenceB < DifferenceA) or ((DifferenceB = DifferenceA) and (A.GoalsFor > B.GoalsFor));
end;

{ 41EC }
procedure SortGroups;
var
  Group, First: Word;

  { 40A1 }
  procedure SortGroupTies(First, Last: Word);
  var
    I, J: Word;
  begin
    for I := First + 1 to Last do
      for J := Last downto I do
        if IsAhead(GroupTables^[GroupOrder[J]], GroupTables^[GroupOrder[J - 1]]) then
          SwapBytes(GroupOrder[J], GroupOrder[J - 1], 1);
  end;

begin
  First := 1;
  for Group := 1 to 2 do
  begin
    SortGroup(First, First + 3);
    SortGroupTies(First, First + 3);
    Inc(First, 4);
  end;
end;

{ 4227, inside 4450 }
procedure SortTable(Low, High: Word);
var
  I, J: Word;
  Middle, Club: Byte;

  function PointsAt(Place: Word): Byte;
  begin
    PointsAt := LeagueTable^[ClubOrder[Place]].Points;
  end;

begin
  I := Low;
  J := High;
  Middle := PointsAt(Word(Low + High) shr 1);
  repeat
    while PointsAt(I) > Middle do
      Inc(I);
    while PointsAt(J) < Middle do
      Dec(J);
    if I <= J then
    begin
      Club := ClubOrder[I];
      ClubOrder[I] := ClubOrder[J];
      ClubOrder[J] := Club;
      Inc(I);
      Dec(J);
    end;
  until I > J;
  if Low < J then
    SortTable(Low, J);
  if I < High then
    SortTable(I, High);
end;

{ 4450. ClubOrder follows the tables from week to week. }
procedure SortTables;
var
  I, Division, First, Place: Word;

  { 4305 }
  procedure SortTableTies(First, Last: Word);
  var
    I, J: Word;
  begin
    for I := First + 1 to Last do
      for J := Last downto I do
        if IsAhead(LeagueTable^[ClubOrder[J]], LeagueTable^[ClubOrder[J - 1]]) then
          SwapBytes(ClubOrder[J], ClubOrder[J - 1], 1);
  end;

begin
  First := 1;
  for Division := 1 to 5 do
  begin
    SortTable(First, First + 15);
    SortTableTies(First, First + 15);
    Place := 0;
    for I := First to First + 15 do
    begin
      Inc(Place);
      ClubAt(I)^.Place := Byte(Place);
    end;
    Inc(First, 16);
  end;
end;

{ 44D1 }
procedure DrawTableRow(var T: TTableRow; Club, Row: Word);

  procedure DrawNumber(Number: Word; Column: Byte);
  var
    S: string;
  begin
    NumberText(S, Number);
    DrawRight(S, Byte(Row), Column, WorkPage);
  end;

begin
  DrawClubName(Club, Byte(Row), 7);
  DrawNumber(T.Played, 26);
  DrawNumber(T.HomeWins, 31);
  DrawNumber(T.HomeDraws, 36);
  DrawNumber(T.HomeLosses, 41);
  DrawNumber(T.AwayWins, 46);
  DrawNumber(T.AwayDraws, 51);
  DrawNumber(T.AwayLosses, 56);
  DrawNumber(T.GoalsFor, 62);
  DrawNumber(T.GoalsAgainst, 68);
  DrawNumber(T.Points, 74);
end;

{ 467A }
procedure DrawTable(First: Word);
var
  Row, I: Word;
  Division: ShortInt;
begin
  DrawScreen(LeagueTableScreen, WorkPage);
  Row := 4;
  Division := ClubAt(First)^.Division;
  DrawTextIn(DivisionColours[Division], DivisionNames[Division], Byte(Row - 2), 7, WorkPage);
  for I := First to First + 15 do
  begin
    DrawTableRow(LeagueTable^[ClubOrder[I]], ClubOrder[I], Row);
    Inc(Row);
  end;
  ShowWorkPage;
end;

{ 4743 }
procedure ShowLeagueTables(Browse: Boolean); [public, alias: 'ShowLeagueTables'];
var
  Page: Byte;
begin
  Page := StartDivision;
  if Browse then
    DrawScreen(LeagueTablesKeysLine, WorkPage)
  else
    DrawScreen(PressAnyKeyLine, WorkPage);
  repeat
    DrawTable(Page * 16 - 15);
    ReadPageKey;
    if (KeyCode <> KeyInsert) and not Browse then
      SetKeyCode(KeyEscape)
    else
      StepByteRound(Page, 5);
  until KeyCode = KeyEscape;
end;

{ 3EE3. Once: after the week, the keys but Insert go on. }
procedure ShowLeagueResults(Week: Word; Once: Boolean); [public, alias: 'ShowLeagueResults'];
var
  Page: Byte;

  { 3DD9 }
  procedure DrawLeagueWeek(Week, First: Word);
  var
    I, Row, Club: Word;
    Division: ShortInt;
  begin
    DrawScreen(LeagueResultsScreen, WorkPage);
    DrawTextIn($E, WeekLabels[Week], 3, 10, WorkPage);
    Division := Clubs^[Entrants[First]].Division;
    DrawTextIn(DivisionColours[Division], DivisionNames[Division], 5, 21, WorkPage);
    Row := 4;
    for I := First to First + 7 do
    begin
      Club := Entrants[I];
      if Fixtures^[Club, Week].Kind = 0 then
        if Fixtures^[Club, Week].Venue and $F = 1 then
        begin
          Inc(Row, 2);
          DrawGame(Club, Week, Row, 38);
        end;
    end;
  end;

begin
  if ReportIf(WeekKinds[Week] <> 0, 'No league results to see') then
    Exit;
  PrepareResults(Week);
  Page := StartDivision;
  if Once then
    DrawScreen(PressAnyKeyLine, WorkPage)
  else
    DrawScreen(LeagueResultsKeysLine, WorkPage);
  repeat
    DrawLeagueWeek(Week, DivisionFirst[Page]);
    ShowWorkPage;
    ReadPageKey;
    StepByteRound(Page, 5);
  until (KeyCode = KeyEscape) or (Once and (KeyCode <> KeyInsert));
end;

{ 487C }
procedure ShowGroupTables(Wait: Boolean);

  { 47EE }
  procedure DrawGroupTable(First: Word);
  var
    I, Row, Place: Word;
  begin
    Row := GroupTableRows[Ord(First = 1)];
    if GroupClubs[1] = 0 then
      Exit;
    for I := First to First + 3 do
    begin
      Place := GroupOrder[I];
      DrawTableRow(GroupTables^[Place], GroupClubs[Place], Row);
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
    ShowWorkPage;
    if not Wait then
      Exit;
    ReadPageKey;
  until KeyCode <> KeyInsert;
end;

{ 48DB. Eleven pages, two for each cup and the group tables; L, F, U, C and E go to a cup. }
procedure ShowCupResults; [public, alias: 'ShowCupResults'];
var
  Page: Byte;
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
    case UpperCase(Chr(KeyCode)) of
      'L': Page := 1;
      'F': Page := 3;
      'U': Page := 5;
      'C': Page := 7;
      'E': Page := 9;
    end;
    StepByteRound(Page, 11);
    while CupPageWeeks[Page] > GameState^.Week do
      if (KeyCode = KeyEnd) or (KeyCode = KeyPageDown) then
        Page := 1
      else
        StepByteRound(Page, 11);
  until KeyCode = KeyEscape;
end;

{ 49EE }
procedure DrawClubList(First: Word); [public, alias: 'DrawClubList'];
var
  I, Row: Word;
  Division: ShortInt;
begin
  DrawScreen(ClubListScreen, WorkPage);
  Row := 5;
  Division := ClubAt(First)^.Division;
  DrawTextIn(DivisionColours[Division], DivisionNames[Division], Byte(Row - 2), 3, WorkPage);
  for I := First to First + 15 do
  begin
    DrawClubName(ClubOrder[I], Byte(Row), 3);
    Inc(Row);
  end;
end;

{ ---- The week ---- }

{ 4CD8 }
procedure PlayWeek; [public, alias: 'PlayWeek'];
var
  I, Next: Word;
  Kind: Byte;

  { 4A8F }
  procedure DrawEuropeanRound(Week: Word; Groups: Boolean);
  begin
    if Groups then
      DrawEuropeanCup(Week, 6);
    DrawEuropeanCup(Week, 7);
    DrawEuropeanCup(Week, 8);
    if (Week >= 10) and (Week <= 22) then
      ArrangeFriendlies(Week);
  end;

  { 4ACD }
  procedure ShowWeekResults;
  var
    Week, Manager: Word;
    Cup, Kind: Byte;
  begin
    Week := GameState^.Week;
    Kind := WeekKinds[Week];
    if Kind = 0 then
    begin
      SortTables;
      for Manager := 1 to GameState^.ManagerCount do
        if ManagerClubs[Manager] <> 0 then
        begin
          GameState^.ActiveManager := Byte(Manager);
          if (Manager = 1) or (Clubs^[ManagerClubs[1]].Division <> Clubs^[ManagerClubs[2]].Division) then
          begin
            ShowLeagueResults(GameState^.Week, True);
            ShowLeagueTables(False);
          end;
        end;
    end
    else if IsGroupWeek(Week) then
      SortGroups;
    if Kind = 3 then
    begin
      if Week < 14 then
        ShowWeekGames(Week, 3, True)
      else
        ShowCup(3, True);
    end
    else if Kind = 4 then
    begin
      if Week < 29 then
        ShowWeekGames(Week, 4, True)
      else
        ShowCup(4, True);
    end
    else if Kind = 5 then
      if Week < 20 then
      begin
        for Cup := 6 to 8 do
          ShowTwoWeeks(Cup, True);
      end
      else if Week = 57 then
        ShowCup(6, True)
      else
        for Cup := 6 to 8 do
          if (Cup <> 7) or (Week <= 48) then
          begin
            ShowCup(Cup, True);
            if Cup = 6 then
              if IsGroupWeek(Week) then
                ShowGroupTables(True);
          end;
  end;

begin
  ShowHangOn;
  GameState^.ActiveManager := 1;
  Inc(GameState^.Week);
  if WeekKinds[GameState^.Week] = 0 then
  begin
    FillBytes(GameState^.FormClubs, 20, 0);
    FillBytes(GameState^.FormGames, 20, 0);
  end;
  PlayGames(GameState^.Week);
  ShowWeekResults;
  Kind := WeekKinds[GameState^.Week];
  if (Kind >= 3) and (Kind <= 4) and (GameState^.Week <> 37) and (GameState^.Week <> 51) then
    DrawDomesticCup(Byte(NextCupWeek(GameState^.Week)), Kind)
  else
    case GameState^.Week of
      12: DrawEuropeanRound(20, True);
      22: DrawEuropeanRound(27, True);
      33: DrawEuropeanRound(39, False);
      43: DrawEuropeanRound(48, False);
      53: DrawEuropeanCup(57, 6);
    end;
  CloseWeek;
  for I := 1 to 2 do
    StepSecondSquad(I);
  RecoverIdleClubs;
  ListForSale;
  SellListed;
  for I := 1 to 2 do
    if IsOverdrawn(I) then
      SettleDebt(I);
  if GameState^.Week mod 6 = 0 then
    EverySixthWeek;
  if GameState^.Week = LastWeek then
  begin
    if Confirm(PShortString(@SaveSeasonText)^) then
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
  case GameState^.Week of
    9, 18, 25, 31, 37, 43, 48, 53, 57:
      begin
        EveryNinthWeek;
        if (GameState^.Week > 9) and (GameState^.Week < 48) then
          SwapStaffAmongClubs;
      end;
  end;
  GameState^.ActiveManager := 1;
  { The clubs whose next game stands out: the managers' own and all in a final. }
  Next := GameState^.Week + 1;
  for I := 1 to ClubCount do
  begin
    Kind := Fixtures^[I, Next].Kind;
    Clubs^[I].Marked := Ord((ManagerClubs[1] = I) or (ManagerClubs[2] = I)
      or ((Kind in [3, 4, 6]) and ((Next = 37) or (Next = 51) or (Next = 57))));
  end;
end;

end.
