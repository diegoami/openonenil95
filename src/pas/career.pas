{ The manager's desk: the whole of original unit 0005, as Pascal.

  The main menu, the start of a new game for each manager, the club browser, the transfer and season
  histories, a stored season, and the game configuration. The rules of matchaux.pas and helpers.pas hold:
  behaviour, widths and visible order are the original's, names describe the code, addresses are the original's. }
unit Career;
{$mode fpc}
{$calling pascal}
{$F+,Q-,R-,S-,B-}
interface

procedure BrowseClubs(Mode: Byte);
procedure StartManagers;
procedure MainMenu;

implementation

uses
  GameData, GameVars, RunTime, Studio, Helpers, MatchAux, Finance, Season, Compet, MatchDay;

type
  string12 = string[12];
  string15 = string[15];

const
  { What BrowseClubs is for. }
  PickOwnClub = 0;
  OtherTeams1 = 1;                   { treated like NextOpponent; nothing passes it }
  FixtureLists = 2;
  TeamHistories = 3;
  NextOpponent = 4;
  OtherTeams = 5;                    { a free manager looks for a job here }

  KeySwitchDisplay = 4;
  KeySpace = $20;
  KeySave = $CF;
  KeyQuit = $D2;

{ A long text in src/gen/TEXTS.asm, see config/texts.tsv: nothing to see before a season is over. It stands in a code
  segment, so it is declared like code. }
procedure NoHistoryText; external name 'NoHistoryText';

procedure ShowWorkPage;
begin
  VisiblePage^ := WorkPage^;
end;

{ ---- A new manager ---- }

{ 0002. With Row 0 the name is NewName, otherwise it is edited on the display. The first character is the
  initial, then a blank that may be missing, then the surname. }
procedure EditStaffName(Number, Row, Column: Word; NewName: string12; Nation: Byte);
var
  S, T: string12;
begin
  S[0] := #1;
  S[1] := Chr(StaffInitials^[Number]);
  S := S + ' ' + StaffNames^[Number];
  if Row = 0 then
    S := NewName
  else
    EditLine(S, 12, Byte(Column), Byte(Column + 12), Byte(Row));
  StaffInitials^[Number] := Ord(S[1]);
  DeleteText(S, 1, Ord(S[2] = ' ') + 1);
  StaffNames^[Number][1] := UpperCase(StaffNames^[Number][1]);
  T := S;
  StaffNames^[Number] := T;
  if Nation <> 0 then
    StaffNations^[Number] := Nation;
end;

{ 0112 }
procedure SwitchDisplay;
begin
  if PointsForWin = 3 then
    PointsForWin := 2
  else
    PointsForWin := 3;
end;

{ 0149 }
procedure ChooseClub(Club: Word; var Done: Boolean);
begin
  Done := not ReportIf((GameState^.ActiveManager = 2) and (ManagerClubs[1] = Club),
    'You can''t choose the same team');
  if Done then
    ManagerClubs[GameState^.ActiveManager] := Byte(Club);
end;

{ 01D0. A club that made an offer always agrees. }
function AcceptJob(Club: Word): Boolean;
var
  Manager: Word;
  S: string;
begin
  AcceptJob := False;
  Manager := GameState^.ActiveManager;
  S := ClubNames^[Club] + ' are not interested';
  if ReportIf((GameState^.JobOffers[Manager] <> Club) and not WouldEmploy(GameState^.ManagerStaff[Manager], Club), S) then
    Exit;
  S := ClubNames^[Club] + ' agree to employ you - ok';
  if not Confirm(S) then
    Exit;
  for Manager := 1 to 2 do
    if GameState^.JobOffers[Manager] = Club then
      GameState^.JobOffers[Manager] := 0;
  TakeJob(GameState^.ActiveManager, Club);
  AcceptJob := True;
end;

{ 0AA0 }
procedure EnterManager(Number: Word);
var
  Nation: Byte;
begin
  DrawScreen(EnterNameBox, WorkPage);
  DrawScreen(NameHintLine, WorkPage);
  ShowWorkPage;
  EditStaffName(Number, 23, 4, '', 0);
  DrawScreen(SelectNationalityBox, WorkPage);
  DrawScreen(BlankBottomLine, WorkPage);
  ShowWorkPage;
  StaffNations^[Number] := LeagueNation;
  Nation := ChooseNation(StaffNations^[Number]);
  if Nation <> 0 then
    StaffNations^[Number] := Nation;
end;

{ 0B57 }
procedure StartManagers; [public, alias: 'StartManagers'];
var
  Manager: Word;
begin
  GameState^.ActiveManager := 0;
  repeat
    Inc(GameState^.ActiveManager);
    BrowseClubs(PickOwnClub);
    Manager := GameState^.ActiveManager;
    if ManagerClubs[Manager] = 0 then
      HaltProgram(0);
    GameState^.ManagerStaff[Manager] := Clubs^[ManagerClubs[Manager]].Staff[0];
    EnterManager(GameState^.ManagerStaff[Manager]);
    Manager := GameState^.ActiveManager;
    Clubs^[ManagerClubs[Manager]].Marked := 1;
    StartAtClub(Manager);
  until GameState^.ActiveManager = GameState^.ManagerCount;
  GameState^.ActiveManager := 1;
end;

{ ---- The club browser ---- }

{ 02CA. Sixteen weeks from FixtureStart on. }
procedure DrawFixtureList(Club: Word);
var
  Week, Last, Row, Manager: Word;
  Fixture: ^TFixture;
  Log: ^TWeekLog;
  Played: Boolean;
  Amount: LongInt;
  S: string;
begin
  DrawScreen(FixtureListScreen, WorkPage);
  DrawScreen(FixtureListKeys, WorkPage);
  DrawScreen(EscapeExitsLine, WorkPage);
  if FixtureStart < 47 then
    FillColour(@WorkPage^[21, 25], $E, 4);
  if FixtureStart > 1 then
    FillColour(@WorkPage^[21, 30], $E, 4);
  Row := 4;
  Last := Word(Min(FixtureStart + 15, 58));
  for Week := FixtureStart to Last do
  begin
    Fixture := @Fixtures^[Club, Week];
    if (GameState^.Week + 1 = Week) and (Clubs^[Club].Marked <> 0) then
      DrawTextIn($F, #$FB, Byte(Row), 23, WorkPage);
    Played := False;
    for Manager := 1 to 2 do
      if ManagerLogs^[Manager, Week].Club = Club then
      begin
        Log := @ManagerLogs^[Manager, Week];
        Played := True;
        Amount := Log^.Thousands;
        Amount := Amount * 1000 + Log^.Rest;
        GetMoneyText(S, Amount);
        DrawRightIn(WeekColours[Ord(WeekKinds[Week] = 0)], S, Byte(Row), 30, WorkPage);
      end;
    if not Played then
      DrawWeekDate(Week, Byte(Row), 29);
    GetCompetitionText(S, Fixture^.Kind, Byte(Week));
    DrawText(S, Byte(Row), 56, WorkPage);
    if Fixture^.Opponent <> 0 then
    begin
      DrawClubName(Fixture^.Opponent, Byte(Row), 32);
      DrawText(VenueNames[Fixture^.Venue and $F], Byte(Row), 48, WorkPage);
    end;
    if Fixture^.Venue shr 4 > 1 then
      DrawResult(Results^[Club, Week], Byte(Row), 76);
    Inc(Row);
  end;
end;

function NationAt(Place: Word): Byte;
var
  Club: Word;
begin
  Club := ClubOrder[Place];
  NationAt := ClubNations^[Club];
end;

{ 0540, inside 060F: quicksort of ClubOrder[Low..High] by nation. }
procedure SortClubs(Low, High: Word);
var
  I, J, Club: Word;
  Middle: Byte;
begin
  I := Low;
  J := High;
  Middle := NationAt(Word(Low + High) shr 1);
  repeat
    while NationAt(I) < Middle do
      Inc(I);
    while NationAt(J) > Middle do
      Dec(J);
    if I <= J then
    begin
      Club := ClubOrder[I];
      ClubOrder[I] := ClubOrder[J];
      ClubOrder[J] := Byte(Club);
      Inc(I);
      Dec(J);
    end;
  until I > J;
  if Low < J then
    SortClubs(Low, J);
  if I < High then
    SortClubs(I, High);
end;

{ 060F. The clubs behind the league's own ones. }
procedure SortForeignClubs;
var
  I: Word;
begin
  for I := 80 to ClubCount do
    if not InLeagueNation(ClubOrder[I]) then
    begin
      SortClubs(I, ClubCount);
      Exit;
    end;
end;

{ 07A1. Pages of sixteen clubs in ClubOrder; Enter does what the mode is for. While it is open the foreign
  clubs are sorted by nation. The original has branches for more keys (S, M, Y, F10 and others) that do nothing. }
procedure BrowseClubs(Mode: Byte); [public, alias: 'BrowseClubs'];
var
  First, Club: Word;
  Line: Byte;
  Order: array[1..ClubCount] of Byte;
  Teams, WithForeign, CanApply, Done: Boolean;

  { 0645 }
  procedure DrawManagerNumber;
  var
    S: string;
  begin
    DrawScreen(SelectTeamPlayerLabel, WorkPage);
    NumberText(S, GameState^.ActiveManager);
    DrawTextIn($4F, S, 25, 78, WorkPage);
  end;

  { 0685. The manager's club, or his next opponent. }
  procedure FindStartClub;
  var
    Wanted, Found, I, Week: Word;
  begin
    First := 1;
    Line := 1;
    Wanted := ManagerClubs[GameState^.ActiveManager];
    if Mode = NextOpponent then
    begin
      Week := GameState^.Week + 1;
      Wanted := Fixtures^[Wanted, Week].Opponent;
    end;
    if Wanted = 0 then
    begin
      First := 17;
      Exit;
    end;
    Found := 0;
    for I := 1 to ClubCount do
      if ClubOrder[I] = Wanted then
        Found := I;
    if Found = 0 then
      Exit;
    First := Word(Found - 1) shr 4 shl 4 + 1;
    Line := Byte(Word(Found - 1) mod 16 + 1);
  end;

  { 075D }
  procedure FindFixturePage;
  begin
    if GameState^.Week < 16 then
      FixtureStart := 1
    else if GameState^.Week < 32 then
      FixtureStart := 17
    else if GameState^.Week < 48 then
      FixtureStart := 33
    else
      FixtureStart := 49;
  end;

begin
  MoveBytes(ClubOrder, Order, SizeOf(Order));
  SortForeignClubs;
  FindStartClub;
  if Mode = FixtureLists then
    FindFixturePage;
  Teams := Mode in [PickOwnClub, OtherTeams1, NextOpponent, OtherTeams];
  WithForeign := Mode in [OtherTeams1, NextOpponent, OtherTeams];
  repeat
    DrawClubList(First);
    Club := ClubOrder[Word(Line + First - 1)];
    CanApply := (ArchiveOpen = 0) and (Mode = OtherTeams) and (Word(Line + First - 1) < 81) and not IsManaged(Club);
    if Mode = FixtureLists then
      DrawFixtureList(Club)
    else if Mode = TeamHistories then
      ShowTeamHistory(Club)
    else if Teams then
      DrawTeamSheet(Club, Mode = PickOwnClub);
    if Mode = PickOwnClub then
      DrawManagerNumber
    else if CanApply then
      DrawScreen(ApplyForJobKeys, WorkPage);
    Highlight(Line + 4, 2, 17);
    ShowWorkPage;
    ReadKey;
    Done := KeyCode = KeyEscape;
    case KeyCode of
      KeyPageUp:
        if Mode <> FixtureLists then
          Line := 1
        else if FixtureStart <> 1 then
          Dec(FixtureStart, 16);
      KeyPageDown:
        if Mode <> FixtureLists then
          Line := 16
        else if FixtureStart <> 49 then
          Inc(FixtureStart, 16);
      KeyUp, KeyDown:
        StepByteRound(Line, 16);
      KeyLeft:
        if First <> 1 then
          Dec(First, 16)
        else
          First := LastClubPage[Ord(WithForeign)];
      KeyRight:
        if LastClubPage[Ord(WithForeign)] <> First then
          Inc(First, 16)
        else
          First := 1;
      KeyHome:
        First := 1;
      KeyEnd:
        First := LastClubPage[Ord(WithForeign)];
      KeyEnter:
        if Mode = PickOwnClub then
          ChooseClub(Club, Done)
        else if Mode = TeamHistories then
          Done := True
        else if Mode = FixtureLists then
          ToggleMarked(Club)
        else if CanApply then
          if AcceptJob(Club) then
            Done := True;
      KeyInsert:
        if Teams then
          NextClubView;
      KeySwitchDisplay:
        SwitchDisplay;
      KeySpace:
        if Mode = PickOwnClub then
          ShowSkills(Clubs^[Club], 0)
        else
          ShowSquad(Club);
    end;
  until Done;
  MoveBytes(Order, ClubOrder, SizeOf(Order));
end;

{ ---- Transfer history ---- }

{ 0F7B. Seven lines on a page; Enter opens the histories of the clubs. }
procedure ShowTransfers;
var
  First, Last: Integer;
  I: Word;

  { 0C1E }
  procedure DrawTransfers;
  var
    Row, I, Bottom, Year, Column: Word;
    T: ^TTransfer;
    Position: ^Word;                 { where the stored screen for one line goes }
    S, Part: string;
  begin
    DrawScreen(TransferHistoryScreen, WorkPage);
    Row := 3;
    Position := @TransferEntryBox;
    Position^ := (Row - 1) * 80 + 2;
    Bottom := Word(First + 6);
    for I := Word(First) to Bottom do
    begin
      if LongInt(I) > LongInt(Last) then
        Continue;
      T := @ManagerBlocks^[GameState^.ActiveManager, I];
      if T^.AgeThen <= 14 then
        Continue;
      DrawScreen(TransferEntryBox, WorkPage);
      Year := Word(LeagueYear + T^.Season);
      NumberText(S, Word(Year - 2));
      GetShortYear(Part, Word(Year - 1));
      S := S + '/' + Part;
      DrawTextIn(SaleColours[T^.Kind], S, Byte(Row), 2, WorkPage);
      NumberText(S, T^.Week);
      DrawText(S, Byte(Row), 16, WorkPage);
      DrawText(SaleWords[T^.Kind], Byte(Row), 19, WorkPage);
      S[0] := #1;
      S[1] := T^.Initial;
      DrawText(S, Byte(Row), 26, WorkPage);
      Surname(S, T^.Player);
      DrawText(S, Byte(Row), 28, WorkPage);
      DrawText(FromToWords[T^.Kind], Byte(Row), 39, WorkPage);
      DrawText(ClubNames^[T^.Club], Byte(Row), 44, WorkPage);
      GetMoneyText(S, T^.Price);
      DrawText(S, Byte(Row), 64, WorkPage);
      NumberText(S, T^.AgeThen);
      DrawText(S, Byte(Row + 1), 10, WorkPage);
      NumberText(S, T^.Games);
      DrawText(S, Byte(Row + 1), 24, WorkPage);
      NumberText(S, T^.Goals);
      if T^.Position = 0 then
        S := '(' + S + ')';
      DrawText(S, Byte(Row + 1), 35, WorkPage);
      Column := PercentColumns[Ord(T^.Position = 0)];
      ShowPercentage(T^.Position, T^.Goals, T^.Games, Row + 1, Byte(Column));
      DrawTextIn(PositionColours[T^.Position], PositionNames[T^.Position], Byte(Row + 1), 60, WorkPage);
      Inc(Row, 3);
      Inc(Position^, 240);
    end;
  end;

begin
  Last := 0;
  for I := 1 to 500 do
    if ManagerBlocks^[GameState^.ActiveManager, I].Season <> 0 then
      Last := I;
  First := 1;
  repeat
    DrawTransfers;
    ShowWorkPage;
    ReadKey;
    case KeyCode of
      KeyPageUp:
        if First > 7 then
          Dec(First, 7)
        else
          First := 1;
      KeyPageDown:
        if First + 7 < Last - 6 then
          Inc(First, 7)
        else
          First := Integer(Max(1, Last - 6));
      KeyHome:
        First := 1;
      KeyEnd:
        First := Integer(Max(1, Last - 6));
      KeyEnter:
        BrowseClubs(TeamHistories);
    else
      StepInteger(First, Word(Max(1, Last - 6)));
    end;
  until KeyCode = KeyEscape;
  SetKeyCode(0);
end;

{ ---- Game configuration ---- }

{ 10BF. Watch match and the four options behind it. }
procedure Configure;
var
  Switches: ^TBytes;
  I: Word;

  { 108F }
  procedure DrawSwitch(State: ShortInt; Row: Byte);
  var
    S: string[1];
  begin
    S[0] := #1;
    S[1] := Chr(SwitchMarks[State]);
    DrawTextIn($E, S, Row, 79, WorkPage);
  end;

begin
  Switches := @GameState^.WatchMatch;
  DrawScreen(BlankBottomLine, WorkPage);
  repeat
    DrawScreen(ConfigurationScreen, WorkPage);
    Highlight(SwitchRows[SwitchLine], 58, 20);
    for I := 1 to 5 do
      DrawSwitch(ShortInt(Switches^[I]), SwitchRows[I]);
    DrawSwitch(1, SwitchRows[6]);
    ShowAndStep(SwitchLine, 6);
    if KeyCode = KeyEnter then
      if SwitchLine = 6 then
        SetKeyCode(KeyEscape)
      else
        Switches^[SwitchLine] := Ord(Switches^[SwitchLine] = 0);
  until KeyCode = KeyEscape;
end;

{ ---- The panel beside the menus ---- }

{ 1197. The next opponent's games are marked as a side effect. }
procedure DrawManagerPanel;
var
  Club, Week, Venue: Word;
  S, Part: string;
begin
  DrawScreen(ManagerPanelScreen, WorkPage);
  Club := ManagerClubs[GameState^.ActiveManager];
  DrawTextIn(7, StaffNames^[GameState^.ManagerStaff[GameState^.ActiveManager]], 5, 3, WorkPage);
  if Club = 0 then
    Exit;
  GetMoneyText(S, Managers^[GameState^.ActiveManager].Funds);
  DrawText(S, 7, 3, WorkPage);
  DrawClubName(Club, 3, 3);
  NumberText(S, Clubs^[Club].Place);
  DrawRight(S, 8, 17, WorkPage);
  NumberText(S, Word(GameState^.Season + LeagueYear - 2));
  GetShortYear(Part, Word(GameState^.Season + LeagueYear - 1));
  S := S + '/' + Part;
  DrawRightIn($B, S, 9, 17, WorkPage);
  Week := GameState^.Week + 1;
  GetCompetitionText(S, Fixtures^[Club, Week].Kind, Byte(Week));
  DrawTextIn(5, S, 21, 2, WorkPage);
  if IsFreeWeek(Club, Week) then
    Exit;
  Club := Fixtures^[Club, Week].Opponent;
  Clubs^[Club].Marked := 1;
  DrawClubName(Club, 13, 3);
  DrawText(StaffNames^[Clubs^[Club].Staff[0]], 15, 3, WorkPage);
  DrawText(DivisionNames[Clubs^[Club].Division], 17, 3, WorkPage);
  if Clubs^[Club].Division < 5 then
  begin
    NumberText(S, Clubs^[Club].Place);
    DrawRight(S, 18, 17, WorkPage);
  end;
  Club := ManagerClubs[GameState^.ActiveManager];
  Venue := Fixtures^[Club, Week].Venue and $F;
  DrawRightIn(5, VenueNames[Venue], 22, 17, WorkPage);
end;

{ 144B }
procedure DrawUnemployed;
begin
  DrawScreen(SackedScreen, WorkPage);
  if GameState^.JobOffers[GameState^.ActiveManager] = 0 then
    DrawScreen(NoInterestBox, WorkPage)
  else
  begin
    DrawScreen(WantToHireBox, WorkPage);
    DrawClubName(GameState^.JobOffers[GameState^.ActiveManager], 14, 29);
  end;
end;

{ ---- Season history ---- }

{ 14E2. Saves the game, loads the file of an old season and shows it with a small menu, then loads the game again. }
procedure BrowseSeason(Name: string12);
var
  Done: Boolean;
  Manager: Byte;
  S: string;
begin
  if ReportIf(not OpenNamedFile(Name), 'Cannot find seasonal info for this year...') then
    Exit;
  Done := False;
  SaveGame;
  Manager := GameState^.ActiveManager;
  LoadSeason(Name);
  GameState^.ActiveManager := Manager;
  ArchiveOpen := 1;
  repeat
    DrawScreen(StoredSeasonScreen, WorkPage);
    DrawScreen(GameNameBox, WorkPage);
    GetBaseName(S);
    DrawTextIn($B, S, 2, 71, WorkPage);
    Highlight(ArchiveRows[ArchiveLine], 59, 20);
    DrawManagerPanel;
    ClearBoxIn(0, 1, 19, 11, 23, WorkPage);
    if ManagerClubs[GameState^.ActiveManager] = 0 then
      DrawUnemployed
    else
      DrawClubView(ManagerClubs[GameState^.ActiveManager], 1);
    DrawScreen(EscapeExitsLine, WorkPage);
    DrawScreen(ChangeKeyLabel, WorkPage);
    ShowAndStep(ArchiveLine, 7);
    if KeyCode = KeyEscape then
      Done := True
    else if KeyCode = KeyInsert then
      NextClubView
    else if KeyCode = KeyEnter then
      case ArchiveLine of
        1: ShowLeagueTables(True);
        2: ShowCupResults;
        3: BrowseClubs(FixtureLists);
        4: ShowStatistics;
        5: ShowTransfers;
        6: BrowseClubs(OtherTeams);
        7: Done := True;
      end;
  until Done;
  SetKeyCode(0);
  TNibbles(KeyCopy)[0] := 0;
  CloseFile;
  LoadSeason(GamePath.Name);
  CloseFile;
  ArchiveOpen := 0;
end;

{ 1A67 }
procedure ShowSeasons;
var
  Index, Count: Byte;
  I: Word;
  S, Part: string;

  function OwnClub: Byte;
  var
    Manager: Word;
  begin
    Manager := GameState^.ActiveManager;
    OwnClub := SeasonRecords^[Index].Own[Manager].Club;
  end;

  { 16B7. The round reached; in the final, the winner's word. }
  procedure GetStageText(var S: string15; Round: Word; Cup: Byte);
  var
    Stage: Word;
    Winner, Own: Byte;
  begin
    if (Cup >= 3) and (Cup <= 4) then
      Stage := Word(Round + 2)
    else if Cup <> 6 then
      Stage := CupStages[Round]
    else
      Stage := CupStages6[Round];
    if Stage = 8 then
    begin
      Winner := SeasonRecords^[Index].Finalists[Cup, 1];
      Own := OwnClub;
      if Winner = Own then
        Stage := 10;
    end;
    S := CupStageNames[Stage];
  end;

  { 175A. The manager's own club in white. }
  procedure DrawHonour(Club, Colour, Row, Column: Word);
  begin
    DrawClubName(0, Byte(Row), Byte(Column));
    if OwnClub = Club then
      TextColour := $F
    else
      TextColour := Colour;
    DrawText(ClubNames^[Club], Byte(Row), Byte(Column), WorkPage);
  end;

  { 17DC }
  procedure DrawSeason;
  var
    Season: ^TSeasonRecord;
    Own: ^TOwnSeason;
    Cup, Side, Division: ShortInt;
    Place: Word;
    Stage: string15;
  begin
    Season := @SeasonRecords^[Index];
    NumberText(S, Word(Season^.Year - 3));
    GetShortYear(Part, Word(Season^.Year - 2));
    S := S + '/' + Part;
    DrawTextIn($E, S, 1, 74, WorkPage);
    for Cup := 3 to 8 do
      if Cup <> 5 then
        for Side := 0 to 1 do
          DrawHonour(Season^.Finalists[Cup, Side], Season^.FinalColours[Cup, Side], CupRows[Cup], FinalistColumns[Side]);
    for Division := 0 to 4 do
    begin
      DrawTextIn(DivisionColours[Division], DivisionNames[Division], Byte(Division + 17), 5, WorkPage);
      for Place := 1 to 3 do
        DrawHonour(Season^.TopThree[Division, Place], DivisionColours[Division], Division + 17, TopThreeColumns[Place]);
    end;
    Own := @Season^.Own[GameState^.ActiveManager];
    if Own^.Club = 0 then
      Exit;
    DrawHonour(Own^.Club, $F, 4, 59);
    NumberText(S, Own^.Place);
    DrawRightIn(DivisionColours[Own^.Division], S, Byte(Own^.Division + 17), 76, WorkPage);
    for Cup := 3 to 8 do
      if (Own^.CupStages[Cup] <> 0) and (Cup <> 5) then
      begin
        GetStageText(Stage, Own^.CupStages[Cup], Cup);
        DrawText(Stage, CupRows[Cup], 59, WorkPage);
      end;
  end;

begin
  Count := 0;
  for I := 1 to 30 do
    if SeasonRecords^[I].TopThree[0, 1] <> 0 then
      Inc(Count);
  if ReportIf(Count = 0, PShortString(@NoHistoryText)^) then
    Exit;
  Index := 1;
  repeat
    DrawScreen(SeasonHistoryScreen, WorkPage);
    DrawSeason;
    ShowWorkPage;
    ReadKey;
    if KeyCode = KeyEnter then
    begin
      GetBaseName(S);
      GetShortYear(Part, Word(SeasonRecords^[Index].Year - 2));
      S := S + '.' + Part;
      BrowseSeason(S);
    end
    else
      StepByte(Index, Count);
  until KeyCode = KeyEscape;
end;

{ ---- The main menu ---- }

{ 1B52. It never returns; QuitGame ends the program. Line 1 is the next manager's turn or plays the week,
  line 2 goes back to the first manager. }
procedure MainMenu; [public, alias: 'MainMenu'];
var
  Club: Word;
  S: string;
begin
  repeat
    DrawScreen(MainMenuScreen, WorkPage);
    DrawScreen(GameNameBox, WorkPage);
    if GameState^.ManagerCount = 1 then
      DrawScreen(NextGameBox, WorkPage)
    else if GameState^.ActiveManager = 1 then
      DrawScreen(NextPlayerBox, WorkPage)
    else
      DrawScreen(NextGameOrPreviousBox, WorkPage);
    GetBaseName(S);
    DrawTextIn($B, S, 2, 71, WorkPage);
    Highlight(MenuLine + 4, 59, 20);
    DrawManagerPanel;
    Club := ManagerClubs[GameState^.ActiveManager];
    if Club = 0 then
      DrawUnemployed
    else
      DrawClubView(Club, 1);
    Club := ManagerClubs[GameState^.ActiveManager];
    if Club = 0 then
      DrawScreen(BlankBottomLine, WorkPage)
    else
      DrawScreen(ClubKeysLine, WorkPage);
    ShowAndStep(MenuLine, 18);
    if KeyCode = KeySpace then
    begin
      MenuLine := 3;
      SetKeyCode(KeyEnter);
    end;
    if (MenuLine = 2) and (GameState^.ActiveManager <> 2) then
      PutKey(KeyCode)                { the line is not there: the same step again }
    else if KeyCode = KeyQuit then
      QuitGame
    else if KeyCode = KeySave then
      SaveGame
    else if KeyCode = KeyInsert then
      NextClubView
    else if (UpperCase(Chr(KeyCode)) = 'T') and (Club <> 0) then
      EditTactics(Club)
    else if KeyCode = KeyEnter then
      case MenuLine of
        1:
          if (GameState^.ManagerCount = 1) or (GameState^.ActiveManager = 2) then
          begin
            PlayWeek;
            if GameState^.Options[2] then
              PutKey(KeySave);
          end
          else
            Inc(GameState^.ActiveManager);
        2:
          begin
            Dec(GameState^.ActiveManager);
            MenuLine := 1;
          end;
        3:
          if Club <> 0 then
            ManageSquad(1);
        4:
          if Club <> 0 then
            if not ReportIf(IsFreeWeek(Club, GameState^.Week + 1), 'No game this week') then
              BrowseClubs(NextOpponent);
        5: ShowTransferMarket;
        6: UseScout;
        7:
          if Club <> 0 then
            ShowNewStaff;
        8: ShowLeagueTables(True);
        9: ShowLeagueResults(GameState^.Week, False);
        10: ShowCupResults;
        11: ShowWeekFixtures(GameState^.Week + 1);
        12: BrowseClubs(FixtureLists);
        13: ShowStatistics;
        14: ShowTransfers;
        15: ShowSeasons;
        16: BrowseClubs(OtherTeams);
        17: Configure;
        18: ShowCashflow;
      end;
  until False;
end;

end.
