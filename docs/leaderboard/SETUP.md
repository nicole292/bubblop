# Turning on the leaderboards

The game already has the name screen, the Ranks screen and the weekly prizes.
To make them work for everyone, Bubblop needs a small free server. We use
**Supabase** (free plan; it needs no credit card).

Until this is done, players still pick a name, and Ranks says "Leaderboards are
coming soon".

## 1. Make the project (5 minutes)

1. Go to https://supabase.com and sign up. Use the studio account
   (elishakov.studio@gmail.com), so the server belongs with the store accounts.
2. Press **New project**.
   - Name: `bubblop`
   - Database password: press **Generate**. You won't need it for the game,
     but save it somewhere safe.
   - Region: the one closest to most players (for example *Central EU*).
3. Wait about a minute while it sets up.

## 2. Add the leaderboard

1. In the project, open **SQL Editor** in the left menu, then press **New query**.
2. Open `docs/leaderboard/supabase.sql`, copy all of it, paste it in and
   press **Run**. It should say "Success. No rows returned".

## 3. Connect the game

1. Open **Project Settings → API** (or **Connect**).
2. Copy the **Project URL** (it looks like `https://abcdxyz.supabase.co`).
3. Copy the **publishable** key (starts with `sb_publishable_`), or on older
   dashboards the **anon public** key. **Not** the *secret* / *service_role* key.
4. Send both to Claude, who puts them in `app/lib/online/board_config.dart`
   and builds a new version.

The anon key is safe inside the app: with this setup it can only call the
leaderboard functions, never read or change the tables directly. **Never** put
the *service_role* key in the app.

## Looking after it

- **Reported names**: three reports hide a name from the boards. To see them,
  open **Table Editor → players** and filter on `hidden = true`. If the name is
  fine, set `hidden` back to false. If it isn't, delete the row.
- **Blocked words**: add one in the SQL Editor:
  `insert into public.banned_words values ('word');`
- **Pausing**: free projects pause after a week with no players at all. Press
  **Restore** on the dashboard if that happens.

## Before releasing a version with leaderboards

- The privacy policy (`docs/store/privacy-policy.md` and `docs/privacy.html`)
  already describes the name and scores.
- **Google Play → App content → Data safety**: add *App activity → Other user-generated
  content* (the name) and *App info and performance → none*. Data is
  encrypted in transit and users can delete it ("Delete my name").
- **App Store Connect → App Privacy**: add *User Content → Other User Content*
  (the player name) and *Gameplay Content*, linked to the user, not used for tracking.
- Apple asks apps with user names to filter them, let players report others and
  remove their own: the game does all three.
