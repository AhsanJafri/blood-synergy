# Home and Chatbot subscription setup

The Flutter app now expects one auto-renewing subscription on each store with product ID `blood_synergy_monthly`. The intended US price is **$9.99 per month**. Eligible new subscribers receive **7 days free**, then the store charges the monthly price. The app uses the store's localized recurring price in its paywall.

## Store configuration

### App Store Connect

1. Complete the Paid Apps Agreement, tax, and banking setup for bundle ID `com.app.bloodSynergy`.
2. Create a subscription group and an auto-renewable subscription with product ID `blood_synergy_monthly`, duration **one month**, and US price **$9.99** (select the closest permitted Apple price point if $9.99 is unavailable).
3. Add a **one-week free trial** introductory offer for new subscribers in the intended territories. Set the appropriate localized prices and add review metadata.
4. Enable the In-App Purchase capability for the Runner target in Xcode and test with a Sandbox account or StoreKit configuration.

### Google Play Console

1. Complete the payments profile for application ID `com.app.blood_synergy`.
2. Create the subscription `blood_synergy_monthly` with an auto-renewing **monthly** base plan priced **$9.99 USD**.
3. Create and activate a new-customer acquisition offer on that base plan with a **7-day free trial** phase. The app selects that offer when Google Play reports it as available; otherwise it shows the regular monthly plan.
4. Activate the product and test through an internal testing track using a license tester.

Store products and introductory offers are configured in the store consoles, not by the Flutter package. The app cannot activate or change the trial or price on its own.

## Required backend contract

The app deliberately denies access when its subscription status cannot be verified. These authenticated API endpoints must be implemented on the existing backend at `BASE_URL` before releasing this branch:

| Endpoint | Request | Success response |
| --- | --- | --- |
| `GET customer/subscription/status` | Bearer auth | `{ "active": true or false, "expires_at": "ISO-8601 UTC timestamp" }` |
| `POST customer/subscription/verify` | Bearer auth; `{ "store": "apple" or "google", "product_id": "blood_synergy_monthly", "purchase_id": "...", "verification_data": "..." }` | Same active/expiry shape |

The backend must validate the Apple transaction or Google Play purchase token with the corresponding store, check the product and app identifiers, map the transaction to the signed-in user, persist expiry, and make repeated verification idempotent. It must update entitlement after renewals, cancellations, refunds, billing failures, and trial expiry using the stores' server notifications or an equivalent reconciliation process. Return `active: true` only while the entitlement remains valid. The chatbot service at `chatbot.php` must enforce the same backend entitlement; the Flutter gate alone cannot prevent direct web access.

Before shipping, update the published Terms and Privacy Policy for this paid service and test first purchase, trial eligibility, renewal, cancellation, restore, account switching, and store outages on both platforms. Until the backend endpoints and store products exist, the paywall cannot start a purchase.
