# Tamkeen CRM — mobile

The Flutter client for the same API the web app uses. Android and iOS.

Developed inside this monorepo beside `server/` and `client/`, and published
to its own repository (`mobile-crm`) by `scripts/push.sh`, exactly the way the
other two are. A change that spans the API and the app is one commit.

## What it talks to

Nothing of its own. The app is a second face on the existing backend — the
same `/api` endpoints, the same JWT session, the same Socket.io stream. There
is no mobile-only service and no second database.

| | |
|---|---|
| Production API | `https://server-crm-production-091cc2fa.up.railway.app` |
| Web client | `https://www.tamkentrainingcrm.com` |

## Toolchain

The versions this was built and verified against:

```
Flutter 3.50.1 (stable) · Dart 3.14.0
JDK 17 · Android SDK 36 · build-tools 36.0.0
```

On the machine this was set up on, `/d/dev/env.sh` exports `JAVA_HOME`,
`ANDROID_HOME` and the Flutter path. Shell state does not survive between
commands, so every build sources it first:

```bash
source /d/dev/env.sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

The Flutter SDK was installed as a shallow clone (`git clone --depth 1`),
which costs 226 MB instead of roughly 1.3 GB and loses only the commit
history of the SDK itself.

## Translations are not written here

`assets/i18n/*.json` are copies of `client/src/i18n/*.json` — the very files
the website ships. The two products have to say the same thing in the same
words: a status called "متابعة لاحقة" on the site cannot read "متابعة" in the
app, or the team ends up with two vocabularies for one pipeline.

After any wording change on the web:

```bash
tool/sync_i18n.sh
```

## Arabic

Direction is decided once, at the root, not per screen — the same decision the
web app makes by setting `dir` on `<html>`. Layout uses logical edges
(`start`/`end`), never `left`/`right`, so nothing needs mirroring by hand.

The Cairo face is the variable build: one file carrying every weight as an
axis. Weights are selected with `FontVariation('wght', …)` rather than by
shipping a file per weight, because synthetic bolding thickens Arabic joins
until short words turn into blots at body size.

## iOS

The iOS project is configured here, but **iOS cannot be built on Windows** —
Apple's toolchain only runs on macOS. Building the IPA needs either a Mac or a
cloud macOS runner. The Android build has no such constraint.

## Layout

```
lib/
  core/
    theme/     brand colours and typography, mirroring tailwind.config.js
  main.dart
assets/
  i18n/        copied from the web app, never edited here
  images/      logo, shared with the web app
  fonts/       Cairo variable
tool/
  sync_i18n.sh
```
