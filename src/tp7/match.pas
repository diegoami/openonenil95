{ The match, original segment 0AB5, for Turbo Pascal 7.0. So far only the routines other units call, without their code. }
unit Match;
{$G+,S-,R-,I-,B-,V-}
interface

uses
  Dos, Crt, GameData, Studio, Helpers, World, Screens, Compet, MatchAux;

procedure DrawPlayerPanel(Player: Word);
function FindReserve(Player: Word; var Squad: TSquad): Word;
function MakeContract(Player: Word; Price: LongInt): Boolean;

implementation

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
