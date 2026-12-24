{ The studio library's random numbers, original 24AC:0CDC-0D5E, as Pascal.

  High-level recovered source: same calling convention, integer widths, seed writes and results as
  the original, not the same bytes (the original's body is inline assembly built by Turbo Pascal 7).
  Known difference: OneIn and CoinFlip define only AL; the original leaves the draw's high byte in AH. }
unit StudRan;
{$mode fpc}
{$F+,Q-,R-,S-}
interface

function NextRandom(var Seed: Word; N: Word): Word;
function Random(N: Word): Word;
function OneIn(N: Word): Boolean;
function CoinFlip: Boolean;

implementation

type
  PWord = ^Word;

var
  SeedPtr: PWord; external name 'StudioSeedPtr';

{ One step of the generator, then a draw 1..N: the high word of Seed * N, plus one (mod 65536). }
function NextRandom(var Seed: Word; N: Word): Word; [public, alias: 'Studio_NextRandom'];
begin
  Seed := Word(Seed * $7ABD + $1B0F);
  NextRandom := Word((LongWord(Seed) * N) shr 16) + 1;
end;

function Random(N: Word): Word; [public, alias: 'Studio_Random'];
begin
  Random := NextRandom(SeedPtr^, N);
end;

function OneIn(N: Word): Boolean; [public, alias: 'Studio_OneIn'];
begin
  OneIn := NextRandom(SeedPtr^, N) = 1;
end;

function CoinFlip: Boolean; [public, alias: 'Studio_CoinFlip'];
begin
  CoinFlip := NextRandom(SeedPtr^, 2) = 1;
end;

end.
