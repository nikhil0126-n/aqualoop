# AquaLoop

A Flutter (Android) water-delivery app with three roles — **customer**, **admin**
and **supplier** — backed by Firebase Authentication and Cloud Firestore.

Every screen reads and writes Firestore: accounts, roles, catalogue, cart,
checkout, orders, order status/notifications, suppliers, reports and settings.
Before a Firebase project is connected the app falls back to a local demo
catalogue so it still builds and the widget tests still pass.

## Run it now (demo mode)

```bash
flutter pub get
flutter run
```

`Firebase.initializeApp()` fails with the placeholder options, so the app shows
a small "Demo mode" banner on the splash screen. Screens and navigation work;
nothing is persisted to the cloud.

## Connect your own Firebase project (Android)

1. Install the FlutterFire CLI once:

   ```bash
   dart pub global activate flutterfire_cli
   ```

2. At the project root, run:

   ```bash
   flutterfire configure
   ```

   Select/create your Firebase project and pick **Android only**. This rewrites
   `lib/firebase_options.dart`, writes `android/app/google-services.json`, and
   registers the Android app (`com.example.aqualoop`) in Firebase.
   Nothing else in the Dart code needs to change. The Gradle build applies the
   Google Services plugin automatically once `google-services.json` exists.

3. In the Firebase console:

   - **Authentication → Sign-in method → Email/Password → Enable**.
   - **Firestore Database → Create database** (start in production mode; the
     rules below will be deployed next).

4. Deploy the included security rules (requires the `firebase` CLI):

   ```bash
   npm install -g firebase-tools
   firebase login
   firebase use --add          # select the same project
   firebase deploy --only firestore:rules
   ```

5. `flutter run` — the demo banner is gone and all data comes from Firestore.

### Create an admin account

The app intentionally cannot self-register admins. Create the account from the
**Authentication** console (or register a normal customer first), then open
**Firestore → users → `<that uid>`** and set:

```json
{ "role": "admin" }
```

Signing in on the admin login screen now works. On first load the admin also
seeds the five starter products into `products`.

### Create a supplier account

Suppliers self-register on **Supplier Login → New supplier? Create Account**.
Their `users/{uid}.role` becomes `supplier`. For the route/vehicle name to show
on the supplier dashboard, have an admin add a matching document in
`suppliers`:

```json
{
  "name": "Ravi Kumar",
  "route": "Bengaluru North Route",
  "phone": "+91 ...",
  "email": "supplier@aqualoops.in",
  "vehicle": "Bike",
  "userId": "<supplier auth uid>",
  "available": true
}
```

## Firestore layout

| Path | Contents |
| --- | --- |
| `users/{uid}` | name, email, phone, `role` (`customer`/`admin`/`supplier`), address, `blocked` |
| `users/{uid}/cart/{productId}` | signed-in customer's cart |
| `users/{uid}/notifications/{id}` | order status alerts |
| `products/{id}` | catalogue (admin CRUD) |
| `orders/{id}` | customer, items, total, address, status, supplier id |
| `suppliers/{id}` | supplier directory (admin CRUD) |
| `settings/app` | delivery charge, free-delivery minimum, support contact, notification switch |

Order status flow:

```
Placed → Accepted → Packed → Out for Delivery → Delivered
```

Suppliers advance the status from the order-details / delivery screens; each
change writes to Firestore and notifies the customer. Revenue and top-product
reports are aggregated from the `orders` collection.

## Verification

```bash
flutter analyze --no-pub
flutter test
```

Both are clean: no analyzer issues and 43 passing tests.

## Notes

- Android only; `minSdkVersion` is forced to 23 or higher (Firebase requirement).
- `google-services.json` is not committed; the Gradle plugin is applied only
  when the file exists, which keeps builds working before `flutterfire configure`.
- Client-side role checks are convenience only — `firestore.rules` is the real
  authorization boundary.
