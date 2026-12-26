# How One-Nil 95 works

How the 1995 program is built and how it decides things, read from its source in `src/tp7`. It describes the original as it is. Names are ours.
A number such as `D97D` is the place of a routine in its unit, as in the comments of the source; other numbers are those of the code.

- [The program](#the-program)
- [The world](#the-world)
- [A week, and a season](#a-week-and-a-season)
- [Clubs, players and staff](#clubs-players-and-staff)
- [Money and the board](#money-and-the-board)
- [One match, three ways to play it](#one-match-three-ways-to-play-it)
- [The watched match](#the-watched-match)
- [The calculated match](#the-calculated-match)
- [After a match](#after-a-match)
- [Random numbers](#random-numbers)
- [What to know before porting it](#what-to-know-before-porting-it)

## The program

A 16-bit DOS program in text mode, 80 x 25 cells, written in Turbo Pascal 7.0. One routine calls the next, and whoever wants a key waits for it. Only two
things happen by themselves: the keyboard notes a key, and the timer counts a delay down during a match.

```mermaid
graph TD
  onenil95[onenil95: start] --> career[career: main menu, the manager's desk, histories]
  career --> season[season: a week, tables, scout, staff, jobs]
  career --> match
  season --> finance[finance: money, cups, transfers, the turn of the year]
  season --> match[match: the match, squads, tactics, contracts, the games of a week]
  finance --> match
  match --> matchaux[matchaux: statistics, form after a match]
  matchaux --> compet[compet: clubs, players, results, crowds, saved games]
  compet --> screens[screens: stored screens]
  compet --> world[world: records and tables]
  world --> helpers[helpers: keys, lists, texts, files]
  helpers --> studio[studio: the makers' library]
```

An arrow is a use, and a unit also uses what lies further down. There are no cycles.

**Screens.** `VisiblePage` is the memory of the video card. A page is put together in `WorkPage` and copied as a whole. The 132 fixed screens and parts of screens are packed
constants, unpacked by `DrawScreen`. During a match the program draws straight on the visible page.

**A saved game** is the arrays of the next chapter and some tables, one after the other (`TransferGame` in `compet`), the random seed included. There is no version number. The names of
clubs and players are not in it: they are read again from the league file.

## The world

| Data | What |
| --- | --- |
| `Clubs`, 176 | squad of 20, staff, tactics, rank, place, division |
| `Players` and `PlayerRecords`, 3,920 | 20 numbers for each club, and 400 more for trialists |
| `Staff`, 1,000 | 200 each of managers, assistants, physios, scouts and chairmen |
| `Fixtures`, `Results` | for every club and every one of the 58 weeks: kind of match, opponent, venue, score |
| `LeagueTable`, `GroupTables` | the tables |
| `Managers`, 2 | the human managers' accounts |
| `GameState` | week, season, managers, second squads, offers of jobs, options |
| `ClubHistories`, `SeasonRecords`, `ManagerLogs`, `ManagerBlocks` | records, past seasons, the managers' matches and transfers |

**`ClubOrder` is the shape of the world.** It lists the 176 clubs, and the place in the list is the division:

| Places | Division | |
| --- | --- | --- |
| 1 to 16 | 0 | the Super League: foreign clubs at the start |
| 17 to 32 | 1 | the first division of the country played |
| 33 to 80 | 2, 3, 4 | the next three |
| 81 to 96 | 5, or 6 for a foreign club | outside the leagues |
| 97 to 176 | 6 | foreign clubs |

The league file (`ENGL-94.DAT`) decides the country, the names and the points for a win, and gives each player an age and the skill he has at his best. Everything else about him is drawn once,
when a new game begins.

## A week, and a season

The main menu gives each human manager a turn. "Play next game" then runs `PlayWeek` (`season`, 4CD8):

```mermaid
graph TD
  menu[main menu] --> games[PlayGames: the managers' matches, then all others as results]
  games --> results[tables and results are shown]
  results --> draw[the next round of a cup is drawn, when one has just been played]
  draw --> money[CloseWeek: the accounts]
  money --> second[second squads; clubs without a match recover]
  second --> sell[contracts run down, transfers]
  sell --> judge[the board judges, jobs are offered]
  judge --> menu
  judge -->|week 58| new[StartSeason]
  new --> menu
```

Every sixth week up to five of a manager's best foreigners are called up and miss the next match. At nine weeks from 9 to 57 the managers of the month are chosen, and at some of them clubs take each other's staff.

The calendar is fixed (`WeekKinds`). A week belongs to one competition:

| Weeks | |
| --- | --- |
| 1 to 4 | friendlies |
| 30 weeks from 5 to 56 | the leagues, all five divisions at once; each pair meets twice |
| 8, 14, 18, 25, 31, 37 | League Cup: the 64 clubs of divisions 1 to 4 |
| 23, 29, 35, 41, 46, 51 | FA Cup: the first 64 clubs of the country in `ClubOrder` |
| 10/12, 20/22 | first two rounds of the three European cups, two legs each, 32 clubs |
| 27, 33, 39, 43, 48, 53 | European Cup: two groups of four; the winners meet in week 57 |
| 27/33, 39/43, then 48 or 48/53 | Cup Winners' Cup, with one final, and UEFA Cup, with a final of two legs |

Clubs without a match may get a friendly in a week of a cup.

**The turn of the year** (`StartSeason`, 2CD1) goes in this order: the season is recorded; the European cups are drawn from the old order; the new `ClubOrder` is made; leagues and friendlies are drawn; all
players get a year older; the first rounds of the domestic cups are drawn.

- Three clubs go up and three down between the divisions 1 to 4. No club goes down from division 4: its last ones only drop out
  when a club comes back from the Super League.
- **The way into the Super League is a European final.** A finalist who is not in it takes one of its last places. The club that loses this place goes back to its country's
  first division, or among the foreign clubs.
- European places: the first four of the Super League and the champion go to the European Cup; places 5 to 8 and the winner of the FA Cup to the Cup Winners' Cup; places 9 to 16, the second of the first division and the
  winner of the League Cup to the UEFA Cup. The holders defend their cups. The rest are drawn among foreign clubs.
- Clubs are ranked anew (`RateClubs`). `Rank` stays for a whole season, so a club's strength is mostly last season's.

## Clubs, players and staff

    strength of a club = 177 - Rank + 16 - Place         (Strength, 25BB)

Crowds, what the board expects, who wants to buy whom, and the confidence after a match depend on it.

**A player.** `PeakSkill` is his skill at his best. He reaches it at his peak age (26, or 29 for a goalkeeper, give or take two years), keeps it for four years, and loses a sixteenth of it for every year after that;
before his peak he lacks a sixteenth for every two years (`MoveSkill`, 51E4). At six years past his peak he retires, and another young man takes his place. Players of computer clubs change once a year; those of a human manager move one step a week towards what
they should be, and lose skill when they do not play.

Little is stored about him. All of these are calculated when they are needed:

| | From |
| --- | --- |
| his 22 skills | `Skill`, with the curve of his `Nature` (1 to 16), dealt to the skills in the order that suits his position (`RawSkill`, 9F6E) |
| hardness | `Nature`, or one less; much less for a youth |
| leadership | the difference between `PeakSkill` and `Nature`, modulo 8; half under 21 |
| the better foot | his number and position |
| height | his position, and a letter of the pool of surnames |

What does change is stored: **confidence**, **fitness** and **energy**, each up to 32. Energy goes down during a match and is set to his fitness after it; 0 means injured. A player on the wrong side for his foot, an outfield player in goal
and a goalkeeper anywhere else are worth half (`IsOutOfPosition`, 4E65).

**Price and wage** are steps in one table of 257 amounts, `MoneySteps`. The step of the price is his skill, less a sixteenth for every year after 28 (31 for a goalkeeper), less
in the lower divisions, and more with his goals. The step of the wage is agreed in his contract; computer clubs pay by skill.

**Staff** have one number, their ability, up to 176. Managers' and assistants' goes up and down with results. Manager and assistant give the bonus of the next chapters; the physio limits
fitness and heals; the scout finds better youths; the chairman gives money.

**Transfers.** Half of the listed players are on offer in a week, and the other half in the next (`Nature` odd or even). For each a club is drawn at random, for a manager's player up to nine times; it buys if it has room, needs the position, is about as strong as he is
good, and mostly only from its own country or a countryman (`FindBuyer`, 2BA1). So a player who is too good or too weak for the clubs around finds nobody.

## Money and the board

`CloseWeek` (067E) adds up a week for a human manager; computer clubs have no money.

| In | Out |
| --- | --- |
| half of the gate, at home and away | wages of players and staff |
| 10,000 for television and 1,000 for radio: always for a cup match, by chance for a league match | a quarter of a pound for each place in the stadium |
| sponsors, every sixth week, by division and place | interest: one part in 660 of a debt |
| prizes for rounds of a cup, and for the first three of a league | contracts, players bought, sundries |

The board lets you go into debt up to (chairman's ability + strength of the club) x 10,000. Beyond that every adult player with a contract is put on the transfer list. When there is a debt the chairman may help.

**The sack** (`JudgeManager`, 29CE) comes only in the last week of a season, and not before twenty weeks at a club: if the club stands more than five places lower than when it was last measured, a division counting as sixteen, and is not among the first three. It is measured when he comes and once a year in that week. The option "sacking" must be on.

## One match, three ways to play it

| | Routine | Players act | When |
| --- | --- | --- | --- |
| **Watched** | `PlayRound` (7A02) | one by one, on the pitch | a human manager's match |
| **By the minute** | `PlayHiddenMinute` (DCFC) | as sums, but for scorers and fouls | after R, or when "watch match" is off |
| **Result only** | `DrawResultOnly` (E8ED) | as sums | all other matches |

The first two share the clock, the commentary, cards, injuries, substitutions and the halves, so R works at any moment: `PlayPeriod` (7C3F) takes the other branch. The third shares only the arithmetic of the second.

The two kinds have no common model. The watched match knows no strength of a team, its result comes out of 22 single players; the calculated one knows only four numbers for each side.

## The watched match

### From the whistle to the end

```mermaid
graph TD
  dialog[ShowMatchDialog: until both elevens may play] --> first[PlayFirstHalf]
  first --> second[statistics, dialog, PlaySecondHalf]
  second --> draw{level in a tie?}
  draw -->|yes| extra[two times fifteen minutes]
  extra --> still{still level?}
  still -->|yes| pens[ShootOut]
  draw -->|no| after[man of the match, statistics, confidence]
  still -->|no| after
  pens --> after
```

A half is a loop: one round of everybody, then referee and linesmen, then the clock (`EndsPeriod`, 7B7B). 33 rounds are a minute, and only rounds with the ball in play count. A card, a sending-off and an injury each add a minute, five at most.

### The pitch is the screen

The pitch has 17 x 75 cells: `Across` from -8 to 8, `Along` from -37 to 37, the goals at 38 and -38 between -1 and 1. A `TPlace` is two bytes and often handled as one word. A side's `Direction` is 1 or -1, and `Turned` turns a place round, so all tactics are
written for one direction.

`MatchView` is this pitch *and* the video memory. Whether a cell is taken, a player finds out from the character on the screen there (`TryStep`, 6F98). So the screen is part of the state of the match.

### Who is who

```mermaid
classDiagram
  TSign <|-- TMatchPlayer
  TSign <|-- TMarker
  TMarker <|-- TBall
  TSign <|-- TReferee
  class TSign { Place, Shown; Cell; Pose }
  class TMatchPlayer { Number, Player; Home, Offset, Target; Task, Wait; Opponent; Bonus }
  class TMarker { AcrossStep, AlongStep; Steps; IsMoving, IsHigh }
```

`MatchPlayers[1..11]` belong to the first club of the fixture, which is the home side unless the ground is neutral; 12 to 22 to the other. 1 and 12 keep goal. `Owner` has the ball or played it last, `Receiver` is the one it is meant for, `Nearest` and `NearestBehind` are the nearest man of each side, anywhere
and between ball and own goal.

### One round

`PlayRound` has 22 steps. In each

- the ball may move by one step. The further it still has to go, the more often it moves: up to 6 steps a round, at the end 1. High balls are slower; a shot always counts as low;
- if it moved, the goalkeeper reacts to a shot, the frame of the goal may stop it, and every player at the ball may meet it;
- one player has his turn, in the order of `TurnOrder`, which alternates between the sides more or less;
- the program waits and looks at the keyboard. **Speed is only waiting**: it changes nothing in the match.

### A player's turn

`ActPlayer` (72BB) does what his `Task` says and moves him one cell towards his `Target`. About 160 steps cost him one point of energy. In open play (`Play`, 448C) the first of these that applies is his turn:

1. **He has the ball:** see below.
2. **The ball is meant for him:** he runs to where it will be.
3. **He is at an opponent's ball:** he tackles.
4. **Otherwise** he runs for the ball if he is the nearest, or follows the man he marks, or goes to his place.

**His place** is `HomePlaces` of his position plus an `Offset` that grows while his side has the ball and shrinks while it has not. How far depends on his line and on three tactics: full pitch, stand ground, offside trap (`AttackDepths`, `DefenceDepths`).
A man who marks stays on the goal side, and further away the better his opponent is at losing him.

**With the ball**

- in front of the goal he shoots, with a chance of 1 in 1 to 3 each round, by position (`ShotOdds`), and always if the goalkeeper lies on the ground;
- far back one time in four he clears it far;
- from the wing near the goal line he crosses;
- otherwise he waits, for a shorter time with "pass quickly" or when he is tired, and then passes or runs. A run is a pass to himself. Deep in his own half everybody passes. Further up wingers run, full-backs and wide midfielders run only with
  "push forward", forwards mostly run.

### How skill and chance meet

`SkillOf` (1AE2) is the only place where a player's day counts:

    day   = confidence + 1 (0 if confidence is 32) + energy (32 instead of energy for penalties and free kicks)
    raw   = the skill from Skill, Nature and position; half if he is out of position
    skill = day * raw / 256 + raw / 4
          + Bonus, for the power of shots and headers, penalties, free kicks, goal kicks and stopping penalties
          + 1/16 at home

`Bonus` is 16 plus the manager's ability / 32 and the assistant's / 16, but at most the number of matches he has played, plus 16 at the age of 18 and 32 after it.

There are two kinds of test:

- **alone:** `Succeeds(skill)` (1BD6): his skill must beat a number drawn up to half the average skill of the opponents' eleven;
- **against another:** both draw a number up to their skill, and the higher one wins.

| Event | Test |
| --- | --- |
| Pass, cross, long ball | alone, with the skill in `KickSkills`; when it fails it goes too short, too far or astray |
| Tackle on the ground | tackling, times four in his own half, against dribbling |
| Tackle in the air | jumping against jumping |
| Foul | only after a tackle that failed: 1 in (18 - hardness), or always with "go in hard", and then hardness against hardness. Half of them are whistled, in his own penalty area half of those |
| Card | 4 in 16 of the fouls; the second one sends him off. Otherwise 1 in 32 is sent off at once |
| Injury | 1 in 16 of the fouls, to the one who is less hard |

"Go in hard" does nothing in friendlies. A side never loses more than three men to cards and injuries.

### A goal

It is decided in two parts. **When the ball is struck** (`Shoot`, 2CCD) `IsOnTarget` is drawn: the accuracy of his shot or header, or 1 in 4 anyway, or always when he is past the goalkeeper. **On its way** the ball can still be stopped:

- by a defender it passes, who may head or knock it away;
- by the goalkeeper (`ActKeeper`, 47F1): his skill against up to four times the way the ball still has to go. So he holds a long shot that has lost its force, and a hard one from nearby goes in. He holds it, or it comes back or goes aside;
- by the post or the bar, 1 in 12 (1 in 24 for a penalty), in the last row before the line.

If it reaches the line between the posts, `DecideGoal` (54E2) looks at what was drawn at the start: goal, or over the bar, or wide. If somebody was offside, the goal is taken back.

A penalty has no such draw. Two times in three the goalkeeper does nothing; when the ball arrives, the taker's skill at penalties against a number up to 32 decides. A shot straight from a free kick can go in either way. Nobody scores more than 15.

**Offside.** When the ball is played `Kick` notes the first man of the side who stands beyond the last opponent but the goalkeeper, and a flag goes up. The whistle comes later: at the next pass, shot or tackle, when the ball leaves the pitch, or instead of a goal. When the other
side has the ball by then, play goes on.

### The computer as a manager

- **Before a match** (`PickComputerTeam`, 9CAC) reserves come in for those who cannot play, stand wrong or are weaker.
- **Tactics** (`SetComputerTactics`, A23C) are those of the club's formation; the stronger side attacks more.
- **After each goal** (`ChangeTactics`, A4F2): up to one goal apart it plays as at the start; two behind it takes up some of the attacking orders, two ahead it drops some; more than two apart it takes up or drops nearly all.
- **Substitutions** (`CheckSubstitutes`, 6B2F), when the game stops in the last 35 minutes: whoever has a mark below 90 less the minutes left. Every player starts at 55, and each line of commentary about him adds or takes away
  points (`MarkChanges`). So **the commentary is not only text**: it decides who is taken off, who is man of the match, and how confident everybody is afterwards.

Nine substitutes may come on in a friendly, two otherwise and a goalkeeper for a goalkeeper.

## The calculated match

`AddUpTeam` (504B) makes four numbers of a side: goalkeeper, defence, midfield, attack.

    a player  = Skill - 62 + energy + confidence      (0 if he cannot play, at most 256, half out of position)
              + the bonus of manager and assistant

A confidence of 32 adds nothing, or 16 for a goalkeeper.

Full-backs count half in defence and half in midfield; forward midfielders and wingers half in midfield and half in attack. At home each number grows by a sixteenth, in the Super League by one part in 64.

`DrawChances` (D97D) gives both sides a number of chances. A chance is a goal if three draws are won, one after the other:

1. midfield against midfield,
2. attack against defence,
3. attack against the goalkeeper.

- **Result only:** 8 chances each. In the Super League a result with two or more goals on both sides loses one on each. In a level cup tie 3 more, and then a coin.
- **By the minute:** in every minute a whole match of 8 chances is drawn (11 in extra time). If it has more goals than there are so far, each of them gets a minute at random, and it counts only if that is the present one. One goal
  a minute at most. Scorers are drawn from `ScorerSlots`; one pair of players a minute may meet in a foul.

A shoot-out is always played by the engine of the watched match, after R too.

Tactics count in a calculated match only through "go in hard", which leads to fouls when it goes by the minute. For a result alone they do nothing.

## After a match

`FinishGame` (E673) for both sides:

- **Confidence** (`AfterMatchForm`, 1126). In a match watched to the end it follows each player's mark. Otherwise it follows the result: by the margin and the difference in strength, a home defeat and an away win counting double. A pull towards the middle works against both extremes.
- **Fitness** goes up for who played and slowly down for who did not; the physio and the age set its limit.
- **Injuries** heal by a number that depends on the physio.
- **Cards:** two bookings, or a sending-off, mean the next match is missed.
- In a result nobody saw, the goals are given to players of the eleven by draws until all have a scorer; forwards win them most easily.

## Random numbers

One generator, `NextRandom` (24AC:0CDC): `seed := seed * 31421 + 6927` modulo 65,536; the result is `seed * n / 65536 + 1`, from 1 to n. It has only 65,536 states.

- **A manager's match** sets the seed from season and week (`FillDice`, 19CA) and draws 255 numbers from 0 to 15, which are used in turn where a player decides something small. A match played again from the same save, with the same teams and decisions, ends the same way.
- **A squad** is drawn in a new game with the player's number as the seed, so the same players come out in every game with the same league file.
- The seed is in the saved game.

## What to know before porting it

- **The order of the draws is the game.** One draw more or less, or in another order, and everything after it is different. `make season` compares this over whole seasons.
- **Conditions are evaluated from left to right and stop early.** A draw on the right of an `and` is often not made.
- **Widths matter.** Bytes and words wrap round; nothing checks a range. A confidence of 32 is a case the code uses.
- **The screen is state** in a watched match, and so is the commentary.
- **One result depends on memory that was never set:** a player with a confidence of 32, in a computer's side of the Super League that meets a human manager's club (`SkillOf`; [release.md](release.md)).
- **Quirks** that are in the source, some of them surely mistakes: a new captain replaces one whose leadership came out below zero; a computer's substitution is compared with a player of the
  first club for either side; the sack halves the ability of the wrong man; a manager without eleven able players cannot leave the dialog before a match. [r3-units.md](r3-units.md) has more.

Not known: what the makers called anything, and why they chose the numbers in the tables.
