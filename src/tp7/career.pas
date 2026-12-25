{ The manager's desk: the whole of original unit 0005, for Turbo Pascal 7.0.

  The main menu, the start of a new game for each manager, the club browser, the transfer and season histories, a
  stored season, and the game configuration. }
unit Career;
{$G+,S-,R-,I-,B-,V-}
interface

uses
  Dos, GameData, Studio, Helpers, World, Screens, Compet, MatchAux, Match, Finance, Season;

const
  LastClubPage: array[0..1] of Byte = (65, 161);  { first line of the last page, without and with foreign clubs }
  SaleWords: array[0..1] of string[6] = ('bought', 'sold');
  SaleColours: array[0..1] of Byte = (2, 4);  { by TTransfer.Kind }
  FromToWords: array[0..1] of string[4] = ('from', 'to');
  PercentColumns: array[0..1] of Byte = (47, 49);  { goalkeeper last }
  SwitchLine: Byte = 1;              { line of the Game configuration menu }
  SwitchRows: array[1..6] of Byte = (8, 10, 12, 14, 16, 18);  { rows of its lines }
  ArchiveLine: Byte = 1;             { line of the stored season menu }
  ArchiveRows: array[1..7] of Byte = (7, 9, 11, 13, 15, 17, 19);  { rows of its lines }
  CupStageNames: array[1..10] of string[13] =
    ('Round 1', 'Round 2', 'Round 1', 'Round 2', 'Round 3', 'Quarter Final', 'Semi Final', 'Runners-up',
    'Group Stage', 'WINNERS');
  CupStages: array[1..10] of Byte = (1, 1, 2, 2, 6, 6, 7, 7, 8, 8);  { index of CupStageNames by round }
  CupStages6: array[1..10] of Byte = (1, 1, 2, 2, 9, 9, 9, 9, 9, 9);  { the same for competition 6 }
  CupRows: array[1..8] of Byte = (8, 0, 13, 12, 0, 6, 7, 8);  { rows of the season history by competition }
  FinalistColumns: array[0..1] of Byte = (41, 23);  { runner-up and winner }
  TopThreeColumns: array[1..4] of Byte = (23, 41, 59, 0);
  MenuLine: Byte = 1;                { line of the main menu }
const
  FixtureStart: Byte = 1;            { first week of the fixture list }

{ Mode 0 chooses a manager's own club, 2 shows fixtures, 3 histories, 4 the next opponent, 5 the clubs with a job. }
procedure BrowseClubs(Mode: Byte);
procedure StartManagers;
procedure MainMenu;

implementation

const
  No = False;                        { two conditions of the club browser that are switched off, }
  Yes = True;                        { and one that is on, when the program is compiled }

{ ---- Clubs ---- }

{ 0002 }
procedure EditStaffName(Number, Row, Column: Word; Name: String12; Nation: Byte);
var
  Text: String12;
begin
  Text := Chr(StaffInitials^[Number]) + ' ' + StaffNames^[Number];
  if Row = 0 then
    Text := Name
  else
    EditLine(Text, 12, Column, Column + 12, Row);
  StaffInitials^[Number] := Ord(Text[1]);
  Delete(Text, 1, Byte(Text[2] = ' ') + 1);
  StaffNames^[Number][1] := UpCase(StaffNames^[Number][1]);
  StaffNames^[Number] := Text;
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
  with GameState^ do
  begin
    Done := not ReportIf((ActiveManager = 2) and (ManagerClubs[1] = Club), 'You can''t choose the same team');
    if Done then
      ManagerClubs[ActiveManager] := Club;
  end;
end;

{ 01D0 }
function AcceptJob(Club: Word): Boolean;
var
  I: Word;
begin
  with GameState^ do
  begin
    AcceptJob := False;
    if ReportIf((JobOffers[ActiveManager] <> Club) and not WouldEmploy(ManagerStaff[ActiveManager], Club),
      ClubNames^[Club] + ' are not interested') or not Confirm(ClubNames^[Club] + ' agree to employ you - ok') then
      Exit;
    for I := 1 to 2 do
      if JobOffers[I] = Club then
        JobOffers[I] := 0;
    TakeJob(ActiveManager, Club);
    AcceptJob := True;
  end;
end;

{ 02CA }
procedure DrawFixtureList(Club: Word);
var
  Week, Row, I: Word;
  Found: Boolean;
  Amount: LongInt;
begin
  DrawScreen(FixtureListScreen, WorkPage);
  DrawScreen(FixtureListKeys, WorkPage);
  DrawScreen(EscapeExitsLine, WorkPage);
  if FixtureStart < 47 then
    FillColour(WorkPage^[21, 25], 14, 4);
  if FixtureStart > 1 then
    FillColour(WorkPage^[21, 30], 14, 4);
  Row := 4;
  for Week := FixtureStart to Min(FixtureStart + 15, WeekCount) do
    with Fixtures^[Club][Week] do
    begin
      if (GameState^.Week + 1 = Week) and (Clubs^[Club].Marked <> 0) then
        DrawTextIn(15, #251, Row, 23, WorkPage);
      Found := False;
      for I := 1 to 2 do
        if ManagerLogs^[I][Week].Club = Club then
          with ManagerLogs^[I][Week] do
          begin
            Found := True;
            Amount := Thousands;
            Amount := Rest + Amount * 1000;
            DrawRightIn(WeekColours[Ord(WeekKinds[Week] = 0)], MoneyText(Amount), Row, 30, WorkPage);
          end;
      if not Found then
        DrawWeekDate(Week, Row, 29);
      DrawText(CompetitionText(Kind, Week), Row, 56, WorkPage);
      if Opponent <> 0 then
      begin
        DrawClubName(Opponent, Row, 32);
        DrawText(VenueNames[Venue and $F], Row, 48, WorkPage);
      end;
      if (Venue and $F0) shr 4 > 1 then
        DrawResult(Results^[Club][Week], Row, 76);
      Inc(Row);
    end;
end;

{ 060F }
procedure SortForeignClubs;
var
  I: Word;

  { 0540. By nation. }
  procedure SortClubs(First, Last: Word);
  var
    I, J, Kept: Word;
    Middle: Byte;
  begin
    I := First;
    J := Last;
    Middle := ClubNations^[ClubOrder[(First + Last) shr 1]];
    repeat
      while ClubNations^[ClubOrder[I]] < Middle do
        Inc(I);
      while ClubNations^[ClubOrder[J]] > Middle do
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
      SortClubs(First, J);
    if I < Last then
      SortClubs(I, Last);
  end;

begin
  for I := 80 to ClubCount do
    if not InLeagueNation(ClubOrder[I]) then
    begin
      SortClubs(I, ClubCount);
      Exit;
    end;
end;

{ 07A1 }
procedure BrowseClubs(Mode: Byte);
var
  Done, HasTeam, Waiting: Boolean;
  AllClubs, CanApply: Boolean;
  First, Club, Unused: Word;
  Line: Byte;
  Kept: TClubBytes;
  UnusedText: string;

  { 0645 }
  procedure DrawManagerNumber;
  begin
    DrawScreen(SelectTeamPlayerLabel, WorkPage);
    DrawTextIn(79, NumberString(GameState^.ActiveManager), 25, 78, WorkPage);
  end;

  { 0685 }
  procedure FindStartClub;
  var
    Club, Place, I: Word;
  begin
    with GameState^ do
    begin
      First := 1;
      Line := 1;
      if Mode = 4 then
        Club := Fixtures^[ManagerClubs[ActiveManager]][Week + 1].Opponent
      else
        Club := ManagerClubs[ActiveManager];
      if Club = 0 then
        First := 17
      else
      begin
        Place := 0;
        for I := 1 to ClubCount do
          if ClubOrder[I] = Club then
            Place := I;
        if Place = 0 then
          Exit;
        First := (Place - 1) shr 4 * 16 + 1;
        Line := (Place - 1) mod 16 + 1;
      end;
    end;
  end;

  { 075D }
  procedure FindFixturePage;
  begin
    with GameState^ do
      if Week < 16 then
        FixtureStart := 1
      else if Week < 32 then
        FixtureStart := 17
      else if Week < 48 then
        FixtureStart := 33
      else
        FixtureStart := 49;
  end;

begin
  MoveBytes(ClubOrder, Kept, SizeOf(Kept));
  SortForeignClubs;
  Waiting := False;
  FindStartClub;
  if Mode = 2 then
    FindFixturePage;
  HasTeam := Mode in [0..1, 4..5];
  AllClubs := No or (Mode in [1, 4..5]);
  repeat
    DrawClubList(First);
    Club := ClubOrder[Line + First - 1];
    CanApply := (ArchiveOpen = 0) and (Mode = 5) and (Line + First - 1 < 81) and not IsManaged(Club);
    if Mode = 2 then
      DrawFixtureList(Club)
    else if Mode = 3 then
      ShowTeamHistory(Club)
    else if HasTeam then
      DrawTeamSheet(Club, (No and (ClubView <> 3)) or (Mode = 0));
    if Mode = 0 then
      DrawManagerNumber
    else if CanApply then
      DrawScreen(ApplyForJobKeys, WorkPage);
    Highlight(Line + 4, 2, 17);
    VisiblePage^ := WorkPage^;
    ReadKey;
    Done := Yes and (KeyCode = 1);
    if Waiting and (KeyCode = 1) then
      Waiting := False;
    case Ord(UpCase(Chr(KeyCode))) of
      11:
        if Mode <> 2 then
          Line := 1
        else if FixtureStart <> 1 then
          Dec(FixtureStart, 16);
      12:
        if Mode <> 2 then
          Line := 16
        else if FixtureStart <> 49 then
          Inc(FixtureStart, 16);
      5, 6: StepByteRound(Line, 16);
      7:
        if First <> 1 then
          Dec(First, 16)
        else
          First := LastClubPage[Ord(AllClubs)];
      8:
        if LastClubPage[Ord(AllClubs)] <> First then
          Inc(First, 16)
        else
          First := 1;
      9: First := 1;
      10: First := LastClubPage[Ord(AllClubs)];
      2:
        if Mode = 0 then
          ChooseClub(Club, Done)
        else if Mode = 3 then
          Done := True
        else if Mode = 2 then
          ToggleMarked(Club)
        else if CanApply then
          if AcceptJob(Club) then
            Done := True;
      13:
        if HasTeam then
          NextClubView;
      4: SwitchDisplay;
      32:
        if Mode = 0 then
          ShowSkills(Clubs^[Club].Squad, 0)
        else
          ShowSquad(Club);
      83: ;
      77: ;
      89: ;
      210: ;
      203: ;
      207: ;
    end;
  until Done;
  MoveBytes(Kept, ClubOrder, SizeOf(Kept));
end;

{ ---- A new game ---- }

{ 0AA0 }
procedure EnterManager(Number: Word);
var
  Nation: ^Byte;
  Chosen: Byte;
begin
  DrawScreen(EnterNameBox, WorkPage);
  DrawScreen(NameHintLine, WorkPage);
  VisiblePage^ := WorkPage^;
  EditStaffName(Number, 23, 4, '', 0);
  DrawScreen(SelectNationalityBox, WorkPage);
  DrawScreen(BlankBottomLine, WorkPage);
  VisiblePage^ := WorkPage^;
  Nation := @StaffNations^[Number];
  Nation^ := LeagueNation;
  Chosen := ChooseNation(Nation^);
  if Chosen <> 0 then
    Nation^ := Chosen;
end;

{ 0B57 }
procedure StartManagers;
begin
  with GameState^ do
  begin
    ActiveManager := 0;
    repeat
      Inc(ActiveManager);
      BrowseClubs(0);
      if ManagerClubs[ActiveManager] = 0 then
        Halt;
      ManagerStaff[ActiveManager] := Clubs^[ManagerClubs[ActiveManager]].Staff[0];
      EnterManager(ManagerStaff[ActiveManager]);
      Clubs^[ManagerClubs[ActiveManager]].Marked := 1;
      StartAtClub(ActiveManager);
    until ActiveManager = ManagerCount;
    ActiveManager := 1;
  end;
end;

{ ---- Transfer history ---- }

{ 0F7B }
procedure ShowTransfers;
var
  Last, First: Integer;
  I: Word;

  { 0C1E. Seven lines on a page. A stored screen begins with its place on the page. }
  procedure DrawTransfers;
  var
    I, Row: Word;
    ScreenPlace: ^Word;
  begin
    DrawScreen(TransferHistoryScreen, WorkPage);
    Row := 3;
    ScreenPlace := @TransferEntryBox;
    ScreenPlace^ := (Row - 1) * 80 + 2;
    for I := First to First + 6 do
      if I <= Last then
        with ManagerBlocks^[GameState^.ActiveManager, I] do
          if AgeThen > 14 then
          begin
            DrawScreen(TransferEntryBox, WorkPage);
            DrawTextIn(SaleColours[Kind], NumberString(LeagueYear + Season - 2) + '/' + ShortYear(LeagueYear + Season - 1),
              Row, 2, WorkPage);
            DrawText(NumberString(Week), Row, 16, WorkPage);
            DrawText(SaleWords[Kind], Row, 19, WorkPage);
            DrawText(Initial, Row, 26, WorkPage);
            DrawText(PlayerName(Player), Row, 28, WorkPage);
            DrawText(FromToWords[Kind], Row, 39, WorkPage);
            DrawText(ClubNames^[Club], Row, 44, WorkPage);
            DrawText(MoneyText(Price), Row, 64, WorkPage);
            DrawText(NumberString(AgeThen), Row + 1, 10, WorkPage);
            DrawText(NumberString(Games), Row + 1, 24, WorkPage);
            if Position = 0 then
              DrawText('(' + NumberString(Goals) + ')', Row + 1, 35, WorkPage)
            else
              DrawText(NumberString(Goals), Row + 1, 35, WorkPage);
            ShowPercentage(Position, Goals, Games, Row + 1, PercentColumns[Ord(Position = 0)]);
            DrawTextIn(PositionColours[Position], PositionNames[Position], Row + 1, 60, WorkPage);
            Inc(Row, 3);
            Inc(ScreenPlace^, 240);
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
    VisiblePage^ := WorkPage^;
    ReadKey;
    case KeyCode of
      11:
        if First > 7 then
          Dec(First, 7)
        else
          First := 1;
      12:
        if First + 7 < Last - 6 then
          Inc(First, 7)
        else
          First := Max(1, Last - 6);
      9: First := 1;
      10: First := Max(1, Last - 6);
      2: BrowseClubs(3);
    else
      StepInteger(First, Max(1, Last - 6));
    end;
  until KeyCode = 1;
  KeyCode := 0;
end;

{ ---- Configuration and panels ---- }

{ 10BF }
procedure Configure;
type
  TSwitches = array[1..5] of Boolean;
var
  Switches: ^TSwitches;
  I: Word;

  { 108F }
  procedure DrawSwitch(Value: Boolean; Row: Word);
  begin
    DrawTextIn(14, SwitchMarks[Value], Row, 79, WorkPage);
  end;

begin
  with GameState^ do
  begin
    Switches := @GameState^.WatchMatch;
    DrawScreen(BlankBottomLine, WorkPage);
    repeat
      DrawScreen(ConfigurationScreen, WorkPage);
      Highlight(SwitchRows[SwitchLine], 58, 20);
      for I := 1 to 5 do
        DrawSwitch(Switches^[I], SwitchRows[I]);
      DrawSwitch(True, SwitchRows[6]);
      ShowAndStep(SwitchLine, 6);
      if KeyCode = 2 then
        if SwitchLine = 6 then
          KeyCode := 1
        else
          Switches^[SwitchLine] := not Switches^[SwitchLine];
    until KeyCode = 1;
  end;
end;

{ 1197 }
procedure DrawManagerPanel;
var
  Club: Word;
begin
  with GameState^ do
  begin
    DrawScreen(ManagerPanelScreen, WorkPage);
    Club := ManagerClubs[ActiveManager];
    DrawTextIn(7, StaffNames^[ManagerStaff[ActiveManager]], 5, 3, WorkPage);
    if ManagerClubs[ActiveManager] = 0 then
      Exit;
    DrawText(MoneyText(Managers^[ActiveManager].Funds), 7, 3, WorkPage);
    DrawClubName(Club, 3, 3);
    DrawRight(NumberString(Clubs^[Club].Place), 8, 17, WorkPage);
    DrawRightIn(11, NumberString(Season + LeagueYear - 2) + '/' + ShortYear(Season + LeagueYear - 1), 9, 17, WorkPage);
    DrawTextIn(5, CompetitionText(Fixtures^[Club][Week + 1].Kind, Week + 1), 21, 2, WorkPage);
    if IsFreeWeek(Club, Week + 1) then
      Exit;
    Club := Fixtures^[Club][Week + 1].Opponent;
    Clubs^[Club].Marked := 1;
    DrawClubName(Club, 13, 3);
    DrawText(StaffNames^[Clubs^[Club].Staff[0]], 15, 3, WorkPage);
    DrawText(DivisionNames[Clubs^[Club].Division], 17, 3, WorkPage);
    if Clubs^[Club].Division < 5 then
      DrawRight(NumberString(Clubs^[Club].Place), 18, 17, WorkPage);
    DrawRightIn(5, VenueNames[Fixtures^[ManagerClubs[ActiveManager]][Week + 1].Venue and $F], 22, 17, WorkPage);
  end;
end;

{ 144B }
procedure DrawUnemployed;
begin
  with GameState^ do
  begin
    DrawScreen(SackedScreen, WorkPage);
    if JobOffers[ActiveManager] = 0 then
      DrawScreen(NoInterestBox, WorkPage)
    else
    begin
      DrawScreen(WantToHireBox, WorkPage);
      DrawClubName(JobOffers[ActiveManager], 14, 29);
    end;
  end;
end;

{ ---- Seasons ---- }

{ 14E2. The game is saved, the stored season loaded and looked at, and the game loaded again. }
procedure BrowseSeason(Name: String12);
var
  Kept: Byte;
  Done: Boolean;
begin
  if ReportIf(not OpenNamedFile(Name), 'Cannot find seasonal info for this year...') then
    Exit;
  Done := False;
  SaveGame;
  Kept := GameState^.ActiveManager;
  LoadSeason(Name);
  GameState^.ActiveManager := Kept;
  ArchiveOpen := 1;
  repeat
    DrawScreen(StoredSeasonScreen, WorkPage);
    DrawScreen(GameNameBox, WorkPage);
    DrawTextIn(11, BaseName, 2, 71, WorkPage);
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
    if KeyCode = 1 then
      Done := True
    else if KeyCode = 13 then
      NextClubView
    else if KeyCode = 2 then
      case ArchiveLine of
        1: ShowLeagueTables(True);
        2: ShowCupResults;
        3: BrowseClubs(2);
        4: ShowStatistics;
        5: ShowTransfers;
        6: BrowseClubs(5);
        7: Done := True;
      end;
  until Done;
  KeyCode := 0;
  Byte(KeyCopy) := 0;
  CloseFile;
  LoadSeason(GamePath.Name);
  CloseFile;
  ArchiveOpen := 0;
end;

{ 1A67 }
procedure ShowSeasons;
var
  Line, Count: Byte;
  I: Word;

  { 16B7 }
  function CupStageText(Stage: Word; Cup: ShortInt): String15;
  var
    Number: Word;
  begin
    with SeasonRecords^[Line] do
    begin
      if Cup in [3..4] then
        Number := Stage + 2
      else if Cup <> 6 then
        Number := CupStages[Stage]
      else
        Number := CupStages6[Stage];
      if (Number = 8) and (Finalists[Cup, 1] = Own[GameState^.ActiveManager].Club) then
        Number := 10;
      CupStageText := CupStageNames[Number];
    end;
  end;

  { 175A }
  procedure DrawHonour(Club, Colour, Row, Column: Word);
  begin
    with SeasonRecords^[Line] do
    begin
      DrawClubName(0, Row, Column);
      if Own[GameState^.ActiveManager].Club = Club then
        TextColour := 15
      else
        TextColour := Colour;
      DrawText(ClubNames^[Club], Row, Column, WorkPage);
    end;
  end;

  { 17DC }
  procedure DrawSeason;
  var
    Side, Cup, Level: ShortInt;
    I: Word;
  begin
    with SeasonRecords^[Line] do
    begin
      DrawTextIn(14, NumberString(Year - 3) + '/' + ShortYear(Year - 2), 1, 74, WorkPage);
      for Cup := 3 to 8 do
        if Cup <> 5 then
          for Side := 0 to 1 do
            DrawHonour(Finalists[Cup, Side], FinalColours[Cup, Side], CupRows[Cup], FinalistColumns[Side]);
      for Level := 0 to 4 do
      begin
        DrawTextIn(DivisionColours[Level], DivisionNames[Level], Byte(Level) + 17, 5, WorkPage);
        for I := 1 to 3 do
          DrawHonour(TopThree[Level, I], DivisionColours[Level], Byte(Level) + 17, TopThreeColumns[I]);
      end;
      with Own[GameState^.ActiveManager] do
      begin
        if Club = 0 then
          Exit;
        DrawHonour(Club, 15, 4, 59);
        DrawRightIn(DivisionColours[Division], NumberString(Place), Byte(Division) + 17, 76, WorkPage);
        for Cup := 3 to 8 do
          if (CupStages[Cup] <> 0) and (Cup <> 5) then
            DrawText(CupStageText(CupStages[Cup], Cup), CupRows[Cup], 59, WorkPage);
      end;
    end;
  end;

begin
  Count := 0;
  for I := 1 to 30 do
    if SeasonRecords^[I].TopThree[0, 1] <> 0 then
      Inc(Count);
  if ReportIf(Count = 0, 'No history available until ' + 'a full season is completed') then
    Exit;
  Line := 1;
  repeat
    DrawScreen(SeasonHistoryScreen, WorkPage);
    DrawSeason;
    VisiblePage^ := WorkPage^;
    ReadKey;
    if KeyCode = 2 then
      BrowseSeason(BaseName + '.' + ShortYear(SeasonRecords^[Line].Year - 2))
    else
      StepByte(Line, Count);
  until KeyCode = 1;
end;

{ ---- The menu ---- }

{ 1B52 }
procedure MainMenu;
var
  Unused: Word;
begin
  with GameState^ do
    repeat
      DrawScreen(MainMenuScreen, WorkPage);
      DrawScreen(GameNameBox, WorkPage);
      if ManagerCount = 1 then
        DrawScreen(NextGameBox, WorkPage)
      else if ActiveManager = 1 then
        DrawScreen(NextPlayerBox, WorkPage)
      else
        DrawScreen(NextGameOrPreviousBox, WorkPage);
      DrawTextIn(11, BaseName, 2, 71, WorkPage);
      Highlight(MenuLine + 4, 59, 20);
      DrawManagerPanel;
      if ManagerClubs[ActiveManager] = 0 then
        DrawUnemployed
      else
        DrawClubView(ManagerClubs[ActiveManager], 1);
      if ManagerClubs[ActiveManager] = 0 then
        DrawScreen(BlankBottomLine, WorkPage)
      else
        DrawScreen(ClubKeysLine, WorkPage);
      ShowAndStep(MenuLine, 18);
      if KeyCode = 32 then
      begin
        MenuLine := 3;
        KeyCode := 2;
      end;
      if (MenuLine = 2) and (ActiveManager <> 2) then
        PutKey(KeyCode)
      else if KeyCode = 210 then
        QuitGame
      else if KeyCode = 207 then
        SaveGame
      else if KeyCode = 13 then
        NextClubView
      else if (UpCase(Chr(KeyCode)) = 'T') and (ManagerClubs[ActiveManager] <> 0) then
        EditTactics(ManagerClubs[ActiveManager])
      else if KeyCode = 2 then
        case MenuLine of
          1:
            if (ManagerCount = 1) or (ActiveManager = 2) then
            begin
              PlayWeek;
              if GameState^.Options[2] then
                PutKey(207);
            end
            else
              Inc(ActiveManager);
          2:
            begin
              Dec(ActiveManager);
              MenuLine := 1;
            end;
          3:
            if ManagerClubs[ActiveManager] <> 0 then
              ManageSquad(1);
          4:
            if ManagerClubs[ActiveManager] <> 0 then
              if not ReportIf(IsFreeWeek(ManagerClubs[ActiveManager], Week + 1), 'No game this week') then
                BrowseClubs(4);
          5: ShowTransferMarket;
          6: UseScout;
          7:
            if ManagerClubs[ActiveManager] <> 0 then
              ShowNewStaff;
          8: ShowLeagueTables(True);
          9: ShowLeagueResults(Week, False);
          10: ShowCupResults;
          11: ShowWeekFixtures(Week + 1);
          12: BrowseClubs(2);
          13: ShowStatistics;
          14: ShowTransfers;
          15: ShowSeasons;
          16: BrowseClubs(5);
          17: Configure;
          18: ShowCashflow;
        end;
    until False;
end;

end.
