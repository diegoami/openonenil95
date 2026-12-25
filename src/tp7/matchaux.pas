{ The match helpers: the whole of original unit 1994, for Turbo Pascal 7.0. The code is the original's byte for byte.

  The timer and the speaker, the score and the statistics, what moves on the pitch, and what a match does to the players. }
unit MatchAux;
{$G+,S-,R-,I-,B-,V-}
interface

uses
  Dos, GameData, Studio, Helpers, World, Screens, Compet;

type
  TPair = array[0..1] of Word;
  { The text page seen from the centre spot. }
  PPitch = ^TPitch;
  TPitch = array[-14..10, -39..40] of TCell;

  { What is drawn on the pitch: a player, a linesman, the referee, the flag. The numbers are the layout of TSign and
    TMarker in src/pas/gamedata.pas; the methods get the object as a hidden last parameter. }
  TSign = object                     { 7 bytes }
    Place, Shown: TPlace;            { Shown: where it was drawn last }
    Cell: Word;                      { character and colour }
    Pose: Byte;
    procedure MoveMarker;
    procedure HideMarker;
    procedure ResetMarker;
    procedure PlaceMarker(NewCell: Word; Spot: TPlace);
  end;
  TMarker = object(TSign)            { 15 bytes: the ball }
    AcrossStep, AlongStep: Integer;  { -2..2 }
    Steps: Word;                     { left to go }
    IsMoving, IsHigh: Boolean;
    procedure ResetBall;
    procedure MoveBall;
    function WeightedDistance: Word;
  end;

const
  MatchStarted: Byte = 0;
  ScorerGains: array[0..13] of ShortInt = (6, 5, 4, 3, 3, 2, 2, 2, 2, 1, 1, 1, 1, 1);  { confidence for a goal }
  MinuteLength: Byte = 32;           { rounds of a minute }
  HomeAdvantage: Byte = 1;
  IsTie: Byte = 1;                   { a winner is needed }
  NoPlace: TPlace = (Across: 0; Along: 0);
  OffPitch: TPlace = (Across: 11; Along: 0);  { a player who is not there }
  TunnelPlace: TPlace = (Across: -8; Along: 0);
  BenchPlace: TPlace = (Across: -9; Along: 0);
  GoalPlace: TPlace = (Across: 0; Along: 38);
  { characters that stand for a man on the pitch }
  FigureCells: set of Char = [#1, #2, #16, #17, '$', '0'..'9', 'A'..'Z', #128, #140..#143, #146..#151, #155..#157];
  SideStarts: array[0..1] of Byte = (11, 0);  { numbers before a side's first player }
  SubstitutesAllowed: array[0..1] of Byte = (9, 2);
  TimerDivider: Word = 0;            { 1..64 in TimerTick }
  NoteTicks: Word = 100;             { ticks per unit of a whistle }
  NoteShift: Byte = 0;               { added to the note }
  { columns of the match statistics by club: its name, its scorers, its counts }
  StatisticsClubColumns: array[0..1] of Byte = (45, 22);
  ScorerColumns: array[0..1] of Byte = (61, 2);
  CountColumns: array[0..1] of Byte = (57, 37);
  CountColours: array[0..9] of Byte = (2, 2, 2, 7, 7, 7, 4, 4, 4, 0);  { by row of the match statistics }
  BallShapes: array[0..1] of Byte = (7, 9);  { on the ground and in the air }
  FitnessLimits: array[0..1] of Byte = (32, 25);  { 1 from four years after the peak age }
  ConfidenceRisks: array[0..1] of Byte = (4, 2);  { in the second squad, a week; 1 for youths }
  { what a player's skill has to beat to score in a result, by position }
  ScoringResistance: array[1..13] of Word = (800, 500, 600, 600, 450, 550, 550, 550, 250, 320, 320, 50, 50);

var
  IsHidden: Byte;                    { the match is not shown }
  IsQuickResult: Byte;
  ReserveByPosition: array[0..13] of Byte;  { slot in a squad }
  WatchedClub: Byte;                 { the last club with a manager's match in the week }
  Score: array[0..1] of Byte;        { of the match just played, the first club's first }
  MatchDelay: Word;                  { counted down by TimerTick, waited for }
  MatchView: PPitch;                 { page the players and the ball are drawn on }
  StatisticsPage: PPitch;
  PitchView: PPitch;                 { page without players, the source of restored cells }
  KeptView: PPitch;                  { the pitch while something else is shown }
  CommentaryView: Pointer;
  ThrowInTaker: Byte;                { cannot be offside }
  Owner: Byte;                       { number of the player on the ball }
  Receiver: Byte;                    { number of the player the ball goes to; 0 = none }
  OffsidePlayer: Byte;
  NearestBehind: array[0..1] of Byte;  { by side, the nearest between ball and own goal }
  Nearest: array[0..1] of Byte;      { by side, the nearest to the ball }
  BallTarget: TPlace;
  SpotPlace: TPlace;                 { where play goes on }
  OffsidePlace: TPlace;
  PeriodEnd: ShortInt;               { minutes left at the end of a period }
  FirstSide: ShortInt;               { kicks off }
  MinutesLeft: Word;
  MinuteRounds: Word;
  Minute: Word;
  InjuryTime: Word;
  IsReady: Byte;                     { the taker of a set piece }
  IsPenalty: Byte;
  IsInPlay: Byte;
  IsTimeUp: Byte;
  IsStopped: Byte;                   { substitutes may come on }
  KickKind: Byte;
  IsFlagUp: Byte;
  IsFlagTold: Byte;
  UnreadCount: Word;                      { less in every round after a half, a near miss and the start; decides nothing }
  LabelStyle: ^Byte;                 { a byte 0..4: what is drawn for a player }
  MatchGoals: array[0..1] of Byte;   { score of each side, printed }
  HalfTimeGoals: array[0..1] of Byte;  { printed in the "(half time" screen 1B10; FFh before half time }
  SideColours: array[0..1] of Byte;  { colour of each club name }
  KeeperColours: array[0..1] of Byte;
  HasAttacked: array[0..1] of Byte;
  HasDefended: array[0..1] of Byte;
  StartClock: Word;
  { rows of the match statistics: corners, free kicks, penalties, shots, on target, saves, fouls, bookings, red cards }
  MatchCounts: array[0..1, 0..9] of Byte;
  MatchScorers: array[0..1, 1..11] of TScorer;  { eleven rows of player and minute of each side }
  GoalsListed: array[0..1] of Byte;
  SideStrengths: array[0..1] of Word;  { of the opponents }
  raw_D12E: array[1..20] of Byte;    { no reference found }
  ManOfTheMatch: Word;               { player drawn in the MAN OF THE MATCH screen 1B30 }
  MenOfTheMatch: array[1..2] of Word;  { by manager }
  Marks: array[0..1, 1..20] of Integer;  { from 55 on; 10000 more: did not start }
  KeptConfidence: array[0..1, 1..20] of Byte;
  Possession: array[0..1] of Word;   { the Possession bar of the match statistics }
  Territory: array[0..1] of Word;    { the Territory bar of the match statistics }
  IsHeader: Byte;
  IsOnTarget: Byte;
  IsOwnGoal: Byte;
  HasManager: Byte;
  IsResultAsked: Byte;
  IsBoastful: array[0..1] of Byte;   { an over-confident player of the side keeps some of it }
  OldTimerVector: Pointer;           { INT 1Ch vector saved and restored }

procedure StopTimer;
procedure StartTimer;
procedure StopMatchTimer;
procedure WaitTicks(Ticks: Word);
procedure Beep(Frequency, Ticks: Word);
procedure PlayWhistle(Units: Word);
function FirstLegWeek(Week: Word): Word;
function IsSecondLeg(Club, Week: Word): Boolean;
procedure ShowScore(var Page: PScreenPage);
procedure ShowMatchStatistics(Wait, Keys: Boolean);
function Within39x9(Place: TPlace): Boolean;
function Within37x8(Place: TPlace): Boolean;
function LastUsableSlot: Word;
procedure ShowPercentage(Plain, Part, Whole, Row, Column: Word);
procedure SetTeamInstructions(Club: Word; Instructions: Byte);
procedure PrepareComputerTeams;
function PriceStep(Step: Word): LongInt;
function Clamp1To32(Value: ShortInt): ShortInt;
procedure AfterMatchForm(ClubA, ClubB: Word);
procedure StepPlayerFlags(Player: Word);
procedure Injure(Player: Word);
procedure RecoverIdleClubs;
procedure StepSecondSquad(Manager: Word);
procedure CountGame(Player: Word);
procedure StepSquad(ClubNo: Word; Scored: Integer; Conceded: Word);
function EitherManaged(ClubA, ClubB: Word): Boolean;

implementation

{ ---- Timer and speaker ---- }

{ 0000. INT 1Ch. It does not call the previous handler. }
procedure TimerTick; interrupt;
begin
  if MatchDelay > 0 then
    Dec(MatchDelay);
  if TimerDivider = 64 then
    TimerDivider := 1
  else
  begin
    Inc(TimerDivider);
    if BiosTicks^ > 0 then
      Dec(BiosTicks^);
  end;
end;

{ 0058 }
procedure HookTimer(Hook: Boolean);
begin
  if Hook then
    SetIntVec($1C, @TimerTick)
  else
    SetIntVec($1C, OldTimerVector);
end;

{ 0085 }
procedure SaveTimerVector;
begin
  GetIntVec($1C, OldTimerVector);
end;

{ 0096 }
procedure SetTimerRate(Divisor: Word); assembler;
asm
  mov al, $36
  out $43, al
  mov al, byte ptr Divisor
  out $40, al
  mov al, byte ptr Divisor + 1
  out $40, al
end;

{ 00AB }
procedure StopTimer;
begin
  SetTimerRate($FFFF);
  HookTimer(False);
end;

{ 00BA }
procedure StartTimer;
begin
  SaveTimerVector;
  HookTimer(True);
  SetTimerRate($400);
end;

{ 00CD }
procedure StopMatchTimer;
begin
  StopTimer;
end;

{ 00D6 }
procedure WaitTicks(Ticks: Word);
begin
  if GameState^.MatchDelay = 0 then
    Exit;
  MatchDelay := Ticks;
  repeat
  until KeyPressed or (MatchDelay = 0);
end;

{ 0100. A frequency of 0 is a division by zero. }
procedure PlayTone(Frequency: Word);
begin
  if not SoundOff then
  begin
    SpeakerOn;
    Frequency := 1193181 div Frequency;
    asm
      mov al, byte ptr Frequency
      out $42, al
      mov al, byte ptr Frequency + 1
      out $42, al
    end;
  end;
end;

{ 0134 }
procedure Beep(Frequency, Ticks: Word);
begin
  if GameState^.MatchDelay = 0 then
    Exit;
  PlayTone(Frequency);
  WaitTicks(Ticks);
  SpeakerOff;
end;

{ 015A. The third parameter is passed and never read. }
procedure PlayNote(Octave, Note, Unused: Word);
var
  Divisor: Word;
begin
  if not SoundOff then
  begin
    Inc(Note, NoteShift);
    while Note > 11 do
    begin
      Inc(Octave);
      Dec(Note, 12);
    end;
    Divisor := Round(Exp(Ln(2) * ((15 - Octave) + (11 - Note) / 12)));
    asm
      mov al, byte ptr Divisor
      out $42, al
      mov al, byte ptr Divisor + 1
      out $42, al
    end;
  end;
end;

{ 01E0 }
procedure PlayWhistle(Units: Word);
var
  Unused: array[1..3] of Word;
begin
  if GameState^.MatchDelay = 0 then
    Exit;
  SpeakerOn;
  MatchDelay := Units * NoteTicks;
  repeat
    PlayNote(6, 9, 1);
    PlayNote(6, 7, 1);
  until KeyPressed or (MatchDelay = 0);
  SpeakerOff;
end;

{ 022B. For any other week the result is whatever the stack held; callers test IsSecondLeg first. }
function FirstLegWeek(Week: Word): Word;
begin
  case Week of
    12: FirstLegWeek := 10;
    22: FirstLegWeek := 20;
    33: FirstLegWeek := 27;
    43: FirstLegWeek := 39;
    53: FirstLegWeek := 48;
  end;
end;

{ 0273. The week is compared as a byte. }
function IsSecondLeg(Club, Week: Word): Boolean;
begin
  with Fixtures^[Club][Week] do
    IsSecondLeg := ((Kind = 6) and (Week in [12, 22])) or ((Kind in [7..8]) and (Week in [12, 22, 33, 43, 53]));
end;

{ 02DF }
procedure ShowScore(var Page: PScreenPage);
type
  THolder = record
    Shown: PScreenPage;
  end;
begin
  with THolder(Page) do
  begin
    DrawRightIn($70, NumberString(MatchGoals[1]), 2, 19, Shown);
    DrawRightIn($70, NumberString(MatchGoals[0]), 4, 19, Shown);
  end;
end;

{ 0338 }
procedure ShowHalfTime;
begin
  if HalfTimeGoals[1] < 255 then
  begin
    DrawScreen(HalfTimeLabel, WorkPage);
    DrawRightIn(7, NumberString(HalfTimeGoals[1]), 6, 14, WorkPage);
    DrawText(NumberString(HalfTimeGoals[0]), 6, 16, WorkPage);
  end;
end;

{ 039A }
procedure ShowFirstLeg;
begin
  DrawScreen(FirstLegLabel, WorkPage);
  DrawResult(Results^[MatchClubs[1]][FirstLegWeek(GameState^.Week)], 6, 75);
end;

{ 045C. Keys: the line of keys at the bottom instead of the prompt. }
procedure ShowMatchStatistics(Wait, Keys: Boolean);
var
  Row: Word;
  Line, Side: ShortInt;

  { 03DB }
  procedure ShowShare(var Share: TPair; Row: Word);
  var
    Cells: Word;
  begin
    if Share[1] + Share[0] = 0 then
      Exit;
    Cells := Share[1] * 24 div (Share[1] + Share[0]);
    FillColour(WorkPage^[Row, 35], SideColours[1], Cells);
    FillColour(WorkPage^[Row, Cells + 35], SideColours[0], 24 - Cells);
  end;

begin
  if MatchStarted <> 0 then
    StatisticsPage^ := KeptView^
  else
    StatisticsPage^ := PitchView^;
  if Keys then
    DrawScreen(MatchKeysLine, WorkPage)
  else
    DrawScreen(PressAnyKeyLine, WorkPage);
  DrawScreen(MatchStatisticsScreen, WorkPage);
  ShowScore(WorkPage);
  if IsQuickResult <> 0 then
    DrawScreen(QuickResultBox, WorkPage)
  else
  begin
    ShowHalfTime;
    if IsSecondLeg(MatchClubs[1], GameState^.Week) then
      ShowFirstLeg;
    if ManOfTheMatch <> 0 then
    begin
      DrawScreen(ManOfTheMatchBox, WorkPage);
      DrawTextIn(NameColour(ManOfTheMatch, Players^[ManOfTheMatch].Position), Chr(PlayerInitials^[ManOfTheMatch]),
        22, 43, WorkPage);
      DrawText(PlayerName(ManOfTheMatch), 22, 45, WorkPage);
    end;
    for Side := 0 to 1 do
      for Line := 0 to 8 do
        DrawRightIn(CountColours[Line], NumberString(MatchCounts[Side, Line]), Byte(Line) + 9, CountColumns[Side], WorkPage);
    ShowShare(TPair(Possession), 19);
    ShowShare(TPair(Territory), 20);
  end;
  for Side := 0 to 1 do
  begin
    DrawTextIn(SideColours[Side], ClubNames^[MatchClubs[Side]], 7, StatisticsClubColumns[Side], WorkPage);
    for Row := 1 to 11 do
      with MatchScorers[Side, Row] do
        if Player > 0 then
        begin
          DrawTextIn(PositionColours[Players^[Player].Position], Chr(PlayerInitials^[Player]) + ' ' + PlayerName(Player),
            Row + 11, ScorerColumns[Side], WorkPage);
          TextColour := 4;
          if Minute <= 128 then
            DrawRight(NumberString(Minute), Row + 11, ScorerColumns[Side] + 18, WorkPage)
          else
          begin
            if SquadSlot(Player, Clubs^[MatchClubs[Side]].Squad) <> 0 then
              DrawText('P', Row + 11, ScorerColumns[Side] + 14, WorkPage)
            else
              DrawText('og', Row + 11, ScorerColumns[Side] + 13, WorkPage);
            DrawRight(NumberString(Minute - 128), Row + 11, ScorerColumns[Side] + 18, WorkPage);
          end;
        end;
  end;
  VisiblePage^ := WorkPage^;
  if Wait then
    ReadKey;
  KeyCode := 0;
end;

{ 081B }
function Within39x9(Place: TPlace): Boolean;
begin
  Within39x9 := (Abs(Place.Across) <= 9) and (Abs(Place.Along) <= 39);
end;

{ 084B }
function Within37x8(Place: TPlace): Boolean;
begin
  Within37x8 := (Abs(Place.Across) <= 8) and (Abs(Place.Along) <= 37);
end;

{ 087B. The old cell is restored only where the display still shows a marker. }
procedure TSign.MoveMarker;
var
  Old: ^Word;
begin
  Old := @MatchView^[Shown.Across, Shown.Along];
  if Word(Shown) <> Word(Place) then
    if (TCell(Old^).Colour = 5) or (Old^ = $0CFE) or (Old^ = $0EFE) or (Old^ = $0EAF) or (Old^ = $0EAE) then
      Old^ := Word(PitchView^[Shown.Across, Shown.Along]);
  Shown := Place;
  Word(MatchView^[Place.Across, Place.Along]) := Cell;
end;

{ 093F. The parking place BenchPlace is used with its row only. }
procedure TSign.HideMarker;
begin
  Place := BenchPlace;
  if IsHidden <> 0 then
    Exit;
  MoveMarker;
  MatchView^[BenchPlace.Across, 0] := PitchView^[BenchPlace.Across, 0];
end;

{ 0987 }
procedure TSign.ResetMarker;
begin
  Place := BenchPlace;
  Shown := Place;
  Pose := 0;
end;

{ 09A3 }
procedure TSign.PlaceMarker(NewCell: Word; Spot: TPlace);
begin
  Cell := NewCell;
  Place.Along := Spot.Along + DownUp[Cell <> $0EAE];
  Place.Across := Spot.Across;
  if IsHidden = 0 then
    MoveMarker;
end;

{ 09E9 }
procedure TMarker.ResetBall;
begin
  Steps := 0;
  Cell := $0F07;
  IsMoving := False;
  IsHigh := False;
  Place := OffPitch;
  Shown := Place;
end;

{ 0A16. Shapes 7 and 9 are the ball; it is drawn only on an empty cell. }
procedure TMarker.MoveBall;
begin
  if (Word(Shown) <> Word(OffPitch)) and (Word(Shown) <> Word(Place)) then
    if MatchView^[Shown.Across, Shown.Along].Shape in [7, 9] then
      MatchView^[Shown.Across, Shown.Along] := PitchView^[Shown.Across, Shown.Along];
  Shown := Place;
  TCell(Cell).Shape := BallShapes[Ord(IsHigh and (WeightedDistance > 2))];
  if Word(Place) <> Word(OffPitch) then
    if Word(MatchView^[Place.Across, Place.Along])
      = Word(PitchView^[Place.Across, Place.Along]) then
      Word(MatchView^[Place.Across, Place.Along]) := Cell;
end;

{ 0B3F }
function TMarker.WeightedDistance: Word;
begin
  WeightedDistance := Steps * (Abs(AlongStep) + Abs(AcrossStep));
end;

{ 0B76 }
function LastUsableSlot: Word;
begin
  LastUsableSlot := SubstitutesAllowed[ShortInt(Competitive)] + 11 + Competitive;
end;

{ 0B9E }
procedure ShowPercentage(Plain, Part, Whole, Row, Column: Word);
begin
  if Plain = 0 then
    DrawRight('(' + PercentString(Part, Whole) + ')', Row, Column, WorkPage)
  else
    DrawRight(PercentString(Part, Whole), Row, Column, WorkPage);
end;

{ 0C23 }
procedure SetTeamInstructions(Club: Word; Instructions: Byte);
var
  Slot: Word;
begin
  with Clubs^[Club] do
  begin
    Tactics := Instructions;
    for Slot := 1 to 20 do
      if Squad[Slot] <> 0 then
        SetPlayerInstructions(Squad[Slot]);
  end;
end;

{ 0C7A. Empty slots write to player 0. }
procedure PrepareComputerTeams;
var
  Side: ShortInt;
  Slot: Word;
begin
  for Side := 0 to 1 do
    if not IsManaged(MatchClubs[Side]) then
      with Clubs^[MatchClubs[Side]] do
      begin
        for Slot := 1 to 20 do
          PlayerRecords^[Squad[Slot]].Orders := 0;
        SetTeamInstructions(MatchClubs[Side], FormationTactics[ClubFormations[MatchClubs[Side]]]);
        PickTeam(Squad, MatchClubs[Side]);
        for Slot := 1 to 11 do
          Players^[Squad[Slot]].Position := FormationPositions[ClubFormations[MatchClubs[Side]], Slot];
      end;
end;

{ 0D79 }
function PriceStep(Step: Word): LongInt;
var
  Value: LongInt;
begin
  Value := MoneySteps[Step];
  PriceStep := Value * 100;
end;

{ 0DAE }
function Clamp1To32(Value: ShortInt): ShortInt;
begin
  if Value < 1 then
    Value := 1
  else if Value > 32 then
    Value := 32;
  Clamp1To32 := Value;
end;

{ 1126 }
procedure AfterMatchForm(ClubA, ClubB: Word);
var
  ChangeA, ChangeB, Unused, Margin: Integer;

  { 0DD5 }
  function FormPull(Player: Word): Integer;
  begin
    with PlayerRecords^[Player] do
      if Confidence < 8 then
        FormPull := 2
      else if Confidence < 16 then
        FormPull := 1
      else if Confidence < 24 then
        FormPull := 0
      else
        FormPull := -1;
  end;

  { 0E25 }
  procedure AdjustForm(Player: Word; Direction: Integer; Size: Word);
  begin
    with PlayerRecords^[Player] do
      if Direction > 0 then
        Confidence := Clamp1To32(Confidence + Integer(RandomNumber(Size + 2)) - Integer(RandomNumber(2)) + FormPull(Player))
      else if Direction < 0 then
        Confidence := Clamp1To32(Confidence - Integer(RandomNumber(Size + 2)) + Integer(RandomNumber(2)) + FormPull(Player))
      else
        Confidence := Clamp1To32(Confidence + Integer(RandomNumber(Size + 2)) - Integer(RandomNumber(Size + 2))
          + FormPull(Player));
  end;

  { 0F06 }
  procedure AdjustTeams;
  var
    Slot: Word;
  begin
    for Slot := 1 to 11 do
    begin
      AdjustForm(Clubs^[ClubA].Squad[Slot], ChangeA, Abs(ChangeA));
      AdjustForm(Clubs^[ClubB].Squad[Slot], ChangeB, Abs(ChangeB));
    end;
  end;

  { 10CA }
  procedure RateTeams;
  var
    Slot: Word;

    { 0F7E }
    procedure RateForm(Player, Slot: Word);
    var
      Step, Mark: Integer;
    begin
      if Player <> 0 then
        if (Slot < 12) or BitSet(3, PlayerRecords^[Player].Flags) then
        begin
          if (Players^[Player].OwnPosition = 0) and (MatchGoals[Ord(Players^[Player].Club = MatchClubs[0])] = 0) then
            Mark := 400
          else
            Mark := Marks[Ord(Players^[Player].Club = MatchClubs[1]), Slot] - 55;
          if Mark > 5000 then
            Dec(Mark, 10000);
          if Mark < -50 then
            Step := -4
          else if Mark < 0 then
            Step := -3
          else if Mark < 20 then
            Step := -2
          else if Mark < 40 then
            Step := -1
          else if Mark < 80 then
            Step := 0
          else if Mark < 150 then
            Step := 1
          else if Mark < 300 then
            Step := 2
          else
            Step := 3;
          with PlayerRecords^[Player] do
            Confidence := Clamp1To32(Confidence + Step + FormPull(Player));
        end;
    end;

  begin
    for Slot := 1 to 20 do
    begin
      RateForm(Clubs^[ClubA].Squad[Slot], Slot);
      RateForm(Clubs^[ClubB].Squad[Slot], Slot);
    end;
  end;

begin
  Margin := Abs(Score[0] - Score[1]);
  ChangeA := (Strength(ClubB) - Strength(ClubA)) div 32;
  if Score[0] > Score[1] then
    Inc(ChangeA, Margin)
  else
    Dec(ChangeA, Margin * 2);
  ChangeB := (Strength(ClubA) - Strength(ClubB)) div 32;
  if Score[1] > Score[0] then
    Inc(ChangeB, Margin * 2)
  else
    Dec(ChangeB, Margin);
  if Competitive <> 0 then
  begin
    ChangeStaffRatings(ClubA, ChangeA);
    ChangeStaffRatings(ClubB, ChangeB);
  end;
  if EitherManaged(ClubA, ClubB) and (IsQuickResult = 0) then
    RateTeams
  else
    AdjustTeams;
end;

{ 11EC. The age bound is FitnessLimits[1] from three years after PeakAge on. Over 19 the physio sets another. }
function LimitFitness(Player: Word; Value: ShortInt): ShortInt;
var
  Bound: Word;
begin
  with Players^[Player] do
  begin
    if Value < 1 then
      Value := 1;
    if Value > FitnessLimits[Ord(Age > PeakAge + 3)] then
      Value := FitnessLimits[Ord(Age > PeakAge + 3)];
    if Age > 19 then
    begin
      Bound := World.Staff^[Clubs^[Club].Staff[2]].Ability shr 5 + 27;
      if Value > Bound then
        Value := Bound;
    end;
    LimitFitness := Value;
  end;
end;

{ 12BE. Bits are numbered from 1. }
procedure StepPlayerFlags(Player: Word);
begin
  with PlayerRecords^[Player] do
  begin
    ClearBit(2, Flags);
    ClearBit(8, Flags);
    if BitSet(6, Flags) then
      SetBit(8, Flags);
    ClearBit(6, Flags);
    if BitSet(5, Flags) then
      if not BitSet(4, Flags) then
        SetBit(4, Flags)
      else
      begin
        SetBit(8, Flags);
        ClearBit(4, Flags);
      end;
    ClearBit(5, Flags);
  end;
end;

{ 1394 }
procedure Injure(Player: Word);
begin
  with Players^[Player], PlayerRecords^[Player], Clubs^[Club] do
  begin
    Energy := 0;
    Injury := RandomNumber(20 - Hardness(Player));
  end;
end;

{ 13F9 }
function Recover(Player: Word): Boolean;
begin
  with Players^[Player], PlayerRecords^[Player] do
  begin
    Fitness := LimitFitness(Player, Fitness + (-Integer(RandomNumber(8)) + Integer(RandomNumber(2))));
    Dec(Injury, RandomNumber(World.Staff^[Clubs^[Club].Staff[2]].Ability shr 5 + 1));
    if Injury < 0 then
      Injury := 0;
    Recover := Injury = 0;
  end;
end;

{ 14A5 }
procedure StepFitness(Player: Word; Active: Boolean);
begin
  with PlayerRecords^[Player] do
  begin
    if Energy > 0 then
      if Active then
        Fitness := LimitFitness(Player, Fitness + Integer(RandomNumber(8)) - Integer(RandomNumber(2)))
      else
      begin
        Fitness := LimitFitness(Player, Fitness + Integer(RandomNumber(2)) - Integer(RandomNumber(3)));
        if Fitness < 25 then
          Inc(Fitness);
      end;
    if (Energy > 0) or Recover(Player) then
      Energy := Fitness;
  end;
end;

{ 154E }
procedure StepSkill(Player: Word; Always: Boolean);
var
  Old: Word;
begin
  with Players^[Player], PlayerRecords^[Player] do
    if Always or BitSet(2, Flags) then
    begin
      Old := Skill;
      MoveSkill(Player);
      if Skill > Old then
        Inc(Old)
      else if Skill < Old then
        Dec(Old);
      Skill := Old;
    end
    else if (ContractWeeks > 0) and (Skill > $51) and OneIn(4) then
      Dec(Skill);
end;

{ 15FA }
procedure RecoverIdleClubs;
var
  Slot, Club: Word;
begin
  for Club := 1 to ClubCount do
    if Fixtures^[Club][GameState^.Week].Opponent = 0 then
      with Clubs^[Club] do
        for Slot := 1 to 20 do
          if Squad[Slot] <> 0 then
            with PlayerRecords^[Squad[Slot]] do
              if (Energy = 0) and Recover(Squad[Slot]) then
                Energy := Fitness;
end;

{ 16B1 }
procedure StepSecondSquad(Manager: Word);
var
  Slot: Word;
  Busy: Boolean;
begin
  with GameState^ do
  begin
    if ManagerClubs[Manager] = 0 then
      Exit;
    Busy := Fixtures^[ManagerClubs[Manager]][Week].Opponent <> 0;
    for Slot := 1 to 20 do
      if SecondSquad[Manager, Slot] <> 0 then
        with PlayerRecords^[SecondSquad[Manager, Slot]], Players^[SecondSquad[Manager, Slot]] do
        begin
          if Energy = 0 then
            Confidence := Clamp1To32(Confidence + -1)
          else
            Confidence := Clamp1To32(Confidence + Integer(RandomNumber(2))
              - Integer(RandomNumber(ConfidenceRisks[Ord(Age < 18)])));
          if Age < 18 then
            StepFitness(SecondSquad[Manager, Slot], Busy)
          else
            StepFitness(SecondSquad[Manager, Slot], not Busy);
          if Busy then
          begin
            StepSkill(SecondSquad[Manager, Slot], Age < 18);
            StepPlayerFlags(SecondSquad[Manager, Slot]);
          end;
        end;
  end;
end;

{ 186C }
procedure CountGame(Player: Word);
begin
  with PlayerRecords^[Player] do
  begin
    if Competitive = 0 then
      Exit;
    Inc(SeasonGames);
    Inc(CareerGames);
  end;
end;

{ 1897. Scored = 255: no match was played. The goals are dealt among the first eleven by draws until all have an
  owner; a goalkeeper in the first slot takes the goals conceded. }
procedure StepSquad(ClubNo: Word; Scored: Integer; Conceded: Word);
var
  Slot, Player: Word;
  Managed: Boolean;
begin
  with Clubs^[ClubNo] do
  begin
    Managed := IsManaged(ClubNo);
    for Slot := 1 to 20 do
      if Squad[Slot] <> 0 then
        with PlayerRecords^[Squad[Slot]] do
        begin
          if (Slot < 12) or BitSet(3, Flags) then
          begin
            if Scored <> 255 then
              CountGame(Squad[Slot]);
            StepFitness(Squad[Slot], True);
            if Managed then
            begin
              with Players^[Squad[Slot]] do
                if (Age < 18) and (PeakSkill < 255) then
                  Inc(PeakSkill);
              StepSkill(Squad[Slot], True);
            end;
            if Slot > 11 then
            begin
              ClearBit(3, Flags);
              Confidence := Clamp1To32(Confidence + Integer(RandomNumber(2)) - Integer(RandomNumber(2)));
            end;
          end
          else
          begin
            Confidence := Clamp1To32(Confidence + Integer(RandomNumber(2)) - Integer(RandomNumber(4)));
            StepFitness(Squad[Slot], False);
            if Managed then
              if Players^[Squad[Slot]].Age > 19 then
                StepSkill(Squad[Slot], False);
          end;
          StepPlayerFlags(Squad[Slot]);
          if (Slot > 11) and not Managed then
            with Players^[Squad[Slot]] do
              Position := OwnPosition;
        end;
    if (Competitive <> 0) and (Scored <> 255) then
    begin
      with Players^[Squad[1]], PlayerRecords^[Squad[1]] do
        if OwnPosition = 0 then
        begin
          Inc(CareerGoals, Conceded);
          Inc(SeasonGoals, Conceded);
          Confidence := Clamp1To32(Confidence + Integer(RandomNumber(Conceded)));
        end;
      while Scored > 0 do
      begin
        Player := Squad[RandomNumber(10) + 1];
        with Players^[Player] do
          if OwnPosition <> 0 then
            if Integer(RandomNumber(Skill)) > Integer(RandomNumber(ScoringResistance[Position])) then
              with PlayerRecords^[Player] do
              begin
                Inc(SeasonGoals);
                Inc(CareerGoals);
                Confidence := Clamp1To32(Confidence + ScorerGains[Position]);
                Dec(Scored);
              end;
      end;
    end;
  end;
end;

{ 1B99 }
function EitherManaged(ClubA, ClubB: Word): Boolean;
begin
  EitherManaged := (Clubs^[ClubA].Marked <> 0) or (Clubs^[ClubB].Marked <> 0);
end;

end.
