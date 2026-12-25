{ One-Nil 95: the program, original segment 0000, for Turbo Pascal 7.0. }
program OneNil95;
{$G+,S-,R-,I-,B-,V-}
uses
  Dos, GameData, Studio, Crt, Helpers, World, Screens, Compet, MatchAux, Match, Finance, Season, Career;

begin
  if not OpenGame then
  begin
    ShowHangOn;
    SetUpNewGame;
    StartManagers;
  end;
  MainMenu;
end.
