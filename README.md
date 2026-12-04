# FeeSaathi

Fees & membership manager for tuition classes, gyms, PGs and academies.
Tracks who owes what, sends WhatsApp reminders with the owner's UPI ID, sends receipts, and shows monthly collection.
Works fully offline. Data stays on the phone (with backup/restore).

## What's inside

| Feature | Free | Pro |
|---|---|---|
| Members, plans (monthly / quarterly / half-yearly / yearly) | up to 25 active | unlimited |
| Automatic dues (missed months add up, partial payments, advance) | ✓ | ✓ |
| WhatsApp reminder (Hinglish / English / Marathi) with UPI ID | ✓ | ✓ |
| Receipts on WhatsApp, payment history, undo | ✓ | ✓ |
| Dashboard: this month collected / pending / overdue, 6-month chart | ✓ | ✓ |
| Hindi / English app language | ✓ | ✓ |
| Backup & restore (JSON file via WhatsApp/Drive) | ✓ | ✓ |
| Remind all overdue in one go | – | ✓ |
| Export members & payments to Excel (CSV) | – | ✓ |

Pro is unlocked with an activation code that you sell (see "Selling Pro").

## Project layout

```
lib/
  main.dart                 app start
  core/config.dart          <-- YOUR settings: WhatsApp no., UPI, prices, privacy URL, secret
  core/store.dart           all data + fee logic + Pro check
  core/messages.dart        reminder / receipt / report texts
  core/i18n.dart            English + Hindi strings
  screens/                  dashboard, members, member detail, payments, settings, pro, onboarding
tools/keygen.py             makes Pro activation codes
tools/patch_android.py      CI helper (app name, WhatsApp/tel intents, release signing)
.github/workflows/build.yml builds APK + AAB on every push
store/                      Play Store icon, feature graphic, listing text
docs/privacy.html           privacy policy (host with GitHub Pages)
LAUNCH.md                   go-to-market plan
```

## Step 1 — Fill in your details

Edit `lib/core/config.dart`:
- `kSellerWhatsApp` — your number with 91, e.g. `919876543210`
- `kSellerUpi` — where customers pay for Pro
- `kPrivacyUrl` — after Step 4
- `kProSecret` — change to a new random value, and put the **same** value in `tools/keygen.py`

Keep the GitHub repository **private** (the secret is in the code).

## Step 2 — Build the APK (no Android Studio needed)

1. Create a private GitHub repo, upload this folder, push to `main`.
2. Open the **Actions** tab → "Build FeeSaathi" runs automatically (about 8–10 minutes).
3. When it's green, open the run → **Artifacts** → download `FeeSaathi-apk-N` → install the APK on your phone.

Without signing secrets the build uses a debug key — fine for testing and for giving the APK directly to shops.

## Step 3 — Signing key for Play Store (one time)

On any computer with Java (or in GitHub Codespaces):

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
base64 -w 0 upload-keystore.jks > keystore.txt
```

In GitHub → Settings → Secrets and variables → Actions → add:
`KEYSTORE_BASE64` (contents of keystore.txt), `KEYSTORE_PASSWORD`, `KEY_ALIAS` (= `upload`), `KEY_PASSWORD`.

**Back up `upload-keystore.jks` and the passwords somewhere safe** (Google Drive + pen drive). Never commit it.
Next push builds a signed `app-release.aab` (artifact `FeeSaathi-aab-N`) — this is what you upload to Play Console.

## Step 4 — Privacy policy URL

Repo → Settings → Pages → Source: `main` branch, folder `/docs`.
Your URL becomes `https://<username>.github.io/<repo>/privacy.html`. Put it in `config.dart` and in Play Console.
Edit the contact email in `docs/privacy.html` first.

## Step 5 — Play Store

1. Google Play Console account (one-time US$25). Individual accounts must run a **closed test with at least 12 testers for 14 days** before production — start this early (shop owners you're pitching are perfect testers).
2. Create app → upload the AAB → fill listing from `store/listing.md`, icon `store/icon-512.png`, feature graphic `store/feature-graphic-1024x500.png`, 4–8 phone screenshots (take them from the app with sample data).
3. Data safety form: app collects no data off the device; no data shared; no account.
4. Content rating questionnaire → "Utility / productivity", no ads.

## Selling Pro

1. Customer opens Settings → FeeSaathi Pro, sees their **Shop ID** (e.g. `FSAB12CD`), pays you by UPI, sends Shop ID on WhatsApp.
2. You run: `python3 tools/keygen.py FSAB12CD 1` (1 month), `12` (1 year) or `life`.
3. Send them the printed message. They paste the code → Pro is on.

Codes are tied to the Shop ID and expire at the end of the named month. A shop that restores a backup on a new phone keeps its Shop ID and code.

## Updating the app

Bump `version:` in `pubspec.yaml` (e.g. `1.0.1+2`) — the build number is also set automatically from the GitHub run number. Push → download the new AAB → upload in Play Console.

## Next features worth building (once you have paying shops)

- Cloud sync (Firebase) so owner + staff share one register — makes a higher price tier possible.
- Automatic SMS/WhatsApp reminders via WhatsApp Business API (paid per message — charge for it).
- Attendance marking per batch.
- Google Play Billing instead of manual codes when sales grow.
