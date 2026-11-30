# Bhabsa customer storefront

The customer app uses the sibling `ecom-api` for catalog, customer accounts, checkout and order history. The API owns stock, prices, discounts, tax and delivery checks.

Run the API, then start the customer storefront on Chrome:

```sh
flutter run -d chrome --profile --web-port 4200 --dart-define=API_BASE_URL=http://localhost:3000/
```

Use the profile command above to check scrolling performance. Remove `--profile` when you need debug mode and hot reload. Web rendering uses the GPU when available. To troubleshoot a device with a WebGL problem, open `http://localhost:4200/?softwareRendering=1#/home`.

Development defaults to port 3000 on localhost, or `10.0.2.2` on the Android emulator. For physical devices and production builds set `API_BASE_URL` to the reachable HTTPS API URL. The web host and API should both use HTTPS in production.

- Customers can sign up with email and phone, sign in with a password, and request a password reset if the API's email delivery is configured.
- Catalog, banners, offers, wishlist, addresses, cart, orders, returns, and support tickets come from the API. Reward points and referral codes come from the customer profile.
- Checkout quotes the signed-in account's cart and creates a cash-on-delivery order with the current quote. Online payment collection requires a configured gateway.
- Search uses `POST /products/search`. The API returns paginated products and filter options for the matching category tree or product. The filter panel uses catalog-defined public attributes.
- The original Flutter screens and navigation are used for shopping and checkout.

```sh
flutter test
flutter build web --dart-define=API_BASE_URL=https://your-api-host/
```

## Customer services

- Set `API_BASE_URL` in the Flutter build to the deployed API URL.
- Online checkout appears when the API has `RAZORPAY_KEY_ID` and
  `RAZORPAY_KEY_SECRET`. Keep both keys on the server. After paying, customers
  return to the order and tap **Verify payment**. Refund status displays the
  reference recorded by an admin after the refund is processed.
- Enable Google authentication and Cloud Messaging in the same Firebase
  project. The API uses `FIREBASE_PROJECT_ID` and Application Default
  Credentials. Use Firebase's native configuration for Android and iOS,
  including APNs for iOS push. For web, set the build defines
  `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_PROJECT_ID`,
  `FIREBASE_MESSAGING_SENDER_ID`, and `FIREBASE_AUTH_DOMAIN`. Set
  `FIREBASE_WEB_VAPID_KEY` for browser push and host the app over HTTPS.
- Publish separate content at the API's `/store/information/terms` and
  `/store/information/privacy` endpoints with an admin account. The app
  displays the published record.
- Set the API's `REFERRAL_POINTS_PER_CUSTOMER` to enable referral points.
  A referral qualifies after the referred customer receives an order.
  Set the Flutter build define `STOREFRONT_URL` to include a signup link
  when a customer shares a referral code.

### Home alerts

Customers read `GET /store/home-alerts`. Admins publish both alert settings
with `PUT /store/home-alerts` and a bearer token. An omitted or disabled
alert is hidden. Update links must be HTTPS and are selected by platform.

```json
{
  "emergency": {
    "enabled": true,
    "title": "Delivery notice",
    "message": "Deliveries are paused in selected areas.",
    "actionLabel": "Understood"
  },
  "update": {
    "enabled": true,
    "title": "App update",
    "message": "A new storefront version is available.",
    "latestVersion": "2.0.0",
    "minimumVersion": "1.0.0",
    "androidUrl": "https://example.com/android",
    "iosUrl": "https://example.com/ios",
    "webUrl": "https://example.com/"
  }
}
```

### Returns

Order Details loads available items, reasons, pickup addresses, dates and
time slots from `GET /returns/options/:orderId`. New requests submit one
order line with one or more reasons and pickup preferences. Dates and
slots use India Standard Time. Staff confirm the pickup day and slot when
approving a request.

When evidence is requested, the customer can upload JPG, PNG, WebP or MP4
files of up to 20 MB each, with up to three files per request. The customer
then submits the evidence for review. The API checks account ownership
when uploading or downloading files.

Sellers review and track their own returns. Admins and superadmins can
record a completed external refund with its reference after receiving the
item. Pickup and receipt statuses are recorded by staff.

### After return approval

1. Staff arrange pickup with the courier and record its name and tracking
   number in **Returns → Record courier pickup**. Staff mark the item picked
   up and then received.
2. The customer chooses refund or replacement when creating the request.
   Receipt activates the current preference. A replacement creates a
   zero-charge order only when stock can be allocated. The customer or staff
   can update the preference until refund processing or replacement dispatch. The seller dispatches and confirms its delivery from
   the original return, updating the linked order in the same transaction.
3. For a verified Razorpay payment, **Start refund processing** initiates an
   idempotent normal refund of the returned item amount. Staff or the customer
   can refresh Razorpay status on the return. Offline refunds are processed
   externally and recorded by an admin with their completed refund reference.
   The estimated window is 5–7 working days from the start of processing.
