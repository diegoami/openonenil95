{ The match helpers: the whole of original unit 1994, as Pascal.

  Recovered from the machine code: the same far entry points, parameters, integer widths, order of
  random draws and order of writes that others can see. The bytes differ. Names describe what the code
  does; the original names are unknown. Addresses in the comments are the original's.

  Other units are still the original's code. They are declared here by their label. Every procedure uses
  the pascal convention: it is the only one under which Free Pascal does not expect SI and DI to survive.
  Free Pascal 3.2.2 stops with an internal error when the index of a far array is itself read through a
  far pointer in some larger expressions; such an index is a local variable here. }
unit MatchAux;
{$mode fpc}
{$calling pascal}
{$F+,Q-,R-,S-,B-}
interface

uses
  GameData, GameVars;

type
  PScreenPage = ^TScreenPage;
  PWord = ^Word;
  PByte = ^Byte;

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
procedure MoveMarker(var Marker: TMarker);
procedure HideMarker(var Marker: TMarker);
procedure ResetMarker(var Marker: TMarker);
procedure PlaceMarker(Cell: Word; Place: TPlace; var Marker: TMarker);
procedure ResetBall(var Ball: TMarker);
procedure MoveBall(var Ball: TMarker);
function WeightedDistance(var Marker: TMarker): Word;
function LastUsableSlot: Word;
procedure ShowPercentage(Plain, Part, Whole: Word; Row, Column: Byte);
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
procedure StepSquad(Club: Word; Scored: Integer; Conceded: Word);
function EitherManaged(ClubA, ClubB: Word): Boolean;

implementation

const
  Unplayed = $FF;

{ ---- The original's other units ---- }

procedure GetIntVec(Number: Byte; var Vector: Pointer); external name 'DOSUNIT_007C';
procedure SetIntVec(Number: Byte; Vector: Pointer); external name 'DOSUNIT_0094';

function KeyPressed: Boolean; external name 'STUDIO_0C58';
function BitSet(Bit, Value: Word): Boolean; external name 'STUDIO_0259';
{ Count attribute bytes of consecutive cells. }
procedure FillColour(Cells: Pointer; Colour: Byte; Count: Word); external name 'STUDIO_034B';
function OneIn(N: Word): Boolean; external name 'Studio_OneIn';

function Random(N: Word): Word; external name 'HELPERS_076D';
procedure SetBit(Bit: Word; var Value: Byte); external name 'HELPERS_00D5';
procedure ClearBit(Bit: Word; var Value: Byte); external name 'HELPERS_00F8';
procedure SpeakerOff; external name 'HELPERS_022E';
procedure SpeakerOn; external name 'HELPERS_0240';
procedure DrawScreen(const Screen; var Page: PScreenPage); external name 'HELPERS_052F';
{ Right: the text ends in Column. Without a colour TextColour is used, with one it is set. }
procedure DrawRight(const S: string; Row, Column: Byte; var Page: PScreenPage); external name 'HELPERS_0283';
procedure DrawRightIn(Colour: Byte; const S: string; Row, Column: Byte; var Page: PScreenPage);
  external name 'HELPERS_030C';
procedure Draw(const S: string; Row, Column: Byte; var Page: PScreenPage); external name 'HELPERS_039D';
procedure DrawIn(Colour: Byte; const S: string; Row, Column: Byte; var Page: PScreenPage);
  external name 'HELPERS_041B';
procedure ReadKey; external name 'HELPERS_099B';

function IsManaged(Club: Word): Boolean; external name 'COMPET_0DDA';
procedure DrawResult(Score, Row: Byte; Column: Word); external name 'COMPET_14A2';
function Strength(Club: Word): Integer; external name 'COMPET_25BB';
procedure ChangeStaffRatings(Club: Word; Change: Integer); external name 'COMPET_49EF';
function InjuryRelief(Player: Word): Byte; external name 'COMPET_4D6C';
procedure MoveSkill(Player: Word); external name 'COMPET_51E4';
procedure SetPlayerInstructions(Player: Word); external name 'COMPET_535B';
function SquadSlot(Player: Word; var Club: TClub): Word; external name 'COMPET_5BAF';
function NameColour(Player, Position: Word): Word; external name 'COMPET_718B';
procedure PickTeam(var Club: TClub; Number: Word); external name 'COMPET_76B8';

{ ---- src/asm/tp_glue.asm: string results and Real expressions of the original's run-time ---- }

procedure NumberText(var S: string; Value: LongInt); external name 'NumberText';
procedure Surname(var S: string; Player: Word); external name 'Surname';
procedure PercentText(var S: string; Part, Whole: LongInt); external name 'PercentText';
{ Round(Exp(Ln(2) * ((15 - Octave) + (11 - Note) / 12))) in 6-byte Reals. }
function NoteDivisor(Octave, Note: Word): Word; external name 'NoteDivisor';

{ ---- Timer and speaker ---- }

{ 0000. INT 1Ch. It does not call the previous handler. }
procedure TimerTick; interrupt; [public, alias: 'TimerTick'];
begin
  if MatchDelay > 0 then
    Dec(MatchDelay);
  if TimerDivider = 64 then
    TimerDivider := 1
  else
  begin
    Inc(TimerDivider);
    if LongInt(BiosTicks^) > 0 then
      Dec(LongInt(BiosTicks^));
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

procedure SetToneDivisor(Divisor: Word); assembler;
asm
  mov al, byte ptr Divisor
  out $42, al
  mov al, byte ptr Divisor + 1
  out $42, al
end;

{ 00AB }
procedure StopTimer; [public, alias: 'StopTimer'];
begin
  SetTimerRate($FFFF);
  HookTimer(False);
end;

{ 00BA }
procedure StartTimer; [public, alias: 'StartTimer'];
begin
  SaveTimerVector;
  HookTimer(True);
  SetTimerRate($400);
end;

{ 00CD }
procedure StopMatchTimer; [public, alias: 'StopMatchTimer'];
begin
  StopTimer;
end;

{ 00D6 }
procedure WaitTicks(Ticks: Word); [public, alias: 'WaitTicks'];
begin
  if GameState^.Unknown02 = 0 then
    Exit;
  MatchDelay := Ticks;
  repeat
  until KeyPressed or (MatchDelay = 0);
end;

{ 0100. A frequency of 0 is a division by zero, as in the original. }
procedure PlayTone(Frequency: Word);
begin
  if SoundOff <> 0 then
    Exit;
  SpeakerOn;
  SetToneDivisor(Word(1193181 div LongInt(Frequency)));
end;

{ 0134 }
procedure Beep(Frequency, Ticks: Word); [public, alias: 'Beep'];
begin
  if GameState^.Unknown02 = 0 then
    Exit;
  PlayTone(Frequency);
  WaitTicks(Ticks);
  SpeakerOff;
end;

{ 015A. The third parameter is passed and never read. }
procedure PlayNote(Octave, Note, Unused: Word);
begin
  if SoundOff <> 0 then
    Exit;
  Note := Word(Note + NoteShift);
  while Note > 11 do
  begin
    Inc(Octave);
    Dec(Note, 12);
  end;
  SetToneDivisor(NoteDivisor(Octave, Note));
end;

{ 01E0 }
procedure PlayWhistle(Units: Word); [public, alias: 'PlayWhistle'];
begin
  if GameState^.Unknown02 = 0 then
    Exit;
  SpeakerOn;
  MatchDelay := Word(Units * NoteTicks);
  repeat
    PlayNote(6, 9, 1);
    PlayNote(6, 7, 1);
  until KeyPressed or (MatchDelay = 0);
  SpeakerOff;
end;

{ ---- Cup legs ---- }

{ 022B. For any other week the original returns whatever its stack held; callers test IsSecondLeg first. }
function FirstLegWeek(Week: Word): Word; [public, alias: 'FirstLegWeek'];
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
function IsSecondLeg(Club, Week: Word): Boolean; [public, alias: 'IsSecondLeg'];
var
  Kind: Byte;
begin
  Kind := Fixtures^[Club][Week].Kind;
  IsSecondLeg := ((Kind = 6) and (Byte(Week) in [12, 22])) or
    ((Kind in [7..8]) and (Byte(Week) in [12, 22, 33, 43, 53]));
end;

{ ---- Match statistics ---- }

{ 02DF }
procedure ShowScore(var Page: PScreenPage); [public, alias: 'ShowScore'];
var
  S: string;
begin
  NumberText(S, MatchGoals[1]);
  DrawRightIn($70, S, 2, 19, Page);
  NumberText(S, MatchGoals[0]);
  DrawRightIn($70, S, 4, 19, Page);
end;

{ 0338 }
procedure ShowHalfTime;
var
  S: string;
begin
  if HalfTimeGoals[1] >= Unplayed then
    Exit;
  DrawScreen(Screen_1B10, WorkPage);
  NumberText(S, HalfTimeGoals[1]);
  DrawRightIn(7, S, 6, 14, WorkPage);
  NumberText(S, HalfTimeGoals[0]);
  Draw(S, 6, 16, WorkPage);
end;

{ 039A }
procedure ShowFirstLeg;
begin
  DrawScreen(Screen_1CDC, WorkPage);
  DrawResult(Results^[MatchClubs[1]][FirstLegWeek(GameState^.Week)], 6, 75);
end;

type
  TPair = array[0..1] of Word;

{ 03DB }
procedure ShowShare(var Share: TPair; Row: Word);
var
  Total, Cells: Word;
begin
  Total := Word(Share[1] + Share[0]);
  if Total = 0 then
    Exit;
  Cells := Word(Share[1] * 24) div Total;
  FillColour(@WorkPage^[Row, 35], SideColours[1], Cells);
  FillColour(@WorkPage^[Row, Word(Cells + 35)], SideColours[0], Word(24 - Cells));
end;

{ 045C. Keys: the line of keys at the bottom instead of the prompt. }
procedure ShowMatchStatistics(Wait, Keys: Boolean); [public, alias: 'ShowMatchStatistics'];
var
  S, Name: string;
  Side, Line: ShortInt;
  Row: Word;
  Scorer: ^TScorer;
begin
  if g_0D18 <> 0 then
    g_D08E^ := g_D096^
  else
    g_D08E^ := PitchView^;
  if Keys then
    DrawScreen(Screen_66B4, WorkPage)
  else
    DrawScreen(Screen_4EDA, WorkPage);
  DrawScreen(Screen_35AC, WorkPage);
  ShowScore(WorkPage);
  if g_D075 <> 0 then
    DrawScreen(Screen_6188, WorkPage)
  else
  begin
    ShowHalfTime;
    if IsSecondLeg(MatchClubs[1], GameState^.Week) then
      ShowFirstLeg;
    if ManOfTheMatch <> 0 then
    begin
      DrawScreen(Screen_1B30, WorkPage);
      DrawIn(Byte(NameColour(ManOfTheMatch, Players^[ManOfTheMatch].Position)),
        Char(PlayerInitials^[ManOfTheMatch]), 22, 43, WorkPage);
      Surname(Name, ManOfTheMatch);
      Draw(Name, 22, 45, WorkPage);
    end;
    for Side := 0 to 1 do
      for Line := 0 to 8 do
      begin
        NumberText(S, MatchCounts[Side, Line]);
        DrawRightIn(g_0D66[Line], S, Line + 9, g_0D64[Side], WorkPage);
      end;
    ShowShare(TPair(Possession), 19);
    ShowShare(TPair(Territory), 20);
  end;
  for Side := 0 to 1 do
  begin
    DrawIn(SideColours[Side], ClubNames^[MatchClubs[Side]], 7, g_0D60[Side], WorkPage);
    for Row := 1 to 11 do
    begin
      Scorer := @MatchScorers[Side, Row];
      if Scorer^.Player > 0 then
      begin
        Surname(Name, Scorer^.Player);
        S := Char(PlayerInitials^[Scorer^.Player]) + ' ' + Name;
        DrawIn(PositionColours[Players^[Scorer^.Player].Position], S, Row + 11, g_0D62[Side], WorkPage);
        TextColour := 4;
        if Scorer^.Minute <= 128 then
          NumberText(S, Scorer^.Minute)
        else
        begin
          if SquadSlot(Scorer^.Player, Clubs^[MatchClubs[Side]]) <> 0 then
            Draw('P', Row + 11, g_0D62[Side] + 14, WorkPage)
          else
            Draw('og', Row + 11, g_0D62[Side] + 13, WorkPage);
          NumberText(S, Scorer^.Minute - 128);
        end;
        DrawRight(S, Row + 11, g_0D62[Side] + 18, WorkPage);
      end;
    end;
  end;
  VisiblePage^ := WorkPage^;
  if Wait then
    ReadKey;
  PByte(@LastKey)^ := 0;
end;

{ ---- Markers on the pitch ---- }

{ 081B }
function Within39x9(Place: TPlace): Boolean; [public, alias: 'Pitch_Within39x9'];
begin
  Within39x9 := (Abs(Integer(Place.Across)) <= 9) and (Abs(Integer(Place.Along)) <= 39);
end;

{ 084B }
function Within37x8(Place: TPlace): Boolean; [public, alias: 'Pitch_Within37x8'];
begin
  Within37x8 := (Abs(Integer(Place.Across)) <= 8) and (Abs(Integer(Place.Along)) <= 37);
end;

{ The centre spot is row 15, column 40 of the text page. }
function CellAt(Page: PScreenPage; Place: TPlace): PWord;
begin
  CellAt := @Page^[15 + Place.Across, 40 + Place.Along];
end;

{ 087B. The old cell is restored only where the display still shows a marker. }
procedure MoveMarker(var Marker: TMarker); [public, alias: 'MoveMarker'];
var
  Old: PWord;
begin
  Old := CellAt(MatchView, Marker.Shown);
  if Word(Marker.Shown) <> Word(Marker.Place) then
    if (Hi(Old^) = 5) or (Old^ = $0CFE) or (Old^ = $0EFE) or (Old^ = $0EAF) or (Old^ = $0EAE) then
      Old^ := CellAt(PitchView, Marker.Shown)^;
  Marker.Shown := Marker.Place;
  CellAt(MatchView, Marker.Place)^ := Marker.Cell;
end;

{ 093F. The parking place g_0D32 is used with its row only. }
procedure HideMarker(var Marker: TMarker); [public, alias: 'HideMarker'];
var
  Row: Integer;
begin
  Marker.Place := TPlace(g_0D32);
  if g_D074 <> 0 then
    Exit;
  MoveMarker(Marker);
  Row := 15 + TPlace(g_0D32).Across;
  MatchView^[Row, 40] := PitchView^[Row, 40];
end;

{ 0987 }
procedure ResetMarker(var Marker: TMarker); [public, alias: 'ResetMarker'];
begin
  Marker.Place := TPlace(g_0D32);
  Marker.Shown := Marker.Place;
  Marker.Unknown06 := 0;
end;

{ 09A3 }
procedure PlaceMarker(Cell: Word; Place: TPlace; var Marker: TMarker); [public, alias: 'PlaceMarker'];
begin
  Marker.Cell := Cell;
  Marker.Place.Along := ShortInt(Place.Along + g_A338[Ord(Marker.Cell <> $0EAE)]);
  Marker.Place.Across := Place.Across;
  if g_D074 = 0 then
    MoveMarker(Marker);
end;

{ 09E9 }
procedure ResetBall(var Ball: TMarker); [public, alias: 'ResetBall'];
begin
  Ball.Unknown0B := 0;
  Ball.Cell := $0F07;
  Ball.Unknown0D := 0;
  Ball.Unknown0E := 0;
  Ball.Place := TPlace(g_0D2E);
  Ball.Shown := Ball.Place;
end;

{ 0B3F }
function WeightedDistance(var Marker: TMarker): Word; [public, alias: 'WeightedDistance'];
begin
  WeightedDistance := Word(Word(Word(Abs(Marker.Unknown07)) + Word(Abs(Marker.Unknown09))) * Marker.Unknown0B);
end;

{ 0A16. Shapes 7 and 9 are the ball; it is drawn only on an empty cell. }
procedure MoveBall(var Ball: TMarker); [public, alias: 'MoveBall'];
begin
  if (Word(Ball.Shown) <> g_0D2E) and (Word(Ball.Shown) <> Word(Ball.Place)) then
    if Lo(CellAt(MatchView, Ball.Shown)^) in [7, 9] then
      CellAt(MatchView, Ball.Shown)^ := CellAt(PitchView, Ball.Shown)^;
  Ball.Shown := Ball.Place;
  TCell(Ball.Cell).Shape := g_0D70[Ord((Ball.Unknown0E <> 0) and (WeightedDistance(Ball) > 2))];
  if Word(Ball.Place) <> g_0D2E then
    if CellAt(MatchView, Ball.Place)^ = CellAt(PitchView, Ball.Place)^ then
      CellAt(MatchView, Ball.Place)^ := Ball.Cell;
end;

{ ---- Teams ---- }

{ 0B76 }
function LastUsableSlot: Word; [public, alias: 'LastUsableSlot'];
begin
  LastUsableSlot := g_0D58[ShortInt(Competitive)] + 11 + Competitive;
end;

{ 0B9E }
procedure ShowPercentage(Plain, Part, Whole: Word; Row, Column: Byte); [public, alias: 'ShowPercentage'];
var
  S, Text: string;
begin
  PercentText(S, Part, Whole);
  if Plain = 0 then
  begin
    Text := '(' + S + ')';
    DrawRight(Text, Row, Column, WorkPage);
  end
  else
    DrawRight(S, Row, Column, WorkPage);
end;

{ 0C23 }
procedure SetTeamInstructions(Club: Word; Instructions: Byte); [public, alias: 'SetTeamInstructions'];
var
  Slot: Word;
  C: ^TClub;
begin
  C := @Clubs^[Club];
  C^.Unknown39 := Instructions;
  for Slot := 1 to 20 do
    if C^.Squad[Slot] <> 0 then
      SetPlayerInstructions(C^.Squad[Slot]);
end;

{ 0C7A. Empty slots write to player 0, as in the original. }
procedure PrepareComputerTeams; [public, alias: 'PrepareComputerTeams'];
var
  Side: ShortInt;
  Slot: Word;
  C: ^TClub;
begin
  for Side := 0 to 1 do
    if not IsManaged(MatchClubs[Side]) then
    begin
      C := @Clubs^[MatchClubs[Side]];
      for Slot := 1 to 20 do
        PlayerRecords^[C^.Squad[Slot]].Unknown0A := 0;
      SetTeamInstructions(MatchClubs[Side], g_93F8[ClubFormations[MatchClubs[Side]]]);
      PickTeam(C^, MatchClubs[Side]);
      for Slot := 1 to 11 do
        Players^[C^.Squad[Slot]].Position := FormationPositions[ClubFormations[MatchClubs[Side]], Slot];
    end;
end;

{ 0D79 }
function PriceStep(Step: Word): LongInt; [public, alias: 'PriceStep'];
begin
  PriceStep := LongInt(g_9828[Step]) * 100;
end;

{ 0DAE }
function Clamp1To32(Value: ShortInt): ShortInt; [public, alias: 'Clamp1To32'];
begin
  if Value < 1 then
    Value := 1
  else if Value > 32 then
    Value := 32;
  Clamp1To32 := Value;
end;

{ ---- Form after a match ---- }

{ 0DD5 }
function FormPull(Player: Word): Integer;
var
  Form: ShortInt;
begin
  Form := PlayerRecords^[Player].Unknown06;
  if Form < 8 then
    FormPull := 2
  else if Form < 16 then
    FormPull := 1
  else if Form < 24 then
    FormPull := 0
  else
    FormPull := -1;
end;

{ 0E25 }
procedure AdjustForm(Player: Word; Direction: Integer; Size: Word);
var
  Pull, First, Second: Integer;
  R: ^TPlayerRecord;
begin
  R := @PlayerRecords^[Player];
  Pull := FormPull(Player);
  if Direction > 0 then
  begin
    First := Random(2);
    Second := Random(Word(Size + 2));
    R^.Unknown06 := Clamp1To32(ShortInt(R^.Unknown06 + Second - First + Pull));
  end
  else if Direction < 0 then
  begin
    First := Random(2);
    Second := Random(Word(Size + 2));
    R^.Unknown06 := Clamp1To32(ShortInt(R^.Unknown06 - Second + First + Pull));
  end
  else
  begin
    First := Random(Word(Size + 2));
    Second := Random(Word(Size + 2));
    R^.Unknown06 := Clamp1To32(ShortInt(R^.Unknown06 + Second - First + Pull));
  end;
end;

{ 0F7E. The original declares it inside RateTeams. }
procedure RateForm(Player, Slot: Word);
var
  Step, Mark: Integer;
begin
  if Player = 0 then
    Exit;
  if (Slot >= 12) and not BitSet(3, PlayerRecords^[Player].Unknown0B) then
    Exit;
  if (Players^[Player].OwnPosition = 0) and
    (MatchGoals[Ord(Players^[Player].Club = MatchClubs[0])] = 0) then
    Mark := 400
  else
    Mark := Integer(g_D148[Ord(Players^[Player].Club = MatchClubs[1]), Slot] - 55);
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
    Unknown06 := Clamp1To32(ShortInt(Unknown06 + Step + FormPull(Player)));
end;

{ 1126 }
procedure AfterMatchForm(ClubA, ClubB: Word); [public, alias: 'AfterMatchForm'];
var
  ChangeA, ChangeB, Margin, Own: Integer;

  { 0F06 }
  procedure AdjustTeams;
  var
    Slot: Word;
  begin
    for Slot := 1 to 11 do
    begin
      AdjustForm(Clubs^[ClubA].Squad[Slot], ChangeA, Word(Abs(ChangeA)));
      AdjustForm(Clubs^[ClubB].Squad[Slot], ChangeB, Word(Abs(ChangeB)));
    end;
  end;

  { 10CA }
  procedure RateTeams;
  var
    Slot: Word;
  begin
    for Slot := 1 to 20 do
    begin
      RateForm(Clubs^[ClubA].Squad[Slot], Slot);
      RateForm(Clubs^[ClubB].Squad[Slot], Slot);
    end;
  end;

begin
  Margin := Abs(Integer(g_D086 - g_D087));
  Own := Strength(ClubA);
  ChangeA := Integer(Strength(ClubB) - Own) div 32;
  if g_D086 > g_D087 then
    ChangeA := Integer(ChangeA + Margin)
  else
    ChangeA := Integer(ChangeA - Margin * 2);
  Own := Strength(ClubB);
  ChangeB := Integer(Strength(ClubA) - Own) div 32;
  if g_D087 > g_D086 then
    ChangeB := Integer(ChangeB + Margin * 2)
  else
    ChangeB := Integer(ChangeB - Margin);
  if Competitive <> 0 then
  begin
    ChangeStaffRatings(ClubA, ChangeA);
    ChangeStaffRatings(ClubB, ChangeB);
  end;
  if EitherManaged(ClubA, ClubB) and (g_D075 = 0) then
    RateTeams
  else
    AdjustTeams;
end;

{ ---- The week of a player ---- }

{ The physio of the player's club, in steps of 32. }
function PhysioStep(Player: Word): Word;
begin
  PhysioStep := Staff^[Clubs^[Players^[Player].Club].Staff[2]].Unknown02 shr 5;
end;

{ 11EC. The age bound is g_0D72[1] from three years after TPlayer.Unknown02 on. }
function LimitFitness(Player: Word; Value: ShortInt): ShortInt;
var
  Bound: Word;
begin
  if Value < 1 then
    Value := 1;
  Bound := g_0D72[Ord(Players^[Player].Age > Players^[Player].Unknown02 + 3)];
  if Value > Integer(Bound) then
    Value := ShortInt(Bound);
  if Players^[Player].Age > 19 then
  begin
    Bound := PhysioStep(Player) + 27;
    if LongInt(Value) > LongInt(Bound) then
      Value := ShortInt(Bound);
  end;
  LimitFitness := Value;
end;

{ 12BE. Bits are numbered from 1. }
procedure StepPlayerFlags(Player: Word); [public, alias: 'StepPlayerFlags'];
var
  R: ^TPlayerRecord;
begin
  R := @PlayerRecords^[Player];
  ClearBit(2, R^.Unknown0B);
  ClearBit(8, R^.Unknown0B);
  if BitSet(6, R^.Unknown0B) then
    SetBit(8, R^.Unknown0B);
  ClearBit(6, R^.Unknown0B);
  if BitSet(5, R^.Unknown0B) then
    if not BitSet(4, R^.Unknown0B) then
      SetBit(4, R^.Unknown0B)
    else
    begin
      SetBit(8, R^.Unknown0B);
      ClearBit(4, R^.Unknown0B);
    end;
  ClearBit(5, R^.Unknown0B);
end;

{ 1394 }
procedure Injure(Player: Word); [public, alias: 'Injure'];
begin
  PlayerRecords^[Player].Unknown08 := 0;
  PlayerRecords^[Player].Unknown0E := ShortInt(Random(Word(20 - InjuryRelief(Player))));
end;

{ 13F9 }
function Recover(Player: Word): Boolean;
var
  Gain, Loss: Integer;
  R: ^TPlayerRecord;
begin
  R := @PlayerRecords^[Player];
  Gain := Random(2);
  Loss := Random(8);
  R^.Unknown07 := LimitFitness(Player, ShortInt(R^.Unknown07 + Gain - Loss));
  R^.Unknown0E := ShortInt(R^.Unknown0E - Random(PhysioStep(Player) + 1));
  if R^.Unknown0E < 0 then
    R^.Unknown0E := 0;
  Recover := R^.Unknown0E = 0;
end;

{ 14A5 }
procedure StepFitness(Player: Word; Active: Boolean);
var
  Gain, Loss: Integer;
  R: ^TPlayerRecord;
begin
  R := @PlayerRecords^[Player];
  if R^.Unknown08 > 0 then
    if Active then
    begin
      Loss := Random(2);
      Gain := Random(8);
      R^.Unknown07 := LimitFitness(Player, ShortInt(R^.Unknown07 + Gain - Loss));
    end
    else
    begin
      Loss := Random(3);
      Gain := Random(2);
      R^.Unknown07 := LimitFitness(Player, ShortInt(R^.Unknown07 + Gain - Loss));
      if R^.Unknown07 < 25 then
        Inc(R^.Unknown07);
    end;
  if (R^.Unknown08 > 0) or Recover(Player) then
    R^.Unknown08 := R^.Unknown07;
end;

{ 154E }
procedure StepSkill(Player: Word; Always: Boolean);
var
  Old: Word;
  P: ^TPlayer;
begin
  P := @Players^[Player];
  if Always or BitSet(2, PlayerRecords^[Player].Unknown0B) then
  begin
    Old := P^.Unknown04;
    MoveSkill(Player);
    if P^.Unknown04 > Old then
      Inc(Old)
    else if P^.Unknown04 < Old then
      Dec(Old);
    P^.Unknown04 := Byte(Old);
  end
  else if PlayerRecords^[Player].ContractWeeks > 0 then
    if P^.Unknown04 > $51 then
      if OneIn(4) then
        Dec(P^.Unknown04);
end;

{ 15FA }
procedure RecoverIdleClubs; [public, alias: 'RecoverIdleClubs'];
var
  Slot, Club, Week, Player: Word;
  C: ^TClub;
  R: ^TPlayerRecord;
begin
  Week := GameState^.Week;
  for Club := 1 to ClubCount do
    if Fixtures^[Club][Week].Opponent = 0 then
    begin
      C := @Clubs^[Club];
      for Slot := 1 to 20 do
      begin
        Player := C^.Squad[Slot];
        if Player <> 0 then
        begin
          R := @PlayerRecords^[Player];
          if R^.Unknown08 = 0 then
            if Recover(Player) then
              R^.Unknown08 := R^.Unknown07;
        end;
      end;
    end;
end;

{ 16B1 }
procedure StepSecondSquad(Manager: Word); [public, alias: 'StepSecondSquad'];
var
  Slot, Player, Week, Club: Word;
  Gain, Loss: Integer;
  Busy, Young: Boolean;
  R: ^TPlayerRecord;
begin
  Club := ManagerClubs[Manager];
  if Club = 0 then
    Exit;
  Week := GameState^.Week;
  Busy := Fixtures^[Club][Week].Opponent <> 0;
  for Slot := 1 to 20 do
  begin
    Player := GameState^.SecondSquad[Manager, Slot];
    if Player <> 0 then
    begin
      R := @PlayerRecords^[Player];
      Young := Players^[Player].Age < 18;
      if R^.Unknown08 = 0 then
        R^.Unknown06 := Clamp1To32(ShortInt(R^.Unknown06 - 1))
      else
      begin
        Loss := Random(g_0D74[Ord(Young)]);
        Gain := Random(2);
        R^.Unknown06 := Clamp1To32(ShortInt(R^.Unknown06 + Gain - Loss));
      end;
      if Young then
        StepFitness(Player, Busy)
      else
        StepFitness(Player, not Busy);
      if Busy then
      begin
        StepSkill(Player, Young);
        StepPlayerFlags(Player);
      end;
    end;
  end;
end;

{ 186C }
procedure CountGame(Player: Word); [public, alias: 'CountGame'];
begin
  if Competitive = 0 then
    Exit;
  Inc(PlayerRecords^[Player].SeasonGames);
  Inc(PlayerRecords^[Player].CareerGames);
end;

{ 1897. Scored = 255: no match was played. The goals are dealt among the first eleven by
  draws until all have an owner; a goalkeeper in the first slot takes the goals conceded. }
procedure StepSquad(Club: Word; Scored: Integer; Conceded: Word); [public, alias: 'StepSquad'];
var
  Slot, Player: Word;
  Gain, Loss, Chance: Integer;
  Managed: Boolean;
  C: ^TClub;
  P: ^TPlayer;
  R: ^TPlayerRecord;
begin
  C := @Clubs^[Club];
  Managed := IsManaged(Club);
  for Slot := 1 to 20 do
  begin
    Player := C^.Squad[Slot];
    if Player <> 0 then
    begin
      R := @PlayerRecords^[Player];
      P := @Players^[Player];
      if (Slot < 12) or BitSet(3, R^.Unknown0B) then
      begin
        if Scored <> 255 then
          CountGame(Player);
        StepFitness(Player, True);
        if Managed then
        begin
          if (P^.Age < 18) and (P^.Unknown03 < 255) then
            Inc(P^.Unknown03);
          StepSkill(Player, True);
        end;
        if Slot > 11 then
        begin
          ClearBit(3, R^.Unknown0B);
          Loss := Random(2);
          Gain := Random(2);
          R^.Unknown06 := Clamp1To32(ShortInt(R^.Unknown06 + Gain - Loss));
        end;
      end
      else
      begin
        Loss := Random(4);
        Gain := Random(2);
        R^.Unknown06 := Clamp1To32(ShortInt(R^.Unknown06 + Gain - Loss));
        StepFitness(Player, False);
        if Managed then
          if P^.Age > 19 then
            StepSkill(Player, False);
      end;
      StepPlayerFlags(Player);
      if (Slot > 11) and not Managed then
        P^.Position := P^.OwnPosition;
    end;
  end;
  if (Competitive = 0) or (Scored = 255) then
    Exit;
  R := @PlayerRecords^[C^.Squad[1]];
  if Players^[C^.Squad[1]].OwnPosition = 0 then
  begin
    Inc(R^.CareerGoals, Conceded);
    Inc(R^.SeasonGoals, Byte(Conceded));
    R^.Unknown06 := Clamp1To32(ShortInt(R^.Unknown06 + Integer(Random(Conceded))));
  end;
  while Scored > 0 do
  begin
    Player := C^.Squad[Random(10) + 1];
    P := @Players^[Player];
    if P^.OwnPosition <> 0 then
    begin
      Chance := Integer(Random(g_0D76[P^.Position]));
      if Integer(Random(P^.Unknown04)) > Chance then
      begin
        R := @PlayerRecords^[Player];
        Inc(R^.SeasonGoals);
        Inc(R^.CareerGoals);
        R^.Unknown06 := Clamp1To32(ShortInt(R^.Unknown06 + g_0D1A[P^.Position]));
        Dec(Scored);
      end;
    end;
  end;
end;

{ 1B99 }
function EitherManaged(ClubA, ClubB: Word): Boolean; [public, alias: 'EitherManaged'];
begin
  EitherManaged := (Clubs^[ClubA].Unknown3A <> 0) or (Clubs^[ClubB].Unknown3A <> 0);
end;

end.
