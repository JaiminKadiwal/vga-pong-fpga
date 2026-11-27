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

The reset button is a game action, not a hardware reset. From any state it sends the game back to
the menu, and the menu clears scores, ball, speed and rally count. VGA timing and the button filters
never reset, so the monitor never loses sync.

At power-up, registers get their start values from the bitstream (game state starts at MENU,
counters at 0). No reset signal is needed for that.

The game logic waits for the MMCM `LOCKED` signal before it starts, so it never runs on an unstable
clock. This matters because the game boots from flash with nobody there to press reset.

## 003: Update once per frame

The screen is drawn line by line, top to bottom. If the ball moves while it is being drawn, half of
it shows the old position and half the new one (tearing).

So game state only changes during vertical blanking. VGA timing gives a one clock pulse,
`frame_tick`, at the end of line 479. The update starts on that pulse and finishes inside blanking (see 007). The
renderer just reads.

```
line 0   to 479 : visible, positions don't change
line 480 to 524 : blanking, 45 lines x 800 = 36,000 clocks = 1.43 ms to update
```

36,000 clocks is plenty, so physics can take several clocks for its math. One update per frame also
gives a fixed time step of 16.68 ms (59.94 Hz), so speeds are just pixels per frame.

## 004: Computer paddle uses fake buttons

The computer doesn't move its paddle directly. It makes up/down signals and feeds them into the
same paddle block the humans use, so ramp-up and edge limits come for free. Easy and hard only change
the paddle's `max_speed` and how many frames late the computer sees the ball.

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
and the order matches the golden model, so the RTL can be compared to it exactly.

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

The FSM only runs once per frame, but a `pressed` pulse is one clock long. So the FSM keeps a
`pending` bit per button: any press sets it, and the FSM's update reads and clears it. A press on
the same clock as the clear stays pending for the next update. Reset wins if it is pending. Any
press that gets through the debounce filter is never lost.
