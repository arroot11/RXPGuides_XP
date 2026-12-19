# RestedXP Companion

An optional companion for RXPGuides. The addon requires RXPGuides and leaves its files unchanged.

## Display

- XP/hour and kills/hour over a selectable rolling window.
- Time to the next level based on the current XP rate.
- Current RestedXP step and a step-pace estimate after at least three observed full steps.
- Banked XP and the number of quests ready to turn in. Hover for a breakdown or use `/rxpxp bank` for the full list.
- The compact panel sits directly below the RestedXP guide window and moves and hides with it.
- The panel follows the guide window's backdrop, border, font and text colors.
- Hover over the panel for guide details and commands.

## Commands

| Command | Action |
| --- | --- |
| `/rxpxp show` or `/rxpxp hide` | Show or hide the panel |
| `/rxpxp pause` | Toggle tracking and the session clock |
| `/rxpxp reset` | Clear current session statistics and resume tracking |
| `/rxpxp bank` | List ready quests and their available XP rewards |
| `/rxpxp window 5` | Set the rolling window to 5 minutes |
| `/rxpxp window 15` | Set the rolling window to 15 minutes |
| `/rxpxp window 60` | Set the rolling window to 60 minutes |

## Estimation details

XP is measured from changes in the player's XP bar. Kills count readable XP-gain messages for defeated creatures. Kills without XP are excluded. If messages are restricted, the kill rate shows `--` until reset. Rates appear after 30 seconds of tracking. The clock includes idle time until paused. Statistics reset on a UI reload or logout.

The companion reads the selected guide and step from RestedXP's `RXPCData`. It measures XP and elapsed time between observed consecutive steps. The step-pace ETA projects the observed average to the XP remaining for the next level. It is a rough estimate because future steps can differ substantially. Skipped steps are excluded. No guide text or paid guide files are needed.

Banked XP is separate from earned XP and does not inflate XP/hour or the level ETA. The hover breakdown shows the remaining XP after turning in the banked quests when all rewards are available. A `+` indicates that some rewards are unknown. Clients without the quest reward XP API can still display ready quest counts.

The guide integration relies on RestedXP's current saved-data fields and may need updating if those fields change. Availability of XP and combat-log data depends on the WoW client and its restrictions.

## Files

Keep the `RXPGuides_XP` folder and `RXPGuides_XP.toc` name together when installing. RXPGuides must be installed separately.
