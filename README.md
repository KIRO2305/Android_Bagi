# Campus Courier
Android-focused Flutter app for the courier side of Campus Delivery. Companion app: Campus Store.

## Features
- Dispatch feed, order details, earnings/history; Navigator and pull-to-refresh.
- Provider shared state and active-order badge; debounced search.
- REST order status transitions, loading/error/retry and cached delivery JSON.
- Persistent dark theme via Android SharedPreferences through a MethodChannel.
- Camera intent for proof of delivery; external maps for directions.
- Demo addresses and fees only. No real payments or authentication.

## Run on Pixel 6
Terminal 1 (only one order server should be running):
```powershell
cd server
py server.py
```
Terminal 2, from project root:
```powershell
flutter pub get
flutter run --release -d emulator-5554 --dart-define=API_URL=http://10.0.2.2:8765
```
Set API_URL to a reachable HTTPS server if deploying beyond the emulator. The included order API runs locally; it is not yet a cloud deployment.

## Architecture
`lib/models` typed order JSON; `providers` centralized order/theme state; `screens` dispatch/details/earnings; `widgets` API feedback and delivery photo; `services` REST and native preferences. Android native bridge lives in MainActivity.java.

## Tests
```powershell
flutter analyze
flutter test
```
Automated preference test uses a mock native channel; real kill-and-restart must be checked on the emulator.

## Screenshots
Add actual emulator captures to `docs/screenshots/` after running the app. Do not substitute mockups for live screenshots.

## Defense checklist
Create an order in Store, refresh Courier, accept/start/finish, check active badge and earnings. Turn off server and retry, reconnect, toggle theme and force-stop/reopen. Open the model, API service, state provider and main.dart to explain the implementation.

## Development note
This repository starts from the existing compatibility version and includes AI-assisted improvements reviewed in progressive commits. No authorship or previous development dates are fabricated.
