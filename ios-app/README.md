# My DayTender for iPhone

This folder is the iPhone app. It wraps the same web app as mydaytender.com/app, bundled inside the app so it opens instantly, with a few iPhone touches: soft taps while you breathe, website links opening in Safari, the iPhone share sheet for Download my data, and a status bar that matches your theme.

The web app lives in `site/app/index.html`. Change it there; `npm run sync` copies it in here.

## One-time setup on your Mac

1. **Install Xcode** from the Mac App Store, open it once, and let it finish installing its extra parts.
2. **Install Node.js 24 or newer** from nodejs.org (the LTS download is fine).
3. **Get the code.** In Terminal:
   ```
   git clone https://github.com/woohaa98/mydaytender.git
   cd mydaytender/ios-app
   npm install
   ```
   (Already have it? `cd mydaytender && git pull`, then `cd ios-app && npm install`.)

## Run it on your iPhone

1. In Terminal, inside `ios-app`:
   ```
   npm run sync
   npm run open
   ```
   Xcode opens the project.
2. In Xcode, click **App** in the left column, then the **Signing & Capabilities** tab.
   - Turn on **Automatically manage signing**.
   - **Team:** pick JWEE COMPANY LLC once your Apple Developer enrollment is approved. Until then you can pick your own name (Personal Team) to try it on your phone; that version stops opening after 7 days, which is fine for testing.
3. Plug in your iPhone with a cable, unlock it, and tap **Trust** if it asks.
   - The first time, iPhone asks you to turn on **Developer Mode**: Settings, Privacy & Security, Developer Mode, then restart.
4. At the top of Xcode, choose your iPhone as the destination and press the **Run** button (the triangle).
   - With a Personal Team, iPhone may say the developer isn't trusted: Settings, General, VPN & Device Management, tap your Apple ID, then Trust.

## After changing the web app

```
npm run sync
```
then press Run in Xcode again.

## What's here

| Path | What it is |
| --- | --- |
| `capacitor.config.json` | App name, bundle ID (com.jwee.mydaytender), launch screen color |
| `scripts/build-web.mjs` | Copies `site/app` into `www/`, bundles Supabase, points website links at mydaytender.com |
| `ios/App` | The Xcode project (icon, launch screen, iPhone-only, portrait) |
| `resources/` | The app icon source (1024 px) |

## Still to come

- Gentle evening reminder (optional, off by default)
- Face ID lock for Reflections
- Home Screen widget
- Share to My DayTender from Mail, Safari and Photos
- Calm offline screen
