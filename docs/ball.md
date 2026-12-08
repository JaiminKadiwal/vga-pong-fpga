# Ball design

Every number the ball needs: sizes, speeds, the number format, how it bounces and how a paddle hit
sets its angle. The ball RTL and its testbench both follow this file.

## Sizes

All in pixels. Positions are the top-left pixel of the object (see interfaces.md).

| Item | Value | Notes |
|---|---|---|
| Paddle height | 112 | 23% of the screen height |
| Paddle width | 12 | |
| Ball | 8 x 8 | |
| Paddle gap from the screen edge | 16 | Room for monitors that crop the edges, and a miss stays visible for a moment |
| Left paddle x | 16 to 27 | Face (the side the ball hits) at x = 28 |
| Right paddle x | 612 to 623 | Face at x = 611 (the first free column in front of it) |
| Paddle start y | 190 | Centered in the field (rows 32 to 459) |
| Ball serve position | x = 316, y = 242 | Centered on screen and in the field |
| Top and bottom walls | 2 px lines at y = 30 to 31 and y = 460 to 461, full width, below the score band | Drawn, so the ball visibly bounces off something. Thickness is `WALL_THICKNESS` in `game_config_pkg` |
| Ball y range | 32 to 452 | The ball never overlaps a wall: top at y >= 32, bottom (`ball_y + 7`) at y <= 459 |

Contact range: the ball overlaps a paddle when `ball_y + 7 >= paddle_y` and
`ball_y <= paddle_y + 111`. That is 119 ball positions, from 7 px above the paddle's top to its
last row.

## Speeds and number format

Speeds are in px per frame (60 frames per second). The number that matters for play is the
horizontal speed, since it sets how long the ball takes to cross the 576 px from x = 28 to x = 604.

| Item | Horizontal speed | Crossing time |
|---|---|---|
| Start (every serve) | 4 px/frame | 2.4 s |
| Top (never above) | 10 px/frame | 0.96 s |

The top speed must stay at or below the paddle width (12 px) so the ball can't skip past a paddle
between two frames.

Note for the paddle: at top speed the ball crosses in under 1 s, so the paddle has to cover the
screen height faster than that. It does: 46 frames worst case at 8 px per frame (decision 014).

### Fixed point

Position and velocity keep 4 fraction bits, so the smallest step is 1/16 = 0.0625 px per frame.
At the start speed of 4 that allows angles about 0.9 degrees apart, finer than anyone can see. The
ball adds the velocity to the position every frame, the same way a phase accumulator adds its
increment every clock, and only the whole-pixel part leaves the block (decision 008).

| Value | Type | Range | Whole bits . fraction bits |
|---|---|---|---|
| Position x | signed, 15 bits | -1024 to 1023.9375 | 11 . 4 |
| Position y | unsigned, 13 bits | 0 to 511.9375 | 9 . 4 |
| Velocity dx | signed, 9 bits | -16 to 15.9375 px/frame | 5 . 4 |
| Velocity dy | signed, 10 bits | -32 to 31.9375 px/frame | 6 . 4 (see Hit angle for why it is wider) |

The output ports `x` and `y` are the top 11 and 9 bits (the fraction dropped).

## Bounces and collisions

Rule for every bounce: **snap to the contact line.** On the frame the move would carry the ball
into a wall or a paddle, the ball is placed exactly touching it instead. That way every bounce is
drawn with the ball touching what it bounced off. A mirror (folding the overshoot back) can turn the
ball around a few pixels in front of the paddle at high speed, which looks like it bounced off air.
Snapping loses a few pixels of travel on that one frame, which nobody can see, and needs only a
compare and a constant.

### Top and bottom walls

Each frame the ball computes `y_new = y + dy`:

| Case | Test | New y | New dy |
|---|---|---|---|
| Top | `y_new < 32` | 32 | `-dy` |
| Bottom | `y_new > 452` | 452 | `-dy` |
| Neither | | `y_new` | `dy` |

`dx` doesn't change.

Watch the widths: `y` is unsigned, and near the top `y + dy` goes below zero. Do the add and the
compare in a signed value at least one bit wider.

### Paddles

| Paddle | Ball snaps to | Ball's edge touching the face |
|---|---|---|
| Left | x = 28 | left edge at x = 28, next to the paddle's last column (27) |
| Right | x = 604 | right edge (`x + 7`) at x = 611, next to the paddle's first column (612) |

On a hit the ball also gets its new `dx` and `dy` from the hit angle table (below). They take
effect from the next frame.

**A hit only counts if the ball reaches the face during this frame's move.** If the ball was already
behind the face last frame (the player missed it) and the paddle then moves onto it from above or
below, that is still a miss. So the test uses the old x and the new x:

| Paddle | Hit when all of these are true |
|---|---|
| Left | `dx < 0`, old `x >= 28`, `x_new < 28`, and the ball overlaps the paddle vertically |
| Right | `dx > 0`, old `x <= 604`, `x_new > 604`, and the ball overlaps the paddle vertically |

Vertical overlap uses this frame's ball y (after the wall snap) and this frame's paddle y:
`y + 7 >= paddle_y` and `y <= paddle_y + 111`.

### Practice wall

In practice mode (`right_is_wall` = 1) there is no right paddle. A 2 px wall is
drawn at x = 638 to 639. The ball snaps to x = 630 (right edge at 637), `dx` flips, `dy` stays, and the
event is `wall_hit`, not `paddle_hit` (wall hits don't count toward speed steps, REQ-MOD-02).

### Out

After a miss the ball keeps flying until it is fully off the screen (REQ-GAM-06):

| Event | When |
|---|---|
| `out_left` | `x + 7 < 0`, so `x <= -8` |
| `out_right` | `x > 639` |

The ball raises the out event once, then stops and waits for `serve` (interfaces.md).

### Order inside one update

1. `x_new = x + dx`, `y_new = y + dy`.
2. Walls: snap `y` and flip `dy` if needed.
3. Paddles (or the practice wall): test with old x, `x_new` and the snapped y. On a hit, snap x and
   load the new `dx`, `dy`.
4. Out: test the final x.
5. Store x and y, raise the events, pulse `done`.

## Hit angle

The ball bounces off a paddle like a real ball: `dx` flips and `dy` keeps its value. Then where it
lands on the paddle bends it: the top part bends it up, the bottom part bends it down, the ends bend
it most. The steepest angle is 45 degrees (decision 015). Because the zone only bends the ball, a
ball that comes in steep stays steep unless the player hits it with the other end of the paddle.

The hit offset is `y + 7 - paddle_y`, from 0 (ball just touching the paddle's top) to 118 (ball's
top on the paddle's last row). It is found with compares, no division. Each zone has a bend angle,
8 zones evenly spaced up to 45 degrees, no dead-flat zone:

| Zone | Offset | Bend angle | Direction | tan(angle) |
|---|---|---|---|---|
| 0 | 0 to 14 | 45.0 | up | 1.000 |
| 1 | 15 to 29 | 32.1 | up | 0.628 |
| 2 | 30 to 44 | 19.3 | up | 0.350 |
| 3 | 45 to 58 | 6.4 | up | 0.113 |
| 4 | 59 to 73 | 6.4 | down | 0.113 |
| 5 | 74 to 88 | 19.3 | down | 0.350 |
| 6 | 89 to 103 | 32.1 | down | 0.628 |
| 7 | 104 to 118 | 45.0 | down | 1.000 |

`zone_dy = dx x tan(angle)`, with the sign from the direction (up = negative). It comes from the
table in Speed steps, so there is no multiplier. The new dy is:

```
dy_new = dy_in + zone_dy / 2 + nudge,   then clamp to +- dx
```

- `dy_in` is the ball's dy as it arrives (after this frame's wall bounce, if any).
- `zone_dy / 2` is an arithmetic shift right by 1 of the table value.
- The nudge is below.
- The clamp is `+- dx` at the new level: at 45 degrees dy and dx are equal, so 45 is the hard limit.

The speed is the horizontal speed `dx`, so the crossing time never depends on the angle.

**Width check.** Before the clamp, the sum can reach 160 + 80 + 16 = 256 raw (16 px per frame), which
doesn't fit the 5 . 4 format (max 15.9375). So `dy` is **signed 10 bits, 6 . 4**. After the clamp it
is never more than 10 px per frame.

### Nudge from a moving paddle

A paddle moving at the moment of the hit pushes the ball further its way (REQ-BAL-06). The paddle's
`vel` (how far it moved this frame, + is down) adds:

```
nudge = vel / 8
```

**Watch the units.** `vel` is in whole pixels, but `dy` is stored in 1/16 px (4 fraction bits). So
vel / 8 px is `vel x 16 / 8 = vel x 2` in `dy`'s raw units: widen `vel` to 10 bits signed and shift
it **left** by 1. No multiplier, and nothing is rounded away. (Shifting right by 3 would treat `vel`
as if it already had fraction bits and make the nudge 16 times too small.)

`vel` and `dy` both count + as down, so the signs line up. A paddle stopped at an edge reports
`vel = 0`, so it adds nothing.

The paddle moves at a constant 8 px per frame (decision 014), so `vel` is -8, 0 or +8 and the nudge
is always 1 px per frame (raw 16) when the paddle moves:

| Ball speed | Extra angle from the nudge alone |
|---|---|
| Start, dx = 4 | about 14 degrees |
| Top, dx = 10 | about 6 degrees |

The nudge matters most early in a rally and less as the ball speeds up.

## Speed steps

Every 5 paddle hits in a rally the ball moves up one speed level (REQ-BAL-08). The steps get smaller
and stop at 10 (REQ-BAL-09). A serve always starts back at level 0 with the hit count at 0
(REQ-BAL-11), with dy = 7 raw, up or down from `serve_up` (decision 016). In practice mode only paddle hits count, wall hits don't (REQ-MOD-02).

The ball keeps two small counters: hits since the last level-up (0 to 4) and the level (0 to 6,
stops at 6). No division by 5 is needed.

All zone `dy` values are worked out ahead of time and stored as a constant table (`BALL_DY`) in `game_config_pkg`, so
the RTL has no multiplier. Values are in 1/16 px per frame (the raw 4-fraction-bit number), with the
px/frame value in brackets. Sign: up is negative. The ball uses half of each value (shift right by 1).

| Level | After hits | dx | Zones 3, 4 (6.4 deg) | Zones 2, 5 (19.3 deg) | Zones 1, 6 (32.1 deg) | Zones 0, 7 (45 deg) |
|---|---|---|---|---|---|---|
| 0 | serve | 64 (4) | 7 (0.4375) | 22 (1.375) | 40 (2.5) | 64 (4) |
| 1 | 5 | 96 (6) | 11 (0.6875) | 34 (2.125) | 60 (3.75) | 96 (6) |
| 2 | 10 | 120 (7.5) | 14 (0.875) | 42 (2.625) | 75 (4.6875) | 120 (7.5) |
| 3 | 15 | 136 (8.5) | 15 (0.9375) | 48 (3.0) | 85 (5.3125) | 136 (8.5) |
| 4 | 20 | 148 (9.25) | 17 (1.0625) | 52 (3.25) | 93 (5.8125) | 148 (9.25) |
| 5 | 25 | 156 (9.75) | 18 (1.125) | 55 (3.4375) | 98 (6.125) | 156 (9.75) |
| 6 | 30 | 160 (10) | 18 (1.125) | 56 (3.5) | 101 (6.3125) | 160 (10) |

The last column equals dx, which is also the clamp for that level.

## On a paddle hit, all together

1. Snap x to the face (28 or 604) and flip the sign of `dx`.
2. Count the hit. Every 5th hit raises the level (up to 6), and `dx` takes the level's value.
3. Find the zone from `y + 7 - paddle_y`.
4. `dy = dy_in + zone_dy / 2`, with the table value for this level and zone, signed by the zone
   (shift right by 1).
5. Add the nudge `vel / 8` (raw: `vel` shifted left by 1).
6. Clamp to `+- dx` (45 degrees).
7. Raise `paddle_hit`.
