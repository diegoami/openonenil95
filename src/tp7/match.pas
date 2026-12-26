{ The match: the whole of original unit 0AB5, for Turbo Pascal 7.0.

  The first half is the game on the pitch: the 22 players, the ball, the referee and the linesmen take turns until the
  period ends. The second half is what stands around it: orders and tactics, the squad screens, contracts, injuries and
  cards of the other matches, a quick result, and the games of a week.

  Places on the pitch are pairs of steps from the centre spot, across and along; both fit one word. The players and the ball
  are objects. }
unit Match;
{$G+,S-,R-,I-,B-,V-}
interface

uses
  GameData, Studio, Helpers, World, Screens, Compet, MatchAux;

type
  { One of the 22 on the pitch: 1..11 for the first club, 12..22 for the second. The fields are explained at TMatchPlayer
    in src/pas/gamedata.pas. Kick and Turned have a place as a Word. }
  TMatchPlayer = object(TSign)       { 25 bytes }
    Number: Byte;
    Target, Home, Offset: TPlace;
    Player: Word;
    Step, Wait, Bonus, Task: Byte;
    Opponent: Word;                  { the one he marks; 0 = none }
    IsMisplaced: Boolean;
    Steps: Word;
    function PoseOf(NewPlace, OldPlace: TPlace): Word;
    procedure SetCell;
    function HasOrder(Order: Word): Boolean;
    function SkillOf(Skill: Word): Word;
    function Succeeds(Skill: Word): Boolean;
    function IsGone: Boolean;
    function SideOf: Boolean;
    procedure SayOf(Text: Byte);
    function IsWithOwner: Boolean;
    function IsFresh: Boolean;
    function SlotOf: Byte;
    function Direction: ShortInt;
    function HasBall: Boolean;
    function IsInOwnHalf: Boolean;
    function Turned(Spot: TPlace): Word;
    function HasArrived: Boolean;
    function IsAtBall: Boolean;
    function IsBallAhead(Margin: Word): Boolean;
    function IsAheadOfBall(Margin: Word): Boolean;
    function IsInGoalmouth(Spot: TPlace): Boolean;
    function IsInOwnArea(Spot: TPlace): Boolean;
    function IsInTheirArea(Spot: TPlace): Boolean;
    function CanShoot: Boolean;
    function NumberAt(Slot: Word): Word;
    function FindReceiver: Word;
    procedure Pass;
    procedure Kick(Goal, Kind: Word);
    procedure PassTo(Other: Word);
    procedure KickLong;
    procedure ThrowTo(Other: Word);
    procedure KickOut;
    procedure Shoot(Text: Byte; Kind: Word);
    procedure Cross;
    procedure ShootWith(Text: Byte);
    procedure HeadAtGoal;
    procedure ClearFar(Kind: Word);
    procedure ClearOut(Kind: Word);
    procedure HeadAway;
    function LineOf: Word;
    procedure SetTarget;
    function IsNearHome(Spot: TPlace): Boolean;
    procedure StepOffset;
    procedure MoveFreely;
    procedure TakePosition;
    procedure FallDown;
    function CommitsFoul: Boolean;
    procedure Play;
    procedure GetUp;
    procedure ActKeeper;
    procedure LoseControl;
    procedure HeadOn;
    procedure ReachBall;
    procedure Celebrate;
    procedure TakeStartPlace;
    procedure KickOff;
    procedure WalkOff;
    procedure ActAtThrowIn;
    procedure ActAtCorner;
    procedure ActAtGoalKick;
    procedure ActAtPenalty;
    procedure ActAtFreeKick;
    procedure Book;
    procedure SendOff;
    procedure ChangeConfidence(Change: Integer; Keep: Boolean);
    procedure InjureNumber;
    procedure DrawPlayer;
    procedure TakeBall;
    procedure ActPlayer;
    procedure SetUpPlayer(NewNumber: Word);
    procedure SetUpNumber(NewNumber: Word);
  end;
  TBall = object(TMarker)
    procedure FlyBall;
  end;
  TReferee = object(TSign)           { 9 bytes }
    Target: TPlace;
    procedure MoveReferee(IsNear: Boolean);
  end;
  TLine = array[1..11] of Byte;      { positions of a team; also a string of ten, its length in the first place }
  String35 = string[35];
  TPageCells = array[1..2000] of Word;
  TPairOfBytes = array[1..2] of Byte;
  String7 = string[7];

const
  SkillsLine: Byte = 1;              { line of the skills screen }
  CommentaryLast: Integer = 0;       { the entry of Commentary written last }
  CommentaryTexts: array[0..67] of string[20] =
    (#1'on for'#2, 'pass by'#1, #1'makes a pass', #1'throws the ball', 'kick by'#1, 'long kick from'#1,
    #1'makes a run', 'poor touch from'#1, 'good ball for'#2, 'long pass to'#2, 'high ball for'#2, 'tackle by'#1,
    'dodged by'#1, #1'dives', #1'wins the ball', 'cross from'#1, 'cross from'#1, 'shot from'#1, 'volley from'#1,
    'snap-shot from'#1, 'header from'#1, 'cleared by'#1, 'headed clear by'#1, 'punted away by'#1,
    'headed away by'#1, #1'on the ball', #1'hits the post', #1'hits the bar', #1'has the ball', 'saved by'#1,
    'blocked by'#1, 'deflected by'#1, 'headed on by'#1, 'knocked on by'#1, #1'intercepts', #1'collects',
    #1'beaten', #1'has no chance', '**** GOAL **** by'#1, '** OWN GOAL ** by'#1, 'over the bar',
    'just wide of post', #1'to take throw in', '*** THROW IN ***', #1'to take corner', '*** CORNER ***',
    #1'to take goal kick', #1'to take penalty', #1'to take free kick', #1'to take kick off', #1'BOOKED',
    #1'SENT OFF', #1'INJURED', 'FOUL by'#1, #1'is OFFSIDE', #1'is brought down', '*** GOAL KICK ***',
    '*** PENALTY ***', '*** FREE KICK ***', #1'wins the toss', #1'to shoot', '---- PENALTIES ----',
    '---- EXTRA TIME ----', '---- FULL TIME ----', '---- HALF TIME ----', 'challenge by'#1,
    '* ADVANTAGE PLAYED *', '** LINESMAN FLAGS **');
  { which strokes a large digit has, by the digit's character }
  DigitSegments: array[1..7, '0'..'9'] of Byte = (
    (1, 0, 1, 1, 0, 1, 0, 1, 1, 1),
    (0, 0, 1, 1, 1, 1, 1, 0, 1, 1),
    (1, 0, 1, 1, 0, 1, 1, 0, 1, 0),
    (1, 0, 0, 0, 1, 1, 1, 0, 1, 1),
    (1, 0, 1, 0, 0, 0, 1, 0, 1, 0),
    (1, 1, 1, 1, 1, 0, 0, 1, 1, 1),
    (1, 1, 0, 1, 1, 1, 1, 1, 1, 1));
  SegmentPlaces: array[1..7] of Word = (0, 160, 320, 0, 160, 4, 164);  { cells from the digit's corner }
  PoseBases: array[0..1] of Byte = (150, 140);  { characters of a player by the way he faces }
  TeamLetters: array[0..1] of Byte = (65, 72);  { A and H }
  TeamArrows: array[0..1] of Byte = (17, 16);
  LineEnd: array[1..2] of Char = (#13, #10);  { for the printer }
  FormFeed: array[0..1] of Byte = (12, 0);
  CommentarySteps: array[0..1] of Byte = (1, 17);  { lines a key moves }
  CommentaryPlaces: array[0..1] of Word = (401, 444);  { where the list opens, by the ball's half }
  { a comment's effect on the player's mark }
  MarkChanges: array[0..67] of ShortInt =
    (0, -10, -10, 0, 0, -1, 0, -10, 10, 10, 10, -10, 20, 0, 20, 20, 0, 0, 0, 0, 0, 2, 16, 2, 16, 1, 8, 8, 1, 35,
    10, 0, 0, 0, 4, 1, 0, 0, 40, -50, -10, -10, 0, 0, 0, 0, 0, -20, 0, 0, -20, -100, 0, 0, -2, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, -10, 0, 0);
  { first to fourth choice to mark a position }
  Markers: array[1..4, 0..13] of Byte = (
    (13, 9, 12, 11, 10, 6, 5, 4, 3, 2, 4, 3, 2, 2),
    (13, 13, 13, 8, 7, 9, 6, 8, 7, 5, 2, 2, 3, 4),
    (13, 12, 9, 13, 13, 7, 8, 11, 10, 4, 5, 5, 4, 3),
    (13, 11, 10, 9, 9, 8, 7, 5, 5, 3, 8, 7, 5, 5));
  FirstTakers: array[0..1] of Byte = (1, 0);
  TakerSkills: array[2..5] of Byte = (13, 21, 22, 4);  { skill for corner, penalty, free kick and goal kick }
  { skills that experience helps }
  BonusSkills: array[1..22] of Byte = (0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 1, 1);
  ShotWidths: array[0..1] of Byte = (2, 4);
  PassBiases: array[0..1] of Byte = (2, 24);
  KickSkills: array[1..11] of Byte = (17, 19, 21, 22, 13, 11, 12, 1, 9, 4, 19);  { the skill for each kind of kick }
  AimlessTexts: array[0..1] of Byte = (2, 1);
  RunTexts: array[0..1] of Byte = (7, 6);
  LongTexts: array[0..1] of Byte = (5, 4);
  ThrowKinds: array[0..1] of Byte = (6, 8);
  ShotSkills: array[0..1] of Byte = (18, 20);
  raw_0A2C: array[1..4] of Byte = (253, 38, 3, 38);  { no reference found }
  CrossTexts: array[0..1] of Byte = (15, 16);
  ClearSkills: array[0..1] of Byte = (19, 9);
  ClearDivisors: array[0..1] of Byte = (6, 4);
  ClearKinds: array[0..1] of Byte = (11, 10);
  ClearLeast: array[0..1] of Byte = (20, 30);
  { by position }
  HomePlaces: array[0..13] of TPlace =
    ((Across: 0; Along: -37), (Across: 0; Along: -36), (Across: 0; Along: -35), (Across: -6; Along: -33),
    (Across: 6; Along: -33), (Across: 0; Along: -31), (Across: 0; Along: -28), (Across: -5; Along: -27),
    (Across: 5; Along: -27), (Across: 0; Along: -24), (Across: -7; Along: -22), (Across: 7; Along: -22),
    (Across: 0; Along: -21), (Across: 0; Along: -18));
  LineOfPosition: array[0..1, 0..1] of Byte = (
    (3, 2),
    (2, 1));
  MarkingDepths: array[0..13] of Byte = (0, 5, 7, 5, 5, 14, 16, 15, 15, 17, 18, 18, 19, 14);
  { by two tactics and the line }
  DefenceDepths: array[0..1, 0..1, 1..4] of Byte = (
    (
    (0, 0, 0, 0),
    (15, 10, 2, 0)),
    (
    (10, 5, 0, 0),
    (45, 25, 5, 0)));
  { by a tactic and the line }
  AttackDepths: array[0..1, 1..4] of Byte = (
    (60, 45, 25, 0),
    (60, 50, 35, 0));
  ForwardOdds: array[0..1] of Byte = (4, 3);
  ShotOdds: array[1..14] of Byte = (2, 1, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 0);  { by position }
  TackleSkills: array[0..1] of Byte = (6, 10);
  DodgeSkills: array[0..1] of Byte = (14, 10);
  TackleFactors: array[0..1] of Byte = (4, 1);
  FrameTexts: array[0..1] of Byte = (26, 27);  { post and bar }
  FrameOdds: array[0..1] of Byte = (12, 24);
  SaveSkills: array[0..1] of Byte = (1, 3);
  TouchSteps: array[0..1] of Byte = (4, 8);
  ControlSkills: array[0..1] of Byte = (7, 15);
  SnapTexts: array[0..1] of Byte = (19, 18);
  KnockTexts: array[0..1] of Byte = (31, 33);
  GoalSkills: array[0..5] of Byte = (14, 18, 20, 21, 22, 0);
  StartDepths: array[0..13] of Byte = (0, 5, 7, 10, 10, 14, 16, 15, 15, 17, 18, 18, 19, 14);
  KickOffPlace: TPlace = (Across: 0; Along: -1);
  PartnerPlace: TPlace = (Across: -2; Along: -1);
  FirstPassPlace: TPlace = (Across: -2; Along: 0);
  { defenders and attackers at a corner }
  CornerPlaces: array[0..1, 2..11] of TPlace = (
    ((Across: -5; Along: 32), (Across: 5; Along: 31), (Across: -5; Along: 30), (Across: 5; Along: 29),
      (Across: -5; Along: 29), (Across: 5; Along: 26), (Across: -4; Along: 25), (Across: 4; Along: 25),
      (Across: -1; Along: 25), (Across: -2; Along: 25)),
    ((Across: -3; Along: 9), (Across: 3; Along: 9), (Across: -1; Along: 15), (Across: 2; Along: 14),
      (Across: -5; Along: 26), (Across: 5; Along: 28), (Across: -3; Along: 25), (Across: 3; Along: 25),
      (Across: -5; Along: 31), (Across: 5; Along: 30)));
  KeeperPlace: TPlace = (Across: 0; Along: -36);  { while others wait for a penalty }
  { at a penalty shoot-out }
  CirclePlaces: array[1..22] of TPlace =
    ((Across: 2; Along: 1), (Across: 1; Along: 0), (Across: 1; Along: -1), (Across: 2; Along: -2), (Across: 2;
    Along: -3), (Across: 1; Along: 2), (Across: 2; Along: 3), (Across: 3; Along: 0), (Across: 3; Along: 2),
    (Across: 3; Along: -1), (Across: 2; Along: 2), (Across: -2; Along: 1), (Across: -1; Along: 0), (Across: -1;
    Along: -1), (Across: -2; Along: -2), (Across: -2; Along: -3), (Across: -1; Along: 2), (Across: -2;
    Along: 3), (Across: -3; Along: 0), (Across: -3; Along: 2), (Across: -3; Along: -1), (Across: -2; Along: 2));
  MessageSeconds: array[0..1] of Word = (4, 10);
  { the order in which the players move }
  TurnOrder: array[1..22] of Byte = (22, 11, 1, 12, 6, 17, 2, 13, 21, 10, 18, 7, 3, 20, 9, 14, 5, 16, 4, 15, 8, 19);
  { steps needed for the ball to move at a turn }
  BallTurns: array[0..1, 1..22] of Byte = (
    (1, 90, 90, 90, 10, 90, 90, 90, 20, 90, 90, 4, 90, 90, 15, 90, 90, 90, 7, 90, 90, 90),
    (1, 90, 90, 90, 20, 90, 90, 90, 40, 90, 90, 6, 90, 90, 30, 90, 90, 90, 12, 90, 90, 90));
  MarkingWords: array[0..1] of string[10] = ('zonal', 'man to man');
  KeeperRangeWords: array[0..1] of string[15] = ('stay in box', 'come out of box');
  KeeperReleaseWords: array[0..1] of string[15] = ('throw the ball', 'kick from hand');
  FootWords: array[0..1] of string[5] = ('left', 'right');
  ContractStatusNames: array[0..3] of string[10] = ('contracted', 'none', 'listed', 'on trial');
  TrialLine: Byte = 1;               { seasons for a trialist }
  TrialColumns: array[1..4] of Byte = (59, 61, 63, 65);
  TacticsLine: Byte = 1;
  LeagueParts: array[1..5] of Byte = (0, 16, 32, 48, 64);  { places before each division }
  { positions that can stand in for one }
  ReservePositions: array[0..13] of string[7] =
    (#0, #5#1, #2, #1#3, #1#4, #1#3#4#7#8#6#5, #7#8#5#6, #1#3#5#6#7, #1#4#5#6#8, #13#10#11#9, #3#7#9#13#10,
    #4#8#9#13#11, #12, #12#10#11#9#13);
  StrengthMargins: array[0..1] of Byte = (6, 4);
  SpareLines: array[1..5] of Byte = (2, 5, 6, 7, 8);  { positions that give up a player }
  SpareLimits: array[1..5] of Byte = (1, 0, 0, 0, 0);
const
  OrdersLine: Byte = 1;
  SetPieceNames: array[1..5] of string[10] = (' CAPTAIN', ' CORNER', 'PENALTY', 'FREE KICK', 'GOAL KICK');
  YearColumns: array[1..4] of Byte = (59, 61, 63, 65);
  ChosenColours: array[0..1] of Byte = (5, 14);
  ClassColumns: array[0..1] of Byte = (63, 59);
  OfferRows: array[1..5] of Byte = (6, 9, 12, 15, 18);
  { what a key adds to the money offered }
  ContractSteps: array[5..12] of Integer = (10, -10, 10, -10, 1000, -1000, 100, -100);
  MenuRows: array[1..8] of Byte = (6, 8, 10, 12, 14, 16, 18, 20);
  PlayerMenuLine: Byte = 1;
  raw_0CD6: array[1..2] of Byte = (19, 6);  { no reference found }
  DialogRows: array[1..4] of Byte = (13, 15, 17, 19);
  DialogClubRows: array[0..1] of Byte = (7, 5);
  PitchClubRows: array[0..1] of Byte = (4, 2);
  { who scores in a quick result }
  ScorerSlots: array[1..30] of Byte =
    (2, 3, 4, 5, 5, 6, 6, 7, 7, 8, 8, 8, 9, 9, 9, 9, 9, 9, 10, 10, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11);
  ChanceCounts: array[0..1] of Byte = (8, 11);
  LastMinutes: array[0..1] of Byte = (90, 120);
  Opposites: array[2..11] of Byte = (11, 10, 9, 8, 7, 6, 5, 4, 3, 2);  { the opponent a player meets }
  FinalWeeks: array[0..10] of Byte = (255, 255, 255, 37, 51, 255, 57, 48, 53, 255, 255);  { by competition }

var
  Commentary: array[1..1700] of TComment;  { filled with FFh }
  MatchPlayers: array[1..22] of TMatchPlayer;  { size and stride in the code }
  Linesmen: array[0..1] of TSign;
  Referee: TReferee;
  Ball: TBall;
  SignalFlag: TSign;                 { a linesman's flag, or a card }
  SetPieceTakers: array[0..1, 1..5] of Word;  { captain, corner, penalty, free kick, goal kick }
  Dice: array[1..256] of Byte;       { 0..15, drawn before the match }
  DiceNext: Word;

procedure DrawPlayerPanel(Player: Word);
procedure EditTactics(Club: Word);
procedure DrawSquadList(var Squad: TSquad);
procedure DrawTeamSheet(Club: Word; Selecting: Boolean);
function FindReserve(Player: Word; var Squad: TSquad): Word;
procedure DrawSkills(var Squad: TSquad; Mode: Byte);
procedure ShowSkills(var Squad: TSquad; Mode: Byte);
function MakeContract(Player: Word; Price: LongInt): Boolean;
procedure ManageSquad(Mode: Byte);
procedure PlayGames(Week: Word);

implementation

const
  LastComment = 1700;

{ 1CD6 }
function OwnerSide: Boolean; forward;
{ 8973 }
function NumberOfPlayer(Player: Word): Word; forward;
{ 577F }
function TakerSlot(Side: ShortInt; Kind: Word): Word; forward;
{ B6BD }
function AskTaker(Side: ShortInt; Kind: Byte): Word; forward;
{ 3155 }
procedure SetHomePlaces; forward;
{ 21D7 }
procedure FindNearest; forward;
{ 9F6E }
function RawSkill(Player, Number: Word): Word; forward;
{ 6DC0 }
procedure CallOffside; forward;
{ 6CCE }
procedure Foul(Fouler: Word); forward;
{ D5D0 }
procedure ShowMatchDialog(Keep: Boolean); forward;
{ DA3B }
procedure DrawPitch; forward;
{ DB62 }
procedure AskResult; forward;
{ DCFC }
procedure PlayHiddenMinute; forward;
{ 6B2F }
procedure CheckSubstitutes; forward;
{ 6D83 }
function PlaysAdvantage: Boolean; forward;
{ A4F2 }
procedure ChangeTactics(ForOwner: Boolean); forward;
{ 5A81 }
procedure GiveGoalKick(Side: ShortInt; IsFreeKick: Boolean); forward;
{ 5A06 }
procedure GiveCorner; forward;
{ 79ED }
procedure WaitForStep; forward;
{ A837 }
procedure FillGap(var Squad: TSquad; Number: Word); forward;
{ A94B }
procedure Substitute(var Squad: TSquad; Number: Word; Side: ShortInt; Always: Boolean); forward;

{ ---- What is on the screen during a match ---- }

{ 0000 }
function IsKeeper(Number: Word): Boolean;
begin
  IsKeeper := (Number = 1) or (Number = 12);
end;

{ 00D6 }
procedure DrawClock(Minutes, Colour: Word);
var
  S: string[5];
  Cells: ^TPageCells;
  Unused: Word;

  { 0020 }
  procedure DrawUpright(Place: Word);
  begin
    Cells^[Place] := Colour + 220;
    Cells^[Place + 80] := Colour + 219;
  end;

  { 0060 }
  procedure DrawDigit(Digit: Char; Place: Word);
  var
    I: Word;
  begin
    for I := 1 to 7 do
      if DigitSegments[I, Digit] <> 0 then
        if I < 4 then
          FillCells(Cells^[Place + SegmentPlaces[I] + 1], 4, Colour + 223)
        else
          DrawUpright(Place + SegmentPlaces[I]);
  end;

begin
  Cells := @VisiblePage^;
  Colour := Colour shl 8;
  DrawScreen(ClockDigits, VisiblePage);
  S := NumberString(Minutes);
  if Length(S) = 2 then
    DrawDigit(S[1], 29);
  DrawDigit(S[Length(S)], 35);
end;

{ 0143. The character for the way he moves, one of two in turn. }
function TMatchPlayer.PoseOf(NewPlace, OldPlace: TPlace): Word;
var
  FacesUp: Boolean;
  Base: Word;
begin
  FacesUp := Direction = -1;
  Base := PoseBases[Ord(FacesUp)];
  if OldPlace.Along <> NewPlace.Along then
  begin
    FacesUp := (NewPlace.Along * Direction > OldPlace.Along * Direction) = FacesUp;
    Base := PoseBases[Ord(FacesUp)];
  end
  else if OldPlace.Across <> NewPlace.Across then
    Base := PoseBases[1] + 2;
  Inc(Base, 6);
  PoseOf := Pose + Base;
  if (OldPlace.Across <> NewPlace.Across) or (OldPlace.Along <> NewPlace.Along) then
    Pose := Ord(Pose = 0);
end;

{ 02D7 }
procedure TMatchPlayer.SetCell;
var
  N: Word;

  { 0207 }
  function LabelFor: Byte;
  begin
    case LabelStyle^ of
      0: LabelFor := PoseOf(Place, Shown);
      1: LabelFor := PositionLetters[Players^[MatchPlayers[N].Player].Position];
      2: LabelFor := TeamArrows[Ord((N < 12) xor (MinutesLeft > PeriodEnd))];
      3: LabelFor := TeamLetters[Ord(N < 12)];
      4: LabelFor := (N - 1) mod 11 + 47;
    end;
  end;

begin
  N := Number;
  if IsKeeper(Number) then
    Cell := KeeperColours[Ord(SideOf)] shl 8 + 1
  else
    Cell := SideColours[Ord(SideOf)] shl 8 + LabelFor;
end;

{ 033E }
procedure SetOfficialCells;
var
  I: ShortInt;
begin
  for I := 0 to 1 do
    Linesmen[I].Cell := MatchPlayers[SideStarts[Ord(OwnerSide)] + 1].PoseOf(Linesmen[I].Place, Linesmen[I].Shown) + $500;
  Referee.Cell := MatchPlayers[SideStarts[Ord(OwnerSide)] + 1].PoseOf(Referee.Place, Referee.Shown) + $500;
end;

{ 03BB }
procedure SetCells;
var
  I: Word;
begin
  for I := 1 to 22 do
    MatchPlayers[I].SetCell;
  SetOfficialCells;
end;

{ ---- The commentary ---- }

{ 0577 }
procedure PrintCommentary;
var
  Kept, I: Word;
  P: Byte;
  IsPrinted: Boolean;
  Line, Rest: string[128];

  { 03E4. In a text #1 stands for the player and #2 for the other one, at its end or, #1, its beginning. }
  function GetCommentText(Index: Word): String35;
  var
    S: String35;
  begin
    with Commentary[Index] do
    begin
      S := CommentaryTexts[ShortInt(Text)];
      if Length(S) <> 0 then
      begin
        if S[1] = #1 then
        begin
          S[1] := ' ';
          S := PlayerName(Player) + S;
        end;
        if S[Length(S)] = #1 then
        begin
          Dec(S[0]);
          S := S + ' ' + PlayerName(Player);
        end;
        if S[Length(S)] = #2 then
        begin
          Dec(S[0]);
          S := S + ' ' + PlayerName(Other);
        end;
      end;
      GetCommentText := S;
    end;
  end;

begin
  if not PrinterReady and not Confirm('Do you want to print the match commentary') then
    Exit;
  DrawPrompt(25, 'Printing.....', VisiblePage);
  DiskError := 0;
  Kept := FileHandle;
  FileHandle := 4;
  IsPrinted := WriteBlock(LineEnd, 2);
  Line := ClubNames^[MatchClubs[1]] + ' versus ' + ClubNames^[MatchClubs[0]] + LineEnd;
  IsPrinted := WriteBlock(Line[1], Length(Line));
  Line := UpperText(CompetitionText(Fixtures^[MatchClubs[1]][GameState^.Week].Kind, GameState^.Week)) + LineEnd;
  IsPrinted := WriteBlock(Line[1], Length(Line)) and WriteBlock(LineEnd, 2);
  Line := '';
  for I := 1 to CommentaryLast do
    with Commentary[I] do
    if Text = 255 then
      I := LastComment
    else
    begin
      Line := Line + GetCommentText(I);
      if I < CommentaryLast then
        Line := Line + ' - ';
      if Length(Line) >= 72 then
      begin
        P := 72;
        while Line[P] <> ' ' do
          Dec(P);
        Rest := Copy(Line, P + 1, Length(Line) - P);
        Line[0] := Chr(P - 1);
        Line := Line + LineEnd;
        if IsPrinted then
          IsPrinted := WriteBlock(Line[1], Length(Line));
        Line := Rest;
      end;
      if I = CommentaryLast then
      begin
        Line := Line + LineEnd;
        if IsPrinted then
          IsPrinted := WriteBlock(Line[1], Length(Line));
      end;
    end;
  if IsPrinted then
    IsPrinted := WriteBlock(LineEnd, 2);
  Line := 'FINAL SCORE: ' + ClubNames^[MatchClubs[1]] + ' ' + NumberString(MatchGoals[1]) + ' ' + ClubNames^[MatchClubs[0]]
    + ' ' + NumberString(MatchGoals[0]);
  if IsPrinted then
    IsPrinted := WriteBlock(Line[1], Length(Line)) and WriteBlock(FormFeed, 1);
  if not IsPrinted then
    ShowMessage('something''s up with the printer');
  FileHandle := Kept;
end;

{ 09BD }
procedure DrawComment(Index, Row, Column: Word);
var
  S: String35;
begin
  with Commentary[Index] do
  begin
    if Text = 255 then
      Exit;
    S := CommentaryTexts[ShortInt(Text)];
    if Length(S) <> 0 then
    begin
      if S[1] = #1 then
      begin
        S[1] := ' ';
        S := PlayerName(Player) + S;
      end;
      if S[Length(S)] = #1 then
      begin
        Dec(S[0]);
        S := S + ' ' + PlayerName(Player);
      end;
      if S[Length(S)] = #2 then
      begin
        Dec(S[0]);
        S := S + ' ' + PlayerName(Other);
      end;
    end;
    if Length(S) < 32 then
      FillBytes(S[Length(S) + 1], 32 - Length(S), Ord(' '));
    S[0] := #32;
    DrawTextIn(SideColours[Side], S, Row, Column, VisiblePage);
    if Row <= 4 then
      DrawTextIn(SideColours[Side], S, Row, Column, KeptScreen);
  end;
end;

{ 0B53 }
procedure BrowseCommentary;
var
  Last, Index, Row: Integer;
  ScreenPlace: ^Word;                { where the stored screen goes }
  IsEmpty: Boolean;
begin
  if CommentaryLast = 0 then
    Exit;
  KeptView^ := MatchView^;
  ScreenPlace := @CommentaryBox;
  ScreenPlace^ := CommentaryPlaces[Ord(Ball.Place.Along < 0)];
  Last := CommentaryLast;
  DrawScreen(CommentaryBox, VisiblePage);
  DrawScreen(CommentaryKeysLine, VisiblePage);
  repeat
    Index := Last;
    for Row := 17 downto 1 do
    begin
      IsEmpty := Commentary[Index].Text = 255;
      if IsEmpty then
        ClearBoxIn(0, ScreenPlace^ - 399, ScreenPlace^ - 367, Row + 6, Row + 6, VisiblePage)
      else
      begin
        DrawComment(Index, Row + 6, ScreenPlace^ - 399);
        StepWord(Index, 1, LastComment, -1);
      end;
    end;
    ReadKey;
    case KeyCode of
      5, 11:
        if not IsEmpty then
          for Row := 1 to CommentarySteps[Ord(KeyCode = 11)] do
            StepWord(Last, 1, LastComment, -1);
      6, 12:
        for Row := 1 to CommentarySteps[Ord(KeyCode = 12)] do
          if Last <> CommentaryLast then
            StepWord(Last, 1, LastComment, 1);
      9:
        begin
          while Commentary[Last].Text <> 255 do
            StepWord(Last, 1, LastComment, -1);
          for Row := 1 to 17 do
            if Last <> CommentaryLast then
              StepWord(Last, 1, LastComment, 1);
        end;
      10: Last := CommentaryLast;
    end;
  until KeyCode in [1..2];
  MatchView^ := KeptView^;
  KeyCode := 0;
end;

{ 0E45 }
function AddComment(Team: ShortInt; First, Second: Word; Line: Byte): Boolean;
var
  Index: Integer;

  { 0D7E }
  function IsNewComment: Boolean;
  var
    PlayerA, PlayerB: Word;
  begin
    with Commentary[CommentaryLast], Clubs^[MatchClubs[Team]] do
    begin
      if First = 0 then
        PlayerA := 0
      else
        PlayerA := Squad[First];
      if Second = 0 then
        PlayerB := 0
      else
        PlayerB := Squad[Second];
      IsNewComment := (Line <> Text) or (PlayerA <> Player) or (PlayerB <> Other) or (Side <> Team);
    end;
  end;

begin
  AddComment := False;
  if (CommentaryLast = 0) or IsNewComment then
  begin
    Inc(Possession[Team]);
    StepWord(CommentaryLast, 1, LastComment, 1);
    with Commentary[CommentaryLast], Clubs^[MatchClubs[Team]] do
    begin
      Text := Line;
      if First > 0 then
        Player := Squad[First]
      else
        Player := 0;
      if Second > 0 then
        Other := Squad[Second]
      else
        Other := 0;
      Side := Team;
      Index := CommentaryLast;
      StepWord(Index, 1, LastComment, 1);
      Commentary[Index].Text := 255;
      AddComment := True;
    end;
  end;
end;

{ 0F94. Slots of the side's squad, 0 for nobody. It also moves the first one's mark. }
procedure Comment(Side: ShortInt; First, Second: Word; Text: Byte);
var
  I: Integer;

  { 0F42 }
  procedure ChangeMark;
  begin
    with MatchPlayers[SideStarts[Side] + First] do
      Inc(Marks[Side, First], MarkChanges[ShortInt(Text)]);
  end;

begin
  ChangeMark;
  if AddComment(Side, First, Second, Text) then
  begin
    for I := CommentaryLast downto CommentaryLast + -2 do
      if I > 0 then
        DrawComment(I, 4 - (CommentaryLast - I), 42);
    CommentaryView := MatchView;
  end;
end;

{ ---- Before the match ---- }

{ 10B9. Who marks whom, for a side that marks man to man. }
procedure FindMarks;
var
  I, J: Word;
  Side: ShortInt;
  Own, Theirs: TLine;
  Found: array[1..11] of Byte;

  { 1000 }
  procedure ChooseMarkers(Low, High: Word);
  var
    I, Choice, Slot: Word;
  begin
    for Choice := 1 to 4 do
      for I := 11 downto 2 do
        if (Theirs[I] >= Low) and (Theirs[I] <= High) then
        begin
          Slot := Pos(Chr(Markers[Choice, Theirs[I]]), String10(Own)) + 1;
          if Slot > 1 then
          begin
            Own[Slot] := 0;
            Theirs[I] := 0;
            Found[Slot] := I;
          end;
        end;
  end;

begin
  for Side := 0 to 1 do
  begin
    MatchPlayers[SideStarts[Side] + 1].Opponent := 0;
    if Players^[MatchPlayers[SideStarts[Side] + 2].Player].Position = 1 then
      MatchPlayers[SideStarts[Side] + 2].Opponent := 0;
    Own[1] := 10;
    Theirs[1] := 10;
    for I := 2 to 11 do
    begin
      with MatchPlayers[SideStarts[Side] + I] do
        if (Players^[Player].Position = 1) or BitSet(7, PlayerRecords^[Player].Flags) or IsGone then
          Own[I] := 0
        else
          Own[I] := Players^[Player].Position;
      with MatchPlayers[SideStarts[Ord(Side = 0)] + I] do
        if IsGone then
          Theirs[I] := 0
        else
          Theirs[I] := Players^[Player].Position;
    end;
    for I := 2 to 11 do
      with MatchPlayers[SideStarts[Side] + I], PlayerRecords^[Player] do
        if BitSet(7, Flags) then
          for J := 2 to 11 do
            if Clubs^[MatchClubs[Ord(Side = 0)]].Squad[J] = Opponent then
              Theirs[J] := 0;
    FillBytes(Found, SizeOf(Found), 0);
    ChooseMarkers(12, 13);
    ChooseMarkers(9, 11);
    ChooseMarkers(5, 8);
    ChooseMarkers(1, 1);
    ChooseMarkers(2, 4);
    for I := 2 to 11 do
      with MatchPlayers[SideStarts[Side] + I], PlayerRecords^[Player] do
      begin
        if not BitSet(7, Flags) then
          Opponent := 0;
        if not BitSet(7, Flags) and BitSet(8, Clubs^[MatchClubs[Side]].Tactics) then
          if Found[I] > 0 then
            Opponent := Clubs^[MatchClubs[Ord(Side = 0)]].Squad[Found[I]]
          else
            Opponent := 0;
      end;
  end;
end;

{ 13B8 }
function BestCaptain(Side: ShortInt): Word;
var
  I, Best: Word;
  Most: Integer;
begin
  with Clubs^[MatchClubs[Side]] do
  begin
    Most := -1;
    for I := 1 to 11 do
      if not CannotPlay(Squad[I]) and (Leadership(Squad[I]) > Most) then
      begin
        Best := Squad[I];
        Most := Leadership(Best);
      end;
    BestCaptain := Best;
  end;
end;

{ 1455 }
procedure ChooseTaker(Side: ShortInt; Skill, Kind: Word);
var
  I, N: Word;
begin
  SetPieceTakers[Side, Kind] := 0;
  for I := FirstTakers[Ord(Kind = 5)] + 1 to 11 do
  begin
    N := SideStarts[Side] + I;
    with MatchPlayers[N] do
      if not CannotPlay(Player) then
        if (SetPieceTakers[Side, Kind] = 0)
          or (SkillOf(Skill) > MatchPlayers[NumberOfPlayer(SetPieceTakers[Side, Kind])].SkillOf(Skill)) then
          SetPieceTakers[Side, Kind] := Player;
  end;
end;

{ 1539 }
procedure ChooseTakers;
var
  Side: ShortInt;
  IsOwn: Boolean;
  I: Word;
begin
  for Side := 0 to 1 do
  with Clubs^[MatchClubs[Side]] do
  begin
    IsOwn := IsManaged(MatchClubs[Side]);
    if not IsOwn or (MatchStarted = 0) then
    begin
      if not IsOwn then
        SetPieceTakers[Side, 1] := BestCaptain(Side);
      for I := 2 to 5 do
        ChooseTaker(Side, TakerSkills[I], I);
    end
    else if MatchStarted <> 0 then
      if CannotPlay(SetPieceTakers[Side, 1]) or (TakerSlot(Side, 1) > 11) then
        SetPieceTakers[Side, 1] := AskTaker(Side, 1);
    for I := 1 to 11 do
      with MatchPlayers[SideStarts[Side] + I] do
        Inc(Bonus, Leadership(SetPieceTakers[Side, 1]) * 2);
  end;
end;

{ 164F. Orders each eleven by position; those who cannot play go last. }
procedure SortTeams;
var
  Side: ShortInt;
  I, J, Unused: Word;
  Positions: TLine;
  Total: LongInt;
begin
  for Side := 0 to 1 do
    with Clubs^[MatchClubs[Side]] do
    begin
      Total := 0;
      for I := 1 to 11 do
        with Players^[Squad[I]] do
          if not CannotPlay(Squad[I]) then
            Inc(Total, Skill);
      SideStrengths[Ord(Side = 0)] := Total div 22 + 1;
      for I := 1 to 11 do
        with Players^[Squad[I]], PlayerRecords^[Squad[I]] do
          if CannotPlay(Squad[I]) then
            Positions[I] := 14
          else
            Positions[I] := Position;
      for J := 1 to 10 do
        for I := J + 1 to 11 do
          if Positions[I] < Positions[J] then
          begin
            SwapBytes(Squad[I], Squad[J], 2);
            SwapBytes(Positions[I], Positions[J], 1);
            SwapBytes(MatchPlayers[SideStarts[Side] + I], MatchPlayers[SideStarts[Side] + J], SizeOf(TMatchPlayer));
            SwapBytes(Marks[Side, I], Marks[Side, J], 2);
            SwapBytes(KeptConfidence[Side, I], KeptConfidence[Side, J], 1);
            if Owner = SideStarts[Side] + I then
              Owner := SideStarts[Side] + J
            else if Owner = SideStarts[Side] + J then
              Owner := SideStarts[Side] + I;
            if Receiver = SideStarts[Side] + I then
              Receiver := SideStarts[Side] + J
            else if Receiver = SideStarts[Side] + J then
              Receiver := SideStarts[Side] + I;
          end;
      for I := SideStarts[Side] + 1 to SideStarts[Side] + 11 do
        MatchPlayers[I].SetUpPlayer(I);
    end;
  FindMarks;
  SetCells;
  ChooseTakers;
  SetHomePlaces;
  FindNearest;
  Word(MatchPlayers[1].Offset) := 0;
  Word(MatchPlayers[12].Offset) := 0;
end;

{ ---- Dice, orders and skills ---- }

{ 19A0. 0..15 from the numbers drawn before the match. }
function RollDice: Integer;
begin
  RollDice := Dice[DiceNext];
  if DiceNext = 255 then
    DiceNext := 1
  else
    Inc(DiceNext);
end;

{ 19CA }
procedure FillDice;
var
  I, Weeks: Word;
begin
  Weeks := WeekCount;
  with GameState^ do
    StudioSeedPtr^ := Season * Weeks + Week;
  for I := 1 to 255 do
    Dice[I] := RandomNumber(16) - 1;
  DiceNext := MatchClubs[1];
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
  SignalFlag.HideMarker;
  IsFlagUp := 0;
end;

{ 1A4C. Orders 1..4 may be the player's own, the others are the team's. }
function TMatchPlayer.HasOrder(Order: Word): Boolean;
begin
  if (Order = 4) and (Competitive = 0) then
    HasOrder := False
  else if (Order < 5) and BitSet(Order + 4, PlayerRecords^[Player].Orders) then
    HasOrder := BitSet(Order, PlayerRecords^[Player].Orders)
  else
    HasOrder := BitSet(Order, Clubs^[MatchClubs[Ord(SideOf)]].Tactics);
end;

{ 1AE2. For an over-confident player of a side that is not boastful Value is not set: 32 is added to what it held before. }
function TMatchPlayer.SkillOf(Skill: Word): Word;
var
  Value, Raw: Word;
begin
  with PlayerRecords^[Player] do
  begin
    if Confidence < 32 then
      Value := Confidence + 1
    else if IsBoastful[Ord(Players^[Player].Club = MatchClubs[1])] = 0 then
      Inc(Value, 32)
    else
      Value := 0;
    if Skill >= 21 then
      Inc(Value, 32)
    else
      Inc(Value, Energy);
    Raw := RawSkill(Player, Skill);
    if IsMisplaced then
      Raw := Raw shr 1;
    Value := Value * Raw shr 8 + Raw shr 2;
    if BonusSkills[Skill] <> 0 then
      Inc(Value, Bonus);
    if (Number < 12) and (HomeAdvantage <> 0) then
      Inc(Value, Value shr 4);
    if Value < 1 then
      Value := 1;
    SkillOf := Value;
  end;
end;

{ 1BD6 }
function TMatchPlayer.Succeeds(Skill: Word): Boolean;
begin
  Succeeds := SkillOf(Skill) > Integer(RandomNumber(SideStrengths[Ord(SideOf)]));
end;

{ ---- Who and where ---- }

{ 1C1E }
function AllHaveTask(Wanted: Byte): Boolean;
var
  I, Count: Word;
begin
  Count := 0;
  for I := 1 to 22 do
    with MatchPlayers[I] do
      if (Task = Wanted) or (Owner = I) or (Receiver = I) or IsGone then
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

{ 1CA1 }
function TMatchPlayer.IsGone: Boolean;
begin
  IsGone := CannotPlay(Player);
end;

{ 1CBB. True, side 1: the first club. }
function TMatchPlayer.SideOf: Boolean;
begin
  SideOf := Number < 12;
end;

{ 1CD6 }
function OwnerSide: Boolean;
begin
  OwnerSide := Owner < 12;
end;

{ 1CEC }
function IsPastKeeper: Boolean;
begin
  Boolean(IsOnTarget) := Abs(MatchPlayers[Owner].Place.Along)
    >= Abs(MatchPlayers[SideStarts[Ord(not OwnerSide)] + 1].Place.Along);
  IsPastKeeper := Boolean(IsOnTarget);
end;

{ 1D3A }
procedure FindOwner;
begin
  if Owner > 0 then
    while MatchPlayers[Owner].IsGone do
      StepAround(Owner, SideStarts[Ord(OwnerSide)] + 2, SideStarts[Ord(OwnerSide)] + 11, 1);
end;

{ 1D89 }
function ReceiverSlot: Word;
begin
  if Receiver > 0 then
    ReceiverSlot := MatchPlayers[Receiver].SlotOf
  else
    ReceiverSlot := 0;
end;

{ 1DB7 }
procedure Say(Text: Byte);
begin
  Comment(Ord(OwnerSide), MatchPlayers[Owner].SlotOf, ReceiverSlot, Text);
end;

{ 1DE2 }
procedure SayOfReceiver(Text: Byte);
begin
  Comment(Ord(Receiver < 12), ReceiverSlot, MatchPlayers[Owner].SlotOf, Text);
end;

{ 1E14 }
procedure Announce(Text: Byte);
begin
  Comment(1, 0, 0, Text);
end;

{ 1E28 }
procedure TMatchPlayer.SayOf(Text: Byte);
begin
  Comment(Ord(SideOf), SlotOf, 0, Text);
end;

{ 1E4E }
function TMatchPlayer.IsWithOwner: Boolean;
begin
  IsWithOwner := SideOf = OwnerSide;
end;

{ 1E71 }
function TMatchPlayer.IsFresh: Boolean;
begin
  IsFresh := OneIn(33 - PlayerRecords^[Player].Energy);
end;

{ 1E9F }
function TMatchPlayer.SlotOf: Byte;
begin
  if Number > 11 then
    SlotOf := Number - 11
  else
    SlotOf := Number;
end;

{ 1ECC. 1 or -1: the way his side plays, which changes with each period. }
function TMatchPlayer.Direction: ShortInt;
begin
  Direction := DownUp[SideOf xor (MinutesLeft > PeriodEnd)];
end;

{ 1F0C }
function TMatchPlayer.HasBall: Boolean;
begin
  HasBall := (Owner = Number) and not Ball.IsMoving;
end;

{ 1F33 }
function TMatchPlayer.IsInOwnHalf: Boolean;
begin
  IsInOwnHalf := Place.Along * Direction < 0;
end;

{ 1F5E. A place as seen from his own goal, on the pitch, or the other way round. }
function TMatchPlayer.Turned(Spot: TPlace): Word;
begin
  Spot.Along := Spot.Along * Direction;
  Spot.Across := Spot.Across * Direction;
  Turned := Word(Spot);
end;

{ 1F99 }
function TMatchPlayer.HasArrived: Boolean;
begin
  HasArrived := Word(Place) = Word(Target);
end;

{ 1FB6 }
function TMatchPlayer.IsAtBall: Boolean;
begin
  IsAtBall := Word(Place) = Word(Ball.Place);
end;

{ 1FD3 }
function TMatchPlayer.IsBallAhead(Margin: Word): Boolean;
begin
  IsBallAhead := Ball.Place.Along * Direction > Margin + Place.Along * Direction;
end;

{ 2029 }
function TMatchPlayer.IsAheadOfBall(Margin: Word): Boolean;
begin
  IsAheadOfBall := Margin + Ball.Place.Along * Direction < Place.Along * Direction;
end;

{ 207F }
function TMatchPlayer.IsInGoalmouth(Spot: TPlace): Boolean;
begin
  IsInGoalmouth := (Spot.Along * Direction < 0) and (Abs(Spot.Along) >= 33) and (Abs(Spot.Across) <= 2);
end;

{ 20C5 }
function IsInArea(Spot: TPlace): Boolean;
begin
  IsInArea := (Abs(Spot.Along) >= 25) and (Abs(Spot.Across) <= 5);
end;

{ 20F5 }
function TMatchPlayer.IsInOwnArea(Spot: TPlace): Boolean;
begin
  IsInOwnArea := (Spot.Along * Direction < 0) and IsInArea(Spot);
end;

{ 2129 }
function TMatchPlayer.IsInTheirArea(Spot: TPlace): Boolean;
begin
  IsInTheirArea := (Spot.Along * Direction > 0) and IsInArea(Spot);
end;

{ 215D }
function TMatchPlayer.CanShoot: Boolean;
begin
  CanShoot := not IsInOwnHalf and (Abs(Place.Along) >= Players^[Player].Position + 12)
    and (Abs(Place.Across) <= ShotWidths[Ord(Abs(Place.Along) > 28)]);
end;

{ 21D7 }
procedure FindNearest;
var
  Side: ShortInt;
  I, Least, LeastBehind, Distance: Word;
begin
  for Side := 0 to 1 do
  begin
    Nearest[Side] := SideStarts[Side] + 1;
    NearestBehind[Side] := 0;
    Least := 100;
    LeastBehind := 100;
    for I := 2 to 11 do
      with MatchPlayers[SideStarts[Side] + I] do
        if not IsGone and (Owner <> Number) and (Task <> 13) then
        begin
          Distance := Abs(Place.Along - Ball.Place.Along) + Abs(Place.Across - Ball.Place.Across);
          if Distance < Least then
          begin
            Nearest[Side] := Number;
            Least := Distance;
          end;
          if (Place.Along * Direction < Ball.Place.Along * Direction) and (Distance < LeastBehind) then
          begin
            NearestBehind[Side] := Number;
            LeastBehind := Distance;
          end;
        end;
  end;
end;

{ ---- Kicks ---- }

{ 2304 }
function TMatchPlayer.NumberAt(Slot: Word): Word;
begin
  NumberAt := SideStarts[Ord(SideOf)] + Slot;
end;

{ 2327 }
function TMatchPlayer.FindReceiver: Word;
var
  I, Best, Kept, Distance: Word;
  IsLong: Boolean;
begin
  IsLong := HasOrder(3) or (IsInOwnHalf and not IsKeeper(Number));
  Distance := PassBiases[Ord(IsLong)] + RollDice;
  Best := Number;
  for I := NumberAt(11) downto NumberAt(2) do
    if (Number <> I) and not MatchPlayers[I].IsGone and not MatchPlayers[I].IsBallAhead(10)
      and (MatchPlayers[I].Task <> 13) then
    begin
      Kept := Distance;
      Distance := Abs(MatchPlayers[I].Place.Along - Place.Along) + Abs(MatchPlayers[I].Place.Across - Place.Across);
      if ((Distance > Kept) = IsLong) and ((Number = Best) or CoinFlip) then
        Best := MatchPlayers[I].Number
      else
        Distance := Kept;
    end;
  if Number = Best then
    for I := NumberAt(2) to NumberAt(11) do
      if (Number <> I) and not MatchPlayers[I].IsGone then
        Best := MatchPlayers[I].Number;
  FindReceiver := Best;
end;

{ 24EB }
procedure TMatchPlayer.Pass;
begin
  PassTo(FindReceiver);
end;

{ 2625. Goal is a place. A pass, kick 5 to 11, may go wrong. }
procedure TMatchPlayer.Kick(Goal, Kind: Word);
var
  Way: TPlace;
  Unused: LongInt;

  { 2505. Those of his side who are behind the last man but the keeper. }
  procedure CheckOffside;
  var
    I: Word;
  begin
    if IsInPlay = 0 then
    begin
      IsInPlay := 1;
      Exit;
    end;
    for I := NumberAt(1) to NumberAt(11) do
      if (MatchPlayers[I].Number <> Number) and (OffsidePlayer = 0) and (MatchPlayers[I].Number <> ThrowInTaker)
        and MatchPlayers[I].IsAheadOfBall(0) and not (KickKind in [1..4])
        and (Abs(MatchPlayers[I].Place.Along) > Abs(Linesmen[Ord(not OwnerSide)].Place.Along))
        and ((MatchPlayers[I].Place.Along > 0) = (MatchPlayers[I].Direction > 0)) and (MatchPlayers[I].Wait = 0) then
      begin
        OffsidePlayer := I;
        OffsidePlace := MatchPlayers[I].Place;
        IsFlagTold := 0;
        Exit;
      end;
  end;

begin
  Step := 5;
  Way := TPlace(Goal);
  Ball.IsMoving := True;
  Owner := Number;
  Dec(Way.Across, Ball.Place.Across);
  Dec(Way.Along, Ball.Place.Along);
  Ball.AcrossStep := 0;
  Ball.AlongStep := 0;
  if Abs(Way.Across) > Abs(Way.Along) then
  begin
    Ball.AcrossStep := DownUp[Way.Across > 0];
    Ball.Steps := Abs(Way.Across);
    if Abs(Way.Along) >= Abs(Way.Across) div 2 then
    begin
      Ball.AlongStep := DownUp[Way.Along > 0];
      Inc(Ball.Steps, Abs(Way.Along));
    end;
  end
  else
  begin
    Ball.AlongStep := DownUp[Way.Along > 0];
    Ball.Steps := Abs(Way.Along);
    if (Abs(Way.Across) > 0) and (Abs(Way.Across) >= Abs(Way.Along) div 2) then
    begin
      Ball.AcrossStep := DownUp[Way.Across > 0];
      Inc(Ball.Steps, Abs(Way.Across));
      if Abs(Way.Along) >= Abs(Way.Across) div 2 then
        Ball.AlongStep := Ball.AlongStep * 2;
    end;
  end;
  if Kind = 6 then
    if Ball.Steps > 20 then
      Kind := 7
    else if IsKeeper(Number) and IsInOwnArea(Ball.Place) then
      Kind := 8;
  KickKind := Kind;
  if Kind in [1..4] then
    Ball.Steps := Max(Ball.Steps + 5, SkillOf(KickSkills[Kind]) div 3)
  else if (Kind <> 8) and (Ball.Steps > 1) and (Owner <> Receiver) and not Succeeds(KickSkills[Kind]) then
  begin
    Receiver := 0;
    if not IsKeeper(Number) then
      if Kind = 5 then
        Inc(Ball.Steps, RandomNumber(Ball.Steps shr 1))
      else if CoinFlip or (IsReady <> 0) then
        Dec(Ball.Steps, RandomNumber(Ball.Steps shr 1))
      else if Ball.AcrossStep = 0 then
      begin
        Ball.AcrossStep := DownUp[CoinFlip];
        Inc(Ball.AlongStep, DownUp[Ball.AlongStep > 0]);
      end
      else if Abs(Ball.AlongStep) = 1 then
        Ball.AlongStep := 0
      else
        Ball.AlongStep := DownUp[CoinFlip];
  end;
  IsReady := 0;
  Ball.Steps := Max(2, Ball.Steps div (Abs(Ball.AcrossStep) + Abs(Ball.AlongStep)));
  BallTarget := Ball.Place;
  Inc(BallTarget.Along, Ball.AlongStep * Ball.Steps);
  Inc(BallTarget.Across, Ball.AcrossStep * Ball.Steps);
  Beep(10, 1);
  CheckOffside;
end;

{ 293A. To himself: he takes the ball along. }
procedure TMatchPlayer.PassTo(Other: Word);
var
  Spot: TPlace;
  Unused: Word;
begin
  if OffsidePlayer > 0 then
    CallOffside
  else
  begin
    Spot := MatchPlayers[Other].Place;
    if not MatchPlayers[Other].IsInOwnArea(Spot) then
    begin
      if Number = Other then
      begin
        Inc(Spot.Along, Direction * (RollDice + 1) div 2);
        Ball.IsHigh := False;
      end
      else if Abs(Spot.Along) < 25 then
        Inc(Spot.Along, Direction * Integer(RandomNumber(Players^[MatchPlayers[Other].Player].Position)) div 4);
      MatchPlayers[Other].Task := 5;
      Receiver := Other;
      if IsHeader <> 0 then
        Kick(Word(Spot), 11)
      else
        Kick(Word(Spot), 6);
      Spot := BallTarget;
      if (Number = Other) and (Ball.AlongStep <> 0) and OneIn(3) then
      begin
        if Ball.Steps > 2 then
          Ball.Steps := Ball.Steps div 3;
        Spot := Ball.Place;
        Ball.AcrossStep := DownUp[CoinFlip];
        Inc(Ball.AlongStep, DownUp[Ball.AlongStep > 0]);
        Inc(Spot.Along, Ball.AlongStep * Ball.Steps);
        Inc(Spot.Across, Ball.AcrossStep * Ball.Steps);
        if not Within37x8(Spot) and Succeeds(14) then
          if Abs(Spot.Across) > 8 then
            Ball.AcrossStep := 0
          else
            Inc(Ball.AlongStep, DownUp[Ball.AlongStep < 0]);
        Spot := Ball.Place;
        Inc(Spot.Along, Ball.AlongStep * Ball.Steps);
        Inc(Spot.Across, Ball.AcrossStep * Ball.Steps);
      end;
      Ball.IsHigh := (Ball.WeightedDistance > 20)
        or ((Receiver <> Owner) and (Ball.WeightedDistance > 10) and CoinFlip);
      if Receiver = 0 then
        Say(AimlessTexts[Ord(CoinFlip)])
      else if Receiver = Owner then
        Say(RunTexts[Ord(Within37x8(Spot))])
      else if KickKind = 8 then
        Say(3)
      else if Ball.IsHigh then
        Say(10)
      else if KickKind = 7 then
        Say(9)
      else
        Say(8);
    end;
  end;
end;

{ 2BC6 }
procedure TMatchPlayer.KickLong;
var
  Spot: TPlace;
begin
  Spot := Ball.Place;
  Inc(Spot.Along, Direction * Max(30, Integer(RandomNumber(SkillOf(4) shr 2))));
  Receiver := 255;
  Kick(Word(Spot), 10);
  Ball.IsHigh := True;
  Say(LongTexts[Ord(Receiver = 0)]);
  Receiver := 0;
end;

{ 2C3D }
procedure TMatchPlayer.ThrowTo(Other: Word);
begin
  Receiver := Other;
  Kick(Word(MatchPlayers[Other].Place), ThrowKinds[Ord(IsInOwnHalf)]);
  Say(3);
  Ball.IsHigh := CoinFlip;
  FallDown;
end;

{ 2C84 }
procedure TMatchPlayer.KickOut;
begin
  if OffsidePlayer > 0 then
    CallOffside
  else if CoinFlip then
    KickLong
  else
    Pass;
end;

{ 2CB4 }
procedure CountOnTarget(Side: ShortInt);
begin
  if IsTimeUp = 0 then
    Inc(MatchCounts[Side, 4]);
end;

{ 2CCD. Kind 2 is a header. }
procedure TMatchPlayer.Shoot(Text: Byte; Kind: Word);
begin
  if (OffsidePlayer = Number) and CoinFlip then
    CallOffside
  else
  begin
    Receiver := 0;
    if Kind <> 2 then
      Inc(Ball.Place.Across, Byte(CoinFlip) - Byte(CoinFlip));
    Boolean(IsOnTarget) := (IsPenalty = 0) and (Succeeds(ShotSkills[Ord(Kind = 2)]) or OneIn(4) or IsPastKeeper);
    Kick(Turned(GoalPlace), Kind);
    Say(Text);
    if IsTimeUp = 0 then
      Inc(MatchCounts[Ord(SideOf), 3]);
    Ball.IsHigh := (Kind = 2) or (CoinFlip and (Kind = 4)) or OneIn(3);
  end;
end;

{ 2DB4. Someone of the owner's side in the other area, a forward if there is one. }
procedure FindInArea(var Spot: TPlace; Except: Word);
var
  I: Word;
begin
  for I := SideStarts[Ord(OwnerSide)] + 2 to SideStarts[Ord(OwnerSide)] + 11 do
    with MatchPlayers[I] do
      if (Number <> Except) and not CannotPlay(Player) and IsInTheirArea(Place) then
      begin
        Spot := Place;
        if Players^[Player].Position in [2, 12] then
          Exit;
      end;
end;

{ 2E53 }
procedure TMatchPlayer.Cross;
var
  Spot: TPlace;
begin
  Word(Spot) := 0;
  FindInArea(Spot, Number);
  if Word(Spot) = 0 then
    Exit;
  if Place.Across < 0 then
    Inc(Spot.Across, 5)
  else
    Dec(Spot.Across, 5);
  Receiver := 255;
  Kick(Word(Spot), 5);
  Say(CrossTexts[Ord(Receiver = 0)]);
  Receiver := 0;
  Ball.IsHigh := not OneIn(8);
  FallDown;
end;

{ 2ED4 }
procedure TMatchPlayer.ShootWith(Text: Byte);
begin
  Shoot(Text, 1);
end;

{ 2EEA }
procedure TMatchPlayer.HeadAtGoal;
begin
  Shoot(20, 2);
end;

{ 2EFE }
procedure TMatchPlayer.ClearFar(Kind: Word);
var
  Spot: TPlace;
  IsKick: Boolean;
begin
  Receiver := 0;
  Spot := Ball.Place;
  IsKick := Kind = 9;
  Inc(Spot.Along, Direction * Max(ClearLeast[Ord(IsKick)],
    Integer(RandomNumber(SkillOf(ClearSkills[Ord(IsKick)]) div ClearDivisors[Ord(IsKick)]))));
  Kick(Word(Spot), ClearKinds[Ord(IsKick)]);
  Ball.IsHigh := True;
  if IsKick then
    Say(23)
  else
    Say(24);
end;

{ 2FAA }
procedure TMatchPlayer.ClearOut(Kind: Word);
var
  Spot: TPlace;
begin
  if CoinFlip or IsKeeper(Number) then
  begin
    Spot.Across := DownUp[Place.Across > 0] * 12;
    Spot.Along := DownUp[Place.Along > 0] * Integer(RandomNumber(40));
  end
  else
  begin
    Spot.Across := DownUp[Place.Across > 0] * (Integer(RandomNumber(8)) + 2);
    Spot.Along := DownUp[Place.Along > 0] * 50;
  end;
  Kick(Word(Spot), Kind);
  Ball.IsHigh := True;
  if Kind = 11 then
    Say(22)
  else
    Say(21);
end;

{ 3070 }
procedure TMatchPlayer.HeadAway;
begin
  if CoinFlip then
    ClearOut(11)
  else
    ClearFar(11);
end;

{ 3098 }
function IsThrough: Boolean;
begin
  with MatchPlayers[Owner] do
    IsThrough := not IsInOwnHalf and (Abs(Place.Along) > Abs(Linesmen[Ord(not OwnerSide)].Place.Along))
      and (Abs(Place.Along) < 35);
end;

{ 3102 }
function OwnerClears: Boolean;
begin
  with MatchPlayers[Owner] do
  begin
    OwnerClears := False;
    if IsInOwnArea(Place) then
    begin
      ClearOut(9);
      OwnerClears := True;
    end
    else if Ball.IsHigh then
    begin
      HeadOn;
      OwnerClears := True;
    end;
  end;
end;

{ ---- Where players go ---- }

{ 3155. Two of a line at the same place move apart. Last is set from Side before Side has a value. }
procedure SetHomePlaces;
var
  Side: ShortInt;
  I, Last: Word;
begin
  Last := SideStarts[Side] + 1;
  for Side := 0 to 1 do
    for I := SideStarts[Side] + 1 to SideStarts[Side] + 11 do
      with MatchPlayers[I] do
      begin
        Home := HomePlaces[Players^[Player].Position];
        if (SideStarts[Side] + 1 < I) and (Word(Home) = Word(MatchPlayers[Last].Home)) then
          if Abs(Home.Across) > 4 then
          begin
            Dec(Home.Across, DownUp[Home.Across > 0] * 3);
            Dec(MatchPlayers[Last].Home.Along, 3);
          end
          else
          begin
            Inc(Home.Across, 3);
            Dec(MatchPlayers[Last].Home.Across, 3);
          end;
        Last := I;
      end;
end;

{ 325F. 1 defence, 2 midfield, 3 attack, 4 the keeper. }
function TMatchPlayer.LineOf: Word;
begin
  with Players^[Player] do
    if Position = 0 then
      LineOf := 4
    else
      LineOf := LineOfPosition[Ord(Position > 4), Ord((Position > 11) or (HasOrder(1) and IsWithOwner))];
end;

{ 32DA }
procedure TMatchPlayer.SetTarget;
begin
  case Players^[Player].Position of
    0: Offset.Across := 0;
    13:
      if Task = 9 then
        Offset.Across := RandomNumber(5) - 3
      else
        Offset.Across := RandomNumber(15) - 8;
  else
    Offset.Across := RandomNumber(5) - 3;
  end;
  if Offset.Along < 2 then
    Dec(Offset.Across, Home.Across div 2);
  Target.Along := Home.Along + Offset.Along;
  Target.Across := Home.Across + Offset.Across;
  Word(Target) := Turned(Target);
end;

{ 3399 }
function TMatchPlayer.IsNearHome(Spot: TPlace): Boolean;
var
  Here: TPlace;
begin
  Here := Home;
  Inc(Here.Along, MarkingDepths[Players^[Player].Position]);
  IsNearHome := (Abs(Spot.Across - Here.Across) < 4) and (Abs(Spot.Along - Here.Along * Direction) < 9);
end;

{ 35F8. With the ball a side moves up, without it back. }
procedure TMatchPlayer.StepOffset;
var
  Unused: Word;

  { 340D }
  function MovesUp: Boolean;
  begin
    MovesUp := False;
    if Offset.Along < AttackDepths[Ord(HasOrder(7)), LineOf] then
      case LineOf of
        1: MovesUp := IsBallAhead(0) or HasOrder(1) or CoinFlip;
        2: MovesUp := IsBallAhead(0) or HasOrder(1);
        3: MovesUp := IsBallAhead(30) or HasOrder(7);
      end;
  end;

  { 350C }
  function DropsBack: Boolean;
  begin
    DropsBack := False;
    if Offset.Along > DefenceDepths[Ord(HasOrder(5)), Ord(HasOrder(6)), LineOf] then
      case LineOf of
        1: DropsBack := IsAheadOfBall(15);
        2: DropsBack := IsAheadOfBall(0);
        3: DropsBack := not IsBallAhead(10) or (SlotOf = 2) or (Players^[Player].Position = 1);
      end;
  end;

begin
  if IsWithOwner and ((Players^[Player].Position > 4) or IsBallAhead(0)) then
    Inc(Offset.Along, Ord(MovesUp))
  else
  begin
    Dec(Offset.Along, Ord(DropsBack));
    if SlotOf = 2 then
      Offset.Across := -Home.Across;
  end;
end;

{ 3846 }
procedure TMatchPlayer.MoveFreely;
var
  Spot: TPlace;
  N: Word;
  IsFree: Boolean;

  { 3663. The opponent he marks, or one near his place: Spot is between that one and the goal. }
  function FindMarked: Boolean;
  var
    I, Margin: Word;
  begin
    with Clubs^[MatchClubs[Ord(OwnerSide)]] do
    begin
      FindMarked := False;
      IsFree := Opponent = 0;
      if Opponent = 0 then
      begin
        I := 2;
        while I < 12 do
        begin
          if not CannotPlay(Squad[I]) and IsNearHome(MatchPlayers[SideStarts[Ord(OwnerSide)] + I].Place) then
            Opponent := Squad[I];
          Inc(I);
        end;
      end;
      if Opponent <> 0 then
      begin
        I := 2;
        while I < 12 do
          if (Squad[I] = Opponent) and not CannotPlay(Squad[I]) then
          begin
            N := SideStarts[Ord(OwnerSide)] + I;
            Spot := MatchPlayers[N].Place;
            if MatchPlayers[N].IsInOwnHalf then
              Exit;
            Margin := 1;
            if MatchPlayers[N].SkillOf(16) > SkillOf(8) then
              Inc(Margin, (MatchPlayers[N].SkillOf(16) - SkillOf(8)) shr 4);
            Dec(Spot.Along, Direction * Integer(RandomNumber(Margin)));
            FindMarked := True;
            Exit;
          end
          else
            Inc(I);
        Opponent := 0;
      end;
    end;
  end;

begin
  with Players^[Player], PlayerRecords^[Player] do
    if IsWithOwner then
    begin
      if IsFresh or ((Position = 1) and not IsBallAhead(10)) then
        SetTarget;
    end
    else
    begin
      SetTarget;
      if IsKeeper(Number) then
      begin
        if (IsInPlay <> 0) and (IsInGoalmouth(Ball.Place) or (HasOrder(1) and IsThrough)) then
          Target := Ball.Place;
      end
      else if FindMarked and ((IsInPlay <> 0) or (Owner <> N)) and (Energy > Integer(RandomNumber(6)))
        and (HasOrder(5) or (Spot.Along * Direction < 0)) then
        Target := Spot;
      if IsFree then
        Opponent := 0;
    end;
end;

{ 3977 }
procedure TMatchPlayer.TakePosition;
begin
  if IsKeeper(Number) then
    Word(Target) := Turned(Home)
  else
  begin
    if (Task = 9) or ((Task = 11) and (Ball.Place.Along * Direction > 20)) then
      if IsWithOwner then
        if Players^[Player].Position in [1, 3..5] then
          Offset.Along := Abs(Home.Along) + RollDice
        else
          Offset.Along := 38 - Home.Along - RollDice
      else
        Offset.Along := -38 - Home.Along + RollDice
    else if IsWithOwner then
    begin
      Offset.Along := Max(20, AttackDepths[Ord(HasOrder(7)), LineOf]);
      if IsAheadOfBall(40) then
        Offset.Along := -Direction;
    end
    else
    begin
      Offset.Along := DefenceDepths[Ord(HasOrder(5)), Ord(HasOrder(6)), LineOf];
      LimitByte(Offset.Along, 0, Min(42, Abs(Ball.Place.Along) * 2));
    end;
    MoveFreely;
  end;
end;

{ ---- A turn with, for or against the ball ---- }

{ 3B21 }
procedure TMatchPlayer.FallDown;
begin
  Task := 13;
  Target := Place;
  Wait := RollDice + 4;
  if IsKeeper(Number) then
    Inc(Wait, 10);
end;

{ 3B5A }
function TMatchPlayer.CommitsFoul: Boolean;
begin
  CommitsFoul := (OneIn(18 - Hardness(Player)) or HasOrder(4))
    and (Integer(RandomNumber(Hardness(Player))) > Integer(RandomNumber(Hardness(MatchPlayers[Owner].Player))));
end;

{ 448C }
procedure TMatchPlayer.Play;

  { 3BCF }
  procedure PlayBall;
  begin
    with Players^[Player] do
      if (Place.Along * Direction < -8) or (RollDice = 1) then
        Pass
      else
        case Position of
          3, 4:
            if HasOrder(1) then
              PassTo(Number)
            else
              Pass;
          7, 8:
            if HasOrder(1) and not OneIn(3) then
              PassTo(Number)
            else
              Pass;
          10, 11: PassTo(Number);
          13, 12:
            if OneIn(ForwardOdds[Ord(Position = 12)]) then
              Pass
            else
              PassTo(Number);
        else
          Pass;
        end;
  end;

  { 3D66 }
  function ActWithBall: Boolean;
  var
    Unused: Word;

    { 3D37 }
    function IsKeeperDown: Boolean;
    begin
      IsKeeperDown := MatchPlayers[SideStarts[Ord(not OwnerSide)] + 1].Task = 13;
    end;

  begin
    if HasBall then
    begin
      ActWithBall := True;
      StepOffset;
      if IsKeeper(Number) then
      begin
        if Abs(Place.Along) = 26 then
          KickOut
        else if Abs(Target.Along) <> 26 then
        begin
          Target.Along := Direction * -26;
          Target.Across := Integer(RandomNumber(9)) + -5;
        end;
      end
      else
      begin
        SetTarget;
        if IsThrough then
        begin
          Word(Target) := Turned(GoalPlace);
          if IsKeeperDown or ((Abs(Place.Across) < 2) and (Place.Along * Direction > RollDice + 20)) then
            if Ball.IsHigh then
              HeadAtGoal
            else
              ShootWith(17);
          if Ball.IsHigh then
            Ball.IsHigh := False;
        end
        else if CanShoot and (Ball.IsHigh or IsKeeperDown or OneIn(ShotOdds[Players^[Player].Position])) then
        begin
          if Ball.IsHigh then
            if IsInTheirArea(Place) then
              HeadAtGoal
            else
            begin
              if OneIn(ShotOdds[Players^[Player].Position]) then
                ShootWith(18);
            end
          else
            ShootWith(17);
          if Ball.IsHigh then
            Ball.IsHigh := False;
        end
        else if Place.Along * Direction < -20 then
          if OneIn(4) then
            ClearFar(9)
          else
            PlayBall
        else if (Place.Along * Direction > RollDice + 20) and (Abs(Place.Across) > 3) then
          Cross
        else if (HasOrder(2) and CoinFlip) or OneIn(PlayerRecords^[Player].Energy div 2) then
          PlayBall;
      end;
    end
    else
      ActWithBall := False;
  end;

  { 406A }
  function GoesToBall: Boolean;
  begin
    if Number = Receiver then
    begin
      GoesToBall := True;
      if IsKeeper(Number) or (Ball.Steps < 10) then
        Target := Ball.Place
      else
        Target := BallTarget;
    end
    else
      GoesToBall := False;
  end;

  { 4267 }
  function Challenges: Boolean;

    { 40C3 }
    procedure WinBall;
    begin
      if IsKeeper(Owner) then
        Exit;
      MatchPlayers[Owner].FallDown;
      if not Ball.IsHigh then
        Beep(100, 5);
      if not Ball.IsHigh and Succeeds(6) then
      begin
        TakeBall;
        Say(14);
      end
      else if Ball.IsHigh and IsInOwnArea(Ball.Place) then
        HeadAway
      else
      begin
        LoseControl;
        Say(14);
        Say(33);
      end;
    end;

    { 4180 }
    function Tackles: Boolean;
    begin
      Tackles := False;
      if Integer(RandomNumber(SkillOf(TackleSkills[Ord(Ball.IsHigh)]) * TackleFactors[Ord(Ball.IsHigh or not IsInOwnHalf)]))
        > Integer(RandomNumber(MatchPlayers[Owner].SkillOf(DodgeSkills[Ord(Ball.IsHigh)]))) then
      begin
        WinBall;
        Tackles := True;
      end;
    end;

    { 4218 }
    function TacklesUnfairly: Boolean;
    begin
      TacklesUnfairly := False;
      if CommitsFoul then
      begin
        if CoinFlip then
          Foul(Number)
        else
          WinBall;
        TacklesUnfairly := True;
      end;
    end;

  begin
    Challenges := False;
    if (IsInPlay = 0) or (not IsAtBall and (Word(MatchPlayers[Owner].Place) <> Word(Place))) or IsWithOwner or Ball.IsMoving
      or IsKeeper(Owner) or CanShoot or ((Place.Along * Direction > 0) and not Succeeds(6)) then
      Exit;
    Challenges := True;
    if OffsidePlayer > 0 then
      CallOffside
    else if IsKeeper(Number) then
      ActKeeper
    else
    begin
      if Ball.IsHigh then
        SayOf(65)
      else
        SayOf(11);
      if not Tackles and not TacklesUnfairly and not OwnerClears and not IsKeeper(Owner) then
      begin
        FallDown;
        if not Ball.IsHigh then
          Say(12)
        else
          Inc(Marks[Ord(OwnerSide), MatchPlayers[Owner].SlotOf], 10);
      end;
    end;
  end;

  { 43D2 }
  function StopsForFlag: Boolean;
  begin
    StopsForFlag := False;
    if OffsidePlayer > 0 then
    begin
      RaiseFlag(MatchPlayers[OffsidePlayer].Direction < 0);
      if IsFlagTold = 0 then
        Announce(67);
      IsFlagTold := 1;
    end;
  end;

  { 4416 }
  function DefendsArea: Boolean;
  begin
    DefendsArea := not IsKeeper(Number) and not IsWithOwner and IsInOwnArea(Ball.Place)
      and (IsInTheirArea(Place) or not HasOrder(6));
  end;

begin
  if StopsForFlag or ActWithBall or GoesToBall or Challenges then
    Exit;
  if IsKeeper(Owner) and not Ball.IsMoving then
    TakePosition
  else
  begin
    if not IsInOwnHalf and IsWithOwner and (Abs(Ball.Place.Along) > 20) and (Abs(Ball.Place.Across) > 3) then
    begin
      Target.Along := (Integer(RandomNumber(4)) + 25) * Direction;
      Target.Across := RandomNumber(3) + 0 - RandomNumber(3);
    end
    else if (KickKind = 5) and (Ball.Steps > 0) then
      Target := Ball.Place
    else if (IsInPlay <> 0) and ((Receiver = 0) or (SlotOf = 2) or (Players^[Player].Position = 1))
      and (Ball.IsMoving or not IsWithOwner)
      and (DefendsArea or (Nearest[Ord(SideOf)] = Number) or (NearestBehind[Ord(SideOf)] = Number)) then
      Target := Ball.Place
    else
      MoveFreely;
    StepOffset;
    if Ball.IsMoving then
      ReachBall;
  end;
end;

{ 4613 }
procedure TMatchPlayer.GetUp;
begin
  if IsKeeper(Number) and Ball.IsMoving and (Ball.Steps = 0) then
    Task := 5
  else if Wait > 0 then
    Dec(Wait)
  else
    Task := 5;
  Target := Place;
end;

{ 46D4. When it does not look, the result is what the stack held. }
function HitsFrame: Boolean;

  { 4665 }
  procedure IsFrameHit(Text: Byte);
  begin
    if OneIn(FrameOdds[ShortInt(IsPenalty)]) then
    begin
      if (KickKind = 5) or ((Text = 27) and CoinFlip) then
        Exit;
      Ball.AlongStep := -Ball.AlongStep;
      Ball.AcrossStep := -Ball.AcrossStep;
      Ball.Steps := Max(1, Ball.Steps shr 2);
      Say(Text);
      HitsFrame := True;
      IsPenalty := 0;
    end;
  end;

begin
  if (IsInPlay <> 0) or (IsPenalty <> 0) then
  begin
    HitsFrame := False;
    if IsKeeper(Owner) or (Ball.Steps = 0) then
      Exit;
    if (Abs(Ball.Place.Along) = 37) and (Abs(Ball.Place.Across) <= 1) then
      IsFrameHit(FrameTexts[Ord((Abs(Ball.Place.Across) = 0) or OneIn(4))]);
  end;
end;

{ 47F1 }
procedure TMatchPlayer.ActKeeper;
var
  KeptOwner, Skill, Force: Word;
  Text: Byte;

  { 474B }
  procedure KeepOut(Text: Byte);
  begin
    Owner := Number;
    Say(Text);
    if IsTimeUp = 0 then
      Inc(MatchCounts[Ord(SideOf), 5])
    else
      Owner := KeptOwner;
    IsPenalty := 0;
  end;

  { 4794 }
  procedure SaveBall;
  begin
    if IsTimeUp <> 0 then
      Ball.Steps := 0
    else
      TakeBall;
    KeepOut(29);
    if IsInOwnArea(Place) then
      FallDown
    else
      ClearOut(9);
  end;

begin
  if (IsInPlay <> 0) or (IsPenalty <> 0) then
    if not IsWithOwner then
    begin
      KeptOwner := Owner;
      if not Ball.IsMoving then
      begin
        if not IsInOwnArea(Place) then
          Text := 11
        else if Ball.IsHigh then
          Text := 65
        else
          Text := 13;
        SayOf(Text);
        if (Ball.IsHigh
          and (Integer(RandomNumber(SkillOf(3) * 2)) > Integer(RandomNumber(MatchPlayers[Owner].SkillOf(10)))))
          or (not Ball.IsHigh
          and (Integer(RandomNumber(Byte(Text <> 11) + SkillOf(2)))
          > Integer(RandomNumber(MatchPlayers[Owner].SkillOf(14))))) then
          SaveBall
        else if CommitsFoul then
          if CoinFlip then
            Foul(Number)
          else
            SaveBall
        else
        begin
          if not Ball.IsHigh then
            Say(12);
          FallDown;
        end;
      end
      else
      begin
        if IsPenalty <> 0 then
          Skill := 5
        else
          Skill := SaveSkills[Ord(KickKind in [5..7])];
        if IsPenalty = 0 then
          Force := 0
        else if KickKind = 4 then
          Force := MatchPlayers[Owner].SkillOf(22) shr 1
        else if not OneIn(3) then
          Exit
        else
          Force := MatchPlayers[Owner].SkillOf(21) shr 1;
        if IsInOwnArea(Place) and ((Ball.Steps = 0)
          or (Integer(RandomNumber(SkillOf(Skill))) > Force + Integer(RandomNumber(Ball.WeightedDistance * 4)))) then
        begin
          if (IsTimeUp = 0) and (KickKind in [1..4]) then
            CountOnTarget(Ord(OwnerSide));
          case RandomNumber(4) of
            1:
              begin
                Ball.AlongStep := -Ball.AlongStep;
                Ball.AcrossStep := -Ball.AcrossStep;
                Ball.Steps := Max(1, Ball.Steps shr 2);
                KeepOut(30);
              end;
            2:
              begin
                Ball.AcrossStep := DownUp[CoinFlip];
                Ball.Steps := Max(1, Ball.Steps shr 2);
                KeepOut(31);
              end;
          else
            SaveBall;
          end;
        end;
      end;
    end
    else if IsTimeUp = 0 then
    begin
      TakeBall;
      Say(28);
    end;
end;

{ 4AB1 }
procedure TMatchPlayer.LoseControl;
type
  TSteps = array[1..2] of ShortInt;
var
  Spot: TPlace;
  I: Word;
begin
  Spot := Place;
  for I := 1 to 2 do
    Inc(TSteps(Spot)[I], DownUp[CoinFlip] * (Integer(RandomNumber(TouchSteps[Ord(Ball.IsHigh)])) + 2));
  TakeBall;
  Kick(Word(Spot), 6);
end;

{ 4B14 }
procedure TMatchPlayer.HeadOn;
begin
  TakeBall;
  Say(32);
  FindNearest;
  IsHeader := 1;
  PassTo(Nearest[Ord(OwnerSide)]);
  IsHeader := 0;
end;

{ 4DFF. He is where the moving ball is. }
procedure TMatchPlayer.ReachBall;
var
  IsFast: Boolean;

  { 4BE5 }
  procedure MeetBall;

    { 4B4C }
    function IsShot: Boolean;
    begin
      IsShot := KickKind in [1..4];
    end;

    { 4B6B }
    procedure KnockOn;
    var
      WasHigh, IsOwn: Boolean;
    begin
      WasHigh := Ball.IsHigh;
      IsOwn := IsWithOwner;
      if WasHigh and not IsShot then
        HeadOn
      else
      begin
        LoseControl;
        if WasHigh then
          Say(32)
        else
          Say(KnockTexts[Ord(IsOwn)]);
        Ball.IsHigh := CoinFlip;
      end;
    end;

  begin
    if not IsWithOwner and IsKeeper(Owner) and (Ball.Steps > 0) then
      Exit;
    if (IsInPlay = 0) and (IsPenalty = 0) then
      Exit;
    IsFast := Ball.WeightedDistance > 10;
    if Ball.IsHigh then
    begin
      if not IsFast and Succeeds(10) then
        if IsInOwnArea(Ball.Place) then
          HeadAway
        else if IsInTheirArea(Ball.Place) then
        begin
          if not IsShot then
            HeadAtGoal;
        end
        else
          KnockOn;
    end
    else if IsFast then
    begin
      if Succeeds(7) then
        KnockOn;
    end
    else if CanShoot and ((Succeeds(15) and OneIn(4)) or IsWithOwner) then
    begin
      if not IsShot then
        if IsWithOwner and (Ball.Steps > 0) and (KickKind <> 2) then
          HeadAtGoal
        else
          ShootWith(SnapTexts[Ord(IsWithOwner)]);
    end
    else if (Ball.Steps = 0) or Succeeds(ControlSkills[Ord(IsWithOwner)]) then
    begin
      if IsWithOwner then
        if Owner = Number then
          SayOf(25)
        else
          SayOf(35)
      else
        SayOf(34);
      TakeBall;
    end;
  end;

begin
  if (IsHidden = 0) and (Task <> 13) and IsAtBall then
    if IsKeeper(Number) then
      ActKeeper
    else if (IsTimeUp = 0) and (Receiver = 0) and (Owner <> Number) then
      MeetBall;
end;

{ ---- Goals ---- }

{ 4E5C }
procedure RestartAfterGoal;
begin
  IsInPlay := 0;
  CheckSubstitutes;
  if IsOwnGoal <> 0 then
    Owner := SideStarts[Ord(OwnerSide)] + 10
  else
    Owner := SideStarts[Ord(not OwnerSide)] + 10;
  IsOwnGoal := 0;
  FindOwner;
  GiveTask(1);
end;

{ 4EAA }
procedure TMatchPlayer.Celebrate;
begin
  if IsOwnGoal <> 0 then
    RestartAfterGoal
  else if Number <> Owner then
    if MatchGoals[Ord(OwnerSide)] >= MatchGoals[Ord(not OwnerSide)] then
      Target := MatchPlayers[Owner].Place
    else
      SetTarget
  else if HasArrived or OneIn(16) then
    if Target.Along <> Direction * 5 then
      Target.Along := Direction * 5
    else if Abs(Target.Across) <> 6 then
      Target.Across := DownUp[Target.Across < 0] * 6
    else
      RestartAfterGoal;
end;

{ 4F95 }
procedure SendScorer;
begin
  if IsKeeper(Owner) then
    with MatchPlayers[Owner] do
    begin
      Word(Target) := Turned(Home);
      Owner := RandomNumber(10) + 1 + SideStarts[Ord(OwnerSide)];
      FindOwner;
    end;
  with MatchPlayers[Owner] do
    if IsHidden <> 0 then
      Target := Place
    else if CoinFlip then
    begin
      Target.Along := Direction * (Integer(RandomNumber(25)) + 10);
      Target.Across := DownUp[CoinFlip] * 7;
    end
    else
    begin
      Target.Along := Direction * 36;
      Target.Across := DownUp[CoinFlip] * Integer(RandomNumber(5));
    end;
end;

{ 5083 }
procedure AddGoal(Side: ShortInt; Scorer, At: Word);
var
  Keeper: Word;
  ScorerSide: ShortInt;
begin
  with MatchPlayers[Scorer] do
  begin
    if IsOwnGoal <> 0 then
      Say(39)
    else
    begin
      Say(38);
      if (Competitive <> 0) and (Players^[Player].OwnPosition <> 0) then
      begin
        Inc(PlayerRecords^[Player].CareerGoals);
        Inc(PlayerRecords^[Player].SeasonGoals);
      end;
    end;
    if IsOwnGoal <> 0 then
      ChangeConfidence(-1, True)
    else
      ChangeConfidence(ScorerGains[Players^[Player].Position], True);
    Keeper := Clubs^[MatchClubs[Ord(Side = 0)]].Squad[1];
    with Players^[Keeper], PlayerRecords^[Keeper] do
      if (Competitive <> 0) and (OwnPosition = 0) then
      begin
        Inc(SeasonGoals);
        Inc(CareerGoals);
      end;
    MatchPlayers[SideStarts[Ord(Side = 0)] + 1].ChangeConfidence(-1, CoinFlip);
    ScorerSide := Side;
    if IsOwnGoal <> 0 then
      Side := Ord(Side = 0);
    if GoalsListed[Side] < 11 then
      Inc(GoalsListed[Side]);
    with MatchScorers[Side, GoalsListed[Side]] do
    begin
      Player := Clubs^[MatchClubs[ScorerSide]].Squad[SlotOf];
      Minute := At;
      if (IsPenalty <> 0) or (IsOwnGoal <> 0) then
        Inc(Minute, 128);
    end;
    if IsOwnGoal = 0 then
      CountOnTarget(Side);
  end;
end;

{ 5267 }
procedure CelebrateGoal;
var
  I: Word;
begin
  for I := 1 to 22 do
    with MatchPlayers[I] do
      if IsWithOwner and not IsKeeper(I) then
        Task := 6
      else
        Task := 0;
  SendScorer;
end;

{ 52B6 }
procedure FinishGoal;
var
  I: Word;
  WasOwnGoal: Byte;
begin
  IsInPlay := 1;
  PlayWhistle(4);
  for I := 1 to 22 do
    MatchPlayers[I].Target := MatchPlayers[I].Place;
  WasOwnGoal := IsOwnGoal;
  if IsTimeUp <> 0 then
    Exit;
  CelebrateGoal;
  ChangeTactics(WasOwnGoal = 0);
  for I := 1 to 22 do
    with MatchPlayers[I] do
      if not IsGone then
        if IsOwnGoal = 0 then
          ChangeConfidence(DownUp[IsWithOwner], False)
        else
          ChangeConfidence(DownUp[not IsWithOwner], False);
end;

{ 54E2. The ball is over the line. Nobody scores more than 15, in two legs together neither. }
procedure DecideGoal;
var
  Unused: LongInt;
  IsMiss: Boolean;
  Goals: TNibbles;

  { 537C }
  procedure MissGoal;
  begin
    Ball.Place.Along := DownUp[Ball.Place.Along > 0] * 39;
    if Ball.Place.Across = 0 then
      Say(40)
    else
      Say(41);
    UnreadCount := 20;
    if (OffsidePlayer = 0) or PlaysAdvantage then
      GiveGoalKick(Ord(not OwnerSide), False)
    else
      CallOffside;
  end;

  { 53D7 }
  procedure ScoreGoal;
  var
    Unused: Word;
    Text: Byte;
    Side: ShortInt;
  begin
    LimitByte(Ball.Place.Along, -38, 38);
    LimitByte(Ball.Place.Across, -1, 1);
    if IsOwnGoal <> 0 then
      Side := Ord(not OwnerSide)
    else
      Side := Ord(OwnerSide);
    if IsOwnGoal <> 0 then
      Text := 39
    else
      Text := 38;
    Inc(MatchGoals[Side]);
    ShowScore(VisiblePage);
    with MatchPlayers[SideStarts[Ord(Side = 0)] + 1] do
      if CoinFlip then
        SayOf(36)
      else
        SayOf(37);
    if IsTimeUp <> 0 then
      Say(Text)
    else if (OffsidePlayer = 0) or PlaysAdvantage then
      AddGoal(Ord(MatchPlayers[Owner].SideOf), Owner, Minute)
    else
    begin
      Say(Text);
      Dec(MatchGoals[Side]);
      CallOffside;
      ShowScore(VisiblePage);
      Exit;
    end;
    FinishGoal;
  end;

begin
  IsMiss := (KickKind > 4) or ((MatchGoals[Ord(OwnerSide)] = 15) and (IsTimeUp = 0));
  if not IsMiss and IsSecondLeg(MatchClubs[1], GameState^.Week) then
  begin
    AddLegs(MatchClubs[Ord(OwnerSide)], FirstLegWeek(GameState^.Week), GameState^.Week, Goals);
    IsMiss := (Goals[0] + MatchGoals[Ord(OwnerSide)] = 15) and (IsTimeUp = 0);
  end;
  if IsMiss then
    MissGoal
  else if (IsOwnGoal <> 0) or (IsOnTarget <> 0) or ((KickKind in [3..4])
    and (Integer(RandomNumber(MatchPlayers[Owner].SkillOf(GoalSkills[KickKind]))) > Integer(RandomNumber(32)))) then
    ScoreGoal
  else
    MissGoal;
  IsPenalty := 0;
  IsOnTarget := 0;
end;

{ 55EF }
procedure DecideOwnGoal;
begin
  if IsKeeper(Owner) or not OneIn(3) then
    GiveCorner
  else
  begin
    KickKind := 0;
    IsOwnGoal := 1;
    DecideGoal;
  end;
end;

{ 561E }
procedure TMatchPlayer.TakeStartPlace;
begin
  Target := Home;
  Offset.Along := StartDepths[Players^[Player].Position];
  Inc(Target.Along, Offset.Along);
  Word(Target) := Turned(Target);
  if Number = SideStarts[Ord(OwnerSide)] + 11 then
    Word(Target) := Turned(PartnerPlace);
  if Owner = Number then
    Word(Target) := Turned(KickOffPlace);
  if (IsTimeUp = 0) and HasArrived then
    if Owner = Number then
    begin
      Task := 2;
      Ball.IsMoving := False;
      Say(49);
    end
    else
      Task := 0;
end;

{ 56EE }
procedure TMatchPlayer.KickOff;
begin
  if AllHaveTask(0) then
  begin
    Receiver := 0;
    Kick(Turned(FirstPassPlace), 6);
    GiveTask(5);
    PlayWhistle(2);
  end;
end;

{ 5728 }
procedure TMatchPlayer.WalkOff;
begin
  if (Word(Place) <> Word(BenchPlace)) and (Word(Place) <> Word(OffPitch)) then
    Target := TunnelPlace
  else
    Target := Place;
  if HasArrived then
  begin
    Task := 4;
    Place := BenchPlace;
    Target := Place;
    DrawPlayer;
  end;
end;

{ ---- Set pieces ---- }

{ 577F. 12 when he is not in the eleven. }
function TakerSlot(Side: ShortInt; Kind: Word): Word;
var
  I: Word;
begin
  with Clubs^[MatchClubs[Side]] do
  begin
    I := 1;
    while (I < 12) and (Squad[I] <> SetPieceTakers[Side, Kind]) do
      Inc(I);
    TakerSlot := I;
  end;
end;

{ 57E3 }
procedure GiveSetPiece(Taker: Word; NewTask: Byte);
begin
  Owner := Taker;
  FindOwner;
  Receiver := 0;
  Ball.IsMoving := True;
  Ball.Steps := 0;
  GiveTask(NewTask);
  with MatchPlayers[Owner] do
  begin
    case NewTask of
      10:
        begin
          SpotPlace.Across := 0;
          SpotPlace.Along := Direction * 28;
        end;
      9:
        begin
          SpotPlace.Across := DownUp[Ball.Place.Across > 0] * 8;
          SpotPlace.Along := DownUp[Ball.Place.Along > 0] * 36;
        end;
      11: SpotPlace := Ball.Place;
      8:
        begin
          SpotPlace.Across := DownUp[Ball.Place.Across > 0] * 2;
          SpotPlace.Along := Direction * -33;
        end;
      7:
        begin
          SpotPlace.Across := DownUp[Ball.Place.Across > 0] * 8;
          SpotPlace.Along := Ball.Place.Along;
        end;
    else
      SpotPlace := Place;
    end;
    Target := SpotPlace;
    Ball.Place := SpotPlace;
    Wait := RollDice + 10 + Byte(CanShoot) * 10;
  end;
end;

{ 5902 }
procedure GiveToTaker(Side: ShortInt; Kind: Word; Task: Byte);
var
  Taker: Word;
begin
  if IsManaged(MatchClubs[Side]) then
    SetPieceTakers[Side, Kind] := AskTaker(Side, Kind)
  else
    ChooseTaker(Side, TakerSkills[Kind], Kind);
  Taker := TakerSlot(Side, Kind);
  if Taker < 12 then
    Taker := SideStarts[Side] + Taker
  else
    Taker := Nearest[Side];
  GiveSetPiece(Taker, Task);
end;

{ 5996 }
procedure SayAndCount(Row: ShortInt; Text: Byte);
begin
  Say(Text);
  Inc(MatchCounts[Ord(OwnerSide), Row]);
end;

{ 59B7 }
procedure GiveThrowIn;
begin
  if IsTimeUp = 0 then
  begin
    OffsidePlayer := 0;
    CheckSubstitutes;
    GiveSetPiece(Nearest[Ord(not OwnerSide)], 7);
    Say(43);
    RaiseFlag(MatchPlayers[Owner].Direction > 0);
  end;
end;

{ 5A06 }
procedure GiveCorner;
begin
  if IsTimeUp = 0 then
  begin
    OffsidePlayer := 0;
    CheckSubstitutes;
    GiveToTaker(Ord(not OwnerSide), 2, 9);
    ThrowInTaker := Owner;
    SayAndCount(0, 45);
    RaiseFlag(MatchPlayers[Owner].Direction > 0);
  end;
end;

{ 5A56 }
procedure GivePenalty;
begin
  OffsidePlayer := 0;
  PlayWhistle(2);
  CheckSubstitutes;
  GiveToTaker(Ord(OwnerSide), 3, 10);
  SayAndCount(2, 57);
  IsPenalty := 1;
end;

{ 5A81 }
procedure GiveGoalKick(Side: ShortInt; IsFreeKick: Boolean);
begin
  if IsTimeUp = 0 then
  begin
    OffsidePlayer := 0;
    CheckSubstitutes;
    GiveToTaker(Side, 5, 8);
    if IsFreeKick then
      SayAndCount(1, 58)
    else
      Say(56);
  end;
end;

{ 5AB6 }
procedure GiveFreeKick(Side: ShortInt);
begin
  OffsidePlayer := 0;
  CheckSubstitutes;
  if (Ball.Place.Along * MatchPlayers[SideStarts[Side] + 1].Direction >= 18) and (Abs(Ball.Place.Across) <= 4) then
    GiveToTaker(Side, 4, 11)
  else
    GiveSetPiece(Nearest[Side], 11);
  SayAndCount(1, 58);
end;

{ 5B21 }
procedure FreeKickForOwner;
begin
  if MatchPlayers[Owner].IsInGoalmouth(Ball.Place) then
    GiveGoalKick(Ord(OwnerSide), True)
  else
    GiveFreeKick(Ord(OwnerSide));
end;

{ 5BC2 }
procedure TMatchPlayer.ActAtThrowIn;

  { 5B52 }
  procedure TakeThrowIn;
  begin
    if HasArrived then
      if IsReady <> 0 then
      begin
        ThrowTo(Nearest[Ord(SideOf)]);
        GiveTask(5);
      end
      else if Wait > 0 then
        Dec(Wait)
      else
      begin
        Ball.IsMoving := False;
        Say(42);
        IsReady := 1;
        LowerFlag;
      end;
  end;

begin
  if Number = Owner then
    TakeThrowIn
  else if Nearest[Ord(SideOf)] = Number then
  begin
    Target.Across := Ball.Place.Across div 2 + Byte(CoinFlip) - Byte(CoinFlip);
    Target.Along := Ball.Place.Along + Integer(RandomNumber(4)) * Direction;
  end
  else
    TakePosition;
end;

{ 5CA1 }
procedure TMatchPlayer.ActAtCorner;

  { 5C48 }
  procedure TakeCorner;
  begin
    if HasArrived then
      if IsReady <> 0 then
      begin
        Cross;
        GiveTask(5);
      end
      else if Wait > 0 then
        Dec(Wait)
      else
      begin
        Ball.IsMoving := False;
        Say(44);
        IsReady := 1;
        LowerFlag;
      end;
  end;

begin
  if Number = Owner then
    TakeCorner
  else
    TakePosition;
end;

{ 5DA3 }
procedure TMatchPlayer.ActAtGoalKick;

  { 5CC4 }
  function IsAreaClear: Boolean;
  var
    I: Word;
    IsClear: Boolean;
  begin
    IsClear := True;
    for I := 1 to 22 do
      if not IsKeeper(I) and (Owner <> I) and MatchPlayers[Owner].IsInOwnArea(MatchPlayers[I].Place) then
        IsClear := False;
    IsAreaClear := IsClear;
  end;

  { 5D1F }
  procedure TakeGoalKick;
  begin
    if HasArrived then
      if Word(Place) = Word(SpotPlace) then
      begin
        if IsReady <> 0 then
        begin
          KickLong;
          GiveTask(5);
        end
        else if IsAreaClear then
        begin
          Target.Along := Direction * -37;
          Say(46);
          IsReady := 1;
        end;
      end
      else
      begin
        Receiver := Number;
        Target := SpotPlace;
      end;
  end;

begin
  if Number = Owner then
    TakeGoalKick
  else if IsKeeper(Number) then
    SetTarget
  else if MatchPlayers[Owner].IsInOwnArea(Place) then
    Word(Target) := 0
  else
    TakePosition;
end;

{ 5EB3 }
procedure TMatchPlayer.ActAtPenalty;

  { 5E09 }
  procedure TakePenaltyKick;
  begin
    if HasArrived then
      if Word(Place) = Word(SpotPlace) then
      begin
        if IsReady <> 0 then
        begin
          Shoot(17, 3);
          GiveTask(5);
        end
        else if AllHaveTask(0) then
        begin
          Target.Along := Direction * 24;
          if IsTimeUp <> 0 then
            Say(60)
          else
            Say(47);
          IsReady := 1;
        end;
      end
      else
      begin
        WaitTicks(GameState^.MatchDelay * 4);
        Receiver := Number;
        Target := SpotPlace;
      end;
  end;

begin
  if Number = Owner then
    TakePenaltyKick
  else
  begin
    if IsTimeUp = 0 then
      if IsKeeper(Number) then
        Word(Target) := Turned(KeeperPlace)
      else
      begin
        Target := CornerPlaces[Ord(IsWithOwner), SlotOf];
        Target.Along := Target.Along * MatchPlayers[Owner].Direction;
      end
    else if not IsWithOwner and IsKeeper(Number) then
      Word(Target) := Turned(KeeperPlace)
    else
      Target := CirclePlaces[Number];
    if HasArrived then
      Task := 0;
  end;
end;

{ 60CA }
procedure TMatchPlayer.ActAtFreeKick;
var
  Spot, Way: TPlace;                 { of the wall }

  { 5FAB }
  procedure TakeFreeKick;
  var
    Kept: Word;
  begin
    if HasArrived then
      if IsReady <> 0 then
      begin
        if Abs(MatchPlayers[SideStarts[Ord(not OwnerSide)] + 1].Place.Along) <> 37 then
          Exit;
        Kept := Players^[Player].Position;
        Players^[Player].Position := 1;
        if CoinFlip and CanShoot then
        begin
          Players^[Player].Position := Kept;
          Shoot(17, 4);
        end
        else
        begin
          Players^[Player].Position := Kept;
          Pass;
        end;
        GiveTask(5);
      end
      else if Wait > 0 then
        Dec(Wait)
      else
      begin
        Ball.IsMoving := False;
        Say(48);
        IsReady := 1;
      end;
  end;

begin
  if Number = Owner then
    TakeFreeKick
  else if not IsWithOwner and (SpotPlace.Along * MatchPlayers[Owner].Direction > 0)
    and (Abs(SpotPlace.Along) - Abs(SpotPlace.Across) > 10) and (SlotOf in [7..11]) then
  begin
    if Abs(SpotPlace.Along) < 26 then
    begin
      if SpotPlace.Across > 0 then
        Way.Across := 1
      else
        Way.Across := -1;
      if Abs(SpotPlace.Across) > 4 then
        Way.Along := MatchPlayers[Owner].Direction
      else
        Way.Along := 0;
      Spot.Across := SpotPlace.Across div 2 - Way.Across * 2;
      Spot.Along := SpotPlace.Along + MatchPlayers[Owner].Direction * 5 - Way.Along * 2;
    end
    else
    begin
      Way.Across := 0;
      Way.Along := 1;
      Spot.Across := SpotPlace.Across + DownUp[SpotPlace.Across < 0] * 3;
      Spot.Along := ((Abs(SpotPlace.Along) + -26) div 2 + 28) * DownUp[SpotPlace.Along < 0];
    end;
    Target.Along := Spot.Along + Way.Along * (SlotOf - 7);
    Target.Across := Spot.Across + Way.Across * (SlotOf - 7);
    if HasArrived then
      Task := 0;
  end
  else
  begin
    TakePosition;
    if not IsWithOwner then
    begin
      while Abs(Target.Along) - Abs(SpotPlace.Along) < 4 do
        Inc(Target.Along, MatchPlayers[Owner].Direction);
      if Target.Across = SpotPlace.Across then
        Inc(Target.Across, DownUp[CoinFlip]);
    end;
  end;
end;

{ ---- Off the pitch ---- }

{ 6305. He walks off, while everybody else stands. }
procedure LeaveField(Leaver: Word);
var
  I: Word;
  WasInPlay, WasStopped: Byte;
begin
  with MatchPlayers[Leaver] do
  begin
    if Word(Place) <> Word(OffPitch) then
    begin
      Ball.IsMoving := True;
      Task := 12;
      Opponent := 0;
      Target := TunnelPlace;
      WasInPlay := IsInPlay;
      IsInPlay := 0;
      WasStopped := IsStopped;
      IsStopped := 0;
      if IsHidden = 0 then
        repeat
          ActPlayer;
          for I := 1 to 22 do
          begin
            WaitForStep;
            WaitTicks(GameState^.MatchDelay);
            if KeyPressed then
              ReadKey;
            MatchPlayers[I].DrawPlayer;
          end;
        until HasArrived or (IsHidden <> 0);
      IsStopped := WasStopped;
      IsInPlay := WasInPlay;
      Place := OffPitch;
      if IsHidden = 0 then
        DrawPlayer;
      Task := 0;
    end;
  end;
end;

{ 63E3 }
procedure TMatchPlayer.Book;
begin
  with PlayerRecords^[Player] do
  begin
    SayOfReceiver(50);
    SignalFlag.PlaceMarker($0EFE, Referee.Place);
    WaitTicks(GameState^.MatchDelay * 40);
    SignalFlag.HideMarker;
    SetBit(5, Flags);
    Inc(MatchCounts[Ord(SideOf), 7]);
    if InjuryTime < 5 then
      Inc(InjuryTime);
    if not IsManaged(Players^[Player].Club) then
      GiveSafeOrders(Player);
  end;
end;

{ 6489. No more than three of a side go, and a computer's side keeps eleven. }
function CanLosePlayer(Side: ShortInt): Boolean;
var
  I, Count: Word;
begin
    if IsManaged(MatchClubs[Side]) then
      CanLosePlayer := MatchCounts[Side, 9] + MatchCounts[Side, 8] < 3
    else
    begin
      Count := 0;
      for I := 1 to 20 do
        with Clubs^[MatchClubs[Side]] do
          if not CannotPlay(Squad[I]) then
            Inc(Count);
      CanLosePlayer := (Count > 11) and (MatchCounts[Side, 9] + MatchCounts[Side, 8] < 3);
    end;
end;

{ 6549 }
procedure MarkSentOff(Side: ShortInt; Player: Word);
begin
  with PlayerRecords^[Player] do
  begin
    SetBit(6, Flags);
    ClearBit(5, Flags);
    Inc(MatchCounts[Side, 8]);
  end;
end;

{ 6589 }
procedure TMatchPlayer.SendOff;
var
  I: Word;
begin
  with PlayerRecords^[Player] do
  if CanLosePlayer(Ord(SideOf)) then
  begin
    SayOfReceiver(51);
    SignalFlag.PlaceMarker($0CFE, Referee.Place);
    MarkSentOff(Ord(SideOf), Player);
    LeaveField(Number);
    if InjuryTime < 5 then
      Inc(InjuryTime);
    SignalFlag.HideMarker;
    ChangeConfidence(-2, True);
    for I := 1 to 11 do
      with MatchPlayers[SideStarts[Ord(not SideOf)] + I] do
        if not IsGone then
          ChangeConfidence(2, False);
    with Players^[Player] do
      if not IsManaged(Club) then
      begin
        FillGap(Clubs^[Club].Squad, Number);
        for I := 1 to 11 do
          with MatchPlayers[SideStarts[Ord(SideOf)] + I] do
            if not IsGone and (Players^[Player].Position <> Players^[Player].OwnPosition)
              and (Players^[Player].Position = Position) then
            begin
              Substitute(Clubs^[Club].Squad, SideStarts[Ord(SideOf)] + I, Ord(SideOf), True);
              Break;
            end;
        for I := 12 to 20 do
          with Players^[Clubs^[Club].Squad[I]] do
            if (Position = 0) and (OwnPosition <> 0) then
              Position := OwnPosition;
      end
      else if Position = 0 then
        IsSubstitutionAsked := 1;
  end;
end;

{ 67D0 }
procedure TMatchPlayer.ChangeConfidence(Change: Integer; Keep: Boolean);
begin
  with PlayerRecords^[Player] do
  begin
    Change := Confidence + Change;
    LimitInteger(Change, 1, 255);
    Confidence := Change;
    if Keep then
      KeptConfidence[Ord(SideOf), SlotOf] := Min(Confidence, 32);
  end;
end;

{ 6849 }
procedure TMatchPlayer.InjureNumber;
begin
  if IsGone or not CanLosePlayer(Ord(SideOf)) then
    Exit;
  SayOf(52);
  Injure(Player);
  LeaveField(Number);
  ChangeConfidence(-2, True);
  if InjuryTime < 5 then
    Inc(InjuryTime);
  Inc(MatchCounts[Ord(SideOf), 9]);
  with Players^[Player] do
    if not IsManaged(Club) then
      Substitute(Clubs^[Club].Squad, Number, Ord(SideOf), True)
    else if (Position = 0) or (SubstitutesLeft[Ord(SideOf)] > 0) then
      IsSubstitutionAsked := 1;
end;

{ ---- Fouls, the flag and substitutes ---- }

{ 6935 }
procedure StopForFoul(IsNear: Boolean);
var
  I: Word;
begin
  IsInPlay := 0;
  PlayWhistle(4);
  for I := 1 to 10 do
  begin
    MatchPlayers[Owner].DrawPlayer;
    WaitTicks(GameState^.MatchDelay * 4);
    MatchPlayers[Receiver].DrawPlayer;
    WaitTicks(GameState^.MatchDelay * 4);
    Referee.MoveReferee(IsNear);
  end;
  LowerFlag;
  ThrowInTaker := 0;
end;

{ 69B8 }
procedure PunishFoul;
begin
  with MatchPlayers[Receiver] do
  begin
    if RollDice < 4 then
      if BitSet(5, PlayerRecords^[Player].Flags) then
        SendOff
      else
        Book
    else if OneIn(32) then
      SendOff;
    if RollDice = 1 then
      if Hardness(MatchPlayers[Owner].Player) > Hardness(MatchPlayers[Receiver].Player) then
        MatchPlayers[Receiver].InjureNumber
      else
        MatchPlayers[Owner].InjureNumber;
  end;
end;

{ 6A7A }
procedure TellSubstitution(IsUnable: Boolean; Side: ShortInt);
var
  Kept: array[1..80] of Word;
begin
  MoveBytes(VisiblePage^[25], Kept, SizeOf(Kept));
  if not IsUnable then
    DrawScreen(SubstitutionChanceLine, WorkPage)
  else
  begin
    DrawScreen(NoGoalkeeperLine, WorkPage);
    DrawClubName(MatchClubs[Side], 25, 1);
  end;
  MoveBytes(WorkPage^[25], VisiblePage^[25], SizeOf(Kept));
  WaitSeconds(MessageSeconds[Ord(IsUnable)]);
  if KeyPressed then
    ReadKey
  else
    Byte(KeyCopy) := 1;
  MoveBytes(Kept, VisiblePage^[25], SizeOf(Kept));
end;

{ 6B2F }
procedure CheckSubstitutes;
var
  Side: ShortInt;
  I: Word;
  IsUnable: Boolean;
begin
  for Side := 0 to 1 do
    if IsManaged(MatchClubs[Side]) then
    begin
      IsUnable := CannotPlay(MatchPlayers[SideStarts[Side] + 1].Player);
      if (IsSubstitutionAsked <> 0) and (IsUnable or ((MinutesLeft + InjuryTime > 0) and (ReplacementsLeft(Side) > 0))) then
      begin
        if ReplacementsLeft(Side) > 0 then
          IsStopped := 1;
        SpeakerOff;
        TellSubstitution(IsUnable, Side);
        if (Byte(KeyCopy) <> 1) or IsUnable then
          ShowMatchDialog(True);
        IsStopped := 0;
      end;
    end
    else if ReplacementsLeft(Side) > 0 then
      for I := 11 downto 1 do
        with MatchPlayers[SideStarts[Side] + I], PlayerRecords^[Player] do
          if not BitSet(6, Flags) and (Energy > 0) and (MinutesLeft > 1) and (I > 1) and (MinutesLeft < 35)
            and (Marks[Side, I] < 90 - MinutesLeft) then
          begin
            Substitute(Clubs^[MatchClubs[Side]].Squad, Number, Side, False);
            if SubstitutesLeft[Side] = 0 then
              I := 1;
          end;
end;

{ 6CCE. By him; the owner of the ball is the victim. }
procedure Foul(Fouler: Word);
var
  IsInOwnArea_: Boolean;
begin
  Receiver := Fouler;
  with MatchPlayers[Receiver] do
  begin
    if IsInOwnArea(Place) and CoinFlip then
      Exit;
    Say(55);
    SayOfReceiver(53);
    StopForFoul(True);
    Inc(MatchCounts[Ord(Receiver < 12), 6]);
    IsInOwnArea_ := MatchPlayers[Receiver].IsInOwnArea(Ball.Place);
    PunishFoul;
    if IsInOwnArea_ then
    begin
      if not IsManaged(Players^[MatchPlayers[Receiver].Player].Club) then
        GiveSafeOrders(MatchPlayers[Receiver].Player);
      GivePenalty;
    end
    else
      FreeKickForOwner;
  end;
end;

{ 6D83. The side of the offside player no longer has the ball. }
function PlaysAdvantage: Boolean;
begin
  PlaysAdvantage := False;
  if (OffsidePlayer <> 0) and (MatchPlayers[OffsidePlayer].SideOf <> OwnerSide) then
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
  RaiseFlag(MatchPlayers[Receiver].Direction < 0);
  StopForFoul(False);
  Ball.Place := OffsidePlace;
  Owner := Receiver + DownUp[Receiver < 12] * 11;
  FindNearest;
  FreeKickForOwner;
end;

{ ---- One step ---- }

{ 6E28. The ball goes with him, one step ahead. }
procedure TMatchPlayer.DrawPlayer;
begin
  SetCell;
  if (Word(Shown) <> Word(OffPitch)) and (Word(Shown) <> Word(Place)) then
    MatchView^[Shown.Across, Shown.Along] := PitchView^[Shown.Across, Shown.Along];
  Shown := Place;
  if Word(Place) <> Word(OffPitch) then
    Word(MatchView^[Place.Across, Place.Along]) := Cell + Byte((TCell(Cell).Shape = 1) and (Owner = Number));
  if HasBall then
  begin
    Ball.Place := Place;
    if not IsKeeper(Number) or not IsInOwnArea(Place) then
    begin
      case Step of
        1, 2, 5: Inc(Ball.Place.Along, Direction);
        3: Dec(Ball.Place.Along);
        4: Inc(Ball.Place.Along);
      end;
      if Ball.Place.Along = 38 then
        Ball.Place.Along := 36;
      if Ball.Place.Along = -38 then
        Ball.Place.Along := -36;
    end;
    Ball.MoveBall;
  end;
end;

{ 6F6E }
procedure TMatchPlayer.TakeBall;
begin
  Owner := Number;
  Ball.Steps := 0;
  Receiver := 0;
  Ball.IsMoving := False;
  Ball.IsHigh := False;
  KickKind := 0;
end;

{ 72BB }
procedure TMatchPlayer.ActPlayer;
var
  WasHigh: Boolean;

  { 70D5 }
  procedure StepPlayer;
  var
    Way: TPlace;

    { 6F98. Only the owner, the receiver and a keeper may step on another player. }
    function TryStep: Boolean;
    begin
      Place := Shown;
      case Step of
        1: Dec(Place.Across);
        2: Inc(Place.Across);
        3: Dec(Place.Along);
        4: Inc(Place.Along);
      end;
      TryStep := (Step = 5) or (Within37x8(Place) and ((IsInPlay = 0) or (Number = Receiver) or (Number = Owner)
        or (Players^[Player].Position = 0) or (MatchView^[Place.Across, Place.Along].Colour = 5)
        or not (Chr(MatchView^[Place.Across, Place.Along].Shape) in FigureCells)));
    end;

  begin
    if (not Ball.IsMoving or (Ball.Place.Along * Direction <= Place.Along * Direction)) and (Number <> Owner)
      and (Number <> Receiver) and ((Target.Along > 0) = (Direction > 0))
      and (Abs(Target.Along) >= Abs(Linesmen[Ord(not SideOf)].Place.Along)) and (Task in [5, 7..8, 11]) then
      Target.Along := Linesmen[Ord(not SideOf)].Place.Along - Direction;       { he stays onside }
    Way := Target;
    Dec(Way.Across, Place.Across);
    Dec(Way.Along, Place.Along);
    if HasArrived then
      Step := 5
    else if CoinFlip then
      if Abs(Way.Across) > 0 then
        Step := Byte(Way.Across > 0) + 1
      else
        Step := Byte(Way.Along > 0) + 3
    else if Abs(Way.Along) > 0 then
      Step := Byte(Way.Along > 0) + 3
    else
      Step := Byte(Way.Across > 0) + 1;
    while not TryStep do
      Step := RandomNumber(5);
  end;

begin
  with PlayerRecords^[Player] do
  begin
    case Task of
      5: Play;
      13: GetUp;
      1: TakeStartPlace;
      2: KickOff;
      3: WalkOff;
      6: Celebrate;
      7: ActAtThrowIn;
      8: ActAtGoalKick;
      9: ActAtCorner;
      10: ActAtPenalty;
      11: ActAtFreeKick;
    end;
    StepPlayer;
    Inc(Steps, Byte(Step < 5));
    if Ball.IsMoving and (Number = Receiver) and IsAtBall and (Task <> 12) then
    begin
      WasHigh := Ball.IsHigh;
      if (Owner <> Receiver) and not Ball.IsHigh then
        SayOfReceiver(25);
      TakeBall;
      Ball.IsHigh := WasHigh;
    end;
    DrawPlayer;
    if (IsInPlay <> 0) and (MinuteLength * 5 < Steps) then
    begin
      if Energy > 1 then
        Dec(Energy);
      Steps := 0;
    end;
  end;
end;

{ 7423. One step; over the line the game stops. }
procedure TBall.FlyBall;
var
  Spot: TPlace;
  Unused: Word;
begin
  Spot := Place;
  Inc(Spot.Across, AcrossStep);
  Inc(Spot.Along, AlongStep);
  if Steps > 0 then
    Dec(Steps);
  IsHigh := IsHigh and (WeightedDistance > 2);
  if Within39x9(Spot) then
    Place := Spot;
  MoveBall;
  if not Within37x8(Place) then
  begin
    PlayWhistle(2);
    if (OffsidePlayer > 0) and ((Abs(Place.Across) > 1) or (Place.Along * MatchPlayers[Owner].Direction < 0))
      and not PlaysAdvantage then
    begin
      CallOffside;
      Exit;
    end;
    Receiver := 0;
    ThrowInTaker := 0;
    IsInPlay := 0;
    if Abs(Place.Across) <= 1 then
      if Place.Along * MatchPlayers[Owner].Direction < 0 then
        DecideOwnGoal
      else
        DecideGoal
    else if Abs(Place.Along) < 38 then
      GiveThrowIn
    else if Place.Along * MatchPlayers[Owner].Direction < 0 then
      GiveCorner
    else
      GiveGoalKick(Ord(not OwnerSide), False);
    Steps := 0;
    KickKind := 0;
  end;
end;

{ ---- The officials ---- }

{ 75E5 }
procedure PlaceOfficials;

  { 759A }
  procedure PlaceLinesmen(Side: ShortInt);
  begin
    with Linesmen[Side] do
    begin
      Place.Across := MatchPlayers[SideStarts[Side] + 1].Direction * 8;
      Place.Along := 0;
      Shown := Place;
    end;
  end;

begin
  PlaceLinesmen(1);
  PlaceLinesmen(0);
  Referee.Place.Along := 0;
  Referee.Place.Across := 1;
  Referee.Shown := Referee.Place;
  Referee.Target := Referee.Place;
end;

{ 760C. Each keeps level with the last man but the keeper of a side. }
procedure MoveLinesmen;
var
  Side: ShortInt;
  I, Way: Integer;
begin
  for Side := 0 to 1 do
    with Linesmen[Side] do
    begin
      Place.Along := 0;
      Way := MatchPlayers[SideStarts[Side] + 1].Direction;
      for I := SideStarts[Side] + 2 to SideStarts[Side] + 11 do
        if MatchPlayers[I].Place.Along * Way < Place.Along then
          Place.Along := MatchPlayers[I].Place.Along * Way;
      Place.Along := Place.Along * Way;
      MoveMarker;
      if ((Ball.Place.Along > 0) = (Place.Along > 0)) and (IsFlagUp <> 0) and (Place.Along <> 0) then
        SignalFlag.PlaceMarker(SignalFlag.Cell, Place);
    end;
end;

{ 770E }
procedure TReferee.MoveReferee(IsNear: Boolean);
begin
  if IsNear then
  begin
    Target.Along := Ball.Place.Along;
    Target.Across := Ball.Place.Across + 1;
    Inc(Place.Along, DownUp[Target.Along > Place.Along]);
    Inc(Place.Across, DownUp[Target.Across > Place.Across]);
    SetOfficialCells;
    MoveMarker;
    Word(MatchView^[Place.Across, Place.Along]) := Cell;
  end
  else
  begin
    if Ball.Place.Along > 0 then
      Target.Along := Min(Ball.Place.Along + 1, Integer(RandomNumber(2)) + 30)
    else
      Target.Along := Max(Ball.Place.Along - 1, -30 - Integer(RandomNumber(2)));
    Target.Across := Target.Along div 4 + 1;
    LimitByte(Target.Across, -5, 5);
    if Word(Target) <> Word(Shown) then
    begin
      if Target.Along <> Place.Along then
        Inc(Place.Along, DownUp[Target.Along > Place.Along]);
      if Target.Across <> Place.Across then
        Inc(Place.Across, DownUp[Target.Across > Place.Across]);
      if Chr(PitchView^[Place.Across, Place.Along].Shape) in FigureCells then
        Place := Shown;
    end;
    SetOfficialCells;
    MoveMarker;
  end;
end;

{ ---- Rounds, periods and halves ---- }

{ 78B7 }
procedure ReadMatchKeys;
var
  Unused: Word;
begin
  if GameState^.MatchDelay = 0 then
    DrawTextIn(14, 'turbo', 25, 23, VisiblePage)
  else
    DrawTextIn(14, NumberString(30 - GameState^.MatchDelay) + '    ', 25, 23, VisiblePage);
  if KeyPressed then
    with GameState^ do
    begin
      SpeakerOff;
      ReadKey;
      case Ord(UpCase(Chr(KeyCode))) of
        32: BrowseCommentary;
        7:
          if MatchDelay < 30 then
            Inc(MatchDelay);
        8:
          if MatchDelay > 0 then
            Dec(MatchDelay);
        5, 6:
          begin
            StepAround(LabelStyle^, 0, 4, DownUp[KeyCode = 6]);
            SetCells;
          end;
        2, 1: ShowMatchDialog(True);
        209: ToggleSound;
        82: AskResult;
        210:
          begin
            StopTimer;
            Halt;
          end;
      end;
    end
  else if IsResultAsked <> 0 then
    AskResult;
  if IsHidden <> 0 then
    SpeakerOff;
end;

{ 79ED }
procedure WaitForStep;
begin
  WaitTicks(GameState^.MatchDelay);
end;

{ 7A02. Everybody has a turn; a fast ball moves before most of them. }
procedure PlayRound;
var
  I, J: Word;
begin
  for I := 1 to 22 do
  begin
    if Ball.IsMoving and (BallTurns[Ord(Ball.IsHigh and not (KickKind in [1..4])), I] <= Ball.Steps) then
    begin
      if Ball.Place.Along <> 0 then
        Inc(Territory[Ord(DownUp[Ball.Place.Along > 0] = MatchPlayers[1].Direction)]);
      Ball.FlyBall;
      FindNearest;
      with MatchPlayers[SideStarts[Ord(not OwnerSide)] + 1] do
        if (KickKind in [1..4]) and not IsAtBall
          and ((Place.Across <> Ball.Place.Across) or IsInGoalmouth(Ball.Place)) then
          ActPlayer;
      if not HitsFrame then
        for J := 1 to 22 do
          if Ball.IsMoving then
            MatchPlayers[J].ReachBall;
    end;
    with MatchPlayers[TurnOrder[I]] do
      if not IsGone then
        ActPlayer;
    if TurnOrder[I] = Owner then
      FindNearest;
    WaitForStep;
    Ball.MoveBall;
    ReadMatchKeys;
    if IsHidden <> 0 then
      Exit;
  end;
  if UnreadCount > 0 then
    Dec(UnreadCount, 2);
end;

{ 7C3F }
procedure PlayPeriod;
var
  I: ShortInt;
  Unused, Unused2: Word;

  { 7B7B. A minute has MinuteLength rounds with the ball in play. }
  function EndsPeriod: Boolean;
  var
    Unused, Unused2: Word;
  begin
    EndsPeriod := False;
    if IsInPlay <> 0 then
      if MinuteRounds > 0 then
        Dec(MinuteRounds)
      else
      begin
        IsTimeUp := Ord(MinutesLeft + InjuryTime = 0);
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
        if (MinutesLeft = PeriodEnd) or (IsTimeUp <> 0) then
        begin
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
      end;
  end;

begin
  IsStopped := 0;
  OffsidePlayer := 0;
  CheckSubstitutes;
  FindOwner;
  if IsHidden = 0 then
  begin
    GiveTask(1);
    PlaceOfficials;
  end;
  Ball.IsMoving := False;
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
        Referee.MoveReferee(False);
      end;
    end;
  until EndsPeriod;
  if IsHidden = 0 then
  begin
    for I := 0 to 1 do
      Linesmen[I].HideMarker;
    Referee.HideMarker;
  end;
  IsInPlay := 0;
  SpeakerOff;
end;

{ 7CD4 }
procedure CelebrateWin;
var
  I: Word;
begin
  GiveSetPiece(SideStarts[Ord(MatchGoals[1] > MatchGoals[0])] + (RandomNumber(10) + 1), 3);
  IsInPlay := 1;
  for I := 1 to 22 do
    with MatchPlayers[I] do
      if IsWithOwner then
        Task := 6;
  SendScorer;
  if IsHidden = 0 then
    repeat
      PlayRound;
    until AllHaveTask(1);
  SpeakerOff;
end;

{ 7D53 }
procedure LeaveThePitch;
begin
  IsInPlay := 0;
  if IsHidden = 0 then
    GiveTask(3);
  Ball.IsMoving := False;
  if IsHidden = 0 then
    repeat
      PlayRound;
    until AllHaveTask(4);
  SpeakerOff;
end;

{ 7D86 }
procedure PlayFirstHalf;
begin
  Owner := SideStarts[FirstSide] + 10;
  with Clubs^[MatchClubs[Ord(OwnerSide)]] do
    Comment(Ord(OwnerSide), TakerSlot(Ord(OwnerSide), 1), 0, 59);
  PlayPeriod;
  Word(HalfTimeGoals) := Word(MatchGoals);
end;

{ 7DD3 }
procedure PlaySecondHalf;
var
  I: Word;
begin
  for I := 1 to 22 do
    with MatchPlayers[I], PlayerRecords^[Player] do
      if Energy in [1..30] then
        Inc(Energy, 2);
  IsStopped := 1;
  KeptScreen^ := VisiblePage^;
  ShowMatchStatistics(True, False);
  VisiblePage^ := KeptScreen^;
  if HasManager <> 0 then
    ShowMatchDialog(False);
  Owner := SideStarts[Ord(FirstSide = 0)] + 10;
  UnreadCount := 80;
  PlayPeriod;
end;

{ 7E73 }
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
  Owner := SideStarts[Ord(FirstSide = 0)] + 10;
  PlayPeriod;
end;

{ 8434. Five penalties each, then one each. }
procedure ShootOut;
var
  Turn: Word;
  Order: array[0..1] of string[11];  { numbers of the players }
  Left, Next: array[0..1] of Byte;
  Side: ShortInt;
  KeptDelay: Word;

  { 7EF0 }
  procedure AskTakers;
  var
    I, Able: Word;
    Line, KeptPlayerView: Byte;
  begin
    with Clubs^[MatchClubs[Side]] do
    begin
      KeptView^ := MatchView^;
      KeptPlayerView := OtherPlayerView;
      OtherPlayerView := 1;
      Line := 1;
      Able := 11;
      for I := 1 to 11 do
        if CannotPlay(Squad[I]) then
          Dec(Able);
      DrawScreen(PenaltyOrderLine, WorkPage);
      DrawTextIn(ClubColour(MatchClubs[Side]), ClubNames^[MatchClubs[Side]], 25, 1, WorkPage);
      repeat
        DrawScreen(PenaltyTakersScreen, WorkPage);
        DrawPlayerPanel(Squad[Line]);
        for I := 1 to 11 do
          if Pos(Chr(SideStarts[Side] + I), Order[Side]) = 0 then
            DrawListedPlayer(Squad[I], I + 1, 60);
        Highlight(Line + 1, 59, 14);
        for I := 1 to Length(Order[Side]) do
          with MatchPlayers[Ord(Order[Side][I])] do
            DrawListedPlayer(Player, I + 13, 60);
        VisiblePage^ := WorkPage^;
        ReadKey;
        StepByteRound(Line, 11);
        while (Pos(Chr(Line + SideStarts[Side]), Order[Side]) > 0) or CannotPlay(Squad[Line]) do
          StepAround(Line, 1, 11, DownUp[KeyCode = 6]);
        if KeyCode = 2 then
        begin
          Order[Side] := Order[Side] + Chr(Line + SideStarts[Side]);
          PutKey(6);
        end
        else if KeyCode = 13 then
          OtherPlayerView := Ord(OtherPlayerView = 0)
        else if KeyCode = 1 then
          if Length(Order[Side]) > 0 then
            Dec(Order[Side][0]);
      until Length(Order[Side]) = Able;
      MatchView^ := KeptView^;
      OtherPlayerView := KeptPlayerView;
      while KeyPressed do
        ReadKey;
      KeyCode := 0;
    end;
  end;

  { 8256. The best first. The length of the string stays 0. }
  procedure ChooseTakersInOrder;
  var
    I, J: Word;
  begin
    for I := 1 to 11 do
      Order[Side][I] := Chr(SideStarts[Side] + I);
    for J := 1 to 10 do
      for I := J + 1 to 11 do
        if MatchPlayers[Ord(Order[Side][I])].SkillOf(21) > MatchPlayers[Ord(Order[Side][J])].SkillOf(21) then
          SwapBytes(Order[Side][I], Order[Side][J], 1);
  end;

  { 8354 }
  procedure TakePenalty;
  var
    Unused: Word;
  begin
    DrawClock(Turn, SideColours[Side]);
    PeriodEnd := -Byte(Side);
    GiveSetPiece(Ord(Order[Side][Next[Side]]), 10);
    repeat
      StepAround(Next[Side], 1, 11, 1);
    until not MatchPlayers[Ord(Order[Side][Next[Side]])].IsGone;
    IsPenalty := 1;
    IsInPlay := 0;
    repeat
      PlayRound;
    until IsPenalty = 0;
    GiveTask(0);
    repeat
      PlayRound;
    until Ball.Steps = 0;
  end;

begin
  with GameState^ do
  begin
    KeptDelay := MatchDelay;
    if MatchDelay < 30 then
      Inc(MatchDelay);
    if MatchDelay < 2 then
      MatchDelay := 2;
    GiveTask(0);
    Announce(61);
    if HasManager <> 0 then
      ShowMessage('penalty shoot out');
    IsHidden := 0;
    FillBytes(Order, SizeOf(Order), 0);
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
    Turn := 1;
    Side := FirstSide;
    DrawPitch;
    MatchView^ := PitchView^;
    while (MatchGoals[1] + Left[1] >= MatchGoals[0]) and (MatchGoals[0] + Left[0] >= MatchGoals[1]) do
    begin
      TakePenalty;
      if Left[Side] > 0 then
        Dec(Left[Side]);
      if (Side = FirstSide) and (Left[Side] = 0) then
        Left[Ord(Side = 0)] := 1;
      if Side <> FirstSide then
        Inc(Turn);
      Side := Ord(Side = 0);
    end;
    MatchDelay := KeptDelay;
    IsHidden := IsQuickResult;
  end;
end;

{ ---- A match begins ---- }

{ 8599. Bonus: his games or the coaching of his club, the smaller, and more from 18 and 19 on. }
procedure TMatchPlayer.SetUpPlayer(NewNumber: Word);
begin
  Number := NewNumber;
  Player := Clubs^[MatchClubs[Ord(SideOf)]].Squad[SlotOf];
  Bonus := Min(CoachingBonus(Players^[Player].Club), PlayerRecords^[Player].CareerGames);
  with Players^[Player] do
    if Age > 18 then
      Inc(Bonus, 32)
    else if Age > 17 then
      Inc(Bonus, 16);
  IsMisplaced := IsOutOfPosition(Player);
end;

{ 8663 }
procedure TMatchPlayer.SetUpNumber(NewNumber: Word);
begin
  SetUpPlayer(NewNumber);
  Place := BenchPlace;
  Shown := Place;
  if IsKeeper(Number) then
    TCell(Cell).Colour := KeeperColours[Ord(SideOf)]
  else
    TCell(Cell).Colour := SideColours[Ord(SideOf)];
  Offset := NoPlace;
  Opponent := 0;
  Wait := 0;
  Steps := 0;
  Pose := 0;
  Step := 5;
end;

{ 86E9 }
procedure ResetMatch;
var
  I: Word;
  Side: ShortInt;
begin
  LabelStyle := @ClubHistories^[1].RecordWin.Unknown03;
  CommentaryLast := 0;
  FillBytes(Commentary, SizeOf(Commentary), $FF);
  FillBytes(MatchCounts, SizeOf(MatchCounts), 0);
  FillBytes(MatchScorers, SizeOf(MatchScorers), 0);
  FillBytes(Possession, SizeOf(Possession), 0);
  FillBytes(Territory, SizeOf(Territory), 0);
  FirstSide := Ord(CoinFlip);
  Receiver := 0;
  OffsidePlayer := 0;
  IsHeader := 0;
  IsOwnGoal := 0;
  Ball.ResetBall;
  Referee.ResetMarker;
  SignalFlag.ResetMarker;
  for I := 1 to 22 do
    MatchPlayers[I].SetUpNumber(I);
  MatchStarted := 0;
  IsTimeUp := 0;
  IsStopped := 1;
  IsMatchOver := 0;
  MinutesLeft := 91;
  PeriodEnd := 45;
  for Side := 0 to 1 do
  begin
    GoalsListed[Side] := 0;
    Linesmen[Side].ResetMarker;
    SubstitutesLeft[Side] := SubstitutesAllowed[ShortInt(Competitive)];
    KeeperReplaced[Side] := 0;
    IsBoastful[Side] := Ord(IsManaged(MatchClubs[Side]) or (Clubs^[MatchClubs[Side]].Division <> 0)
      or not (IsManaged(MatchClubs[Side]) or IsManaged(MatchClubs[Ord(Side = 0)])));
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
begin
  SideColours[1] := KitColours[MatchClubs[1], 1];
  KeeperColours[1] := KitColours[MatchClubs[1], 3];
  SideColours[0] := KitColours[MatchClubs[0], 1];
  KeeperColours[0] := KitColours[MatchClubs[0], 3];
  if SideColours[1] = SideColours[0] then
    SideColours[0] := KitColours[MatchClubs[0], 2]
  else if SideColours[1] = KeeperColours[0] then
    KeeperColours[0] := KitColours[MatchClubs[0], 2];
  if SideColours[0] = KeeperColours[1] then
    KeeperColours[1] := KitColours[MatchClubs[1], 2];
end;

{ 8973. 0 = not among the eleven }
function NumberOfPlayer(Player: Word): Word;
var
  I, Number: Word;
begin
  with Clubs^[Players^[Player].Club] do
  begin
    Number := 0;
    for I := 1 to 11 do
      if Squad[I] = Player then
        Number := I;
    if Number <> 0 then
      Inc(Number, SideStarts[Ord(Players^[Player].Club = MatchClubs[1])]);
    NumberOfPlayer := Number;
  end;
end;

{ ---- A player's details, and the tactics ---- }

{ 8B0B. His four instructions, P for his own ones, and whom he marks. }
procedure DrawOrders(Player: Word);
var
  I, Colour, Number: Word;
  Kept: array[1..256] of Byte;

  { 8A62 }
  procedure DrawZone;

    { 8A0F }
    procedure DrawMarking(IsZonal: Boolean);
    begin
      if (IsMatchOn <> 0) and IsZonal then
        DrawText('Protect zone', 18, 19, WorkPage)
      else
        DrawText(MarkingWords[Ord(IsZonal)], 18, 19, WorkPage);
    end;

  begin
    with PlayerRecords^[Player] do
    begin
      if Players^[Player].Position < 2 then
        Exit;
      if BitSet(7, Flags) then
      begin
        DrawText('Protect zone', 18, 19, WorkPage);
        DrawText('P', 18, 35, WorkPage);
      end
      else
        with Clubs^[Players^[Player].Club] do
          DrawMarking(BitSet(8, Tactics));
    end;
  end;

begin
  with PlayerRecords^[Player] do
  begin
    if Players^[Player].Position = 0 then
    begin
      MoveBytes(TacticsWords, Kept, SizeOf(Kept));
      MoveBytes(KeeperRangeWords, TacticsWords, SizeOf(KeeperRangeWords));
      MoveBytes(KeeperReleaseWords, TacticsWords[3], SizeOf(KeeperReleaseWords));
    end;
    for I := 1 to 4 do
      if BitSet(I + 4, Orders) then
      begin
        DrawText(TacticsWords[I, Ord(BitSet(I, Orders))], I + 13, 19, WorkPage);
        DrawText('P', I + 13, 35, WorkPage);
      end
      else
        with Clubs^[Players^[Player].Club] do
          DrawText(TacticsWords[I, Ord(BitSet(I, Tactics))], I + 13, 19, WorkPage);
    Number := 0;
    if IsMatchOn = 0 then
      DrawZone
    else
    begin
      Number := NumberOfPlayer(Player);
      if (Number = 0) or (MatchPlayers[Number].Opponent = 0) then
        DrawZone
      else
        with MatchPlayers[Number] do
        begin
          Colour := TextColour;
          DrawTextIn(NameColour(Opponent, Players^[Opponent].Position), PlayerName(Opponent), 18, 19, WorkPage);
          DrawText(Chr(PositionLetters[Players^[Opponent].Position]), 18, 33, WorkPage);
          if BitSet(7, Flags) then
            DrawTextIn(Colour, 'P', 18, 35, WorkPage);
        end;
    end;
    if Players^[Player].Position = 0 then
      MoveBytes(Kept, TacticsWords, SizeOf(Kept));
  end;
end;

{ 8D6F }
procedure DrawDetails(Player: Word);
const
  SkipsNobody = True;
  SkipsClubless = False;
var
  Mark: Integer;
  Slot: Word;
begin
  DrawScreen(PlayerDetailsScreen, WorkPage);
  if (Player = 0) and SkipsNobody then
    Exit;
  with Players^[Player], PlayerRecords^[Player] do
  begin
    DrawTextIn(NameColour(Player, Position), Chr(PlayerInitials^[Player]), 2, 3, WorkPage);
    DrawText(PlayerName(Player), 2, 5, WorkPage);
    DrawText(PositionNames[Position], 3, 8, WorkPage);
    DrawText(NationNames[PlayerNations^[Player]], 4, 11, WorkPage);
    if SkipsClubless and (Club = 0) then
      Exit;
    DrawText(NumberString(Age), 2, 23, WorkPage);
    DrawText(NumberString(WageOf(Wage)), 4, 47, WorkPage);
    DrawText(NumberString(HeightOf(Player) div 12), 4, 34, WorkPage);
    DrawRight(NumberString(HeightOf(Player) mod 12), 4, 37, WorkPage);
    if Age >= PeakAge + 5 then
      DrawText('(Retiring this year)', 11, 32, WorkPage);
    DrawText(RatingWords[ConfidenceGrades[Min(Confidence, 32)]], 6, 14, WorkPage);
    if Energy = 0 then
      DrawText(RatingWords[FitnessGrades[Energy]], 7, 14, WorkPage)
    else
      DrawText(RatingWords[FitnessGrades[Fitness]], 7, 14, WorkPage);
    DrawText(RatingWords[EnergyGrades[Energy]], 8, 14, WorkPage);
    DrawText(RatingWords[HardnessGrades[Hardness(Player)]], 9, 14, WorkPage);
    if Confidence < 32 then
      FillColour(WorkPage^[6, 14], $70, (Confidence + 1) div 2);
    if Energy = 0 then
      FillColour(WorkPage^[7, 14], $40, Min(Injury, 16))
    else
      FillColour(WorkPage^[7, 14], $70, (Fitness + 1) div 2);
    FillColour(WorkPage^[8, 14], $70, (Energy + 1) div 2);
    FillColour(WorkPage^[9, 14], $70, Hardness(Player));
    DrawText(ContractStatusNames[ContractStatus], 11, 19, WorkPage);
    DrawText(NumberString(ContractWeeks), 12, 19, WorkPage);
    DrawRight(NumberString(SeasonGames), 20, 19, WorkPage);
    DrawRight(NumberString(CareerGames), 21, 19, WorkPage);
    if OwnPosition = 0 then
    begin
      DrawRight('(' + NumberString(SeasonGoals) + ')', 20, 27, WorkPage);
      DrawRight('(' + NumberString(CareerGoals) + ')', 21, 27, WorkPage);
    end
    else
    begin
      DrawRight(NumberString(SeasonGoals), 20, 27, WorkPage);
      DrawRight(NumberString(CareerGoals), 21, 27, WorkPage);
    end;
    ShowPercentage(OwnPosition, SeasonGoals, SeasonGames, 20, 34);
    ShowPercentage(OwnPosition, CareerGoals, CareerGames, 21, 34);
    DrawStrength(Player, 23, 10);
    DrawRight(FootWords[Ord(IsRightFooted(Player))], 6, 42, WorkPage);
    DrawText(RatingWords[LeadershipGrades[Leadership(Player)]], 7, 42, WorkPage);
    FillColour(WorkPage^[7, 42], $70, Leadership(Player) * 10 div 8);
    DrawOrders(Player);
    DrawClubName(Club, 2, 32);
    if Age > 17 then
    begin
      DrawTextIn(NameColour(Player, OwnPosition), PositionNames[OwnPosition], 3, 35, WorkPage);
      DrawTextIn(NameColour(Player, Position), MoneyText(PriceOf(Player)), 12, 38, WorkPage);
    end;
    TextColour := 14;
    if BitSet(4, Flags) then
      DrawText(#251, 14, 53, WorkPage);
    if BitSet(8, Flags) then
      DrawText(#251, 15, 53, WorkPage);
    if BitSet(2, Flags) then
      DrawText(#251, 16, 53, WorkPage);
    if Energy = 0 then
      DrawText(#251, 17, 53, WorkPage);
    if BitSet(3, Flags) then
      DrawText(#251, 19, 53, WorkPage);
    if BitSet(5, Flags) then
      DrawText(#251, 20, 53, WorkPage);
    if BitSet(6, Flags) then
      DrawText(#251, 21, 53, WorkPage);
    if not BitSet(1, Flags) then
      DrawScreen(NotInternationalLabel, WorkPage);
    if MatchStarted <> 0 then
    begin
      if SetPieceTakers[Ord(Players^[Player].Club = MatchClubs[1]), 1] = Player then
        DrawScreen(TeamCaptainBox, WorkPage);
      if IsQuickResult = 0 then
      begin
        Slot := SquadSlot(Player, Clubs^[Players^[Player].Club].Squad);
        if (Slot < 12) or BitSet(3, PlayerRecords^[Player].Flags) then
        begin
          DrawScreen(GameRatingLabel, WorkPage);
          Mark := Marks[Ord(Players^[Player].Club = MatchClubs[1]), Slot] - 55;
          if Mark > 5000 then
            Dec(Mark, 10000);
          DrawPerformance(Mark, 23, 41);
        end;
      end;
    end;
  end;
end;

{ 95B3 }
procedure DrawPlayerPanel(Player: Word);
begin
  if OtherPlayerView <> 0 then
    DrawPlayerRecord(Player)
  else
    DrawDetails(Player);
end;

{ 95D1 }
procedure SetTrialLength;
begin
  with Players^[NewTrialist], PlayerRecords^[NewTrialist] do
  begin
    DrawScreen(BlankBottomLine, WorkPage);
    repeat
      DrawPlayerPanel(NewTrialist);
      DrawScreen(TrialPeriodScreen, WorkPage);
      FillColour(WorkPage^[5, TrialColumns[TrialLine]], $70, 1);
      ShowAndStep(TrialLine, 4);
      if KeyCode = 13 then
        OtherPlayerView := Ord(OtherPlayerView = 0);
    until KeyCode = 2;
    ContractWeeks := TrialLine;
  end;
end;

{ 966F }
procedure EditTactics(Club: Word);
begin
  with Clubs^[Club] do
  begin
    DrawScreen(InstructionsScreen, WorkPage);
    DrawScreen(BlankBottomLine, WorkPage);
    repeat
      ShowTeamView(Club);
      Highlight(TacticsLine + 15, 22, 33);
      ShowAndStep(TacticsLine, 8);
      if KeyCode = 2 then
        ToggleBit(TacticsLine, Tactics);
      if (IsMatchOn <> 0) and (TacticsLine = 8) then
        FindMarks;
    until KeyCode = 1;
  end;
end;

{ 9702 }
procedure DrawTeamSheet(Club: Word; Selecting: Boolean);
begin
  if Selecting then
    DrawScreen(SelectTeamKeys, WorkPage);
  DrawClubView(Club, Byte(Selecting));
  DrawSquadList(Clubs^[Club].Squad);
end;

{ ---- The games nobody sees ---- }

{ 9840. Cards and injuries of the computer clubs. }
procedure DrawIncidents;
var
  Part, I, Victim: Word;

  { 973E }
  function FindVictim: Boolean;
  var
    Club: Word;
  begin
    Victim := 0;
    Club := ClubOrder[LeagueParts[Part] + RandomNumber(16)];
    if not IsManaged(Club) and not EitherManaged(Club, Fixtures^[Club, GameState^.Week].Opponent) then
      Victim := Clubs^[Club].Squad[RandomNumber(10) + 1];
    FindVictim := Victim <> 0;
  end;

  { 97E6 }
  procedure GiveInjury;
  begin
    if FindVictim then
      Injure(Victim);
  end;

  { 9804 }
  procedure GiveCard(Bit: Word);
  begin
    if not FindVictim then
      Exit;
    SetBit(Bit, PlayerRecords^[Victim].Flags);
    StepPlayerFlags(Victim);
  end;

begin
  for Part := 1 to 5 do
    for I := 1 to 4 do
    begin
      GiveCard(5);
      if I = 1 then
        GiveInjury;
      if I < 3 then
        GiveCard(6);
    end;
end;

{ ---- Reserves and the computer's team ---- }

{ 9882. Out of ReserveByPosition; on the wings one with the right foot. }
function FindReserve(Player: Word; var Squad: TSquad): Word;
var
  Choices: ^String7;
  I, Found, Sided: Word;
  IsRight: Boolean;
begin
  with Players^[Player] do
  begin
    Choices := @ReservePositions[Position];
    Found := 0;
    Sided := Pos(Chr(Position), SidedPositions);
    if Sided > 0 then
    begin
      IsRight := Sided > 3;
      for I := 1 to Length(Choices^) do
        if (ReserveByPosition[Ord(Choices^[I])] <> 0)
          and (IsRightFooted(Squad[ReserveByPosition[Ord(Choices^[I])]]) = IsRight) then
          Found := ReserveByPosition[Ord(Choices^[I])];
    end
    else
      for I := 1 to Length(Choices^) do
        if ReserveByPosition[Ord(Choices^[I])] <> 0 then
          Found := ReserveByPosition[Ord(Choices^[I])];
    FindReserve := Found;
  end;
end;

{ 9CAC. The best eleven: reserves come in for those who cannot play, stand wrong or are weaker. }
procedure PickComputerTeam(Club: Word);
var
  Reserve, I, J: Word;

  { 99C4. The best of each position. }
  procedure NoteReserve(Slot: Word);
  var
    Player: Word;
  begin
    with Clubs^[Club] do
    begin
      Player := Squad[Slot];
      with Players^[Player] do
        if not CannotPlay(Player) and ((ReserveByPosition[OwnPosition] = 0)
          or (PlayerStrength(Player, True) > PlayerStrength(Squad[ReserveByPosition[OwnPosition]], True))) then
          ReserveByPosition[OwnPosition] := Slot;
    end;
  end;

  { 9A67 }
  procedure BringIn(Slot: Word);
  begin
    with Clubs^[Club] do
    begin
      ReserveByPosition[Players^[Squad[Reserve]].OwnPosition] := 0;
      SwapBytes(Squad[Reserve], Squad[Slot], SizeOf(Word));
      Players^[Squad[Slot]].Position := Players^[Squad[Reserve]].Position;
      with Players^[Squad[Reserve]] do
        Position := OwnPosition;
      NoteReserve(Reserve);
    end;
  end;

  { 9B42 }
  procedure ImproveEleven;
  var
    I, Player: Word;
  begin
    with Clubs^[Club] do
      for I := 1 to 11 do
      begin
        Player := Squad[I];
        Reserve := FindReserve(Player, Squad);
        if (Reserve <> 0) and ((PlayerStrength(Squad[Reserve], True) > PlayerStrength(Player, True))
          or ((Players^[Player].OwnPosition <> Players^[Player].Position)
          and (Players^[Squad[Reserve]].OwnPosition = Players^[Player].Position))) then
          BringIn(I)
        else if CannotPlay(Player) or IsOutOfPosition(Player) or ((I = 1) and (Players^[Player].OwnPosition <> 0)) then
          if Reserve <> 0 then
            BringIn(I)
          else
          begin
            Reserve := BestReserve(Squad, SquadCount, Players^[Player].Position);
            if Reserve <> 0 then
              BringIn(I);
          end;
      end;
  end;

begin
  with Clubs^[Club] do
  begin
    FillBytes(ReserveByPosition, SizeOf(ReserveByPosition), 0);
    for I := 12 to SquadCount do
      NoteReserve(I);
    ImproveEleven;
    if SquadCount > 14 then
    begin
      for J := 13 to 14 do                              { two on the bench who are no goalkeepers }
        for I := 15 to SquadCount do
          if (Players^[Squad[J]].OwnPosition = 0) or CannotPlay(Squad[J])
            or ((Players^[Squad[I]].OwnPosition <> 0)
            and (PlayerStrength(Squad[I], True) > PlayerStrength(Squad[J], True))) then
            SwapBytes(Squad[I], Squad[J], SizeOf(Word));
      J := 12;                                          { and one who is }
      for I := 15 to SquadCount do
        if CannotPlay(Squad[J])
          or ((Players^[Squad[I]].OwnPosition = 0) and (Players^[Squad[J]].OwnPosition <> 0))
          or ((Players^[Squad[I]].OwnPosition = 0)
          and (PlayerStrength(Squad[I], True) > PlayerStrength(Squad[J], True))) then
          SwapBytes(Squad[I], Squad[J], SizeOf(Word));
    end;
  end;
end;

{ 9EF3 }
procedure ResetOrders(Club: Word);
var
  I: Word;
begin
  with Clubs^[Club] do
    for I := 1 to SquadCount do
      if Squad[I] <> 0 then
      begin
        PlayerRecords^[Squad[I]].Orders := 0;
        SetPlayerInstructions(Squad[I]);
      end;
end;

{ 9F6E. One of 22 skills: Skill in the shape of position and Nature. }
function RawSkill(Player, Number: Word): Word;
var
  Shape, Level: Word;
begin
  with Players^[Player] do
  begin
    Level := Skill;
    Inc(Level);
    Shape := SkillShapes[Nature, SkillsByPosition[OwnPosition, Number]];
    RawSkill := Shape * Level shr 5;
  end;
end;

{ 9FD0 }
procedure DrawSquadList(var Squad: TSquad);
var
  I, Unused, Unused2: Word;
begin
  DrawScreen(SquadScreen, WorkPage);
  for I := 1 to 11 do
    DrawListedPlayer(Squad[I], I + 1, 60);
  for I := 12 to 14 do
    DrawListedPlayer(Squad[I], I + 1 + 1, 60);
  for I := 15 to 20 do
    DrawListedPlayer(Squad[I], I + 3, 60);
end;

{ A0A4 }
procedure SackPlayer(var Squad: TSquad; Slot: Word);
var
  Cost: LongInt;
  Manager: Word;
begin
  with PlayerRecords^[Squad[Slot]] do
  begin
    if ReportIf(ContractStatus = 3, 'You can''t sack trialists')
      or not Confirm('Get rid of ' + PlayerName(Squad[Slot])) then
      Exit;
    if ContractWeeks > 0 then
    begin
      Cost := WageOf(Wage);
      Cost := Cost * ContractWeeks;
      Manager := Byte(Players^[Squad[Slot]].Club <> ManagerClubs[1]) + 1;
      if not Confirm('It will cost you ' + NumberString(Cost) + '. Ok') or IsMoneyRefused(Manager, Cost) then
        Exit;
      Inc(Managers^[Manager].Contracts, Cost);
    end;
    CheckRecords(Squad[Slot], ManagerClubs[GameState^.ActiveManager], 0, Manager, 0);
    DropPlayer(Squad, Slot);
    Dec(Clubs^[ManagerClubs[GameState^.ActiveManager]].SquadCount);
  end;
end;

{ ---- The computer's tactics ---- }

{ A23C. The formation's own; the stronger side attacks more. }
procedure SetComputerTactics(Side: ShortInt);
var
  I: Word;
begin
  with Clubs^[MatchClubs[Side]] do
  begin
    SetTeamInstructions(MatchClubs[Side], FormationTactics[ClubFormations[MatchClubs[Side]]]);
    if Side = 1 then
    begin
      SetBit(1, Tactics);
      SetTeamInstructions(MatchClubs[Side], Tactics);
    end;
    if Strength(MatchClubs[Side]) - StrengthMargins[Side] > Strength(MatchClubs[Ord(Side = 0)]) then
    begin
      for I := 1 to 2 do
        SetBit(RandomNumber(6), Tactics);
      SetTeamInstructions(MatchClubs[Side], Tactics);
    end;
    HasAttacked[Side] := 0;
    HasDefended[Side] := 0;
  end;
end;

{ A4F2. After a goal the computer sides think again: two goals apart a little, more than two altogether. }
procedure ChangeTactics(ForOwner: Boolean);
var
  Margin, Side: ShortInt;

  { A34D }
  procedure ChangeSome(Forwards: Boolean; Side: ShortInt);
  var
    I: Word;
  begin
    with Clubs^[MatchClubs[Side]] do
    begin
      SetComputerTactics(Side);
      for I := 1 to 3 do
        if Forwards then
          SetBit(RandomNumber(6), Tactics)
        else
          ClearBit(RandomNumber(6), Tactics);
      SetTeamInstructions(MatchClubs[Side], Tactics);
    end;
  end;

  { A3D6 }
  procedure GoForward(Side: ShortInt);
  var
    I: Word;
  begin
    with Clubs^[MatchClubs[Side]] do
    begin
      if HasAttacked[Side] <> 0 then
        Exit;
      for I := 1 to 5 do
        SetBit(RandomNumber(5), Tactics);
      SetBit(6, Tactics);
      SetTeamInstructions(MatchClubs[Side], Tactics);
      HasAttacked[Side] := 1;
    end;
  end;

  { A464 }
  procedure HoldBack(Side: ShortInt);
  var
    I: Word;
  begin
    with Clubs^[MatchClubs[Side]] do
    begin
      if HasDefended[Side] <> 0 then
        Exit;
      for I := 1 to 5 do
        ClearBit(RandomNumber(5), Tactics);
      ClearBit(6, Tactics);
      SetTeamInstructions(MatchClubs[Side], Tactics);
      HasDefended[Side] := 1;
    end;
  end;

begin
  Margin := ShortInt(MatchGoals[0]) - ShortInt(MatchGoals[1]);
  for Side := 0 to 1 do
    if not IsManaged(MatchClubs[Side]) then
      if Abs(Margin) < 2 then
        SetComputerTactics(Side)
      else if Abs(Margin) = 2 then
        if MatchGoals[Side] > MatchGoals[Ord(Side = 0)] then
          ChangeSome(False, Side)
        else
          ChangeSome(True, Side)
      else if MatchGoals[Side] > MatchGoals[Ord(Side = 0)] then
        HoldBack(Side)
      else
        GoForward(Side);
end;

{ ---- Substitutes ---- }

{ A837. Without a substitute somebody else on the pitch takes over: the goal, the middle of the defence, or the attack. }
procedure FillGap(var Squad: TSquad; Number: Word);

  { A5BE }
  procedure MoveKeeper;
  var
    I: Word;
  begin
    for I := 2 to 11 do
      if not CannotPlay(Squad[I]) then
      begin
        Players^[Squad[I]].Position := 0;
        Exit;
      end;
  end;

  { A613 }
  procedure MoveSpare(NewPosition: Word);
  var
    I, Line: Word;
    Counts: array[0..13] of Byte;
  begin
    FillBytes(Counts, SizeOf(Counts), 0);
    for I := 1 to 11 do
      if not CannotPlay(Squad[I]) then
        Inc(Counts[Players^[Squad[I]].Position]);
    Line := 0;
    for I := Byte(NewPosition = 2) + 1 to 5 do
      if Counts[SpareLines[I]] > SpareLimits[I] then
      begin
        Line := SpareLines[I];
        I := 5;
      end;
    if Line <> 0 then
      for I := 1 to 11 do
        if (Players^[Squad[I]].Position = Line) and not CannotPlay(Squad[I]) then
        begin
          Players^[Squad[I]].Position := NewPosition;
          Exit;
        end;
  end;

  { A741 }
  procedure MoveBacks;
  var
    I: Word;
  begin
    for I := 1 to 11 do
      if not CannotPlay(Squad[I]) and (Players^[Squad[I]].Position in [3..4]) then
        Players^[Squad[I]].Position := 2;
  end;

  { A7BB }
  procedure MoveMidfielder;
  var
    I: Word;
  begin
    for I := 1 to 11 do
      if (Players^[Squad[I]].Position in [9..11]) and not CannotPlay(Squad[I]) then
      begin
        Players^[Squad[I]].Position := 13;
        Exit;
      end;
  end;

begin
  case Players^[MatchPlayers[Number].Player].Position of
    0: MoveKeeper;
    1, 2: MoveSpare(Players^[MatchPlayers[Number].Player].Position);
    3, 4: MoveBacks;
    13, 12: MoveMidfielder;
  end;
  SortTeams;
end;

{ AEB8 }
procedure BringOn(Side: ShortInt; Coming, Slot: Word); forward;

{ A94B. The computer's substitution. }
procedure Substitute(var Squad: TSquad; Number: Word; Side: ShortInt; Always: Boolean);
var
  Slot: Word;
  IsKeeperChange: Boolean;

  { A8A0 }
  procedure FindSubstitutes;
  var
    I: Word;
  begin
    for I := 12 to LastUsableSlot do
      if (Squad[I] <> MatchPlayers[Number - SideStarts[Side]].Player) and not CannotPlay(Squad[I]) then
        ReserveByPosition[Players^[Squad[I]].OwnPosition] := I;
  end;

begin
  IsKeeperChange := (Competitive <> 0) and (Players^[MatchPlayers[Number].Player].Position = 0)
    and (KeeperReplaced[Side] = 0);
  if (SubstitutesLeft[Side] + Byte(IsKeeperChange) = 0)
    and (PlayerRecords^[Squad[Number - SideStarts[Side]]].Energy < 1) then
    FillGap(Squad, Number)
  else if SubstitutesLeft[Side] + Byte(IsKeeperChange) > 0 then
  begin
    FillBytes(ReserveByPosition, SizeOf(ReserveByPosition), 0);
    FindSubstitutes;
    Slot := FindReserve(MatchPlayers[Number].Player, Squad);
    if (Slot = 0) and (Always
      or ((Players^[MatchPlayers[Number].Player].Position = 0) and (SubstitutesLeft[Side] > 0))) then
      Slot := BestReserve(Squad, LastUsableSlot, Players^[MatchPlayers[Number].Player].Position);
    if Slot = 0 then
    begin
      if Players^[MatchPlayers[Number].Player].Position = 0 then
        FillGap(Squad, Number);
    end
    else
      with Clubs^[MatchClubs[Side]] do
      begin
        Players^[Squad[Slot]].Position := Players^[MatchPlayers[Number].Player].Position;
        SwapBytes(Squad[Slot], Squad[Number - SideStarts[Side]], SizeOf(Word));
        SwapBytes(Marks[Side, Slot], Marks[Side, Number - SideStarts[Side]], SizeOf(Integer));
        SwapBytes(KeptConfidence[Side, Slot], KeptConfidence[Side, Number - SideStarts[Side]], 1);
        BringOn(Side, Number, Slot);
      end;
  end;
end;

{ ---- The squad screens ---- }

{ ABD9 }
procedure StepPosition(Player: Word; Onwards: Boolean);
begin
  if Player = 0 then
    Exit;
  with Players^[Player] do
  begin
    if ReportIf(OwnPosition = 0, 'Goalkeepers cannot be repositioned') then
      Exit;
    if Onwards then
      KeyCode := 6
    else
      KeyCode := 5;
    Inc(Position);
    StepByteRound(Position, 14);
    Dec(Position);
    KeyCode := 0;
    if IsMatchOn <> 0 then
      FindMarks;
  end;
end;

{ AC52 }
procedure ResetPosition(Player: Word);
begin
  if Player = 0 then
    Exit;
  with Players^[Player] do
  begin
    if Age > 17 then
      Position := OwnPosition;
    if IsMatchOn <> 0 then
      FindMarks;
  end;
end;

{ AC87 }
procedure DrawSkills(var Squad: TSquad; Mode: Byte);
var
  Unused, Row: Word;
begin
  DrawSquadList(Squad);
  DrawScreen(MoveKeysLabel, WorkPage);
  DrawPlayerPanel(Squad[SkillsLine]);
  if Mode = 0 then
    DrawScreen(EscapeExitsLine, WorkPage)
  else if Mode = 1 then
    DrawScreen(SquadKeysLine, WorkPage)
  else if Mode = 2 then
  begin
    DrawScreen(EscapeExitsLine, WorkPage);
    DrawScreen(BuyPlayerKeyLabel, WorkPage);
  end;
  Row := SkillsLine + 1 + Byte(SkillsLine > 11) + Byte(SkillsLine > 14);
  Highlight(Row, 59, 14);
end;

{ AD43 }
procedure ShowSkills(var Squad: TSquad; Mode: Byte);
var
  Done: Boolean;
begin
  repeat
    DrawSkills(Squad, Mode);
    VisiblePage^ := WorkPage^;
    ReadKey;
    Byte(KeyCopy) := KeyCode;
    if KeyCode in [7..8] then
      KeyCode := 0;
    StepByteRound(SkillsLine, 20);
    KeyCode := Byte(KeyCopy);
    Done := KeyCode = 1;
    if KeyCode = 2 then
      Done := True
    else if False then               { left over: its empty string is in the program }
      ShowMessage('');
    if KeyCode = 13 then
      OtherPlayerView := Ord(OtherPlayerView = 0);
  until Done;
end;

{ ADD0 }
procedure TellComing(Leaving, Coming: Word);
var
  Kept: array[1..80] of Word;
begin
  MoveBytes(VisiblePage^[25], Kept, SizeOf(Kept));
  DrawScreen(PlayerComesOnLine, WorkPage);
  DrawRightIn(NameColour(Leaving, Players^[Leaving].Position), PlayerName(Leaving), 25, 29, WorkPage);
  DrawTextIn(NameColour(Coming, Players^[Coming].Position), PlayerName(Coming), 25, 38, WorkPage);
  MoveBytes(WorkPage^[25], VisiblePage^[25], SizeOf(Kept));
  WaitSeconds(2);
  if KeyPressed then
    ReadKey;
  MoveBytes(Kept, VisiblePage^[25], SizeOf(Kept));
end;

{ AEB8. The squad has changed already: Slot is where the man who goes sits now. }
procedure BringOn(Side: ShortInt; Coming, Slot: Word);
var
  Spot: TPlace;
  IsManagers: Boolean;
  I: ShortInt;
  WasTaker: array[0..1] of Boolean;
begin
  with MatchPlayers[Coming] do
  begin
    SetBit(3, PlayerRecords^[Player].Flags);
    IsManagers := IsManaged(MatchClubs[Side]);
    if not IsManagers then
    begin
      SpeakerOff;
      if IsManaged(MatchClubs[Ord(Side = 0)]) and (IsHidden = 0) then
        TellComing(Clubs^[MatchClubs[Side]].Squad[Coming - SideStarts[Side]], Player);
      Comment(Side, Coming - SideStarts[Side], Slot, 0);
    end;
    if Word(Shown) = Word(OffPitch) then
      Spot := BenchPlace
    else
      Spot := Shown;
    SetUpNumber(Coming);
    ChangeConfidence(1, True);
    if not IsManagers then
    begin
      PlayerRecords^[Player].Orders := 0;
      SetPlayerInstructions(Player);
      Marks[Side, Coming - SideStarts[Side]] := 10055;
    end;
    CountGame(Player);
    if (Players^[Player].OwnPosition = 0) and (Competitive <> 0) and (KeeperReplaced[Side] = 0) then
      KeeperReplaced[Side] := 1
    else
      Dec(SubstitutesLeft[Side]);
    Shown := Spot;
    Word(WasTaker) := 0;
    for I := 0 to 1 do
      if IsManaged(MatchClubs[I]) and CannotPlay(SetPieceTakers[I, 1]) then
      begin
        WasTaker[I] := True;
        SetPieceTakers[I, 1] := Clubs^[MatchClubs[I]].Squad[1];
      end;
    SortTeams;
    for I := 0 to 1 do
      if WasTaker[I] then
        SetPieceTakers[I, 1] := 0;
  end;
end;

{ B271. A player's own instructions. }
procedure EditOrders(Player, Slot: Word);
var
  CanMark: Boolean;

  { B0F5. The next opponent, after the last one nobody. }
  procedure StepMarked(Player: Word);
  var
    Side: ShortInt;
    I: Word;
  begin
    with PlayerRecords^[Player] do
    begin
      if Players^[Player].Club = MatchClubs[1] then
        Side := 1
      else
        Side := 0;
      if Players^[Player].Position < 2 then
        ClearBit(7, Flags)
      else
        with MatchPlayers[SideStarts[Side] + Slot] do
        begin
          if BitSet(7, Flags) then
          begin
            I := 12;
            repeat
              Dec(I);
            until (I = 1) or (Clubs^[MatchClubs[Ord(Side = 0)]].Squad[I] = Opponent);
          end
          else
            I := 0;
          repeat
            Inc(I);
            if I > 11 then
              I := 0;
          until (I < 2) or not CannotPlay(MatchPlayers[SideStarts[Ord(Side = 0)] + I].Player);
          if I = 0 then
            ClearBit(7, Flags)
          else
            SetBit(7, Flags);
          if I > 1 then
            Opponent := Clubs^[MatchClubs[Ord(Side = 0)]].Squad[I]
          else
            Opponent := 0;
        end;
      FindMarks;
    end;
  end;

begin
  with PlayerRecords^[Player] do
  begin
    OtherPlayerView := 0;
    DrawScreen(InstructionsScreen, WorkPage);
    DrawScreen(BlankBottomLine, WorkPage);
    CanMark := (IsMatchOn <> 0) and (Players^[Player].Position > 1) and (SkillsLine < 12) and not CannotPlay(Player);
    if (OrdersLine = 5) and not CanMark then
      OrdersLine := 1;
    repeat
      DrawPlayerPanel(Player);
      Highlight(OrdersLine + 13, 2, 35);
      ShowAndStep(OrdersLine, Byte(CanMark) + 4);
      if KeyCode = 2 then
        if OrdersLine = 5 then
          StepMarked(Player)
        else if not BitSet(OrdersLine + 4, Orders) then
        begin
          SetBit(OrdersLine + 4, Orders);
          ClearBit(OrdersLine, Orders);
        end
        else if not BitSet(OrdersLine, Orders) then
          SetBit(OrdersLine, Orders)
        else
        begin
          ClearBit(OrdersLine + 4, Orders);
          AssignBit(OrdersLine, Orders, BitSet(OrdersLine, Clubs^[Players^[Player].Club].Tactics));
        end;
    until KeyCode in [1, 13];
    if KeyCode = 13 then
      OtherPlayerView := Ord(OtherPlayerView = 0);
  end;
end;

{ ---- After the match, and the takers ---- }

{ B42E. The marks of substitutes had 10000 more. }
procedure FindManOfTheMatch;
var
  Side: ShortInt;
  I: Word;
  Best: Integer;
begin
  Best := 60;
  for Side := 0 to 1 do
    for I := 1 to 20 do
    begin
      if Marks[Side, I] > 5000 then
        Dec(Marks[Side, I], 10000);
      if Marks[Side, I] > Best then
      begin
        ManOfTheMatch := Clubs^[MatchClubs[Side]].Squad[I];
        Best := Marks[Side, I];
      end;
    end;
  if ManOfTheMatch <> 0 then
    with Players^[ManOfTheMatch] do
      if IsManaged(Club) and (Age > 17) then
        MenOfTheMatch[Byte(Club <> ManagerClubs[1]) + 1] := ManOfTheMatch;
end;

{ B570. The confidence of the match becomes the players' own; a forward without a goal loses some. }
procedure StoreConfidence;
var
  Side: ShortInt;
  I, J: Word;

  { B52C }
  function HasNotScored(Player: Word): Boolean;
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
      with Clubs^[MatchClubs[Side]] do
        if Squad[I] <> 0 then
          PlayerRecords^[Squad[I]].Confidence := KeptConfidence[Side, I];
  for Side := 0 to 1 do
    for J := 1 to 11 do
      with Clubs^[MatchClubs[Side]] do
        if (Squad[J] <> 0) and (Players^[Squad[J]].Position = 13) and (Marks[Side, J] < 5000)
          and HasNotScored(Squad[J]) then
          with PlayerRecords^[Squad[J]] do
            Confidence := Clamp1To32(Confidence + -3);
end;

{ B6BD. Kind 1 is the captain. }
function AskTaker(Side: ShortInt; Kind: Byte): Word;
var
  Done: Boolean;
  Line: Byte;
  Chosen, I: Word;
  KeptPlayerView: Byte;
begin
  with Clubs^[MatchClubs[Side]] do
    if GameState^.Options[4] then
    begin
      if Kind = 1 then
        SetPieceTakers[Side, 1] := BestCaptain(Side)
      else
        ChooseTaker(Side, TakerSkills[Kind], Kind);
      AskTaker := SetPieceTakers[Side, Kind];
    end
    else
    begin
      KeptScreen^ := VisiblePage^;
      KeptPlayerView := OtherPlayerView;
      OtherPlayerView := Ord(Kind <> 1);
      Line := 0;
      if (Kind = 1) and (CannotPlay(SetPieceTakers[Side, Kind]) or (TakerSlot(Side, 1) > 11)) then
        SetPieceTakers[Side, 1] := BestCaptain(Side);
      if CannotPlay(SetPieceTakers[Side, Kind]) or (TakerSlot(Side, Kind) > 11) then
        ChooseTaker(Side, TakerSkills[Kind], Kind);
      for I := 1 to 11 do
        if (SetPieceTakers[Side, Kind] = Squad[I]) and not CannotPlay(Squad[I]) then
          Line := I;
      if Line <> 0 then
        Chosen := Squad[Line]
      else
      begin
        Chosen := 0;
        Line := 1;
      end;
      repeat
        KeyCode := 0;
        DrawScreen(FirstTeamScreen, WorkPage);
        DrawScreen(SelectTakerLine, WorkPage);
        DrawScreen(TakerNameBox, WorkPage);
        if Kind <> 1 then
          DrawScreen(TakerKeysLabel, WorkPage);
        DrawClubName(MatchClubs[Side], 23, 60);
        for I := 1 to 11 do
          DrawListedPlayer(Squad[I], I + 1, 60);
        DrawPlayerPanel(Squad[Line]);
        Highlight(Line + 1, 59, 14);
        DrawTextIn(3, SetPieceNames[Kind], 25, 11, WorkPage);
        if Kind = 1 then
          DrawText('       ', 25, 19, WorkPage);
        DrawText(SetPieceNames[Kind], 20, 62, WorkPage);
        VisiblePage^ := WorkPage^;
        WaitSeconds(10);
        if not KeyPressed then
          Done := True
        else
        begin
          ReadKey;
          Done := (KeyCode = 1) or (KeyCode = 2);
        end;
        if KeyCode = 13 then
          OtherPlayerView := Ord(OtherPlayerView = 0)
        else if (KeyCode = 32) and (Kind <> 1) then
        begin
          VisiblePage^ := KeptScreen^;
          DrawScreen(PressAnyKeyLine, VisiblePage);
          ReadKey;
        end
        else if UpCase(Chr(KeyCode)) = 'C' then
        begin
          if Kind = 1 then
            SetPieceTakers[Side, 1] := BestCaptain(Side)
          else
            ChooseTaker(Side, TakerSkills[Kind], Kind);
          Chosen := SetPieceTakers[Side, Kind];
          Done := True;
        end
        else if (KeyCode = 2) and not CannotPlay(Squad[Line]) then
        begin
          Chosen := Squad[Line];
          Done := True;
        end;
        StepByteRound(Line, 11);
      until Done;
      VisiblePage^ := KeptScreen^;
      AskTaker := Chosen;
      OtherPlayerView := KeptPlayerView;
    end;
end;

{ ---- Contracts ---- }

{ BAF6. A player above his club. }
function WantsToLeave(Player, ClubNo: Word): Boolean;
begin
  with Players^[Player], Clubs^[ClubNo] do
    WantsToLeave := ReportIf((Club = ClubNo) and IsAboveClub(Player, ClubNo),
      'REJECTED: ' + PlayerName(Player) + ' wants to leave');
end;

{ C0A3. Price: 0, or what was paid for him. }
function MakeContract(Player: Word; Price: LongInt): Boolean;
var
  Star, Accepted: Boolean;           { Star: international class }
  Fee, FeeAsked: LongInt;
  Line, Years, NewWage, Round, Patience: Byte;
  WageAsked: Word;

  { BB79 }
  procedure MarkYears;
  begin
    FillColour(WorkPage^[7, YearColumns[Years]], $70, 1);
  end;

  { BBA8 }
  procedure MarkClass;
  begin
    FillColour(WorkPage^[13, ClassColumns[Ord(Star)]], $70, Byte(Star) + 1 + 1);
  end;

  { BBE2 }
  procedure DrawContractOffer;
  begin
    DrawScreen(ContractScreen, WorkPage);
    DrawScreen(BlankBottomLine, WorkPage);
    if Line = 5 then
      DrawScreen(OfferContractBox, WorkPage);
    DrawTextIn(PositionColours[Players^[Player].OwnPosition], Chr(PlayerInitials^[Player]), 4, 59, WorkPage);
    DrawText(PlayerName(Player), 4, 61, WorkPage);
    MarkYears;
    DrawTextIn(ChosenColours[Ord(Line = 2)], NumberString(WageOf(NewWage)), 10, 59, WorkPage);
    MarkClass;
    DrawTextIn(ChosenColours[Ord(Line = 4)], NumberString(Fee), 16, 59, WorkPage);
    FillColour(WorkPage^[OfferRows[Line], 58], 14, 22);
    DrawTextIn(14, #16, OfferRows[Line], 56, WorkPage);
  end;

  { BD5B }
  procedure ChangeOffer;
  begin
    case Line of
      1:
        begin
          if KeyCode = 7 then
            KeyCode := 5
          else if KeyCode = 8 then
            KeyCode := 6;
          StepByteRound(Years, 4);
        end;
      2:
        begin
          if KeyCode = 5 then
            KeyCode := 6
          else if KeyCode = 6 then
            KeyCode := 5;
          StepByteRound(NewWage, 255);
        end;
      3: Star := not Star;
      4:
        if KeyCode in [5..12] then
        begin
          Inc(Fee, ContractSteps[KeyCode]);
          if Fee < 0 then
            Fee := 0
          else if Fee > 1000000 then
            Fee := 1000000;
        end;
    end;
  end;

  { BEA4 }
  function AnswerOffer(Player: Word): Boolean;
  begin
    with PlayerRecords^[Player], Players^[Player] do
    begin
      Accepted := (ManagerClubs[GameState^.ActiveManager] <> Club)
        or not WantsToLeave(Player, ManagerClubs[GameState^.ActiveManager]);
      if not Accepted then
        Round := Patience;
      if Accepted then
        Accepted := not (ReportIf(WageOf(NewWage) * 58 + Fee div Years < WageOf(WageAsked) * 58 + FeeAsked div 4,
          'REJECTED: not enough money offered')
          or ReportIf((Skill > 180) and not Star and (Nature <> 8), 'REJECTED: internationals demanded')
          or IsMoneyRefused(GameState^.ActiveManager, WageOf(NewWage) * 58 + Fee + Price));
      AnswerOffer := Accepted;
      if Accepted then
        ShowMessage('CONTRACT ACCEPTED');
    end;
  end;

  { C056 }
  procedure ShowAnswer(var Screen);
  begin
    DrawScreen(Screen, WorkPage);
    DrawScreen(PressAnyKeyLine, WorkPage);
    VisiblePage^ := WorkPage^;
    ReadKey;
  end;

begin
  if Player = 0 then
    Exit;
  with Players^[Player] do
  begin
    MakeContract := False;
    if ReportIf(Age < 18, PlayerName(Player) + ' is not 18 yet') then
      Exit;
    OtherPlayerView := 0;
    DrawPlayerPanel(Player);
    if Age > PeakAge then
      Years := 1
    else
      Years := RandomNumber(4);
    if PlayerRecords^[Player].ContractWeeks > 10 then
      NewWage := Max(PlayerRecords^[Player].Wage, Skill)
    else
      NewWage := Skill;
    if PlayerRecords^[Player].ContractWeeks > 10 then
      WageAsked := Max(SkillGuess(Player), NewWage)
    else
      WageAsked := SkillGuess(Player);
    Star := BitSet(1, PlayerRecords^[Player].Flags);
    if (PlayerRecords^[Player].ContractWeeks >= 58) and (ManagerClubs[GameState^.ActiveManager] = Club) then
    begin
      Fee := 0;
      FeeAsked := 0;
    end
    else
    begin
      Fee := PriceStep(Skill);
      FeeAsked := PriceStep(WageAsked);
    end;
    Round := 0;
    Patience := RandomNumber(3) + 1 + 1;
    repeat
      Inc(Round);
      Line := 1;
      repeat
        DrawContractOffer;
        VisiblePage^ := WorkPage^;
        ReadKey;
        case KeyCode of
          13:
            begin
              OtherPlayerView := Ord(OtherPlayerView = 0);
              DrawPlayerPanel(Player);
            end;
          2:
            if Line <> 5 then
            begin
              KeyCode := 6;
              StepByte(Line, 5);
            end;
          1:
            if Line = 1 then
              Exit
            else
            begin
              KeyCode := 5;
              StepByte(Line, 5);
            end;
        else
          ChangeOffer;
        end;
      until (Line = 5) and (KeyCode = 2);
    until AnswerOffer(Player) or (Round = Patience);
    MakeContract := Accepted;
    if not Accepted then
      ShowAnswer(DisagreementBox)
    else
    begin
      ShowAnswer(AgreementBox);
      GiveContract(Player, Years * 58, NewWage, Star);
      Inc(Managers^[GameState^.ActiveManager].Contracts, Fee);
    end;
  end;
end;

{ ---- The manager's squad ---- }

{ C358 }
procedure TakeOffList(Player: Word);
begin
  if Player <> 0 then
    with PlayerRecords^[Player] do
    begin
      if (Players^[Player].Age < 18)
        or ReportIf(IsOverdrawn(GameState^.ActiveManager), 'Your chairman won''t let you') then
        Exit;
      if ContractWeeks <> 0 then
        ContractStatus := 0
      else
        MakeContract(Player, 0);
    end;
end;

{ CBEA. Mode: the squad shown first; 2 is the second squad. }
procedure ManageSquad(Mode: Byte);
var
  Squads: array[1..2] of PSquad;
  Which: Byte;
  IsChoosing: Boolean;               { the first of two is chosen: }
  FromSquad, FromLine: Byte;
  I: Word;
  Done: Boolean;
  Side: ShortInt;

  { C3C6 }
  procedure ExchangePlayers;
  begin
    if IsChoosing then
    begin
      IsChoosing := False;
      SwapBytes(Squads[Which]^[SkillsLine], Squads[FromSquad]^[FromLine], SizeOf(Word));
      if IsMatchOn <> 0 then
        SortTeams
      else
        PickTeam(Clubs^[ManagerClubs[GameState^.ActiveManager]].Squad, ManagerClubs[GameState^.ActiveManager]);
    end
    else if not IsChoosing and (Squads[Which]^[SkillsLine] <> 0) then
    begin
      FromLine := SkillsLine;
      FromSquad := Which;
      IsChoosing := True;
    end;
  end;

  { C4CD }
  procedure ShowPlayerMenu(Player: Word);
  var
    Done: Boolean;
    IsOpen: array[1..8] of Boolean;  { by line }
    I: Word;

    { C4B3 }
    procedure ChooseLine(Line: Byte);
    begin
      Byte(KeyCopy) := KeyCode;
      PlayerMenuLine := Line;
      KeyCode := 2;
    end;

  begin
    OtherPlayerView := 0;
    Done := False;
    repeat
      FillBytes(IsOpen, SizeOf(IsOpen), 1);
      for I := 4 to 7 do
        if MatchStarted <> 0 then
          IsOpen[I] := False;
      if Players^[Player].OwnPosition = 0 then
        IsOpen[1] := False;
      if PlayerRecords^[Player].ContractStatus = 2 then
        IsOpen[3] := False
      else
        IsOpen[4] := False;
      for I := 2 to 6 do
        if (I <> 5) and (Players^[Player].Age < 18) then
          IsOpen[I] := False;
      if PlayerRecords^[Player].ContractStatus = 3 then
        IsOpen[7] := False;
      DrawScreen(EscapeExitsLine, WorkPage);
      DrawScreen(PlayerMenuScreen, WorkPage);
      DrawPlayerPanel(Player);
      DrawTextIn(NameColour(Player, Players^[Player].Position), Chr(PlayerInitials^[Player]) + ' ' + PlayerName(Player),
        3, 60, WorkPage);
      Highlight(MenuRows[PlayerMenuLine], 59, 17);
      for I := 1 to 8 do
        DrawTextIn(14, SwitchMarks[IsOpen[I]], MenuRows[I], 77, WorkPage);
      ShowAndStep(PlayerMenuLine, 8);
      if KeyCode = 114 then
        ChooseLine(1)
      else
        case UpCase(Chr(KeyCode)) of
          'R': ChooseLine(1);
          'C': ChooseLine(2);
          'S': ChooseLine(3);
          'U': ChooseLine(4);
          'T': ChooseLine(5);
          'N': ChooseLine(6);
          'F': ChooseLine(7);
        else
          if (KeyCode = 2) and (PlayerMenuLine = 1) then
            Byte(KeyCopy) := 114;
        end;
      if KeyCode = 1 then
        Done := True
      else if KeyCode = 13 then
        OtherPlayerView := Ord(OtherPlayerView = 0)
      else if KeyCode = 2 then
        if IsOpen[PlayerMenuLine] then
          case PlayerMenuLine of
            1: StepPosition(Player, Byte(KeyCopy) = 114);
            2: ResetPosition(Player);
            3: OfferForSale(Player);
            4: TakeOffList(Player);
            5: EditOrders(Player, SkillsLine);
            6: MakeContract(Player, 0);
            7:
              begin
                SackPlayer(Squads[Which]^, SkillsLine);
                Done := True;
              end;
            8: Done := True;
          end;
    until Done;
    KeyCode := 0;
  end;

  { C860. The same during a match: one from the pitch, one from the bench. }
  procedure ExchangeInMatch;
  var
    Coming, Going, I, Unused: Word;
  begin
    if not IsChoosing then
    begin
      if ReportIf(Squads[1]^[SkillsLine] = 0, 'There is no player here')
        or ReportIf((SubstitutesLeft[Side] = 0) and (Players^[Squads[1]^[SkillsLine]].Position <> 0),
        'Your final substitute must be a goalkeeper') then
        Exit;
      FromLine := SkillsLine;
      IsChoosing := True;
    end
    else
    begin
      IsChoosing := False;
      if ReportIf((SkillsLine < 12) = (FromLine < 12), 'Illegal substitution') then
        Exit;
      Coming := Max(SkillsLine, FromLine);
      Going := Min(SkillsLine, FromLine);
      with Clubs^[ManagerClubs[GameState^.ActiveManager]] do
        if Players^[Squad[Coming]].OwnPosition = 0 then
          for I := 1 to 11 do
            if (I <> Going) and ReportIf(not CannotPlay(Squad[I]) and (Players^[Squad[I]].OwnPosition = 0),
              'You cannot have two goalkeepers on the pitch') then
              Exit;
      if ReportIf(CannotPlay(Squads[1]^[Coming]), PlayerName(Squads[1]^[Coming]) + ' cannot play')
        or ReportIf(BitSet(6, PlayerRecords^[Squads[1]^[Going]].Flags), 'Nice try') then
        Exit;
      SwapBytes(Squads[1]^[SkillsLine], Squads[1]^[FromLine], SizeOf(Word));
      SwapBytes(Marks[Side, SkillsLine], Marks[Side, FromLine], SizeOf(Integer));
      SwapBytes(KeptConfidence[Side, SkillsLine], KeptConfidence[Side, FromLine], 1);
      BringOn(Side, SideStarts[Side] + Going, Coming);
      IsSubstitutionAsked := 0;
    end;
  end;

begin
  with GameState^ do
  begin
    if IsMatchOn = 0 then
      PickTeam(Clubs^[ManagerClubs[ActiveManager]].Squad, ManagerClubs[ActiveManager]);
    IsChoosing := False;
    Which := Mode;
    Squads[1] := @Clubs^[ManagerClubs[ActiveManager]].Squad;
    Squads[2] := @SecondSquad[ActiveManager];
    if MatchStarted <> 0 then
      if ManagerClubs[ActiveManager] = MatchClubs[0] then
        Side := 0
      else
        Side := 1;
    if MatchStarted <> 0 then
      SkillsLine := 1;
    repeat
      DrawSkills(Squads[Which]^, 1);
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
        if Which = 1 then
          DrawScreen(ReservesLabel, WorkPage)
        else
          DrawScreen(FirstTeamLabel, WorkPage);
      if IsChoosing then
      begin
        DrawScreen(PutHereLabel, WorkPage);
        if ((Which = FromSquad) or (MatchStarted <> 0)) and (SkillsLine <> FromLine) then
          FillColour(WorkPage^[FromLine + 1 + Byte(FromLine > 11) + Byte(FromLine > 14), 59], $8F, 14);
      end;
      if Which = 2 then
        DrawScreen(ReservesTitle, WorkPage);
      VisiblePage^ := WorkPage^;
      ReadKey;
      Done := (KeyCode = 1) and not IsChoosing;
      if IsChoosing and (KeyCode = 1) then
        IsChoosing := False;
      if KeyCode = 114 then
        StepPosition(Squads[Which]^[SkillsLine], True)
      else if KeyCode = 82 then
        StepPosition(Squads[Which]^[SkillsLine], False)
      else
        case UpCase(Chr(KeyCode)) of
          #2:
            if MatchStarted = 0 then
              ExchangePlayers
            else if (IsStopped <> 0) and (ReplacementsLeft(Side) > 0) then
              ExchangeInMatch
            else if (IsSubstitutionAsked = 0) and (ReplacementsLeft(Side) > 0) then
              IsSubstitutionAsked := 1
            else
              IsSubstitutionAsked := 0;
          #7, #8:
            if MatchStarted = 0 then
              StepByteRound(Which, 2);
          ' ':
            if Squads[Which]^[SkillsLine] <> 0 then
              ShowPlayerMenu(Squads[Which]^[SkillsLine]);
          'C': ResetPosition(Squads[Which]^[SkillsLine]);
          'T':
            if Squads[Which]^[SkillsLine] <> 0 then
              EditOrders(Squads[Which]^[SkillsLine], SkillsLine);
          'H':
            if not ReportIf(Boolean(MatchStarted), 'Cannot hire youths after match has started') then
            begin
              Which := 2;
              TakeTrialist(ActiveManager, ManagerClubs[ActiveManager]);
              if NewTrialist <> 0 then
                SetTrialLength;
            end;
          'F':
            if (MatchStarted = 0) and (Squads[Which]^[SkillsLine] <> 0) then
              SackPlayer(Squads[Which]^, SkillsLine);
          'S': OfferForSale(Squads[Which]^[SkillsLine]);
          'U': TakeOffList(Squads[Which]^[SkillsLine]);
          'N': MakeContract(Squads[Which]^[SkillsLine], 0);
          #13: OtherPlayerView := Ord(OtherPlayerView = 0);
        else
          if MatchStarted <> 0 then
            StepByteRound(SkillsLine, LastUsableSlot)
          else
            StepByteRound(SkillsLine, 20);
        end;
    until Done;
    with Clubs^[ManagerClubs[ActiveManager]] do
    begin
      SquadCount := 0;
      for I := 1 to 20 do
        if Squad[I] <> 0 then
          Inc(SquadCount);
      for I := 1 to 20 do
        if SecondSquad[ActiveManager, I] <> 0 then
          Inc(SquadCount);
    end;
    PickTeam(SecondSquad[ActiveManager], ManagerClubs[ActiveManager]);
  end;
end;

{ D5D0. Team views, squads, tactics and statistics until both teams can play. }
procedure ShowMatchDialog(Keep: Boolean);
var
  Done: Boolean;
  Side, I: ShortInt;
  Club, Line: Byte;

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
      ShowSkills(Clubs^[Club].Squad, 0);
  end;

  { D298. A manager's eleven: complete and able before the start, one goalkeeper, at most three of a kind. }
  function CanStart: Boolean;
  var
    Counts: array[0..14] of Byte;    { by position; 14: missing }
    I: Word;
    Side: ShortInt;
    KeptClub: Word;
    IsReady: array[0..1] of Boolean;
  begin
    KeptClub := Club;
    for Side := 0 to 1 do
      IsReady[Side] := not IsManaged(MatchClubs[Side]);
    for Side := 0 to 1 do
      if IsManaged(MatchClubs[Side]) then
      begin
        Club := MatchClubs[Side];
        FillBytes(Counts, SizeOf(Counts), 0);
        IsReady[Side] := True;
        for I := 1 to 11 do
          with Clubs^[Club] do
          begin
            if Squad[I] = 0 then
              Inc(Counts[14])
            else if not CannotPlay(Squad[I]) then
              Inc(Counts[Players^[Squad[I]].Position]);
            if (MatchStarted = 0) and CannotPlay(Squad[I]) then
              IsReady[Side] := False;
          end;
        if not IsReady[Side] then
        begin
          if ReportIf(Counts[14] <> 0, ClubNames^[Club] + ' has insufficient players')
            or ReportIf(not IsReady[Side], ClubNames^[Club] + ' has an ineligible player in the first team') then
            ;
        end
        else
          IsReady[Side] := not (ReportIf(Counts[0] > 1, ClubNames^[Club] + ' has too many ' + PositionNames[0] + 's')
            or ReportIf(Counts[0] = 0, ClubNames^[Club] + ' has no ' + PositionNames[0]));
        I := 1;
        while IsReady[Side] and (I <= 13) do
        begin
          IsReady[Side] := not ReportIf(Counts[I] > 3, ClubNames^[Club] + ' has too many ' + PositionNames[I] + 's');
          Inc(I);
        end;
      end;
    CanStart := IsReady[0] and IsReady[1];
    Club := KeptClub;
  end;

begin
  if Keep then
    KeptScreen^ := VisiblePage^;
  SortTeams;
  Line := 3;
  if MatchClubs[1] in [ManagerClubs[1], ManagerClubs[2]] then
    Side := 1
  else if MatchClubs[0] in [ManagerClubs[1], ManagerClubs[2]] then
    Side := 0
  else
    Side := 1;
  repeat
    Club := MatchClubs[Side];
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
    DrawTextIn(7, CompetitionText(Fixtures^[MatchClubs[1], GameState^.Week].Kind, GameState^.Week), 3, 2, WorkPage);
    DrawRight(NumberString(ReplacementsLeft(Side)), 10, 18, WorkPage);
    DrawClubName(MatchClubs[Ord(Side = 0)], DialogRows[1], 3);
    if IsManaged(Club) then
      FillColour(WorkPage^[DialogRows[4], 2], 12, 17);
    if IsMatchOver <> 0 then
      DrawTextIn(14, 'CONTINUE ', 17, 3, WorkPage);
    Highlight(DialogRows[Line], 2, 17);
    ShowAndStep(Line, 4);
    Done := (KeyCode = 1) and (MatchStarted <> 0);
    if KeyCode = 13 then
      NextClubView
    else if (UpCase(Chr(KeyCode)) = 'T') and IsManaged(Club) then
      EditTactics(Club)
    else if KeyCode = 32 then
      ShowOneSquad
    else if KeyCode = 2 then
      case Line of
        1: Side := Ord(Side = 0);
        2: ShowMatchStatistics(True, False);
        3: Done := True;
        4:
          if IsManaged(Club) then
            EditTactics(Club);
      end;
  until Done and CanStart;
  if MatchStarted <> 0 then
    VisiblePage^ := KeptScreen^;
  MatchStarted := 1;
  SortTeams;
end;

{ ---- Results without the pitch ---- }

{ D8FE. A tie without a winner: by the match, or by both legs. }
function IsUndecided(Club, Week: Word): Boolean;
begin
  with Fixtures^[Club, Week] do
  begin
    IsUndecided := False;
    if (Kind = 3) or (Kind = 4) or ((Kind = 6) and (Week = 57)) or ((Kind = 7) and (Week = 48)) then
      IsUndecided := IsDraw(Club, Week)
    else
      IsUndecided := IsLevelOnAwayGoals(Club, FirstLegWeek(Week), Week);
  end;
end;

{ D97D. Each chance of a side has to pass the other's midfield, defence and goalkeeper. }
procedure DrawChances(Count: Word);
var
  Side, I, Unused: Word;
begin
  for I := 1 to Count do
    for Side := 0 to 1 do
      if (Integer(RandomNumber(LineStrengths[2, Side])) > Integer(RandomNumber(LineStrengths[2, Side xor 1])))
        and (Integer(RandomNumber(LineStrengths[3, Side])) > Integer(RandomNumber(LineStrengths[1, Side xor 1])))
        and (Integer(RandomNumber(LineStrengths[3, Side])) > Integer(RandomNumber(LineStrengths[0, Side xor 1]))) then
        Inc(TPairOfBytes(Score)[Side + 1]);
end;

{ DA3B }
procedure DrawPitch;
var
  Side: ShortInt;
begin
  DrawScreen(PitchScreen, WorkPage);
  DrawScreen(MatchKeysLine, WorkPage);
  DrawScreen(ClockDigits, WorkPage);
  for Side := 0 to 1 do
    DrawTextIn(SideColours[Side], UpperText(ClubNames^[MatchClubs[Side]]), PitchClubRows[Side], 2, WorkPage);
  DrawTextIn(5, UpperText(CompetitionText(Fixtures^[MatchClubs[1], GameState^.Week].Kind, GameState^.Week)), 1, 42,
    WorkPage);
  ShowScore(WorkPage);
  DrawRightIn(6, NumberString(Crowd), 3, 27, WorkPage);
  MoveBytes(WorkPage^, PitchView^, SizeOf(TPitch));
end;

{ DB62. The rest of the match as a result, from the next moment the ball is in play. }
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

{ DCFC. Every minute the whole result is drawn anew. }
procedure PlayHiddenMinute;
var
  Goals, Before: TPairOfBytes;
  Minutes: array[1..2, 1..11] of Byte;
  J, K, Unused, I, Slot: Word;
  Unused2, HasScored: Boolean;

  { DBC0. One of ten pairs of opponents may meet in a foul. }
  procedure DrawFoul;
  var
    Side: ShortInt;
    Numbers: TPair;
  begin
    Numbers[1] := RandomNumber(10) + 1;
    Numbers[0] := Opposites[Numbers[1]];
    for Side := 0 to 1 do
      Inc(Numbers[Side], SideStarts[Side]);
    if not MatchPlayers[Numbers[1]].IsGone and not MatchPlayers[Numbers[0]].IsGone then
    begin
      Side := Ord(CoinFlip);
      with MatchPlayers[Numbers[Side]] do
        if (SkillOf(6) < MatchPlayers[Numbers[Ord(Side = 0)]].SkillOf(14)) and (HasOrder(4) or OneIn(20))
          and (Integer(RandomNumber(Hardness(Player)))
          > Integer(RandomNumber(Hardness(MatchPlayers[Numbers[Ord(Side = 0)]].Player)))) then
        begin
          Receiver := Numbers[Side];
          Owner := Numbers[Ord(Side = 0)];
          PunishFoul;
        end;
    end;
  end;

begin
  KeptScreen^ := VisiblePage^;
  IsInPlay := 1;
  HasScored := False;
  MinuteRounds := 0;
  Word(Before) := Swap(Word(MatchGoals));
  FillBytes(Minutes, SizeOf(Minutes), 0);
  Goals := Before;
  Word(Score) := 0;
  AddUpTeam(MatchClubs[1], 0, Boolean(HomeAdvantage));
  AddUpTeam(MatchClubs[0], 1, False);
  DrawChances(ChanceCounts[Ord(PeriodEnd = 15)]);
  for I := 1 to 2 do
    if TPairOfBytes(Score)[I] > Goals[I] then
    begin
      Dec(TPairOfBytes(Score)[I], Goals[I]);
      for J := 1 to 2 do
        for K := 1 to TPairOfBytes(Score)[J] do
          Minutes[J, K] := RandomNumber(LastMinutes[Ord(PeriodEnd = 15)]);
      for J := 1 to 2 do
        for K := 1 to TPairOfBytes(Score)[J] do
          if not HasScored and (Minutes[J, K] = Minute) and (Goals[J] < 15) then
          begin
            repeat
              Slot := ScorerSlots[RandomNumber(30)];
            until not CannotPlay(Clubs^[MatchClubs[Ord(J = 1)]].Squad[Slot]);
            Inc(Goals[J]);
            with Clubs^[MatchClubs[Ord(J = 1)]] do
              Owner := SideStarts[Ord(J = 1)] + SquadSlot(Squad[Slot], Squad);
            AddGoal(Ord(J = 1), Owner, Minutes[J, K]);
            HasScored := True;
            I := 2;
          end;
    end;
  Word(Score) := Word(Goals);
  Word(MatchGoals) := Swap(Word(Score));
  PackNibbles(Word(Score), Results^[MatchClubs[1], GameState^.Week]);
  DrawClock(MinutesLeft, 3);
  ShowScore(VisiblePage);
  for K := 1 to 22 do
    with MatchPlayers[K] do
      if IsGone then
        HideMarker
      else if MinutesLeft mod 5 = 0 then
        with PlayerRecords^[Player] do
          if Energy > 1 then
            Dec(Energy);
  if (Competitive <> 0) and not HasScored then
    DrawFoul;
  if not HasScored then
    CheckSubstitutes
  else
  begin
    ShowMatchStatistics(False, True);
    FinishGoal;
  end;
  ReadMatchKeys;
end;

{ ---- The games of a week ---- }

{ E1EC. A manager's match from the dialog to the last statistics. }
procedure PlayManagersMatch(Club, Week: Word);
var
  Side: ShortInt;
  I, Count: Word;

  { E002 }
  procedure PlayParts;
  var
    Side: ShortInt;
    I: Word;
  begin
    for Side := 0 to 1 do
      with Clubs^[MatchClubs[Side]] do
        for I := 1 to 11 do
          CountGame(Squad[I]);
    PlayFirstHalf;
    LeaveThePitch;
    PlaySecondHalf;
    SpeakerOff;
    Word(Score) := Swap(Word(MatchGoals));
    PackNibbles(Word(Score), Results^[Club, Week]);
    if IsTie <> 0 then
      if IsUndecided(Club, Week) then
      begin
        PlayExtraTime;
        PlaySecondExtraTime;
        Word(Score) := Swap(Word(MatchGoals));
        PackNibbles(Word(Score), Results^[Club, Week]);
        IsReady := 0;
        if IsUndecided(Club, Week) then
        begin
          ShootOut;
          if MatchGoals[1] > MatchGoals[0] then
            with Fixtures^[Club, Week] do
              Venue := Venue and 15 + 128
          else
            with Fixtures^[Fixtures^[Club, Week].Opponent, Week] do
              Venue := Venue and 15 + 128;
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
      case UpCase(Chr(KeyCode)) of
        'P': PrintCommentary;
        ' ': BrowseCommentary;
        #2: ShowMatchDialog(True);
      else
        Exit;
      end;
    until False;
  end;

begin
  StartTimer;
  with Fixtures^[Club, Week] do
  begin
    MatchClubs[1] := Club;
    MatchClubs[0] := Opponent;
    IsTie := Ord((Venue and 240) shr 4 = 1);
    HomeAdvantage := Ord(Venue and 15 = 1);
  end;
  FillDice;
  Word(MatchGoals) := 0;
  Integer(HalfTimeGoals) := -1;
  ChooseColours;
  FillCells(Marks, 40, 55);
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
    for I := 1 to 20 do
      with Clubs^[MatchClubs[Side]] do
        if Squad[I] <> 0 then
          KeptConfidence[Side, I] := PlayerRecords^[Squad[I]].Confidence;
    Count := SubstitutesLeft[Side];
    with Clubs^[MatchClubs[Side]] do
      for I := 12 to Count + 12 - 1 do
        if (SubstitutesLeft[Side] > 0) and CannotPlay(Squad[I]) then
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

{ E473. A home game not played yet. }
function IsGameOpen(Club, Week: Word): Boolean;
begin
  with Fixtures^[Club, Week] do
    IsGameOpen := (Opponent <> 0) and (Venue and 15 <> 0) and ((Venue and 240) shr 4 <= 1);
end;

{ EAB0 }
procedure PlayGames(Week: Word);
var
  I, Unused: Word;
  Goals: array[0..1] of Byte;
  IsShown: Boolean;

  { E52C. The club's highest win and defeat. }
  procedure CheckResult(Club: Word);
  var
    Margin, OldMargin: ShortInt;
    Old: TNibbles;

    { E4C4 }
    procedure KeepRecordGame(var Game: TRecordGame);
    begin
      with Game do
      begin
        PackNibbles(Word(MatchAux.Score), Score);
        Opponent := Fixtures^[Club, Week].Opponent;
        Division := Clubs^[Opponent].Division;
      end;
    end;

  begin
    if Competitive = 0 then
      Exit;
    Margin := Score[0] - Score[1];
    UnpackNibbles(ClubHistories^[Club].RecordWin.Score, Old);
    OldMargin := Old[0] - Old[1];
    if (Margin > OldMargin) and (Margin > 0) then
      KeepRecordGame(ClubHistories^[Club].RecordWin)
    else
    begin
      UnpackNibbles(ClubHistories^[Club].RecordDefeat.Score, Old);
      OldMargin := Old[0] - Old[1];
      if (Margin < OldMargin) and (Margin < 0) then
        KeepRecordGame(ClubHistories^[Club].RecordDefeat);
    end;
  end;

  { E5E9 }
  procedure PrepareGame(Shown: Boolean);
  begin
    with Fixtures^[Entrants[I], Week] do
    begin
      Competitive := Ord((Kind <> 1) and (Kind <> 2) and (Kind <> 9));
      Word(Score) := 0;
      IsShown := Shown;
      MatchClubs[1] := Entrants[I];
      MatchClubs[0] := Opponent;
      HomeAdvantage := Ord(Venue and 15 = 1);
    end;
  end;

  { E673 }
  procedure FinishGame;
  begin
    with Fixtures^[Entrants[I], Week] do
    begin
      PackNibbles(Word(Score), Results^[Entrants[I], Week]);
      if (Venue and 240) shr 4 <> 8 then
        Venue := Venue and 15 + 64;
      with Fixtures^[Opponent, Week] do
        if (Venue and 240) shr 4 <> 8 then
          Venue := Venue and 15 + 64;
      CheckResult(Entrants[I]);
      AfterMatchForm(Entrants[I], Opponent);
      SwapBytes(Score[0], Score[1], 1);
      PackNibbles(Word(Score), Results^[Opponent, Week]);
      CheckResult(Opponent);
      if IsShown then
        Integer(Goals) := -1
      else
        Word(Goals) := Word(Score);
      StepSquad(Entrants[I], Goals[1], Goals[0]);
      StepSquad(Opponent, Goals[0], Goals[1]);
      if Kind = 0 then
        CountLeagueGame(Entrants[I], Week)
      else if (Kind = 6) and IsGroupWeek(Week) then
        CountGroupGame(Entrants[I], Week);
    end;
  end;

  { E874. After a final. }
  procedure AwardCups;
  var
    I: Word;
  begin
    for I := 1 to TransferCount do
      with Fixtures^[Entrants[I], Week] do
        if FinalWeeks[ShortInt(Kind)] = Week then
          AwardCup(Entrants[I], Week);
  end;

  { E8ED }
  procedure DrawResultOnly;
  begin
    with Fixtures^[Entrants[I], Week] do
    begin
      AddUpTeam(Entrants[I], 0, Venue and 15 = 1);
      AddUpTeam(Opponent, 1, False);
      DrawChances(8);
      if (Clubs^[Entrants[I]].Division = 0) and (Clubs^[Opponent].Division = 0) and (Score[0] > 1) and (Score[1] > 1) then
      begin
        Dec(Score[0]);
        Dec(Score[1]);
      end;
      PackNibbles(Word(Score), Results^[Entrants[I], Week]);
      if ((Venue and 240) shr 4 = 1) and IsUndecided(Entrants[I], Week) then
      begin
        DrawChances(3);
        PackNibbles(Word(Score), Results^[Entrants[I], Week]);
        if IsUndecided(Entrants[I], Week) then
          if OneIn(2) then
            Venue := Venue and 15 + 128
          else
            with Fixtures^[Opponent, Week] do
              Venue := Venue and 15 + 128;
      end;
    end;
  end;

begin
  WatchedClub := 0;
  LongInt(MenOfTheMatch) := 0;
  ListGames(Week);
  for I := 1 to TransferCount do
    with Fixtures^[Entrants[I], Week] do
      if IsGameOpen(Entrants[I], Week) and EitherManaged(Entrants[I], Opponent) then
        WatchedClub := Entrants[I];
  for I := 1 to TransferCount do
    with Fixtures^[Entrants[I], Week] do
      if IsGameOpen(Entrants[I], Week) and EitherManaged(Entrants[I], Opponent) then
      begin
        PrepareGame(True);
        if IsShown then
        begin
          PlayManagersMatch(Entrants[I], Week);
          FinishGame;
        end;
      end;
  for I := 1 to TransferCount do
    with Fixtures^[Entrants[I], Week] do
      if IsGameOpen(Entrants[I], Week) then
      begin
        PrepareGame(False);
        PickComputerTeam(Entrants[I]);
        PickComputerTeam(Opponent);
        DrawResultOnly;
        FinishGame;
        DrawScreen(CalculatingResultsLine, WorkPage);
        FillColour(WorkPage^[25], $70, I * 80 div TransferCount);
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
    for I := 81 to 176 do
      with Fixtures^[ClubOrder[I], Week] do
      if Opponent = 0 then
      begin
        Score[0] := RandomNumber(4) - 1;
        Score[1] := RandomNumber(4) - 1;
        PickComputerTeam(ClubOrder[I]);
        StepSquad(ClubOrder[I], Score[0], Score[1]);
      end;
  end;
  if WatchedClub <> 0 then
  begin
    DrawScreen(PressAnyKeyLine, VisiblePage);
    ReadKey;
  end;
  if WeekKinds[Week] <> 0 then
    AwardCups;
end;

begin
  CommentaryView := @VisiblePage^;
  MatchView := @CommentaryView^;
  StatisticsPage := @WorkPage^;
  Reserve(Pointer(PitchView), SizeOf(TPitch));
  KeptView := @KeptScreen^;
  StartClock := Word(BiosTicks^);
end.
