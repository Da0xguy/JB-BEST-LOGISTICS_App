# JB & Best Logistics app

Flutter app for Android and iOS. It uses the same API, accounts and rules as
[jb-bestlogistics.com](https://www.jb-bestlogistics.com/).

## What it does

| Who | What they can do |
| --- | --- |
| Guest | Track a package, schedule a Georgia pickup, book a store visit |
| Customer | All of that, plus shipments, appointments, mailbox, payment status, profile and notifications |
| Rider | Go online, answer pickup offers, move jobs from pickup to delivery |
| Warehouse | Find shipments, receive and dispatch by QR code, see visits, assign mailboxes |
| Admin | Overview, dispatch, shipments, team accounts |

The role comes from the account that signs in.

## Run it

```bash
flutter pub get

# Live API. Bookings made here are real.
flutter run

# Sample data, no network. Any email and password signs in;
# rider@, staff@ and admin@ open the team workspaces.
flutter run --dart-define=DEMO_MODE=true

# A server on this computer, from an Android emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api
```

To use real accounts in Chrome, go through the proxy in `web_dev_config.yaml`
(the live API only accepts browser requests from the website's address):

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8125/api
```

Sign-up and password reset codes are emailed by the server through Resend. Its
key lives in the Render service's environment and must never go in this app.

## Check it

```bash
flutter analyze
flutter test
```

`test/app_test.dart` runs the main flows and opens every screen on a small
phone, with large text and on a tablet.

## Where things are

- `lib/core` – store details, pickup hours, prices, services. Keep these in
  step with the website.
- `lib/services` – API client, sign-in, demo server
- `lib/widgets` – shared UI
- `lib/features` – one folder per area

## Before a store release

- Replace the placeholder application ID `com.example.jb_best_logistics_mobile`
  in `android/app/build.gradle*` and the iOS bundle ID. It can't change after
  the first release.
- Add a release signing key. Release builds are currently signed with the debug
  key.
- iOS builds need a Mac with Xcode.
