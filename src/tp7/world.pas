{ The game's records and tables, original segment 2307, for Turbo Pascal 7.0. The types are those of
  src/pas/gamedata.pas; tools/turbo.py puts names, types and values in from config/data.tsv and the listing of the data
  segment. The initialisation reserves the records. }
unit World;
{$G+,S-,R-,I-,B-,V-}
interface

uses
  GameData, Studio, Helpers;

const
  {$CONSTANTS 8606 A2A6}

var
  {$VARIABLES D790 DD58}

implementation

{ 0000 }
begin
  Reserve(Pointer(PlayerNameOffsets), SizeOf(TPlayerNameOffsets));
  Reserve(Pointer(PlayerInitials), SizeOf(TPlayerBytes));
  Reserve(Pointer(PlayerNations), SizeOf(TPlayerBytes));
  Reserve(Pointer(ClubNames), SizeOf(TClubNames));
  Reserve(Pointer(ClubNations), SizeOf(TClubBytes));
  Reserve(Pointer(Players), SizeOf(TPlayers));
  Reserve(Pointer(PlayerRecords), SizeOf(TPlayerRecords));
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
end.
