{ The stored screens, original segment 2306, for Turbo Pascal 7.0. Constants and an empty initialisation.

  A screen is a part of the 80x25 text page: the number of its first cell from 1, its size, then its characters row by row,
  one source line for each. #255 is followed by the colour from there on, #0 by a number of spaces. DrawScreen shows it.
  The names are ours: a Line is the bottom line, a Label or Title a few words, a Box or Digits a part of the page. }
unit Screens;
{$G+,S-,R-,I-,B-,V-}
interface

const
  ClubKeysLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..56] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#5' '#255#14'INS'#255#7'-'#255#5'Change information  '#255#14'SPACEBAR'#255#7'-'#255#5'Squad '#0#40);
  TrialPositionScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..239] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#7' '#0#24 +
      #0#2'┌─'#0#19'┐ ' +
      #0#2'│ '#255#11'WHICH POSITION ? '#255#7'  │ ' +
      #0#2'├─'#0#19'┤ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'│ '#0#19'│ ' +
      #0#2'├─'#0#19'┤ ' +
      #0#2'└─'#255#14#17'┘'#255#7'-'#255#5'select'#255#7'─'#255#14#24#25#255#7'-'#255#5'move'#255#7'──┘ ' +
      #0#25 +
      #0#15#255#14'Esc'#255#7'-'#255#5'exit'#255#14' '#255#7' ' +
      #0#25 +
      #0#25);
  BlankBottomLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..5] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7' '#0#79);
  JoinQuestionLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..51] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7' '#0#15': Do you want to join -'#0#14' ? ('#255#14'Y'#255#7'/'#255#14'N'#255#7') .'#0#16' ');
  ContractScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..249] of Char;
    B: array[1..99] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#7' ┌─'#0#21'┐' +
      ' │'#255#11'  PLAYER CONTRACT '#0#4#255#7'│' +
      ' ├─'#0#21'┤' +
      ' │ '#0#21'│' +
      ' ├─'#0#21'┤' +
      ' │'#255#5' Length '#0#14#255#7'│' +
      ' │'#255#5' 1,2,3,4 years '#0#7#255#7'│' +
      ' ├─'#0#21'┤' +
      ' │'#255#5' Wage '#0#16#255#7'│' +
      ' │'#255#5' '#0#21#255#7'│' +
      ' ├─'#0#21'┤' +
      ' │'#255#5' Allow internationals '#255#7'│' +
      ' │'#255#5' yes/no '#0#14#255#7'│' +
      ' ├─'#0#21'┤' +
      ' │'#255#5' Signing on fee '#0#6#255#7'│' +
      ' │'#255#5' '#0#21#255#7'│' +
      ' ├─'#0#21'┤' +
      ' │'#255#5' OFFER CONTRACT '#0#6#255#7'│';
    B:
      ' ├─'#0#21'┤' +
      ' ├─'#255#14#27#24#25#26#255#7'-'#255#5'change'#255#7'─'#0#9'┤' +
      ' ├─'#255#14#17'┘'#255#7'-'#255#5'next category'#255#7'─'#0#4'┤' +
      ' └'#255#14'Esc'#255#7'-'#255#5'last category'#255#7'─'#0#4'┘' +
      ' '#0#24 +
      #0#25);
  OfferContractBox: record           { 3 rows 20, columns 57..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..68] of Char;
  end = (Cell: 1577; Rows: 3; Columns: 24;
    A:
      #255#7'├─'#0#21'┤' +
      '├─'#255#14#17'┘'#255#7'-'#255#11'OFFER CONTRACT'#255#7'─'#0#3'┤' +
      '└'#255#14'Esc'#255#7'-'#255#5'last category'#255#7'─'#0#4'┘');
  FirstTeamLabel: record           { row 24, columns 59..71 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..19] of Char;
  end = (Cell: 1899; Rows: 1; Columns: 13;
    A:
      #255#14#27#26#255#7'-'#255#5'first team');
  DisagreementBox: record           { 6 rows 17, columns 57..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..91] of Char;
  end = (Cell: 1337; Rows: 6; Columns: 24;
    A:
      #255#7'├─'#0#21'┤' +
      '│'#255#5' CONTRACT DISCUSSIONS '#255#7'│' +
      '│'#255#5' HAVE ENDED IN '#0#7#255#7'│' +
      '│'#255#142' DISAGREEMENT. '#0#7#255#7'│' +
      '├─'#0#21'┤' +
      '└─'#0#21'┘');
  AgreementBox: record           { 6 rows 17, columns 57..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..90] of Char;
  end = (Cell: 1337; Rows: 6; Columns: 24;
    A:
      #255#7'├─'#0#21'┤' +
      '│'#255#5' CONTRACT DISCUSSIONS '#255#7'│' +
      '│'#255#5' HAVE ENDED IN '#0#7#255#7'│' +
      '│'#255#142' AGREEMENT.'#0#3' '#0#7#255#7'│' +
      '├─'#0#21'┤' +
      '└─'#0#21'┘');
  BidRefusedLine: record           { row 25, columns 1..55 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..36] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 55;
    A:
      #255#11' BID REFUSED'#255#5' : try again '#0#3#255#2' '#0#26);
  GiveUpBidLine: record           { row 25, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..34] of Char;
  end = (Cell: 1976; Rows: 1; Columns: 25;
    A:
      #255#14' '#0#4#255#7' '#255#14'ESC'#255#7'-'#255#5'GIVE UP'#255#14'  '#255#5' '#0#5);
  InstructionsScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..242] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#7' '#0#24 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      ' ┌─'#0#15'┐ '#0#5 +
      #255#2' '#255#7'│'#255#2' '#0#15#255#7'│'#255#2' '#0#5 +
      ' '#255#7'│'#255#2' '#0#2#255#14#24#25#255#7'-'#255#5'move'#255#2' '#0#5#255#7'│'#255#2' '#0#5 +
      ' '#255#7'│'#255#2' '#0#15#255#7'│'#255#2' '#0#5 +
      ' '#255#7'│'#255#2' '#0#2#255#14#17'┘'#255#7'-'#255#5'change'#255#2' '#0#3#255#7'│'#255#2' '#0#5 +
      ' '#255#7'│'#255#2' '#0#15#255#7'│'#255#2' '#0#5 +
      ' '#255#7'│'#255#2'  '#255#14'Esc'#255#7'-'#255#5'exit'#255#2' '#0#5#255#7'│'#255#2' '#0#5 +
      ' '#255#7'│'#255#2' '#0#15#255#7'│'#255#2' '#0#5 +
      ' '#255#7'└─'#0#15'┘'#255#14' '#0#2#255#3'  '#255#6' ' +
      #255#2' '#0#24);
  BidScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..231] of Char;
    B: array[1..145] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#2' '#255#11' '#0#23 +
      #255#2' '#255#11' '#0#23 +
      #255#2' '#255#11' '#0#23 +
      #255#2' '#255#11' '#0#23 +
      #255#2' '#255#11' '#0#23 +
      #255#2' '#255#11' '#0#6'MAKE YOUR '#0#7 +
      #255#2' '#255#11' '#0#8'OFFER '#0#9 +
      #255#2' '#255#11' '#0#23 +
      #255#2' '#255#11' '#0#23 +
      #255#2' '#0#2#255#14'╔═'#0#18'╗'#255#2' ' +
      #0#3#255#14'║'#255#2' '#255#7'┌─┬─┬─┬─┬─┬─┬─┬─┐'#255#2' '#255#14'║'#255#2' ' +
      #0#3#255#14'║'#255#2' '#255#7'│ │ │ │ │ │ │ │ │'#255#2' '#255#14'║'#255#2' ' +
      #0#3#255#14'║'#255#2' '#255#7'└─┴─┴─┴─┴─┴─┴─┴─┘'#255#2' '#255#14'║'#255#2' ' +
      #0#3#255#14'╚═'#0#18'╝'#255#2' ' +
      #0#25 +
      #0#25;
    B:
      #0#7#255#14#24#25#255#7'-'#255#5'change'#255#2'  '#255#5' (10'#0#2')' +
      #255#14'PgUp'#255#7','#255#14'PgDn'#255#7'-'#255#5'change'#255#2'  '#255#5'(10'#0#3')' +
      #255#14' Home'#255#7','#255#14'End'#255#7'-'#255#5'change'#255#2' '#255#5'(10'#0#4')' +
      #255#2' '#0#24 +
      #0#4#255#14' '#0#2#17'┘'#255#7'-'#255#5'make offer'#255#2' '#0#4 +
      #0#25 +
      #0#25 +
      #0#25);
  ClockDigits: record           { 5 rows 1, columns 29..39 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..57] of Char;
  end = (Cell: 29; Rows: 5; Columns: 11;
    A:
      #255#8'┌─'#0#2'┐ ┌─'#0#2'┐' +
      '│ '#0#2'│ │ '#0#2'│' +
      '├─'#0#2'┤ ├─'#0#2'┤' +
      '│ '#0#2'│ │ '#0#2'│' +
      '└─'#0#2'┘ └─'#0#2'┘');
  CommentaryBox: record           { 19 rows 1, columns 1..37 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..97] of Char;
  end = (Cell: 1; Rows: 19; Columns: 37;
    A:
      #255#3'┌─'#0#34'┐' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '│ '#0#34'│' +
      '└─'#0#34'┘');
  CommentaryKeysLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..80] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7' '#255#14#24#25#255#7','#255#14'Pgup'#255#7','#255#14'Pgdn'#255#7','#255#14'Home'#255#7','#255#14 +
      'End'#255#7'-'#255#5'view commentary '#0#32#255#14'Esc'#255#7'-'#255#5'play ');
  FixtureListKeys: record           { 2 rows 22, columns 1..19 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..54] of Char;
  end = (Cell: 1681; Rows: 2; Columns: 19;
    A:
      #255#7'├─'#255#14#27#26#255#7'-'#255#5'division'#255#7'─'#0#4'┤' +
      '└─'#255#14#17'┘'#255#7'-'#255#5'watch game'#255#7'─'#0#2'┘');
  HalfTimeLabel: record           { row 6, columns 2..18 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..27] of Char;
  end = (Cell: 402; Rows: 1; Columns: 17;
    A:
      #255#6'(half time '#255#2'  '#255#6':'#255#2'  '#255#6')');
  ManOfTheMatchBox: record           { 3 rows 21, columns 23..58 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..39] of Char;
  end = (Cell: 1623; Rows: 3; Columns: 36;
    A:
      #255#7'┌─'#0#33'┐' +
      '│'#255#5'  MAN OF THE MATCH '#0#15#255#7'│' +
      '└─'#0#33'┘');
  PenaltyTakersScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..245] of Char;
    B: array[1..24] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#7'  ╔═'#255#11'FIRST TEAM'#255#7'═'#0#2'╦═╗ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#255#14#24#25#255#7'  ' +
      #0#2'║ '#0#13'║ ║ '#255#5'move' +
      #255#7'  ╙─'#255#14#17'┘'#255#7'-'#255#5'select'#255#7'─'#0#3'╨─╜ '#0#4 +
      #0#2'1 '#0#21 +
      #0#2'2 '#0#21 +
      #0#2'3 '#0#21 +
      #0#2'4 '#0#21 +
      #0#2'5 '#0#21 +
      #0#2'6 '#0#21 +
      #0#2'7 '#0#21;
    B:
      #0#2'8 '#0#21 +
      #0#2'9 '#0#21 +
      ' 10 '#0#21 +
      ' 11 '#0#21);
  PenaltyOrderLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..78] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7'-'#0#14' '#255#5'select the order for the '#255#11'PENALTY SHOOT OUT'#255#5' '#255#7' '#0#8#255#14' ' +
      #0#2'Esc'#255#7'-'#255#5'undo ');
  SubstitutionRequestedLabel: record           { 22 rows 1, column 78..78 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..24] of Char;
  end = (Cell: 78; Rows: 22; Columns: 1;
    A:
      #255#11's' +
      'u' +
      'b' +
      's' +
      't' +
      'i' +
      't' +
      'u' +
      't' +
      'i' +
      'o' +
      'n' +
      ' ' +
      'r' +
      'e' +
      'q' +
      'u' +
      'e' +
      's' +
      't' +
      'e' +
      'd');
  FirstLegLabel: record           { row 6, columns 63..79 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..27] of Char;
  end = (Cell: 463; Rows: 1; Columns: 17;
    A:
      #255#6'(first leg '#255#2'  '#255#6':'#255#2'  '#255#6')');
  WatchLabel: record           { row 23, columns 31..38 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..14] of Char;
  end = (Cell: 1791; Rows: 1; Columns: 8;
    A:
      #255#14#17'┘'#255#7'-'#255#5'watch');
  ReservesLabel: record           { row 24, columns 59..69 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..17] of Char;
  end = (Cell: 1899; Rows: 1; Columns: 11;
    A:
      #255#14#27#26#255#7'-'#255#5'reserves');
  ReservesTitle: record           { row 1, columns 60..70 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..15] of Char;
  end = (Cell: 60; Rows: 1; Columns: 11;
    A:
      #255#11'RESERVES'#255#7'═'#0#2);
  TeamCaptainBox: record           { 3 rows 8, columns 37..54 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..34] of Char;
  end = (Cell: 597; Rows: 3; Columns: 18;
    A:
      #255#7'┌─'#0#15'┤' +
      '│'#255#15' TEAM CAPTAIN '#0#2#255#7'│' +
      '┴─'#0#15'┤');
  PlayerSkillsScreen: record           { 24 rows 1, columns 1..55 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..233] of Char;
    B: array[1..223] of Char;
    C: array[1..218] of Char;
  end = (Cell: 1; Rows: 24; Columns: 55;
    A:
      #255#7'┌─'#255#11'PLAYER SKILLS'#255#7'─'#0#4'┬─'#0#6'┬─'#0#6'┬─'#0#6'┬─'#0#7'┐ ' +
      '│ Shot stopping '#0#4'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Tackling (1 on 1) │'#255#5'■'#0#31#255#7'│ ' +
      '│ Handling crosses  │'#255#5'■'#0#31#255#7'│ ' +
      '│ Goal kicking '#0#5'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Penalty stopping  │'#255#5'■'#0#31#255#7'│ ' +
      '│ Tackling '#0#9'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Blocking '#0#9'│'#255#5'■'#0#31#255#7'│ ';
    B:
      '│ Marking '#0#10'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Clearing '#0#9'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Jumping '#0#10'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Short passing '#0#4'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Long passing '#0#5'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Crossing '#0#9'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Dribbling '#0#8'│'#255#5'■'#0#31#255#7'│ ' +
      '│ First touch '#0#6'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Finding space '#0#4'│'#255#5'■'#0#31#255#7'│ ';
    C:
      '│ Shooting power '#0#3'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Shooting accuracy │'#255#5'■'#0#31#255#7'│ ' +
      '│ Heading power '#0#4'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Heading accuracy  │'#255#5'■'#0#31#255#7'│ ' +
      '│ Penalty taking '#0#3'│'#255#5'■'#0#31#255#7'│ ' +
      '│ Free kick taking  │'#255#5'■'#0#31#255#7'│ ' +
      '└─'#255#14'INS'#255#7'-'#255#5'Details'#255#7'─'#0#6'┴─'#0#6'┴─'#0#6'┴─'#0#6'┴─'#0#7'┘ ');
  TribunalFeeBox: record           { 3 rows 21, columns 58..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..39] of Char;
  end = (Cell: 1658; Rows: 3; Columns: 23;
    A:
      #255#7'┌─'#0#20'┐' +
      '│'#255#11' FEE SET BY TRIBUNAL '#255#7'│' +
      '└─'#0#20'┘');
  AgreeToSellLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..43] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7'Do you agree to sell '#0#13'('#255#14'Y'#255#7'/'#255#14'N'#255#7') ? '#0#38);
  LeavingClubLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..51] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7' '#0#12'is '#255#139'LEAVING'#255#7' the club.'#0#28#255#13'Press any key'#255#7'.'#0#5);
  HasRetiredScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..126] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#5' '#0#24 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#5'.'#0#18' ' +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #255#7' ┌─'#0#21'┐' +
      ' │ '#0#21'│' +
      ' │ '#0#21'│' +
      ' │ '#0#7'H A S '#0#8'│' +
      ' │ '#0#21'│' +
      ' │ '#0#21'│' +
      ' │'#255#11' '#0#3'R E T I R E D '#0#4#255#7'│' +
      ' │ '#0#21'│' +
      ' │ '#0#21'│' +
      ' └─'#0#21'┘' +
      ' '#0#24 +
      #0#25 +
      #0#25);
  NoLongerYouthScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..248] of Char;
    B: array[1..23] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#5' '#0#24 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#5'.'#0#18' ' +
      #0#25 +
      #255#7' '#255#4'┌─'#0#21'┐' +
      #255#7' '#255#4'│'#255#7' '#0#2'IS NO LONGER A '#0#4#255#4'│' +
      #255#7' '#255#4'│'#255#7' '#0#21#255#4'│' +
      #255#7' '#255#4'│'#255#7' '#0#3'YOUTH PLAYER '#0#5#255#4'│' +
      #255#7' '#255#4'│'#255#7' '#0#21#255#4'│' +
      #255#7' '#255#4'│'#255#7' OFFER HIM A CONTRACT '#255#4'│' +
      #255#7' '#255#4'│'#255#7' '#0#21#255#4'│' +
      #255#7' '#255#4'│'#255#7' OR HE WILL LEAVE THE '#255#4'│' +
      #255#7' '#255#4'│'#255#7' '#0#21#255#4'│' +
      #255#7' '#255#4'│'#255#7' '#0#2'CLUB IMMEDIATELY '#0#2#255#4'│';
    B:
      #255#7' '#255#4'└─'#0#21'┘' +
      #255#7' '#0#24 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25);
  OfferContractLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..58] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7'Do you want to offer him a contract '#0#2'('#255#14'Y'#255#7'/'#255#14'N'#255#7') ? '#0#34);
  EnterNameBox: record           { 3 rows 21, columns 1..19 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..60] of Char;
  end = (Cell: 1601; Rows: 3; Columns: 19;
    A:
      #255#7'├──'#255#14'PLEASE ENTER'#255#7'─'#0#2'┤' +
      '├─'#0#2#255#14'YOUR NAME'#255#7'─'#0#4'┤' +
      '└─'#255#10#16' '#0#11#17#255#7'──┘');
  MoveKeysLabel: record           { 2 rows 23, columns 77..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..14] of Char;
  end = (Cell: 1837; Rows: 2; Columns: 4;
    A:
      #255#14#24#25#255#7'  ' +
      #255#5'move');
  FirstTeamScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..225] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#7'  ╔═'#255#11'FIRST TEAM'#255#7'═'#0#2'╦═╗ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'╟─'#0#13'╨─╢ '#0#4 +
      #0#2'╙─'#255#14#24#25#255#7'-'#255#5'move'#255#7'─'#0#7'╜ '#0#3#255#14' ' +
      #255#7' '#0#24 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25);
  TakerKeysLabel: record           { 2 rows 14, columns 58..75 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..48] of Char;
  end = (Cell: 1098; Rows: 2; Columns: 18;
    A:
      #255#7'╟─'#255#14#24#25#255#7'-'#255#5'move'#255#7'─'#0#7'╢' +
      '╙─'#255#14'space'#255#7'-'#255#5'pitch'#255#7'─'#0#3'╜');
  ClubDetailsScreen: record           { 24 rows 1, columns 20..56 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..232] of Char;
  end = (Cell: 20; Rows: 24; Columns: 37;
    A:
      #255#7' '#0#36 +
      #0#37 +
      #0#2'┌─'#0#31'┐ ' +
      #0#2'│ Name '#0#26'│ ' +
      #0#2'├─'#0#31'┤ ' +
      #0#2'│ Strips '#0#24'│ ' +
      #0#2'├─'#0#31'┤ ' +
      #0#2'│ Country '#0#23'│ ' +
      #0#2'├─'#0#31'┤ ' +
      #0#2'│ League '#0#24'│ ' +
      #0#2'├─'#0#31'┤ ' +
      #0#2'│ League position '#0#15'│ ' +
      #0#2'├─'#0#31'┤ ' +
      #0#2'│ Stadium capacity '#0#14'│ ' +
      #0#2'├─'#0#31'┤ ' +
      #0#2'│ Support '#0#23'│ ' +
      #0#2'├─'#0#31'┤ ' +
      #0#2'│ Squad size '#0#20'│ ' +
      #0#2'└─'#0#31'┘ ' +
      #0#37 +
      #0#37 +
      #0#37 +
      #0#37 +
      #0#37);
  TransferMarketKeysLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..65] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#2' '#255#14#17'┘'#255#7'-'#255#5'make bid'#255#2' '#0#40#255#5' '#0#5#255#14#27#26#255#7'-'#255#5 +
      'leagues  '#255#2' '#255#14'Esc'#255#7'-'#255#5'exit');
  BuyPlayerKeyLabel: record           { row 25, columns 1..13 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..19] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 13;
    A:
      #255#14#17'┘'#255#7'-'#255#5'buy player');
  CashAvailableBox: record           { 5 rows 19, columns 22..55 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..139] of Char;
  end = (Cell: 1462; Rows: 5; Columns: 34;
    A:
      #255#7'├─'#0#13'┬─┬─┬─┬─┬─┬─┬─┬─┬─┤' +
      '│Cash available│ │ │ │ │ │ │ │ │ │' +
      '├─'#0#13'┼─┼─┼─┼─┼─┼─┼─┼─┼─┤' +
      '│Max. overdraft│ │ │ │ │ │ │ │ │ │' +
      '└─'#0#13'┴─┴─┴─┴─┴─┴─┴─┴─┴─┘');
  TakerNameBox: record           { 3 rows 19, columns 58..75 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..21] of Char;
  end = (Cell: 1498; Rows: 3; Columns: 18;
    A:
      #255#4'╔═'#0#15'╗' +
      '║'#255#7' '#0#15#255#4'║' +
      '╚═'#0#15'╝');
  MatchDialogScreen: record           { 24 rows 1, columns 1..20 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..250] of Char;
    B: array[1..6] of Char;
  end = (Cell: 1; Rows: 24; Columns: 20;
    A:
      #255#5' '#0#19 +
      '┌─'#0#16'┐ ' +
      '│ '#0#16'│ ' +
      '├─'#0#16'┤ ' +
      '│ '#0#16'│ ' +
      '│ '#0#4'versus '#0#5'│ ' +
      '│ '#0#16'│ ' +
      '└─'#0#16'┘ ' +
      #255#6'┌─'#0#16'┐'#255#7' ' +
      #255#6'│'#255#7' '#255#3'Remaining subs'#255#7'  '#255#6'│'#255#7' ' +
      #255#6'└─'#0#16'┘'#255#7' ' +
      '╔═'#0#16'╗ ' +
      '║ '#0#16'║ ' +
      '╟─'#0#16'╢ ' +
      '║'#255#12' Match stats '#0#4#255#7'║ ' +
      '╟─'#0#16'╢ ' +
      '║'#255#14' PLAY GAME '#0#6#255#7'║ ' +
      '╟─'#0#16'╢ ' +
      '║'#255#5' Change tactics  '#255#7'║ ' +
      '╟─'#255#14#24#25#255#7'-'#255#5'move'#255#7'─'#0#8'╢ ' +
      '╙─'#255#14#17'┘'#255#7'-'#255#5'select'#255#7'─'#0#6'╜ ';
    B:
      #0#20 +
      #0#20 +
      #0#20);
  FriendlyArrangedLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..49] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7' Friendly arranged for '#0#27#255#5'v'#255#7' '#0#18'Press '#255#14'ESC'#255#7' ');
  TransferNewsScreen: record           { 24 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..243] of Char;
    B: array[1..42] of Char;
  end = (Cell: 1; Rows: 24; Columns: 80;
    A:
      #255#7' '#0#8#255#5'┌─'#255#7'TRANSFER'#255#5'─'#255#7'NEWS'#255#5'─'#0#45'┐ '#255#7' '#0#7 +
      #0#9#255#5'├─'#255#11'PLAYER'#255#5'─'#0#14#255#11'FROM'#255#5'─'#0#16#255#11'TO'#255#5'─'#0#14'┤ '#255#7' ' +
      #0#7 +
      #255#5' '#0#8'│ .'#0#13' '#0#44'│ '#0#8 +
      #0#9'│ .'#0#13' '#0#44'│ '#0#8 +
      #0#9'│ .'#0#13' '#0#44'│ '#0#8 +
      #0#9'│ .'#0#13' '#0#44'│ '#0#8 +
      #0#9'│ .'#0#13' '#0#44'│ '#0#8 +
      #0#9'│ .'#0#13' '#0#44'│ '#0#8 +
      #0#9'│ .'#0#13' '#0#44'│ '#0#8 +
      #0#9'│ .'#0#13' '#0#44'│ '#0#8 +
      #0#9'│ .'#0#13' '#0#44'│ '#0#8 +
      #0#9'│ .'#0#13' '#0#44'│ '#0#8 +
      #0#9'│ .'#0#13' '#0#44'│ '#0#8;
    B:
      #0#9'│ .'#0#13' '#0#44'│ '#0#8 +
      #0#9'└─'#0#59'┘ '#0#8 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80);
  OfferForPlayerScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..217] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#11' '#0#24 +
      #0#25 +
      #0#4'┌─'#0#14'┐ '#0#3 +
      #0#4'│ '#0#14'│ '#0#3 +
      #0#4'└─'#0#14'┘ '#0#3 +
      #0#25 +
      #0#10'OFFER '#0#9 +
      #0#25 +
      #0#25 +
      #255#2' '#0#2#255#14'╔═'#0#18'╗'#255#2' ' +
      #0#3#255#14'║'#255#2' '#255#7'┌─┬─┬─┬─┬─┬─┬─┬─┐'#255#2' '#255#14'║'#255#2' ' +
      #0#3#255#14'║'#255#2' '#255#7'│ │ │ │ │ │ │ │ │'#255#2' '#255#14'║'#255#2' ' +
      #0#3#255#14'║'#255#2' '#255#7'└─┴─┴─┴─┴─┴─┴─┴─┘'#255#2' '#255#14'║'#255#2' ' +
      #0#3#255#14'╚═'#0#18'╝'#255#2' ' +
      #255#7' '#0#24 +
      #0#25 +
      #0#25 +
      #0#7'FOR '#0#14 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25);
  WeekFixturesScreen: record           { 25 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..243] of Char;
    B: array[1..220] of Char;
    C: array[1..78] of Char;
  end = (Cell: 1; Rows: 25; Columns: 80;
    A:
      #255#4'┌─'#0#23'┐'#255#7' '#0#53 +
      #255#4'│'#255#7' FIXTURES FOR GAME # '#0#3#255#4'│'#255#7' '#0#53 +
      #255#4'└─'#0#23'┘'#255#7' '#0#53 +
      #255#8'┌─'#0#77'┐' +
      '│'#255#7' '#0#12'┌──┬─┬─'#0#38'┐ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│';
    B:
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'│  │ │ '#0#38'│ '#0#18#255#8'│' +
      '│'#255#7' '#0#12'└──┴─┼─'#0#38'┤ '#0#18#255#8'│';
    C:
      '│'#255#7' '#0#12#255#8' '#0#4#255#7'└─'#255#5#24#25#255#7'-'#255#5'move'#255#7'─'#0#30'┘ '#0#18#255#8'│' +
      '│ '#0#12#255#7' '#0#45#255#8' '#0#8#255#14'Esc'#255#7'-'#255#5'exit  '#255#8'│' +
      '└─'#0#77'┘');
  JobOfferLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..45] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7' '#0#15': '#0#13'wants you to manage '#0#19'Press'#255#14' ESC'#255#2' ');
  NoLeaguesKeyLabel: record           { row 25, columns 60..69 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..5] of Char;
  end = (Cell: 1980; Rows: 1; Columns: 10;
    A:
      #255#2' '#0#9);
  NoTransfersTitle: record           { row 1, columns 58..73 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..7] of Char;
  end = (Cell: 58; Rows: 1; Columns: 16;
    A:
      #255#7'╔═'#0#13'╦');
  CongratulationsScreen: record           { 24 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..235] of Char;
    B: array[1..193] of Char;
    C: array[1..230] of Char;
  end = (Cell: 1; Rows: 24; Columns: 80;
    A:
      #255#3' '#0#79 +
      #0#80 +
      '┌─'#0#77'┐' +
      '│'#255#134' '#0#77#255#3'│' +
      '│'#255#134' '#0#34'│ '#0#5'│ '#0#5'│ '#0#27#255#3'│' +
      '│'#255#134' '#0#11'┌─ ┌─┐ ┌─┐ ┌─┐ ┌─ ┌─┐ ─┼─ '#0#4'│ ┌─┐ ─┼─ '#0#2'┌─┐ ┌─┐ ┌── '#0#12#255#3'│' +
      '│'#255#134' '#0#11'│  │ │ │ │ │ │ │  │ │  │  │ │ │ │ │  │  │ │ │ │ │ └─┐ '#0#12#255#3'│' +
      '│'#255#134' '#0#11'│  │ │ │ │ │ │ │  │ │  │  │ │ │ │ │  │  │ │ │ │ │ '#0#2'│ '#0#12#255#3'│';
    B:
      '│'#255#134' '#0#11'└─ └─┘ │ │ └─┤ │  └─┤  │  └─┘ │ └─┤  │  │ └─┘ │ │ ──┘ '#0#12#255#3'│' +
      '│'#255#134' '#0#21'─'#0#2'┘ '#0#51#255#3'│' +
      '│'#255#134' '#0#77#255#3'│' +
      '└─'#0#77'┘' +
      '┌─'#0#77'┐' +
      '│'#255#134' '#0#77#255#3'│' +
      '│'#255#134' '#0#34'│ '#0#5'│ '#0#5'│ '#0#27#255#3'│' +
      '│'#255#134' '#0#11'┌─ ┌─┐ ┌─┐ ┌─┐ ┌─ ┌─┐ ─┼─ '#0#4'│ ┌─┐ ─┼─ '#0#2'┌─┐ ┌─┐ ┌── '#0#12#255#3'│';
    C:
      '│'#255#134' '#0#11'│  │ │ │ │ │ │ │  │ │  │  │ │ │ │ │  │  │ │ │ │ │ └─┐ '#0#12#255#3'│' +
      '│'#255#134' '#0#11'│  │ │ │ │ │ │ │  │ │  │  │ │ │ │ │  │  │ │ │ │ │ '#0#2'│ '#0#12#255#3'│' +
      '│'#255#134' '#0#11'└─ └─┘ │ │ └─┤ │  └─┤  │  └─┘ │ └─┤  │  │ └─┘ │ │ ──┘ '#0#12#255#3'│' +
      '│'#255#134' '#0#21'─'#0#2'┘ '#0#51#255#3'│' +
      '│'#255#134' '#0#77#255#3'│' +
      '└─'#0#77'┘' +
      ' '#0#79 +
      #0#80);
  SubstitutionChanceLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..50] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#112' SUBSTITUTION OPPORTUNITY '#255#14' '#0#38#255#141'press any key  ');
  NoGoalkeeperLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..42] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#11' '#0#15'HAS NO GOALKEEPER '#0#31#255#141'press any key  ');
  SquadListedLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..73] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7' '#0#15'Your chairman has transfer-listed your entire squad '#0#2'Press '#255#14'ESC'#255#2' ');
  PlayerComesOnLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..52] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7'  '#255#112' SUBSTITUTION '#255#7' '#0#13'on for '#0#26#255#141'press any key '#0#3);
  TrialPeriodScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..175] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#7' ┌─'#0#21'┐' +
      ' │'#255#11' SELECT TRIAL PERIOD  '#255#7'│' +
      ' ├─'#0#21'┤' +
      ' │'#255#5' Length '#0#14#255#7'│' +
      ' │'#255#5' 1,2,3,4 games '#0#7#255#7'│' +
      ' ├─'#0#21'┤' +
      ' ├─'#255#14#27#24#25#26#255#7'-'#255#5'change'#255#7'─'#0#9'┤' +
      ' └─'#0#2#255#14#17'┘'#255#7'-'#255#5'accept'#255#7'─'#0#9'┘' +
      ' '#0#24 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25);
  TrialOverScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..225] of Char;
    B: array[1..52] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#7' ┌─'#0#21'┐' +
      ' │'#255#11' TRIAL PERIOD IS NOW  '#255#7'│' +
      ' │'#255#11' OVER.YOU MUST DECIDE '#255#7'│' +
      ' │'#255#11' ON A BASIC WAGE IF '#0#2#255#7'│' +
      ' │'#255#11' YOU WANT TO KEEP '#0#4#255#7'│' +
      ' │'#255#11' '#0#21#255#7'│' +
      ' ├─'#0#21'┤' +
      ' │'#255#5' Wage '#0#16#255#7'│' +
      ' │'#255#5' '#0#21#255#7'│' +
      ' ├─'#0#21'┤' +
      ' ├─'#255#14#27#24#25#26#255#7'-'#255#5'change'#255#7'─'#0#9'┤' +
      ' ├─'#0#2#255#14#17'┘'#255#7'-'#255#5'offer wage'#255#7'─'#0#5'┤';
    B:
      ' └──'#255#14'Esc'#255#7'-'#255#5'forget it'#255#7'─'#0#6'┘' +
      ' '#0#24 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25);
  WageAcceptedBox: record           { 3 rows 11, columns 57..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..37] of Char;
  end = (Cell: 857; Rows: 3; Columns: 24;
    A:
      #255#7'├─'#0#21'┤' +
      '│'#255#142' '#0#3'WAGE ACCEPTED '#0#4#255#7'│' +
      '└─'#0#21'┘');
  CalculatingResultsLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..76] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#2' '#0#2'C '#0#2'A  L '#0#2'C '#0#2'U '#0#2'L '#0#2'A '#0#2'T '#0#2'I '#0#2'N '#0#2'G '#0#7'R '#0#2'E ' +
      #0#2'S '#0#2'U '#0#2'L '#0#2'T '#0#2'S '#0#3);
  SelectNationalityBox: record           { 3 rows 21, columns 1..19 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..63] of Char;
  end = (Cell: 1601; Rows: 3; Columns: 19;
    A:
      #255#7'├──'#255#14'PLEASE SELECT'#255#7'──┤' +
      '├─'#0#5#255#14'YOUR'#255#7'─'#0#6'┤' +
      '└──'#255#138'NATIONALITY'#255#7'─'#0#3'┘');
  TransferListScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..248] of Char;
    B: array[1..97] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#7'  ╔═'#255#11'TRANSFERS'#255#7'═'#0#3'╦═╗ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'╟─'#0#13'╫─╢ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#255#11' '#0#3#255#7' '#0#8'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#255#11' '#0#7#255#7' '#0#4'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4;
    B:
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#255#14'  '#255#7'  ' +
      #0#2'╚═'#255#5#24#25#255#7'-'#255#5'move'#255#7'═'#0#5'╩═╝ '#255#5' '#0#3);
  StadiumCompletedLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..64] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7' '#0#15': STADIUM IMPROVEMENTS ARE NOW COMPLETED.'#0#8'Press '#255#14'ESC'#255#7'.'#0#5);
  ExtendStadiumLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..84] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7'Extra capacity: '#0#7'('#255#14#25#24#255#7'-'#255#5'change'#255#7') costs: '#0#15#255#14#17'┘'#255#7 +
      '-'#255#5'proceed '#255#14'Esc'#255#7'-'#255#5'abort '#0#2);
  StatisticsScreen: record           { 24 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..239] of Char;
    B: array[1..226] of Char;
    C: array[1..97] of Char;
  end = (Cell: 1; Rows: 24; Columns: 80;
    A:
      #255#7'  Top scorers (league and cups) '#0#48 +
      #0#80 +
      ' ┌─'#0#34'┐ '#0#41 +
      ' │ '#0#34'│  Team league statistics '#0#17 +
      ' │ '#0#34'│  -'#0#21' '#0#17 +
      ' │ '#0#34'│  Best attack '#0#28 +
      ' │ '#0#34'│  Worst attack '#0#27 +
      ' │ '#0#34'│  Best defence '#0#27 +
      ' │ '#0#34'│  Worst defence '#0#26 +
      ' │ '#0#34'│  Most home wins '#0#25 +
      ' │ '#0#34'│  Most home defeats '#0#22;
    B:
      ' │ '#0#34'│  Most away wins '#0#25 +
      ' │ '#0#34'│  Most away defeats '#0#22 +
      ' │ '#0#34'│ '#0#41 +
      ' │ '#0#34'│  Current form '#0#27 +
      ' │ '#0#34'│  -'#0#19' '#0#19 +
      ' │ '#0#34'│  Consecutive wins '#0#23 +
      ' │ '#0#34'│  Consecutive defeats '#0#20 +
      ' │ '#0#34'│  Games without a win '#0#20 +
      ' │ '#0#34'│  Games without defeat '#0#19 +
      ' │ '#0#34'│ '#0#41;
    C:
      ' │ '#0#34'│ '#0#2#255#14#17'┘'#255#7','#255#14#25#255#7'-'#255#5'next division '#0#20 +
      #255#7' │ '#0#34'│  '#255#14'Del'#255#7','#255#14#24#255#7'-'#255#5'previous division '#0#16 +
      #255#7' └─'#0#34'┘ '#0#41);
  MatchStatisticsScreen: record           { 19 rows 6, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..197] of Char;
    B: array[1..240] of Char;
    C: array[1..206] of Char;
    D: array[1..246] of Char;
    E: array[1..128] of Char;
  end = (Cell: 401; Rows: 19; Columns: 80;
    A:
      #255#7' '#0#18'┌─'#0#16'┐'#255#3'  '#255#8' '#255#3' '#255#7'┌─'#0#16'┐ '#0#18 +
      ' '#255#1'┌─'#0#16#255#7'│ -'#0#14' │'#255#1'─┐┌─'#255#7'│ -'#0#14' │'#255#1'─'#0#16'┐ ' +
      #255#7' '#255#1'│'#255#7' '#0#16'└─'#0#16'┘'#255#3' '#255#1'││'#255#3' '#255#7'└─'#0#16'┘ '#0#16#255#1'│' +
      #255#7' ' +
      ' '#255#1'│'#255#7' '#255#3'┌─'#0#8'┐'#255#7' '#0#2#255#3' '#0#3#255#5'  Corners '#0#8#255#1'││'#255#5 +
      '  Corners '#0#8#255#7' '#255#8' '#255#7' '#255#3'┌─'#0#8'┐'#255#7' '#0#2#255#3'  '#255#1'│'#255#3' ';
    B:
      #255#7' '#255#1'│'#255#6' '#255#3'│'#255#5' Scorers '#255#3'│'#255#6'  '#255#7' '#0#4#255#5'  Free kicks ' +
      #0#5#255#1'││'#255#5'  Free kicks '#0#5#255#7' '#255#8' '#255#6' '#255#3'│'#255#5' Scorers '#255#3'│'#255#6 +
      '  '#255#7' '#0#2#255#1'│'#255#7' ' +
      #255#3'┌──┴─'#0#8'┴──┬'#255#7'min'#255#3'┐'#255#5'  Penalties '#0#6#255#1'││'#255#5'  Penalties '#0#6#255#3 +
      '┌──┴─'#0#8'┴──┬'#255#7'min'#255#3'┐' +
      '│ '#0#14'│ '#0#2'│'#255#5'  Shots '#0#10#255#1'││'#255#5'  Shots '#0#10#255#3'│ '#0#14'│ '#0#2'│';
    C:
      '│ '#0#14'│ '#0#2'│'#255#5'  On target '#0#6#255#1'││'#255#5'  On target '#0#6#255#3'│ '#0#14'│ '#0#2'│' +
      '│ '#0#14'│ '#0#2'│'#255#5'  Saves '#0#10#255#1'││'#255#5'  Saves '#0#10#255#3'│ '#0#14'│ '#0#2'│' +
      '│ '#0#14'│ '#0#2'│'#255#5'  Fouls '#0#10#255#1'││'#255#5'  Fouls '#0#10#255#3'│ '#0#14'│ '#0#2'│' +
      '│ '#0#14'│ '#0#2'│'#255#5'  Bookings '#0#7#255#1'││'#255#5'  Bookings '#0#7#255#3'│ '#0#14'│ '#0#2'│';
    D:
      '│ '#0#14'│ '#0#2'│'#255#5'  Red cards '#0#6#255#1'└┘'#255#5'  Red cards '#0#6#255#3'│ '#0#14'│ '#0#2'│' +
      '│ '#0#14'│ '#0#2'│'#255#5' '#0#11'┌─'#0#2'┬─'#0#2'┬─'#0#2'50─'#0#2'┬─'#0#2'┬─'#0#2'┐'#255#3'│ '#0#14'│ ' +
      #0#2'│' +
      '│ '#0#14'│ '#0#2'│'#255#5'  Possession:■'#0#23':'#255#3'│ '#0#14'│ '#0#2'│' +
      '│ '#0#14'│ '#0#2'│'#255#5'  Territory :■'#0#23':'#255#3'│ '#0#14'│ '#0#2'│' +
      '│ '#0#14'│ '#0#2'│'#255#5' '#0#3#255#6' '#0#2'┌──┐─┬─┌──┐─┬─ ┌──┐─┬─ ┌──┌──┐ '#255#3'│ '#0#14'│ '#0#2'│';
    E:
      '│ '#0#14'│ '#0#2'│'#255#6' MATCH └──┐ │ ├──┤ │ │└──┐ │ ││  └──┐ '#255#3'│ '#0#14'│ '#0#2'│' +
      '└─'#0#14'┴─'#0#2'┘ '#0#3#255#6' '#0#2'└──┘ │ │  │ │ │└──┘ │ │└──└──┘ '#255#3'└─'#0#14'┴─'#0#2'┘' +
      #255#1' └─'#0#75'┘ ');
  ClubStaffScreen: record           { 24 rows 1, columns 20..56 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..248] of Char;
    B: array[1..220] of Char;
  end = (Cell: 20; Rows: 24; Columns: 37;
    A:
      #255#7'  ┌─'#0#31'┐'#255#2' ' +
      #255#7'  │ STAFF for '#0#17#255#2'  '#255#7' '#255#2' '#255#7'│'#255#2' ' +
      #255#7'  ├─'#255#11'MANAGER'#255#7'─'#0#23'┤'#255#2' ' +
      #255#7'  │ Name '#0#26'│'#255#2' ' +
      #255#7'  │ Country '#0#23'│'#255#2' ' +
      #255#7'  │ Rating '#0#24'│'#255#2' ' +
      #255#7'  ├─'#255#11'ASSISTANT'#255#7'─'#0#21'┤'#255#2' ' +
      #255#7'  │ Name '#0#26'│'#255#2' ' +
      #255#7'  │ Country '#0#23'│'#255#2' ' +
      #255#7'  │ Rating '#0#24'│'#255#2' ' +
      #255#7'  ├─'#255#11'PHYSIO'#255#7'─'#0#24'┤'#255#2' ' +
      #255#7'  │ Name '#0#26'│'#255#2' ';
    B:
      #255#7'  │ Country '#0#23'│'#255#2' ' +
      #255#7'  │ Rating '#0#24'│'#255#2' ' +
      #255#7'  ├─'#255#11'SCOUT'#255#7'─'#0#25'┤'#255#2' ' +
      #255#7'  │ Name '#0#26'│'#255#2' ' +
      #255#7'  │ Country '#0#23'│'#255#2' ' +
      #255#7'  │ Rating '#0#24'│'#255#2' ' +
      #255#7'  ├─'#255#11'CHAIRMAN'#255#7'─'#0#22'┤'#255#2' ' +
      #255#7'  │ Name '#0#26'│'#255#2' ' +
      #255#7'  │ Country '#0#23'│'#255#2' ' +
      #255#7'  │ Rating '#0#24'│'#255#2' ' +
      #255#7'  └─'#0#31'┘'#255#2' ' +
      #255#7' '#0#29#255#2' '#0#6);
  TeamViewScreen: record           { 24 rows 1, columns 20..56 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..250] of Char;
    B: array[1..242] of Char;
  end = (Cell: 20; Rows: 24; Columns: 37;
    A:
      #255#7' ┌─'#0#32'┐ ' +
      ' │ formation '#0#22'│ ' +
      ' ├─'#255#11'FIRST TEAM AVERAGES'#255#7'─'#0#12'┤ ' +
      ' │ confidence '#0#21'│ ' +
      ' │ fitness '#0#24'│ ' +
      ' │ energy '#0#25'│ ' +
      ' │ hardness '#0#23'│ ' +
      ' ├─'#255#11'RATINGS'#255#7'─'#0#7'┬─'#0#3'┬─'#0#2'┬─'#0#2'┬─'#0#2'┤ ' +
      ' │ goalkeeper '#0#4'│'#255#5'■'#0#15#255#7'│ ' +
      ' │ defence '#0#7'│'#255#5'■'#0#15#255#7'│ ' +
      ' │ midfield '#0#6'│'#255#5'■'#0#15#255#7'│ ' +
      ' │ attack '#0#8'│'#255#5'■'#0#15#255#7'│ ';
    B:
      ' ├─'#0#14'┬┴┬─┬─┼─┬─┼─┬─┼─┬─┤ ' +
      ' ├─'#255#11'TEAM VALUE'#255#7'─'#0#3'┤ │ │ │ │ │ │ │ │ │ ' +
      ' ├─'#255#11'TACTICS'#255#7'─'#0#6'┴─┴─┴─┴─┴─┴─┴─┴─┴─┤ ' +
      ' │ positioning '#0#20'│ ' +
      ' │ possession '#0#21'│ ' +
      ' │ passing '#0#24'│ ' +
      ' │ aggression '#0#21'│ ' +
      ' │ defence '#0#24'│ ' +
      ' │ protection '#0#21'│ ' +
      ' │ offside '#0#24'│ ' +
      ' │ marking '#0#24'│ ' +
      ' └─'#0#32'┘ ');
  SquadScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..242] of Char;
    B: array[1..72] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#7'  ╔═'#255#11'FIRST TEAM'#255#7'═'#0#2'╦═╗ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'╟─'#255#11'SUBS'#255#7'─'#0#8'╫─╢ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'╟─'#0#13'╫─╢ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4;
    B:
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'║ '#0#13'║ ║ '#0#4 +
      #0#2'╚═'#0#13'╩═╝ '#0#4);
  NotInternationalLabel: record           { row 16, columns 37..54 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..7] of Char;
  end = (Cell: 1237; Rows: 1; Columns: 18;
    A:
      #255#7'├─'#0#15'┤');
  ScoutScreen: record           { 24 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..205] of Char;
    B: array[1..248] of Char;
    C: array[1..236] of Char;
    D: array[1..200] of Char;
    E: array[1..188] of Char;
    F: array[1..76] of Char;
  end = (Cell: 1; Rows: 24; Columns: 80;
    A:
      #255#7' Please select the qualities of the players you are looking for.'#0#13' '#0#2 +
      #255#4'┌─'#0#77'┐' +
      '│'#255#7'╔═'#0#23'╤═'#0#21'╤═'#0#10'╤═'#0#15'╕'#255#4'│' +
      '│'#255#7'║'#255#23' PRICE RANGE '#0#11#255#7'│'#255#23' POSITION '#0#12#255#7'│'#255#23' AGE '#0#6#255#7'│' +
      #255#23' HARDNESS '#0#6#255#7'│'#255#4'│' +
      '│'#255#7'╟─'#0#21'┬─┼─'#0#19'┬─┼─'#0#8'┬─┼─'#0#13'┬─┤'#255#4'│';
    B:
      '│'#255#7'║ up to 150,0'#0#2' '#0#7'│ │ '#0#19'│ │ 18-20 '#0#2'│ │ soft '#0#8'│ │'#255#4'│' +
      '│'#255#7'╟─'#0#21'┼─┤ '#0#19'│ ├─'#0#8'┼─┤ hard '#0#8'│ │'#255#4'│' +
      '│'#255#7'║ 150,0'#0#2' to 300,0'#0#2' '#0#2'│ │ '#0#19'│ │ 21-23 '#0#2'│ ├─'#0#13'┴─┤'#255#4'│' +
      '│'#255#7'╟─'#0#21'┼─┤ '#0#19'│ ├─'#0#8'┼─┤'#255#23' CONFIDENCE '#0#4#255#7'│'#255#4'│' +
      '│'#255#7'║ 300,0'#0#2' to ½ million │ │ '#0#19'│ │ 24-26 '#0#2'│ ├─'#0#13'┬─┤'#255#4'│';
    C:
      '│'#255#7'╟─'#0#21'┼─┤ '#0#19'│ ├─'#0#8'┼─┤ unconfident  │ │'#255#4'│' +
      '│'#255#7'║ ½ mill to 3/4 mill '#0#2'│ │ '#0#19'│ │ 27-29 '#0#2'│ │ confident '#0#3'│ │'#255#4'│' +
      '│'#255#7'╟─'#0#21'┼─┤ '#0#19'│ ├─'#0#8'┼─┼─'#0#13'┴─┤'#255#4'│' +
      '│'#255#7'║ 3/4 mill to 1 mill '#0#2'│ │ '#0#19'│ │ 30-32 '#0#2'│ │'#255#23' FITNESS '#0#7#255#7'│'#255#4'│' +
      '│'#255#7'╟─'#0#21'┼─┤ '#0#19'│ ├─'#0#8'┼─┼─'#0#13'┬─┤'#255#4'│';
    D:
      '│'#255#7'║ 1 mill to 2 mill '#0#4'│ │ '#0#19'│ │ over 32 │ │ unfit '#0#7'│ │'#255#4'│' +
      '│'#255#7'╟─'#0#21'┼─┤ '#0#19'│ ├─'#0#8'┴─┤ fit '#0#9'│ │'#255#4'│' +
      '│'#255#7'║ 2 mill to 4 mill '#0#4'│ │ '#0#19'│ │'#255#3' '#0#10#255#7'├─'#0#13'┴─┤'#255#4'│' +
      '│'#255#7'╟─'#0#21'┼─┤ '#0#19'│ │'#255#3'  select '#0#2#255#7'│'#255#23' NATIONALITY '#0#3#255#7'│'#255#4'│';
    E:
      '│'#255#7'║ over 4 million '#0#6'│ ├─'#0#19'┴─┘'#255#3' '#255#10'╔═'#0#5'╗'#255#3'  '#255#7'├─'#0#13'┬─┤' +
      #255#4'│' +
      '│'#255#7'╙─'#0#21'┴─┘ '#0#22#255#3' '#255#10'║'#255#14' DONE '#255#10'║'#255#3'  '#255#7'│ domestic '#0#4 +
      '│ │'#255#4'│' +
      '│'#255#7' '#0#48#255#3' '#255#10'╚═'#0#5'╝'#255#3'  '#255#7'│ foreign '#0#5'│ │'#255#4'│' +
      '│'#255#7' '#0#43#255#14' '#0#4#255#3'  or hit '#0#2#255#7'└─'#0#13'┴─┘'#255#4'│';
    F:
      '└──'#255#14#24#25#27#26#255#7'-'#255#5'move'#255#4'──'#255#14#17'┘'#255#7'-'#255#5'select'#255#4'─'#0#21 +
      #255#14'spacebar'#255#3' to find players'#255#4'─'#0#9'┘');
  GameNameBox: record           { 3 rows 1, columns 58..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..32] of Char;
  end = (Cell: 58; Rows: 3; Columns: 23;
    A:
      #255#7'┌─'#0#20'┐' +
      '│'#255#4' GAME NAME: '#0#9#255#7'│' +
      '└─'#0#20'┘');
  SavedGameLabel: record           { row 19, columns 48..63 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..15] of Char;
  end = (Cell: 1488; Rows: 1; Columns: 16;
    A:
      #255#19'saved game '#0#5);
  PlayerMenuScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..249] of Char;
    B: array[1..109] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#7' '#0#24 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#2'╔═'#0#16'╦═╕  ' +
      #0#2'║ '#255#5'Reposition '#255#7' '#0#4'║ │  ' +
      #0#2'╟─'#0#16'╫─┤  ' +
      #0#2'║'#255#5' Club position '#0#2#255#7'║ │  ' +
      #0#2'╟─'#0#16'╫─┤  ' +
      #0#2'║'#255#5' Sell '#0#11#255#7'║ │  ' +
      #0#2'╟─'#0#16'╫─┤  ' +
      #0#2'║'#255#5' Take off T.M '#0#3#255#7'║ │  ' +
      #0#2'╟─'#0#16'╫─┤  ' +
      #0#2'║'#255#5' Change tactics  '#255#7'║ │  ' +
      #0#2'╟─'#0#16'╫─┤  ' +
      #0#2'║'#255#5' New contract '#0#3#255#7'║ │  ' +
      #0#2'╟─'#0#16'╫─┤  ';
    B:
      #0#2'║'#255#5' Fire '#0#11#255#7'║ │  ' +
      #0#2'╟─'#0#16'╫─┤  ' +
      #0#2'║'#255#14' Continue '#0#7#255#7'║ │  ' +
      #0#2'╚═'#0#16'╩═╛  ' +
      #0#25 +
      #0#25 +
      #0#4#255#14#24#25#255#7'-'#255#5'move'#255#7' '#255#14#17'┘'#255#7'-'#255#5'select  '#255#7'  ');
  ContractEndingScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..249] of Char;
    B: array[1..4] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#5' '#0#24 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#5'.'#0#18' ' +
      #0#25 +
      #255#7' '#255#4'┌─'#0#21'┐' +
      #255#7' '#255#4'│ '#0#21'│' +
      #255#7' '#255#4'│'#255#7'  HAS ONLY 10 WEEKS '#0#2#255#4'│' +
      #255#7' '#255#4'│'#255#7' '#0#21#255#4'│' +
      #255#7' '#255#4'│'#255#7' '#0#2'OF HIS CONTRACT '#0#3#255#4'│' +
      #255#7' '#255#4'│'#255#7' '#0#21#255#4'│' +
      #255#7' '#255#4'│'#255#7' LEFT. DO YOU WANT TO '#255#4'│' +
      #255#7' '#255#4'│'#255#7' '#0#21#255#4'│' +
      #255#7' '#255#4'│'#255#7' OFFER HIM A NEW ONE. '#255#4'│' +
      #255#7' '#255#4'│'#255#7' '#0#21#255#4'│' +
      #255#7' '#255#4'└─'#0#21'┘' +
      #255#7' '#0#24 +
      #0#25 +
      #0#25;
    B:
      #0#25 +
      #0#25);
  MainMenuScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..219] of Char;
    B: array[1..241] of Char;
    C: array[1..188] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#3' '#0#24 +
      #0#25 +
      #0#25 +
      #0#2'╔═'#0#19'╗ ' +
      #0#2'║ '#0#19'║ ' +
      #0#2'║ '#0#19'║ ' +
      #0#2'║'#255#2' Players '#0#10#255#3' ║ ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Next opponents '#0#4#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Transfer market '#0#3#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Use scout '#0#9#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' New staff '#0#9#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' League tables '#0#5#255#3'║'#255#6' ';
    B:
      #255#2' '#255#6' '#255#3'║'#255#2' League results '#0#4#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Cup results '#0#7#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Weekly fixtures '#0#3#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Fixture list '#0#6#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Statistics '#0#8#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Player/team history'#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Seasonal history '#0#2#255#3'║'#255#6' ';
    C:
      #255#2' '#255#6' '#255#3'║'#255#2' Other teams '#0#7#255#3'║'#255#6' ' +
      #255#2'  '#255#3'║'#255#2' Game configuration '#255#3'║'#255#6' ' +
      #255#2'  '#255#3'║ '#255#2'Cashflow '#0#10#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'╚═'#255#14#24#25#255#7'-'#255#5'move'#255#3'══'#255#14#17'┘'#255#7'-'#255#5'select' +
      #255#3'═╝'#255#6' ' +
      #255#2' '#255#7' '#255#14'  F7'#255#7'-'#255#4'Save'#255#14'  F10'#255#7'-'#255#4'Quit '#255#14'  '#255#7' ');
  IsRetiringScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..174] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#5' '#0#24 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#5'.'#0#18' ' +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #255#7' '#0#24 +
      #0#2'┌─'#0#20'┐' +
      '  │ '#0#20'│' +
      '  │ '#0#7'I S '#0#9'│' +
      '  │ '#0#2'R E T I R I N G '#0#2'│' +
      '  │  A T  T H E  E N D  │' +
      '  │ '#0#7'O F '#0#9'│' +
      '  │'#255#11'  T H I S  Y E A R '#0#2#255#7'│' +
      '  │ '#0#20'│' +
      '  └─'#0#20'┘' +
      ' '#0#24 +
      #0#25 +
      #0#25);
  SquadKeysLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..100] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#14#17'┘'#255#7'-'#255#5'move player  '#255#14' '#0#7'spacebar'#255#7'-'#255#5'more options '#0#3#255#14 +
      'H'#255#7'-'#255#5'hire youth player '#0#2#255#14'Esc'#255#7'-'#255#5'exit'#255#7' ');
  PutHereLabel: record           { row 25, columns 1..45 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..33] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 45;
    A:
      #255#14#17'┘'#255#7'-'#255#11'PUT HERE '#0#3#255#5' '#255#14' '#0#16#255#5' '#0#11);
  NameHintLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..49] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#14' Type in an initial followed by your surname '#0#35);
  ConfigurationScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..240] of Char;
    B: array[1..53] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#7' '#0#24 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      ' ╔═'#0#19'╦═╕' +
      ' ║ '#255#5'Watch match'#255#7' '#0#7'║ │' +
      ' ╟─'#0#19'╫─┤' +
      ' ║'#255#5' Sacking '#0#8#255#7' '#0#2'║ │' +
      ' ╟─'#0#19'╫─┤' +
      ' ║'#255#5' Auto save game  '#255#7' '#0#2'║ │' +
      ' ╟─'#0#19'╫─┤' +
      ' ║'#255#5' Friendlies '#0#5#255#7' '#0#2'║ │' +
      ' ╟─'#0#19'╫─┤' +
      ' ║'#255#5' Auto player select '#255#7'║ │' +
      ' ╟─'#0#19'╫─┤' +
      ' ║'#255#5' '#255#14'Continue '#0#4#255#5' '#0#2#255#7' '#0#2'║ │' +
      ' ╚═'#0#19'╩═╛' +
      ' '#0#24 +
      #0#25 +
      #0#25;
    B:
      #0#4#255#14#24#25#255#7'-'#255#5'move'#255#7' '#255#14#17'┘'#255#7'-'#255#5'select'#255#7' '#0#3 +
      #0#4#255#14' '#0#16#255#5'  '#255#7'  ');
  AfterMatchLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..100] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7'  '#255#14'spacebar'#255#7'-'#255#5'view commentary  '#255#14'P'#255#7'-'#255#5'print commentary  ' +
      #255#14#17'┘'#255#7'-'#255#5'bench  any other key to exit ');
  TransferHistoryScreen: record           { 25 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..203] of Char;
  end = (Cell: 1; Rows: 25; Columns: 80;
    A:
      #255#7' '#0#25'PLAYER TRANSFER HISTORY '#0#30 +
      '╔═'#0#77'╗' +
      '║ '#0#77'║' +
      '║ '#0#77'║' +
      '╟─'#0#77'╢' +
      '║ '#0#77'║' +
      '║ '#0#77'║' +
      '╟─'#0#77'╢' +
      '║ '#0#77'║' +
      '║ '#0#77'║' +
      '╟─'#0#77'╢' +
      '║ '#0#77'║' +
      '║ '#0#77'║' +
      '╟─'#0#77'╢' +
      '║ '#0#77'║' +
      '║ '#0#77'║' +
      '╟─'#0#77'╢' +
      '║ '#0#77'║' +
      '║ '#0#77'║' +
      '╟─'#0#77'╢' +
      '║ '#0#77'║' +
      '║ '#0#77'║' +
      '╚═'#0#77'╝' +
      ' '#0#79 +
      ' '#255#14'  '#24#25#255#7'-'#255#5'more'#255#14' '#0#2#17'┘'#255#7'-'#255#5'team histories '#0#41#255#14 +
      'Esc'#255#7'-'#255#5'exit');
  ChangeKeyLabel: record           { row 25, columns 1..23 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..31] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 23;
    A:
      #255#5' '#255#14'INS'#255#7'-'#255#5'Change information');
  StoredSeasonScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..236] of Char;
    B: array[1..179] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#3' '#0#24 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#25 +
      #0#2'╔═'#0#19'╗ ' +
      #0#2'║ '#255#2'League tables'#255#3' '#0#5'║ ' +
      #255#2' '#255#3' ╟─'#0#19'╢ ' +
      #255#2' '#255#3' ║'#255#2' Cup results '#0#7#255#3'║ ' +
      #255#2' '#255#6' '#255#3'╟─'#0#19'╢'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Fixture list '#0#6#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'╟─'#0#19'╢'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Statistics '#0#8#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'╟─'#0#19'╢'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Player/team history'#255#3'║'#255#6' ';
    B:
      #255#2' '#255#6' '#255#3'╟─'#0#19'╢'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#2' Squads '#0#12#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'╟─'#0#19'╢'#255#6' ' +
      #255#2' '#255#6' '#255#3'║'#255#14' CONTINUE '#0#10#255#3'║'#255#6' ' +
      #255#2' '#255#6' '#255#3'╚═'#255#14#24#25#255#7'-'#255#5'move'#255#3'══'#255#14#17'┘'#255#7'-'#255#5'select' +
      #255#3'═╝'#255#6' ' +
      #255#2' '#255#6' '#255#3' '#0#22 +
      #255#2'  '#255#3' '#0#22 +
      #255#2' '#255#6' '#255#3' '#0#22 +
      #255#2' '#255#7' '#255#3' '#0#22);
  ClubListScreen: record           { 24 rows 1, columns 1..19 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..151] of Char;
  end = (Cell: 1; Rows: 24; Columns: 19;
    A:
      #255#7' '#0#18 +
      '┌─'#0#16'┐' +
      '│ '#0#16'│' +
      '├─'#0#16'┤' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '│ '#0#16'│' +
      '├─'#255#14#24#25#255#7'-'#255#5'move'#255#7'─'#0#8'┤' +
      '└─'#255#14#27#26#255#7'-'#255#5'division'#255#7'─'#0#4'┘' +
      ' '#0#18 +
      #0#19);
  CupDrawLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..39] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7'  '#255#112' CUP DRAW '#255#7' '#0#50#255#141'press any key '#0#3);
  PressAnyKeyLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..21] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#141' '#0#31'press any key '#0#34);
  ResultsLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..39] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7'  '#255#112' RESULTS  '#255#7' '#0#50#255#141'press any key '#0#3);
  SelectTeamKeys: record           { 2 rows 22, columns 1..19 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..58] of Char;
  end = (Cell: 1681; Rows: 2; Columns: 19;
    A:
      #255#7'├─'#255#14#27#26#255#7'-'#255#5'division'#255#7'─'#0#4'┤' +
      '└─'#255#14#17'┘'#255#7'─'#255#5'select'#255#7'─'#255#5'team'#255#7'──┘');
  FixtureListScreen: record           { 24 rows 1, columns 20..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..214] of Char;
    B: array[1..46] of Char;
  end = (Cell: 20; Rows: 24; Columns: 61;
    A:
      #255#7' '#0#60 +
      #0#2'┌─'#0#50'┬─'#0#4'┐' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│' +
      '  │ '#0#50'│ '#0#4'│';
    B:
      '  └──'#255#5'PgDn'#255#7','#255#5'PgUp'#255#7'-'#255#5'more'#255#7'─'#0#34'┴─'#0#4'┘' +
      ' '#0#60 +
      #0#61 +
      #0#61);
  SackedScreen: record           { 24 rows 1, columns 20..55 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..249] of Char;
    B: array[1..10] of Char;
  end = (Cell: 20; Rows: 24; Columns: 36;
    A:
      #255#2' '#0#35 +
      #0#7#255#112' ┌─'#0#14'┐ '#255#2' '#0#9 +
      #0#7#255#112' │  YOU''VE BEEN  │ '#255#2' '#0#9 +
      #0#7#255#112' │ '#0#14'│ '#255#2' '#0#9 +
      #0#7#255#112' │ '#0#3#255#240'SACKED'#255#112' '#0#4'│ '#255#2' '#0#9 +
      #0#7#255#112' │ '#0#14'│ '#255#2' '#0#9 +
      #0#7#255#112' │ AND CURRENTLY │ '#255#2' '#0#9 +
      #0#7#255#112' │ '#0#14'│ '#255#2' '#0#9 +
      #0#7#255#112' │ '#0#4'HAVE '#0#5'│ '#255#2' '#0#9 +
      #0#7#255#112' │ '#0#14'│ '#255#2' '#0#9 +
      #0#7#255#112' │ '#0#2'NO TEAM '#0#4'│ '#255#2' '#0#9 +
      #0#7#255#112' └─'#0#14'┘ '#255#2' '#0#9 +
      #0#36 +
      #0#36 +
      #0#36 +
      #0#36 +
      #0#36 +
      #0#36 +
      #0#36;
    B:
      #0#36 +
      #0#36 +
      #0#36 +
      #0#36 +
      #0#36);
  NoInterestBox: record           { 11 rows 13, columns 26..46 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..159] of Char;
  end = (Cell: 986; Rows: 11; Columns: 21;
    A:
      #255#5'┌─'#0#18'┐' +
      '│'#255#14' '#0#4'NO TEAM '#0#6#255#5'│' +
      '│'#255#14' '#0#18#255#5'│' +
      '│'#255#14' '#0#2'IS SHOWING ANY  '#255#5'│' +
      '│'#255#14' '#0#18#255#5'│' +
      '│'#255#14' '#0#4'INTEREST '#0#5#255#5'│' +
      '│'#255#14' '#0#18#255#5'│' +
      '│'#255#14' IN YOUR SERVICES  '#255#5'│' +
      '│'#255#14' '#0#18#255#5'│' +
      '│'#255#14' '#0#3'AT PRESENT '#0#4#255#5'│' +
      '└─'#0#18'┘');
  YouAreSackedScreen: record           { 24 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..223] of Char;
    B: array[1..242] of Char;
    C: array[1..226] of Char;
    D: array[1..201] of Char;
    E: array[1..67] of Char;
  end = (Cell: 1; Rows: 24; Columns: 80;
    A:
      #255#3' '#0#11#255#15'╔═'#0#48'╗'#255#3' '#0#16 +
      #0#12#255#15'║'#255#32' '#0#8'┌─┐ '#0#36#255#15'║'#255#3' '#0#16 +
      #0#12#255#15'║'#255#32' '#0#3'│ │  │ │  │ │ '#0#2'│ '#0#27#255#15'║'#255#3' '#0#16 +
      #0#12#255#15'║'#255#32' '#0#3'│ │  │ │  │ │ '#0#2'│ '#0#27#255#15'║'#255#3' '#0#16 +
      #0#12#255#15'║'#255#32' '#0#3'└─┤  └─┘  └─┘ '#0#2'├──┐  ┌──┐  │  │  ┌──┐ '#0#6#255#15'║'#255#3' '#0#16 +
      #0#12#255#15'║'#255#32' '#0#5'│ '#0#12'│  │  │  │  │  │  ├──┘ '#0#6#255#15'║'#255#3' '#0#16;
    B:
      #0#12#255#15'║'#255#32' ─'#0#4'┘ '#0#5'│ '#0#5'│  │  └──┤ '#0#2'\/ '#0#2'└─'#0#2' '#0#6#255#15'║'#255#3' ' +
      #0#16 +
      #0#12#255#15'║'#255#32' '#0#12'│ '#0#34#255#15'║'#255#3' '#0#16 +
      #0#12#255#15'║'#255#32' '#0#12'│ '#0#34#255#15'║'#255#3' '#0#16 +
      #0#12#255#15'║'#255#32' '#0#12'│ '#0#6'┌─'#0#3'┐ '#0#2'┌─'#0#3'┐ '#0#2'├─'#0#3'┐ '#0#3#255#15'║'#255#3' ' +
      #0#16 +
      #0#12#255#15'║'#255#32' '#0#12'├─'#0#2'┐ '#0#2'│ '#0#3'│ '#0#2'│ '#0#3'│ '#0#2'│ '#0#3'│ '#0#3#255#15'║' +
      #255#3' '#0#16 +
      #0#12#255#15'║'#255#32' '#0#12'│ '#0#2'│ '#0#2'├─'#0#3'┘ '#0#2'├─'#0#3'┘ '#0#2'│ '#0#3'│ '#0#3#255#15'║' +
      #255#3' '#0#16;
    C:
      #0#12#255#15'║'#255#32' '#0#12'│ '#0#2'│ '#0#2'│ '#0#7'│ '#0#7'│ '#0#3'│ '#0#3#255#15'║'#255#3' '#0#16 +
      #0#12#255#15'║'#255#32' '#0#12'└─'#0#2'┘ '#0#2'└─'#0#4' '#0#2'└─'#0#4' '#0#2'│ '#0#3'│ '#0#3#255#15'║'#255#3 +
      ' '#0#16 +
      #255#12' '#0#11#255#15'║'#255#32' '#0#48#255#15'║'#255#12' '#0#16 +
      ' '#255#15'╔═'#0#9'╩═'#0#48'╩═'#0#15'╗' +
      #255#12' '#255#15'║'#255#79' '#0#6'┌─'#0#5' '#0#5'┌─'#0#5'┐ '#0#4'┌─'#0#5' '#0#3'│ '#0#3'│ '#0#5'┌─'#0#5' ' +
      #0#10'│  '#255#15'║' +
      #255#12' '#255#15'║'#255#79' '#0#6'│ '#0#11'│ '#0#5'│ '#0#4'│ '#0#9'│ '#0#3'│ '#0#5'│ '#0#16'│  '#255#15'║';
    D:
      #255#12' '#255#15'║'#255#79' '#0#6'│ '#0#11'│ '#0#5'│ '#0#4'│ '#0#9'│ '#0#3'│ '#0#5'│ '#0#16'│  '#255#15'║' +
      #255#12' '#255#15'║'#255#79' '#0#6'└─'#0#6'┐ '#0#3'├─'#0#5'┤ '#0#4'│ '#0#9'├─'#0#3'┴─┐ '#0#3'├─'#0#5' '#0#3 +
      '┌─'#0#5'┤  '#255#15'║' +
      #255#12' '#255#15'║'#255#79' '#0#14'│ '#0#3'│ '#0#5'│ '#0#4'│ '#0#9'│ '#0#5'│ '#0#3'│ '#0#9'│ '#0#5'│  ' +
      #255#15'║' +
      #255#12' '#255#15'║'#255#79' '#0#14'│ '#0#3'│ '#0#5'│ '#0#4'│ '#0#9'│ '#0#5'│ '#0#3'│ '#0#9'│ '#0#5'│  ' +
      #255#15'║';
    E:
      #255#12' '#255#15'║'#255#79'  ─'#0#12'┘ '#0#3'│ '#0#5'│ '#0#4'└─'#0#5' '#0#3'│ '#0#5'│ '#0#3'└─'#0#5' '#0#3 +
      '└─'#0#5'┘  '#255#15'║' +
      #255#12' '#255#15'╚═'#0#76'╝');
  WantToHireBox: record           { 11 rows 13, columns 26..46 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..140] of Char;
  end = (Cell: 986; Rows: 11; Columns: 21;
    A:
      #255#7'┌─'#0#18'┐' +
      '│ '#0#18'│' +
      '│ '#0#18'│' +
      '│'#255#14' '#0#2'WANT TO HIRE '#0#3#255#7'│' +
      '│'#255#14' '#0#18#255#7'│' +
      '│'#255#14' '#0#2'YOU AS THEIR '#0#3#255#7'│' +
      '│'#255#14' '#0#18#255#7'│' +
      '│'#255#14' '#0#2'MANAGER.'#0#5' '#0#2#255#7'│' +
      '│'#255#14' '#0#18#255#7'│' +
      '│'#255#14' '#0#2'NEXT WEEK '#0#6#255#7'│' +
      '└─'#0#18'┘');
  GroupTablesScreen: record           { 24 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..202] of Char;
    B: array[1..250] of Char;
    C: array[1..219] of Char;
    D: array[1..156] of Char;
  end = (Cell: 1; Rows: 24; Columns: 80;
    A:
      #255#7' '#0#79 +
      #0#5'EUROPEAN CUP GROUP STAGE '#0#50 +
      #0#5'Group A winner plays group B winner in final '#0#30 +
      #0#80 +
      #0#80 +
      #0#5'GROUP A '#0#67 +
      #0#4'┌─'#0#16'┬──'#255#5'P'#255#7'─┬─'#255#5'HW'#255#7'─┬─'#255#5'HD'#255#7'─┬─'#255#5'HL'#255#7'─┬─'#255#5 +
      'AW'#255#7'─┬─'#255#5'AD'#255#7'─┬─'#255#5'AL'#255#7'─┬─'#0#2#255#5'F'#255#7'─┬─'#0#2#255#5'A'#255#7'─┬─' +
      #255#5'PTS'#255#7'─┐ '#0#3;
    B:
      #0#4'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ '#0#4'│ '#0#3 +
      #0#4'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ '#0#4'│ '#0#3 +
      #0#4'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ '#0#4'│ '#0#3 +
      #0#4'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ '#0#4'│ '#0#3 +
      #0#4'└─'#0#16'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#4'┴─'#0#4'┴─'#0#4'┘ '#0#3;
    C:
      #0#80 +
      #0#80 +
      #0#5'GROUP B '#0#67 +
      #0#4'┌─'#0#16'┬──'#255#5'P'#255#7'─┬─'#255#5'HW'#255#7'─┬─'#255#5'HD'#255#7'─┬─'#255#5'HL'#255#7'─┬─'#255#5 +
      'AW'#255#7'─┬─'#255#5'AD'#255#7'─┬─'#255#5'AL'#255#7'─┬─'#0#2#255#5'F'#255#7'─┬─'#0#2#255#5'A'#255#7'─┬─' +
      #255#5'PTS'#255#7'─┐ '#0#3 +
      #0#4'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ '#0#4'│ '#0#3 +
      #0#4'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ '#0#4'│ '#0#3;
    D:
      #0#4'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ '#0#4'│ '#0#3 +
      #0#4'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ '#0#4'│ '#0#3 +
      #0#4'└─'#0#16'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#4'┴─'#0#4'┴─'#0#4'┘ '#0#3 +
      #0#80 +
      #0#80 +
      #0#80);
  GroupTablesNextLabel: record           { 2 rows 20, columns 1..40 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..68] of Char;
  end = (Cell: 1521; Rows: 2; Columns: 40;
    A:
      #255#7' '#0#2'EUROPEAN CUP GROUP STAGE TABLES'#255#5' '#0#5 +
      #0#3#255#7' '#0#10'ON NEXT PAGE '#0#7#255#5' '#0#5);
  NextGameOrPreviousBox: record           { 2 rows 5, columns 58..79 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..53] of Char;
  end = (Cell: 378; Rows: 2; Columns: 22;
    A:
      #255#3'║'#255#2' '#255#14'PLAY NEXT GAME '#0#4#255#3'║' +
      '║'#255#2' Previous player '#0#3#255#3'║');
  NextGameBox: record           { 2 rows 5, columns 58..79 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..33] of Char;
  end = (Cell: 378; Rows: 2; Columns: 22;
    A:
      #255#3'║'#255#2' '#255#14'PLAY NEXT GAME '#0#4#255#3'║' +
      '╟─'#0#19'╢');
  NextPlayerBox: record           { 3 rows 4, columns 58..79 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..35] of Char;
  end = (Cell: 298; Rows: 3; Columns: 22;
    A:
      #255#3'╔═'#0#19'╗' +
      '║'#255#2' '#255#14'NEXT PLAYER '#0#7#255#3'║' +
      '╟─'#0#19'╢');
  PressAnyKeyLabel: record           { row 22, columns 62..74 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..15] of Char;
  end = (Cell: 1742; Rows: 1; Columns: 13;
    A:
      #255#141'press any key');
  RelegatedScreen: record           { 25 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..242] of Char;
    B: array[1..232] of Char;
    C: array[1..216] of Char;
    D: array[1..207] of Char;
  end = (Cell: 1; Rows: 25; Columns: 80;
    A:
      #255#7' ┌─'#0#74'┐  ' +
      ' │'#255#64'▒'#0#74#255#7'│  ' +
      ' │'#255#64'▒'#255#7'┌─'#0#16'┐'#255#64'▒'#0#7#255#7'┌─'#0#16'┐'#255#64'▒'#0#7#255#7'┌─'#0#16'┐'#255#64'▒' +
      #255#7'│  ' +
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒' +
      #255#7'│  ' +
      ' │'#255#64'▒'#255#7'├─'#0#16'┤'#255#64'▒'#0#7#255#7'├─'#0#16'┤'#255#64'▒'#0#7#255#7'├─'#0#16'┤'#255#64'▒' +
      #255#7'│  ' +
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒' +
      #255#7'│  ' +
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒' +
      #255#7'│  ';
    B:
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒' +
      #255#7'│  ' +
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒' +
      #255#7'│  ' +
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒' +
      #255#7'│  ' +
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒' +
      #255#7'│  ' +
      ' │'#255#64'▒'#255#7'└─'#0#16'┘'#255#64'▒'#0#7#255#7'└─'#0#16'┘'#255#64'▒'#0#7#255#7'└─'#0#16'┘'#255#64'▒' +
      #255#7'│  ' +
      ' │'#255#64'▒'#0#74#255#7'│  ';
    C:
      ' │'#255#64'▒'#255#7'┌─'#0#16'┐'#255#64'▒'#0#7#255#7'┌─'#0#16'┐'#255#64'▒'#0#6#255#7'┌─'#0#19'┘  ' +
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#6#255#7'│ '#0#22 +
      ' │'#255#64'▒'#255#7'├─'#0#16'┤'#255#64'▒'#0#7#255#7'├─'#0#16'┤'#255#64'▒'#0#6#255#7'│ '#0#22 +
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#6#255#7'│ '#255#4'╔═'#0#16'╗' +
      #255#7' '#0#2 +
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#6#255#7'│ '#255#4'║'#255#7 +
      ' RELEGATED TEAMS '#255#4'║'#255#7' '#0#2;
    D:
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#6#255#7'│ '#255#4'╚═'#0#16'╝' +
      #255#7' '#0#2 +
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#6#255#7'│ '#0#22 +
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#6#255#7'│ '#0#22 +
      ' │'#255#64'▒'#255#7'│ '#0#16'│'#255#64'▒'#0#7#255#7'│ '#0#16'│'#255#64'▒'#0#6#255#7'│ '#0#22 +
      ' │'#255#64'▒'#255#7'└─'#0#16'┘'#255#64'▒'#0#7#255#7'└─'#0#16'┘'#255#64'▒'#0#6#255#7'│ '#0#22 +
      ' │'#255#64'▒'#0#53#255#7'│ '#0#22 +
      ' └─'#0#53'┘ '#0#22);
  PromotedScreen: record           { 25 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..242] of Char;
    B: array[1..232] of Char;
    C: array[1..247] of Char;
    D: array[1..162] of Char;
  end = (Cell: 1; Rows: 25; Columns: 80;
    A:
      #255#7' ┌─'#0#74'┐  ' +
      ' │'#255#48'▒'#0#74#255#7'│  ' +
      ' │'#255#48'▒'#255#7'┌─'#0#16'┐'#255#48'▒'#0#7#255#7'┌─'#0#16'┐'#255#48'▒'#0#7#255#7'┌─'#0#16'┐'#255#48'▒' +
      #255#7'│  ' +
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒' +
      #255#7'│  ' +
      ' │'#255#48'▒'#255#7'├─'#0#16'┤'#255#48'▒'#0#7#255#7'├─'#0#16'┤'#255#48'▒'#0#7#255#7'├─'#0#16'┤'#255#48'▒' +
      #255#7'│  ' +
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒' +
      #255#7'│  ' +
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒' +
      #255#7'│  ';
    B:
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒' +
      #255#7'│  ' +
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒' +
      #255#7'│  ' +
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒' +
      #255#7'│  ' +
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒' +
      #255#7'│  ' +
      ' │'#255#48'▒'#255#7'└─'#0#16'┘'#255#48'▒'#0#7#255#7'└─'#0#16'┘'#255#48'▒'#0#7#255#7'└─'#0#16'┘'#255#48'▒' +
      #255#7'│  ' +
      ' │'#255#48'▒'#0#74#255#7'│  ';
    C:
      ' │'#255#48'▒'#255#7'┌─'#0#16'┐'#255#48'▒'#0#7#255#7'┌─'#0#16'┐'#255#48'▒'#0#6#255#7'┌─'#0#19'┘  ' +
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#6#255#7'│ '#0#22 +
      ' │'#255#48'▒'#255#7'├─'#0#16'┤'#255#48'▒'#0#7#255#7'├─'#0#16'┤'#255#48'▒'#0#6#255#7'│ '#0#22 +
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#6#255#7'│  ╔═'#0#15'╗ '#0#2 +
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#6#255#7'│  ║ PROMOTED TEAMS ║ ' +
      #0#2 +
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#6#255#7'│  ╚═'#0#15'╝ '#0#2;
    D:
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#6#255#7'│ '#0#22 +
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#6#255#7'│ '#0#22 +
      ' │'#255#48'▒'#255#7'│ '#0#16'│'#255#48'▒'#0#7#255#7'│ '#0#16'│'#255#48'▒'#0#6#255#7'│ '#0#22 +
      ' │'#255#48'▒'#255#7'└─'#0#16'┘'#255#48'▒'#0#7#255#7'└─'#0#16'┘'#255#48'▒'#0#6#255#7'│ '#0#22 +
      ' │'#255#48'▒'#0#53#255#7'│ '#0#22 +
      ' └─'#0#53'┘ '#0#22);
  QuickResultBox: record           { 15 rows 9, columns 23..59 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..246] of Char;
    B: array[1..160] of Char;
  end = (Cell: 663; Rows: 15; Columns: 37;
    A:
      #255#1'┌─'#0#33'┐ ' +
      '├─'#0#33'┤ ' +
      '│'#255#13' '#0#2'┌─'#0#3'┐ ┬ '#0#3'┬ ┬ ┌─'#0#3' ┬ '#0#2'┬ '#0#3#255#1'│ ' +
      '│'#255#13' '#0#2'│ '#0#3'│ │ '#0#3'│ │ │ '#0#4'│ '#0#2'│ '#0#3#255#1'│ ' +
      '│'#255#13' '#0#2'│ '#0#3'│ │ '#0#3'│ │ │ '#0#4'├─'#0#2'┴┐ '#0#2#255#1'│ ' +
      '│'#255#13' '#0#2'│ '#0#3'│ │ '#0#3'│ │ │ '#0#4'│ '#0#3'│ '#0#2#255#1'│ ' +
      '│'#255#13' '#0#2'└─'#0#2'┼┘ └─'#0#3'┤ ┴ └─'#0#3' ┴ '#0#3'┴ '#0#2#255#1'│ ' +
      '│'#255#13' '#0#33#255#1'│ ' +
      '│'#255#13' ┌─'#0#3'┐┌─'#0#3' ┌─'#0#3' ┬ '#0#2'┬ ┬  ──┬── '#255#1'│ ';
    B:
      '│'#255#13' │ '#0#3'││ '#0#4'│ '#0#4'│ '#0#2'│ │ '#0#3'│ '#0#2#255#1'│ ' +
      '│'#255#13' ├─'#0#2'┬┘├─'#0#2'  └─'#0#2'┐ │ '#0#2'│ │ '#0#3'│ '#0#2#255#1'│ ' +
      '│'#255#13' │ '#0#2'│ │ '#0#8'│ │ '#0#2'│ │ '#0#3'│ '#0#2#255#1'│ ' +
      '│'#255#13' ┴ '#0#2'┴ └─'#0#3' ─'#0#3'┘ └─'#0#2'┤ └─'#0#2' ┴ '#0#2#255#1'│ ' +
      '├─'#0#33'┤ ' +
      '└─'#0#33'┘ ');
  EscapeExitsLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..31] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#14' '#0#59#255#7' '#255#5' '#0#8#255#14' Esc'#255#7'-'#255#5'exit'#255#7' ');
  EscapeExitsLabel: record           { row 25, columns 72..79 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..14] of Char;
  end = (Cell: 1992; Rows: 1; Columns: 8;
    A:
      #255#14'Esc'#255#7'-'#255#5'exit');
  GameRatingLabel: record           { row 23, columns 29..48 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..19] of Char;
  end = (Cell: 1789; Rows: 1; Columns: 20;
    A:
      #255#7'GAME RATING'#255#5' ■'#0#7);
  SelectTakerLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..52] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#14#17'┘'#255#7'-'#255#5'select '#0#10'taker '#0#33#255#14'C'#255#7'-'#255#5'computer select '#0#3);
  ApplyForJobKeys: record           { 2 rows 22, columns 1..19 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..54] of Char;
  end = (Cell: 1681; Rows: 2; Columns: 19;
    A:
      #255#7'├─'#255#14#27#26#255#7'-'#255#5'division'#255#7'─'#0#4'┤' +
      '└─'#255#14#17'┘'#255#7'-'#255#5'apply for job'#255#7'┘');
  PitchScreen: record           { 24 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..239] of Char;
    B: array[1..224] of Char;
    C: array[1..246] of Char;
    D: array[1..8] of Char;
  end = (Cell: 1; Rows: 24; Columns: 80;
    A:
      #255#4'┌─'#0#14'┬──┐'#255#7' '#255#12' ONE  '#255#7' '#255#4' '#0#11'┌─'#0#20#255#5'commentary'#255#4'─'#0#5 +
      '┐ ' +
      '│'#255#7'-'#0#14#255#4'│  │'#255#7'┌─'#0#5'┐'#255#4' '#0#11'│ '#0#36'│ ' +
      '├'#255#5'versus'#255#4'─'#0#8'┼──┤'#255#7'│ '#0#5'│'#255#4' '#0#11'│ '#0#36'│ ' +
      '│'#255#7'-'#0#14#255#4'│  │'#255#7'└─'#0#5'┘'#255#4' '#0#11'│ '#0#36'│ ' +
      '└─'#0#14'┴──┘'#255#7' '#255#12' NIL  '#255#7' '#255#4' '#0#11'└─'#0#36'┘ ' +
      #255#2'░'#0#37'▀'#0#2'░'#0#37#255#5' ' +
      #255#2'░░'#255#7'┌─'#0#35'┬─'#0#35'┐'#255#2'░░'#255#5' ' +
      #255#2'░░'#255#7'│ '#0#35'│ '#0#35'│'#255#2'░░'#255#5' ';
    B:
      #255#2'░░'#255#7'│ '#0#35'│ '#0#35'│'#255#2'░░'#255#5' ' +
      #255#2'░░'#255#7'├─'#0#10'┐ '#0#23'│ '#0#23'┌─'#0#10'┤'#255#2'░░'#255#5' ' +
      #255#2'░░'#255#7'│ '#0#10'│ '#0#23'│ '#0#23'│ '#0#10'│'#255#2'░░'#255#5' ' +
      #255#2'░░'#255#7'│ '#0#10'│ '#0#23'│ '#0#23'│ '#0#10'│'#255#2'░░'#255#5' ' +
      #255#2'░░'#255#7'├─'#0#2'┐ '#0#6'│ '#0#23'│ '#0#23'│ '#0#6'┌─'#0#2'┤'#255#2'░░'#255#5' ' +
      #255#2'░'#255#7'┌┘ '#0#2'│ '#0#6'│ '#0#23'│ '#0#23'│ '#0#6'│ '#0#2'└┐'#255#2'░'#255#5' ' +
      #255#2'░'#255#7'│ '#0#3'│ '#0#6'│ '#0#23#9' '#0#23'│ '#0#6'│ '#0#3'│'#255#2'░'#255#5' ';
    C:
      #255#2'░'#255#7'└┐ '#0#2'│ '#0#6'│ '#0#23'│ '#0#23'│ '#0#6'│ '#0#2'┌┘'#255#2'░'#255#5' ' +
      #255#2'░░'#255#7'├─'#0#2'┘ '#0#6'│ '#0#23'│ '#0#23'│ '#0#6'└─'#0#2'┤'#255#2'░░'#255#5' ' +
      #255#2'░░'#255#7'│ '#0#10'│ '#0#23'│ '#0#23'│ '#0#10'│'#255#2'░░'#255#5' ' +
      #255#2'░░'#255#7'│ '#0#10'│ '#0#23'│ '#0#23'│ '#0#10'│'#255#2'░░'#255#5' ' +
      #255#2'░░'#255#7'├─'#0#10'┘ '#0#23'│ '#0#23'└─'#0#10'┤'#255#2'░░'#255#5' ' +
      #255#2'░░'#255#7'│ '#0#35'│ '#0#22#255#8' '#0#12#255#7'│'#255#2'░░'#255#5' ' +
      #255#2'░░'#255#7'│ '#0#35'│ '#0#22#255#8' '#0#12#255#7'│'#255#2'░░'#255#5' ' +
      #255#2'░░'#255#7'└─'#0#35'┴─'#0#35'┘'#255#2'░░'#255#5' ';
    D:
      #255#2'░'#0#78#255#5' ');
  MatchKeysLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..123] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7'  '#255#14#25#24#255#7'-'#255#5'display '#255#14#27#26#255#7'-'#255#5'speed'#255#14' '#0#7'R'#255#7 +
      '-'#255#5'result'#255#14' '#255#7'  '#255#14'spacebar'#255#7'-'#255#5'commentary  '#255#14'F9'#255#7'-' +
      #255#5#14'  '#255#14'Esc'#255#7','#255#14#17'┘'#255#7'-'#255#5'bench'#255#7' ');
  TitleScreen: record           { 25 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..210] of Char;
    B: array[1..83] of Char;
  end = (Cell: 1; Rows: 25; Columns: 80;
    A:
      #255#31' '#0#79 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#23'▐▀▀▌ ▐▀▀▌ ▐▀▀▌ '#0#8'▐▀▀▌  ▌  ▐ '#0#23 +
      #0#23'▐  ▌ ▐  ▌ ▐▄▄▌ '#0#8'▐  ▌  ▌  ▐ '#0#7'(c) '#0#12 +
      #0#23'▐  ▌ ▐  ▌ ▐ '#0#5'▀'#0#2' '#0#2'▐  ▌  ▌  ▐ '#0#9'NEW '#0#10 +
      #0#23'▐  ▌ ▐  ▌ ▐ '#0#5'''95 '#0#2'▐  ▌  ▌  ▐ '#0#11'ERA '#0#8 +
      #0#23'▐██▌ ▐  ▌ ▐██ '#0#9'▐  ▌  ▌  ▐██ '#0#11'1992-95 '#0#2 +
      #0#80 +
      #0#80;
    B:
      #0#18#255#19'  Advanced management for football addicts '#0#19 +
      #0#18#255#31' '#0#61 +
      #255#19' '#0#79 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80);
  PlayerDetailsScreen: record           { 24 rows 1, columns 1..55 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..244] of Char;
    B: array[1..217] of Char;
    C: array[1..190] of Char;
  end = (Cell: 1; Rows: 24; Columns: 55;
    A:
      #255#7'┌─'#255#11'PLAYER DETAILS'#255#7'─'#0#36'┐ ' +
      '│ '#0#16'Age '#0#4'Team '#0#22'│ ' +
      '│ Pos. '#0#19'1st pos '#0#19'│ ' +
      '│ Country '#0#16'Height  ''  " '#0#2'Wage '#0#7'│ ' +
      '├─'#0#51'┤ ' +
      '│ Confidence '#255#5'■'#0#15#255#7' '#0#13'footed '#0#3'│ ' +
      '│ Fitness '#0#3#255#5'■'#0#15#255#7' leadership '#255#5'■'#0#7#255#2' '#255#7' '#0#2'│ ' +
      '│ Energy '#0#3#255#5' ■'#0#15#255#7' '#0#23'│ ' +
      '│ Hardness '#0#2#255#5'■'#0#15#255#7' '#0#23'│ ' +
      '├─'#0#51'┤ ';
    B:
      '│ Contract status '#0#35'│ ' +
      '│ Games remaining '#0#13'Value '#0#16'│ ' +
      '├─'#0#34'┬─'#0#15'┤ ' +
      '│ Positioning '#0#22'│'#255#5' previous y/c '#0#2#255#7'│ ' +
      '│ Possession '#0#23'│'#255#5' suspended '#0#5#255#7'│ ' +
      '│ Passing '#0#26'│'#255#5' international  '#255#7'│ ' +
      '│ Tackling '#0#25'│'#255#5' injured '#0#7#255#7'│ ' +
      '│ Mark '#0#29'├─'#0#15'┤ ';
    C:
      '├─'#0#12#255#11'Games'#255#7'─'#0#2#255#11'Goals'#255#7'─'#0#3#255#11'Avg'#255#7'──┤'#255#5' substituted ' +
      #0#3#255#7'│ ' +
      '│ This season '#0#22'│'#255#5' booked '#0#8#255#7'│ ' +
      '│ Club total: '#0#22'│'#255#5' sent off '#0#6#255#7'│ ' +
      '├─'#0#34'┴─'#0#15'┤ ' +
      '│ RATING '#255#5'■'#0#15#255#7' '#0#27'│ ' +
      '└─'#255#14'INS'#255#7'-'#255#5'Player skills'#255#7'─'#0#33'┘ ');
  ManagerPanelScreen: record           { 24 rows 1, columns 1..19 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..236] of Char;
    B: array[1..51] of Char;
  end = (Cell: 1; Rows: 24; Columns: 19;
    A:
      #255#5'┌─'#0#16'┐' +
      '│'#255#7' TEAM '#0#11#255#5'│' +
      '├'#255#7' '#0#16#255#5'┤' +
      '│'#255#7' MANAGER '#0#8#255#5'│' +
      '├'#255#7' '#0#16#255#5'┤' +
      '│'#255#7' MONEY '#0#10#255#5'│' +
      '├'#255#7' '#0#16#255#5'┤' +
      '│'#255#7' LEAGUE POS. '#0#4#255#5'│' +
      '│'#255#7' SEASON '#0#9#255#5'│' +
      '└─'#0#16'┘' +
      '┌─'#0#16'┐' +
      '│'#255#7' NEXT OPPONENTS  '#255#5'│' +
      '├'#255#7' '#0#16#255#5'┤' +
      '│'#255#7' MANAGER '#0#8#255#5'│' +
      '├'#255#7' '#0#16#255#5'┤' +
      '│'#255#7' LEAGUE '#0#9#255#5'│' +
      '├'#255#7' '#0#16#255#5'│' +
      '│'#255#7' LEAGUE POS. '#0#4#255#5'│' +
      '╞═'#0#16'╡';
    B:
      '│'#255#7'COMPETITION '#0#5#255#5'│' +
      '├'#255#7' '#0#16#255#5'┤' +
      '│'#255#7'VENUE '#0#11#255#5'│' +
      '└─'#0#16'┘' +
      ' '#0#18);
  LeagueResultsKeysLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..85] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7' '#255#14#17'┘'#255#7','#255#14#25#255#7'-'#255#5'next '#255#14' Del'#255#7','#255#14#24#255#7'-' +
      #255#5'previous '#0#31#255#14'F5'#255#7'-'#255#5'Print-out'#255#14' Esc'#255#7'-'#255#5'exit ');
  LeagueTablesKeysLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..82] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7' '#255#14#17'┘'#255#7','#255#14#25#255#7'-'#255#5'next '#255#14'Del'#255#7','#255#14#24#255#7'-' +
      #255#5'last '#0#36#255#14'F5'#255#7'-'#255#5'Print-out '#255#14'Esc'#255#7'-'#255#5'exit'#255#14' ');
  StaffListScreen: record           { 24 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..246] of Char;
    B: array[1..204] of Char;
    C: array[1..197] of Char;
    D: array[1..211] of Char;
    E: array[1..86] of Char;
  end = (Cell: 1; Rows: 24; Columns: 80;
    A:
      #255#7' '#0#79 +
      #255#3' '#0#2#255#7' '#0#31#255#3' '#255#0' '#255#13' '#0#2'Currently viewing :'#255#3' '#0#20 +
      #0#3#255#7' '#0#4'┌─'#0#13'┐ '#0#10#255#3' '#255#0'  '#255#3' '#0#41 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'╓─'#0#21'┬─'#0#16'┐ '#0#2 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'║'#255#7' Name '#0#15#255#3' │'#255#14'  '#255#3'  '#255#14' ' +
      #0#11#255#6' '#255#3'│ '#0#2 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'╟─'#0#21'┼─'#0#16'┤ '#0#2 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'║'#255#7' Country '#0#12#255#3' │'#255#14'  '#255#3'  '#255#14' ' +
      #0#11#255#0' '#255#3'│ '#0#2;
    B:
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'╟─'#0#21'┼─'#0#16'┤ '#0#2 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'║'#255#7' Rating '#0#13#255#3' │'#255#2'  '#255#3'  '#255#2' ' +
      #0#12#255#3'│ '#0#2 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'╟─'#0#21'┼─'#0#16'┤ '#0#2 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'║'#255#7' Current team '#0#7#255#3' │'#255#7' '#255#14' '#255#3 +
      '  '#255#14' '#0#11#255#6' '#255#3'│ '#0#2 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'╟─'#0#21'┼─'#0#16'┤ '#0#2;
    C:
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'║'#255#7' Previous team '#0#6#255#3' │'#255#14'  '#255#3'  ' +
      #255#14' '#0#11#255#6' '#255#3'│ '#0#2 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'╟─'#0#21'┼─'#0#8'┬─┬─┬─┬─┤ '#0#2 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'║'#255#7' Cost per game '#0#6#255#3' │ '#0#8'│ │ │ │ │ '#0#2 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'╟─'#0#21'┼─'#0#4'┬─┬─┼─┼─┼─┼─┤ '#0#2;
    D:
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'║'#255#7' Signing-on bonus .'#0#2#255#3' │ '#0#4'│ │ │ │ │ │ │ ' +
      #0#2 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3'╙─'#0#21'┴─'#0#4'┴─┴─┴─┴─┴─┴─┘ '#0#2 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3' '#0#44 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3' '#0#44 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3' '#0#2#255#14'INS'#255#7'-'#255#3' '#0#37 +
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3' '#0#2#255#14'DEL'#255#7'-'#255#3' '#0#37;
    E:
      #0#3#255#7' '#0#4'│ '#0#13'│ '#0#10#255#3' '#0#2#255#14#17'┘'#255#3' '#255#7'-'#255#3' '#255#4'Hire'#255#3 +
      ' '#0#32 +
      #255#14' '#0#2#255#7' '#0#4'└─'#255#5#24#25#255#7'-'#255#5'more'#255#7'─'#0#5'┘ '#0#10#255#6' '#0#43#255#4 +
      ' ');
  NationListScreen: record           { 24 rows 1, columns 56..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..205] of Char;
  end = (Cell: 56; Rows: 24; Columns: 25;
    A:
      #255#7' '#0#24 +
      #0#25 +
      '┌─'#0#16'┐ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '│ '#0#16'│ '#0#5 +
      '├─'#0#16'┤ '#0#5 +
      '├─'#255#5#24#25#255#7'-'#255#5'move'#255#7'─'#0#8'┤ '#0#5 +
      '└─'#255#14#17'┘'#255#7'-'#255#5'select'#255#7'─'#0#6'┘ '#0#5 +
      #0#25 +
      #0#25);
  SelectTeamPlayerLabel: record           { row 25, columns 52..79 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..30] of Char;
  end = (Cell: 1972; Rows: 1; Columns: 28;
    A:
      #255#64' Select your team, player '#0#2);
  ManagerOfTheMonthBox: record           { 8 rows 17, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..149] of Char;
  end = (Cell: 1281; Rows: 8; Columns: 80;
    A:
      #255#7' '#0#10#255#5' ┌─'#255#7'MANAGER OF THE MONTH'#255#5'─'#0#31'┐ '#0#2#255#7' '#0#9 +
      #255#5' '#0#11'├─'#0#52'┤ '#0#12 +
      #0#12'│ '#0#18'-'#0#14' '#0#18'│ '#0#12 +
      #0#12'│ '#0#18'-'#0#14' '#0#18'│ '#0#12 +
      #0#12'│ '#0#18'-'#0#14' '#0#18'│ '#0#12 +
      #0#12'│ '#0#18'-'#0#14' '#0#18'│ '#0#12 +
      #0#12'│ '#0#18'-'#0#14' '#0#18'│ '#0#12 +
      #0#12'└─'#0#52'┘ '#0#12);
  LeagueResultsScreen: record           { 24 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..213] of Char;
  end = (Cell: 1; Rows: 24; Columns: 80;
    A:
      #255#7'LEAGUE RESULTS '#0#65 +
      #0#80 +
      'MATCH NO '#0#71 +
      #255#5' '#0#79 +
      #0#18'┌─'#0#38'┐ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'│ '#0#38'│ '#0#20 +
      #0#18'└─'#0#38'┘ '#0#20 +
      #0#80 +
      #0#80 +
      #0#80);
  TeamHistoryScreen: record           { 24 rows 1, columns 20..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..212] of Char;
    B: array[1..215] of Char;
    C: array[1..245] of Char;
    D: array[1..217] of Char;
    E: array[1..138] of Char;
  end = (Cell: 20; Rows: 24; Columns: 61;
    A:
      #255#7'  ┌─'#0#56'┐' +
      '  │ '#0#26'┌─'#255#11'CUP INFO'#255#7'─'#0#5'┬'#255#11'WINS'#255#7'┬─'#255#11'2nd'#255#7'┐ '#0#2'│' +
      '  │ ┌'#255#11'DIVISIONAL TITLES'#255#7'─┬─'#0#3'┐ │'#255#15'*'#255#5'DOMESTIC CUPS '#255#7'│ '#0#3'│ '#0#3 +
      '│ '#0#2'│' +
      '  │ │'#255#6' '#0#17#255#7'│ '#0#3'│ │'#255#5' EUROPEAN CUPS '#255#7'│ '#0#3'│ '#0#3'│ '#0#2'│' +
      '  │ │'#255#15'*'#255#6' '#0#16#255#7'│ '#0#3'│ └─'#0#14'┴─'#0#3'┴─'#0#3'┘ '#0#2'│';
    B:
      '  │ │'#255#15'*'#255#6' '#0#16#255#7'│ '#0#3'│ '#0#4'┌──'#255#11'RECORD WIN'#255#7'─'#0#9'┐  │' +
      '  │ │'#255#15'*'#255#6' '#0#16#255#7'│ '#0#3'│ '#0#4'│'#255#5'  v '#0#18#255#7'│  │' +
      '  │ │'#255#15'*'#255#6' '#0#16#255#7'│ '#0#3'│ '#0#4'└─'#0#21'┘  │' +
      '  │ └─'#0#17'┴─'#0#3'┘ '#0#4'┌──'#255#11'RECORD DEFEAT'#255#7'─'#0#6'┐  │' +
      '  │ ┌─'#255#11'TEAM LEAGUE STATS'#255#7'─'#0#3'┬'#255#11'MOST'#255#7'─┐│'#255#5'  v '#0#18#255#7'│  │';
    C:
      '  │ │'#255#4'*'#255#5'Most league points '#0#2#255#7'│ '#0#4'│└─'#0#21'┘  │' +
      '  │ │'#255#4'*'#255#5'Most league goals '#0#3#255#7'│ '#0#4'├─'#255#11'NOW'#255#7'─┐ ┌─'#0#16'┐│' +
      '  │ │'#255#4'*'#255#5'Consecutive wins '#0#4#255#7'│ '#0#4'│ '#0#4'│ │ '#0#16'││' +
      '  │ │'#255#4'*'#255#5'Consecutive defeats  '#255#7'│ '#0#4'│ '#0#4'│ │ '#0#16'││' +
      '  │ │'#255#4'*'#255#5'Games without a win  '#255#7'│ '#0#4'│ '#0#4'│ │ '#0#16'││';
    D:
      '  │ │'#255#4'*'#255#5'Games without defeat '#255#7'│ '#0#4'│ '#0#4'│ │ '#255#12'HISTORY + STATS'#255#7' ││' +
      '  │ └─'#0#21'┴─'#0#4'┴─'#0#4'┘ └─'#0#16'┘│' +
      '  │ ┌─'#255#11'PLAYER STATS'#255#7'─'#0#8'┬─'#0#13'┬─'#0#4'┐ '#0#10'│' +
      '  │ │'#255#5' Top scorer (season)  '#255#7'│ '#0#13'│ '#0#4'│ '#0#10'│' +
      '  │ │'#255#5' Top scorer (total) '#0#2#255#7'│ '#0#13'│ '#0#4'│ '#0#10'│';
    E:
      '  │ │'#255#5' Most club games '#0#5#255#7'│ '#0#13'│ '#0#4'│ '#0#10'│' +
      '  │ └─'#0#21'┴─'#0#13'┴─'#0#4'┘ '#0#10'│' +
      '  │'#255#15'*'#255#7' domestic league clubs only '#255#4'* super+domestic league only'#255#7'│' +
      '  └─'#0#56'┘');
  CupResultsKeysLine: record           { row 25, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..123] of Char;
  end = (Cell: 1921; Rows: 1; Columns: 80;
    A:
      #255#7' '#255#14#17'┘'#255#7','#255#14#25#255#7'-'#255#5'next '#255#14'Del'#255#7','#255#14#24#255#7'-' +
      #255#5'last'#255#14'  L'#255#5'.C '#255#14' F'#255#5'.A  '#255#14'U'#255#5'EFA  '#255#14'C'#255#5'.W.C ' +
      #255#14' E'#255#5'.C '#0#13#255#14'F5'#255#7'-'#255#5'Print '#255#14'Esc'#255#7'-'#255#5'exit');
  LeagueTableScreen: record           { 24 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..224] of Char;
    B: array[1..224] of Char;
    C: array[1..224] of Char;
    D: array[1..224] of Char;
    E: array[1..172] of Char;
  end = (Cell: 1; Rows: 24; Columns: 80;
    A:
      #255#7' '#0#79 +
      #0#80 +
      ' ┌──┬─'#0#16'┬──'#255#5'P'#255#7'─┬─'#255#5'HW'#255#7'─┬─'#255#5'HD'#255#7'─┬─'#255#5'HL'#255#7'─┬─'#255#5 +
      'AW'#255#7'─┬─'#255#5'AD'#255#7'─┬─'#255#5'AL'#255#7'─┬─'#0#2#255#5'F'#255#7'─┬─'#0#2#255#5'A'#255#7'─┬─' +
      #255#5'PTS'#255#7'─┐ '#0#3 +
      ' │'#255#4' 1'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3 +
      ' │'#255#4' 2'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3;
    B:
      ' │'#255#4' 3'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3 +
      ' │'#255#4' 4'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3 +
      ' │'#255#4' 5'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3 +
      ' │'#255#4' 6'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3;
    C:
      ' │'#255#4' 7'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3 +
      ' │'#255#4' 8'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3 +
      ' │'#255#4' 9'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3 +
      ' │'#255#4'10'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3;
    D:
      ' │'#255#4'11'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3 +
      ' │'#255#4'12'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3 +
      ' │'#255#4'13'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3 +
      ' │'#255#4'14'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3;
    E:
      ' │'#255#4'15'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3 +
      ' │'#255#4'16'#255#7'│ '#0#16'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#3'│ '#0#4'│ '#0#4'│ ' +
      #0#4'│ '#0#3 +
      ' └──┴─'#0#16'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#3'┴─'#0#4'┴─'#0#4'┴─'#0#4'┘ '#0#3 +
      #0#80 +
      #0#80 +
      #0#80 +
      #0#80);
  PlayerCountBox: record           { 9 rows 16, columns 23..58 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..227] of Char;
  end = (Cell: 1223; Rows: 9; Columns: 36;
    A:
      #255#7'┌─'#0#33'┐' +
      '│'#255#68'▓'#0#33#255#7'│' +
      '│'#255#68'▓'#255#7'PLEASE SELECT NUMBER OF PLAYERS'#255#68'▓▓'#255#7'│' +
      '│'#255#68'▓'#0#33#255#7'│' +
      '│'#255#68'▓'#0#7#255#7'╔═'#0#6'╤═'#0#6'╗'#255#68'▓'#0#8#255#7'│' +
      '│'#255#68'▓'#0#7#255#7'║'#255#5' '#0#2#255#3'ONE'#255#5' '#255#7'│'#255#14' '#255#3'TWO'#255#5' '#0#2#255#7 +
      '║'#255#68'▓'#0#8#255#7'│' +
      '│'#255#68'▓'#0#7#255#7'╚═'#0#6'╧═'#0#6'╝'#255#68'▓'#0#8#255#7'│' +
      '│'#255#68' '#0#33#255#7'│' +
      '└─'#255#14#27#24#25#26#255#7'-'#255#5'move'#255#7'──'#255#14#17'┘'#255#7'-'#255#5' '#0#3'player game'#255#7 +
      '─'#0#3'┘');
  TransferEntryBox: record           { 2 rows 5, columns 2..79 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..65] of Char;
  end = (Cell: 322; Rows: 2; Columns: 78;
    A:
      #255#7' '#0#7'match '#0#44'for '#0#16 +
      #0#4'age '#0#3'club games '#0#5'goals '#0#5'avg '#0#7'position '#0#20);
  CashFlowScreen: record           { 25 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..180] of Char;
    B: array[1..231] of Char;
    C: array[1..237] of Char;
    D: array[1..222] of Char;
    E: array[1..246] of Char;
    F: array[1..185] of Char;
    G: array[1..91] of Char;
  end = (Cell: 1; Rows: 25; Columns: 80;
    A:
      #255#7'┌─'#0#34'┐ '#0#42 +
      '│'#255#5' CASH FLOW FOR '#0#20#255#7'│ ┌─'#255#11'Cash out'#255#7'─'#0#30'╖' +
      '└─'#0#34'┘ ├─'#0#23'┬─┬─┬─┬─┬─┬─┬─┬─╢' +
      '╓─'#255#11'Cash in'#255#7'─'#0#28'┤'#255#4' Player salaries '#0#3#255#7' '#0#3'│ │ │ │ │ │ │ │ ║' +
      '╟─'#0#20'┬─┬─┬─┬─┬─┬─┬─┬─┼─'#0#23'┼─┼─┼─┼─┼─┼─┼─┼─╢';
    B:
      '║ Gate receipts '#0#6'│ │ │ │ │ │ │ │ │'#255#4' Win bonuses '#0#7#255#7' '#0#3'│ │ │ │ │ │ │ │ ║' +
      '╟─'#0#20'┼─┼─┼─┼─┼─┼─┼─┼─┼─'#0#23'┼─┼─┼─┼─┼─┼─┼─┼─╢' +
      '║ Prize money '#0#8'│ │ │ │ │ │ │ │ │'#255#4' Staff salaries '#0#4#255#7' '#0#3'│ │ │ │ │ │ │ │ ║' +
      '╟─'#0#20'┼─┼─┼─┼─┼─┼─┼─┼─┼─'#0#23'┼─┼─┼─┼─┼─┼─┼─┼─╢';
    C:
      '║ TV coverage '#0#8'│ │ │ │ │ │ │ │ │'#255#4' Ground maintenance '#255#7' '#0#3'│ │ │ │ │ │ │ │ ║' +
      '╟─'#0#20'┼─┼─┼─┼─┼─┼─┼─┼─┼─'#0#23'┼─┼─┼─┼─┼─┼─┼─┼─╢' +
      '║ Radio coverage '#0#5'│ │ │ │ │ │ │ │ │'#255#4' Players bought '#0#4#255#7' '#0#3'│ │ │ │ │ │ │ │ ║' +
      '╟─'#0#20'┼─┼─┼─┼─┼─┼─┼─┼─┼─'#0#23'┼─┼─┼─┼─┼─┼─┼─┼─╢';
    D:
      '║ Players sold '#0#7'│ │ │ │ │ │ │ │ │'#255#4' Contracts '#0#9#255#7' '#0#3'│ │ │ │ │ │ │ │ ║' +
      '╟─'#0#20'┼─┼─┼─┼─┼─┼─┼─┼─┼─'#0#23'┼─┼─┼─┼─┼─┼─┼─┼─╢' +
      '║ Sponsorship '#0#8'│ │ │ │ │ │ │ │ │'#255#4' Interest '#0#10#255#7' '#0#3'│ │ │ │ │ │ │ │ ║' +
      '╟─'#0#20'┼─┼─┼─┼─┼─┼─┼─┼─┼─'#0#23'┼─┼─┼─┼─┼─┼─┼─┼─╢';
    E:
      '║ Directors hand-out  │ │ │ │ │ │ │ │ │'#255#4' Sundries '#0#11#255#7' '#0#2'│ │ │ │ │ │ │ │ ║' +
      '╟─'#0#16'┬─┬─┼─┼─┼─┼─┼─┼─┼─┼─┼─'#0#19'┬─┬─┼─┼─┼─┼─┼─┼─┼─┼─╢' +
      '║ TOTAL IN '#0#7'│ │ │ │ │ │ │ │ │ │ │ '#255#4'TOTAL OUT '#255#7' '#0#8'│ │ │ │ │ │ │ │ │ │ ║' +
      '╚═'#0#16'╧═╧═╧═╧═╧═╧═╧═╧═╧═╧═╧═'#0#19'╧═╧═╧═╧═╧═╧═╧═╧═╧═╧═╝';
    F:
      '╔═'#0#16'╤═╤═╤═╤═╤═╤═╤═╤═╤═╤═╤═'#0#19'╤═╤═╤═╤═╤═╤═╤═╤═╤═╤═╗' +
      '║'#255#5' Club funds '#0#3#255#7'  │ │ │ │ │ │ │ │ │ │ │'#255#5' Overdraft facility '#255#7'│ │ │ │ │ │ │' +
      ' │ │ │ ║' +
      '╚═'#0#16'╧═╧═╧═╧═╧═╧═╧═╧═╧═╧═╧═'#0#19'╧═╧═╧═╧═╧═╧═╧═╧═╧═╧═╝';
    G:
      #255#2' '#255#14'  '#255#7' '#255#5'  Hit '#255#14'INS'#255#5' to increase your stadium capacity or any ot' +
      'her key to continue '#0#3);
  ChooseGameBox: record           { 12 rows 14, columns 26..63 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..231] of Char;
  end = (Cell: 1066; Rows: 12; Columns: 38;
    A:
      #255#30'┌─'#0#17'┐'#255#19' '#0#17 +
      #255#30'│'#255#19' '#0#17#255#30'│'#255#19' '#0#17 +
      #255#30'│'#255#19' '#0#17#255#30'│'#255#19'  use '#255#31#25#24#255#19' to move  ' +
      #255#30'│'#255#19' '#0#17#255#30'│'#255#19' '#0#17 +
      #255#30'│'#255#19' '#0#17#255#30'│'#255#19'  hit '#255#31#17'┘'#255#19' to select' +
      #255#30'│'#255#19' '#0#17#255#30'│'#255#19'  starting season ' +
      #255#30'│'#255#19' '#0#17#255#30'│'#255#19' '#0#17 +
      #255#30'│'#255#19' '#0#17#255#30'│'#255#19' '#0#17 +
      #255#30'│'#255#19' '#0#17#255#30'│'#255#19' '#0#17 +
      #255#30'│'#255#19' '#0#17#255#30'│'#255#19' '#0#17 +
      #255#30'└─'#0#17'┘'#255#19' '#0#17 +
      #255#30' '#0#19#255#19' '#0#17);
  SeasonHistoryScreen: record           { 25 rows 1, columns 1..80 }
    Cell: Word; Rows, Columns: Byte;
    A: array[1..250] of Char;
    B: array[1..208] of Char;
    C: array[1..170] of Char;
    D: array[1..105] of Char;
  end = (Cell: 1; Rows: 25; Columns: 80;
    A:
      #255#7' '#0#19'SEASONAL LEAGUE AND CUP HISTORY '#0#14'YEAR : '#0#7 +
      '╔═'#0#77'╗' +
      '║ '#0#54#255#5' '#0#21#255#7' ║' +
      '║ '#255#5'┌─'#255#14'EUROPEAN TROPHIES'#255#5'─'#0#55'┐ '#255#7'║' +
      '║ '#255#5'├─'#0#18#255#7'Winner'#255#5'─'#0#11#255#7'Runner-up'#255#5'─'#0#8#255#11'Own best'#255#5'─'#0#10 +
      '┤ '#255#7'║' +
      '║ '#255#5'│'#255#7' European Cup '#0#60#255#5'│ '#255#7'║' +
      '║ '#255#5'│'#255#7' Cup Winners Cup '#0#57#255#5'│ '#255#7'║' +
      '║ '#255#5'│'#255#7' U.E.F.A Cup '#0#61#255#5'│ '#255#7'║';
    B:
      '║ '#255#5'└─'#0#73'┘ '#255#7'║' +
      '║ '#255#5'┌─'#255#14'DOMESTIC TROPHIES'#255#5'─'#0#55'┐ '#255#7'║' +
      '║ '#255#5'├─'#0#18#255#7'Winner'#255#5'─'#0#11#255#7'Runner-up'#255#5'─'#0#8#255#11'Own best'#255#5'─'#0#10 +
      '┤ '#255#7'║' +
      '║ '#255#5'│'#255#7' F.A Cup '#0#65#255#5'│ '#255#7'║' +
      '║ '#255#5'│'#255#7' League Cup '#0#62#255#5'│ '#255#7'║' +
      '║ '#255#5'└─'#0#73'┘ '#255#7'║' +
      '║ '#255#5'┌─'#255#14'THE LEAGUES'#255#5'─'#0#57#255#11'Own'#255#5'─┐ '#255#7'║';
    C:
      '║ '#255#5'├─'#0#18#255#7'Winner'#255#5'─'#0#11#255#7'Runner-up'#255#5'─'#0#8#255#7'Third'#255#5'─'#0#9 +
      #255#11'L.P.'#255#5'┤ '#255#7'║' +
      '║ '#255#5'│'#255#7' '#0#73#255#5'│ '#255#7'║' +
      '║ '#255#5'│'#255#7' '#0#73#255#5'│ '#255#7'║' +
      '║ '#255#5'│'#255#7' '#0#73#255#5'│ '#255#7'║' +
      '║ '#255#5'│'#255#7' '#0#73#255#5'│ '#255#7'║' +
      '║ '#255#5'│'#255#7' '#0#73#255#5'│ '#255#7'║' +
      '║ '#255#5'└─'#0#73'┘ '#255#7'║' +
      '║ '#0#77'║' +
      '╚═'#0#77'╝';
    D:
      ' '#255#14'  '#24#255#7'-'#255#5'next year  '#255#14'  '#255#7' '#255#14#25#255#7'-'#255#5'previous year' +
      #255#14' '#0#2#255#5' '#0#4#255#14' '#17'┘'#255#7'-'#255#5'full seasonal info '#0#7#255#14'Esc'#255#7'-' +
      #255#5'exit');

implementation

begin
end.
