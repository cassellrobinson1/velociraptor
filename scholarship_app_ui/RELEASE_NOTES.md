# Release notes template

Populate this file before each TestFlight submission. Copy the top section into
"What to Test" in App Store Connect.

## v0.1.0 (unreleased)

**Highlights**
- First working end-to-end build: sign up, complete profile, see matched scholarships.

**What to test**
- [ ] Sign up with email; complete onboarding.
- [ ] Try Sign in with Apple on a device signed into iCloud.
- [ ] From Discover, open a scholarship card; tap Apply; verify the URL opens in Safari.
- [ ] Toggle Favorite from the detail sheet; open Favorites tab.
- [ ] Mark a scholarship as Submitted; verify the badge appears in Discover.
- [ ] Create, edit, and delete an essay.
- [ ] Update profile fields (state, GPA); confirm matches change.

**Known issues**
- Push notifications require enabling the Apple Push key + configuring the
  `send-push` Edge Function; not wired yet in this build.
- Weekly digest is scheduled server-side but only fires when the cron
  trigger is created in Supabase.

## Template for future entries

```
## v0.X.0 (YYYY-MM-DD)

**Highlights**
- ...

**What to test**
- [ ] ...

**Known issues**
- ...
```
