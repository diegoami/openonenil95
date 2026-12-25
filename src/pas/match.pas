{ The match on the pitch: original unit 0AB5 up to 8972, as Pascal. matchday.pas has the rest of the unit.

  Players, ball, referee and linesmen move over a text page in turns; what they do and how it ends is drawn
  from the players' skills. Every decision of the original is here in its order, because the match follows
  from the sequence of random numbers. The rules of matchaux.pas and helpers.pas hold: behaviour, widths,
  random draws and visible order are the original's, names describe the code, addresses are the original's.

  Side 1 is the first club of the fixture with the numbers 1..11, side 0 the second with 12..22. A place is
  counted from the centre spot: across -8..8, along -37..37; Direction gives the way a side plays. }
unit Match;
{$mode fpc}
{$calling pascal}
{$F+,Q-,R-,S-,B-}
interface

uses
  GameData, GameVars, RunTime, Studio, Helpers;

const
  { TMatchPlayer.Task }
  Waiting = 0;
  TakesStart = 1;                    { goes to his place for the kick-off }
  KicksOff = 2;
  Leaves = 3;
  HasLeft = 4;
  Plays = 5;
  Celebrates = 6;
  AtThrowIn = 7;
  AtGoalKick = 8;
  AtCorner = 9;
  AtPenalty = 10;
  AtFreeKick = 11;
  SentAway = 12;                     { sent off or injured }
  IsDown = 13;                       { beaten, for a while }

  { Rows of MatchCounts }
  Corners = 0;
  FreeKicks = 1;
  Penalties = 2;
  Shots = 3;
  OnTarget = 4;
  Saves = 5;
  Fouls = 6;
  Bookings = 7;
  Dismissals = 8;
  Injuries = 9;

{ Commentary }
procedure DrawClock(Minutes, Colour: Word);
procedure GetCommentText(var S: string; Index: Word);
procedure DrawComment(Index, Row: Word; Column: Byte);
procedure BrowseCommentary;
procedure Comment(Side: ShortInt; First, Second: Word; Text: Byte);

{ The teams }
procedure SetCells;
procedure FindMarks;
function BestCaptain(Side: ShortInt): Word;
procedure ChooseTaker(Side: ShortInt; Skill, Kind: Word);
function NumberOfPlayer(Player: Word): Word;
procedure SortTeams;
procedure FillDice;
function TakerSlot(Side: ShortInt; Kind: Word): Word;
procedure SetUpNumber(Number: Word);
procedure ResetMatch;
procedure ChooseColours;

{ Players }
function IsGone(var P: TMatchPlayer): Boolean;
function SideOf(var P: TMatchPlayer): Byte;
function HasOrder(Order: Word; var P: TMatchPlayer): Boolean;
function SkillOf(Number: Word; var P: TMatchPlayer): Word;
procedure ChangeConfidence(Change: Integer; Keep: Boolean; var P: TMatchPlayer);
procedure PunishFoul;
procedure CheckSubstitutes;
procedure AddGoal(Side: ShortInt; Number: Word; At: Byte);
procedure FinishGoal;
procedure ReadMatchKeys;

{ Parts of a match }
procedure PlayFirstHalf;
procedure PlaySecondHalf;
procedure PlayExtraTime;
procedure PlaySecondExtraTime;
procedure CelebrateWin;
procedure LeaveThePitch;
procedure ShootOut;

{ FlyBall, ActPlayer, Celebrate, MoveReferee, SendOff and InjureNumber are public for the comparison only. }

implementation

uses
  MatchAux, Compet, MatchDay;

const
  { TPlayerRecord.Flags }
  Booked = 5;
  SentOff = 6;
  MarksMan = 7;
  { TClub.Tactics and TPlayerRecord.Orders }
  Attack = 1;
  Hurry = 2;
  LongBall = 3;
  Hard = 4;
  Press = 5;
  HoldLine = 6;
  PushUp = 7;
  ManToMan = 8;
  { SetPieceTakers }
  Captain = 1;
  CornerTaker = 2;
  PenaltyTaker = 3;
  FreeKickTaker = 4;
  GoalKickTaker = 5;

  LastComment = 1700;
  Stays = 5;                         { TMatchPlayer.Step }

type
  string35 = string[35];
  PMatchPlayer = ^TMatchPlayer;
  PScorer = ^TScorer;
  TCells = array[1..2000] of Word;
  PCells = ^TCells;

function IsKeeper(Number: Byte): Boolean;
begin
  IsKeeper := (Number = 1) or (Number = 12);
end;

{ ---- Commentary ---- }

{ 00D6. The minutes left in large digits; 0060 and 0020 draw one from seven strokes. }
procedure DrawClock(Minutes, Colour: Word);
var
  Cells: PCells;
  S: string[5];

  procedure DrawDigit(Digit: Char; Place: Word);
  var
    I, At: Word;
  begin
    for I := 1 to 7 do
      if DigitSegments[I, Ord(Digit) - 48] <> 0 then
      begin
        At := Place + SegmentPlaces[I];
        if I < 4 then
          FillCells(@Cells^[At + 1], 4, Colour + 223)
        else
        begin
          Cells^[At] := Colour + 220;
          Cells^[At + 80] := Colour + 219;
        end;
      end;
  end;

begin
  Cells := PCells(VisiblePage);
  Colour := Colour shl 8;
  DrawScreen(ClockDigits, VisiblePage);
  NumberText(S, Minutes);
  if Length(S) = 2 then
    DrawDigit(S[1], 29);
  DrawDigit(S[Length(S)], 35);
end;

{ 03E4. A comment with its names: #1 stands for the first player, #2 at the end for the second. }
procedure GetCommentText(var S: string; Index: Word);
var
  T: string35;
  Name: string[10];
  C: ^TComment;
begin
  C := @Commentary[Index];
  T := CommentaryTexts[C^.Text];
  if Length(T) <> 0 then
  begin
    if T[1] = #1 then
    begin
      T[1] := ' ';
      Surname(Name, C^.Player);
      T := Name + T;
    end;
    if T[Length(T)] = #1 then
    begin
      Dec(T[0]);
      Surname(Name, C^.Player);
      T := T + ' ' + Name;
    end;
    if T[Length(T)] = #2 then
    begin
      Dec(T[0]);
      Surname(Name, C^.Other);
      T := T + ' ' + Name;
    end;
  end;
  S := T;
end;

{ 09BD }
procedure DrawComment(Index, Row: Word; Column: Byte);
var
  T: string35;
  Colour: Byte;
begin
  if Commentary[Index].Text = 255 then
    Exit;
  GetCommentText(T, Index);
  if Length(T) < 32 then
    FillBytes(T[Length(T) + 1], 32 - Length(T), 32);
  T[0] := #32;
  Colour := SideColours[Commentary[Index].Side];
  DrawTextIn(Colour, T, Byte(Row), Column, VisiblePage);
  if Row <= 4 then
    DrawTextIn(Colour, T, Byte(Row), Column, KeptScreen);
end;

{ 0B53. The comments since the kick-off, in the half of the page the ball is not in. }
procedure BrowseCommentary;
var
  Current, I, Row, Times: Word;
  Place: PWord;
  AtEnd: Boolean;
begin
  if CommentaryLast = 0 then
    Exit;
  KeptView^ := MatchView^;
  Place := PWord(@CommentaryBox);                  { a stored screen begins with where it goes }
  Place^ := CommentaryPlaces[Ord(Ball.Place.Along < 0)];
  Current := CommentaryLast;
  DrawScreen(CommentaryBox, VisiblePage);
  DrawScreen(CommentaryKeysLine, VisiblePage);
  repeat
    I := Current;
    for Row := 17 downto 1 do
    begin
      AtEnd := Commentary[I].Text = 255;
      if AtEnd then
        ClearBoxIn(0, Byte(Place^ - 399), Byte(Place^ - 367), Byte(Row + 6), Byte(Row + 6), VisiblePage)
      else
      begin
        DrawComment(I, Row + 6, Byte(Place^ - 399));
        StepWord(I, 1, LastComment, -1);
      end;
    end;
    ReadKey;
    case KeyCode of
      KeyUp, KeyPageUp:
        if not AtEnd then
          for Times := 1 to CommentarySteps[Ord(KeyCode = KeyPageUp)] do
            StepWord(Current, 1, LastComment, -1);
      KeyDown, KeyPageDown:
        for Times := 1 to CommentarySteps[Ord(KeyCode = KeyPageDown)] do
          if Current <> CommentaryLast then
            StepWord(Current, 1, LastComment, 1);
      KeyHome:
        begin
          while Commentary[Current].Text <> 255 do
            StepWord(Current, 1, LastComment, -1);
          for Times := 1 to 17 do
            if Current <> CommentaryLast then
              StepWord(Current, 1, LastComment, 1);
        end;
      KeyEnd:
        Current := CommentaryLast;
    end;
  until (KeyCode = KeyEscape) or (KeyCode = KeyEnter);
  MatchView^ := KeptView^;
  SetKeyCode(0);
end;

{ 0F94. First and Second are slots of the side's squad, 0 = nobody. It also changes the first one's mark. }
procedure Comment(Side: ShortInt; First, Second: Word; Text: Byte);
var
  Squad: PSquad;
  I, From: Integer;

  function PlayerAt(Slot: Word): Word;
  begin
    if Slot = 0 then
      PlayerAt := 0
    else
      PlayerAt := Squad^[Slot];
  end;

  { 0D7E. Not the last one again. }
  function IsNew: Boolean;
  var
    C: ^TComment;
  begin
    C := @Commentary[CommentaryLast];
    IsNew := (Text <> C^.Text) or (PlayerAt(First) <> C^.Player) or (PlayerAt(Second) <> C^.Other) or (C^.Side <> Side);
  end;

  { 0E45 }
  function Add: Boolean;
  var
    C: ^TComment;
    Next: Word;
  begin
    Add := False;
    if CommentaryLast <> 0 then
      if not IsNew then
        Exit;
    Inc(Possession[Side]);
    StepWord(CommentaryLast, 1, LastComment, 1);
    C := @Commentary[CommentaryLast];
    C^.Text := Text;
    C^.Player := PlayerAt(First);
    C^.Other := PlayerAt(Second);
    C^.Side := Side;
    Next := CommentaryLast;
    StepWord(Next, 1, LastComment, 1);
    Commentary[Next].Text := 255;
    Add := True;
  end;

begin
  Inc(Marks[Side, First], MarkChanges[Text]);
  Squad := @Clubs^[MatchClubs[Side]].Squad;
  if not Add then
    Exit;
  From := Integer(CommentaryLast) - 2;
  for I := CommentaryLast downto From do
    if I > 0 then
      DrawComment(I, I - CommentaryLast + 4, 42);
  CommentaryView := MatchView;
end;

{ ---- Who is who ---- }

{ 1CA1 }
function IsGone(var P: TMatchPlayer): Boolean;
begin
  IsGone := CannotPlay(P.Player);
end;

{ 1CBB }
function SideOf(var P: TMatchPlayer): Byte;
begin
  SideOf := Ord(P.Number < 12);
end;

{ 1CD6 }
function OwnerSide: Byte;
begin
  OwnerSide := Ord(Owner < 12);
end;

function Other(Side: Byte): Byte;
begin
  Other := Ord(Side = 0);
end;

{ 1E9F }
function SlotOf(var P: TMatchPlayer): Word;
begin
  if P.Number > 11 then
    SlotOf := P.Number - 11
  else
    SlotOf := P.Number;
end;

{ 1ECC. The sides change ends at each period; PeriodEnd says at which minute this one ends. }
function Direction(var P: TMatchPlayer): Integer;
begin
  Direction := DownUp[SideOf(P) xor Ord(LongInt(MinutesLeft) > PeriodEnd)];
end;

function KeeperOf(Side: Byte): PMatchPlayer;
begin
  KeeperOf := @MatchPlayers[SideStarts[Side] + 1];
end;

function OwnerPlayer: PMatchPlayer;
begin
  OwnerPlayer := @MatchPlayers[Owner];
end;

function PositionOf(var P: TMatchPlayer): Byte;
begin
  PositionOf := Players^[P.Player].Position;
end;

{ 1D89 }
function ReceiverSlot: Word;
begin
  if Receiver > 0 then
    ReceiverSlot := SlotOf(MatchPlayers[Receiver])
  else
    ReceiverSlot := 0;
end;

{ 1DB7. About the player on the ball and the one it goes to. }
procedure Say(Text: Byte);
begin
  Comment(OwnerSide, SlotOf(OwnerPlayer^), ReceiverSlot, Text);
end;

{ 1DE2 }
procedure SayOfReceiver(Text: Byte);
begin
  Comment(Ord(Receiver < 12), ReceiverSlot, SlotOf(OwnerPlayer^), Text);
end;

{ 1E14 }
procedure Announce(Text: Byte);
begin
  Comment(1, 0, 0, Text);
end;

{ 1E28 }
procedure SayOf(Text: Byte; var P: TMatchPlayer);
begin
  Comment(SideOf(P), SlotOf(P), 0, Text);
end;

{ ---- What is drawn ---- }

{ 0143. The figure of a moving man: by the way he faces, and the other leg at each step. }
function PoseOf(Place, Shown: TPlace; var P: TMatchPlayer): Word;
var
  IsBack: Boolean;
  Base: Word;
begin
  IsBack := Direction(P) = -1;
  Base := PoseBases[Ord(IsBack)];
  if Shown.Along <> Place.Along then
  begin
    IsBack := (Place.Along * Direction(P) > Shown.Along * Direction(P)) = IsBack;
    Base := PoseBases[Ord(IsBack)];
  end
  else if Shown.Across <> Place.Across then
    Base := PoseBases[1] + 2;
  PoseOf := P.Pose + Base + 6;
  if (Shown.Across <> Place.Across) or (Shown.Along <> Place.Along) then
    P.Pose := Ord(P.Pose = 0);
end;

{ 02D7, 0207. A keeper is always character 1; the others a figure, position, arrow, letter or number. }
procedure SetCell(var P: TMatchPlayer);
var
  Number: Word;

  function LabelOf: Word;
  begin
    LabelOf := 0;
    case PByte(LabelStyle)^ of
      0: LabelOf := PoseOf(P.Place, P.Shown, P);
      1: LabelOf := PositionLetters[Players^[MatchPlayers[Number].Player].Position];
      2: LabelOf := TeamArrows[Ord(Number < 12) xor Ord(LongInt(MinutesLeft) > PeriodEnd)];
      3: LabelOf := TeamLetters[Ord(Number < 12)];
      4: LabelOf := Word(Number - 1) mod 11 + 47;
    end;
  end;

begin
  Number := P.Number;
  if IsKeeper(P.Number) then
    P.Cell := KeeperColours[SideOf(P)] shl 8 + 1
  else
    P.Cell := SideColours[SideOf(P)] shl 8 + LabelOf;
end;

{ 033E. They take their figure from a goalkeeper, and with it his step. }
procedure SetOfficialCells;
var
  I: Byte;
begin
  for I := 0 to 1 do
    Linesmen[I].Cell := PoseOf(Linesmen[I].Place, Linesmen[I].Shown, KeeperOf(OwnerSide)^) + $500;
  Referee.Sign.Cell := PoseOf(Referee.Sign.Place, Referee.Sign.Shown, KeeperOf(OwnerSide)^) + $500;
end;

{ 03BB }
procedure SetCells;
var
  I: Word;
begin
  for I := 1 to 22 do
    SetCell(MatchPlayers[I]);
  SetOfficialCells;
end;

function CellAt(Page: PScreenPage; Place: TPlace): PWord;
begin
  CellAt := @Page^[15 + Place.Across, 40 + Place.Along];
end;

{ ---- The teams ---- }

{ 10B9. Man to man: each side's players choose opponents, line by line from the attack back. }
procedure FindMarks;
var
  Side: Byte;
  I, J: Word;
  Own, Others: string[10];           { positions by slot, from the second on; #0 = not to be had }
  Found: array[1..11] of Byte;
  P: PMatchPlayer;
  C: PClub;

  { 1000 }
  procedure Choose(Low, High: Byte);
  var
    Choice, Slot, Marker: Word;
    Position: Byte;
  begin
    for Choice := 1 to 4 do
      for Slot := 11 downto 2 do
      begin
        Position := Ord(Others[Slot - 1]);
        if (Position < Low) or (Position > High) then
          Continue;
        Marker := TextPos(Chr(Markers[Choice, Position]), Own) + 1;
        if Marker > 1 then
        begin
          Own[Marker - 1] := #0;
          Others[Slot - 1] := #0;
          Found[Marker] := Slot;
        end;
      end;
  end;

begin
  for Side := 0 to 1 do
  begin
    P := KeeperOf(Side);
    P^.Marked := 0;
    P := @MatchPlayers[SideStarts[Side] + 2];
    if PositionOf(P^) = 1 then
      P^.Marked := 0;
    Own[0] := #10;
    Others[0] := #10;
    for I := 2 to 11 do
    begin
      P := @MatchPlayers[SideStarts[Side] + I];
      if (PositionOf(P^) = 1) or BitSet(MarksMan, PlayerRecords^[P^.Player].Flags) or IsGone(P^) then
        Own[I - 1] := #0
      else
        Own[I - 1] := Chr(PositionOf(P^));
      P := @MatchPlayers[SideStarts[Other(Side)] + I];
      if IsGone(P^) then
        Others[I - 1] := #0
      else
        Others[I - 1] := Chr(PositionOf(P^));
    end;
    C := @Clubs^[MatchClubs[Other(Side)]];
    for I := 2 to 11 do
    begin
      P := @MatchPlayers[SideStarts[Side] + I];
      if BitSet(MarksMan, PlayerRecords^[P^.Player].Flags) then
        for J := 2 to 11 do
          if C^.Squad[J] = P^.Marked then
            Others[J - 1] := #0;
    end;
    FillBytes(Found, SizeOf(Found), 0);
    Choose(12, 13);
    Choose(9, 11);
    Choose(5, 8);
    Choose(1, 1);
    Choose(2, 4);
    for I := 2 to 11 do
    begin
      P := @MatchPlayers[SideStarts[Side] + I];
      if BitSet(MarksMan, PlayerRecords^[P^.Player].Flags) then
        Continue;
      P^.Marked := 0;
      if BitSet(ManToMan, Clubs^[MatchClubs[Side]].Tactics) then
        if Found[I] > 0 then
          P^.Marked := C^.Squad[Found[I]];
    end;
  end;
end;

{ 13B8 }
function BestCaptain(Side: ShortInt): Word;
var
  I, Best, Player: Word;
  Most: Integer;                     { a Leadership below 0 counts as very much, once stored as less than nothing }
begin
  Best := 0;
  Most := -1;
  for I := 1 to 11 do
  begin
    Player := Clubs^[MatchClubs[Side]].Squad[I];
    if not CannotPlay(Player) then
      if LongInt(Most) < Leadership(Player) then
      begin
        Best := Player;
        Most := Integer(Leadership(Player));
      end;
  end;
  BestCaptain := Best;
end;

{ 8973. A player's number on the pitch, 0 = not among the eleven. }
function NumberOfPlayer(Player: Word): Word;
var
  I: Word;
  P: ^TPlayer;
begin
  P := @Players^[Player];
  NumberOfPlayer := 0;
  for I := 1 to 11 do
    if Clubs^[P^.Club].Squad[I] = Player then
    begin
      NumberOfPlayer := I + SideStarts[Ord(P^.Club = MatchClubs[1])];
      Exit;
    end;
end;

{ 1455. Kind 5, the goal kick, may be the goalkeeper's. }
procedure ChooseTaker(Side: ShortInt; Skill, Kind: Word);
var
  I: Word;
  P: PMatchPlayer;
begin
  SetPieceTakers[Side, Kind] := 0;
  for I := FirstTakers[Ord(Kind = GoalKickTaker)] + 1 to 11 do
  begin
    P := @MatchPlayers[SideStarts[Side] + I];
    if CannotPlay(P^.Player) then
      Continue;
    if SetPieceTakers[Side, Kind] <> 0 then
      if SkillOf(Skill, P^) <= SkillOf(Skill, MatchPlayers[NumberOfPlayer(SetPieceTakers[Side, Kind])]) then
        Continue;
    SetPieceTakers[Side, Kind] := P^.Player;
  end;
end;

{ 577F. 12 = not among the eleven. }
function TakerSlot(Side: ShortInt; Kind: Word): Word;
var
  I: Word;
  C: PClub;
begin
  C := @Clubs^[MatchClubs[Side]];
  I := 1;
  while I < 12 do
  begin
    if C^.Squad[I] = SetPieceTakers[Side, Kind] then
      Break;
    Inc(I);
  end;
  TakerSlot := I;
end;

{ 1539. A manager's own choice stands once the match has begun; a captain must be on the pitch. }
procedure ChooseTakers;
var
  Side: Byte;
  I: Word;
  IsHuman: Boolean;
  P: PMatchPlayer;
begin
  for Side := 0 to 1 do
  begin
    IsHuman := IsManaged(MatchClubs[Side]);
    if IsHuman and (MatchStarted <> 0) then
    begin
      if CannotPlay(SetPieceTakers[Side, Captain]) or (TakerSlot(Side, Captain) > 11) then
        SetPieceTakers[Side, Captain] := AskTaker(Side, Captain);
    end
    else
    begin
      if not IsHuman then
        SetPieceTakers[Side, Captain] := BestCaptain(Side);
      for I := 2 to 5 do
        ChooseTaker(Side, TakerSkills[I], I);
    end;
    for I := 1 to 11 do
    begin
      P := @MatchPlayers[SideStarts[Side] + I];
      Inc(P^.Bonus, Byte(Leadership(SetPieceTakers[Side, Captain]) * 2));
    end;
  end;
end;

{ 3155. Two neighbours of the same position stand apart. }
procedure SetHomePlaces;
var
  Side: Byte;
  I: Word;
  P, Before: PMatchPlayer;
begin
  for Side := 0 to 1 do
    for I := 1 to 11 do
    begin
      P := @MatchPlayers[SideStarts[Side] + I];
      P^.Home := HomePlaces[PositionOf(P^)];
      if I = 1 then
        Continue;
      Before := @MatchPlayers[SideStarts[Side] + I - 1];
      if Word(P^.Home) <> Word(Before^.Home) then
        Continue;
      if Abs(Integer(P^.Home.Across)) > 4 then
      begin
        Dec(P^.Home.Across, DownUp[Ord(P^.Home.Across > 0)] * 3);
        Dec(Before^.Home.Along, 3);
      end
      else
      begin
        Inc(P^.Home.Across, 3);
        Dec(Before^.Home.Across, 3);
      end;
    end;
end;

function Distance(A, B: TPlace): Word;
begin
  Distance := Word(Abs(Integer(A.Along) - B.Along) + Abs(Integer(A.Across) - B.Across));
end;

{ 21D7. Of each side: who is nearest to the ball, and who of those between it and their goal. }
procedure FindNearest;
var
  Side: Byte;
  I, Least, LeastBehind, Way: Word;
  P: PMatchPlayer;
begin
  for Side := 0 to 1 do
  begin
    Nearest[Side] := SideStarts[Side] + 1;
    NearestBehind[Side] := 0;
    Least := 100;
    LeastBehind := 100;
    for I := 2 to 11 do
    begin
      P := @MatchPlayers[SideStarts[Side] + I];
      if IsGone(P^) or (Owner = P^.Number) or (P^.Task = IsDown) then
        Continue;
      Way := Distance(P^.Place, Ball.Place);
      if Way < Least then
      begin
        Nearest[Side] := P^.Number;
        Least := Way;
      end;
      if P^.Place.Along * Direction(P^) < Ball.Place.Along * Direction(P^) then
        if Way < LeastBehind then
        begin
          NearestBehind[Side] := P^.Number;
          LeastBehind := Way;
        end;
    end;
  end;
end;

{ 8599 }
procedure SetUpPlayer(Number: Word; var P: TMatchPlayer);
var
  Age: Byte;
begin
  P.Number := Byte(Number);
  P.Player := Clubs^[MatchClubs[SideOf(P)]].Squad[SlotOf(P)];
  P.Bonus := Byte(Min(CoachingBonus(Players^[P.Player].Club), PlayerRecords^[P.Player].CareerGames));
  Age := Players^[P.Player].Age;
  if Age > 18 then
    Inc(P.Bonus, 32)
  else if Age > 17 then
    Inc(P.Bonus, 16);
  P.IsMisplaced := IsOutOfPosition(P.Player);
end;

{ 8663 }
procedure SetUpNumber(Number: Word);
var
  P: PMatchPlayer;
begin
  P := @MatchPlayers[Number];
  SetUpPlayer(Number, P^);
  P^.Place := BenchPlace;
  P^.Shown := P^.Place;
  if IsKeeper(P^.Number) then
    P^.Cell := KeeperColours[SideOf(P^)] shl 8 + Lo(P^.Cell)
  else
    P^.Cell := SideColours[SideOf(P^)] shl 8 + Lo(P^.Cell);
  P^.Offset := NoPlace;
  P^.Marked := 0;
  P^.Wait := 0;
  P^.Steps := 0;
  P^.Pose := 0;
  P^.Step := Stays;
end;

{ 164F. The eleven in the order of their positions, with everything that hangs on the order. }
procedure SortTeams;
var
  Side: Byte;
  I, J, Start: Word;
  Sum: LongInt;
  Positions: array[1..11] of Byte;
  C: PClub;

  procedure Follow(var Number: Byte);
  begin
    if Number = Start + J then
      Number := Start + I
    else if Number = Start + I then
      Number := Start + J;
  end;

begin
  for Side := 0 to 1 do
  begin
    C := @Clubs^[MatchClubs[Side]];
    Start := SideStarts[Side];
    Sum := 0;
    for I := 1 to 11 do
      if not CannotPlay(C^.Squad[I]) then
        Sum := Sum + Players^[C^.Squad[I]].Skill;
    SideStrengths[Other(Side)] := Word(Sum div 22) + 1;
    for I := 1 to 11 do
      if CannotPlay(C^.Squad[I]) then
        Positions[I] := 14
      else
        Positions[I] := Players^[C^.Squad[I]].Position;
    for I := 1 to 10 do
      for J := I + 1 to 11 do
        if Positions[J] < Positions[I] then
        begin
          SwapBytes(C^.Squad[J], C^.Squad[I], 2);
          SwapBytes(Positions[J], Positions[I], 1);
          SwapBytes(MatchPlayers[Start + J], MatchPlayers[Start + I], SizeOf(TMatchPlayer));
          SwapBytes(Marks[Side, J], Marks[Side, I], 2);
          SwapBytes(KeptConfidence[Side, J], KeptConfidence[Side, I], 1);
          Follow(Owner);
          Follow(Receiver);
        end;
    for I := Start + 1 to Start + 11 do
      SetUpPlayer(I, MatchPlayers[I]);
  end;
  FindMarks;
  SetCells;
  ChooseTakers;
  SetHomePlaces;
  FindNearest;
  Word(MatchPlayers[1].Offset) := 0;
  Word(MatchPlayers[12].Offset) := 0;
end;

{ 19CA. Small numbers from 0 to 15 for the whole match; the seed is the week, so they are always the same. }
procedure FillDice;
var
  I: Word;
begin
  PWord(StudioSeedPtr)^ := GameState^.Season * 58 + GameState^.Week;
  for I := 1 to 255 do
    Dice[I] := Byte(RandomNumber(16) - 1);
  DiceNext := MatchClubs[1];
end;

{ 19A0 }
function RollDice: Word;
begin
  RollDice := Dice[DiceNext];
  if DiceNext = 255 then
    DiceNext := 1
  else
    Inc(DiceNext);
end;

{ 1A18 }
procedure RaiseFlag(Ahead: Boolean);
begin
  if Ahead then
    SignalFlag.Cell := $0EAF
  else
    SignalFlag.Cell := $0EAE;
  IsFlagUp := 1;
end;

{ 1A38 }
procedure LowerFlag;
begin
  HideMarker(PMarker(@SignalFlag)^);
  IsFlagUp := 0;
end;

{ ---- Skills and orders ---- }

{ 1A4C. A player's own instruction, or the team's. }
function HasOrder(Order: Word; var P: TMatchPlayer): Boolean;
var
  R: ^TPlayerRecord;
begin
  if (Order = Hard) and (Competitive = 0) then
  begin
    HasOrder := False;
    Exit;
  end;
  R := @PlayerRecords^[P.Player];
  if Order < 5 then
    if BitSet(Order + 4, R^.Orders) then
    begin
      HasOrder := BitSet(Order, R^.Orders);
      Exit;
    end;
  HasOrder := BitSet(Order, Clubs^[MatchClubs[SideOf(P)]].Tactics);
end;

{ 9F6E. One of 22 skills: Skill in the shape of position and Nature. }
function RawSkill(Player, Number: Word): Word;
var
  P: ^TPlayer;
  Part: Word;
begin
  P := @Players^[Player];
  Part := SkillShapes[P^.Nature, SkillsByPosition[P^.OwnPosition, Number]];
  RawSkill := Word(Part * (P^.Skill + 1)) shr 5;
end;

{ 1AE2. A skill on the day: with confidence, energy, experience and the home ground.
  For an over-confident player of a side that is not boastful the original adds 32 to a variable it never
  set, so his confidence is whatever an earlier call left on the stack. }
function SkillOf(Number: Word; var P: TMatchPlayer): Word;
var
  R: ^TPlayerRecord;
  Value, Skill: Word;
begin
  R := @PlayerRecords^[P.Player];
  if R^.Confidence < 32 then
    Value := Word(R^.Confidence + 1)
  else if IsBoastful[Ord(Players^[P.Player].Club = MatchClubs[1])] = 0 then
    Value := 32
  else
    Value := 0;
  if Number >= 21 then
    Inc(Value, 32)
  else
    Inc(Value, Word(R^.Energy));
  Skill := RawSkill(P.Player, Number);
  if P.IsMisplaced then
    Skill := Skill shr 1;
  Value := Word(Value * Skill) shr 8 + Skill shr 2;
  if BonusSkills[Number] <> 0 then
    Inc(Value, P.Bonus);
  if (P.Number < 12) and (HomeAdvantage <> 0) then
    Inc(Value, Value shr 4);
  if Value < 1 then
    Value := 1;
  SkillOf := Value;
end;

{ 1BD6. Against the strength of the other side. }
function Succeeds(Number: Word; var P: TMatchPlayer): Boolean;
var
  Limit: Word;
begin
  Limit := RandomNumber(SideStrengths[SideOf(P)]);
  Succeeds := SkillOf(Number, P) > Limit;
end;

{ 1C1E. Everybody but the one with the ball, the one it goes to and those who are gone. }
function AllHaveTask(Task: Byte): Boolean;
var
  I, Count: Word;
begin
  Count := 0;
  for I := 1 to 22 do
    if (MatchPlayers[I].Task = Task) or (Owner = I) or (Receiver = I) or IsGone(MatchPlayers[I]) then
      Inc(Count);
  AllHaveTask := Count = 22;
end;

{ 1C7E }
procedure GiveTask(Task: Byte);
var
  I: Word;
begin
  for I := 1 to 22 do
    MatchPlayers[I].Task := Task;
end;

{ 1CEC. The one with the ball is behind the goalkeeper. }
function IsPastKeeper: Boolean;
begin
  IsOnTarget := Ord(Abs(Integer(OwnerPlayer^.Place.Along)) >= Abs(Integer(KeeperOf(Other(OwnerSide))^.Place.Along)));
  IsPastKeeper := IsOnTarget <> 0;
end;

{ 1D3A }
procedure FindOwner;
begin
  if Owner = 0 then
    Exit;
  while IsGone(OwnerPlayer^) do
    StepAround(Owner, SideStarts[OwnerSide] + 2, SideStarts[OwnerSide] + 11, 1);
end;

{ 1E4E }
function IsWithOwner(var P: TMatchPlayer): Boolean;
begin
  IsWithOwner := SideOf(P) = OwnerSide;
end;

{ 1E71 }
function IsFresh(var P: TMatchPlayer): Boolean;
begin
  IsFresh := OneIn(Word(33 - PlayerRecords^[P.Player].Energy));
end;

{ ---- Places ---- }

{ How far along the pitch, seen from his own goal. }
function AlongOf(var P: TMatchPlayer): Integer;
begin
  AlongOf := P.Place.Along * Direction(P);
end;

function BallAlong(var P: TMatchPlayer): Integer;
begin
  BallAlong := Ball.Place.Along * Direction(P);
end;

{ 1F0C }
function HasBall(var P: TMatchPlayer): Boolean;
begin
  HasBall := (Owner = P.Number) and (Ball.IsMoving = 0);
end;

{ 1F33 }
function IsInOwnHalf(var P: TMatchPlayer): Boolean;
begin
  IsInOwnHalf := AlongOf(P) < 0;
end;

{ 1F5E }
function Turned(Place: TPlace; var P: TMatchPlayer): TPlace;
var
  Result_: TPlace;
begin
  Result_.Along := ShortInt(Place.Along * Direction(P));
  Result_.Across := ShortInt(Place.Across * Direction(P));
  Turned := Result_;
end;

{ 1F99 }
function HasArrived(var P: TMatchPlayer): Boolean;
begin
  HasArrived := Word(P.Place) = Word(P.Target);
end;

{ 1FB6 }
function IsAtBall(var P: TMatchPlayer): Boolean;
begin
  IsAtBall := Word(P.Place) = Word(Ball.Place);
end;

{ 1FD3 }
function IsBallAhead(Margin: Integer; var P: TMatchPlayer): Boolean;
begin
  IsBallAhead := BallAlong(P) > Margin + AlongOf(P);
end;

{ 2029 }
function IsAheadOfBall(Margin: Integer; var P: TMatchPlayer): Boolean;
begin
  IsAheadOfBall := Margin + BallAlong(P) < AlongOf(P);
end;

{ 207F }
function IsInGoalmouth(Place: TPlace; var P: TMatchPlayer): Boolean;
begin
  IsInGoalmouth := (Place.Along * Direction(P) < 0) and (Abs(Integer(Place.Along)) >= 33) and (Abs(Integer(Place.Across)) <= 2);
end;

{ 20C5 }
function IsInArea(Place: TPlace): Boolean;
begin
  IsInArea := (Abs(Integer(Place.Along)) >= 25) and (Abs(Integer(Place.Across)) <= 5);
end;

{ 20F5 }
function IsInOwnArea(Place: TPlace; var P: TMatchPlayer): Boolean;
begin
  IsInOwnArea := (Place.Along * Direction(P) < 0) and IsInArea(Place);
end;

{ 2129 }
function IsInTheirArea(Place: TPlace; var P: TMatchPlayer): Boolean;
begin
  IsInTheirArea := (Place.Along * Direction(P) > 0) and IsInArea(Place);
end;

{ 215D. The higher the position's number, the nearer he must be. }
function CanShoot(var P: TMatchPlayer): Boolean;
var
  Along: Integer;
begin
  CanShoot := False;
  if IsInOwnHalf(P) then
    Exit;
  Along := Abs(Integer(P.Place.Along));
  if Along >= PositionOf(P) + 12 then
    CanShoot := Abs(Integer(P.Place.Across)) <= ShotWidths[Ord(Along > 28)];
end;

{ 2304 }
function NumberAt(Slot: Word; var P: TMatchPlayer): Word;
begin
  NumberAt := SideStarts[SideOf(P)] + Slot;
end;

{ ---- Passes, shots and clearances ---- }

procedure CallOffside; forward;

{ 6F6E }
procedure TakeBall(var P: TMatchPlayer);
begin
  Owner := P.Number;
  Ball.Steps := 0;
  Receiver := 0;
  Ball.IsMoving := 0;
  Ball.IsHigh := 0;
  KickKind := 0;
end;

{ 3B21 }
procedure FallDown(var P: TMatchPlayer);
begin
  P.Task := IsDown;
  P.Target := P.Place;
  P.Wait := Byte(RollDice + 4);
  if IsKeeper(P.Number) then
    Inc(P.Wait, 10);
end;

{ 2327. The best of the team-mates not too far behind the ball: near ones for a careful side, far ones for
  long balls or from the own half. }
function FindReceiver(var P: TMatchPlayer): Word;
var
  IsLong: Boolean;
  Best, Before, Found, I: Word;
  Q: PMatchPlayer;
begin
  IsLong := HasOrder(LongBall, P) or (IsInOwnHalf(P) and not IsKeeper(P.Number));
  Best := PassBiases[Ord(IsLong)] + RollDice;
  Found := P.Number;
  for I := NumberAt(11, P) downto NumberAt(2, P) do
  begin
    Q := @MatchPlayers[I];
    if P.Number = I then
      Continue;
    if IsGone(Q^) then
      Continue;
    if IsBallAhead(10, Q^) or (Q^.Task = IsDown) then
      Continue;
    Before := Best;
    Best := Distance(Q^.Place, P.Place);
    if (Best > Before) = IsLong then
    begin
      if P.Number <> Found then
        if not CoinFlip then
        begin
          Best := Before;
          Continue;
        end;
      Found := Q^.Number;
    end
    else
      Best := Before;
  end;
  if P.Number = Found then
    for I := NumberAt(2, P) to NumberAt(11, P) do
      if P.Number <> I then
        if not IsGone(MatchPlayers[I]) then
          Found := MatchPlayers[I].Number;
  FindReceiver := Found;
end;

{ 2505. Looks at every kick for a team-mate behind the last defender; the linesman of that half stands there. }
procedure CheckOffside(var P: TMatchPlayer);
var
  I: Word;
  Q: PMatchPlayer;
begin
  if IsInPlay = 0 then
  begin
    IsInPlay := 1;
    Exit;
  end;
  for I := NumberAt(1, P) to NumberAt(11, P) do
  begin
    Q := @MatchPlayers[I];
    if (Q^.Number = P.Number) or (OffsidePlayer <> 0) or (Q^.Number = ThrowInTaker) then
      Continue;
    if not IsAheadOfBall(0, Q^) then
      Continue;
    if (KickKind >= 1) and (KickKind <= 4) then
      Continue;
    if Abs(Integer(Q^.Place.Along)) <= Abs(Integer(Linesmen[Other(OwnerSide)].Place.Along)) then
      Continue;
    if (Q^.Place.Along > 0) = (Direction(Q^) > 0) then
      if Q^.Wait = 0 then
      begin
        OffsidePlayer := I;
        OffsidePlace := Q^.Place;
        IsFlagTold := 0;
        Exit;
      end;
  end;
end;

{ 2625. Kinds: 1 shot, 2 header at goal, 3 penalty, 4 free kick at goal, 5 cross, 6 pass, 7 long pass,
  8 throw, 9 clearance, 10 long kick, 11 header. }
procedure Kick(Target: TPlace; Kind: Word; var P: TMatchPlayer);
var
  Across, Along: ShortInt;
begin
  P.Step := Stays;
  Ball.IsMoving := 1;
  Owner := P.Number;
  Across := ShortInt(Target.Across - Ball.Place.Across);
  Along := ShortInt(Target.Along - Ball.Place.Along);
  Ball.AcrossStep := 0;
  Ball.AlongStep := 0;
  if Abs(Integer(Across)) > Abs(Integer(Along)) then
  begin
    Ball.AcrossStep := DownUp[Ord(Across > 0)];
    Ball.Steps := Abs(Integer(Across));
    if Abs(Integer(Along)) >= Abs(Integer(Across)) div 2 then
    begin
      Ball.AlongStep := DownUp[Ord(Along > 0)];
      Inc(Ball.Steps, Abs(Integer(Along)));
    end;
  end
  else
  begin
    Ball.AlongStep := DownUp[Ord(Along > 0)];
    Ball.Steps := Abs(Integer(Along));
    if Abs(Integer(Across)) > 0 then
      if Abs(Integer(Across)) >= Abs(Integer(Along)) div 2 then
      begin
        Ball.AcrossStep := DownUp[Ord(Across > 0)];
        Inc(Ball.Steps, Abs(Integer(Across)));
        if Abs(Integer(Along)) >= Abs(Integer(Across)) div 2 then
          Ball.AlongStep := Ball.AlongStep * 2;
      end;
  end;
  if Kind = 6 then
    if Ball.Steps > 20 then
      Kind := 7
    else if IsKeeper(P.Number) then
      if IsInOwnArea(Ball.Place, P) then
        Kind := 8;
  KickKind := Byte(Kind);
  if (Kind >= 1) and (Kind <= 4) then
    Ball.Steps := Word(Max(Ball.Steps + 5, SkillOf(KickSkills[Kind], P) div 3))
  else if (Kind <> 8) and (Ball.Steps > 1) and (Owner <> Receiver) then
    if not Succeeds(KickSkills[Kind], P) then
    begin
      Receiver := 0;                             { it goes astray }
      if not IsKeeper(P.Number) then
        if Kind = 5 then
          Inc(Ball.Steps, RandomNumber(Ball.Steps shr 1))
        else if CoinFlip or (IsReady <> 0) then
          Dec(Ball.Steps, RandomNumber(Ball.Steps shr 1))
        else if Ball.AcrossStep = 0 then
        begin
          Ball.AcrossStep := DownUp[Ord(CoinFlip)];
          Inc(Ball.AlongStep, DownUp[Ord(Ball.AlongStep > 0)]);
        end
        else if Abs(Ball.AlongStep) = 1 then
          Ball.AlongStep := 0
        else
          Ball.AlongStep := DownUp[Ord(CoinFlip)];
    end;
  IsReady := 0;
  Ball.Steps := Word(Max(2, Ball.Steps div (Abs(Ball.AcrossStep) + Abs(Ball.AlongStep))));
  BallTarget := Ball.Place;
  Inc(BallTarget.Along, ShortInt(Ball.AlongStep * Ball.Steps));
  Inc(BallTarget.Across, ShortInt(Ball.AcrossStep * Ball.Steps));
  Beep(10, 1);
  CheckOffside(P);
end;

{ 293A. To himself: he runs with the ball. }
procedure PassTo(Number: Word; var P: TMatchPlayer);
var
  Target: TPlace;
  Q: PMatchPlayer;

  procedure AddWay;
  begin
    Inc(Target.Along, ShortInt(Ball.AlongStep * Ball.Steps));
    Inc(Target.Across, ShortInt(Ball.AcrossStep * Ball.Steps));
  end;

begin
  if OffsidePlayer > 0 then
  begin
    CallOffside;
    Exit;
  end;
  Q := @MatchPlayers[Number];
  Target := Q^.Place;
  if IsInOwnArea(Target, Q^) then
    Exit;
  if P.Number = Number then
  begin
    Inc(Target.Along, ShortInt(Direction(P) * Integer(RollDice + 1) div 2));
    Ball.IsHigh := 0;
  end
  else if Abs(Integer(Target.Along)) < 25 then
    Inc(Target.Along, ShortInt(Direction(P) * Integer(RandomNumber(PositionOf(Q^))) div 4));
  Q^.Task := Plays;
  Receiver := Byte(Number);
  if IsHeader <> 0 then
    Kick(Target, 11, P)
  else
    Kick(Target, 6, P);
  Target := BallTarget;
  if P.Number = Number then
    if Ball.AlongStep <> 0 then
      if OneIn(3) then
      begin
        if Ball.Steps > 2 then
          Ball.Steps := Ball.Steps div 3;
        Target := Ball.Place;
        Ball.AcrossStep := DownUp[Ord(CoinFlip)];
        Inc(Ball.AlongStep, DownUp[Ord(Ball.AlongStep > 0)]);
        AddWay;
        if not Within37x8(Target) then
          if Succeeds(14, P) then
            if Abs(Integer(Target.Across)) > 8 then
              Ball.AcrossStep := 0
            else
              Inc(Ball.AlongStep, DownUp[Ord(Ball.AlongStep < 0)]);
        Target := Ball.Place;
        AddWay;
      end;
  if WeightedDistance(Ball) > 20 then
    Ball.IsHigh := 1
  else
  begin
    Ball.IsHigh := 0;
    if Receiver <> Owner then
      if WeightedDistance(Ball) > 10 then
        if CoinFlip then
          Ball.IsHigh := 1;
  end;
  if Receiver = 0 then
    Say(AimlessTexts[Ord(CoinFlip)])
  else if Receiver = Owner then
    Say(RunTexts[Ord(Within37x8(Target))])
  else if KickKind = 8 then
    Say(3)
  else if Ball.IsHigh <> 0 then
    Say(10)
  else if KickKind = 7 then
    Say(9)
  else
    Say(8);
end;

{ 24EB }
procedure Pass(var P: TMatchPlayer);
begin
  PassTo(FindReceiver(P), P);
end;

{ 2BC6 }
procedure KickLong(var P: TMatchPlayer);
var
  Target: TPlace;
begin
  Target := Ball.Place;
  Inc(Target.Along, ShortInt(Direction(P) * Integer(Max(30, RandomNumber(SkillOf(4, P) shr 2)))));
  Receiver := 255;
  Kick(Target, 10, P);
  Ball.IsHigh := 1;
  Say(LongTexts[Ord(Receiver = 0)]);
  Receiver := 0;
end;

{ 2C3D }
procedure ThrowTo(Number: Word; var P: TMatchPlayer);
begin
  Receiver := Byte(Number);
  Kick(MatchPlayers[Number].Place, ThrowKinds[Ord(IsInOwnHalf(P))], P);
  Say(3);
  Ball.IsHigh := Ord(CoinFlip);
  FallDown(P);
end;

{ 2C84 }
procedure KickOut(var P: TMatchPlayer);
begin
  if OffsidePlayer > 0 then
    CallOffside
  else if CoinFlip then
    KickLong(P)
  else
    Pass(P);
end;

{ 2CB4 }
procedure CountOnTarget(Side: Byte);
begin
  if IsTimeUp = 0 then
    Inc(MatchCounts[Side, OnTarget]);
end;

{ 2CCD }
procedure Shoot(Text: Byte; Kind: Word; var P: TMatchPlayer);
var
  First: Boolean;
begin
  if OffsidePlayer = P.Number then
    if CoinFlip then
    begin
      CallOffside;
      Exit;
    end;
  Receiver := 0;
  if Kind <> 2 then
  begin
    First := CoinFlip;
    Inc(Ball.Place.Across, Ord(CoinFlip) - Ord(First));
  end;
  IsOnTarget := Ord((IsPenalty = 0) and (Succeeds(ShotSkills[Ord(Kind = 2)], P) or OneIn(4) or IsPastKeeper));
  Kick(Turned(GoalPlace, P), Kind, P);
  Say(Text);
  if IsTimeUp = 0 then
    Inc(MatchCounts[SideOf(P), Shots]);
  if Kind = 2 then
    Ball.IsHigh := 1
  else if CoinFlip and (Kind = 4) then
    Ball.IsHigh := 1
  else
    Ball.IsHigh := Ord(OneIn(3));
end;

{ 2ED4 }
procedure ShootWith(Text: Byte; var P: TMatchPlayer);
begin
  Shoot(Text, 1, P);
end;

{ 2EEA }
procedure HeadAtGoal(var P: TMatchPlayer);
begin
  Shoot(20, 2, P);
end;

{ 2E53. To the last team-mate in the area, or the first who is a defender (2) or forward (12). }
procedure Cross(var P: TMatchPlayer);
var
  Target: TPlace;
  I: Word;
  Q: PMatchPlayer;
begin
  Word(Target) := 0;
  for I := SideStarts[OwnerSide] + 2 to SideStarts[OwnerSide] + 11 do      { 2DB4 }
  begin
    Q := @MatchPlayers[I];
    if (Q^.Number = P.Number) or CannotPlay(Q^.Player) then
      Continue;
    if not IsInTheirArea(Q^.Place, Q^) then
      Continue;
    Target := Q^.Place;
    if (PositionOf(Q^) = 2) or (PositionOf(Q^) = 12) then
      Break;
  end;
  if Word(Target) = 0 then
    Exit;
  if P.Place.Across < 0 then
    Inc(Target.Across, 5)
  else
    Dec(Target.Across, 5);
  Receiver := 255;
  Kick(Target, 5, P);
  Say(CrossTexts[Ord(Receiver = 0)]);
  Receiver := 0;
  Ball.IsHigh := Ord(not OneIn(8));
  FallDown(P);
end;

{ 2EFE }
procedure ClearFar(Kind: Word; var P: TMatchPlayer);
var
  Target: TPlace;
  IsKick: Byte;
begin
  Receiver := 0;
  Target := Ball.Place;
  IsKick := Ord(Kind = 9);
  Inc(Target.Along, ShortInt(Direction(P)
    * Integer(Max(ClearLeast[IsKick], RandomNumber(SkillOf(ClearSkills[IsKick], P) div ClearDivisors[IsKick])))));
  Kick(Target, ClearKinds[IsKick], P);
  Ball.IsHigh := 1;
  if IsKick <> 0 then
    Say(23)
  else
    Say(24);
end;

{ 2FAA. Out over the side line, or over the goal line. }
procedure ClearOut(Kind: Word; var P: TMatchPlayer);
var
  Target: TPlace;
begin
  if CoinFlip or IsKeeper(P.Number) then
  begin
    Target.Across := DownUp[Ord(P.Place.Across > 0)] * 12;
    Target.Along := ShortInt(DownUp[Ord(P.Place.Along > 0)] * Integer(RandomNumber(40)));
  end
  else
  begin
    Target.Across := ShortInt(DownUp[Ord(P.Place.Across > 0)] * Integer(RandomNumber(8) + 2));
    Target.Along := DownUp[Ord(P.Place.Along > 0)] * 50;
  end;
  Kick(Target, Kind, P);
  Ball.IsHigh := 1;
  if Kind = 11 then
    Say(22)
  else
    Say(21);
end;

{ 3070 }
procedure HeadAway(var P: TMatchPlayer);
begin
  if CoinFlip then
    ClearOut(11, P)
  else
    ClearFar(11, P);
end;

{ 4B14 }
procedure HeadOn(var P: TMatchPlayer);
begin
  TakeBall(P);
  Say(32);
  FindNearest;
  IsHeader := 1;
  PassTo(Nearest[OwnerSide], P);
  IsHeader := 0;
end;

{ 4AB1. The ball springs off. }
procedure LoseControl(var P: TMatchPlayer);
var
  Place: TPlace;

  procedure Move(var Value: ShortInt);
  var
    Steps: Word;
  begin
    Steps := RandomNumber(TouchSteps[Ball.IsHigh]) + 2;
    Inc(Value, ShortInt(DownUp[Ord(CoinFlip)] * Integer(Steps)));
  end;

begin
  Place := P.Place;
  Move(Place.Across);
  Move(Place.Along);
  TakeBall(P);
  Kick(Place, 6, P);
end;

{ 3098. Behind the last defender, but not at the goal line. }
function IsThrough: Boolean;
var
  P: PMatchPlayer;
begin
  P := OwnerPlayer;
  IsThrough := False;
  if IsInOwnHalf(P^) then
    Exit;
  if Abs(Integer(P^.Place.Along)) > Abs(Integer(Linesmen[Other(OwnerSide)].Place.Along)) then
    IsThrough := Abs(Integer(P^.Place.Along)) < 35;
end;

{ 3102 }
function OwnerClears: Boolean;
var
  P: PMatchPlayer;
begin
  P := OwnerPlayer;
  OwnerClears := True;
  if IsInOwnArea(P^.Place, P^) then
    ClearOut(9, P^)
  else if Ball.IsHigh <> 0 then
    HeadOn(P^)
  else
    OwnerClears := False;
end;

{ ---- Without the ball ---- }

{ 325F. 1 forwards, 2 midfield, 3 defence, 4 goalkeeper; attacking sides move up a line. }
function LineOf(var P: TMatchPlayer): Word;
var
  Position: Byte;
  IsUp: Boolean;
begin
  Position := PositionOf(P);
  if Position = 0 then
  begin
    LineOf := 4;
    Exit;
  end;
  IsUp := Position > 11;
  if not IsUp then
    IsUp := HasOrder(Attack, P) and IsWithOwner(P);
  LineOf := LineOfPosition[Ord(Position > 4), Ord(IsUp)];
end;

{ How far from his place his line goes in attack, and stays in defence. }
function AttackDepth(var P: TMatchPlayer): ShortInt;
var
  Up, Line: Word;
begin
  Up := Ord(HasOrder(PushUp, P));
  Line := LineOf(P);
  AttackDepth := AttackDepths[Up, Line];
end;

function DefenceDepth(var P: TMatchPlayer): ShortInt;
var
  Presses, Holds, Line: Word;
begin
  Presses := Ord(HasOrder(Press, P));
  Holds := Ord(HasOrder(HoldLine, P));
  Line := LineOf(P);
  DefenceDepth := DefenceDepths[Presses, Holds, Line];
end;

{ 32DA. His place in the formation, not quite. }
procedure SetTarget(var P: TMatchPlayer);
begin
  case PositionOf(P) of
    0: P.Offset.Across := 0;
    13:
      if P.Task = AtCorner then
        P.Offset.Across := ShortInt(RandomNumber(5) - 3)
      else
        P.Offset.Across := ShortInt(RandomNumber(15) - 8);
  else
    P.Offset.Across := ShortInt(RandomNumber(5) - 3);
  end;
  if P.Offset.Along < 2 then
    Dec(P.Offset.Across, ShortInt(P.Home.Across div 2));
  P.Target.Along := ShortInt(P.Home.Along + P.Offset.Along);
  P.Target.Across := ShortInt(P.Home.Across + P.Offset.Across);
  P.Target := Turned(P.Target, P);
end;

{ 3399 }
function IsNearHome(Place: TPlace; var P: TMatchPlayer): Boolean;
var
  Along: ShortInt;
begin
  Along := ShortInt(P.Home.Along + MarkingDepths[PositionOf(P)]);
  IsNearHome := (Abs(Integer(Place.Across) - P.Home.Across) < 4) and (Abs(Place.Along - Along * Direction(P)) < 9);
end;

{ 340D }
function MovesUp(var P: TMatchPlayer): Boolean;
var
  Line: Word;
begin
  MovesUp := False;
  Line := LineOf(P);
  if P.Offset.Along >= AttackDepth(P) then
    Exit;
  case Line of
    1: MovesUp := IsBallAhead(0, P) or HasOrder(Attack, P) or CoinFlip;
    2: MovesUp := IsBallAhead(0, P) or HasOrder(Attack, P);
    3: MovesUp := IsBallAhead(30, P) or HasOrder(PushUp, P);
  end;
end;

{ 350C }
function DropsBack(var P: TMatchPlayer): Boolean;
var
  Line: Word;
begin
  DropsBack := False;
  Line := LineOf(P);
  if P.Offset.Along <= DefenceDepth(P) then
    Exit;
  case Line of
    1: DropsBack := IsAheadOfBall(15, P);
    2: DropsBack := IsAheadOfBall(0, P);
    3: DropsBack := not IsBallAhead(10, P) or (SlotOf(P) = 2) or (PositionOf(P) = 1);
  end;
end;

{ 35F8 }
procedure StepOffset(var P: TMatchPlayer);
var
  IsForward: Boolean;
begin
  IsForward := IsWithOwner(P);
  if IsForward then
    if PositionOf(P) <= 4 then
      IsForward := IsBallAhead(0, P);
  if IsForward then
    Inc(P.Offset.Along, Ord(MovesUp(P)))
  else
  begin
    Dec(P.Offset.Along, Ord(DropsBack(P)));
    if SlotOf(P) = 2 then
      P.Offset.Across := -P.Home.Across;
  end;
end;

{ 3846. To his place, or after the man he marks. }
procedure MoveFreely(var P: TMatchPlayer);
var
  Place: TPlace;
  Number: Word;
  WasFree: Boolean;

  { 3663 }
  function FindMarked: Boolean;
  var
    I, Extra, Theirs, Own: Word;
    C: PClub;
    Q: PMatchPlayer;
  begin
    FindMarked := False;
    C := @Clubs^[MatchClubs[OwnerSide]];
    WasFree := P.Marked = 0;
    if P.Marked = 0 then
      for I := 2 to 11 do
        if not CannotPlay(C^.Squad[I]) then
          if IsNearHome(MatchPlayers[SideStarts[OwnerSide] + I].Place, P) then
            P.Marked := C^.Squad[I];
    if P.Marked = 0 then
      Exit;
    for I := 2 to 11 do
      if C^.Squad[I] = P.Marked then
        if not CannotPlay(C^.Squad[I]) then
        begin
          Number := SideStarts[OwnerSide] + I;
          Q := @MatchPlayers[Number];
          Place := Q^.Place;
          if IsInOwnHalf(Q^) then
            Exit;
          Extra := 1;
          Theirs := SkillOf(16, Q^);
          Own := SkillOf(8, P);
          if Theirs > Own then
            Inc(Extra, Word(Theirs - Own) shr 4);
          Dec(Place.Along, ShortInt(Direction(P) * Integer(RandomNumber(Extra))));
          FindMarked := True;
          Exit;
        end;
    P.Marked := 0;
  end;

begin
  if IsWithOwner(P) then
  begin
    if not IsFresh(P) then
    begin
      if PositionOf(P) <> 1 then
        Exit;
      if IsBallAhead(10, P) then
        Exit;
    end;
    SetTarget(P);
    Exit;
  end;
  SetTarget(P);
  if IsKeeper(P.Number) then
  begin
    if IsInPlay <> 0 then
      if IsInGoalmouth(Ball.Place, P) or (HasOrder(Attack, P) and IsThrough) then
        P.Target := Ball.Place;
    Exit;
  end;
  if FindMarked then
    if (IsInPlay <> 0) or (Owner <> Number) then
      if PlayerRecords^[P.Player].Energy > Integer(RandomNumber(6)) then
        if HasOrder(Press, P) or (Place.Along * Direction(P) < 0) then
          P.Target := Place;
  if WasFree then
    P.Marked := 0;
end;

{ 3977 }
procedure TakePosition(var P: TMatchPlayer);
var
  Position: Byte;
begin
  if IsKeeper(P.Number) then
  begin
    P.Target := Turned(P.Home, P);
    Exit;
  end;
  if (P.Task = AtCorner) or ((P.Task = AtFreeKick) and (BallAlong(P) > 20)) then
  begin
    if IsWithOwner(P) then
    begin
      Position := PositionOf(P);
      if (Position = 1) or ((Position >= 3) and (Position <= 5)) then
        P.Offset.Along := ShortInt(Abs(Integer(P.Home.Along)) + Integer(RollDice))
      else
        P.Offset.Along := ShortInt(38 - P.Home.Along - Integer(RollDice));
    end
    else
      P.Offset.Along := ShortInt(Integer(RollDice) - 38 - P.Home.Along);
  end
  else if IsWithOwner(P) then
  begin
    P.Offset.Along := ShortInt(Max(20, AttackDepth(P)));
    if IsAheadOfBall(40, P) then
      P.Offset.Along := ShortInt(-Direction(P));
  end
  else
  begin
    P.Offset.Along := DefenceDepth(P);
    LimitByte(P.Offset.Along, 0, ShortInt(Min(42, Abs(Integer(Ball.Place.Along)) * 2)));
  end;
  MoveFreely(P);
end;

{ ---- Fouls, cards, injuries, offside ---- }

{ 3B5A }
function CommitsFoul(var P: TMatchPlayer): Boolean;
var
  Theirs: Word;
begin
  CommitsFoul := False;
  if not OneIn(Word(18 - Hardness(P.Player))) then
    if not HasOrder(Hard, P) then
      Exit;
  Theirs := RandomNumber(Hardness(OwnerPlayer^.Player));
  CommitsFoul := RandomNumber(Hardness(P.Player)) > Theirs;
end;

{ 6E28. A player on the ball takes it with him, one cell ahead. }
procedure DrawPlayer(var P: TMatchPlayer);
begin
  SetCell(P);
  if Word(P.Shown) <> Word(OffPitch) then
    if Word(P.Shown) <> Word(P.Place) then
      CellAt(MatchView, P.Shown)^ := CellAt(PitchView, P.Shown)^;
  P.Shown := P.Place;
  if Word(P.Place) <> Word(OffPitch) then
    CellAt(MatchView, P.Place)^ := P.Cell + Ord((Lo(P.Cell) = 1) and (Owner = P.Number));
  if not HasBall(P) then
    Exit;
  Ball.Place := P.Place;
  if not (IsKeeper(P.Number) and IsInOwnArea(P.Place, P)) then
  begin
    case P.Step of
      1, 2, Stays: Inc(Ball.Place.Along, ShortInt(Direction(P)));
      3: Dec(Ball.Place.Along);
      4: Inc(Ball.Place.Along);
    end;
    if Ball.Place.Along = 38 then
      Ball.Place.Along := 36;
    if Ball.Place.Along = -38 then
      Ball.Place.Along := -36;
  end;
  MoveBall(Ball);
end;

procedure ActPlayer(var P: TMatchPlayer); forward;

{ 6305. Off through the tunnel, while the others wait. }
procedure LeaveField(Number: Word);
var
  P: PMatchPlayer;
  WasInPlay, WasStopped: Byte;
  I: Word;
begin
  P := @MatchPlayers[Number];
  if Word(P^.Place) = Word(OffPitch) then
    Exit;
  Ball.IsMoving := 1;
  P^.Task := SentAway;
  P^.Marked := 0;
  P^.Target := TunnelPlace;
  WasInPlay := IsInPlay;
  IsInPlay := 0;
  WasStopped := IsStopped;
  IsStopped := 0;
  if IsHidden = 0 then
    repeat
      ActPlayer(P^);
      for I := 1 to 22 do
      begin
        WaitTicks(GameState^.MatchDelay);        { 79ED }
        WaitTicks(GameState^.MatchDelay);
        if KeyPressed then
          ReadKey;
        DrawPlayer(MatchPlayers[I]);
      end;
    until HasArrived(P^) or (IsHidden <> 0);
  IsStopped := WasStopped;
  IsInPlay := WasInPlay;
  P^.Place := OffPitch;
  if IsHidden = 0 then
    DrawPlayer(P^);
  P^.Task := Waiting;
end;

procedure AddInjuryTime;
begin
  if InjuryTime < 5 then
    Inc(InjuryTime);
end;

{ 63E3 }
procedure Book(var P: TMatchPlayer);
begin
  SayOfReceiver(50);
  PlaceMarker($0EFE, Referee.Sign.Place, PMarker(@SignalFlag)^);
  WaitTicks(GameState^.MatchDelay * 40);
  HideMarker(PMarker(@SignalFlag)^);
  SetBit(Booked, PlayerRecords^[P.Player].Flags);
  Inc(MatchCounts[SideOf(P), Bookings]);
  AddInjuryTime;
  if not IsManaged(Players^[P.Player].Club) then
    GiveSafeOrders(P.Player);
end;

{ 6489. No side loses more than three men, and a computer side only while it has twelve. }
function CanLosePlayer(Side: Byte): Boolean;
var
  I, Fit: Word;
begin
  CanLosePlayer := False;
  if not IsManaged(MatchClubs[Side]) then
  begin
    Fit := 0;
    for I := 1 to 20 do
      if not CannotPlay(Clubs^[MatchClubs[Side]].Squad[I]) then
        Inc(Fit);
    if Fit <= 11 then
      Exit;
  end;
  CanLosePlayer := MatchCounts[Side, Dismissals] + MatchCounts[Side, Injuries] < 3;
end;

{ 67D0. Keep: also in the value he has after the match. }
procedure ChangeConfidence(Change: Integer; Keep: Boolean; var P: TMatchPlayer);
var
  R: ^TPlayerRecord;
begin
  R := @PlayerRecords^[P.Player];
  Inc(Change, R^.Confidence);
  LimitInteger(Change, 1, 255);
  R^.Confidence := ShortInt(Change);
  if Keep then
    KeptConfidence[SideOf(P), SlotOf(P)] := Byte(Min(R^.Confidence, 32));
end;

{ 6589 }
procedure SendOff(var P: TMatchPlayer); [public, alias: 'SendOff'];
var
  I: Word;
  Side, Position: Byte;
  Gone: Word;
  C: PClub;
  Q: PMatchPlayer;
  Other_: ^TPlayer;
  R: ^TPlayerRecord;
begin
  Side := SideOf(P);
  if not CanLosePlayer(Side) then
    Exit;
  SayOfReceiver(51);
  PlaceMarker($0CFE, Referee.Sign.Place, PMarker(@SignalFlag)^);
  R := @PlayerRecords^[P.Player];                { 6549 }
  SetBit(SentOff, R^.Flags);
  ClearBit(Booked, R^.Flags);
  Inc(MatchCounts[Side, Dismissals]);
  LeaveField(P.Number);
  AddInjuryTime;
  HideMarker(PMarker(@SignalFlag)^);
  ChangeConfidence(-2, True, P);
  for I := 1 to 11 do
  begin
    Q := @MatchPlayers[SideStarts[Other(Side)] + I];
    if not IsGone(Q^) then
      ChangeConfidence(2, False, Q^);
  end;
  Gone := P.Player;
  C := @Clubs^[Players^[Gone].Club];
  Position := Players^[Gone].Position;
  if IsManaged(Players^[Gone].Club) then
  begin
    if Position = 0 then
      IsSubstitutionAsked := 1;
    Exit;
  end;
  FillGap(C^.Squad, P.Number);
  for I := 1 to 11 do
  begin
    Q := @MatchPlayers[SideStarts[Side] + I];
    if IsGone(Q^) then
      Continue;
    Other_ := @Players^[Q^.Player];
    if Other_^.Position <> Other_^.OwnPosition then
      if Other_^.Position = Players^[Gone].Position then
      begin
        Substitute(C^.Squad, SideStarts[SideOf(Q^)] + I, SideOf(Q^), True);
        Break;
      end;
  end;
  for I := 12 to 20 do
  begin
    Other_ := @Players^[C^.Squad[I]];
    if Other_^.Position = 0 then
      if Other_^.OwnPosition <> 0 then
        Other_^.Position := Other_^.OwnPosition;
  end;
end;

{ 6849 }
procedure InjureNumber(var P: TMatchPlayer); [public, alias: 'InjureNumber'];
var
  Side: Byte;
begin
  if IsGone(P) then
    Exit;
  Side := SideOf(P);
  if not CanLosePlayer(Side) then
    Exit;
  SayOf(52, P);
  Injure(P.Player);
  LeaveField(P.Number);
  ChangeConfidence(-2, True, P);
  AddInjuryTime;
  Inc(MatchCounts[Side, Injuries]);
  if not IsManaged(Players^[P.Player].Club) then
    Substitute(Clubs^[Players^[P.Player].Club].Squad, P.Number, Side, True)
  else if (PositionOf(P) = 0) or (SubstitutesLeft[Side] > 0) then
    IsSubstitutionAsked := 1;
end;

{ 770E. The referee follows play from a distance, or IsNear runs to it. }
procedure MoveReferee(IsNear: Boolean; var R: TReferee); [public, alias: 'MoveReferee'];
begin
  if IsNear then
  begin
    R.Target.Along := Ball.Place.Along;
    R.Target.Across := Ball.Place.Across + 1;
    Inc(R.Sign.Place.Along, DownUp[Ord(R.Target.Along > R.Sign.Place.Along)]);
    Inc(R.Sign.Place.Across, DownUp[Ord(R.Target.Across > R.Sign.Place.Across)]);
    SetOfficialCells;
    MoveMarker(PMarker(@R)^);
    CellAt(MatchView, R.Sign.Place)^ := R.Sign.Cell;
    Exit;
  end;
  if Ball.Place.Along > 0 then
    R.Target.Along := ShortInt(Min(Ball.Place.Along + 1, Integer(RandomNumber(2) + 30)))
  else
    R.Target.Along := ShortInt(Max(Ball.Place.Along - 1, -30 - Integer(RandomNumber(2))));
  R.Target.Across := ShortInt(R.Target.Along div 4 + 1);
  LimitByte(R.Target.Across, -5, 5);
  if Word(R.Target) <> Word(R.Sign.Shown) then
  begin
    if R.Target.Along <> R.Sign.Place.Along then
      Inc(R.Sign.Place.Along, DownUp[Ord(R.Target.Along > R.Sign.Place.Along)]);
    if R.Target.Across <> R.Sign.Place.Across then
      Inc(R.Sign.Place.Across, DownUp[Ord(R.Target.Across > R.Sign.Place.Across)]);
    if Chr(CellAt(PitchView, R.Sign.Place)^) in TKeys(FigureCells) then
      R.Sign.Place := R.Sign.Shown;
  end;
  SetOfficialCells;
  MoveMarker(PMarker(@R)^);
end;

{ 6935 }
procedure StopForFoul(IsNear: Boolean);
var
  I: Word;
begin
  IsInPlay := 0;
  PlayWhistle(4);
  for I := 1 to 10 do
  begin
    DrawPlayer(OwnerPlayer^);
    WaitTicks(GameState^.MatchDelay * 4);
    DrawPlayer(MatchPlayers[Receiver]);
    WaitTicks(GameState^.MatchDelay * 4);
    MoveReferee(IsNear, Referee);
  end;
  LowerFlag;
  ThrowInTaker := 0;
end;

{ 69B8. Receiver is the one who fouled the owner of the ball. }
procedure PunishFoul;
var
  P: PMatchPlayer;
begin
  P := @MatchPlayers[Receiver];
  if RollDice < 4 then
  begin
    if BitSet(Booked, PlayerRecords^[P^.Player].Flags) then
      SendOff(P^)
    else
      Book(P^);
  end
  else if OneIn(32) then
    SendOff(P^);
  if RollDice = 1 then
    if Hardness(OwnerPlayer^.Player) > Hardness(MatchPlayers[Receiver].Player) then
      InjureNumber(MatchPlayers[Receiver])
    else
      InjureNumber(OwnerPlayer^);
end;

{ 6B2F. At every stop: the managers' wishes, and the computer sides' weak players from the second half on. }
procedure CheckSubstitutes;
var
  Side: Byte;
  I: Word;
  IsUnable: Boolean;
  P: PMatchPlayer;
  R: ^TPlayerRecord;
begin
  for Side := 0 to 1 do
    if IsManaged(MatchClubs[Side]) then
    begin
      IsUnable := CannotPlay(KeeperOf(Side)^.Player);
      if IsSubstitutionAsked = 0 then
        Continue;
      if not IsUnable then
        if (Word(MinutesLeft + InjuryTime) = 0) or (ReplacementsLeft(Side) = 0) then
          Continue;
      if ReplacementsLeft(Side) > 0 then
        IsStopped := 1;
      SpeakerOff;
      TellSubstitution(IsUnable, Side);
      if (Lo(KeyCopy) <> 1) or IsUnable then
        ShowMatchDialog(True);
      IsStopped := 0;
    end
    else if ReplacementsLeft(Side) > 0 then
      for I := 11 downto 1 do
      begin
        P := @MatchPlayers[SideStarts[Side] + I];
        R := @PlayerRecords^[P^.Player];
        if BitSet(SentOff, R^.Flags) or (R^.Energy <= 0) then
          Continue;
        if (MinutesLeft <= 1) or (I <= 1) or (MinutesLeft >= 35) then
          Continue;
        if Marks[Side, I] < 90 - Integer(MinutesLeft) then
        begin
          Substitute(Clubs^[MatchClubs[Side]].Squad, P^.Number, Side, False);
          if SubstitutesLeft[Side] = 0 then
            Break;
        end;
      end;
end;

{ ---- Set pieces ---- }

{ 57E3 }
procedure GiveSetPiece(Number: Byte; Task: Byte);
var
  P: PMatchPlayer;
begin
  Owner := Number;
  FindOwner;
  Receiver := 0;
  Ball.IsMoving := 1;
  Ball.Steps := 0;
  GiveTask(Task);
  P := OwnerPlayer;
  case Task of
    AtPenalty:
      begin
        SpotPlace.Across := 0;
        SpotPlace.Along := ShortInt(Direction(P^) * 28);
      end;
    AtCorner:
      begin
        SpotPlace.Across := DownUp[Ord(Ball.Place.Across > 0)] * 8;
        SpotPlace.Along := DownUp[Ord(Ball.Place.Along > 0)] * 36;
      end;
    AtFreeKick:
      SpotPlace := Ball.Place;
    AtGoalKick:
      begin
        SpotPlace.Across := DownUp[Ord(Ball.Place.Across > 0)] * 2;
        SpotPlace.Along := ShortInt(-Direction(P^) * 33);
      end;
    AtThrowIn:
      begin
        SpotPlace.Across := DownUp[Ord(Ball.Place.Across > 0)] * 8;
        SpotPlace.Along := Ball.Place.Along;
      end;
  else
    SpotPlace := P^.Place;
  end;
  P^.Target := SpotPlace;
  Ball.Place := SpotPlace;
  P^.Wait := Byte(RollDice + Ord(CanShoot(P^)) * 10 + 10);
end;

{ 5902 }
procedure GiveToTaker(Side: Byte; Kind: Word; Task: Byte);
var
  Slot: Word;
begin
  if IsManaged(MatchClubs[Side]) then
    SetPieceTakers[Side, Kind] := AskTaker(Side, Kind)
  else
    ChooseTaker(Side, TakerSkills[Kind], Kind);
  Slot := TakerSlot(Side, Kind);
  if Slot < 12 then
    GiveSetPiece(Byte(SideStarts[Side] + Slot), Task)
  else
    GiveSetPiece(Nearest[Side], Task);
end;

{ 5996 }
procedure SayAndCount(Row, Text: Byte);
begin
  Say(Text);
  Inc(MatchCounts[OwnerSide, Row]);
end;

{ 59B7 }
procedure GiveThrowIn;
begin
  if IsTimeUp <> 0 then
    Exit;
  OffsidePlayer := 0;
  CheckSubstitutes;
  GiveSetPiece(Nearest[Other(OwnerSide)], AtThrowIn);
  Say(43);
  RaiseFlag(Direction(OwnerPlayer^) > 0);
end;

{ 5A06 }
procedure GiveCorner;
begin
  if IsTimeUp <> 0 then
    Exit;
  OffsidePlayer := 0;
  CheckSubstitutes;
  GiveToTaker(Other(OwnerSide), CornerTaker, AtCorner);
  ThrowInTaker := Owner;
  SayAndCount(Corners, 45);
  RaiseFlag(Direction(OwnerPlayer^) > 0);
end;

{ 5A56 }
procedure GivePenalty;
begin
  OffsidePlayer := 0;
  PlayWhistle(2);
  CheckSubstitutes;
  GiveToTaker(OwnerSide, PenaltyTaker, AtPenalty);
  SayAndCount(Penalties, 57);
  IsPenalty := 1;
end;

{ 5A81. Also a free kick in front of the own goal. }
procedure GiveGoalKick(Side: Byte; IsFreeKick: Boolean);
begin
  if IsTimeUp <> 0 then
    Exit;
  OffsidePlayer := 0;
  CheckSubstitutes;
  GiveToTaker(Side, GoalKickTaker, AtGoalKick);
  if IsFreeKick then
    SayAndCount(FreeKicks, 58)
  else
    Say(56);
end;

{ 5AB6 }
procedure GiveFreeKick(Side: Byte);
begin
  OffsidePlayer := 0;
  CheckSubstitutes;
  if (BallAlong(KeeperOf(Side)^) >= 18) and (Abs(Integer(Ball.Place.Across)) <= 4) then
    GiveToTaker(Side, FreeKickTaker, AtFreeKick)
  else
    GiveSetPiece(Nearest[Side], AtFreeKick);
  SayAndCount(FreeKicks, 58);
end;

{ 5B21 }
procedure FreeKickForOwner;
begin
  if IsInGoalmouth(Ball.Place, OwnerPlayer^) then
    GiveGoalKick(OwnerSide, True)
  else
    GiveFreeKick(OwnerSide);
end;

{ 6CCE }
procedure Foul(Number: Byte);
var
  P: PMatchPlayer;
  WasInArea: Boolean;
begin
  Receiver := Number;
  P := @MatchPlayers[Receiver];
  if IsInOwnArea(P^.Place, P^) then
    if CoinFlip then
      Exit;
  Say(55);
  SayOfReceiver(53);
  StopForFoul(True);
  Inc(MatchCounts[Ord(Receiver < 12), Fouls]);
  WasInArea := IsInOwnArea(Ball.Place, MatchPlayers[Receiver]);
  PunishFoul;
  if WasInArea then
  begin
    P := @MatchPlayers[Receiver];
    if not IsManaged(Players^[P^.Player].Club) then
      GiveSafeOrders(P^.Player);
    GivePenalty;
  end
  else
    FreeKickForOwner;
end;

{ 6D83 }
function PlaysAdvantage: Boolean;
begin
  PlaysAdvantage := False;
  if OffsidePlayer <> 0 then
    if SideOf(MatchPlayers[OffsidePlayer]) <> OwnerSide then
    begin
      Announce(66);
      OffsidePlayer := 0;
      PlaysAdvantage := True;
    end;
end;

{ 6DC0 }
procedure CallOffside;
begin
  if PlaysAdvantage then
    Exit;
  Receiver := OffsidePlayer;
  SayOfReceiver(54);
  RaiseFlag(Direction(MatchPlayers[Receiver]) < 0);
  StopForFoul(False);
  Ball.Place := OffsidePlace;
  Owner := Byte(Receiver + DownUp[Ord(Receiver < 12)] * 11);
  FindNearest;
  FreeKickForOwner;
end;

{ ---- With the ball ---- }

{ 3BCF }
procedure PlayBall(var P: TMatchPlayer);
var
  Runs: Boolean;
begin
  Runs := False;
  if AlongOf(P) >= -8 then
    if RollDice <> 1 then
      case PositionOf(P) of
        3, 4: Runs := HasOrder(Attack, P);
        7, 8:
          if HasOrder(Attack, P) then
            Runs := not OneIn(3);
        10, 11: Runs := True;
        12, 13: Runs := not OneIn(ForwardOdds[Ord(PositionOf(P) = 12)]);
      end;
  if Runs then
    PassTo(P.Number, P)
  else
    Pass(P);
end;

{ 3D37 }
function IsKeeperDown: Boolean;
begin
  IsKeeperDown := KeeperOf(Other(OwnerSide))^.Task = IsDown;
end;

{ 3D66 }
procedure ActWithBall(var P: TMatchPlayer);
var
  IsNear: Boolean;
begin
  StepOffset(P);
  if IsKeeper(P.Number) then
  begin
    if Abs(Integer(P.Place.Along)) = 26 then
      KickOut(P)
    else if Abs(Integer(P.Target.Along)) <> 26 then
    begin
      P.Target.Along := ShortInt(-Direction(P) * 26);
      P.Target.Across := ShortInt(RandomNumber(9) - 5);
    end;
    Exit;
  end;
  SetTarget(P);
  if IsThrough then
  begin
    P.Target := Turned(GoalPlace, P);
    IsNear := IsKeeperDown;
    if not IsNear then
      if Abs(Integer(P.Place.Across)) < 2 then
        IsNear := AlongOf(P) > Integer(RollDice + 20);
    if IsNear then
      if Ball.IsHigh <> 0 then
        HeadAtGoal(P)
      else
        ShootWith(17, P);
    if Ball.IsHigh <> 0 then
      Ball.IsHigh := 0;
    Exit;
  end;
  if CanShoot(P) then
    if (Ball.IsHigh <> 0) or IsKeeperDown or OneIn(ShotOdds[PositionOf(P)]) then
    begin
      if Ball.IsHigh = 0 then
        ShootWith(17, P)
      else if IsInTheirArea(P.Place, P) then
        HeadAtGoal(P)
      else if OneIn(ShotOdds[PositionOf(P)]) then
        ShootWith(18, P);
      if Ball.IsHigh <> 0 then
        Ball.IsHigh := 0;
      Exit;
    end;
  if AlongOf(P) < -20 then
  begin
    if OneIn(4) then
      ClearFar(9, P)
    else
      PlayBall(P);
    Exit;
  end;
  if AlongOf(P) > Integer(RollDice + 20) then
    if Abs(Integer(P.Place.Across)) > 3 then
    begin
      Cross(P);
      Exit;
    end;
  if (HasOrder(Hurry, P) and CoinFlip) or OneIn(Word(PlayerRecords^[P.Player].Energy div 2)) then
    PlayBall(P);
end;

{ 406A }
function GoesToBall(var P: TMatchPlayer): Boolean;
begin
  GoesToBall := P.Number = Receiver;
  if P.Number <> Receiver then
    Exit;
  if IsKeeper(P.Number) or (Ball.Steps < 10) then
    P.Target := Ball.Place
  else
    P.Target := BallTarget;
end;

{ 40C3 }
procedure WinBall(var P: TMatchPlayer);
begin
  if IsKeeper(Owner) then
    Exit;
  FallDown(OwnerPlayer^);
  if Ball.IsHigh = 0 then
  begin
    Beep(100, 5);
    if Succeeds(6, P) then
    begin
      TakeBall(P);
      Say(14);
      Exit;
    end;
  end;
  if Ball.IsHigh <> 0 then
    if IsInOwnArea(Ball.Place, P) then
    begin
      HeadAway(P);
      Exit;
    end;
  LoseControl(P);
  Say(14);
  Say(33);
end;

{ 4180. From behind it is four times as hard. }
function Tackles(var P: TMatchPlayer): Boolean;
var
  Theirs, Factor: Word;
begin
  Tackles := False;
  Theirs := RandomNumber(SkillOf(DodgeSkills[Ball.IsHigh], OwnerPlayer^));
  Factor := TackleFactors[Ord((Ball.IsHigh <> 0) or not IsInOwnHalf(P))];
  if Integer(RandomNumber(Word(SkillOf(TackleSkills[Ball.IsHigh], P) * Factor))) > Integer(Theirs) then
  begin
    WinBall(P);
    Tackles := True;
  end;
end;

{ 4218 }
function TacklesUnfairly(var P: TMatchPlayer): Boolean;
begin
  TacklesUnfairly := False;
  if not CommitsFoul(P) then
    Exit;
  if CoinFlip then
    Foul(P.Number)
  else
    WinBall(P);
  TacklesUnfairly := True;
end;

{ 474B }
procedure KeepOut(Text: Byte; Before: Word; var P: TMatchPlayer);
begin
  Owner := P.Number;
  Say(Text);
  if IsTimeUp = 0 then
    Inc(MatchCounts[SideOf(P), Saves])
  else
    Owner := Byte(Before);
  IsPenalty := 0;
end;

{ 4794 }
procedure Save(Before: Word; var P: TMatchPlayer);
begin
  if IsTimeUp <> 0 then
    Ball.Steps := 0
  else
    TakeBall(P);
  KeepOut(29, Before, P);
  if IsInOwnArea(P.Place, P) then
    FallDown(P)
  else
    ClearOut(9, P);
end;

{ 47F1 }
procedure ActKeeper(var P: TMatchPlayer);
var
  Before, Skill, Handicap, Way, Theirs: Word;
  Text: Byte;
  IsHis: Boolean;
begin
  if (IsInPlay = 0) and (IsPenalty = 0) then
    Exit;
  if IsWithOwner(P) then
  begin
    if IsTimeUp = 0 then
    begin
      TakeBall(P);
      Say(28);
    end;
    Exit;
  end;
  Before := Owner;
  if Ball.IsMoving = 0 then
  begin
    if not IsInOwnArea(P.Place, P) then
      Text := 11
    else if Ball.IsHigh <> 0 then
      Text := 65
    else
      Text := 13;
    SayOf(Text, P);
    if Ball.IsHigh <> 0 then
    begin
      Theirs := RandomNumber(SkillOf(10, OwnerPlayer^));
      IsHis := Integer(RandomNumber(SkillOf(3, P) shl 1)) > Integer(Theirs);
    end
    else
    begin
      Theirs := RandomNumber(SkillOf(14, OwnerPlayer^));
      IsHis := Integer(RandomNumber(Word(SkillOf(2, P) + Ord(Text <> 11)))) > Integer(Theirs);
    end;
    if IsHis then
      Save(Before, P)
    else if CommitsFoul(P) then
    begin
      if CoinFlip then
        Foul(P.Number)
      else
        Save(Before, P);
    end
    else
    begin
      if Ball.IsHigh = 0 then
        Say(12);
      FallDown(P);
    end;
    Exit;
  end;
  if IsPenalty <> 0 then
    Skill := 5
  else
    Skill := SaveSkills[Ord((KickKind >= 5) and (KickKind <= 7))];
  if IsPenalty = 0 then
    Handicap := 0
  else if KickKind = 4 then
    Handicap := SkillOf(22, OwnerPlayer^) shr 1
  else if not OneIn(3) then
    Exit
  else
    Handicap := SkillOf(21, OwnerPlayer^) shr 1;
  if not IsInOwnArea(P.Place, P) then
    Exit;
  if Ball.Steps <> 0 then
  begin
    Way := RandomNumber(WeightedDistance(Ball) shl 2);
    if LongInt(Integer(RandomNumber(SkillOf(Skill, P)))) <= LongInt(Handicap) + Integer(Way) then
      Exit;
  end;
  if IsTimeUp = 0 then
    if (KickKind >= 1) and (KickKind <= 4) then
      CountOnTarget(OwnerSide);
  case RandomNumber(4) of
    1:
      begin
        Ball.AlongStep := -Ball.AlongStep;
        Ball.AcrossStep := -Ball.AcrossStep;
        Ball.Steps := Word(Max(1, Ball.Steps shr 2));
        KeepOut(30, Before, P);
      end;
    2:
      begin
        Ball.AcrossStep := DownUp[Ord(CoinFlip)];
        Ball.Steps := Word(Max(1, Ball.Steps shr 2));
        KeepOut(31, Before, P);
      end;
  else
    Save(Before, P);
  end;
end;

{ 4267. An opponent at the ball or its owner. }
function Challenges(var P: TMatchPlayer): Boolean;
begin
  Challenges := False;
  if IsInPlay = 0 then
    Exit;
  if not IsAtBall(P) then
    if Word(OwnerPlayer^.Place) <> Word(P.Place) then
      Exit;
  if IsWithOwner(P) or (Ball.IsMoving <> 0) or IsKeeper(Owner) then
    Exit;
  if CanShoot(P) then
    Exit;
  if AlongOf(P) > 0 then
    if not Succeeds(6, P) then
      Exit;
  Challenges := True;
  if OffsidePlayer > 0 then
    CallOffside
  else if IsKeeper(P.Number) then
    ActKeeper(P)
  else
  begin
    if Ball.IsHigh <> 0 then
      SayOf(65, P)
    else
      SayOf(11, P);
    if Tackles(P) then
      Exit;
    if TacklesUnfairly(P) then
      Exit;
    if OwnerClears then
      Exit;
    if IsKeeper(Owner) then
      Exit;
    FallDown(P);
    if Ball.IsHigh = 0 then
      Say(12)
    else
      Inc(Marks[OwnerSide, SlotOf(OwnerPlayer^)], 10);
  end;
end;

{ 43D2 }
function StopsForFlag: Boolean;
begin
  StopsForFlag := False;
  if OffsidePlayer = 0 then
    Exit;
  RaiseFlag(Direction(MatchPlayers[OffsidePlayer]) < 0);
  if IsFlagTold = 0 then
    Announce(67);
  IsFlagTold := 1;
end;

{ 4B4C }
function IsShot: Boolean;
begin
  IsShot := (KickKind >= 1) and (KickKind <= 4);
end;

{ 4B6B }
procedure KnockOn(var P: TMatchPlayer);
var
  WasHigh: Byte;
  IsOwn: Boolean;
begin
  WasHigh := Ball.IsHigh;
  IsOwn := IsWithOwner(P);
  if WasHigh <> 0 then
    if not IsShot then
    begin
      HeadOn(P);
      Exit;
    end;
  LoseControl(P);
  if WasHigh <> 0 then
    Say(32)
  else
    Say(KnockTexts[Ord(IsOwn)]);
  Ball.IsHigh := Ord(CoinFlip);
end;

{ 4BE5 }
procedure MeetBall(var P: TMatchPlayer);
var
  IsFast: Boolean;
begin
  if not IsWithOwner(P) then
    if IsKeeper(Owner) then
      if Ball.Steps > 0 then
        Exit;
  if (IsInPlay = 0) and (IsPenalty = 0) then
    Exit;
  IsFast := WeightedDistance(Ball) > 10;
  if Ball.IsHigh <> 0 then
  begin
    if IsFast then
      Exit;
    if not Succeeds(10, P) then
      Exit;
    if IsInOwnArea(Ball.Place, P) then
      HeadAway(P)
    else if IsInTheirArea(Ball.Place, P) then
    begin
      if not IsShot then
        HeadAtGoal(P);
    end
    else
      KnockOn(P);
    Exit;
  end;
  if IsFast then
  begin
    if Succeeds(7, P) then
      KnockOn(P);
    Exit;
  end;
  if CanShoot(P) then
    if (Succeeds(15, P) and OneIn(4)) or IsWithOwner(P) then
    begin
      if IsShot then
        Exit;
      if IsWithOwner(P) and (Ball.Steps > 0) and (KickKind <> 2) then
        HeadAtGoal(P)
      else
        ShootWith(SnapTexts[Ord(IsWithOwner(P))], P);
      Exit;
    end;
  if Ball.Steps <> 0 then
    if not Succeeds(ControlSkills[Ord(IsWithOwner(P))], P) then
      Exit;
  if not IsWithOwner(P) then
    SayOf(34, P)
  else if Owner = P.Number then
    SayOf(25, P)
  else
    SayOf(35, P);
  TakeBall(P);
end;

{ 4DFF }
procedure ReachBall(var P: TMatchPlayer);
begin
  if (IsHidden <> 0) or (P.Task = IsDown) then
    Exit;
  if not IsAtBall(P) then
    Exit;
  if IsKeeper(P.Number) then
    ActKeeper(P)
  else if (IsTimeUp = 0) and (Receiver = 0) and (Owner <> P.Number) then
    MeetBall(P);
end;

{ 448C. The usual play. }
procedure Play(var P: TMatchPlayer);

  { 4416 }
  function DefendsArea: Boolean;
  begin
    DefendsArea := False;
    if IsKeeper(P.Number) or IsWithOwner(P) then
      Exit;
    if not IsInOwnArea(Ball.Place, P) then
      Exit;
    DefendsArea := IsInTheirArea(P.Place, P) or not HasOrder(HoldLine, P);
  end;

  { Whether he goes for the ball. }
  function Chases: Boolean;
  begin
    Chases := False;
    if IsInPlay = 0 then
      Exit;
    if Receiver <> 0 then
      if SlotOf(P) <> 2 then
        if PositionOf(P) <> 1 then
          Exit;
    if Ball.IsMoving = 0 then
      if IsWithOwner(P) then
        Exit;
    Chases := DefendsArea or (Nearest[SideOf(P)] = P.Number) or (NearestBehind[SideOf(P)] = P.Number);
  end;

  function RunsForward: Boolean;
  var
    First: Word;
  begin
    RunsForward := False;
    if IsInOwnHalf(P) then
      Exit;
    if not IsWithOwner(P) then
      Exit;
    if (Abs(Integer(Ball.Place.Along)) <= 20) or (Abs(Integer(Ball.Place.Across)) <= 3) then
      Exit;
    First := RandomNumber(4);
    P.Target.Along := ShortInt(Integer(First + 25) * Direction(P));
    First := RandomNumber(3);
    P.Target.Across := ShortInt(RandomNumber(3) - First);
    RunsForward := True;
  end;

begin
  if StopsForFlag then
    Exit;
  if HasBall(P) then
  begin
    ActWithBall(P);
    Exit;
  end;
  if GoesToBall(P) then
    Exit;
  if Challenges(P) then
    Exit;
  if IsKeeper(Owner) and (Ball.IsMoving = 0) then
  begin
    TakePosition(P);
    Exit;
  end;
  if not RunsForward then
    if (KickKind = 5) and (Ball.Steps > 0) then
      P.Target := Ball.Place
    else if Chases then
      P.Target := Ball.Place
    else
      MoveFreely(P);
  StepOffset(P);
  if Ball.IsMoving <> 0 then
    ReachBall(P);
end;

{ 4613 }
procedure GetUp(var P: TMatchPlayer);
begin
  if IsKeeper(P.Number) and (Ball.IsMoving <> 0) and (Ball.Steps = 0) then
    P.Task := Plays
  else if P.Wait > 0 then
    Dec(P.Wait)
  else
    P.Task := Plays;
  P.Target := P.Place;
end;

{ 46D4. Post or bar. }
function HitsFrame: Boolean;
var
  Text: Byte;
begin
  HitsFrame := False;
  if (IsInPlay = 0) and (IsPenalty = 0) then
    Exit;
  if IsKeeper(Owner) or (Ball.Steps = 0) then
    Exit;
  if (Abs(Integer(Ball.Place.Along)) <> 37) or (Abs(Integer(Ball.Place.Across)) > 1) then
    Exit;
  if Ball.Place.Across = 0 then
    Text := FrameTexts[1]
  else
    Text := FrameTexts[Ord(OneIn(4))];
  if not OneIn(FrameOdds[IsPenalty]) then        { 4665 }
    Exit;
  if KickKind = 5 then
    Exit;
  if Text = 27 then
    if CoinFlip then
      Exit;
  Ball.AlongStep := -Ball.AlongStep;
  Ball.AcrossStep := -Ball.AcrossStep;
  Ball.Steps := Word(Max(1, Ball.Steps shr 2));
  Say(Text);
  HitsFrame := True;
  IsPenalty := 0;
end;

{ ---- Goals ---- }

{ 4E5C }
procedure RestartAfterGoal;
begin
  IsInPlay := 0;
  CheckSubstitutes;
  if IsOwnGoal <> 0 then
    Owner := SideStarts[OwnerSide] + 10
  else
    Owner := SideStarts[Other(OwnerSide)] + 10;
  IsOwnGoal := 0;
  FindOwner;
  GiveTask(TakesStart);
end;

{ 4EAA }
procedure Celebrate(var P: TMatchPlayer); [public, alias: 'Celebrate'];
begin
  if IsOwnGoal <> 0 then
    RestartAfterGoal
  else if P.Number <> Owner then
  begin
    if MatchGoals[OwnerSide] >= MatchGoals[Other(OwnerSide)] then
      P.Target := OwnerPlayer^.Place
    else
      SetTarget(P);
  end
  else
  begin
    if not HasArrived(P) then
      if not OneIn(16) then
        Exit;
    if P.Target.Along <> Direction(P) * 5 then
      P.Target.Along := ShortInt(Direction(P) * 5)
    else if Abs(Integer(P.Target.Across)) <> 6 then
      P.Target.Across := DownUp[Ord(P.Target.Across < 0)] * 6
    else
      RestartAfterGoal;
  end;
end;

{ 4F95 }
procedure SendScorer;
var
  P: PMatchPlayer;
  Steps: Word;
begin
  if IsKeeper(Owner) then
  begin
    P := OwnerPlayer;
    P^.Target := Turned(P^.Home, P^);
    Owner := Byte(RandomNumber(10) + SideStarts[OwnerSide] + 1);
    FindOwner;
  end;
  P := OwnerPlayer;
  if IsHidden <> 0 then
    P^.Target := P^.Place
  else if CoinFlip then
  begin
    P^.Target.Along := ShortInt(Direction(P^) * Integer(RandomNumber(25) + 10));
    P^.Target.Across := DownUp[Ord(CoinFlip)] * 7;
  end
  else
  begin
    P^.Target.Along := ShortInt(Direction(P^) * 36);
    Steps := RandomNumber(5);
    P^.Target.Across := ShortInt(DownUp[Ord(CoinFlip)] * Integer(Steps));
  end;
end;

{ 5083 }
procedure AddGoal(Side: ShortInt; Number: Word; At: Byte);
var
  P: PMatchPlayer;
  Keeper: Word;
  R: ^TPlayerRecord;
  S: PScorer;
  First: Boolean;
  Own: ShortInt;
begin
  P := @MatchPlayers[Number];
  if IsOwnGoal <> 0 then
    Say(39)
  else
  begin
    Say(38);
    if Competitive <> 0 then
      if Players^[P^.Player].OwnPosition <> 0 then
      begin
        R := @PlayerRecords^[P^.Player];
        Inc(R^.CareerGoals);
        Inc(R^.SeasonGoals);
      end;
  end;
  if IsOwnGoal <> 0 then
    ChangeConfidence(-1, True, P^)
  else
    ChangeConfidence(ScorerGains[PositionOf(P^)], True, P^);
  Keeper := Clubs^[MatchClubs[Other(Side)]].Squad[1];
  if Competitive <> 0 then
    if Players^[Keeper].OwnPosition = 0 then
    begin
      R := @PlayerRecords^[Keeper];
      Inc(R^.SeasonGoals);
      Inc(R^.CareerGoals);
    end;
  First := CoinFlip;
  ChangeConfidence(-1, First, KeeperOf(Other(Side))^);
  Own := Side;
  if IsOwnGoal <> 0 then
    Side := Other(Side);
  if GoalsListed[Side] < 11 then
    Inc(GoalsListed[Side]);
  S := @MatchScorers[Side, GoalsListed[Side]];
  S^.Player := Clubs^[MatchClubs[Own]].Squad[SlotOf(P^)];
  S^.Minute := At;
  if (IsPenalty <> 0) or (IsOwnGoal <> 0) then
    Inc(S^.Minute, 128);
  if IsOwnGoal = 0 then
    CountOnTarget(Side);
end;

{ 52B6 }
procedure FinishGoal;
var
  I: Word;
  P: PMatchPlayer;
begin
  IsInPlay := 1;
  PlayWhistle(4);
  for I := 1 to 22 do
    MatchPlayers[I].Target := MatchPlayers[I].Place;
  if IsTimeUp <> 0 then
    Exit;
  for I := 1 to 22 do                            { 5267 }
  begin
    P := @MatchPlayers[I];
    if IsWithOwner(P^) and not IsKeeper(Byte(I)) then
      P^.Task := Celebrates
    else
      P^.Task := Waiting;
  end;
  SendScorer;
  ChangeTactics;
  for I := 1 to 22 do
  begin
    P := @MatchPlayers[I];
    if not IsGone(P^) then
      if IsOwnGoal = 0 then
        ChangeConfidence(DownUp[Ord(IsWithOwner(P^))], False, P^)
      else
        ChangeConfidence(DownUp[Ord(not IsWithOwner(P^))], False, P^);
  end;
end;

{ 537C }
procedure MissGoal;
begin
  Ball.Place.Along := DownUp[Ord(Ball.Place.Along > 0)] * 39;
  if Ball.Place.Across = 0 then
    Say(40)
  else
    Say(41);
  UnreadCount := 20;
  if OffsidePlayer <> 0 then
    if not PlaysAdvantage then
    begin
      CallOffside;
      Exit;
    end;
  GiveGoalKick(Other(OwnerSide), False);
end;

{ 53D7 }
procedure ScoreGoal;
var
  Side, Text: Byte;
begin
  LimitByte(Ball.Place.Along, -38, 38);
  LimitByte(Ball.Place.Across, -1, 1);
  if IsOwnGoal <> 0 then
  begin
    Side := Other(OwnerSide);
    Text := 39;
  end
  else
  begin
    Side := OwnerSide;
    Text := 38;
  end;
  Inc(MatchGoals[Side]);
  ShowScore(VisiblePage);
  if CoinFlip then
    SayOf(36, KeeperOf(Other(Side))^)
  else
    SayOf(37, KeeperOf(Other(Side))^);
  if IsTimeUp <> 0 then
    Say(Text)
  else
  begin
    if OffsidePlayer <> 0 then
      if not PlaysAdvantage then
      begin
        Say(Text);
        Dec(MatchGoals[Side]);
        CallOffside;
        ShowScore(VisiblePage);
        Exit;
      end;
    AddGoal(SideOf(OwnerPlayer^), Owner, Byte(Minute));
  end;
  FinishGoal;
end;

{ 54E2. The ball is over the goal line between the posts. Nobody scores more than fifteen, in two legs together. }
procedure DecideGoal;
var
  IsMiss: Boolean;
  Total: TNibbles;
  Limit: Word;
begin
  IsMiss := (KickKind > 4) or ((MatchGoals[OwnerSide] = 15) and (IsTimeUp = 0));
  if not IsMiss then
    if IsSecondLeg(MatchClubs[1], GameState^.Week) then
    begin
      AddLegs(MatchClubs[OwnerSide], FirstLegWeek(GameState^.Week), GameState^.Week, Total);
      IsMiss := (Total[0] + MatchGoals[OwnerSide] = 15) and (IsTimeUp = 0);
    end;
  if not IsMiss then
    if (IsOwnGoal = 0) and (IsOnTarget = 0) then
      if (KickKind < 3) or (KickKind > 4) then
        IsMiss := True
      else
      begin
        Limit := RandomNumber(32);
        IsMiss := Integer(RandomNumber(SkillOf(GoalSkills[KickKind], OwnerPlayer^))) <= Integer(Limit);
      end;
  if IsMiss then
    MissGoal
  else
    ScoreGoal;
  IsPenalty := 0;
  IsOnTarget := 0;
end;

{ 55EF. Over his own line. }
procedure DecideOwnGoal;
begin
  if not IsKeeper(Owner) then
    if OneIn(3) then
    begin
      KickKind := 0;
      IsOwnGoal := 1;
      DecideGoal;
      Exit;
    end;
  GiveCorner;
end;

{ ---- Tasks at a stop ---- }

{ 561E }
procedure TakeStartPlace(var P: TMatchPlayer);
begin
  P.Target := P.Home;
  P.Offset.Along := StartDepths[PositionOf(P)];
  Inc(P.Target.Along, P.Offset.Along);
  P.Target := Turned(P.Target, P);
  if P.Number = SideStarts[OwnerSide] + 11 then
    P.Target := Turned(PartnerPlace, P);
  if Owner = P.Number then
    P.Target := Turned(KickOffPlace, P);
  if IsTimeUp <> 0 then
    Exit;
  if not HasArrived(P) then
    Exit;
  if Owner = P.Number then
  begin
    P.Task := KicksOff;
    Ball.IsMoving := 0;
    Say(49);
  end
  else
    P.Task := Waiting;
end;

{ 56EE }
procedure KickOff(var P: TMatchPlayer);
begin
  if not AllHaveTask(Waiting) then
    Exit;
  Receiver := 0;
  Kick(Turned(FirstPassPlace, P), 6, P);
  GiveTask(Plays);
  PlayWhistle(2);
end;

{ 5728 }
procedure WalkOff(var P: TMatchPlayer);
begin
  if (Word(P.Place) <> Word(BenchPlace)) and (Word(P.Place) <> Word(OffPitch)) then
    P.Target := TunnelPlace
  else
    P.Target := P.Place;
  if not HasArrived(P) then
    Exit;
  P.Task := HasLeft;
  P.Place := BenchPlace;
  P.Target := P.Place;
  DrawPlayer(P);
end;

{ The taker stands at the ball: True when he may kick. }
function IsReadyToKick(Text: Byte; HasFlag: Boolean; var P: TMatchPlayer): Boolean;
begin
  IsReadyToKick := False;
  if IsReady <> 0 then
    IsReadyToKick := True
  else if P.Wait > 0 then
    Dec(P.Wait)
  else
  begin
    Ball.IsMoving := 0;
    Say(Text);
    IsReady := 1;
    if HasFlag then
      LowerFlag;
  end;
end;

{ 5BC2 }
procedure ActAtThrowIn(var P: TMatchPlayer);
var
  First: Boolean;
begin
  if P.Number = Owner then
  begin
    if HasArrived(P) then                        { 5B52 }
      if IsReadyToKick(42, True, P) then
      begin
        ThrowTo(Nearest[SideOf(P)], P);
        GiveTask(Plays);
      end;
  end
  else if Nearest[SideOf(P)] = P.Number then
  begin
    First := CoinFlip;
    P.Target.Across := ShortInt(Ball.Place.Across div 2 + Ord(CoinFlip) - Ord(First));
    P.Target.Along := ShortInt(Ball.Place.Along + Integer(RandomNumber(4)) * Direction(P));
  end
  else
    TakePosition(P);
end;

{ 5CA1 }
procedure ActAtCorner(var P: TMatchPlayer);
begin
  if P.Number = Owner then
  begin
    if HasArrived(P) then                        { 5C48 }
      if IsReadyToKick(44, True, P) then
      begin
        Cross(P);
        GiveTask(Plays);
      end;
  end
  else
    TakePosition(P);
end;

{ 5DA3 }
procedure ActAtGoalKick(var P: TMatchPlayer);

  { 5CC4 }
  function IsAreaClear: Boolean;
  var
    I: Word;
  begin
    IsAreaClear := True;
    for I := 1 to 22 do
      if not IsKeeper(Byte(I)) and (Owner <> I) then
        if IsInOwnArea(MatchPlayers[I].Place, OwnerPlayer^) then
          IsAreaClear := False;
  end;

  { 5D1F }
  procedure TakeKick;
  begin
    if not HasArrived(P) then
      Exit;
    if Word(P.Place) <> Word(SpotPlace) then
    begin
      Receiver := P.Number;
      P.Target := SpotPlace;
    end
    else if IsReady <> 0 then
    begin
      KickLong(P);
      GiveTask(Plays);
    end
    else if IsAreaClear then
    begin
      P.Target.Along := ShortInt(-Direction(P) * 37);
      Say(46);
      IsReady := 1;
    end;
  end;

begin
  if P.Number = Owner then
    TakeKick
  else if IsKeeper(P.Number) then
    SetTarget(P)
  else if IsInOwnArea(P.Place, OwnerPlayer^) then
    Word(P.Target) := 0
  else
    TakePosition(P);
end;

{ 5EB3 }
procedure ActAtPenalty(var P: TMatchPlayer);

  { 5E09 }
  procedure TakeKick;
  begin
    if not HasArrived(P) then
      Exit;
    if Word(P.Place) <> Word(SpotPlace) then
    begin
      WaitTicks(GameState^.MatchDelay * 4);
      Receiver := P.Number;
      P.Target := SpotPlace;
    end
    else if IsReady <> 0 then
    begin
      Shoot(17, 3, P);
      GiveTask(Plays);
    end
    else if AllHaveTask(Waiting) then
    begin
      P.Target.Along := ShortInt(Direction(P) * 24);
      if IsTimeUp <> 0 then
        Say(60)
      else
        Say(47);
      IsReady := 1;
    end;
  end;

begin
  if P.Number = Owner then
  begin
    TakeKick;
    Exit;
  end;
  if IsTimeUp = 0 then
    if IsKeeper(P.Number) then
      P.Target := Turned(KeeperPlace, P)
    else
    begin
      P.Target := CornerPlaces[Ord(IsWithOwner(P)), SlotOf(P)];
      P.Target.Along := ShortInt(P.Target.Along * Direction(OwnerPlayer^));
    end
  else if not IsWithOwner(P) and IsKeeper(P.Number) then
    P.Target := Turned(KeeperPlace, P)
  else
    P.Target := CirclePlaces[P.Number];
  if HasArrived(P) then
    P.Task := Waiting;
end;

{ 60CA. Five men of the other side make a wall near the goal. }
procedure ActAtFreeKick(var P: TMatchPlayer);

  { 5FAB }
  procedure TakeKick;
  var
    Position: Byte;
    T: ^TPlayer;
  begin
    if not HasArrived(P) then
      Exit;
    if not IsReadyToKick(48, False, P) then
      Exit;
    if Abs(Integer(KeeperOf(Other(OwnerSide))^.Place.Along)) <> 37 then
      Exit;
    T := @Players^[P.Player];
    Position := T^.Position;
    T^.Position := 1;                            { from as far as a sweeper }
    if CoinFlip then
      if CanShoot(P) then
      begin
        T^.Position := Position;
        Shoot(17, 4, P);
        GiveTask(Plays);
        Exit;
      end;
    T^.Position := Position;
    Pass(P);
    GiveTask(Plays);
  end;

  function StandsInWall: Boolean;
  var
    AcrossStep, AlongStep, Across, Along: ShortInt;
    Slot, Theirs: Integer;
  begin
    StandsInWall := False;
    if IsWithOwner(P) then
      Exit;
    Theirs := Direction(OwnerPlayer^);
    if SpotPlace.Along * Theirs <= 0 then
      Exit;
    if Abs(Integer(SpotPlace.Along)) - Abs(Integer(SpotPlace.Across)) <= 10 then
      Exit;
    Slot := SlotOf(P);
    if (Slot < 7) or (Slot > 11) then
      Exit;
    if Abs(Integer(SpotPlace.Along)) < 26 then
    begin
      if SpotPlace.Across > 0 then
        AcrossStep := 1
      else
        AcrossStep := -1;
      if Abs(Integer(SpotPlace.Across)) > 4 then
        AlongStep := ShortInt(Theirs)
      else
        AlongStep := 0;
      Across := ShortInt(SpotPlace.Across div 2 - AcrossStep * 2);
      Along := ShortInt(SpotPlace.Along + Theirs * 5 - AlongStep * 2);
    end
    else
    begin
      AcrossStep := 0;
      AlongStep := 1;
      Across := ShortInt(SpotPlace.Across + DownUp[Ord(SpotPlace.Across < 0)] * 3);
      Along := ShortInt(((Abs(Integer(SpotPlace.Along)) - 26) div 2 + 28) * DownUp[Ord(SpotPlace.Along < 0)]);
    end;
    P.Target.Along := ShortInt(Along + AlongStep * (Slot - 7));
    P.Target.Across := ShortInt(Across + AcrossStep * (Slot - 7));
    if HasArrived(P) then
      P.Task := Waiting;
    StandsInWall := True;
  end;

begin
  if P.Number = Owner then
  begin
    TakeKick;
    Exit;
  end;
  if StandsInWall then
    Exit;
  TakePosition(P);
  if IsWithOwner(P) then
    Exit;
  while Abs(Integer(P.Target.Along)) - Abs(Integer(SpotPlace.Along)) < 4 do
    Inc(P.Target.Along, ShortInt(Direction(OwnerPlayer^)));
  if P.Target.Across = SpotPlace.Across then
    Inc(P.Target.Across, DownUp[Ord(CoinFlip)]);
end;

{ ---- Steps ---- }

{ 70D5. One cell towards the target. Nobody runs offside but the men of a corner or penalty; a way that is
  blocked gives a random step. }
procedure StepPlayer(var P: TMatchPlayer);
var
  Line, Across, Along: ShortInt;
  Holds: Boolean;

  { 6F98 }
  function TryStep: Boolean;
  begin
    P.Place := P.Shown;
    case P.Step of
      1: Dec(P.Place.Across);
      2: Inc(P.Place.Across);
      3: Dec(P.Place.Along);
      4: Inc(P.Place.Along);
    end;
    TryStep := True;
    if P.Step = Stays then
      Exit;
    TryStep := False;
    if not Within37x8(P.Place) then
      Exit;
    TryStep := True;
    if (IsInPlay = 0) or (P.Number = Receiver) or (P.Number = Owner) or (PositionOf(P) = 0) then
      Exit;
    if Hi(CellAt(MatchView, P.Place)^) = 5 then
      Exit;
    TryStep := not (Chr(CellAt(MatchView, P.Place)^) in TKeys(FigureCells));
  end;

begin
  Holds := (Ball.IsMoving = 0) or (BallAlong(P) <= AlongOf(P));
  if Holds and (P.Number <> Owner) and (P.Number <> Receiver) then
    if (P.Target.Along > 0) = (Direction(P) > 0) then
    begin
      Line := Linesmen[Other(SideOf(P))].Place.Along;
      if Abs(Integer(P.Target.Along)) >= Abs(Integer(Line)) then
        if P.Task in [Plays, AtThrowIn, AtGoalKick, AtFreeKick] then
          P.Target.Along := ShortInt(Line - Direction(P));
    end;
  Across := ShortInt(P.Target.Across - P.Place.Across);
  Along := ShortInt(P.Target.Along - P.Place.Along);
  if HasArrived(P) then
    P.Step := Stays
  else if CoinFlip then
  begin
    if Across <> 0 then
      P.Step := Ord(Across > 0) + 1
    else
      P.Step := Ord(Along > 0) + 3;
  end
  else if Along <> 0 then
    P.Step := Ord(Along > 0) + 3
  else
    P.Step := Ord(Across > 0) + 1;
  while not TryStep do
    P.Step := Byte(RandomNumber(5));
end;

{ 72BB. A player's turn. }
procedure ActPlayer(var P: TMatchPlayer); [public, alias: 'ActPlayer'];
var
  R: ^TPlayerRecord;
  WasHigh: Byte;
begin
  case P.Task of
    Plays: Play(P);
    IsDown: GetUp(P);
    TakesStart: TakeStartPlace(P);
    KicksOff: KickOff(P);
    Leaves: WalkOff(P);
    Celebrates: Celebrate(P);
    AtThrowIn: ActAtThrowIn(P);
    AtGoalKick: ActAtGoalKick(P);
    AtCorner: ActAtCorner(P);
    AtPenalty: ActAtPenalty(P);
    AtFreeKick: ActAtFreeKick(P);
  end;
  StepPlayer(P);
  Inc(P.Steps, Ord(P.Step < Stays));
  if (Ball.IsMoving <> 0) and (P.Number = Receiver) then
    if IsAtBall(P) and (P.Task <> SentAway) then
    begin
      WasHigh := Ball.IsHigh;
      if Owner <> Receiver then
        if Ball.IsHigh = 0 then
          SayOfReceiver(25);
      TakeBall(P);
      Ball.IsHigh := WasHigh;
    end;
  DrawPlayer(P);
  if IsInPlay <> 0 then
    if Word(MinuteLength * 5) < P.Steps then
    begin
      R := @PlayerRecords^[P.Player];
      if R^.Energy > 1 then
        Dec(R^.Energy);
      P.Steps := 0;
    end;
end;

{ 7423 }
procedure FlyBall(var Ball: TMarker); [public, alias: 'FlyBall'];
var
  Place: TPlace;
  Theirs: Integer;
begin
  Place := Ball.Place;
  Inc(Place.Across, ShortInt(Ball.AcrossStep));
  Inc(Place.Along, ShortInt(Ball.AlongStep));
  if Ball.Steps > 0 then
    Dec(Ball.Steps);
  if Ball.IsHigh <> 0 then
    Ball.IsHigh := Ord(WeightedDistance(Ball) > 2);
  if Within39x9(Place) then
    Ball.Place := Place;
  MoveBall(Ball);
  if Within37x8(Ball.Place) then
    Exit;
  PlayWhistle(2);
  if OffsidePlayer > 0 then
    if (Abs(Integer(Ball.Place.Across)) > 1) or (BallAlong(OwnerPlayer^) < 0) then
      if not PlaysAdvantage then
      begin
        CallOffside;
        Exit;
      end;
  Receiver := 0;
  ThrowInTaker := 0;
  IsInPlay := 0;
  Theirs := BallAlong(OwnerPlayer^);
  if Abs(Integer(Ball.Place.Across)) <= 1 then
  begin
    if Theirs < 0 then
      DecideOwnGoal
    else
      DecideGoal;
  end
  else if Abs(Integer(Ball.Place.Along)) < 38 then
    GiveThrowIn
  else if Theirs < 0 then
    GiveCorner
  else
    GiveGoalKick(Other(OwnerSide), False);
  Ball.Steps := 0;
  KickKind := 0;
end;

{ 75E5 }
procedure PlaceOfficials;
var
  I: Byte;
begin
  for I := 1 downto 0 do                         { 759A }
  begin
    Linesmen[I].Place.Across := ShortInt(Direction(KeeperOf(I)^) * 8);
    Linesmen[I].Place.Along := 0;
    Linesmen[I].Shown := Linesmen[I].Place;
  end;
  Referee.Sign.Place.Along := 0;
  Referee.Sign.Place.Across := 1;
  Referee.Sign.Shown := Referee.Sign.Place;
  Referee.Target := Referee.Sign.Place;
end;

{ 760C. Each linesman stays level with the last defender of a side, in its half. }
procedure MoveLinesmen;
var
  Side: Byte;
  I: Word;
  Way, Along: Integer;
  L: ^TSign;
begin
  for Side := 0 to 1 do
  begin
    L := @Linesmen[Side];
    L^.Place.Along := 0;
    Way := Direction(KeeperOf(Side)^);
    for I := SideStarts[Side] + 2 to SideStarts[Side] + 11 do
    begin
      Along := MatchPlayers[I].Place.Along * Way;
      if Along < L^.Place.Along then
        L^.Place.Along := ShortInt(Along);
    end;
    L^.Place.Along := ShortInt(L^.Place.Along * Way);
    MoveMarker(PMarker(L)^);
    if (Ball.Place.Along > 0) = (L^.Place.Along > 0) then
      if (IsFlagUp <> 0) and (L^.Place.Along <> 0) then
        PlaceMarker(SignalFlag.Cell, L^.Place, PMarker(@SignalFlag)^);
  end;
end;

{ 78B7. The speed at the bottom, and the keys of a running match. }
procedure ReadMatchKeys;
var
  S: string[10];
begin
  if GameState^.MatchDelay = 0 then
    DrawTextIn(14, 'turbo', 25, 23, VisiblePage)
  else
  begin
    NumberText(S, 30 - GameState^.MatchDelay);
    DrawTextIn(14, S + '    ', 25, 23, VisiblePage);
  end;
  if KeyPressed then
  begin
    SpeakerOff;
    ReadKey;
    case Ord(UpperCase(Chr(KeyCode))) of
      32: BrowseCommentary;
      KeyLeft:
        if GameState^.MatchDelay < 30 then
          Inc(GameState^.MatchDelay);
      KeyRight:
        if GameState^.MatchDelay > 0 then
          Dec(GameState^.MatchDelay);
      KeyUp, KeyDown:
        begin
          StepAround(PByte(LabelStyle)^, 0, 4, DownUp[Ord(KeyCode = KeyDown)]);
          SetCells;
        end;
      KeyEnter, KeyEscape:
        ShowMatchDialog(True);
      $D1:
        ToggleSound;
      Ord('R'):
        AskResult;
      $D2:
        begin
          StopTimer;
          HaltProgram(0);
        end;
    end;
  end
  else if IsResultAsked <> 0 then
    AskResult;
  if IsHidden <> 0 then
    SpeakerOff;
end;

{ 7A02. Everybody's turn once; the ball flies in between, more often the faster it is. }
procedure PlayRound;
var
  Turn, I: Word;
  IsFree: Boolean;
  P: PMatchPlayer;
begin
  for Turn := 1 to 22 do
  begin
    if Ball.IsMoving <> 0 then
    begin
      IsFree := (Ball.IsHigh <> 0) and not IsShot;
      if BallTurns[Ord(IsFree), Turn] <= Ball.Steps then
      begin
        if Ball.Place.Along <> 0 then
          Inc(Territory[Ord(DownUp[Ord(Ball.Place.Along > 0)] = Direction(MatchPlayers[1]))]);
        FlyBall(Ball);
        FindNearest;
        P := KeeperOf(Other(OwnerSide));
        if IsShot then
          if not IsAtBall(P^) then
            if (P^.Place.Across <> Ball.Place.Across) or IsInGoalmouth(Ball.Place, P^) then
              ActPlayer(P^);
        if not HitsFrame then
          for I := 1 to 22 do
            if Ball.IsMoving <> 0 then
              ReachBall(MatchPlayers[I]);
      end;
    end;
    P := @MatchPlayers[TurnOrder[Turn]];
    if not IsGone(P^) then
      ActPlayer(P^);
    if TurnOrder[Turn] = Owner then
      FindNearest;
    WaitTicks(GameState^.MatchDelay);            { 79ED }
    MoveBall(Ball);
    ReadMatchKeys;
    if IsHidden <> 0 then
      Exit;
  end;
  if UnreadCount > 0 then
    Dec(UnreadCount, 2);
end;

{ 7B7B. Counts the rounds and minutes; True at the end of the period. }
function EndsPeriod: Boolean;
begin
  EndsPeriod := False;
  if IsInPlay = 0 then
    Exit;
  if MinuteRounds > 0 then
  begin
    Dec(MinuteRounds);
    Exit;
  end;
  IsTimeUp := Ord(Word(MinutesLeft + InjuryTime) = 0);
  if IsTimeUp = 0 then
  begin
    if MinutesLeft > 0 then
      Dec(MinutesLeft)
    else
      Dec(InjuryTime);
    if Minute < 128 then
      Inc(Minute);
  end;
  DrawClock(MinutesLeft, 3);
  MinuteRounds := MinuteLength;
  if (LongInt(MinutesLeft) <> PeriodEnd) and (IsTimeUp = 0) then
    Exit;
  if IsTimeUp <> 0 then
    Announce(63)
  else
    Announce(64);
  Ball.Steps := 0;
  EndsPeriod := True;
  PlayWhistle(3);
  WaitTicks(GameState^.MatchDelay);
  PlayWhistle(6);
end;

{ 7C3F }
procedure PlayPeriod;
var
  I: Byte;
begin
  IsStopped := 0;
  OffsidePlayer := 0;
  CheckSubstitutes;
  FindOwner;
  if IsHidden = 0 then
  begin
    GiveTask(TakesStart);
    PlaceOfficials;
  end;
  Ball.IsMoving := 0;
  repeat
    if IsHidden <> 0 then
      PlayHiddenMinute
    else
    begin
      PlayRound;
      if IsHidden = 0 then
      begin
        SetOfficialCells;
        MoveLinesmen;
        MoveReferee(False, Referee);
      end;
    end;
  until EndsPeriod;
  if IsHidden = 0 then
  begin
    for I := 0 to 1 do
      HideMarker(PMarker(@Linesmen[I])^);
    HideMarker(PMarker(@Referee)^);
  end;
  IsInPlay := 0;
  SpeakerOff;
end;

{ 7CD4 }
procedure CelebrateWin;
var
  I: Word;
begin
  GiveSetPiece(Byte(SideStarts[Ord(MatchGoals[1] > MatchGoals[0])] + RandomNumber(10) + 1), Leaves);
  IsInPlay := 1;
  for I := 1 to 22 do
    if IsWithOwner(MatchPlayers[I]) then
      MatchPlayers[I].Task := Celebrates;
  SendScorer;
  if IsHidden = 0 then
    repeat
      PlayRound;
    until AllHaveTask(TakesStart);
  SpeakerOff;
end;

{ 7D53 }
procedure LeaveThePitch;
begin
  IsInPlay := 0;
  if IsHidden = 0 then
    GiveTask(Leaves);
  Ball.IsMoving := 0;
  if IsHidden = 0 then
    repeat
      PlayRound;
    until AllHaveTask(HasLeft);
  SpeakerOff;
end;

{ 7D86 }
procedure PlayFirstHalf;
begin
  Owner := SideStarts[FirstSide] + 10;
  Comment(OwnerSide, TakerSlot(OwnerSide, Captain), 0, 59);
  PlayPeriod;
  Word(HalfTimeGoals) := Word(MatchGoals);
end;

{ 7DD3 }
procedure PlaySecondHalf;
var
  I: Word;
  R: ^TPlayerRecord;
begin
  for I := 1 to 22 do
  begin
    R := @PlayerRecords^[MatchPlayers[I].Player];
    if (Byte(R^.Energy) >= 1) and (Byte(R^.Energy) <= 30) then
      Inc(R^.Energy, 2);
  end;
  IsStopped := 1;
  KeptScreen^ := VisiblePage^;
  ShowMatchStatistics(True, False);
  VisiblePage^ := KeptScreen^;
  if HasManager <> 0 then
    ShowMatchDialog(False);
  Owner := SideStarts[Other(FirstSide)] + 10;
  UnreadCount := 80;
  PlayPeriod;
end;

{ 7E73. Two times fifteen minutes. }
procedure PlayExtraTime;
begin
  MinutesLeft := 31;
  Minute := 89;
  IsTimeUp := 0;
  PeriodEnd := 15;
  MinuteRounds := 0;
  Announce(62);
  IsStopped := 1;
  if HasManager <> 0 then
    ShowMatchDialog(True);
  Owner := SideStarts[FirstSide] + 10;
  PlayPeriod;
end;

{ 7EBE }
procedure PlaySecondExtraTime;
begin
  IsStopped := 1;
  if HasManager <> 0 then
    ShowMatchDialog(True);
  Owner := SideStarts[Other(FirstSide)] + 10;
  PlayPeriod;
end;

{ 8434. Five each, then one each until it is decided. It is always shown. }
procedure ShootOut;
var
  Round: Word;
  Side: ShortInt;
  Takers: array[0..1] of string[11];             { numbers in their order }
  Next, Left: array[0..1] of Byte;
  Delay: Word;

  { 7EF0 }
  procedure AskTakers;
  var
    C: PClub;
    I, Fit: Word;
    Line, View: Byte;
    T: ^string11;

    function HasTaker(Slot: Byte): Boolean;
    begin
      HasTaker := TextPos(Chr(SideStarts[Side] + Slot), T^) <> 0;
    end;

  begin
    C := @Clubs^[MatchClubs[Side]];
    T := @Takers[Side];
    KeptView^ := MatchView^;
    View := OtherPlayerView;
    OtherPlayerView := 1;
    Line := 1;
    Fit := 11;
    for I := 1 to 11 do
      if CannotPlay(C^.Squad[I]) then
        Dec(Fit);
    DrawScreen(PenaltyOrderLine, WorkPage);
    DrawTextIn(ClubColour(MatchClubs[Side]), ClubNames^[MatchClubs[Side]], 25, 1, WorkPage);
    repeat
      DrawScreen(PenaltyTakersScreen, WorkPage);
      DrawPlayerPanel(C^.Squad[Line]);
      for I := 1 to 11 do
        if not HasTaker(Byte(I)) then
          DrawListedPlayer(C^.Squad[I], I + 1, 60);
      Highlight(Line + 1, 59, 14);
      for I := 1 to Length(T^) do
        DrawListedPlayer(MatchPlayers[Ord(T^[I])].Player, I + 13, 60);
      VisiblePage^ := WorkPage^;
      ReadKey;
      StepByteRound(Line, 11);
      while HasTaker(Line) or CannotPlay(C^.Squad[Line]) do
        StepAround(Line, 1, 11, DownUp[Ord(KeyCode = KeyDown)]);
      if KeyCode = KeyEnter then
      begin
        T^ := T^ + Chr(SideStarts[Side] + Line);
        PutKey(KeyDown);
      end
      else if KeyCode = KeyInsert then
        OtherPlayerView := Ord(OtherPlayerView = 0)
      else if KeyCode = KeyEscape then
        if Length(T^) > 0 then
          Dec(T^[0]);
    until Length(T^) = Fit;
    MatchView^ := KeptView^;
    OtherPlayerView := View;
    while KeyPressed do
      ReadKey;
    SetKeyCode(0);
  end;

  { 8256. The best first. }
  procedure ChooseTakersInOrder;
  var
    I, J: Word;
    T: ^string11;
  begin
    T := @Takers[Side];
    for I := 1 to 11 do
      T^[I] := Chr(SideStarts[Side] + I);
    for I := 1 to 10 do
      for J := I + 1 to 11 do
        if SkillOf(21, MatchPlayers[Ord(T^[J])]) > SkillOf(21, MatchPlayers[Ord(T^[I])]) then
          SwapBytes(T^[J], T^[I], 1);
  end;

  { 8354 }
  procedure TakePenalty;
  begin
    DrawClock(Round, SideColours[Side]);
    PeriodEnd := -Side;                          { both sides shoot at the same goal }
    GiveSetPiece(Ord(Takers[Side][Next[Side]]), AtPenalty);
    repeat
      StepAround(Next[Side], 1, 11, 1);
    until not IsGone(MatchPlayers[Ord(Takers[Side][Next[Side]])]);
    IsPenalty := 1;
    IsInPlay := 0;
    repeat
      PlayRound;
    until IsPenalty = 0;
    GiveTask(Waiting);
    repeat
      PlayRound;
    until Ball.Steps = 0;
  end;

begin
  Delay := GameState^.MatchDelay;
  if GameState^.MatchDelay < 30 then
    Inc(GameState^.MatchDelay);
  if GameState^.MatchDelay < 2 then
    GameState^.MatchDelay := 2;
  GiveTask(Waiting);
  Announce(61);
  if HasManager <> 0 then
    ShowMessage('penalty shoot out');
  IsHidden := 0;
  FillBytes(Takers, SizeOf(Takers), 0);
  Word(MatchGoals) := 0;
  for Side := 0 to 1 do
  begin
    Next[Side] := 1;
    Left[Side] := 5;
    if IsManaged(MatchClubs[Side]) then
      AskTakers
    else
      ChooseTakersInOrder;
  end;
  Round := 1;
  Side := FirstSide;
  DrawPitch;
  MatchView^ := PitchView^;
  while (MatchGoals[1] + Left[1] >= MatchGoals[0]) and (MatchGoals[0] + Left[0] >= MatchGoals[1]) do
  begin
    TakePenalty;
    if Left[Side] > 0 then
      Dec(Left[Side]);
    if Side = FirstSide then
    begin
      if Left[Side] = 0 then
        Left[Other(Side)] := 1;
    end
    else
      Inc(Round);
    Side := Other(Side);
  end;
  GameState^.MatchDelay := Byte(Delay);
  IsHidden := IsQuickResult;
end;

{ ---- Before the kick-off ---- }

{ 86E9 }
procedure ResetMatch;
var
  I: Word;
  Side: Byte;
begin
  LabelStyle := @ClubHistories^[1].RecordWin.Unknown03;      { a spare byte of the saved game }
  CommentaryLast := 0;
  FillBytes(Commentary, SizeOf(Commentary), 255);
  FillBytes(MatchCounts, SizeOf(MatchCounts), 0);
  FillBytes(MatchScorers, SizeOf(MatchScorers), 0);
  FillBytes(Possession, SizeOf(Possession), 0);
  FillBytes(Territory, SizeOf(Territory), 0);
  FirstSide := Ord(CoinFlip);
  Receiver := 0;
  OffsidePlayer := 0;
  IsHeader := 0;
  IsOwnGoal := 0;
  ResetBall(Ball);
  ResetMarker(PMarker(@Referee)^);
  ResetMarker(PMarker(@SignalFlag)^);
  for I := 1 to 22 do
    SetUpNumber(I);
  MatchStarted := 0;
  IsTimeUp := 0;
  IsStopped := 1;
  IsMatchOver := 0;
  MinutesLeft := 91;
  PeriodEnd := 45;
  for Side := 0 to 1 do
  begin
    GoalsListed[Side] := 0;
    ResetMarker(PMarker(@Linesmen[Side])^);
    SubstitutesLeft[Side] := SubstitutesAllowed[Competitive];
    KeeperReplaced[Side] := 0;
    if IsManaged(MatchClubs[Side]) then
      IsBoastful[Side] := 1
    else if Clubs^[MatchClubs[Side]].Division <> 0 then
      IsBoastful[Side] := 1
    else
      IsBoastful[Side] := Ord(not IsManaged(MatchClubs[Other(Side)]));
  end;
  SortTeams;
  IsSubstitutionAsked := 0;
  MinuteRounds := 0;
  Minute := 0;
  InjuryTime := 0;
  IsInPlay := 0;
  IsPenalty := 0;
  KickKind := 0;
  IsFlagUp := 0;
  UnreadCount := 100;
  HasManager := Ord(IsManaged(MatchClubs[1]) or IsManaged(MatchClubs[0]));
end;

{ 88DA. Another colour when two would be the same. }
procedure ChooseColours;
var
  Home, Guest: Word;
begin
  Home := MatchClubs[1];
  Guest := MatchClubs[0];
  SideColours[1] := KitColours[Home, 0];
  KeeperColours[1] := KitColours[Home, 2];
  SideColours[0] := KitColours[Guest, 0];
  KeeperColours[0] := KitColours[Guest, 2];
  if SideColours[1] = SideColours[0] then
    SideColours[0] := KitColours[Guest, 1]
  else if SideColours[1] = KeeperColours[0] then
    KeeperColours[0] := KitColours[Guest, 1];
  if SideColours[0] = KeeperColours[1] then
    KeeperColours[1] := KitColours[Home, 1];
end;

end.
