# App Store submission checklist

Walk this before submitting to review to avoid the most common rejections.

## Required assets

- [ ] App icon: 1024x1024 PNG (already committed to `Assets.xcassets/AppIcon.appiconset`).
- [ ] Screenshots for each supported device class Apple currently requires:
  - iPhone 6.7" (portrait): 1290x2796 or 1284x2778
  - iPhone 6.5" (portrait): 1242x2688 or 1284x2778
  - iPad 12.9" (portrait): 2048x2732 (only if you ship iPad)
- [ ] App preview video (optional but recommended)
- [ ] Marketing text (30 chars): "Scholarships tailored to you"
- [ ] Promotional text (170 chars): swap freely between reviews.
- [ ] Description (4000 chars max): pitch, feature list, disclaimers.
- [ ] Keywords (100 chars, comma separated): `scholarship,college,financial aid,student,grants,tuition`
- [ ] Support URL: https://YOURDOMAIN/support
- [ ] Marketing URL: optional
- [ ] Privacy policy URL: hosted copy of `docs/legal/PRIVACY_POLICY.md`

## App Privacy questionnaire

Answer these in App Store Connect > App Privacy:

| Data type | Collected? | Linked to identity? | Tracking? |
|---|---|---|---|
| Contact info: email | Yes | Yes | No |
| Sensitive info: none | No | - | - |
| User content: essays | Yes | Yes | No |
| Identifiers: user ID | Yes | Yes | No |
| Diagnostics: crash data, performance data | Yes | No | No |
| Usage data: product interaction | Yes | No | No |
| Location: coarse (state) | Yes (if provided) | Yes | No |

## Guideline landmines to pre-check

- **1.2 User-generated content.** Confirm `docs/legal/MODERATION.md` reflects
  what the app actually does, and that the app has a Report and Block flow
  (Report flow is TODO for beta; Block is not applicable since essays are
  private).
- **1.4 Physical harm.** N/A.
- **2.1 App completeness.** Every button navigates somewhere real; no
  "Coming soon" screens shipped.
- **3.1.1 In-app purchase.** The app is free with no IAP.
- **4.0 Design.** iPad and iPhone layouts work.
- **5.1.1 Data collection.** Onboarding does NOT require sensitive fields
  (ethnicity, income) — user can skip them. Verified: all onboarding fields
  are optional.
- **5.1.1(v) Account deletion.** Verified: Profile tab exposes "Delete
  account" which calls `AuthRepository.deleteAccount()`.

## Pre-submission smoke test

- [ ] Fresh install on real device (not simulator).
- [ ] Sign up, complete onboarding, sign out, sign in again, delete account.
- [ ] All four tabs load with zero and non-zero data.
- [ ] Deep link handling: tap `scholarshipapp://scholarship/<uuid>` and confirm the detail sheet opens.
- [ ] Reject notifications, then accept; verify token propagates to `device_tokens`.
- [ ] Airplane mode: no crashes, clear error messages.
- [ ] Voice-Over: cards and buttons have accessible labels.
- [ ] Dark mode: all screens legible.

## Rollout plan

1. Internal TestFlight build (yourself + 1-2 friends).
2. External TestFlight (up to 10,000 testers) — requires Apple review pass.
3. App Store Connect > Submit for Review with a screenshot walkthrough
   video showing sign-up, matching, and account deletion (helps reviewers).
4. Set phased release ON.
