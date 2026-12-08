# VGA Pong: requirements spec

Version 0.5, 2026-12-08. Status: implemented; two items are measured on the board (section 4).
Changes from 0.4: every size, speed and time decided, welcome screen added, optional extensions dropped.
Changes from 0.3: constant paddle speed (no ramp), the ball keeps its incoming angle and the hit
zone bends it, steepest angle 45 degrees, serve angle added as TBD-13.
Changes from 0.2 to 0.3: four buttons instead of six, a 2 x 2 hold menu, exit by holding all four
buttons, one computer difficulty.

## 1. Purpose

VGA Pong is a stand-alone Pong arcade game on the Digilent Cmod A7 35T. It draws the game on a VGA
monitor and is played with physical push buttons. It supports two players, one player practicing
against a wall, and one player against a computer opponent. No computer or phone is needed to play.

This document says what the game does, not how it is built. Every line below must be testable.
Values written as `TBD-n` are not decided yet; see section 4.

## 2. Requirements

### Video (VID)

| ID | Requirement |
|---|---|
| REQ-VID-01 | The game shall output 640 x 480 video at 60 Hz (VESA industry standard timing, pixel clock within 0.5% of 25.175 MHz). |
| REQ-VID-02 | All objects (paddles, ball, net, digits, text) shall be white on a black background. |
| REQ-VID-03 | All color outputs shall be black outside the 640 x 480 visible area. |
| REQ-VID-04 | During play the screen shall show two paddles, one ball, a dashed center net, the score, and a full-width wall line at the top and bottom edges. In practice mode the right paddle is replaced by a full-height wall line at the right edge. |
| REQ-VID-05 | Every object shall be drawn at one position for a whole frame (no tearing). |
| REQ-VID-06 | Paddles shall stay fully inside the 640 x 480 visible area. The ball shall stay inside it too, except when it leaves past the left or right edge to score; any part outside the screen is not drawn. |

### Input (INP)

| ID | Requirement |
|---|---|
| REQ-INP-01 | The game shall use four external push buttons: P1 up, P1 down, P2 up, P2 down. The board's own two buttons are not used. |
| REQ-INP-02 | Menu and exit actions shall happen only after their button or buttons have been held without change for TBD-12 (about 1 s), and only once per hold, even with contact bounce. |
| REQ-INP-03 | A paddle button shall start moving its paddle within TBD-1 ms. |
| REQ-INP-04 | After any menu or exit action, the game shall ignore menu and exit input until all four buttons are released. |
| REQ-INP-05 | A press held at least as long as the debounce time (TBD-1) shall never be lost, even if the game is busy when it arrives. |

### Paddles (PAD)

| ID | Requirement |
|---|---|
| REQ-PAD-01 | Holding a paddle's up or down button shall move that paddle in that direction. |
| REQ-PAD-02 | A paddle shall move at a constant TBD-2 px per frame while its button is held. |
| REQ-PAD-03 | Releasing the button shall stop the paddle. |
| REQ-PAD-04 | A paddle shall stop at the top and bottom of the field and never leave it. |
| REQ-PAD-05 | Paddles shall be TBD-3 px tall and TBD-4 px wide, the left one near the left edge and the right one near the right edge. |
| REQ-PAD-06 | Holding up and down together shall stop the paddle. |
| REQ-PAD-07 | At the start of every match both paddles shall be at the vertical center. |

### Ball (BAL)

| ID | Requirement |
|---|---|
| REQ-BAL-01 | The ball shall be a square of TBD-5 px. |
| REQ-BAL-02 | The ball position shall update once per frame. |
| REQ-BAL-03 | The ball shall bounce off the top and bottom edges of the field, keeping its horizontal direction. |
| REQ-BAL-04 | When the ball hits a paddle it shall reverse horizontal direction. |
| REQ-BAL-05 | The angle the ball leaves a paddle at shall depend on where it hits the paddle: the center bends it a little, the ends bend it most (up at the top end, down at the bottom end), with TBD-6 different bends. The angle it came in at is kept and bent, not thrown away. |
| REQ-BAL-06 | A paddle moving at the moment of the hit shall push the ball's angle further in the paddle's direction of motion. |
| REQ-BAL-07 | The ball shall not travel only at 0 or 45 degrees; angles between them shall occur in normal play. |
| REQ-BAL-08 | Every 5 paddle hits in a rally, the ball speed shall increase by one step. |
| REQ-BAL-09 | Speed steps shall get smaller as the rally goes on, and the speed shall never exceed TBD-7. |
| REQ-BAL-10 | The ball shall not pass through a paddle at any speed up to its maximum. |
| REQ-BAL-11 | After a point, the ball speed and the rally hit count shall return to their start values. |

### Game flow (GAM)

| ID | Requirement |
|---|---|
| REQ-GAM-01 | At power-up the game shall show a welcome screen; any button press moves on to the menu. After an exit the game shall show the menu. The menu has four labels in a 2 x 2 grid, laid out like the buttons: PRACTICE top left (P1 up), VS COMPUTER bottom left (P1 down), 2 PLAYER top right (P2 up), START bottom right (P2 down). |
| REQ-GAM-02 | In the menu, holding one button for TBD-12 shall act on its label: a mode label becomes highlighted, and START begins the highlighted mode. 2 PLAYER is highlighted at power-up. |
| REQ-GAM-03 | In the menu, holding two or more buttons at the same time shall do nothing. |
| REQ-GAM-04 | Each rally shall start with the ball in the center, still for TBD-8 s, then moving toward the player who lost the last point. Paddles may move during this pause. |
| REQ-GAM-05 | The first serve of a match shall go toward TBD-9. |
| REQ-GAM-06 | A point shall be scored when the ball passes fully beyond a paddle's edge of the screen. |
| REQ-GAM-07 | Holding all four buttons together for TBD-12 during play, in any mode, shall end the match and return to the menu. |
| REQ-GAM-08 | In 1-player modes the human shall always play the left paddle with the P1 buttons. |

### Modes (MOD)

| ID | Requirement |
|---|---|
| REQ-MOD-01 | 2 player: each player controls one paddle; the first to 7 points wins. |
| REQ-MOD-02 | Practice: the right side shall be a full-height wall that the ball bounces off. Every serve goes toward the left paddle. Wall hits do not count toward speed steps. |
| REQ-MOD-03 | Practice: the score shall count paddle hits in the current rally, reset to 0 on a miss, and the best rally since entering practice shall also be shown. Both stop at 99. |
| REQ-MOD-04 | Practice: the game shall continue until the player exits (REQ-GAM-07). There is no game over. |
| REQ-MOD-05 | Vs computer: the computer shall move the right paddle to follow the ball, with a capped paddle speed so the human can win. |
| REQ-MOD-06 | Vs computer: there shall be one difficulty, with a fixed speed cap and reaction delay. |
| REQ-MOD-07 | Vs computer: the first to 7 points wins. |

### Score and game over (SCR)

| ID | Requirement |
|---|---|
| REQ-SCR-01 | During play the score shall be shown at the top center as P1 score, a separator, P2 score. In practice mode it shows the current streak and the best streak instead. |
| REQ-SCR-02 | Score digits shall be at least TBD-10 px tall and readable from 2 m. |
| REQ-SCR-03 | The score shown shall update within one frame of a point. |
| REQ-SCR-04 | When a player reaches 7 points the game shall show a winner screen naming the winner and the final score. No more points are scored after that. |
| REQ-SCR-05 | On the winner screen, holding all four buttons together for TBD-12 shall return to the menu. |

### System (SYS)

| ID | Requirement |
|---|---|
| REQ-SYS-01 | The design shall run on the Digilent Cmod A7 35T (xc7a35tcpg236-1) with a VGA Pmod (2 bits per color). |
| REQ-SYS-02 | The design shall be stored in the board's flash and start by itself at power-up. |
| REQ-SYS-03 | The game shall be fully playable with only the board, the buttons, a VGA monitor and USB power. |
| REQ-SYS-04 | The game shall reach the menu within TBD-11 s of power-up. |

## 3. Out of scope

| ID | Item |
|---|---|
| OUT-01 | Sound. |
| OUT-02 | Pause. |
| OUT-03 | Colors other than white on black. |
| OUT-04 | Choosing sides in 1-player modes. |
| OUT-05 | Difficulty levels for vs computer. |

## 4. Open items

| ID | Question | Notes |
|---|---|---|
| TBD-1 | Max button response time | Set by the debounce filter. Measured on the board; about 50 ms feels instant. |
| TBD-2 | Paddle speed | Decided: constant 8 px per frame (decision 014). |
| TBD-3, TBD-4 | Paddle height and width | Decided: 112 x 12 px (ball.md). |
| TBD-5 | Ball size | Decided: 8 px (ball.md). |
| TBD-6 | Number of distinct bends, and the steepest angle | Decided: 8 zones, steepest angle 45 degrees, plus the paddle nudge (ball.md, decision 015). |
| TBD-7 | Start speed, step sizes, max ball speed | Decided: 4, 6, 7.5, 8.5, 9.25, 9.75, 10 px/frame horizontal (ball.md). Max 10 is under the 12 px paddle width, so REQ-BAL-10 holds. |
| TBD-8 | Pause before a serve | Decided: 90 frames, 1.5 s (decision 016). |
| TBD-9 | Direction of the first serve of a match | Decided: toward P1 (decision 016). |
| TBD-10 | Digit height | Decided: 21 px in play (5 x 7 font at 3x), 56 px on the winner screen (8x). |
| TBD-11 | Max time from power-up to menu | Set by the flash load time. Measured on the board. |
| TBD-12 | Hold time for menu and exit actions | About 1 s (60 frames). Long enough that it never happens by accident in a rally. |
| TBD-13 | Ball angle at a serve | Decided: dy = 7 raw (about 6 degrees), alternating up and down (decision 016). |
