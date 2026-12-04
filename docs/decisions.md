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
same paddle block the humans use, so ramp-up and edge limits come for free. Its difficulty is just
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
- On the winner screen, holding any one button for about 1 s goes back to the menu.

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
in `pong_pkg`, tuned so a human can win.

## 013: Paddle speed doubles every 8 frames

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
