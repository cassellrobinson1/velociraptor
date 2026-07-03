# TestFlight beta setup

Follow this once. Repeat only when you rotate keys.

## Prerequisites
- Enrolled Apple Developer account ($99/yr).
- App Store Connect access.
- Bundle identifier `Personal.ScholarshipApp` registered under your team.

## 1. App Store Connect
1. In [App Store Connect](https://appstoreconnect.apple.com/), create a new **App**:
   - Platform: iOS
   - Name: Scholarship App
   - Primary language: English (U.S.)
   - Bundle ID: `Personal.ScholarshipApp` (must match the Xcode target)
   - SKU: `scholarship-app-ios`
2. Under **App Information**, set the App Category (Education > Reference).
3. Under **Pricing and Availability**, set Free.
4. Under **App Privacy**, complete the questionnaire (see `docs/APP_STORE_CHECKLIST.md`).

## 2. Xcode signing
1. Open `scholarship_app_ui/ScholarshipApp/ScholarshipApp.xcodeproj`.
2. Select the ScholarshipApp target > **Signing & Capabilities**.
3. Team: your Apple Developer team.
4. Under Capabilities you should see:
   - **Sign in with Apple**
   - **Push Notifications**
   - Add **Background Modes** with "Remote notifications" if you plan to use silent pushes.

## 3. APNs auth key
1. In the Apple Developer portal, create an APNs Auth Key (.p8). Note the Key ID and your Team ID.
2. Store the `.p8` contents in a password manager.
3. Generate a shared secret that gates the privileged functions, and push it
   along with the APNs values into Supabase:
   ```bash
   CRON_SECRET="$(openssl rand -hex 32)"   # save this; the cron trigger needs it
   supabase secrets set \
     CRON_SECRET="$CRON_SECRET" \
     APNS_TEAM_ID=... \
     APNS_KEY_ID=... \
     APNS_BUNDLE_ID=Personal.ScholarshipApp \
     APNS_ENVIRONMENT=sandbox \
     APNS_PRIVATE_KEY_PEM="$(cat AuthKey_XXXX.p8)"
   ```
4. Deploy the Edge Functions. We pass `--no-verify-jwt` so the scheduler can
   call them without a user JWT; the functions themselves reject any request
   that does not present the `CRON_SECRET` (see `supabase/functions/_shared/auth.ts`),
   so they are NOT publicly invokable.
   ```bash
   supabase functions deploy send-push --no-verify-jwt
   supabase functions deploy enqueue-reminders --no-verify-jwt
   ```
5. In the Supabase dashboard, add cron triggers. Each trigger MUST send the
   secret as a header: `Authorization: Bearer <CRON_SECRET>`.
   - `send-push` every 5 minutes
   - `enqueue-reminders` daily at 08:00 UTC

   If you use `pg_cron` + `pg_net` instead of the dashboard scheduler, include
   the same header in the `net.http_post(...)` call.

## 4. First TestFlight build
1. Xcode > Product > Archive.
2. In the Organizer that opens, click **Distribute App > App Store Connect > Upload**.
3. Wait for the build to finish processing (5-15 min).
4. In App Store Connect > TestFlight, add internal testers, paste the contents
   of `scholarship_app_ui/RELEASE_NOTES.md` into "What to Test", and enable
   the build.

## 5. External testing (once internal passes)
- Create an external test group.
- Add up to 10,000 testers via email or a public link.
- External builds require a short Apple review (usually < 24 hours).
