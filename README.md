# My DayTender

**Tend your days, gently.** A minimalist, paper-inspired personal life planner.

Live site: https://www.mydaytender.com

## What's here

| Folder | What it is |
|---|---|
| `site/` | The public homepage for mydaytender.com (static HTML). Netlify deploys this folder. |
| `app/` | The Daybook prototype: month, year/travel, notes and finance in one HTML file. In a normal browser it saves to that browser only (localStorage). |
| `docs/VISION.md` | Product vision and principles. Every change is checked against it. |

## Deploying the homepage

Netlify is connected to this repo with **Base directory** `site` and no build command. Every push to `main` publishes automatically.

## Next

Move `app/` to a real backend (accounts + per-person data) before inviting anyone else in. See the plan in chat history and `docs/VISION.md`.
