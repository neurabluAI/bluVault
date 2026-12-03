# Play Console — answers for the forms

Everything under *Main store listing* (texts, icon, feature graphic, phone and
tablet screenshots in en/de/es) and the first release (1.0.0 build 3, internal
testing, draft) were set up through the API. The forms below can only be filled
in by hand in the Play Console.

## Policy → App content

| Form | Answer |
|---|---|
| Privacy policy | `https://neurablu.ai/en/products/bluvault/privacy/` |
| App access | All functionality is available without special access (no login). |
| Ads | No, the app doesn't contain ads. |
| Content rating | Category **All other app types**. Every question **No** (violence, sexuality, language, controlled substances, gambling, user-to-user sharing/communication, location sharing, digital purchases). Expected: PEGI 3 / USK 0 / Everyone. |
| Target audience | **18 and over** (simplest: no Families policy requirements). |
| Data safety | Does the app collect or share any of the required user data types? **No.** Everything is stored encrypted on the device; the network drive only transfers files to the user's own computer on the local network, at their request, which isn't "collection". No account, so no deletion request needed. |
| Government apps | No |
| Financial features | My app doesn't provide any financial features |
| Health | No health features |
| News | Not a news app |
| Permissions | Nothing to declare (only INTERNET, network state, biometrics, wake lock). |

## Grow → Store presence → Store settings

- App category: **Productivity** (alternative: Tools)
- Tags: Productivity, Security/Privacy, Notes, Photos — whatever the picker offers
- Contact email (shown publicly, required): e.g. a support address at neurablu.ai
- Website: `https://neurablu.ai/en/products/bluvault/`

## Monetize → App pricing

- Needs a payments profile (merchant account) first.
- **Paid, €4.99** — base country Spain, other countries converted automatically.
  Once paid, a Play app can never become free.

## Testing → Internal testing

1. Testers tab: create an email list with the testers' Google accounts.
2. Releases: open the draft **1.0.0 (3)** → *Next* → *Save and publish*.
3. Testers get an opt-in link; the app arrives via the Play Store (signed by
   Google — uninstall any directly installed APK first, which deletes its vault).

## Production

After the internal test: *Production → Create new release → Add from library
(build 3)* → countries → *Send for review*. The first review usually takes a
few days.
