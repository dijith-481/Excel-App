# Excel 2026 — Deep Links & Event/Team QR Handoff

This guide is for the **web & release teams** to enable scanning Excel 2026 event and team-invite QR codes so they open:
- **Directly inside the Android app** when installed (no chooser popup).
- **On `excelmec.org`** in the browser when the app is not installed.

---

## 1. QR URL Format

The app generates these canonical URLs:

| Purpose | URL Format |
|---|---|
| Event detail page | `https://excelmec.org/events/<eventId>` |
| Team invite / join | `https://excelmec.org/events/<eventId>?teamCode=<teamId>` |

---

## 2. Host `/.well-known/assetlinks.json` on `excelmec.org`

Serve the JSON below at:

```
https://excelmec.org/.well-known/assetlinks.json
```

**Hosting requirements:**
- HTTP status **`200 OK`**
- **`Content-Type: application/json`**
- **No redirects** (must respond directly at that URL, not `301`/`302`)
- Publicly accessible over HTTPS (no auth)

```json
[
  {
    "relation": ["delegate_permission/common.handle_all_urls"],
    "target": {
      "namespace": "android_app",
      "package_name": "com.excelmec.app",
      "sha256_cert_fingerprints": [
        "02:9C:0E:92:47:E8:5B:C7:2F:2C:AC:68:70:C5:5F:A6:9D:34:D2:13:40:12:16:5B:F4:A3:24:DF:9E:41:A4:88",
        "REPLACE_WITH_RELEASE_OR_PLAY_APP_SIGNING_SHA256"
      ]
    }
  }
]
```

> **Production note:**
> The first fingerprint above is the **debug keystore** SHA-256 (for local testing).
> Before production launch, **add the release keystore SHA-256** (and if distributing on Google Play with Play App Signing, copy the **App signing key certificate SHA-256** from *Play Console → Setup → App integrity*). Both debug and release fingerprints can live in the same array.

---

## 3. Required Web Route

Handle this route on `excelmec.org`:

- **`GET /events/:eventId`**
  - Optional query parameter: **`teamCode`** (integer team ID).
  - If `teamCode` is present:
    1. Load the event details for `:eventId`.
    2. Pre-open / pre-fill the **Join Team** modal with `teamCode`.
    3. If the user is not signed in, prompt sign-in and preserve `teamCode` after redirect.

---

## 4. Required Backend Endpoints

All authenticated calls send:

```http
Authorization: Bearer <excel_accounts_access_token>
Content-Type: application/json
```

| Action | Method & Endpoint | Request Body | Notes |
|---|---|---|---|
| Fetch event details | `GET /api/events/:eventId` | — | Include `Authorization` header to receive the user's `registration` status. |
| Fetch team details | `GET /api/Team/:teamId` | — | Returns team `name`, `id` (team code), and `members`. |
| Create team | `POST /api/Team` | `{ "name": "<teamName>", "eventId": <int> }` | Returns created team object with `id`. |
| Register / join team | `POST /api/registration` | `{ "eventId": <int>, "teamId": <int> }` | Omit `teamId` for solo events. Returns `422` if registration is closed or team code is invalid. |
| Switch team | `PUT /api/registration/team` | `{ "eventId": <int>, "teamId": <int> }` | Used when already registered and changing teams. |
| Event results / winners | `GET /api/result/:eventId` | — | Used by Results podium card and winner notifications. |

---

## 5. Verification (Android)

After hosting `assetlinks.json`, test on a connected Android 12+ device:

```bash
# Force Android to re-verify domain links
adb shell pm verify-app-links --re-verify com.excelmec.app

# Check verification status (should show `verified` for excelmec.org)
adb shell pm get-app-links com.excelmec.app

# Simulate scanning a team invite link
adb shell am start -a android.intent.action.VIEW \
  -d "https://excelmec.org/events/34?teamCode=2246"
```

You can also validate the hosted file with Google's Statement List Tester:
https://digitalassetlinks.googleapis.com/v1/statements:list?source.web.site=https://excelmec.org&relation=delegate_permission/common.handle_all_urls

---

## 6. Optional — iOS Universal Links

If shipping on iOS later, host `https://excelmec.org/.well-known/apple-app-site-association` (no `.json` extension, `Content-Type: application/json`):

```json
{
  "applinks": {
    "apps": [],
    "details": [
      {
        "appID": "<APPLE_TEAM_ID>.com.excelmec.app",
        "paths": ["/events/*"]
      }
    ]
  }
}
```
