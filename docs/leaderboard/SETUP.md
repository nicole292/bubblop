# Turning on the leaderboards and the control page

The game already has the name screen, the Ranks screen and the weekly prizes.
To make them work for everyone, Bubblop needs a small free server. We use
**Supabase** (free plan; it needs no credit card).

**Done on December 22, 2026** (steps 1 to 4). Players get it with the first app
version made after that. The web test link stays without the server, because pages
there can't reach other sites: build it with `--dart-define=POP_BOARD_URL=`.

## 1. Make the project (5 minutes)

1. Go to https://supabase.com and sign up. Use the studio account
   (elishakov.studio@gmail.com), so the server belongs with the store accounts.
2. Press **New project**.
   - Name: `bubblop`
   - Database password: press **Generate**. You won't need it for the game,
     but save it somewhere safe.
   - Region: the one closest to most players (for example *Central EU*).
3. Wait about a minute while it sets up.

## 2. Make the control page's sign-in

Do this before step 3: step 3 gives the control page to this account.

1. Open **Authentication → Users**, press **Add user → Create new user**.
   - Email: `elishakov.studio@gmail.com` (exactly this one)
   - Password: a new, long one that is used nowhere else. Keep it to yourself;
     never send it to anyone, not even Claude.
   - Tick **Auto Confirm User**.
2. Open **Authentication → Sign In / Providers** and turn **off** "Allow new
   users to sign up". Players don't need accounts.

## 3. Add the leaderboard

1. In the project, open **SQL Editor** in the left menu, then press **New query**.
2. Open `docs/leaderboard/supabase.sql`, copy all of it, paste it in and
   press **Run**. It should say "Success. No rows returned".

## 4. Connect the game and the page

1. Open **Project Settings → API** (or **Connect**).
2. Copy the **Project URL** (it looks like `https://abcdxyz.supabase.co`).
3. Copy the **publishable** key (starts with `sb_publishable_`), or on older
   dashboards the **anon public** key. **Not** the *secret* / *service_role* key.
4. Send both to Claude, who puts them in `app/lib/online/board_config.dart` and
   `docs/studio/config.js`, and builds a new version.

The anon key is safe inside the app: with this setup it can only call the
leaderboard functions, never read or change the tables directly. **Never** put
the *service_role* key in the app.

## The control page

`docs/studio/` is the studio's own page. Once pushed it is at
https://nicole292.github.io/bubblop/studio/. Anyone can open the address, but
only the account from step 2 can sign in, with its password and a code from
your phone. The server checks this on every click. Until step 4 is done the
address shows "Locked"; opened from the folder on the computer, it shows a
practice version with made-up players.

**Sign in yourself as soon as it is connected.** The first sign-in shows a
square code to scan with an authenticator app (such as Google Authenticator),
and from then on only that phone can make the codes.

- **Overview**: how many people play, and reported names to check.
- **Players**: find a player; send a gift, change the name, hide or delete them.
- **Messages**: a message, a gift or "new version is ready" for one player, a
  group or everyone, now or planned for later; take it back. Players see it as a
  card on the home screen, and later in their Mailbox (the envelope). It is not
  a phone notification. For iPhones, the Update button needs the number from the
  App Store link in `app/lib/app_info.dart` (`appStoreId`) once the game is there.
- **Game**: double coins, shop sales, weekly prizes, bots, blocked words.
- **Security**: which devices are signed in, sign the others out, and a list of
  everything that was changed.

It can't change looks, sounds or levels: those are inside the app and need a
new version. It works only with app versions made after step 4.

- **Lost the phone**: delete the user in Supabase, add it again (step 2) and
  re-run `supabase.sql`. The next sign-in sets up the new phone.
- **Forgot the password**: Supabase → Authentication → Users → the account →
  **Send password recovery**, or delete the user, add it again and re-run
  `supabase.sql`.
- **"This account can't open the control page"**: the user was made after
  `supabase.sql` ran. Run `supabase.sql` again (it is safe to repeat).

## Looking after it

- **Reported names**: three reports hide a name from the boards until you check
  it on the control page.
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
