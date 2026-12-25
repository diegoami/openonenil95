{ The game's records and tables, original segment 2307, for Turbo Pascal 7.0. The types are those of
  gamedata.pas. The initialisation reserves the records. }
unit World;
{$G+,S-,R-,I-,B-,V-}
interface

uses
  GameData, Studio, Helpers;

const
  ArchiveOpen: Byte = 0;             { 1 while a stored season is shown }
  TacticsWords: array[1..8, 0..1] of string[15] = (
    ('stay back', 'push forward'),
    ('keep the ball', 'pass quickly'),
    ('short passes', 'long passes'),
    ('avoid injury', 'go in hard'),
    ('half pitch', 'full pitch'),
    ('sag back to box', 'stand ground'),
    ('play safe', 'offside trap'),
    ('zonal', 'man to man'));
  { colour of a player name by Position }
  PositionColours: array[0..13] of Byte = (2, 12, 12, 12, 12, 3, 3, 3, 3, 3, 3, 3, 14, 14);
  PositionLetters: array[0..13] of Byte = (71, 83, 67, 98, 66, 68, 128, 109, 77, 70, 119, 87, 155, 36);
  PositionNames: array[0..13] of string[18] =
    ('goalkeeper', 'sweeper', 'centre back', 'left back', 'right back', 'defensive midfield',
    'central midfield', 'left midfield', 'right midfield', 'forward midfield', 'left winger', 'right winger',
    'centre forward', 'striker');
  { one per week of the season }
  WeekLabels: array[1..58] of string[7] =
    ('#1', '#2', '#3', '#4', '#1', '#2', '#3', 'R#1', '#4', 'R#1 L#1', '#5', 'R#1 L#2', '#6', 'R#2', '#7', '#8',
    '#9', 'R#3', '#10', 'R#2 L#1', '#11', 'R#2 L#2', 'R#1', '#12', 'QF', '#13', '', '#14', 'R#2', '#15', 'SF',
    '#16', '', '#17', 'R#3', '#18', 'Final', '#19', '', '#20', 'QF', '#21', '', '#22', '#23', 'SF', '#24', '',
    '#25', '#26', 'Final', '#27', '', '#28', '#29', '#30', '', '');
  { week of each round }
  LeagueWeeks: array[1..30] of Byte =
    (5, 6, 7, 9, 11, 13, 15, 16, 17, 19, 21, 24, 26, 28, 30, 32, 34, 36, 38, 40, 42, 44, 45, 47, 49, 50, 52, 54,
    55, 56);
  RatingWords: array[1..148] of string[15] =
    ('none', 'demoralised', 'overawed', 'terrified', 'tearful', 'scared', 'worried', 'nervous', 'anxious',
    'shaky', 'concerned', 'lacking', 'tentative', 'below par', 'could be worse', 'ok', 'not bad', 'average',
    'fine', 'acceptable', 'positive', 'assured', 'confident', 'jocular', 'very confident', 'bold', 'ebullient',
    'brimming', 'sky high', 'phenomenal', 'unbeatable', 'over-confident', 'wimpy', 'soft', 'weak', 'gentle',
    'passive', 'calm', 'mild', 'assertive', 'tough', 'aggressive', 'pushy', 'hard', 'rough', 'dangerous',
    'thuggish', 'rubbish', 'bad', 'low', 'poor', 'fair', 'good', 'very good', 'talented', 'excellent', 'superb',
    'supremo', 'ace', 'GENIUS', 'pretty dire', 'very bad', 'so-so', 'eclectic', 'incompetent', 'amateurish',
    'uninformed', 'sensible', 'useful', 'helpful', 'exceptional', 'professional', 'blind', 'myopic', 'pathetic',
    'unselective', 'capable', 'middling', 'keen', 'observant', 'vigilant', 'prophetic', 'clairvoyant',
    'flat broke', 'miserly', 'penny-pinching', 'solvent', 'well-off', 'rich', 'generous', 'sympathetic',
    'opulent', 'tycoon', 'filthy rich', 'injured', 'big problems', 'problems', 'unfit', 'adequate',
    'no problems', 'above average', 'reasonable', 'not quite fit', 'quite fit', 'fit', 'very fit', 'match fit',
    'supreme', 'total', 'can''t play', 'nearly dead', 'exhausted', 'knackered', 'can barely walk',
    'can just walk', 'can hardly run', 'can just run', 'done in', 'very tired', 'tired', 'fairly tired',
    'likely to tire', 'active', 'lively', 'mobile', 'animated', 'very lively', 'energetic', 'vivacious',
    'full of life', 'full of zip', 'electrified', 'galvanised', 'hyperactive', 'can run all day', 'negligible',
    'limited', 'organiser', 'director', 'motivator', 'captain', 'tiny', 'very small', 'massive', 'huge', 'big',
    'very big', 'small');
  { index of RatingWords }
  ConfidenceGrades: array[1..32] of Byte =
    (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29,
    30, 31, 32);
  { index of RatingWords }
  HardnessGrades: array[0..17] of Byte = (1, 33, 34, 35, 36, 37, 38, 39, 18, 40, 41, 42, 43, 44, 45, 46, 47, 0);
  { index of RatingWords }
  StrengthGrades: array[0..17] of Byte = (48, 49, 50, 51, 52, 16, 17, 19, 18, 53, 54, 55, 56, 57, 58, 59, 60, 0);
  { index of RatingWords }
  FitnessGrades: array[0..33] of Byte =
    (95, 96, 97, 98, 49, 50, 51, 14, 12, 15, 17, 99, 20, 18, 18, 18, 19, 78, 16, 100, 101, 102, 103, 104, 105,
    106, 107, 56, 57, 108, 71, 109, 109, 0);
  { index of RatingWords }
  EnergyGrades: array[0..33] of Byte =
    (110, 111, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 14, 63, 16, 18, 17, 18, 19, 100, 123, 124, 125,
    126, 127, 128, 129, 130, 131, 132, 133, 134, 135, 0);
  LeadershipGrades: array[0..7] of Byte = (1, 136, 12, 137, 138, 139, 140, 141);  { index of RatingWords }
  { index of RatingWords }
  SupportGrades: array[0..11] of Byte = (142, 143, 148, 50, 51, 52, 53, 54, 146, 147, 145, 144);
  { TClub.Tactics by formation }
  FormationTactics: array[1..26] of Byte =
    (163, 220, 247, 136, 210, 173, 71, 75, 54, 204, 225, 83, 75, 141, 215, 92, 133, 150, 201, 212, 236, 133,
    199, 206, 169, 234);
  { stride 14, position numbers 0..13 }
  FormationPositions: array[1..26, 0..13] of Byte = (
    (13, 0, 1, 2, 2, 5, 6, 7, 8, 9, 13, 13, 5, 6),
    (13, 0, 1, 2, 2, 6, 6, 10, 11, 9, 12, 13, 2, 6),
    (13, 0, 1, 2, 2, 5, 6, 7, 8, 12, 13, 13, 5, 6),
    (13, 0, 1, 2, 2, 6, 7, 8, 9, 12, 13, 13, 5, 9),
    (13, 0, 1, 2, 2, 6, 8, 9, 10, 12, 12, 13, 2, 13),
    (13, 0, 1, 2, 2, 5, 6, 10, 11, 12, 12, 13, 6, 13),
    (13, 0, 2, 2, 3, 4, 5, 7, 8, 9, 13, 13, 6, 13),
    (13, 0, 2, 2, 3, 4, 5, 6, 10, 11, 12, 13, 2, 12),
    (13, 0, 1, 2, 3, 4, 6, 9, 10, 11, 12, 13, 5, 9),
    (13, 0, 1, 2, 3, 4, 5, 7, 8, 9, 13, 13, 6, 12),
    (13, 0, 1, 2, 3, 4, 6, 7, 9, 11, 12, 13, 8, 10),
    (13, 0, 2, 2, 3, 4, 5, 8, 9, 12, 13, 13, 6, 12),
    (13, 0, 2, 2, 3, 4, 7, 8, 9, 12, 13, 13, 5, 9),
    (13, 0, 1, 2, 3, 4, 6, 10, 11, 12, 12, 13, 2, 6),
    (13, 0, 1, 2, 3, 4, 5, 7, 8, 13, 13, 13, 1, 12),
    (13, 0, 2, 2, 3, 4, 5, 7, 8, 10, 11, 12, 1, 13),
    (13, 0, 1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 3, 9),
    (13, 0, 1, 2, 2, 3, 4, 5, 7, 8, 13, 13, 6, 10),
    (13, 0, 1, 2, 2, 3, 4, 7, 9, 11, 12, 13, 6, 10),
    (13, 0, 1, 2, 2, 3, 4, 7, 8, 12, 13, 13, 1, 5),
    (13, 0, 1, 2, 2, 3, 4, 5, 6, 12, 12, 13, 1, 5),
    (13, 0, 1, 2, 2, 3, 4, 6, 9, 12, 13, 13, 6, 11),
    (13, 0, 1, 2, 2, 3, 4, 5, 7, 9, 11, 12, 8, 12),
    (13, 0, 1, 2, 2, 3, 4, 5, 7, 8, 9, 13, 2, 13),
    (13, 0, 1, 2, 2, 3, 4, 6, 9, 10, 11, 12, 6, 12),
    (13, 0, 1, 2, 2, 3, 4, 5, 6, 6, 9, 13, 4, 13));
  { column of SkillShapes for each of 22 skills }
  SkillsByPosition: array[0..13, 1..22] of Byte = (
    (1, 3, 2, 4, 5, 9, 8, 13, 7, 6, 12, 17, 16, 18, 19, 22, 10, 21, 11, 20, 15, 14),
    (22, 20, 21, 8, 19, 4, 7, 11, 6, 10, 5, 3, 9, 2, 1, 13, 16, 15, 18, 12, 17, 14),
    (18, 8, 15, 9, 17, 1, 5, 2, 4, 3, 12, 16, 21, 22, 20, 19, 7, 14, 6, 10, 11, 13),
    (21, 18, 22, 19, 20, 5, 7, 3, 6, 8, 13, 2, 1, 4, 10, 9, 11, 12, 15, 16, 17, 14),
    (21, 18, 22, 19, 20, 5, 7, 3, 6, 8, 13, 2, 1, 4, 10, 9, 11, 12, 15, 16, 17, 14),
    (22, 18, 21, 19, 20, 1, 7, 2, 11, 17, 4, 5, 14, 9, 8, 13, 3, 6, 16, 10, 12, 15),
    (20, 22, 21, 20, 19, 7, 10, 8, 15, 17, 1, 2, 13, 3, 4, 5, 6, 9, 16, 14, 12, 11),
    (20, 22, 21, 20, 19, 5, 9, 4, 17, 16, 6, 7, 3, 2, 1, 11, 8, 10, 15, 14, 12, 13),
    (20, 22, 21, 20, 19, 5, 9, 4, 17, 16, 6, 7, 3, 2, 1, 11, 8, 10, 15, 14, 12, 13),
    (20, 20, 22, 19, 18, 15, 14, 12, 13, 21, 1, 11, 10, 3, 4, 6, 9, 5, 16, 8, 7, 2),
    (22, 22, 22, 21, 22, 20, 12, 13, 11, 21, 7, 8, 2, 1, 3, 10, 9, 5, 18, 16, 6, 4),
    (22, 22, 22, 21, 22, 20, 12, 13, 11, 21, 7, 8, 2, 1, 3, 10, 9, 5, 18, 16, 6, 4),
    (19, 20, 12, 19, 22, 18, 14, 11, 17, 5, 7, 16, 10, 15, 3, 4, 6, 13, 2, 1, 8, 9),
    (22, 22, 22, 21, 22, 15, 14, 12, 13, 21, 8, 11, 10, 3, 5, 2, 9, 1, 16, 6, 4, 7));
  { by TPlayer.Nature }
  SkillShapes: array[0..16, 1..22] of Byte = (
    (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
    (32, 30, 30, 28, 27, 26, 24, 23, 22, 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 12, 10, 8),
    (32, 30, 28, 27, 26, 25, 24, 22, 21, 21, 20, 20, 20, 20, 20, 20, 18, 16, 16, 8, 3, 2),
    (32, 32, 30, 29, 28, 27, 26, 24, 22, 17, 17, 17, 15, 15, 15, 15, 15, 15, 15, 9, 6, 3),
    (32, 31, 31, 30, 28, 25, 22, 20, 19, 16, 15, 15, 15, 15, 15, 15, 15, 12, 12, 6, 6, 3),
    (32, 30, 28, 28, 27, 26, 24, 20, 19, 18, 17, 17, 17, 17, 17, 17, 17, 17, 17, 11, 8, 4),
    (32, 30, 30, 29, 27, 26, 26, 20, 18, 16, 15, 16, 15, 16, 15, 16, 15, 16, 15, 10, 8, 10),
    (32, 32, 29, 28, 26, 26, 24, 22, 18, 15, 15, 14, 15, 14, 15, 14, 15, 14, 15, 8, 8, 3),
    (32, 30, 30, 28, 27, 26, 24, 20, 16, 18, 16, 16, 16, 16, 16, 16, 16, 16, 16, 10, 8, 8),
    (30, 27, 27, 27, 26, 26, 26, 23, 22, 18, 17, 17, 17, 16, 16, 16, 15, 15, 15, 9, 8, 4),
    (30, 28, 28, 27, 26, 25, 24, 22, 18, 16, 16, 16, 15, 15, 14, 14, 13, 13, 12, 6, 4, 2),
    (30, 28, 27, 27, 27, 26, 26, 22, 18, 16, 16, 15, 15, 14, 14, 13, 13, 12, 12, 5, 4, 2),
    (30, 27, 26, 26, 26, 26, 26, 25, 24, 22, 21, 21, 20, 20, 19, 19, 18, 18, 18, 12, 10, 8),
    (28, 32, 22, 24, 25, 27, 28, 16, 20, 14, 20, 20, 18, 18, 16, 16, 18, 18, 20, 16, 12, 10),
    (30, 32, 28, 30, 31, 32, 32, 20, 22, 18, 16, 18, 16, 18, 15, 18, 14, 17, 15, 12, 8, 2),
    (32, 28, 32, 30, 29, 28, 26, 18, 20, 20, 18, 18, 16, 16, 14, 14, 14, 14, 14, 12, 10, 14),
    (28, 32, 30, 31, 31, 31, 32, 18, 24, 22, 20, 20, 18, 18, 16, 16, 14, 14, 16, 8, 14, 12));
  { prices and wages }
  MoneySteps: array[0..256] of Word =
    (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28,
    29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55,
    56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 70, 72, 74, 76, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87,
    88, 90, 92, 93, 95, 96, 97, 98, 99, 100, 101, 102, 104, 106, 108, 110, 114, 118, 122, 126, 130, 135, 140,
    145, 150, 155, 160, 165, 168, 172, 175, 178, 180, 185, 187, 190, 194, 195, 198, 200, 215, 220, 230, 240,
    245, 250, 260, 270, 275, 280, 290, 300, 310, 320, 330, 340, 350, 360, 370, 380, 390, 400, 415, 440, 450,
    460, 475, 480, 490, 500, 505, 510, 515, 520, 520, 535, 540, 550, 560, 575, 575, 590, 595, 600, 605, 610,
    625, 650, 660, 675, 700, 715, 730, 750, 765, 775, 800, 810, 825, 850, 860, 875, 900, 910, 925, 950, 960,
    975, 985, 1000, 1040, 1100, 1150, 1175, 1200, 1250, 1300, 1350, 1375, 1400, 1425, 1475, 1500, 1550, 1625,
    1650, 1675, 1700, 1750, 1825, 1850, 1875, 1900, 1950, 1975, 2000, 2100, 2200, 2300, 2400, 2500, 2600, 2700,
    2800, 2900, 3000, 3100, 3200, 3300, 3400, 3500, 3600, 3700, 3800, 3900, 4000, 4250, 4500, 4800, 5000, 6000,
    7000, 8000, 9000, 10000, 12000, 13000, 14000, 15000, 16000, 17000, 18000, 19000, 20000);
  OtherPlayerView: Byte = 1;         { switches the player panel, 1 or 0 }
  NationNames: array[0..128] of string[15] =
    ('UNKNOWN', 'ALBANIA', 'AUSTRIA', 'BELGIUM', 'BULGARIA', 'CYPRUS', 'CZECHOSLOVAKIA', 'DENMARK', 'EIRE',
    'ENGLAND', 'FINLAND', 'FRANCE', 'GERMANY', 'GREECE', 'HUNGARY', 'ICELAND', 'ITALY', 'LUXEMBOURG', 'MALTA',
    'N.IRELAND', 'THE NETHERLANDS', 'NORWAY', 'POLAND', 'PORTUGAL', 'ROMANIA', 'SCOTLAND', 'SPAIN', 'SWEDEN',
    'SWITZERLAND', 'TURKEY', 'RUSSIA', 'WALES', 'YUGOSLAVIA', 'ANTIGUA', 'ARGENTINA', 'BAHAMAS', 'BARBADOS',
    'BOLIVIA', 'BRAZIL', 'CANADA', 'CHILE', 'COLUMBIA', 'COSTA RICA', 'CUBA', 'DOMINICA', 'ECUADOR',
    'EL SALVADOR', 'GRENADA', 'GUATEMALA', 'GUYANA', 'HAITI', 'HONDURAS', 'JAMAICA', 'MEXICO', 'NETH.ANTILLES',
    'NICARAGUA', 'PANAMA', 'PARAGUAY', 'PERU', 'PUERTO RICO', 'SURINAM', 'TRINIDAD', 'U.S.A', 'URUGUAY',
    'VENEZUELA', 'ALGERIA', 'ANGOLA', 'BURKINO FASO', 'CAMEROON', 'CONGO', 'EGYPT', 'ETHIOPIA', 'GABON',
    'GHANA', 'GUINEA', 'IVORY COAST', 'KENYA', 'LESOTHO', 'LIBERIA', 'LIBYA', 'MADAGASCAR', 'MALOWI', 'MOROCCO',
    'MOZAMBIQUE', 'NIGERIA', 'SENEGAL', 'SIERRA LEONE', 'SOMALIA', 'SOUTH AFRICA', 'SUDAN', 'TANZANIA', 'TOGO',
    'TUNISIA', 'UGANDA', 'ZAIRE', 'ZAMBIA', 'ZIMBABWE', 'AUSTRALIA', 'BANGLADESH', 'BURMA', 'CHINA', 'FIJI',
    'HONG KONG', 'INDIA', 'INDONESIA', 'IRAN', 'IRAQ', 'ISRAEL', 'JAPAN', 'JORDAN', 'KUWAIT', 'LEBANON',
    'MALAYSIA', 'NEPAL', 'NEW GUINEA', 'NEW ZEALAND', 'NORTH KOREA', 'OMAN', 'PAKISTAN', 'QATAR',
    'SAUDI ARABIA', 'SINGAPORE', 'SOUTH KOREA', 'SRI LANKA', 'SYRIA', 'TAIWAN', 'THAILAND', 'U.A.E', 'YEMEN AR');
  DivisionColours: array[0..7] of Byte = (14, 3, 2, 12, 6, 5, 4, 0);
  VenueNames: array[0..2] of string[7] = ('away', 'home', 'neutral');
  GroupWeeks: array[1..6] of Byte = (27, 33, 39, 43, 48, 53);  { by round }
  SquadLimits: array[0..7] of Byte = (19, 18, 17, 16, 15, 14, 18, 0);  { by division }
  { competition of a week; 5 = European cups }
  WeekKinds: array[0..59] of Byte =
    (10, 1, 1, 1, 1, 0, 0, 0, 3, 0, 5, 0, 5, 0, 3, 0, 0, 0, 3, 0, 5, 0, 5, 4, 0, 3, 0, 5, 0, 4, 0, 3, 0, 5, 0,
    4, 0, 3, 0, 5, 0, 4, 0, 5, 0, 0, 4, 0, 5, 0, 0, 4, 0, 5, 0, 0, 0, 5, 10, 0);

var
  PlayerNamePoolLast: Word;          { block 4 of the league file: size of the pool less one }
  GameName: string[15];              { stride 16 and text }
  PlayerNamePool: Pointer;           { surnames without lengths, read by the league loader }
  PlayerNameOffsets: ^TPlayerNameOffsets;  { surname k is pool[w[k]..w[k+1]-1]; 95 save and ENGL-94.DAT }
  PlayerInitials: ^TPlayerBytes;     { P for Schmeichel on screen and in the save }
  PlayerNations: ^TPlayerBytes;      { indexes NationNames (Giggs WALES, Cantona FRANCE) }
  ClubNames: ^TClubNames;            { 176 names read by the league loader }
  ClubNations: ^TClubBytes;          { indexes NationNames (Real Madrid SPAIN) }
  Players: ^TPlayers;                { allocated; the size is also written by the save routine }
  PlayerRecords: ^TPlayerRecords;    { allocated; the size is also written by the save routine }
  Clubs: ^TClubs;                    { allocated; the size is also written by the save routine }
  LeagueTable: ^TLeagueTable;        { allocated; the size is also written by the save routine }
  Fixtures: ^TFixtures;              { allocated; the size is also written by the save routine }
  Results: ^TResults;                { allocated; the size is also written by the save routine }
  GameState: ^TGameState;            { allocated; the size is also written by the save routine }
  ClubOrder: TClubBytes;             { a permutation of 1..176 in the 95 save }
  ClubFormations: TClubBytes;        { row of FormationPositions for each club }
  Support: TClubBytes;               { by club }
  GroundSizes: TClubBytes;           { thousands }
  KitColours: array[1..176, 1..3] of Byte;  { three colours by club }
  GroupClubs: array[1..8] of Byte;   { the eight clubs of the group stage }
  GroupOrder: array[1..8] of Byte;   { places in GroupClubs in table order }
  GroupTables: ^TGroupTables;        { allocated; the size is also written by the save routine }
  ManagerClubs: array[1..2] of Byte; { 11 (Manchester Utd) in the 95 save }
  SeasonRecords: ^TSeasonRecords;    { allocated; the size is also written by the save routine }
  ClubHistories: ^TClubHistories;    { allocated; the size is also written by the save routine }
  Managers: ^TManagers;              { allocated; the size is also written by the save routine }
  Staff: ^TStaffTable;               { allocated; the size is also written by the save routine }
  StaffNames: ^TStaffNames;          { allocated; the size is also written by the save routine }
  StaffNations: ^TStaffBytes;        { league file block of 1,001 nation numbers }
  StaffInitials: ^TStaffBytes;       { with StaffNames: A Ferguson }
  LeagueNation: Byte;                { indexes NationNames: 9 ENGLAND in ENGL-9x.DAT, 25 SCOTLAND in SCOT-94.DAT }
  LeagueYear: Word;                  { 1994 and 1995 in the league files }
  ManagerLogs: ^TManagerLogs;        { allocated; the size is also written by the save routine }
  PointsForWin: Byte;                { 2 or 3 }
  ManagerBlocks: ^TManagerBlocks;    { allocated; the size is also written by the save routine }
  DivisionNames: array[0..6] of string[15];  { 112 bytes read by the league loader }
  IsMatchOver: Byte;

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
