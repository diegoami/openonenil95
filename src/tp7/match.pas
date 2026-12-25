{ The match, original segment 0AB5, for Turbo Pascal 7.0. So far only the routines other units call, without their code. }
unit Match;
{$G+,S-,R-,I-,B-,V-}
interface

uses
  Dos, Crt, GameData, Studio, Helpers, World, Screens, Compet, MatchAux;

const
  {$CONSTANTS 037E 0D18}

procedure DrawPlayerPanel(Player: Word);
procedure DrawTeamSheet(Club: Word; Selecting: Boolean);
procedure EditTactics(Club: Word);
procedure ManageSquad(Mode: Byte);
procedure PlayGames(Week: Word);
procedure ShowSkills(var Squad: TSquad; Mode: Byte);
function FindReserve(Player: Word; var Squad: TSquad): Word;
function MakeContract(Player: Word; Price: LongInt): Boolean;

implementation

procedure DrawTeamSheet(Club: Word; Selecting: Boolean);
begin
end;

procedure EditTactics(Club: Word);
begin
end;

procedure ManageSquad(Mode: Byte);
begin
end;

procedure PlayGames(Week: Word);
begin
end;

procedure ShowSkills(var Squad: TSquad; Mode: Byte);
begin
end;

procedure DrawPlayerPanel(Player: Word);
begin
end;

function FindReserve(Player: Word; var Squad: TSquad): Word;
begin
end;

function MakeContract(Player: Word; Price: LongInt): Boolean;
begin
end;

end.
