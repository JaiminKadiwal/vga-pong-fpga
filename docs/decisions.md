# Design decisions

Short notes on the big choices and why we made them. Newest at the bottom.

## 001: One clock

Everything runs on the pixel clock. The MMCM makes it from the 12 MHz board clock:

12 MHz x 50.875 / 24.25 = 25.175 MHz, so one period is 39.7 ns.

Why:
- With two clocks, every value passed between them (ball x, paddle y, score) has to cross clock
  domains safely. A 10 bit value can't just go through a synchronizer, its bits can land on
  different edges. One clock means no crossings at all.
- 39.7 ns is a lot of time for counters and compares, so timing should pass easily. We still check
  WNS and WHS after every build.

Cost: the debounce counter needs one more bit, since buttons are sampled at 25 MHz instead of 12 MHz.

## 002: Reset and power-up

There is no reset button. Exit is a game action, not a hardware reset: holding all four buttons
for about 1 s during play sends the game back to the menu (see 011), and the menu clears scores,
ball, speed and rally count. VGA timing and the button filters
never reset, so the monitor never loses sync.

At power-up, registers get their start values from the bitstream (game state starts at MENU,
counters at 0). No reset signal is needed for that.

The game logic waits for the MMCM `LOCKED` signal before it starts, so it never runs on an unstable
clock. This matters because the game boots from flash with nobody there to press anything.

## 003: Update once per frame

The screen is drawn line by line, top to bottom. If the ball moves while it is being drawn, half of
it shows the old position and half the new one (tearing).

So game state only changes during vertical blanking. VGA timing gives a one clock pulse,
`frame_tick`, at the start of line 480 (the first blanking line). The update starts on that pulse and finishes inside blanking (see 007). The
renderer just reads.

```
line 0   to 479 : visible, positions don't change
line 480 to 524 : blanking, 45 lines x 800 = 36,000 clocks = 1.43 ms to update
```

36,000 clocks is plenty, so physics can take several clocks for its math. One update per frame also
gives a fixed time step of 16.68 ms (59.94 Hz), so speeds are just pixels per frame.

## 004: Computer paddle uses fake buttons

The computer doesn't move its paddle directly. It makes up/down signals and feeds them into the
same paddle block the humans use, so the speed and edge limits come for free. Its difficulty is just
the paddle's `max_speed` and how many frames late the computer sees the ball, both fixed (see 012).

## 005: Ball reports events, FSM decides

The ball block only says what happened: paddle hit, wall hit, out left, out right. The game FSM
decides what that means in each mode (a point, the end of a streak). The only mode input the ball
gets is `right_is_wall` for practice. This keeps all game rules in one place.

## 006: One draw block per object

Each object (paddle, ball, net, digits, text) has its own small draw block that says "my pixel is
on". A combiner picks one by priority, ball on top. Each block is easy to test alone. All draw paths
must line up to the same clock as the syncs (see Pixel pipeline in arch.md).

## 007: Update chain with start/done pulses

Each frame runs in order: paddles, then ball, then FSM. Each block gets a `start` pulse and answers
with a `done` pulse, and the next block starts on that `done`. This costs a little more logic than
updating everyone on the same tick, but the ball always checks hits against this frame's paddles,
and the order is fixed, so a testbench can predict every frame exactly.

## 008: Sub-pixel position stays inside the ball

The ball keeps its position and velocity with a fraction, so it can move at angles other than 45
degrees. For example, dx = 1.0 and dy = 0.5 px per frame moves the drawn y once every two frames, an
angle of atan(0.5) = 26.6 degrees. Only the whole pixel leaves the ball block, since nothing else
needs the fraction.

## 009: No automatic recovery if the MMCM loses lock

While `locked` is 0, the FSM holds the menu and freezes everything. The MMCM reset is tied off, so if
it ever lost lock while running, a power cycle is the fix. The input is the board's fixed 12 MHz
oscillator, so losing lock while running is very unlikely, and recovery logic isn't worth the
complexity. We accept that risk.

## 010: Button presses wait until the FSM uses them

**Replaced by 011.** There are no start or reset buttons and no `pressed` pulses anymore. Kept here
so the history makes sense.

The FSM only runs once per frame, but a `pressed` pulse is one clock long. So the FSM keeps a
`pending` bit per button: any press sets it, and the FSM's update reads and clears it. A press on
the same clock as the clear stays pending for the next update. Reset wins if it is pending. Any
press that gets through the debounce filter is never lost.

## 011: Four buttons and a hold menu

Each controller only has two buttons, up and down. So there is no start or reset button, and
everything else is done by holding buttons:

```
┌──────────────┬──────────────┐
│  PRACTICE    │  2 PLAYER    │    P1 up   (bit 0)    P2 up   (bit 2)
├──────────────┼──────────────┤
│  VS COMPUTER │  START       │    P1 down (bit 1)    P2 down (bit 3)
└──────────────┴──────────────┘
```

- The menu is a 2 x 2 grid laid out like the buttons: left controller is the left column, up is
  the top row. Holding one button for about 1 s picks a mode, or starts the game on START.
  2 PLAYER is picked at power-up, so START always has something to start.
- Holding all four buttons for about 1 s during play exits to the menu. While all four are held,
  both paddles stay still, since up and down together means stop.
- On the winner screen, holding any one button for about 1 s goes back to the menu. **Changed by
  017:** it now takes all four.

Three rules make this safe:
- **Only a pattern that stays the same counts.** The FSM counts frames while `held` doesn't change
  and acts at 60 (about 1 s). If the pattern changes, the count starts over.
- **Only one button counts in the menu.** Holding two or more there does nothing.
- **After any action, wait for all four to be released.** Without this, leaving a match with all
  four held would land in the menu with START still held, and a new game would start a second later.

Why holds instead of presses: with no start button, short presses would need a scrolling highlight
plus some way to confirm, and the confirm gesture would bump the highlight on its way down. A hold
on a fixed cell has neither problem, and 1 s is long enough that it never happens by accident in a
rally. It also means the FSM only needs the `held` level and one frame counter, so `buttons` has no
edge detect and the pending register from 010 is gone.

## 012: One computer difficulty

Vs computer has one difficulty. A second level would need a second menu screen, and with only four
buttons there is no clean way to pick it. The computer's delay and `max_speed` are fixed constants
in `game_config_pkg`, tuned so a human can win.

## 013: Paddle speed doubles every 8 frames

**Replaced by 014.** The paddle now moves at a constant speed. Kept here so the history makes sense.

While a button is held, the paddle moves 1 px per frame for 8 frames, then 2, then 4, then 8, then
16, which is the top speed. Each speed lasts 8 frames. Releasing the button, holding up and down
together, or changing direction drops the speed back to 1.

Two things pull against each other:
- **Reach.** The worst case is the fastest ball (10 px per frame) heading for the far corner while
  the paddle sits at the other end. The ball needs about 575 / 10 = 58 frames to cross. The paddle
  has to travel 480 - 112 = 368 px in less time than that.
- **Fine control.** A quick tap, about a quarter second (15 frames), should move the paddle about
  one hit zone (14 px), so players can aim.

The first idea was to add 1 px per frame every N frames. It can't do both: N = 4 is the slowest
start that still wins the race, and then a quick tap moves 36 px. With N = 5 or more the paddle
loses whatever the top speed is, because the race ends before it reaches the high speeds.

Doubling fixes this. It stays slow for the first 8 frames and then gets fast quickly:

| Rule | Full 368 px | 15 frame tap |
|---|---|---|
| +1 every 10 frames, top 7 | 83 frames (too slow) | 15 px |
| +1 every 4 frames, top 12 | 53 frames | 36 px |
| Doubling every 8 frames, top 16 | 48 frames | 22 px |

It is also cheap in hardware. The speed is a 5 bit register that shifts left by one every 8 frames
until it reaches 16, so it needs no adder. If `max_speed` is lower, the speed is clamped to it (for
example 1, 2, 4, 6). A frame counter from 0 to 7 times each step.
The computer player uses the same rule with a lower `max_speed`.

Widths that follow: `max_speed` is `unsigned(4 downto 0)` (up to 16) and `vel` is
`signed(5 downto 0)` (-16 to +16).

## 014: Constant paddle speed, 8 px per frame

While a button is held the paddle moves 8 px per frame. Releasing it, or holding up and down
together, stops it. There is no ramp.

We played the ramp from 013 in a browser playtest that follows these docs exactly, and it felt
wrong. A bot test (human-like reaction time and aim errors, about 1,200 rallies per setting) showed
why:
- Rally length was the same with the ramp and with any constant speed from 5 to 8 (about 37 to
  40 hits). Missed balls come from aim errors, not paddle speed.
- The ramp made corrections harder: every change of direction dropped back to 1 px per frame, and
  the bots needed 60% more corrections per hit.
- At a constant 10 the paddle overshoots its target and wobbles.

8 px per frame crosses the 368 px field in 46 frames. The fastest ball crosses in about 58, so a
player has about 12 frames (0.2 s) to react, even in the worst case. A one frame tap moves 8 px,
about half a hit zone.

In hardware the paddle no longer needs a speed register or a step counter: it adds or subtracts
`min(8, max_speed)` and stops at the edges. The computer player uses the same block with a lower
`max_speed`.

Widths that follow: `max_speed` is `unsigned(3 downto 0)` (1 to 8) and `vel` is
`signed(4 downto 0)` (-8 to +8).

## 015: The ball keeps its angle, the hit zone bends it, 45 degrees max

Two changes to the paddle hit in ball.md, both found in the playtest.

**Keep the incoming angle.** Before, the hit zone alone set the new angle and threw away how the ball
came in. A hit near the top of the paddle always left at the steepest angle up, even with the paddle
already near the top wall, so the ball hit the wall a few frames later and came straight back down.
In the bot test 11% of all hits hit a wall within 3 frames, and 21% went back the way they came
vertically and steeper. Now the ball bounces like a real ball (dy stays, dx flips) and the zone adds
a bend:

```
dy_new = dy_in + zone_dy / 2 + nudge, then clamp to +- dx
```

Together with the 45 degree limit below, that cut the hits into a nearby wall to about 5% and the
steeper reversals to about 5%. Where the ball
hits the paddle still changes the angle, which is what the requirement asks for.

**45 degrees instead of 60.** The ball's speed is its horizontal speed, so the crossing time stays
fair. But the vertical part comes on top of that. At 60 degrees the ball covers 2 times as much
screen per frame, and at the top level it jumped about 20 px per frame (2.5 times its own size), which
looked like a sudden speed-up. At 45 degrees the steepest shot is 1.4 times faster on screen and moves
at most 10 px per frame vertically. It also makes the clamp simpler: at 45 degrees the steepest dy is
equal to dx, so the limit is just `+- dx`.

Known side effect: about 1 in 8 hits ends at the 45 degree clamp. All the angles between 0 and 45
still happen in normal play.

## 016: The serve

- **Pause: 90 frames (1.5 s).** A paddle crosses the whole field in 46 frames, so 90 leaves every
  player time to line up. Longer would feel slow next to the 2.4 s the serve takes to cross.
- **First serve of a match: toward P1.** Random would need a random source the design doesn't have.
  P1 is the left paddle, so this is the same direction practice always serves, and in vs computer
  the human gets the first ball.
- **Angle: dy = 7 raw (about 6 degrees).** It reuses the level 0 entry for zones 3 and 4 in the
  ball.md table, so there is no new constant. The playtest used about 9 degrees (dy = 10), which isn't
  in the table. At 6 degrees the ball drifts about 63 px on its way across, so it never touches a
  wall before the paddle.
- **Up and down alternate.** `game_fsm` keeps the bit and sends it to the ball on a new port,
  `serve_up`, so every serve rule (when, which side, up or down) sits in one block. The ball just
  does what it's told.

## 017: Leave the winner screen with all four buttons

Decision 011 used any one button. Now leaving the winner screen takes all four, the same gesture as
leaving a match, so "all four = leave" holds everywhere except the menu. It also makes it very
unlikely that someone still holding a paddle button skips the winner screen by accident.

The release rule from 011 still applies, and entering WINNER still sets it. Without it, players who
were already holding all four to exit when the 7th point landed would carry their hold count into
WINNER and skip it a moment later.

## 018: Two frame counters in game_fsm

011 said the FSM needs one frame counter. It needs two: one for button holds (to 60, 6 bits) and one
for the serve pause (to 90, 7 bits). In SERVE both run at once, because a player can start the exit
hold during the pause. The cost is about 13 flip-flops.
