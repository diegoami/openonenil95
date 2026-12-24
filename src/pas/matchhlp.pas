{ Pure helpers of the match unit at 1994, as Pascal: 081B, 084B and 0DAE.
  Same calling convention, widths and results as the original; the bytes differ. }
unit MatchHlp;
{$mode fpc}
{$F+,Q-,R-,S-,B-}
interface

type
  { A place on the pitch in display steps from the centre, as the match packs it into one word. }
  TPlace = packed record
    Across, Along: ShortInt;
  end;

function Within39x9(Place: TPlace): Boolean;
function Within37x8(Place: TPlace): Boolean;
function Clamp1To32(Value: ShortInt): ShortInt;

implementation

function Within39x9(Place: TPlace): Boolean; [public, alias: 'Pitch_Within39x9'];
begin
  Within39x9 := (Abs(Integer(Place.Across)) <= 9) and (Abs(Integer(Place.Along)) <= 39);
end;

function Within37x8(Place: TPlace): Boolean; [public, alias: 'Pitch_Within37x8'];
begin
  Within37x8 := (Abs(Integer(Place.Across)) <= 8) and (Abs(Integer(Place.Along)) <= 37);
end;

function Clamp1To32(Value: ShortInt): ShortInt; [public, alias: 'Clamp1To32'];
begin
  if Value < 1 then
    Value := 1
  else if Value > 32 then
    Value := 32;
  Clamp1To32 := Value;
end;

end.
