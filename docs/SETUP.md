# How Daytender is wired

Claude changes code in GitHub → Netlify publishes `site/` to mydaytender.com → Spaceship points the domain there.
Planner data goes only between the browser and Supabase, never through GitHub.

| Service | Job | Key settings |
|---|---|---|
| Spaceship | Owns mydaytender.com | DNS: A `@` → `75.2.60.5`; CNAME `www` → `mydaytendercom.netlify.app` |
| GitHub | Code + history (`woohaa98/mydaytender`, private) | `main` = live. `site/` = everything online |
| Netlify | Publishes the site (project `mydaytendercom`) | Linked to this repo, base dir `site`, no build command. Form detection on (early list). Domains: mydaytender.com + www |
| Supabase | Sign-in + data (project `daytender`) | Table `docs` with RLS (`docs/supabase.sql`) + grants below. Auth URLs: Site URL `https://mydaytender.com`; redirects `https://mydaytender.com/app/`, `https://www.mydaytender.com/app/`. Sign-ups off until beta |

The Supabase URL and publishable key are in `site/app/index.html` (safe to be public). Never commit the secret key.

Grants (run in a fresh SQL query if the app says "Couldn't load (42501)"):

```sql
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.docs to authenticated;
notify pgrst, 'reload schema';
```

## Working rules
- Small fixes: push to `main`. Bigger changes: push a branch, share the Netlify deploy preview, merge only after Woohee approves.
- Code changes never touch user data, but suggest "Download my data" before big changes.

## Who can join (requests and approval)

Run `docs/access.sql` once in Supabase > SQL Editor. It adds an `access` list, approves everyone who already has an account, and makes planner data open only for approved people.

- The homepage "Ask to join" box adds an email to the list as pending.
- In the app, the owner (woohaa98@gmail.com) sees "People who asked to join" in Settings. Approve sends that person a sign-in link (needs the Resend email sender and "Allow new users to sign up" on).
- The app's own sign-in screen only sends links to existing accounts, so strangers can't get in by typing an email there.
- To change the owner email, edit it in `docs/access.sql` (rerun it) and `OWNER` in `site/app/index.html`.

## Getting ready for public sign-up and the App Store

1. **Run `docs/launch.sql`** in Supabase (SQL Editor, New query, paste, Run). It adds the sign-up switch and account deletion. Safe to run again.
2. **Put the code in the sign-in email.** In Supabase, open Authentication, then Emails, then the **Magic Link** template, and make sure it shows the code, for example:
   `Your My DayTender code is {{ .Token }}`. Keep the link too if you like; the code is what works inside the iPhone app. Do the same for the **Confirm signup** template.
3. **Allow new users to sign up** in Supabase under Authentication, then Sign In / Providers, then Email.
4. **Finish the email sender (Resend SMTP)** so codes come from hello@mydaytender.com and aren't held back by Supabase's small built-in email limit.
5. When you're ready, open Settings in the app and turn on **Anyone can create an account**. Turn it off any time to go back to approving people.
