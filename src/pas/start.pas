{ The start of the program: the whole of original segments 0000, 2306 and 2307, as Pascal.

  Segment 0000 was the main program: Turbo Pascal calls the initialisation of each unit there, then the
  program's own statements follow. 2306 is a unit without any content, 2307 reserves the game's records. }
unit Start;
{$mode fpc}
{$calling pascal}
{$F+,Q-,R-,S-,B-}
interface

procedure ReserveRecords;
procedure EmptyUnit;
procedure ProgramEntry;

implementation

uses
  GameData, GameVars, StudioLib, Helpers, Career, Season, Compet, GameUnits;

procedure InitSystem; external name 'System_Init';
procedure InitStudio; external name 'Studio_Init';
procedure InitCrt; external name 'Crt_Init';

{ 2307:0000 }
procedure ReserveRecords; [public, alias: 'ReserveRecords'];
begin
  Reserve(Pointer(PlayerNameOffsets), SizeOf(TPlayerNameOffsets));
  Reserve(Pointer(PlayerInitials), SizeOf(TPlayerBytes));
  Reserve(Pointer(PlayerNations), SizeOf(TPlayerBytes));
  Reserve(Pointer(ClubNames), SizeOf(TClubNames));
  Reserve(Pointer(ClubNations), SizeOf(TClubBytes));
  Reserve(Pointer(Players), SizeOf(TPlayers));
  Reserve(Pointer(PlayerRecords), Word((PlayerCount + 1) * LongInt(SizeOf(TPlayerRecord))));
  Reserve(Pointer(Clubs), SizeOf(TClubs));
  Reserve(Pointer(LeagueTable), SizeOf(TLeagueTable));
  Reserve(Pointer(Fixtures), SizeOf(TFixtures));
  Reserve(Pointer(Results), SizeOf(TResults));
  Reserve(Pointer(GameState), SizeOf(TGameState));
  Reserve(Pointer(GroupTables), SizeOf(TGroupTables));
  Reserve(Pointer(SeasonRecords), SizeOf(TSeasonRecords));
  Reserve(Pointer(ClubHistories), SizeOf(TClubHistories));
  Reserve(Pointer(Managers), SizeOf(TManagers));
  Reserve(Pointer(Staff), SizeOf(TStaffTable));
  Reserve(Pointer(StaffNames), SizeOf(TStaffNames));
  Reserve(Pointer(StaffNations), SizeOf(TStaffBytes));
  Reserve(Pointer(StaffInitials), SizeOf(TStaffBytes));
  Reserve(Pointer(ManagerLogs), SizeOf(TManagerLogs));
  Reserve(Pointer(ManagerBlocks), SizeOf(TManagerBlocks));
end;

{ 2306:0000 }
procedure EmptyUnit; [public, alias: 'EmptyUnit'];
begin
end;

{ 0000:0000. DOS starts the program here. System's initialisation sets DS, so nothing may use it before. }
procedure ProgramEntry; [public, alias: 'Program_Entry'];
begin
  InitSystem;
  InitStudio;
  InitCrt;
  InitHelpers;
  ReserveRecords;
  EmptyUnit;
  InitGameFiles;
  InitMatchPages;
  if not OpenGame then
  begin
    ShowHangOn;
    SetUpNewGame;
    StartManagers;
  end;
  MainMenu;
  HaltProgram(0);
end;

end.
