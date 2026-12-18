# Campus Courier

Flutter app for Campus Delivery. Android test: run emulator, start campus_server/server/server.py with Python, then:
```powershell
flutter pub get
flutter run -d emulator-5554 --dart-define=API_URL=http://10.0.2.2:8765
```
The store uses Fake Store API for the catalog. Both apps use the same REST order server (local HTTP for classroom demo).
Provider manages state; native preferences persist JSON and theme before startup. The courier opens directions in an external Maps app and uses Android camera intent for delivery proof. iOS requires macOS/Xcode and its own API_URL.
No secure-storage or deep-link bonus claimed in this compatibility version.
