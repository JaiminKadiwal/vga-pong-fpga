# game_fsm design

The game's rules live here: the states, what moves each arrow, and what changes on it. The RTL and
its testbench both follow this file. Ports are in [interfaces.md](interfaces.md).

The FSM runs once per frame, on `start` (the ball's `done`). Everything below happens on that one
update, never in between.

## States

Diagram: [img/game_fsm.drawio](img/game_fsm.drawio).

| State | Meaning | `freeze_paddles` | `freeze_ball` | `ui.screen` |
|---|---|---|---|---|
| WELCOME | Title screen. Power-up and `locked` = 0 land here. | 1 | 1 | WELCOME |
| MENU | Pick a mode. Every exit lands here. | 1 | 1 | MENU |
| SERVE | Ball sits in the center for 90 frames. Paddles can move, so players can line up. | 0 | 1 | GAME |
| PLAY | Ball in play, waiting for an out event. | 0 | 0 | GAME |
| WINNER | Final score on screen until the players leave. | 1 | 1 | WINNER |

Why the paddles are frozen in MENU: the menu uses the same four buttons as the paddles. Without the
freeze, holding PRACTICE would also move the left paddle.

A point doesn't get its own state. It lasts one update (add the point, pick the next serve), so it
happens on the arrow out of PLAY.

`right_is_wall` = 1 when `mode` is PRACTICE. It comes straight from `mode`, so no arrow sets it.

## Arrows

All holds are 60 frames (`SELECT_HOLD_FRAMES` for menu picks, `EXIT_HOLD_FRAMES` for exits), counted
the way interfaces.md describes.

| From | To | When |
|---|---|---|
| WELCOME | MENU | Any button pressed (no hold needed) |
| MENU | MENU | A mode label (PRACTICE, VS COMPUTER, 2 PLAYER) is held |
| MENU | SERVE | START is held |
| SERVE | PLAY | The pause counter reaches 90 |
| SERVE | MENU | All four held (exit) |
| PLAY | SERVE | An out event, and the mode is PRACTICE or `score + 1 < 7` |
| PLAY | WINNER | An out event, the mode is not PRACTICE, and `score + 1 = 7` |
| PLAY | MENU | All four held (exit) |
| WINNER | MENU | All four held |
| any | WELCOME | `locked` = 0 |

`score` in the win check is the score of the player who just won the point, read before the +1
lands. On that clock edge the register still holds the old value, so the check is `score + 1 = 7`
(or simply `score = 6`).

Leaving WINNER takes all four buttons, the same gesture as leaving a match. This changes decision
011, which used one button (see 017).

## What each arrow does

| Arrow | Actions |
|---|---|
| WELCOME to MENU | Set `wait_release`, so the press that left WELCOME can't also pick a mode. |
| MENU to MENU | `menu_sel` = the held mode. Set `wait_release`. |
| MENU to SERVE | Pulse `recenter` and `serve`. `serve_dir` = 0 (toward P1). `mode` = `menu_sel`. Both scores to 0, pause counter to 0. Set `wait_release`. |
| SERVE to PLAY | Nothing. `freeze_ball` drops because the state changed. |
| PLAY to SERVE | Score update (below). `serve_dir` toward the player who lost the point. Pulse `serve`. Flip `serve_up`. Pause counter to 0. |
| PLAY to WINNER | Scorer's score + 1, so the screen shows 7. `winner` = the scorer. Set `wait_release`. |
| SERVE, PLAY or WINNER to MENU | Set `wait_release`. Nothing else: START clears everything for the next match. |

Why `serve` pulses on the way into SERVE and not on the way out: `serve` wins over `freeze`, so on
that one update the ball jumps to the center at start speed. On every update after that,
`freeze_ball` = 1 keeps it there until the pause ends.

### Score update on an out event

| | 2 PLAYER, VS COMPUTER | PRACTICE |
|---|---|---|
| `score_l` | + 1 on `out_right` | Streak. Back to 0. |
| `score_r` | + 1 on `out_left` | Best. `max(score_r, score_l)`, using the streak before it resets. |
| `serve_dir` | Toward the loser | Toward the loser, which is always left (only `out_left` can happen) |

`max` uses the old streak for the same reason as the win check: both registers read their old
values on that edge.

### Inside PLAY, practice only

On a `paddle_hit` event, the streak (`score_l`) goes up by 1 and stops at 99 (REQ-MOD-03). In the
other modes the FSM ignores hits. The ball handles its own speed steps.

## Serve

| Item | Value | Why |
|---|---|---|
| Pause | 90 frames (1.5 s) | A paddle crosses the whole field in 46 frames, so every player is ready, and 1.5 s is still short next to the 2.4 s a serve takes to cross. |
| First serve of a match | Toward P1 (`serve_dir` = 0) | Simple, and the same direction practice always uses. In VS COMPUTER the human gets the first ball. |
| Angle | `dy` = 7 raw (0.4375 px per frame, about 6 degrees) | Same as the level 0 entry for zones 3 and 4 in ball.md, so no new constant. Over a crossing the ball drifts about 63 px, so it reaches the paddle without touching a wall. |
| Up or down | Alternates every serve | `game_fsm` keeps the bit (`serve_up`) and sends it to `ball`. All serve rules stay in one block. |

`serve_up` is not reset when a match starts, so matches don't all open on the same side.

## Registers

| Register | Width | Start value | Notes |
|---|---|---|---|
| state | 5 states | WELCOME | |
| `menu_sel` | `mode_t` | TWO_PLAYER | REQ-GAM-02 |
| `mode` | `mode_t` | TWO_PLAYER | Loaded from `menu_sel` on START |
| `score_l`, `score_r` | unsigned(6 downto 0) | 0 | In practice: streak and best |
| `winner` | std_logic | 0 | |
| `serve_dir` | std_logic | 0 | |
| `serve_up` | std_logic | 0 | |
| Pause counter | 7 bits | 0 | Counts to 90 |
| Hold counter | 8 bits (`HOLD_COUNTER_BITS`) | 0 | Counts up while the same pattern is held, stops at 255 |
| Last `held` pattern | 4 bits | 0000 | So the hold counter knows when the pattern changes |
| `wait_release` | std_logic | 0 | 1 = nothing acts until `held` = 0000 |

### Two counters, not one

The pause and the holds need separate counters. In SERVE both run at once: the pause is counting
while a player may start the exit hold at any frame. One counter can't count two overlapping things.
The cost is about 13 flip-flops.

### Why every button arrow sets `wait_release`

A hold that started before an action must not carry over into the next state. Two cases:
- Both players hold all four to exit, the hold counter is at 40, and on that frame the 7th point
  lands. Without the flag the winner screen would disappear 20 frames later.
- After an exit to the menu, a player lets go of three buttons but keeps P2 down held. Without the
  flag, START would act a second later and begin a match nobody asked for.

Entering WINNER sets it too, for the first case. The flag clears on any update where `held` = 0000.
