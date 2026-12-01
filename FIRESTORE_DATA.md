# AquaLoop — Firestore Data Report

Project: `aqualoop-820ad` · Database: `(default)` · Fetched: 2026-11-23

## 1. `users` — 3 documents

| uid | name | email | phone | role | address | blocked | createdAt |
|---|---|---|---|---|---|---|---|
| bNjs9S9UfEQ3sblbAMmYjWOnTA52 | Mitesh | miteshkava04@gmail.com | 6354470815 | **admin** | 12, Scheme No. 78, Vijay Nagar, Indore, MP 452010 | false | 2026-11-23T17:38:40Z |
| rHH1IdzMXweqN3d8lmUuOmRwT3J3 | Ravi Kumar | supplier@aqualoop.test | 9812345678 | supplier | Warehouse 4, Indore, MP | false | 2026-11-23T18:00:00Z |
| tPVpktf3xlPvBKYn3P8wAe6FQWT2 | Demo Customer | customer@aqualoop.test | 9876543210 | customer | 42, MG Road, Indore, MP 452001 | false | 2026-11-23T18:00:00Z |

## 2. `products` — 5 documents

| docId | id | name | category | price (₹) | stock | rating | description |
|---|---:|---|---|---:|---:|---:|---|
| p1 | 1 | 20L Mineral Water | 20L | 30 | 100 | 4.8 | Pure mineral water for your daily needs. |
| p2 | 2 | 1L Water Bottle | 1L | 20 | 150 | 4.7 | Fresh drinking water in a convenient bottle. |
| p3 | 3 | 500ml Water Bottle | 500ml | 10 | 200 | 4.6 | Fresh and pure drinking water. |
| p4 | 4 | 20L Premium Water | 20L | 40 | 80 | 4.9 | Premium quality drinking water. |
| p5 | 5 | 5L Water Can | 5L | 25 | 120 | 4.5 | Handy can for homes and offices. |

## 3. `orders` — 3 documents

| docId | id | date (UTC) | customer | status | payment | total (₹) | supplier | address | delivery note |
|---|---|---|---|---|---|---:|---|---|---|
| AQ1001 | #AQ1001 | 2026-11-23 10:30 | Demo Customer | Delivered | UPI / QR Code | 60 | s1 | 42, MG Road, Indore, MP 452001 | Leave at the door |
| AQ1002 | #AQ1002 | 2026-11-23 14:15 | Demo Customer | Out for Delivery | Cash on Delivery | 50 | s1 | 42, MG Road, Indore, MP 452001 | — |
| AQ1003 | #AQ1003 | 2026-11-23 16:45 | Demo Customer | Placed | Credit & Debit Cards | 45 | s2 | 42, MG Road, Indore, MP 452001 | Call on arrival |

### Order items

| order | product | qty | unit price (₹) | line total (₹) |
|---|---|---:|---:|---:|
| #AQ1001 | 20L Mineral Water | 1 | 30 | 30 |
| #AQ1001 | 1L Water Bottle | 1 | 20 | 20 |
| #AQ1002 | 20L Premium Water | 1 | 40 | 40 |
| #AQ1003 | 500ml Water Bottle | 1 | 10 | 10 |
| #AQ1003 | 5L Water Can | 1 | 25 | 25 |

**Revenue from seeded orders: ₹155 · Units: 5**

## 4. `suppliers` — 4 documents

| docId | name | email | phone | route | vehicle | available | linked userId | earnings |
|---|---|---|---|---|---|---|---|---:|
| s1 | Ravi Kumar | supplier@aqualoop.test | 9812345678 | Vijay Nagar - Scheme 78 | Bike - MP09 AB 1234 | yes | rHH1IdzMXweqN3d8lmUuOmRwT3J3 | 0 |
| s2 | Sunil Sharma | sunil@aqualoop.test | 9823456789 | MG Road - Palasia | Van - MP09 CD 5678 | yes | — | 0 |
| s3 | Anil Verma | anil@aqualoop.test | 9834567890 | Bhawarkua - Ring Road | Bike - MP09 EF 9012 | no | — | 0 |
| yATeYkDvVbuviMVMBnFA | jainik | jjadav@gmail.com | 9316071717 | rajkot | Van | yes | — | 0 |

## 5. `settings/app` — 1 document

| key | value |
|---|---|
| appName | AquaLoop |
| currency | ₹ |
| deliveryCharge | 10 |
| freeDeliveryAbove | 299 |
| supportEmail | support@aqualoops.in |
| supportPhone | +91 98765 43210 |
| storeAddress | 12, Scheme No. 78, Vijay Nagar, Indore, MP 452010 |
| paymentMethods | Cash on Delivery |
| maintenanceMode | false |
| notificationsEnabled | true |

## 6. `users/{uid}/cart` — 1 item (customer)

| uid | docId | product | qty | unit price (₹) |
|---|---|---|---:|---:|
| tPVpktf3xlPvBKYn3P8wAe6FQWT2 | p2 | 1L Water Bottle | 2 | 20 |

## 7. `users/{uid}/notifications` — 2 items (customer)

| uid | docId | title | body | read | createdAt |
|---|---|---|---|---|---|
| tPVpktf3xlPvBKYn3P8wAe6FQWT2 | n1 | Order #AQ1001 Delivered | Your order #AQ1001 has been delivered. | false | 2026-11-23T12:00Z |
| tPVpktf3xlPvBKYn3P8wAe6FQWT2 | n2 | Order #AQ1002 Out for Delivery | Your order #AQ1002 is out for delivery. | false | 2026-11-23T15:00Z |

## 8. `accountEmails` — 3 documents

Public email index checked by Forgot Password before an OTP is generated.

| docId | email | uid | role |
|---|---|---|---|
| customer@aqualoop.test | customer@aqualoop.test | tPVpktf3xlPvBKYn3P8wAe6FQWT2 | customer |
| miteshkava04@gmail.com | miteshkava04@gmail.com | bNjs9S9UfEQ3sblbAMmYjWOnTA52 | admin |
| supplier@aqualoop.test | supplier@aqualoop.test | rHH1IdzMXweqN3d8lmUuOmRwT3J3 | supplier |

## 9. `userSecrets` — 2 documents

Current passwords used by the OTP reset flow to sign in silently. Values are
intentionally not reproduced in this report.

| docId | email | password |
|---|---|---|
| customer@aqualoop.test | customer@aqualoop.test | stored |
| supplier@aqualoop.test | supplier@aqualoop.test | stored |

## 10. `passwordResets` — 2 documents

Only a SHA-256 digest of the OTP is stored (`codeHash`), never the plain code.

| docId | email | used |
|---|---|---|
| miteshkava04@gmail.com | miteshkava04@gmail.com | false |
| mkava056@rku.ac.in | mkava056@rku.ac.in | false |

---

## Collection summary

| Collection | Documents |
|---|---:|
| users | 3 |
| products | 5 |
| orders | 3 |
| suppliers | 4 |
| settings | 1 |
| users/{uid}/cart | 1 |
| users/{uid}/notifications | 2 |
| accountEmails | 3 |
| userSecrets | 2 |
| passwordResets | 2 |
| **Total** | **26** |
