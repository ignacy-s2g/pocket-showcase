# Pocket and coin

The visual direction for Pocket: a denim pocket with gold thread and a coin. Navy and coin gold on a blue-grey page, flat cards, sentence-case
labels. Supersedes `docs/design/neo-tactile/SPEC.md`. Board: https://claude.ai/artifact/3nTC7wZ9S2q2FA3VnodRCk

Tokens live in `Support/Theme.swift` (`Color.pocket*`), and `PocketPaletteTests` pins the contrast of every text pair (4.5:1) and icon pair (3:1).

## Palette (light / dark)

| Token | Light | Dark | Use |
|---|---|---|---|
| `pocketCanvas` | #FFFCF6 | #0B1322 | The page, under the paper tile (the website's cream in light, 2026-12-17) |
| `pocketCard` | #FFFFFF | #16213A | A card |
| `pocketFillLow` | #F4F6FA | #111A2C | A recessed row |
| `pocketFill` | #E9EDF4 | #1C2842 | A fill |
| `pocketFillHigh` | #F1ECE3 | #2F3F63 | A pill, a track |
| `pocketFillHighest` | #D9DFEA | #2C3A57 | The disc behind a row icon |
| `pocketHairline` | #ECE5D8 | #34466D | A divider |
| `pocketInk` | #15233B | #E8EDF5 | Text |
| `pocketInkSecondary`, `pocketInkVariant` | #4A5873 | #BAC5D8 | Secondary text |
| `pocketNeutralBar` | #4A5873 | #A3B0C6 | Neutral bars |
| `pocketAccent` | #1E3354 | #F2B630 | Navy in light, coin gold in dark |
| `pocketOnAccent` | #FFFFFF | #15233B | A label on the accent: always this, never the system white |
| `pocketAccentTint` / `pocketOnAccentTint` | #E3E8F1 / #1E3354 | #23406B / #F2B630 | A soft accent disc and its glyph |
| `pocketToast` / `pocketOnToast` | #15233B / #FFFCF6 | #E8EDF5 / #15233B | The toast |
| `pocketChipInk` / `pocketOnChip` | #1E3354 / #FFFFFF | #E8EDF5 / #15233B | A selected chip |
| `pocketSignal` | #F2B630 | #F2B630 | Coin gold, a fill only (1.8:1 as text on light) |
| `pocketDanger`, `pocketDangerTint`, `pocketOnDangerTint`, `pocketSuccess`, `pocketOnSuccess` | unchanged | unchanged | Over budget, errors, a save that landed |
| `pocketHeroTop` / `pocketHeroBottom` | #274677 / #1B3157 | #2A4B7E / #1E3961 | The denim goal card's gradient |
| `pocketOnHero` | #FFFFFF | #FFFFFF | Text on the denim card |
| `pocketCoin` / `pocketCoinRing` / `pocketOnCoin` | #F2B630 / #C98F12 / #15233B | same | The coin that ends a seam |
| `pocketThread` | #D4A045 | #A57A35 | Stitch dividers on a card |
| `pocketThreadOnDenim` | #D2A050 | #D2A050 | Stitches on the denim card |
| `pocketBrassLight` / `pocketBrass` / `pocketBrassDark` | #FFE7A8 / #DDA03A / #8A5A16 | same | The three stops of a rivet |
| `pocketRivetRim` | #503208 | same | The rivet's ring, at 45% |
| `pocketDenimGlow` | #8CAFE6 | #96B9EB | The soft light on the denim, at 10% |

`pocketHard` stays as a token but nothing uses it.

Under Increase Contrast, `cardSurface` adds a 1 pt `pocketInkSecondary` edge, and `pocketInkSecondary` / `pocketInkVariant` step up to #333E55 in light and #D0D9E6 in dark.

## Type

Bricolage Grotesque (variable, SIL OFL, `Resources/Fonts/`) for amounts and titles; the system font for everything else. No Cyrillic in
Bricolage: in ru and uk the titles use the system font, amounts keep Bricolage.

| Role | Face | Size |
|---|---|---|
| `displayAmount` | Bricolage Bold | 58 (the Home hero) |
| `heroAmount` | Bricolage Bold | 40 |
| `screenTitle` | Bricolage Bold | 28 |
| `sectionTitle` | Bricolage Bold | 22 |
| `cardTitle` | Bricolage SemiBold | 18 |
| `rowTitle` | System semibold | 15 |
| `body` | System regular | 15 |
| `bodySmall`, `meta` | System regular | 13 |
| `bodySmallStrong` | System semibold | 13 |
| `rowAmount` | System semibold, tabular digits | 15 |
| `microLabel` | System semibold | 12 |

No uppercase and no tracking on labels. Amounts are tracked -0.03 em from 56 pt and -0.02 em from 26 to 55 pt, and a fixed size sets the font's
optical size to the point size.

## Shapes (`Support/Stitch.swift`)

Drawn in Phase 2; the Home goal hero uses them all (Phase 3). Every piece is decoration, hidden from VoiceOver, and the file is
widget-safe (SwiftUI and the tokens only).

- **Thread.** 1.6 pt (1.5 pt for a divider), dash 5 and gap 3.5, round caps. Under Increase Contrast every stitch is solid and darker:
  `pocketInkSecondary` on a card, white at 80% on denim.
- **Stitch divider.** A dashed 1.5 pt line in `pocketThread`, horizontal or vertical; the caller sets the inset.
- **Stitched edge.** Dashed rounded rects inset from the card's edge, each with corner radius `card corner - inset`, in `pocketThreadOnDenim`, with a 1 pt
  black 35% shadow under the thread. Hero: insets 7 and 11 at corner 28. Widget: 6 and 10 at 24.
- **Rivets.** Two brushed-brass discs in the top corners (hero: 10 pt at 9 pt in; widget: 8 pt at 8 pt in): a conic gradient from 200 degrees through
  #B7801F, #F1C766, #A9711A, #E7B552, #9C6516, #DCA645 and back, a soft `pocketBrassLight` highlight at (35%, 30%), a 1 pt ring in `pocketRivetRim` at 45%
  and a black 50% shadow (radius 2, down 1). The stitched edge stops 3 pt short of each rivet.
- **Denim.** A 165 degree gradient from `pocketHeroTop` to `pocketHeroBottom`; the `DenimTwill` tile (60% in dark); a soft light of `pocketDenimGlow`
  at 10%, centred at 22% across the top edge and gone by 65% of the width; a shade at the lower right (#050C1E at 36% to nothing); an inner edge (a 1 pt
  black line at 22%, an 18 pt inner shadow of #040A1A at 32%, a 1 pt white line at 6% along the top). White text on it is at 6.5:1 or better at the
  brightest point (light 6.57:1, dark 6.64:1), so neither the tile nor the light may be brightened.
  Under Reduce Transparency or Increase Contrast everything but the plain gradient goes.
- **Thread.** #D2A050, 1.6 pt, dash 5 / 3.5 with round caps, a 0.6 pt white line at 35% on top so it reads as round.
- **Coin.** A raised rim (#FFEDB5 to #F0BA45 to #A56C12, top left to bottom right), a recessed face (#C8891A to #EDB233 to #F9D274) inside a dark hairline,
  the app icon's leaf pressed into the face from 14 pt up (a dark copy below right, a light copy above left), a fixed white highlight at (30%, 24%) and a
  black 42% shadow (radius 1.3, down 1.2). No text. On a seam the leaf turns as the coin rolls, one turn per circumference; the light stays put.

## Textures

Both tiles are made by `docs/design/texgen.py` (numpy and Pillow) and go in the @3x slot only, so they tile at their point size with
`Image(…).resizable(resizingMode: .tile)`. Each tile's average is its base colour, so text contrast is the same as on the plain colour.

- **Paper** (`PaperTexture`, 256 pt): a smooth cream sheet matched to a photo: fine tooth, soft bumps, faint vertical laid lines and a few short
  fibres. Light on #FEFBF4, dark on #0C1424 (the same paper at night). Drawn by `WashedPageBackground` on every main page, at 78% in light and 70% in dark (2026-12-18), so the page reads as a colour at arm's length.
- **Denim** (`DenimTwill`, 200 pt, RGBA, in the app and the widget): a right-hand twill at about 40 degrees, 4 px between lines at @3x, broken into
  short floats with slubs and specks, matched to a photo of jeans. Light threads at 14% and dark valleys at 25% over the card's gradient.
- **Seam.** The goal's progress: a dashed 2 pt track the whole way and a solid 4 pt capsule fill that ends in the coin, whose centre is kept half a coin
  inside either end so it never hangs over the card. On denim the track is `pocketThreadOnDenim` at 60% and the fill is `pocketCoin`; on a card the track is
  `pocketThread` and the fill is `pocketAccent` (navy in light, gold in dark). The seam is as tall as its coin: 24 on the hero, 18 on a card, 12 in a small row.
  It cannot print a number, so the percentage is always visible text beside it ("58%" in semibold in front of the status line).

## Home

Top to bottom, on `pocketCanvas`:

- **Header.** The Pocket mark (the app icon at 32 pt, the light or dark one, and "Pocket" in Bricolage at 25 pt, tracking -1.1; a 1 pt hairline rim around the icon
  in dark) and the streak pill at the trailing edge: a 14 pt coin and "7-day streak" ("Start streak" at 0) in secondary ink, which falls back to the coin and the number when the words would crowd the mark. No greeting. The pill drops under the mark at accessibility sizes.
- **Goal hero.** The denim card (corner 28, stitched edge, two rivets). The goal's name (`cardTitle`) with a trailing chevron; the current amount at 58 pt
  (`displayAmount`, white, its symbol in white at 86%); "saved of <target>" in `body`; the seam with its 24 pt coin. Below, the percentage (`rowTitle`) in front of
  the status line, and a compact "Add money" capsule on the right (coin fill with a faint top light and a 13% shadow that tightens when pressed, `pocketOnCoin` label, 40 pt tall at the default size with a 44 pt tap area, below the percentage at accessibility
  sizes). With no goal the card has one sentence and a "Choose your goal" capsule, and the setup checklist leaves its goal row out.
- **Setup checklist.** Only while it has a step besides the goal; its header still counts N of 8.
- **Four numbers.** One card holding Free to spend, Saved, Last 7 days and To pay, 2 x 2 with a stitch divider at 68% between the cells (solid and full under Increase Contrast; one column at accessibility sizes), 19 pt inside each cell. Free to spend leads at 30 pt, the other three at 26.
  Amounts at 26 pt. Free to spend is the button (a chevron, and it opens its arithmetic); the 7-day sparkline ends in an 8 pt coin.
- **Coming up** and **Recent.** Each is a section title (`sectionTitle`) with "See all" in accent at the trailing edge, above a card of rows with stitch dividers between them.

Headline amounts (the hero and the four numbers) leave the minor units out only when they are zero ("2 340 zł", "2 340,50 zł"); the amounts in rows always show them.

## Where denim goes

Denim is the pocket: it marks money that is kept or a goal that is reached, and nothing that is spent or typed in (Ignacy, 2026-12-18). Home's goal
card is the full version, the only one with rivets and two stitch rows, so every other use is smaller or a one-off moment:

- **The goal's own screen.** One denim panel on top (corner 28, stitched edge and rivets as on Home): the goal's kind and the Main goal and Archived labels, the
  figure at 58 pt with its "saved of" line (a debt-free goal shows what is still owed), the seam with its 24 pt coin, the percentage or "Goal reached", the months
  covered and the Estimate chip, then the gold "Add money" capsule. When you'll get there, the milestones and the money added stay on paper.
- **The Plan tab's main goal.** A smaller denim card (corner 22, one stitch row at inset 6, no rivets): the name with a chevron, the amount at 34 pt with "of"
  the target beside it, the seam with an 18 pt coin and the percentage. Other goals keep white cards.
- **Goal reached.** A denim sheet over Home, shown when Home sees the main goal cross its target: the coin at 84 pt on a soft gold light, the goal's name,
  "Goal reached", the amount, a gold "Set the next goal" capsule and "Done". Nothing is stored to remember it, so reaching the goal again after money comes
  out shows it again.
- **App Lock.** A jeans back pocket (`PocketShape` with `PocketStitches`) with the app icon on it and a coin peeking out of the top, in place of a padlock.
- **Onboarding, the saving scene.** The scene's goal card is the Plan tab's denim card, with a small pocket that three coins drop into when the answer plays.
- **The goal widget**, on `WidgetDenimBackground`.

It stays off the four-number card, lists and rows, Spending, Bills, the tab bar, buttons, Settings and forms.

## Navigation

Pushed screens use the system bar: an inline, centred title, the glass back button, trailing toolbar actions and a soft scroll edge effect at the top. The title is set in
Bricolage `cardTitle` (the system font in ru and uk) through `PocketAppearance`, in `pocketInk`; the glass is the system's. There is no custom header, and only the Home root hides the bar.

## Motion

- **State changes settle.** `Animation.settle` is a critically damped spring (response 0.3, damping 1): about 0.3 s, no overshoot. It is the default for a value swapping, a row
  appearing or a toggle's content. `.snappy` is kept for the 0.12 s press feedback and the deliberate pill bounces.
- **A press** dips a row to 0.98 and dims it to 0.7 in 0.12 s.
- **A chip squash** (220 ms, wide and low, then tall and narrow) plays on the chip's background shape only, never on its text.
- **Numbers** roll their digits; the seam fills on a spring (response 0.5, damping 0.8) that overshoots a little; a reached goal pops its coin and badge to 1.15 over 0.3 s.
- **Toasts** enter from their edge in about 0.3 s. A flick is judged by where the drag was heading (`predictedEndTranslation`), not by how far it went, and the toast leaves at the
  finger's speed in about 0.2 s; any other dismissal fades in 0.13 s.
- **Onboarding scenes** play once (calm, the problem, the answer) and rest on the answer. They do not loop.
- **Zoom.** The Plan tab's goal cards grow into the goal screen, and the Spending hub's Bills card into Bills.
- **Reduce Motion.** Everything stands still or crossfades over 0.2 s: the toast fades where it stands and the zoom gives way to the plain push.

## App icon

`Budget by S2G/Pocket.icon` (Icon Composer; the copy in `docs/brand/icon/Pocket.icon` is kept identical, and `docs/brand/icon/renders*/`
are previews made with `ictool`). Only the colours changed from the rust icon; the drawing is the same.

| Layer | Light | Dark |
|---|---|---|
| Background | #1E3354 | #0B1322 |
| Pocket | #F8F9FB | #23406B |
| Pocket edge | #0F1C33 | #15294A |
| Stitches | #AFC0DB | #9DB8E8 |
| Coin ring | #F9DC86 → #D69A2C | #C9952E |
| Ring engraving, leaf veins | #B98222 | #7A5A14 |
| Leaves | #FFF1C7 → #EBC66C | #DDB457 |

The coin's gold centre (disk, stripes, the 5) keeps its colours, so the whole coin is now gold instead of silver around gold. The tinted
appearance is unchanged.
