# Moderation policy

Scholarship App users write essays and notes. This document describes what we
allow, how we detect violations, and what happens when a violation occurs.
Apple requires a documented moderation policy for any app with
user-generated content (App Store Review Guideline 1.2).

## What we don't allow

- Illegal content (child sexual abuse material, threats of violence, doxxing,
  incitement, etc.).
- Harassing, hateful, or targeted-abuse content directed at any person or
  group based on protected characteristics.
- Spam, phishing, or malware links.
- Content that impersonates another person without permission.
- Sexually explicit content.

## Where moderation applies

- **Essays** (`essays.body`, `essays.prompt`, `essays.title`)
- **Notes** on user_scholarship_state (`user_scholarship_state.notes`)
- **Profile freeform fields** (`profiles.notes`)
- **File attachments** in the `attachments` and `essays` Supabase Storage buckets

Because essays are private to the user by default and are never shown to
other users, the moderation threshold is targeted at illegal content only.
If future features expose user-generated content publicly (e.g., shared
templates), moderation must expand.

## Detection

- **Automated pre-screening.** Content is scanned by a lightweight keyword
  filter on write. Matches raise a `moderation_flag` (added in
  `0005_moderation.sql`) which pauses visibility of the content for that
  user until reviewed.
- **User reporting.** A "Report a problem" flow surfaces in the Profile tab.
- **Attachment scanning.** Files uploaded to Supabase Storage should be
  scanned via a follow-up Edge Function (not implemented in MVP).

## Response

- Confirmed violations: content removed, user notified in-app.
- Repeat or severe violations: account suspended pending review.
- Illegal content: reported to appropriate authorities (e.g., NCMEC for CSAM).

## SLA

- Automated pre-screen: real-time on write.
- User reports: reviewed within 24 hours.
- Appeals: responded to within 7 days.

## Contact

Report content: `report@example.com`
Appeal a decision: `appeals@example.com`
