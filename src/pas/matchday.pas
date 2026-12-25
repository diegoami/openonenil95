{ The match day: original unit 0AB5 from 8973 on, and its commentary printer, as Pascal.

  Everything around the play in match.pas: the player's details, the squad screen with its contracts, the
  team dialog, the computer's teams and tactics, substitutions, results without a pitch, and the week's games.
  The rules of matchaux.pas and helpers.pas hold: behaviour, widths, random draws and visible order are the
  original's, names describe the code, addresses are the original's. }
unit MatchDay;
{$mode fpc}
{$calling pascal}
{$F+,Q-,R-,S-,B-}
interface

uses
  GameData, GameVars, RunTime, Studio, Helpers;

{ For the other units }
procedure InitMatchPages;
procedure PlayGames(Week: Word);
procedure EditTactics(Club: Word);
procedure DrawTeamSheet(Club: Word; Own: Boolean);
procedure ShowSkills(var Club: TClub; Mode: Byte);
procedure ManageSquad(Mode: Byte);
procedure DrawPlayerPanel(Player: Word);
function FindReserve(Player: Word; var Club: TClub): Word;
{ Price: 0, or what was paid for him. }
function MakeContract(Player: Word; Price: LongInt): Boolean;

{ For the match }
procedure DrawPitch;
{ Kind: 1 captain, 2 corner, 3 penalty, 4 free kick, 5 goal kick. }
function AskTaker(Side: ShortInt; Kind: Byte): Word;
procedure FillGap(var Squad: TSquad; Number: Word);
{ Always: whoever fits best, when nobody plays the position. }
procedure Substitute(var Squad: TSquad; Number: Word; Side: ShortInt; Always: Boolean);
procedure TellSubstitution(IsUnable: Boolean; Side: ShortInt);
procedure ShowMatchDialog(Keep: Boolean);
procedure AskResult;
procedure ChangeTactics;
procedure PlayHiddenMinute;

implementation

uses
  MatchAux, Compet, Match;

const
  { TPlayerRecord.Flags }
  International = 1;
  Away = 2;
  Substituted = 3;
  YellowBefore = 4;
  Booked = 5;
  SentOff = 6;
  MarksMan = 7;
  Suspended = 8;

  Listed = 2;                        { TPlayerRecord.ContractStatus }
  Trialist = 3;
  Season = 58;                       { weeks }
  DidNotStart = 10000;               { added to a mark }
  KeySpace = 32;
  KeyGreyMinus = 114;                { r }
  MostOffered = 1000000;

type
  string10 = string[10];
  string128 = string[128];
  PMatchPlayer = ^TMatchPlayer;
  TLine = array[1..80] of TCell;

procedure ShowWorkPage;
begin
  VisiblePage^ := WorkPage^;
end;

function ActiveClub: Word;
begin
  ActiveClub := ManagerClubs[GameState^.ActiveManager];
end;

function ClubOf(Side: ShortInt): PClub;
begin
  ClubOf := @Clubs^[MatchClubs[Side]];
end;

type
  PClubName = ^TClubName;

function NameOf(Side: ShortInt): PClubName;
begin
  NameOf := @ClubNames^[MatchClubs[Side]];
end;

function Other(Side: ShortInt): ShortInt;
begin
  Other := Ord(Side = 0);
end;

function FixtureOf(Club, Week: Word): PFixture;
begin
  FixtureOf := @Fixtures^[Club][Week];
end;

procedure GetMatchKind(var S: string);
var
  F: PFixture;
begin
  F := FixtureOf(MatchClubs[1], GameState^.Week);
  GetCompetitionText(S, F^.Kind, GameState^.Week);
end;

function RecordOf(Player: Word): Pointer;
begin
  RecordOf := @PlayerRecords^[Player];
end;

{ The key of a menu in capitals. }
function UpperKey: Byte;
begin
  UpperKey := Ord(UpperCase(Chr(KeyCode)));
end;

procedure SwapViews;
begin
  OtherPlayerView := Ord(OtherPlayerView = 0);
end;

procedure DrawNumber(Value: LongInt; Row, Column: Byte);
var
  S: string[20];
begin
  NumberText(S, Value);
  DrawText(S, Row, Column, WorkPage);
end;

procedure DrawNumberRight(Value: LongInt; Row, Column: Byte);
var
  S: string[20];
begin
  NumberText(S, Value);
  DrawRight(S, Row, Column, WorkPage);
end;

{ ---- The commentary on paper ---- }

{ 0577 }
procedure PrintCommentary;
var
  Handle, I, Cut: Word;
  Good: Boolean;
  Line, Rest: string128;
  Part: string[35];
  Upper: string;
  Ends: string[2];

  function Print: Boolean;
  begin
    Print := WriteBlock(Line[1], Length(Line));
  end;

begin
  if not PrinterReady then
    if not Confirm('Do you want to print the match commentary') then
      Exit;
  DrawPrompt(25, 'Printing.....', VisiblePage);
  DiskError := 0;
  Handle := FileHandle;
  FileHandle := 4;                               { the printer }
  Good := WriteBlock(LineEnd, 2);
  Ends[0] := #2;
  MoveBytes(LineEnd, Ends[1], 2);
  Line := NameOf(1)^ + ' versus ' + NameOf(0)^ + Ends;
  Good := Print;
  GetMatchKind(Part);
  GetUpperText(Upper, Part);
  Line := Upper + Ends;
  Good := Print;
  if Good then
    Good := WriteBlock(LineEnd, 2);
  Line := '';
  for I := 1 to CommentaryLast do
  begin
    if Commentary[I].Text = 255 then
      Break;
    GetCommentText(Part, I);
    Line := Line + Part;
    if I < CommentaryLast then
      Line := Line + ' - ';
    if Length(Line) >= 72 then
    begin
      Cut := 72;
      while Line[Cut] <> ' ' do
        Dec(Cut);
      CopyText(Rest, Line, Cut + 1, Length(Line) - Cut);
      Line[0] := Chr(Cut - 1);
      Line := Line + Ends;
      if Good then
        Good := Print;
      Line := Rest;
    end;
    if I = CommentaryLast then
    begin
      Line := Line + Ends;
      if Good then
        Good := Print;
    end;
  end;
  if Good then
    Good := WriteBlock(LineEnd, 2);
  Line := 'FINAL SCORE: ' + NameOf(1)^ + ' ';
  NumberText(Part, MatchGoals[1]);
  Line := Line + Part + ' ' + NameOf(0)^ + ' ';
  NumberText(Part, MatchGoals[0]);
  Line := Line + Part;
  if Good then
    Good := Print and WriteBlock(FormFeed, 1);
  if not Good then
    ShowMessage('something''s up with the printer');
  FileHandle := Handle;
end;

{ ---- A player's details ---- }

{ 8B0B. His four instructions, P for his own ones, and whom he marks. For a goalkeeper two of the words are
  replaced in the table itself, and put back at the end. }
procedure DrawOrders(Player: Word);
var
  I, Number, Marked: Word;
  Colour: Word;
  R: ^TPlayerRecord;
  C: PClub;
  P: ^TPlayer;
  Kept: array[0..255] of Byte;
  Name: string10;

  { 8A0F }
  procedure DrawMarking(IsManToMan: Boolean);
  begin
    if (IsMatchOn <> 0) and IsManToMan then
      DrawText('Protect zone', 18, 19, WorkPage)
    else
      DrawText(MarkingWords[Ord(IsManToMan)], 18, 19, WorkPage);
  end;

  { 8A62 }
  procedure DrawZone;
  begin
    if P^.Position < 2 then
      Exit;
    if BitSet(MarksMan, R^.Flags) then
    begin
      DrawText('Protect zone', 18, 19, WorkPage);
      DrawText('P', 18, 35, WorkPage);
    end
    else
      DrawMarking(BitSet(8, C^.Tactics));
  end;

begin
  R := RecordOf(Player);
  P := @Players^[Player];
  C := @Clubs^[P^.Club];
  if P^.Position = 0 then
  begin
    MoveBytes(TacticsWords, Kept, SizeOf(Kept));
    MoveBytes(KeeperRangeWords, TacticsWords[1], 32);
    MoveBytes(KeeperReleaseWords, TacticsWords[3], 32);
  end;
  for I := 1 to 4 do
    if BitSet(I + 4, R^.Orders) then
    begin
      DrawText(TacticsWords[I, Ord(BitSet(I, R^.Orders))], Byte(I + 13), 19, WorkPage);
      DrawText('P', Byte(I + 13), 35, WorkPage);
    end
    else
      DrawText(TacticsWords[I, Ord(BitSet(I, C^.Tactics))], Byte(I + 13), 19, WorkPage);
  if IsMatchOn = 0 then
    DrawZone
  else
  begin
    Number := NumberOfPlayer(Player);
    Marked := 0;
    if Number <> 0 then
      Marked := MatchPlayers[Number].Marked;
    if Marked = 0 then
      DrawZone
    else
    begin
      Colour := TextColour;
      Surname(Name, Marked);
      DrawTextIn(Byte(NameColour(Marked, Players^[Marked].Position)), Name, 18, 19, WorkPage);
      DrawText(Chr(PositionLetters[Players^[Marked].Position]), 18, 33, WorkPage);
      if BitSet(MarksMan, R^.Flags) then
        DrawTextIn(Lo(Colour), 'P', 18, 35, WorkPage);
    end;
  end;
  if P^.Position = 0 then
    MoveBytes(Kept, TacticsWords, SizeOf(Kept));
end;

{ 8D6F }
procedure DrawDetails(Player: Word);
var
  P: ^TPlayer;
  R: ^TPlayerRecord;
  Name: string10;
  S: string[20];
  Slot: Word;
  Side: Byte;
  Mark: Integer;

  procedure DrawGoals(Goals: Word; Row: Byte);
  var
    S: string10;
  begin
    NumberText(S, Goals);
    if P^.OwnPosition = 0 then
      S := '(' + S + ')';
    DrawRight(S, Row, 27, WorkPage);
  end;

  procedure DrawTick(Flag: Word; Row: Byte);
  begin
    if BitSet(Flag, R^.Flags) then
      DrawText(#251, Row, 53, WorkPage);
  end;

begin
  DrawScreen(PlayerDetailsScreen, WorkPage);
  if Player = 0 then
    Exit;
  P := @Players^[Player];
  R := RecordOf(Player);
  DrawTextIn(Byte(NameColour(Player, P^.Position)), Chr(PlayerInitials^[Player]), 2, 3, WorkPage);
  Surname(Name, Player);
  DrawText(Name, 2, 5, WorkPage);
  DrawText(PositionNames[P^.Position], 3, 8, WorkPage);
  DrawText(NationNames[PlayerNations^[Player]], 4, 11, WorkPage);
  DrawNumber(P^.Age, 2, 23);
  DrawNumber(WageOf(R^.Wage), 4, 47);
  DrawNumber(HeightOf(Player) div 12, 4, 34);
  DrawNumberRight(HeightOf(Player) mod 12, 4, 37);
  if P^.Age >= P^.PeakAge + 5 then
    DrawText('(Retiring this year)', 11, 32, WorkPage);
  DrawText(RatingWords[ConfidenceGrades[Min(R^.Confidence, 32)]], 6, 14, WorkPage);
  if R^.Energy = 0 then
    DrawText(RatingWords[FitnessGrades[Byte(R^.Energy)]], 7, 14, WorkPage)
  else
    DrawText(RatingWords[FitnessGrades[Byte(R^.Fitness)]], 7, 14, WorkPage);
  DrawText(RatingWords[EnergyGrades[Byte(R^.Energy)]], 8, 14, WorkPage);
  DrawText(RatingWords[HardnessGrades[Hardness(Player)]], 9, 14, WorkPage);
  if R^.Confidence < 32 then
    FillColour(@WorkPage^[6, 14], $70, Word((R^.Confidence + 1) div 2));
  if R^.Energy = 0 then
    FillColour(@WorkPage^[7, 14], $40, Word(Min(R^.Injury, 16)))
  else
    FillColour(@WorkPage^[7, 14], $70, Word((R^.Fitness + 1) div 2));
  FillColour(@WorkPage^[8, 14], $70, Word((R^.Energy + 1) div 2));
  FillColour(@WorkPage^[9, 14], $70, Hardness(Player));
  DrawText(ContractStatusNames[R^.ContractStatus], 11, 19, WorkPage);
  DrawNumber(R^.ContractWeeks, 12, 19);
  DrawNumberRight(R^.SeasonGames, 20, 19);
  DrawNumberRight(R^.CareerGames, 21, 19);
  DrawGoals(R^.SeasonGoals, 20);
  DrawGoals(R^.CareerGoals, 21);
  ShowPercentage(P^.OwnPosition, R^.SeasonGoals, R^.SeasonGames, 20, 34);
  ShowPercentage(P^.OwnPosition, R^.CareerGoals, R^.CareerGames, 21, 34);
  DrawStrength(Player, 23, 10);
  DrawRight(FootWords[Ord(IsRightFooted(Player))], 6, 42, WorkPage);
  DrawText(RatingWords[LeadershipGrades[Leadership(Player)]], 7, 42, WorkPage);
  FillColour(@WorkPage^[7, 42], $70, Word(Leadership(Player) * 10) shr 3);
  DrawOrders(Player);
  DrawClubName(P^.Club, 2, 32);
  if P^.Age > 17 then
  begin
    DrawTextIn(Byte(NameColour(Player, P^.OwnPosition)), PositionNames[P^.OwnPosition], 3, 35, WorkPage);
    GetMoneyText(S, PriceOf(Player));
    DrawTextIn(Byte(NameColour(Player, P^.Position)), S, 12, 38, WorkPage);
  end;
  TextColour := 14;
  DrawTick(YellowBefore, 14);
  DrawTick(Suspended, 15);
  DrawTick(Away, 16);
  if R^.Energy = 0 then
    DrawText(#251, 17, 53, WorkPage);
  DrawTick(Substituted, 19);
  DrawTick(Booked, 20);
  DrawTick(SentOff, 21);
  if not BitSet(International, R^.Flags) then
    DrawScreen(NotInternationalLabel, WorkPage);
  if MatchStarted = 0 then
    Exit;
  Side := Ord(P^.Club = MatchClubs[1]);
  if SetPieceTakers[Side, 1] = Player then
    DrawScreen(TeamCaptainBox, WorkPage);
  if IsQuickResult <> 0 then
    Exit;
  Slot := SquadSlot(Player, Clubs^[P^.Club]);
  if Slot >= 12 then
    if not BitSet(Substituted, R^.Flags) then
      Exit;
  DrawScreen(GameRatingLabel, WorkPage);
  Mark := Marks[Side, Slot] - 55;
  if Mark > 5000 then
    Dec(Mark, DidNotStart);
  DrawPerformance(Mark, 23, 41);
end;

{ 95B3 }
procedure DrawPlayerPanel(Player: Word); [public, alias: 'DrawPlayerPanel'];
begin
  if OtherPlayerView <> 0 then
    DrawPlayerRecord(Player)
  else
    DrawDetails(Player);
end;

{ 95D1. How many games the new trialist gets. }
procedure SetTrialLength;
var
  R: ^TPlayerRecord;
begin
  R := RecordOf(NewTrialist);
  DrawScreen(BlankBottomLine, WorkPage);
  repeat
    DrawPlayerPanel(NewTrialist);
    DrawScreen(TrialPeriodScreen, WorkPage);
    FillColour(@WorkPage^[5, TrialColumns[TrialLine]], $70, 1);
    ShowAndStep(TrialLine, 4);
    if KeyCode = KeyInsert then
      SwapViews;
  until KeyCode = KeyEnter;
  R^.ContractWeeks := TrialLine;
end;

{ 966F }
procedure EditTactics(Club: Word); [public, alias: 'EditTactics'];
var
  C: PClub;
begin
  C := @Clubs^[Club];
  DrawScreen(InstructionsScreen, WorkPage);
  DrawScreen(BlankBottomLine, WorkPage);
  repeat
    ShowTeamView(Club);
    Highlight(TacticsLine + 15, 22, 33);
    ShowAndStep(TacticsLine, 8);
    if KeyCode = KeyEnter then
      ToggleBit(TacticsLine, C^.Tactics);
    if IsMatchOn <> 0 then
      if TacticsLine = 8 then
        FindMarks;
  until KeyCode = KeyEscape;
end;

{ 9FD0 }
procedure DrawSquadList(var Squad: TSquad);
var
  I: Word;
begin
  DrawScreen(SquadScreen, WorkPage);
  for I := 1 to 11 do
    DrawListedPlayer(Squad[I], I + 1, 60);
  for I := 12 to 14 do
    DrawListedPlayer(Squad[I], I + 2, 60);
  for I := 15 to 20 do
    DrawListedPlayer(Squad[I], I + 3, 60);
end;

{ 9702 }
procedure DrawTeamSheet(Club: Word; Own: Boolean); [public, alias: 'DrawTeamSheet'];
begin
  if Own then
    DrawScreen(SelectTeamKeys, WorkPage);
  DrawClubView(Club, Ord(Own));
  DrawSquadList(Clubs^[Club].Squad);
end;

{ ---- The computer's teams ---- }

{ 9840. Cards and injuries in the games nobody sees. }
procedure DrawIncidents;
var
  Division, I, Player: Word;

  { 973E }
  function FindVictim: Boolean;
  var
    Club: Word;
  begin
    Player := 0;
    Club := ClubOrder[LeagueParts[Division] + RandomNumber(16)];
    if not IsManaged(Club) then
      if not EitherManaged(Club, FixtureOf(Club, GameState^.Week)^.Opponent) then
        Player := Clubs^[Club].Squad[RandomNumber(10) + 1];
    FindVictim := Player <> 0;
  end;

  { 9804 }
  procedure GiveCard(Flag: Word);
  var
    R: ^TPlayerRecord;
  begin
    if not FindVictim then
      Exit;
    R := RecordOf(Player);
    SetBit(Flag, R^.Flags);
    StepPlayerFlags(Player);
  end;

begin
  for Division := 1 to 5 do
    for I := 1 to 4 do
    begin
      GiveCard(Booked);
      if I = 1 then
        if FindVictim then                       { 97E6 }
          Injure(Player);
      if I < 3 then
        GiveCard(SentOff);
    end;
end;

{ 9882. The slot of a reserve for a player's position; for a wide one he must have the right foot. The last
  that fits counts. }
function FindReserve(Player: Word; var Club: TClub): Word; [public, alias: 'FindReserve'];
var
  Position: Byte;
  I, Found, Slot: Word;
  Side: Integer;
begin
  Position := Players^[Player].Position;
  Found := 0;
  Side := TextPos(Chr(Position), SidedPositions);
  for I := 1 to Length(ReservePositions[Position]) do
  begin
    Slot := ReserveByPosition[Ord(ReservePositions[Position][I])];
    if Slot = 0 then
      Continue;
    if Side > 0 then
      if IsRightFooted(Club.Squad[Slot]) <> (Side > 3) then
        Continue;
    Found := Slot;
  end;
  FindReserve := Found;
end;

{ 9CAC. The best eleven: reserves come in for those who cannot play, stand wrong or are weaker. Then the
  bench: two good players and a goalkeeper. }
procedure PickComputerTeam(Club: Word);
var
  I, Slot: Word;
  Reserve: Word;
  C: PClub;

  function OwnPositionAt(Slot: Word): Byte;
  begin
    OwnPositionAt := Players^[C^.Squad[Slot]].OwnPosition;
  end;

  function StrengthAt(Slot: Word): Word;
  begin
    StrengthAt := Word(PlayerStrength(C^.Squad[Slot], True));
  end;

  { 99C4 }
  procedure NoteReserve(Slot: Word);
  var
    Position: Byte;
  begin
    if CannotPlay(C^.Squad[Slot]) then
      Exit;
    Position := OwnPositionAt(Slot);
    if ReserveByPosition[Position] <> 0 then
      if StrengthAt(Slot) <= StrengthAt(ReserveByPosition[Position]) then
        Exit;
    ReserveByPosition[Position] := Byte(Slot);
  end;

  { 9A67 }
  procedure BringIn(Slot: Word);
  var
    Comes, Goes: ^TPlayer;
  begin
    ReserveByPosition[OwnPositionAt(Reserve)] := 0;
    SwapBytes(C^.Squad[Reserve], C^.Squad[Slot], 2);
    Goes := @Players^[C^.Squad[Reserve]];
    Comes := @Players^[C^.Squad[Slot]];
    Comes^.Position := Goes^.Position;
    Goes^.Position := Goes^.OwnPosition;
    NoteReserve(Reserve);
  end;

  { 9B42 }
  procedure ImproveEleven;
  var
    Slot, Player: Word;
    P: ^TPlayer;
  begin
    for Slot := 1 to 11 do
    begin
      Player := C^.Squad[Slot];
      P := @Players^[Player];
      Reserve := FindReserve(Player, C^);
      if Reserve <> 0 then
        if (StrengthAt(Reserve) > Word(PlayerStrength(Player, True)))
          or ((P^.OwnPosition <> P^.Position) and (OwnPositionAt(Reserve) = P^.Position)) then
        begin
          BringIn(Slot);
          Continue;
        end;
      if CannotPlay(Player) or IsOutOfPosition(Player) or ((Slot = 1) and (P^.OwnPosition <> 0)) then
      begin
        if Reserve = 0 then
          Reserve := BestReserve(C^.Squad, C^.SquadCount, P^.Position);
        if Reserve <> 0 then
          BringIn(Slot);
      end;
    end;
  end;

begin
  C := @Clubs^[Club];
  FillBytes(ReserveByPosition, SizeOf(ReserveByPosition), 0);
  for I := 12 to C^.SquadCount do
    NoteReserve(I);
  ImproveEleven;
  if C^.SquadCount <= 14 then
    Exit;
  for Slot := 13 to 14 do
    for I := 15 to C^.SquadCount do
    begin
      if OwnPositionAt(Slot) <> 0 then
        if not CannotPlay(C^.Squad[Slot]) then
          if (OwnPositionAt(I) = 0) or (StrengthAt(I) <= StrengthAt(Slot)) then
            Continue;
      SwapBytes(C^.Squad[I], C^.Squad[Slot], 2);
    end;
  Slot := 12;
  for I := 15 to C^.SquadCount do
  begin
    if not CannotPlay(C^.Squad[Slot]) then
      if (OwnPositionAt(I) <> 0) or (OwnPositionAt(Slot) = 0) then
      begin
        if OwnPositionAt(I) <> 0 then
          Continue;
        if StrengthAt(I) <= StrengthAt(Slot) then
          Continue;
      end;
    SwapBytes(C^.Squad[I], C^.Squad[Slot], 2);
  end;
end;

{ 9EF3 }
procedure ResetOrders(Club: Word);
var
  I: Word;
  C: PClub;
  R: ^TPlayerRecord;
begin
  C := @Clubs^[Club];
  for I := 1 to C^.SquadCount do
    if C^.Squad[I] <> 0 then
    begin
      R := RecordOf(C^.Squad[I]);
      R^.Orders := 0;
      SetPlayerInstructions(C^.Squad[I]);
    end;
end;

procedure RenewTactics(Side: ShortInt);
begin
  SetTeamInstructions(MatchClubs[Side], ClubOf(Side)^.Tactics);
end;

{ A23C. The formation's own; the home side attacks, and a much stronger side adds two at random. }
procedure SetComputerTactics(Side: ShortInt);
var
  I: Word;
begin
  SetTeamInstructions(MatchClubs[Side], FormationTactics[ClubFormations[MatchClubs[Side]]]);
  if Side = 1 then
  begin
    SetBit(1, ClubOf(Side)^.Tactics);
    RenewTactics(Side);
  end;
  if Strength(MatchClubs[Side]) - StrengthMargins[Side] > Strength(MatchClubs[Other(Side)]) then
  begin
    for I := 1 to 2 do
      SetBit(RandomNumber(6), ClubOf(Side)^.Tactics);
    RenewTactics(Side);
  end;
  HasAttacked[Side] := 0;
  HasDefended[Side] := 0;
end;

{ A4F2. After a goal the computer sides think again: two goals apart a little, more than two altogether. }
procedure ChangeTactics;
var
  Lead: ShortInt;
  Side: ShortInt;

  { A34D }
  procedure ChangeSome(Forwards: Boolean);
  var
    I: Word;
  begin
    SetComputerTactics(Side);
    for I := 1 to 3 do
      if Forwards then
        SetBit(RandomNumber(6), ClubOf(Side)^.Tactics)
      else
        ClearBit(RandomNumber(6), ClubOf(Side)^.Tactics);
    RenewTactics(Side);
  end;

  { A3D6 }
  procedure GoForward;
  var
    I: Word;
  begin
    if HasAttacked[Side] <> 0 then
      Exit;
    for I := 1 to 5 do
      SetBit(RandomNumber(5), ClubOf(Side)^.Tactics);
    SetBit(6, ClubOf(Side)^.Tactics);
    RenewTactics(Side);
    HasAttacked[Side] := 1;
  end;

  { A464 }
  procedure HoldBack;
  var
    I: Word;
  begin
    if HasDefended[Side] <> 0 then
      Exit;
    for I := 1 to 5 do
      ClearBit(RandomNumber(5), ClubOf(Side)^.Tactics);
    ClearBit(6, ClubOf(Side)^.Tactics);
    RenewTactics(Side);
    HasDefended[Side] := 1;
  end;

begin
  Lead := ShortInt(ShortInt(MatchGoals[0]) - ShortInt(MatchGoals[1]));
  for Side := 0 to 1 do
  begin
    if IsManaged(MatchClubs[Side]) then
      Continue;
    if Abs(Integer(Lead)) < 2 then
      SetComputerTactics(Side)
    else if Abs(Integer(Lead)) = 2 then
      ChangeSome(MatchGoals[Side] <= MatchGoals[Other(Side)])
    else if MatchGoals[Side] > MatchGoals[Other(Side)] then
      HoldBack
    else
      GoForward;
  end;
end;

{ ---- Substitutions ---- }

{ A837. Without a substitute somebody else on the pitch takes over: the goal, the middle of the defence, or
  the attack; for a full back the other one moves inside too. }
procedure FillGap(var Squad: TSquad; Number: Word);
var
  Position: Byte;

  { A5BE, A7BB. The first of a range of positions. }
  procedure MoveFirst(FromSlot: Word; Low, High, ToPosition: Byte);
  var
    I: Word;
    P: ^TPlayer;
  begin
    for I := FromSlot to 11 do
    begin
      P := @Players^[Squad[I]];
      if (P^.Position < Low) or (P^.Position > High) then
        Continue;
      if CannotPlay(Squad[I]) then
        Continue;
      P^.Position := ToPosition;
      Exit;
    end;
  end;

  { A741 }
  procedure MoveBacks;
  var
    I: Word;
    P: ^TPlayer;
  begin
    for I := 1 to 11 do
      if not CannotPlay(Squad[I]) then
      begin
        P := @Players^[Squad[I]];
        if (P^.Position >= 3) and (P^.Position <= 4) then
          P^.Position := 2;
      end;
  end;

  { A613 }
  procedure MoveSpare;
  var
    I, Donor: Word;
    Counts: array[0..14] of Byte;
  begin
    FillBytes(Counts, 14, 0);
    for I := 1 to 11 do
      if not CannotPlay(Squad[I]) then
        Inc(Counts[Players^[Squad[I]].Position]);
    Donor := 0;
    for I := Ord(Position = 2) + 1 to 5 do
      if Counts[SpareLines[I]] > SpareLimits[I] then
      begin
        Donor := SpareLines[I];
        Break;
      end;
    if Donor <> 0 then
      MoveFirst(1, Byte(Donor), Byte(Donor), Position);
  end;

begin
  Position := Players^[MatchPlayers[Number].Player].Position;
  case Position of
    0: MoveFirst(2, 0, 255, 0);
    1, 2: MoveSpare;
    3, 4: MoveBacks;
    12, 13: MoveFirst(1, 9, 11, 13);
  end;
  SortTeams;
end;

{ ADD0 }
procedure TellComing(Comes, Goes: Word);
var
  Line: TLine;
  Name: string10;
begin
  MoveBytes(VisiblePage^[25], Line, SizeOf(Line));
  DrawScreen(PlayerComesOnLine, WorkPage);
  Surname(Name, Comes);
  DrawRightIn(Byte(NameColour(Comes, Players^[Comes].Position)), Name, 25, 29, WorkPage);
  Surname(Name, Goes);
  DrawTextIn(Byte(NameColour(Goes, Players^[Goes].Position)), Name, 25, 38, WorkPage);
  MoveBytes(WorkPage^[25], VisiblePage^[25], SizeOf(Line));
  WaitSeconds(2);
  if KeyPressed then
    ReadKey;
  MoveBytes(Line, VisiblePage^[25], SizeOf(Line));
end;

{ AEB8. The squad has changed already: Slot is where the man who goes sits now. }
procedure BringOn(Side: ShortInt; Number, Slot: Word);
var
  P: PMatchPlayer;
  R: ^TPlayerRecord;
  Place: TPlace;
  IsHuman: Boolean;
  Own: Word;
  I: Byte;
  Renewed: array[0..1] of Byte;
begin
  P := @MatchPlayers[Number];
  Own := Number - SideStarts[Side];
  R := RecordOf(P^.Player);
  SetBit(Substituted, R^.Flags);
  IsHuman := IsManaged(MatchClubs[Side]);
  if not IsHuman then
  begin
    SpeakerOff;
    if IsManaged(MatchClubs[Other(Side)]) then
      if IsHidden = 0 then
        TellComing(ClubOf(Side)^.Squad[Own], P^.Player);
    Comment(Side, Own, Slot, 0);
  end;
  if Word(P^.Shown) = Word(OffPitch) then
    Place := BenchPlace
  else
    Place := P^.Shown;
  SetUpNumber(Number);
  ChangeConfidence(1, True, P^);
  if not IsHuman then
  begin
    R := RecordOf(P^.Player);
    R^.Orders := 0;
    SetPlayerInstructions(P^.Player);
    Marks[Side, Own] := DidNotStart + 55;
  end;
  CountGame(P^.Player);
  if (Players^[P^.Player].OwnPosition = 0) and (Competitive <> 0) and (KeeperReplaced[Side] = 0) then
    KeeperReplaced[Side] := 1
  else
    Dec(SubstitutesLeft[Side]);
  P^.Shown := Place;
  Word(Renewed) := 0;
  for I := 0 to 1 do
    if IsManaged(MatchClubs[I]) then
      if CannotPlay(SetPieceTakers[I, 1]) then
      begin
        Renewed[I] := 1;
        SetPieceTakers[I, 1] := ClubOf(I)^.Squad[1];       { so that nobody is asked in the middle }
      end;
  SortTeams;
  for I := 0 to 1 do
    if Renewed[I] <> 0 then
      SetPieceTakers[I, 1] := 0;
end;

{ A94B. The computer's substitution. }
procedure Substitute(var Squad: TSquad; Number: Word; Side: ShortInt; Always: Boolean);
var
  Extra: Byte;
  Own, Slot, I: Word;
  Player: Word;
  P: ^TPlayer;
  R: ^TPlayerRecord;
  C: PClub;
begin
  Player := MatchPlayers[Number].Player;
  P := @Players^[Player];
  Own := Number - SideStarts[Side];
  Extra := Ord((Competitive <> 0) and (P^.Position = 0) and (KeeperReplaced[Side] = 0));
  if SubstitutesLeft[Side] + Extra = 0 then
  begin
    R := RecordOf(Squad[Own]);
    if R^.Energy < 1 then
      FillGap(Squad, Number);
    Exit;
  end;
  FillBytes(ReserveByPosition, SizeOf(ReserveByPosition), 0);
  for I := 12 to LastUsableSlot do               { A8A0. Compared with the first club's player of that slot }
    if Squad[I] <> MatchPlayers[Own].Player then
      if not CannotPlay(Squad[I]) then
        ReserveByPosition[Players^[Squad[I]].OwnPosition] := Byte(I);
  Slot := FindReserve(Player, PClub(@Squad)^);
  if Slot = 0 then
    if Always or ((P^.Position = 0) and (SubstitutesLeft[Side] > 0)) then
      Slot := BestReserve(Squad, LastUsableSlot, P^.Position);
  if Slot = 0 then
  begin
    if P^.Position = 0 then
      FillGap(Squad, Number);
    Exit;
  end;
  C := ClubOf(Side);
  Players^[C^.Squad[Slot]].Position := P^.Position;
  SwapBytes(C^.Squad[Slot], C^.Squad[Own], 2);
  SwapBytes(Marks[Side, Slot], Marks[Side, Own], 2);
  SwapBytes(KeptConfidence[Side, Slot], KeptConfidence[Side, Own], 1);
  BringOn(Side, Number, Slot);
end;

{ 6A7A. A key opens the dialog, ten seconds without one do not (four for a goalkeeper's injury). }
procedure TellSubstitution(IsUnable: Boolean; Side: ShortInt);
var
  Line: TLine;
begin
  MoveBytes(VisiblePage^[25], Line, SizeOf(Line));
  if not IsUnable then
    DrawScreen(SubstitutionChanceLine, WorkPage)
  else
  begin
    DrawScreen(NoGoalkeeperLine, WorkPage);
    DrawClubName(MatchClubs[Side], 25, 1);
  end;
  MoveBytes(WorkPage^[25], VisiblePage^[25], SizeOf(Line));
  WaitSeconds(MessageSeconds[Ord(IsUnable)]);
  if KeyPressed then
    ReadKey
  else
    TNibbles(KeyCopy)[0] := 1;
  MoveBytes(Line, VisiblePage^[25], SizeOf(Line));
end;

{ ---- The squad screen ---- }

{ A0A4 }
procedure SackPlayer(var Squad: TSquad; Slot: Word);
var
  Player: Word;
  R: ^TPlayerRecord;
  Costs: LongInt;
  Manager: Byte;
  S: string[20];
begin
  Player := Squad[Slot];
  R := RecordOf(Player);
  if ReportIf(R^.ContractStatus = Trialist, 'You can''t sack trialists') then
    Exit;
  Surname(S, Player);
  if not Confirm('Get rid of ' + S) then
    Exit;
  Manager := 0;
  if R^.ContractWeeks > 0 then
  begin
    Costs := WageOf(R^.Wage) * R^.ContractWeeks;
    Manager := Ord(Players^[Player].Club <> ManagerClubs[1]) + 1;
    NumberText(S, Costs);
    if not Confirm('It will cost you ' + S + '. Ok') then
      Exit;
    if IsMoneyRefused(Manager, Costs) then
      Exit;
    Inc(Managers^[Manager].Contracts, Costs);
  end;
  CheckRecords(Player, ActiveClub, 0, Manager, 0);
  DropPlayer(Squad, Slot);
  Dec(Clubs^[ActiveClub].SquadCount);
end;

{ ABD9 }
procedure StepPosition(Player: Word; IsNext: Boolean);
var
  P: ^TPlayer;
begin
  if Player = 0 then
    Exit;
  P := @Players^[Player];
  if ReportIf(P^.OwnPosition = 0, 'Goalkeepers cannot be repositioned') then
    Exit;
  if IsNext then
    SetKeyCode(KeyDown)
  else
    SetKeyCode(KeyUp);
  Inc(P^.Position);
  StepByteRound(P^.Position, 14);
  Dec(P^.Position);
  SetKeyCode(0);
  if IsMatchOn <> 0 then
    FindMarks;
end;

{ AC52 }
procedure ResetPosition(Player: Word);
var
  P: ^TPlayer;
begin
  if Player = 0 then
    Exit;
  P := @Players^[Player];
  if P^.Age > 17 then
    P^.Position := P^.OwnPosition;
  if IsMatchOn <> 0 then
    FindMarks;
end;

function RowOf(Slot: Byte): Word;
begin
  RowOf := Slot + Ord(Slot > 11) + Ord(Slot > 14) + 1;
end;

{ AC87 }
procedure DrawSkills(var Squad: TSquad; Mode: Byte);
begin
  DrawSquadList(Squad);
  DrawScreen(MoveKeysLabel, WorkPage);
  DrawPlayerPanel(Squad[SkillsLine]);
  case Mode of
    0: DrawScreen(EscapeExitsLine, WorkPage);
    1: DrawScreen(SquadKeysLine, WorkPage);
    2:
      begin
        DrawScreen(EscapeExitsLine, WorkPage);
        DrawScreen(BuyPlayerKeyLabel, WorkPage);
      end;
  end;
  Highlight(RowOf(SkillsLine), 59, 14);
end;

{ AD43 }
procedure ShowSkills(var Club: TClub; Mode: Byte); [public, alias: 'ShowSkills'];
var
  Key: Byte;
begin
  repeat
    DrawSkills(Club.Squad, Mode);
    ShowWorkPage;
    ReadKey;
    Key := KeyCode;
    TNibbles(KeyCopy)[0] := Key;
    if (Key >= KeyLeft) and (Key <= KeyRight) then
      SetKeyCode(0);
    StepByteRound(SkillsLine, 20);
    SetKeyCode(Lo(KeyCopy));
    if KeyCode = KeyInsert then
      SwapViews;
  until (KeyCode = KeyEscape) or (KeyCode = KeyEnter);
end;

{ B271. A player's own instructions; during a match also the man he marks. }
procedure EditOrders(Player, Slot: Word);
var
  R: ^TPlayerRecord;
  CanMark: Byte;

  { B0F5. The next opponent, after the last one nobody. }
  procedure StepMarked;
  var
    Side: Byte;
    I: Word;
    P: PMatchPlayer;
    C: PClub;
  begin
    Side := Ord(Players^[Player].Club = MatchClubs[1]);
    if Players^[Player].Position < 2 then
      ClearBit(MarksMan, R^.Flags)
    else
    begin
      P := @MatchPlayers[SideStarts[Side] + Slot];
      C := ClubOf(Other(Side));
      I := 0;
      if BitSet(MarksMan, R^.Flags) then
      begin
        I := 12;
        repeat
          Dec(I);
          if I = 1 then
            Break;
        until C^.Squad[I] = P^.Marked;
      end;
      repeat
        Inc(I);
        if I > 11 then
          I := 0;
        if I < 2 then
          Break;
      until not CannotPlay(MatchPlayers[SideStarts[Other(Side)] + I].Player);
      if I = 0 then
        ClearBit(MarksMan, R^.Flags)
      else
        SetBit(MarksMan, R^.Flags);
      if I > 1 then
        P^.Marked := C^.Squad[I]
      else
        P^.Marked := 0;
    end;
    FindMarks;
  end;

begin
  R := RecordOf(Player);
  OtherPlayerView := 0;
  DrawScreen(InstructionsScreen, WorkPage);
  DrawScreen(BlankBottomLine, WorkPage);
  CanMark := 0;
  if (IsMatchOn <> 0) and (Players^[Player].Position > 1) and (SkillsLine < 12) then
    CanMark := Ord(not CannotPlay(Player));
  if (OrdersLine = 5) and (CanMark = 0) then
    OrdersLine := 1;
  repeat
    DrawPlayerPanel(Player);
    Highlight(OrdersLine + 13, 2, 35);
    ShowAndStep(OrdersLine, CanMark + 4);
    if KeyCode = KeyEnter then
      if OrdersLine = 5 then
        StepMarked
      else if not BitSet(OrdersLine + 4, R^.Orders) then
      begin
        SetBit(OrdersLine + 4, R^.Orders);
        ClearBit(OrdersLine, R^.Orders);
      end
      else if not BitSet(OrdersLine, R^.Orders) then
        SetBit(OrdersLine, R^.Orders)
      else
      begin
        ClearBit(OrdersLine + 4, R^.Orders);
        AssignBit(OrdersLine, R^.Orders, BitSet(OrdersLine, Clubs^[Players^[Player].Club].Tactics));
      end;
  until (KeyCode = KeyEscape) or (KeyCode = KeyInsert);
  if KeyCode = KeyInsert then
    SwapViews;
end;

{ C0A3. Years, wage, class and a fee; the player answers two to four offers. }
function MakeContract(Player: Word; Price: LongInt): Boolean; [public, alias: 'MakeContract'];
var
  P: ^TPlayer;
  R: ^TPlayerRecord;
  Name: string10;
  Years, Wage, Line, Offers, MostOffers: Byte;
  WantedWage: Word;
  Fee, WantedFee: LongInt;
  IsStar, IsAccepted: Boolean;

  { BBE2 }
  procedure DrawContractOffer;
  var
    S: string10;
  begin
    DrawScreen(ContractScreen, WorkPage);
    DrawScreen(BlankBottomLine, WorkPage);
    if Line = 5 then
      DrawScreen(OfferContractBox, WorkPage);
    DrawTextIn(PositionColours[P^.OwnPosition], Chr(PlayerInitials^[Player]), 4, 59, WorkPage);
    Surname(Name, Player);
    DrawText(Name, 4, 61, WorkPage);
    FillColour(@WorkPage^[7, YearColumns[Years]], $70, 1);
    NumberText(S, WageOf(Wage));
    DrawTextIn(ChosenColours[Ord(Line = 2)], S, 10, 59, WorkPage);
    FillColour(@WorkPage^[13, ClassColumns[Ord(IsStar)]], $70, Ord(IsStar) + 2);
    NumberText(S, Fee);
    DrawTextIn(ChosenColours[Ord(Line = 4)], S, 16, 59, WorkPage);
    FillColour(@WorkPage^[OfferRows[Line], 58], 14, 22);
    DrawTextIn(14, #16, OfferRows[Line], 56, WorkPage);
  end;

  { BD5B }
  procedure ChangeOffer;
  begin
    case Line of
      1:
        begin
          if KeyCode = KeyLeft then
            SetKeyCode(KeyUp)
          else if KeyCode = KeyRight then
            SetKeyCode(KeyDown);
          StepByteRound(Years, 4);
        end;
      2:
        begin
          if KeyCode = KeyUp then
            SetKeyCode(KeyDown)
          else if KeyCode = KeyDown then
            SetKeyCode(KeyUp);
          StepByteRound(Wage, 255);
        end;
      3: IsStar := not IsStar;
      4:
        if (KeyCode >= KeyUp) and (KeyCode <= KeyPageDown) then
        begin
          Inc(Fee, ContractSteps[KeyCode]);
          if Fee < 0 then
            Fee := 0
          else if Fee > MostOffered then
            Fee := MostOffered;
        end;
    end;
  end;

  { BEA4 }
  procedure AnswerOffer;
  var
    Offered: LongInt;
  begin
    IsAccepted := True;
    Surname(Name, Player);
    if ActiveClub = P^.Club then
      IsAccepted := not ReportIf((P^.Club = ActiveClub) and IsAboveClub(Player, ActiveClub),       { BAF6 }
        'REJECTED: ' + Name + ' wants to leave');
    if not IsAccepted then
    begin
      Offers := MostOffers;
      Exit;
    end;
    Offered := WageOf(Wage) * Season + Fee div Years;
    IsAccepted := not ReportIf(Offered < WageOf(WantedWage) * Season + WantedFee div 4,
      'REJECTED: not enough money offered');
    if IsAccepted then
      IsAccepted := not ReportIf((P^.Skill > 180) and not IsStar and (P^.Nature <> 8), 'REJECTED: internationals demanded');
    if IsAccepted then
      IsAccepted := not IsMoneyRefused(GameState^.ActiveManager, WageOf(Wage) * Season + Fee + Price);
    if IsAccepted then
      ShowMessage('CONTRACT ACCEPTED');
  end;

  { C056 }
  procedure Tell(const Screen);
  begin
    DrawScreen(Screen, WorkPage);
    DrawScreen(PressAnyKeyLine, WorkPage);
    ShowWorkPage;
    ReadKey;
  end;

begin
  MakeContract := False;
  if Player = 0 then
    Exit;
  P := @Players^[Player];
  R := RecordOf(Player);
  Surname(Name, Player);
  if ReportIf(P^.Age < 18, Name + ' is not 18 yet') then
    Exit;
  OtherPlayerView := 0;
  DrawPlayerPanel(Player);
  if P^.Age > P^.PeakAge then
    Years := 1
  else
    Years := Byte(RandomNumber(4));
  if R^.ContractWeeks > 10 then
    Wage := Byte(Max(R^.Wage, P^.Skill))
  else
    Wage := P^.Skill;
  WantedWage := SkillGuess(Player);
  if R^.ContractWeeks > 10 then
    WantedWage := Word(Max(WantedWage, Wage));
  IsStar := BitSet(International, R^.Flags);
  if (R^.ContractWeeks >= Season) and (ActiveClub = P^.Club) then
  begin
    Fee := 0;
    WantedFee := 0;
  end
  else
  begin
    Fee := PriceStep(P^.Skill);
    WantedFee := PriceStep(WantedWage);
  end;
  Offers := 0;
  MostOffers := Byte(RandomNumber(3) + 2);
  repeat
    Inc(Offers);
    Line := 1;
    repeat
      DrawContractOffer;
      ShowWorkPage;
      ReadKey;
      case KeyCode of
        KeyInsert:
          begin
            SwapViews;
            DrawPlayerPanel(Player);
          end;
        KeyEnter:
          if Line <> 5 then
          begin
            SetKeyCode(KeyDown);
            StepByte(Line, 5);
          end;
        KeyEscape:
          begin
            if Line = 1 then
              Exit;
            SetKeyCode(KeyUp);
            StepByte(Line, 5);
          end;
      else
        ChangeOffer;
      end;
    until (Line = 5) and (KeyCode = KeyEnter);
    AnswerOffer;
  until IsAccepted or (Offers = MostOffers);
  MakeContract := IsAccepted;
  if not IsAccepted then
    Tell(DisagreementBox)
  else
  begin
    Tell(AgreementBox);
    GiveContract(Player, Byte(Years * Season), Wage, IsStar);
    Inc(Managers^[GameState^.ActiveManager].Contracts, Fee);
  end;
end;

{ C358 }
procedure TakeOffList(Player: Word);
var
  R: ^TPlayerRecord;
begin
  if Player = 0 then
    Exit;
  if Players^[Player].Age < 18 then
    Exit;
  if ReportIf(IsOverdrawn(GameState^.ActiveManager), 'Your chairman won''t let you') then
    Exit;
  R := RecordOf(Player);
  if R^.ContractWeeks <> 0 then
    R^.ContractStatus := 0
  else
    MakeContract(Player, 0);
end;

{ CBEA. Mode: the squad shown first, 1 the first, 2 the second. }
procedure ManageSquad(Mode: Byte); [public, alias: 'ManageSquad'];
var
  Squads: array[1..2] of PSquad;
  C: PClub;
  Shown, From, Side: Byte;
  HasChosen, IsDone: Boolean;
  Chosen, I: Word;

  function PlayerHere: Word;
  begin
    PlayerHere := Squads[Shown]^[SkillsLine];
  end;

  { C3C6. Enter at two places exchanges their players. }
  procedure Exchange;
  begin
    if HasChosen then
    begin
      HasChosen := False;
      SwapBytes(Squads[Shown]^[SkillsLine], Squads[From]^[Chosen], 2);
      if IsMatchOn <> 0 then
        SortTeams
      else
        PickTeam(C^, ActiveClub);
    end
    else if PlayerHere <> 0 then
    begin
      Chosen := SkillsLine;
      From := Shown;
      HasChosen := True;
    end;
  end;

  { C860. The same during a match: one from the pitch, one from the bench. }
  procedure ExchangeInMatch;
  var
    Bench, Field, I: Word;
    Squad: PSquad;
    Name: string10;
    R: ^TPlayerRecord;
  begin
    Squad := Squads[1];
    if not HasChosen then
    begin
      if ReportIf(Squad^[SkillsLine] = 0, 'There is no player here') then
        Exit;
      if ReportIf((SubstitutesLeft[Side] = 0) and (Players^[Squad^[SkillsLine]].Position <> 0),
        'Your final substitute must be a goalkeeper') then
        Exit;
      Chosen := SkillsLine;
      HasChosen := True;
      Exit;
    end;
    HasChosen := False;
    if ReportIf((SkillsLine < 12) = (Chosen < 12), 'Illegal substitution') then
      Exit;
    Bench := Word(Max(SkillsLine, Chosen));
    Field := Word(Min(SkillsLine, Chosen));
    if Players^[C^.Squad[Bench]].OwnPosition = 0 then
      for I := 1 to 11 do
        if I <> Field then
          if ReportIf(not CannotPlay(C^.Squad[I]) and (Players^[C^.Squad[I]].OwnPosition = 0),
            'You cannot have two goalkeepers on the pitch') then
            Exit;
    Surname(Name, Squad^[Bench]);
    if ReportIf(CannotPlay(Squad^[Bench]), Name + ' cannot play') then
      Exit;
    R := RecordOf(Squad^[Field]);
    if ReportIf(BitSet(SentOff, R^.Flags), 'Nice try') then
      Exit;
    SwapBytes(Squad^[SkillsLine], Squad^[Chosen], 2);
    SwapBytes(Marks[Side, SkillsLine], Marks[Side, Chosen], 2);
    SwapBytes(KeptConfidence[Side, SkillsLine], KeptConfidence[Side, Chosen], 1);
    BringOn(Side, SideStarts[Side] + Field, Bench);
    IsSubstitutionAsked := 0;
  end;

  { C4CD. The menu of one player. }
  procedure ShowPlayerMenu(Player: Word);
  var
    IsDone: Boolean;
    CanChoose: array[1..8] of Byte;
    I: Word;
    P: ^TPlayer;
    R: ^TPlayerRecord;
    Name: string[15];

    { C4B3 }
    procedure Choose(Line: Byte);
    begin
      TNibbles(KeyCopy)[0] := KeyCode;
      PlayerMenuLine := Line;
      SetKeyCode(KeyEnter);
    end;

  begin
    OtherPlayerView := 0;
    IsDone := False;
    P := @Players^[Player];
    R := RecordOf(Player);
    repeat
      FillBytes(CanChoose, SizeOf(CanChoose), 1);
      for I := 4 to 7 do
        if MatchStarted <> 0 then
          CanChoose[I] := 0;
      if P^.OwnPosition = 0 then
        CanChoose[1] := 0;
      if R^.ContractStatus = Listed then
        CanChoose[3] := 0
      else
        CanChoose[4] := 0;
      for I := 2 to 6 do
        if I <> 5 then
          if P^.Age < 18 then
            CanChoose[I] := 0;
      if R^.ContractStatus = Trialist then
        CanChoose[7] := 0;
      DrawScreen(EscapeExitsLine, WorkPage);
      DrawScreen(PlayerMenuScreen, WorkPage);
      DrawPlayerPanel(Player);
      Surname(Name, Player);
      DrawTextIn(Byte(NameColour(Player, P^.Position)), Chr(PlayerInitials^[Player]) + ' ' + Name, 3, 60, WorkPage);
      Highlight(MenuRows[PlayerMenuLine], 59, 17);
      for I := 1 to 8 do
        DrawTextIn(14, Chr(SwitchMarks[CanChoose[I]]), MenuRows[I], 77, WorkPage);
      ShowAndStep(PlayerMenuLine, 8);
      if KeyCode = KeyGreyMinus then
        Choose(1)
      else
        case UpperKey of
          Ord('R'): Choose(1);
          Ord('C'): Choose(2);
          Ord('S'): Choose(3);
          Ord('U'): Choose(4);
          Ord('T'): Choose(5);
          Ord('N'): Choose(6);
          Ord('F'): Choose(7);
          KeyEnter:
            if PlayerMenuLine = 1 then
              TNibbles(KeyCopy)[0] := KeyGreyMinus;
        end;
      case KeyCode of
        KeyEscape: IsDone := True;
        KeyInsert: SwapViews;
        KeyEnter:
          if CanChoose[PlayerMenuLine] <> 0 then
            case PlayerMenuLine of
              1: StepPosition(Player, Lo(KeyCopy) = KeyGreyMinus);
              2: ResetPosition(Player);
              3: OfferForSale(Player);
              4: TakeOffList(Player);
              5: EditOrders(Player, SkillsLine);
              6: MakeContract(Player, 0);
              7:
                begin
                  SackPlayer(Squads[Shown]^, SkillsLine);
                  IsDone := True;
                end;
              8: IsDone := True;
            end;
      end;
    until IsDone;
    SetKeyCode(0);
  end;

  procedure DrawState;
  begin
    if MatchStarted <> 0 then
      if IsMatchOver <> 0 then
        DrawTextIn(3, '              ', 25, 1, WorkPage)
      else if ReplacementsLeft(Side) = 0 then
        DrawTextIn(3, 'NO MORE SUBS  ', 25, 1, WorkPage)
      else if IsStopped <> 0 then
        DrawTextIn(3, 'MAKE SUBSTITUTION', 25, 4, WorkPage)
      else if IsSubstitutionAsked = 0 then
        DrawTextIn(3, 'REQUEST SUBSTITION', 25, 4, WorkPage)
      else
      begin
        DrawTextIn(3, 'CANCEL SUB REQUESTED', 25, 4, WorkPage);
        DrawScreen(SubstitutionRequestedLabel, WorkPage);
      end;
    if MatchStarted = 0 then
      if Shown = 1 then
        DrawScreen(ReservesLabel, WorkPage)
      else
        DrawScreen(FirstTeamLabel, WorkPage);
    if HasChosen then
    begin
      DrawScreen(PutHereLabel, WorkPage);
      if (Shown = From) or (MatchStarted <> 0) then
        if SkillsLine <> Chosen then
          FillColour(@WorkPage^[RowOf(Byte(Chosen)), 59], Byte(-$71), 14);
    end;
    if Shown = 2 then
      DrawScreen(ReservesTitle, WorkPage);
  end;

  procedure PressEnter;
  begin
    if MatchStarted = 0 then
      Exchange
    else if (IsStopped <> 0) and (ReplacementsLeft(Side) > 0) then
      ExchangeInMatch
    else if (IsSubstitutionAsked = 0) and (ReplacementsLeft(Side) > 0) then
      IsSubstitutionAsked := 1
    else
      IsSubstitutionAsked := 0;
  end;

begin
  C := @Clubs^[ActiveClub];
  if IsMatchOn = 0 then
    PickTeam(C^, ActiveClub);
  HasChosen := False;
  Shown := Mode;
  Squads[1] := @C^.Squad;
  Squads[2] := @GameState^.SecondSquad[GameState^.ActiveManager];
  Side := 0;
  if MatchStarted <> 0 then
  begin
    Side := Ord(ActiveClub <> MatchClubs[0]);
    SkillsLine := 1;
  end;
  repeat
    DrawSkills(Squads[Shown]^, 1);
    DrawState;
    ShowWorkPage;
    ReadKey;
    IsDone := (KeyCode = KeyEscape) and not HasChosen;
    if HasChosen and (KeyCode = KeyEscape) then
      HasChosen := False;
    if KeyCode = KeyGreyMinus then
      StepPosition(PlayerHere, True)
    else if KeyCode = Ord('R') then
      StepPosition(PlayerHere, False)
    else
      case UpperKey of
        KeyEnter: PressEnter;
        KeyLeft, KeyRight:
          if MatchStarted = 0 then
            StepByteRound(Shown, 2);
        KeySpace:
          if PlayerHere <> 0 then
            ShowPlayerMenu(PlayerHere);
        Ord('C'): ResetPosition(PlayerHere);
        Ord('T'):
          if PlayerHere <> 0 then
            EditOrders(PlayerHere, SkillsLine);
        Ord('H'):
          if not ReportIf(MatchStarted <> 0, 'Cannot hire youths after match has started') then
          begin
            Shown := 2;
            TakeTrialist(GameState^.ActiveManager, ActiveClub);
            if NewTrialist <> 0 then
              SetTrialLength;
          end;
        Ord('F'):
          if MatchStarted = 0 then
            if PlayerHere <> 0 then
              SackPlayer(Squads[Shown]^, SkillsLine);
        Ord('S'): OfferForSale(PlayerHere);
        Ord('U'): TakeOffList(PlayerHere);
        Ord('N'): MakeContract(PlayerHere, 0);
        KeyInsert: SwapViews;
      else
        if MatchStarted <> 0 then
          StepByteRound(SkillsLine, LastUsableSlot)
        else
          StepByteRound(SkillsLine, 20);
      end;
  until IsDone;
  C^.SquadCount := 0;
  for I := 1 to 20 do
    if C^.Squad[I] <> 0 then
      Inc(C^.SquadCount);
  for I := 1 to 20 do
    if Squads[2]^[I] <> 0 then
      Inc(C^.SquadCount);
  PickTeam(PClub(Squads[2])^, ActiveClub);
end;

{ ---- The dialog before and during a match ---- }

{ B42E }
procedure FindManOfTheMatch;
var
  Side: ShortInt;
  I: Word;
  Best: Integer;
  P: ^TPlayer;
begin
  Best := 60;
  for Side := 0 to 1 do
    for I := 1 to 20 do
    begin
      if Marks[Side, I] > 5000 then
        Dec(Marks[Side, I], DidNotStart);
      if Marks[Side, I] > Best then
      begin
        ManOfTheMatch := ClubOf(Side)^.Squad[I];
        Best := Marks[Side, I];
      end;
    end;
  if ManOfTheMatch = 0 then
    Exit;
  P := @Players^[ManOfTheMatch];
  if IsManaged(P^.Club) then
    if P^.Age > 17 then
      MenOfTheMatch[Ord(P^.Club <> ManagerClubs[1]) + 1] := ManOfTheMatch;
end;

{ B570. The confidence of the match becomes the players' own; a forward (13) without a goal loses three. }
procedure StoreConfidence;
var
  Side: ShortInt;
  I, Player: Word;
  R: ^TPlayerRecord;

  { B52C }
  function HasNotScored: Boolean;
  var
    I: Word;
  begin
    HasNotScored := True;
    for I := 1 to 11 do
      if MatchScorers[Side, I].Player = Player then
        HasNotScored := False;
  end;

begin
  for Side := 0 to 1 do
    for I := 1 to 20 do
    begin
      Player := ClubOf(Side)^.Squad[I];
      if Player <> 0 then
      begin
        R := RecordOf(Player);
        R^.Confidence := ShortInt(KeptConfidence[Side, I]);
      end;
    end;
  for Side := 0 to 1 do
    for I := 1 to 11 do
    begin
      Player := ClubOf(Side)^.Squad[I];
      if Player = 0 then
        Continue;
      if Players^[Player].Position <> 13 then
        Continue;
      if Marks[Side, I] < 5000 then
        if HasNotScored then
        begin
          R := RecordOf(Player);
          R^.Confidence := Clamp1To32(ShortInt(R^.Confidence - 3));
        end;
    end;
end;

{ B6BD }
function AskTaker(Side: ShortInt; Kind: Byte): Word;
var
  C: PClub;
  I, Chosen: Word;
  Line, View: Byte;
  IsDone, IsSkipped: Boolean;

  function CanTake: Boolean;
  begin
    CanTake := False;
    if not CannotPlay(SetPieceTakers[Side, Kind]) then
      CanTake := TakerSlot(Side, Kind) <= 11;
  end;

begin
  C := ClubOf(Side);
  if GameState^.Options[4] then
  begin
    if Kind = 1 then
      SetPieceTakers[Side, 1] := BestCaptain(Side)
    else
      ChooseTaker(Side, TakerSkills[Kind], Kind);
    AskTaker := SetPieceTakers[Side, Kind];
    Exit;
  end;
  KeptScreen^ := VisiblePage^;
  View := OtherPlayerView;
  OtherPlayerView := Ord(Kind <> 1);
  Line := 0;
  if Kind = 1 then
    if not CanTake then
      SetPieceTakers[Side, 1] := BestCaptain(Side);
  if not CanTake then
    ChooseTaker(Side, TakerSkills[Kind], Kind);
  for I := 1 to 11 do
    if SetPieceTakers[Side, Kind] = C^.Squad[I] then
      if not CannotPlay(C^.Squad[I]) then
        Line := Byte(I);
  if Line <> 0 then
    Chosen := C^.Squad[Line]
  else
  begin
    Chosen := 0;
    Line := 1;
  end;
  repeat
    SetKeyCode(0);
    DrawScreen(FirstTeamScreen, WorkPage);
    DrawScreen(SelectTakerLine, WorkPage);
    DrawScreen(TakerNameBox, WorkPage);
    if Kind <> 1 then
      DrawScreen(TakerKeysLabel, WorkPage);
    DrawClubName(MatchClubs[Side], 23, 60);
    for I := 1 to 11 do
      DrawListedPlayer(C^.Squad[I], I + 1, 60);
    DrawPlayerPanel(C^.Squad[Line]);
    Highlight(Line + 1, 59, 14);
    DrawTextIn(3, SetPieceNames[Kind], 25, 11, WorkPage);
    if Kind = 1 then
      DrawText('       ', 25, 19, WorkPage);
    DrawText(SetPieceNames[Kind], 20, 62, WorkPage);
    ShowWorkPage;
    WaitSeconds(10);
    if not KeyPressed then
      IsDone := True
    else
    begin
      ReadKey;
      IsDone := (KeyCode = KeyEscape) or (KeyCode = KeyEnter);
    end;
    IsSkipped := False;
    if KeyCode = KeyInsert then
    begin
      SwapViews;
      IsSkipped := True;
    end
    else if (KeyCode = KeySpace) and (Kind <> 1) then
    begin                                        { a look at the pitch }
      VisiblePage^ := KeptScreen^;
      DrawScreen(PressAnyKeyLine, VisiblePage);
      ReadKey;
      IsSkipped := True;
    end;
    if not IsSkipped then
      if UpperKey = Ord('C') then
      begin
        if Kind = 1 then
          SetPieceTakers[Side, 1] := BestCaptain(Side)
        else
          ChooseTaker(Side, TakerSkills[Kind], Kind);
        Chosen := SetPieceTakers[Side, Kind];
        IsDone := True;
      end
      else if KeyCode = KeyEnter then
        if not CannotPlay(C^.Squad[Line]) then
        begin
          Chosen := C^.Squad[Line];
          IsDone := True;
        end;
    StepByteRound(Line, 11);
  until IsDone;
  VisiblePage^ := KeptScreen^;
  AskTaker := Chosen;
  OtherPlayerView := View;
end;

{ DA3B }
procedure DrawPitch;
var
  Side: ShortInt;
  S: string[20];
  Upper: string;
begin
  DrawScreen(PitchScreen, WorkPage);
  DrawScreen(MatchKeysLine, WorkPage);
  DrawScreen(ClockDigits, WorkPage);
  for Side := 0 to 1 do
  begin
    GetUpperText(Upper, NameOf(Side)^);
    DrawTextIn(SideColours[Side], Upper, PitchClubRows[Side], 2, WorkPage);
  end;
  GetMatchKind(S);
  GetUpperText(Upper, S);
  DrawTextIn(5, Upper, 1, 42, WorkPage);
  ShowScore(WorkPage);
  NumberText(S, Crowd);
  DrawRightIn(6, S, 3, 27, WorkPage);
  MoveBytes(WorkPage^, PitchView^, SizeOf(TScreenPage));
end;

{ D5D0. Team views, squads, tactics and statistics until both teams can play. Keep: the display comes back. }
procedure ShowMatchDialog(Keep: Boolean);
var
  Side, I: ShortInt;
  Club, Line: Byte;
  IsDone: Boolean;
  S: string[20];

  { D1D7 }
  procedure ShowOneSquad;
  begin
    if Club = ManagerClubs[1] then
    begin
      GameState^.ActiveManager := 1;
      ManageSquad(1);
    end
    else if Club = ManagerClubs[2] then
    begin
      GameState^.ActiveManager := 2;
      ManageSquad(1);
    end
    else
      ShowSkills(Clubs^[Club], 0);
  end;

  { D298. A manager's eleven: complete and able before the start, one goalkeeper, at most three of a kind. }
  function CanStart: Boolean;
  var
    Kept, I, Player: Word;
    Side: ShortInt;
    Counts: array[0..14] of Byte;                { the last for empty places }
    IsGood: array[0..1] of Boolean;
    Name: string[15];
    IsBad: Boolean;
  begin
    Kept := Club;
    for Side := 0 to 1 do
      IsGood[Side] := not IsManaged(MatchClubs[Side]);
    for Side := 0 to 1 do
    begin
      if not IsManaged(MatchClubs[Side]) then
        Continue;
      Club := Lo(MatchClubs[Side]);
      Name := ClubNames^[Club];
      FillBytes(Counts, SizeOf(Counts), 0);
      IsGood[Side] := True;
      for I := 1 to 11 do
      begin
        Player := Clubs^[Club].Squad[I];
        if Player = 0 then
          Inc(Counts[14])
        else if not CannotPlay(Player) then
          Inc(Counts[Players^[Player].Position]);
        if MatchStarted = 0 then
          if CannotPlay(Player) then
            IsGood[Side] := False;
      end;
      if not IsGood[Side] then
      begin
        if not ReportIf(Counts[14] <> 0, Name + ' has insufficient players') then
          ReportIf(True, Name + ' has an ineligible player in the first team');
      end
      else
      begin
        IsBad := ReportIf(Counts[0] > 1, Name + ' has too many ' + PositionNames[0] + 's');
        if not IsBad then
          IsBad := ReportIf(Counts[0] = 0, Name + ' has no ' + PositionNames[0]);
        IsGood[Side] := not IsBad;
      end;
      I := 1;
      while IsGood[Side] and (I <= 13) do
      begin
        IsGood[Side] := not ReportIf(Counts[I] > 3, Name + ' has too many ' + PositionNames[I] + 's');
        Inc(I);
      end;
    end;
    CanStart := IsGood[0] and IsGood[1];
    Club := Byte(Kept);
  end;

begin
  if Keep then
    KeptScreen^ := VisiblePage^;
  SortTeams;
  Line := 3;
  Side := 1;
  if not IsManaged(Lo(MatchClubs[1])) then
    if IsManaged(Lo(MatchClubs[0])) then
      Side := 0;
  asm
    cld                              { as after the sets the original builds here }
  end;
  repeat
    Club := Lo(MatchClubs[Side]);
    if MatchStarted <> 0 then
      StatisticsPage^ := KeptView^
    else
      StatisticsPage^ := PitchView^;
    DrawTeamSheet(Club, False);
    DrawScreen(ClubKeysLine, WorkPage);
    DrawScreen(MatchDialogScreen, WorkPage);
    for I := 0 to 1 do
      DrawClubName(MatchClubs[I], DialogClubRows[I], 3);
    DrawClubName(Club, 1, 1);
    GetMatchKind(S);
    DrawTextIn(7, S, 3, 2, WorkPage);
    NumberText(S, ReplacementsLeft(Side));
    DrawRight(S, 10, 18, WorkPage);
    DrawClubName(MatchClubs[Other(Side)], DialogRows[1], 3);
    if IsManaged(Club) then
      FillColour(@WorkPage^[DialogRows[4], 2], 12, 17);
    if IsMatchOver <> 0 then
      DrawTextIn(14, 'CONTINUE ', 17, 3, WorkPage);
    Highlight(DialogRows[Line], 2, 17);
    ShowAndStep(Line, 4);
    IsDone := (KeyCode = KeyEscape) and (MatchStarted <> 0);
    if KeyCode = KeyInsert then
      NextClubView
    else if (UpperKey = Ord('T')) and IsManaged(Club) then
      EditTactics(Club)
    else if KeyCode = KeySpace then
      ShowOneSquad
    else if KeyCode = KeyEnter then
      case Line of
        1: Side := Other(Side);
        2: ShowMatchStatistics(True, False);
        3: IsDone := True;
        4:
          if IsManaged(Club) then
            EditTactics(Club);
      end;
    if IsDone then
      IsDone := CanStart;
  until IsDone;
  if MatchStarted <> 0 then
    VisiblePage^ := KeptScreen^;
  MatchStarted := 1;
  SortTeams;
end;

{ ---- Results without the pitch ---- }

{ D8FE. A tie without a winner: by the match, or by both legs. }
function IsUndecided(Club, Week: Word): Boolean;
var
  Kind: Byte;
begin
  Kind := FixtureOf(Club, Week)^.Kind;
  if (Kind = 3) or (Kind = 4) or ((Kind = 6) and (Week = 57)) or ((Kind = 7) and (Week = 48)) then
    IsUndecided := IsDraw(Club, Week)
  else
    IsUndecided := IsLevelOnAwayGoals(Club, FirstLegWeek(Week), Week);
end;

{ D97D. Each chance of a side has to pass the other's midfield, defence and goalkeeper. }
procedure DrawChances(Count: Word);
var
  I, Side: Word;

  function Beats(OwnLine, OtherLine: Word): Boolean;
  var
    Theirs: Integer;
  begin
    Theirs := Integer(RandomNumber(LineStrengths[OtherLine, Side xor 1]));
    Beats := Integer(RandomNumber(LineStrengths[OwnLine, Side])) > Theirs;
  end;

begin
  for I := 1 to Count do
    for Side := 0 to 1 do
      if Beats(2, 2) then
        if Beats(3, 1) then
          if Beats(3, 0) then
            Inc(Score[Side]);
end;

{ DB62. R: the rest of the match as a result, from the next moment the ball is in play. }
procedure AskResult;
begin
  if (IsHidden <> 0) or (MinutesLeft = 0) or (IsTimeUp <> 0) then
    Exit;
  if IsInPlay = 0 then
  begin
    if IsResultAsked = 0 then
      DrawTextIn(14, 'HANG ON ', 25, 30, VisiblePage);
    IsResultAsked := 1;
  end
  else
  begin
    IsHidden := 1;
    IsQuickResult := 1;
    IsResultAsked := 0;
    ShowMatchStatistics(False, True);
  end;
end;

{ DCFC. Every minute the whole result is drawn anew; a goal of it counts when its minute is now. }
procedure PlayHiddenMinute;
var
  Goals: array[0..1] of Byte;                    { so far, the first club's first }
  Minutes: array[0..1, 1..11] of Byte;
  I, Part, N, Slot: Word;
  HasGoal: Boolean;
  P: PMatchPlayer;
  R: ^TPlayerRecord;
  C: PClub;

  { DBC0. One of ten pairs of opponents may meet in a foul. }
  procedure DrawFoul;
  var
    Numbers: array[0..1] of Word;
    Side: Byte;
    Theirs, Skill: Word;
    A, B: PMatchPlayer;
  begin
    Slot := RandomNumber(10) + 1;
    Numbers[0] := Opposites[Slot] + SideStarts[0];
    Numbers[1] := Slot + SideStarts[1];
    if IsGone(MatchPlayers[Slot]) then
      Exit;
    if IsGone(MatchPlayers[Numbers[0]]) then
      Exit;
    Side := Ord(CoinFlip);
    A := @MatchPlayers[Numbers[Side]];
    B := @MatchPlayers[Numbers[Other(Side)]];
    Skill := SkillOf(14, B^);
    if SkillOf(6, A^) >= Skill then
      Exit;
    if not HasOrder(4, A^) then
      if not OneIn(20) then
        Exit;
    Theirs := RandomNumber(Hardness(B^.Player));
    if Integer(RandomNumber(Hardness(A^.Player))) <= Integer(Theirs) then
      Exit;
    Receiver := Byte(Numbers[Side]);
    Owner := Byte(Numbers[Other(Side)]);
    PunishFoul;
  end;

  { Side 0 is the first club here. }
  procedure FindGoals;
  var
    I, N: Word;
  begin
    for I := 0 to 1 do
      for N := 1 to Score[I] do
        Minutes[I, N] := Byte(RandomNumber(LastMinutes[Ord(PeriodEnd = 15)]));
    for I := 0 to 1 do
      for N := 1 to Score[I] do
        if not HasGoal then
          if Minutes[I, N] = Minute then
            if Goals[I] < 15 then
            begin
              C := ClubOf(Ord(I = 0));
              repeat
                Slot := ScorerSlots[RandomNumber(30)];
              until not CannotPlay(C^.Squad[Slot]);
              Inc(Goals[I]);
              Owner := Byte(SideStarts[Ord(I = 0)] + SquadSlot(C^.Squad[Slot], C^));
              AddGoal(Ord(I = 0), Owner, Minutes[I, N]);
              HasGoal := True;
            end;
  end;

begin
  KeptScreen^ := VisiblePage^;
  IsInPlay := 1;
  HasGoal := False;
  MinuteRounds := 0;
  Goals[0] := MatchGoals[1];
  Goals[1] := MatchGoals[0];
  FillBytes(Minutes, SizeOf(Minutes), 0);
  Word(Score) := 0;
  AddUpTeam(MatchClubs[1], 0, HomeAdvantage <> 0);
  AddUpTeam(MatchClubs[0], 1, False);
  DrawChances(ChanceCounts[Ord(PeriodEnd = 15)]);
  Part := 0;
  while Part <= 1 do
  begin
    if Score[Part] > Goals[Part] then
    begin
      Dec(Score[Part], Goals[Part]);
      FindGoals;
      if HasGoal then
        Break;
    end;
    Inc(Part);
  end;
  Word(Score) := Word(Goals);
  MatchGoals[1] := Score[0];
  MatchGoals[0] := Score[1];
  PackNibbles(Word(Score), Results^[MatchClubs[1]][GameState^.Week]);
  DrawClock(MinutesLeft, 3);
  ShowScore(VisiblePage);
  for I := 1 to 22 do
  begin
    P := @MatchPlayers[I];
    if IsGone(P^) then
      HideMarker(PMarker(P)^)
    else if MinutesLeft mod 5 = 0 then
    begin
      R := RecordOf(P^.Player);
      if R^.Energy > 1 then
        Dec(R^.Energy);
    end;
  end;
  if (Competitive <> 0) and not HasGoal then
    DrawFoul;
  if not HasGoal then
    CheckSubstitutes
  else
  begin
    ShowMatchStatistics(False, True);
    FinishGoal;
  end;
  ReadMatchKeys;
end;

{ ---- The games of a week ---- }

procedure SetWinner(Club, Week: Word);
var
  Fixture: PFixture;
begin
  Fixture := FixtureOf(Club, Week);
  Fixture^.Venue := Fixture^.Venue and $F + $80;
end;

{ E1EC. A manager's match from the dialog to the last statistics. }
procedure PlayManagersMatch(Club, Week: Word);
var
  Fixture: PFixture;
  Side: ShortInt;
  I, Last: Word;
  C: PClub;
  R: ^TPlayerRecord;

  procedure KeepScore;
  begin
    Score[0] := MatchGoals[1];
    Score[1] := MatchGoals[0];
    PackNibbles(Word(Score), Results^[Club][Week]);
  end;

  { E002 }
  procedure PlayParts;
  var
    Side: ShortInt;
    I: Word;
    Again: Boolean;
  begin
    for Side := 0 to 1 do
      for I := 1 to 11 do
        CountGame(ClubOf(Side)^.Squad[I]);
    PlayFirstHalf;
    LeaveThePitch;
    PlaySecondHalf;
    SpeakerOff;
    KeepScore;
    if IsTie <> 0 then
      if IsUndecided(Club, Week) then
      begin
        PlayExtraTime;
        PlaySecondExtraTime;
        KeepScore;
        IsReady := 0;
        if IsUndecided(Club, Week) then
        begin
          ShootOut;
          if MatchGoals[1] > MatchGoals[0] then
            SetWinner(Club, Week)
          else
            SetWinner(FixtureOf(Club, Week)^.Opponent, Week);
        end;
        SpeakerOff;
      end;
    if IsHidden <> 0 then
      Exit;
    if MatchGoals[1] <> MatchGoals[0] then
      CelebrateWin;
    LeaveThePitch;
    FindManOfTheMatch;
    IsMatchOver := 1;
    repeat
      DrawScreen(AfterMatchLine, VisiblePage);
      ReadKey;
      Again := True;
      case UpperKey of
        Ord('P'): PrintCommentary;
        KeySpace: BrowseCommentary;
        KeyEnter: ShowMatchDialog(True);
      else
        Again := False;
      end;
    until not Again;
  end;

begin
  StartTimer;
  Fixture := FixtureOf(Club, Week);
  MatchClubs[1] := Club;
  MatchClubs[0] := Fixture^.Opponent;
  IsTie := Ord(Fixture^.Venue shr 4 = 1);
  HomeAdvantage := Ord(Fixture^.Venue and $F = 1);
  FillDice;
  Word(MatchGoals) := 0;
  Word(HalfTimeGoals) := $FFFF;
  ChooseColours;
  FillCells(@Marks, 40, 55);
  FillBytes(KeptConfidence, SizeOf(KeptConfidence), 0);
  for Side := 0 to 1 do
    if not IsManaged(MatchClubs[Side]) then
    begin
      PickComputerTeam(MatchClubs[Side]);
      ResetOrders(MatchClubs[Side]);
      SetComputerTactics(Side);
    end;
  ManOfTheMatch := 0;
  Word(HasAttacked) := 0;
  Word(HasDefended) := 0;
  ResetMatch;
  CountCrowd;
  DrawPitch;
  IsMatchOn := 1;
  FillBytes(SetPieceTakers, SizeOf(SetPieceTakers), 0);
  IsResultAsked := 0;
  IsHidden := 0;
  IsQuickResult := 0;
  ShowMatchDialog(True);
  MatchView^ := PitchView^;
  KeptView^ := PitchView^;
  for Side := 0 to 1 do
  begin
    C := ClubOf(Side);
    for I := 1 to 20 do
      if C^.Squad[I] <> 0 then
      begin
        R := RecordOf(C^.Squad[I]);
        KeptConfidence[Side, I] := Byte(R^.Confidence);
      end;
    Last := SubstitutesLeft[Side] + 11;
    for I := 12 to Last do
      if SubstitutesLeft[Side] > 0 then
        if CannotPlay(C^.Squad[I]) then
          Dec(SubstitutesLeft[Side]);
  end;
  if not GameState^.WatchMatch then
  begin
    IsInPlay := 1;
    AskResult;
  end;
  PlayParts;
  KeptView^ := MatchView^;
  ShowMatchStatistics(WatchedClub <> Club, False);
  StoreConfidence;
  PrepareComputerTeams;
  MatchStarted := 0;
  IsMatchOn := 0;
  StopMatchTimer;
end;

{ EAB0. The managers' games first, then all the others, and clubs without a game a friendly nobody sees. }
procedure PlayGames(Week: Word); [public, alias: 'PlayGames'];
var
  I, Club: Word;
  Own, Theirs: Byte;
  IsReal: Boolean;                               { with the pitch }
  Fixture: PFixture;

  { E473 }
  function IsOpen(Club: Word): Boolean;
  var
    F: PFixture;
  begin
    F := FixtureOf(Club, Week);
    IsOpen := (F^.Opponent <> 0) and (F^.Venue and $F <> 0) and (F^.Venue shr 4 <= 1);
  end;

  { E5E9 }
  procedure PrepareGame(Shown: Boolean);
  begin
    Competitive := Ord((Fixture^.Kind <> 1) and (Fixture^.Kind <> 2) and (Fixture^.Kind <> 9));
    Word(Score) := 0;
    IsReal := Shown;
    MatchClubs[1] := Entrants[I];
    MatchClubs[0] := Fixture^.Opponent;
    HomeAdvantage := Ord(Fixture^.Venue and $F = 1);
  end;

  { E52C. The club's highest win and defeat. }
  procedure CheckResult(Club: Word);
  var
    H: ^TClubHistory;
    Margin, Record_: ShortInt;
    Goals: TNibbles;

    { E4C4 }
    procedure Keep(var G: TRecordGame);
    begin
      PackNibbles(Word(Score), G.Score);
      G.Opponent := FixtureOf(Club, Week)^.Opponent;
      G.Division := Byte(Clubs^[G.Opponent].Division);
    end;

  begin
    if Competitive = 0 then
      Exit;
    Margin := ShortInt(Score[0] - Score[1]);
    H := @ClubHistories^[Club];
    UnpackNibbles(H^.RecordWin.Score, Goals);
    Record_ := ShortInt(Goals[0] - Goals[1]);
    if (Margin > Record_) and (Margin > 0) then
    begin
      Keep(H^.RecordWin);
      Exit;
    end;
    UnpackNibbles(H^.RecordDefeat.Score, Goals);
    Record_ := ShortInt(Goals[0] - Goals[1]);
    if (Margin < Record_) and (Margin < 0) then
      Keep(H^.RecordDefeat);
  end;

  procedure MarkPlayed(Club: Word);
  var
    F: PFixture;
  begin
    F := FixtureOf(Club, Week);
    if F^.Venue shr 4 <> 8 then
      F^.Venue := F^.Venue and $F + $40;
  end;

  { E673 }
  procedure FinishGame;
  var
    Club, Opponent: Word;
  begin
    Club := Entrants[I];
    Opponent := Fixture^.Opponent;
    PackNibbles(Word(Score), Results^[Club][Week]);
    MarkPlayed(Club);
    MarkPlayed(Opponent);
    CheckResult(Club);
    AfterMatchForm(Club, Opponent);
    SwapBytes(Score[0], Score[1], 1);
    PackNibbles(Word(Score), Results^[Opponent][Week]);
    CheckResult(Opponent);
    Own := 255;                                  { counted during the match }
    Theirs := 255;
    if not IsReal then
    begin
      Own := Score[1];
      Theirs := Score[0];
    end;
    StepSquad(Club, Own, Theirs);
    StepSquad(Opponent, Theirs, Own);
    if Fixture^.Kind = 0 then
      CountLeagueGame(Club, Week)
    else if Fixture^.Kind = 6 then
      if IsGroupWeek(Week) then
        CountGroupGame(Club, Week);
  end;

  { E8ED }
  procedure DrawResultOnly;
  var
    Club: Word;
  begin
    Club := Entrants[I];
    AddUpTeam(Club, 0, Fixture^.Venue and $F = 1);
    AddUpTeam(Fixture^.Opponent, 1, False);
    DrawChances(8);
    if (Clubs^[Club].Division = 0) and (Clubs^[Fixture^.Opponent].Division = 0) then
      if (Score[0] > 1) and (Score[1] > 1) then
      begin
        Dec(Score[0]);
        Dec(Score[1]);
      end;
    PackNibbles(Word(Score), Results^[Club][Week]);
    if Fixture^.Venue shr 4 <> 1 then
      Exit;
    if not IsUndecided(Club, Week) then
      Exit;
    DrawChances(3);
    PackNibbles(Word(Score), Results^[Club][Week]);
    if not IsUndecided(Club, Week) then
      Exit;
    if OneIn(2) then
      SetWinner(Club, Week)
    else
      SetWinner(Fixture^.Opponent, Week);
  end;

begin
  WatchedClub := 0;
  MenOfTheMatch[1] := 0;
  MenOfTheMatch[2] := 0;
  ListGames(Week);
  for I := 1 to TransferCount do
  begin
    Fixture := FixtureOf(Entrants[I], Week);
    if IsOpen(Entrants[I]) then
      if EitherManaged(Entrants[I], Fixture^.Opponent) then
        WatchedClub := Entrants[I];
  end;
  for I := 1 to TransferCount do
  begin
    Fixture := FixtureOf(Entrants[I], Week);
    if IsOpen(Entrants[I]) then
      if EitherManaged(Entrants[I], Fixture^.Opponent) then
      begin
        PrepareGame(True);
        PlayManagersMatch(Entrants[I], Week);
        FinishGame;
      end;
  end;
  for I := 1 to TransferCount do
  begin
    Fixture := FixtureOf(Entrants[I], Week);
    if not IsOpen(Entrants[I]) then
      Continue;
    PrepareGame(False);
    PickComputerTeam(Entrants[I]);
    PickComputerTeam(Fixture^.Opponent);
    DrawResultOnly;
    FinishGame;
    DrawScreen(CalculatingResultsLine, WorkPage);
    FillColour(@WorkPage^[25], $70, I * 80 div TransferCount);
    VisiblePage^[25] := WorkPage^[25];
    if KeyPressed then
    begin
      ReadKey;
      WatchedClub := 0;
    end;
  end;
  if WeekKinds[Week] = 0 then
  begin
    DrawIncidents;
    for I := 81 to ClubCount do
    begin
      Club := ClubOrder[I];
      if FixtureOf(Club, Week)^.Opponent <> 0 then
        Continue;
      Score[0] := Byte(RandomNumber(4) - 1);
      Score[1] := Byte(RandomNumber(4) - 1);
      PickComputerTeam(Club);
      StepSquad(Club, Score[0], Score[1]);
    end;
  end;
  if WatchedClub <> 0 then
  begin
    DrawScreen(PressAnyKeyLine, VisiblePage);
    ReadKey;
  end;
  if WeekKinds[Week] <> 0 then
    for I := 1 to TransferCount do               { E874 }
      if FinalWeeks[FixtureOf(Entrants[I], Week)^.Kind] = Week then
        AwardCup(Entrants[I], Week);
end;

{ ED89 }
procedure InitMatchPages; [public, alias: 'InitMatchPages'];
begin
  CommentaryView := VisiblePage;
  MatchView := CommentaryView;
  StatisticsPage := WorkPage;
  Reserve(Pointer(PitchView), SizeOf(TScreenPage));
  KeptView := KeptScreen;
  StartClock := PWord(BiosTicks)^;
end;

end.
