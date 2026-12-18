# Ntchito Plus: Flutter App

The mobile app for **Ntchito Plus**, a small-business ERP for Malawi (invoicing, payments, stock, customers).
It talks to the existing Go + PostgreSQL REST API. This file is the **source of truth** for the app.
Read it fully before writing any code. Update it when a decision changes.

**Look and feel:** the brand rules live in `DESIGN_SYSTEM.md` and are translated for Flutter in **section 13**. Every screen must follow them.

The API's own documentation is `guide.md` in the backend repo. This file repeats what the app needs.

---

## 1. Goals and non-goals

**Goals**
- A fast, simple app a shop owner or sales clerk can use on a mid-range Android phone with patchy internet.
- One screen = one job. Few taps to record a sale or a payment.
- Code that any developer can read, debug and extend without learning a framework.

**Non-goals (for now)**
- No offline mode or local database. The app needs a connection. It must fail gracefully and let the user retry.
- No features the API does not have yet (deliveries, journal entries, purchasing, HR). See section 11.
- No web or desktop targets. Android first, iOS second.

---

## 2. Tech stack

| Concern | Choice | Why |
|---|---|---|
| Framework | Flutter (stable), Dart 3 | |
| UI library | `material_ui` (import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`) | Flutter 3.50 deprecates the in-SDK Material; material_ui 1.0 has the same API |
| State | `flutter_riverpod` (plain providers and `AsyncNotifier`, **no code generation**) | Small, testable |
| Navigation | `go_router` | Redirects for login and organization guards |
| HTTP | `http` package behind our own small `ApiClient` | Easy to read and debug |
| Secure storage | `flutter_secure_storage` (token), `shared_preferences` (last organization id) | |
| Formatting | `intl` | Money, dates |
| IDs | `uuid` | Payment idempotency keys |
| Logo | `flutter_svg` | The logo must be the supplied SVG files, never retyped text |
| Font | Inter, **bundled** in `assets/fonts/` (no `google_fonts`) | Works offline, no download on a slow network |
| App icon | `flutter_launcher_icons` (dev dependency) | Step 9 |
| Models | Hand-written classes with `fromJson` / `toJson` | **No** `freezed`, **no** `json_serializable`, **no** `build_runner` |

Do not add other packages without a clear reason written in the step summary.

---

## 3. The backend contract

### 3.1 Base URL and headers

The base URL comes from a build flag: `--dart-define=API_BASE_URL=http://10.0.2.2:8090`

| Where the app runs | Base URL |
|---|---|
| Android emulator | `http://10.0.2.2:8090` |
| iOS simulator | `http://localhost:8090` |
| Real phone on the same Wi-Fi | `http://<your-computer-LAN-IP>:8090` |
| Production | `https://...` (HTTPS only) |

Android blocks plain `http://` by default. For development only, add `android:usesCleartextTraffic="true"` to the `<application>` tag in `AndroidManifest.xml`. Remove it for release.

Every request sends `Content-Type: application/json`. Then:

| Endpoint kind | Extra headers |
|---|---|
| Open (`/auth/signup`, `/auth/login`, `/health`) | none |
| User (`/me`, `/organizations`, `/auth/logout`) | `Authorization: Bearer <token>` |
| Organization (everything else) | `Authorization: Bearer <token>` **and** `X-Organization-ID: <uuid>` |

`ApiClient` adds the token and organization id automatically whenever it has them.

### 3.2 Login flow

1. `POST /auth/signup` `{email, password (8+ chars), full_name}` → the user. It does **not** log you in.
2. `POST /auth/login` `{email, password}` → `{token, expires_at, user}`. Tokens last 30 days. Save the token in secure storage.
3. `GET /me` → `{user, organizations: [{id, name, slug, base_currency, role}]}`.
4. If there are no organizations, `POST /organizations` `{name, slug, ...}` creates one (the user becomes its owner).
5. The user picks an organization. Save its id. Send it as `X-Organization-ID` from then on.
6. `POST /auth/logout` ends the token. Always clear local storage as well, even if the call fails.

### 3.3 Roles

| Role | Read | Write business data | Members and organization settings |
|---|:-:|:-:|:-:|
| `owner`, `admin` | yes | yes | yes |
| `staff` | yes | yes | no |
| `viewer` | yes | no | no |

The app **hides** buttons the role cannot use (`canWrite`, `canAdmin` helpers). The server still enforces the rules and answers 403.

### 3.4 Errors

Every error is `{"error": "message"}`. The message is written for humans. Show it as is.

| Status | Meaning | What the app does |
|---|---|---|
| 400 | Bad input or refers to something missing | Show the message on the form |
| 401 | Token missing, invalid or expired | Clear the session, go to login |
| 403 | Not a member, or role not allowed | Show the message |
| 404 | Not found in this organization | Show "not found", go back |
| 409 | Conflict: duplicate, still in use, not enough stock, wrong status | Show the message |
| 500 | Server bug | Show "Something went wrong on our side. Try again." |
| no response | Network problem or timeout | Show "Cannot reach the server" with a Retry button |

`DELETE` returns `204` with an **empty body**. Never call `jsonDecode` on an empty body.

### 3.5 Conventions that affect the app

- IDs are UUID strings.
- Dates are `"2026-12-31"`. Timestamps are RFC 3339 (`"2026-12-31T14:30:00Z"`); show them in local time.
- **Money, quantities and percentages are JSON numbers** (e.g. `50000.00`, `16.5`). Send numbers, not strings.
- **`POST` creates. `PUT` replaces the whole object.** A field left out of a `PUT` resets to its default or null. So an edit form must load the object, show all fields, and send all of them back.
- Unknown fields in a request are rejected with a 400. Only send fields listed in section 4.
- Lists take `?limit=` (default 50, max 200) and `?offset=`. Many take `?q=` for search.
- Lists return a plain JSON array.

### 3.6 Money rules (important)

1. **The app never calculates money.** No line totals, taxes, subtotals, balances or averages on the device. The server does all of it. After saving a draft invoice, show the totals the server returned.
2. Dart parses `50000.00` as `double`. That is fine for **displaying**, never for **arithmetic**. Use `Money.format(value, currency)`.
3. Quantities may have decimals (`2.5 kg`). Do not round them.
4. Comparing two numbers for a UI hint is fine (for example, is `quantity` below `reorder_level`).

---

## 4. Data models

Field names are exactly as the API sends them. `?` means the value can be `null`.
Write each model as a plain Dart class with `fromJson`. Add `toJson` (or a `toRequest()` map) only for models the app sends.

**User**: `id`, `email`, `full_name`, `phone?`

**MyOrganization** (inside `/me`): `id`, `name`, `slug`, `base_currency`, `role`

**Organization**: `id`, `name`, `slug`, `country`, `base_currency`, `tax_number?`, `phone?`, `email?`, `address?`, `fiscal_year_start_month` (int), `allow_negative_stock` (bool), `status`, `created_at`

**Member**: `user_id`, `email`, `full_name`, `role`, `status`

**Customer**: `id`, `code?`, `name`, `email?`, `phone?`, `address?`, `tax_number?`, `credit_limit` (number), `payment_terms_days` (int), `currency?`, `is_active`, `created_at`, `updated_at`

**Supplier**: same as Customer without `credit_limit`

**Category**: `id`, `parent_id?`, `name`

**TaxRate**: `id`, `name`, `rate` (percent, e.g. 16.5), `is_default`, `is_active`

**Warehouse**: `id`, `code`, `name`, `address?`, `is_default`, `is_active`

**Product**: `id`, `category_id?`, `tax_rate_id?`, `sku`, `barcode?`, `name`, `description?`, `unit`, `cost_price`, `sale_price`, `track_stock` (bool), `reorder_level`, `is_active`, `created_at`, `updated_at`

**StockLevel**: `product_id`, `sku`, `product_name`, `warehouse_id`, `warehouse_code`, `quantity`, `avg_cost`, `updated_at`

**StockMovement**: `id`, `product_id`, `warehouse_id`, `movement_type`, `quantity` (positive = in, negative = out), `unit_cost`, `reference_type?`, `reference_id?`, `note?`, `created_by?`, `created_at`

**Account** (read-only): `id`, `parent_id?`, `code`, `name`, `type`, `is_active`

**SalesInvoice** (list rows and detail): `id`, `customer_id`, `number?` (null until issued), `status`, `issue_date`, `due_date`, `currency`, `exchange_rate`, `tax_inclusive`, `subtotal`, `tax_total`, `total`, `amount_paid`, `amount_credited`, `balance_due`, `notes?`, `created_at`, `updated_at`
Statuses: `draft`, `issued`, `partially_paid`, `paid`, `void`.

**SalesInvoiceItem**: `id`, `product_id?`, `description`, `quantity`, `unit_price`, `discount_pct`, `tax_rate`, `line_net`, `line_tax`, `line_total`

**InvoiceDetail** = SalesInvoice fields **plus** `items: [SalesInvoiceItem]` (same level in the JSON).

**SalesPayment**: `id`, `customer_id`, `account_id`, `number`, `method`, `status`, `amount`, `currency`, `exchange_rate`, `paid_at`, `reference?`, `idempotency_key?`, `notes?`, `unallocated`, `created_at`

**PaymentDetail** = SalesPayment fields **plus** `allocations: [{sales_invoice_id, amount}]`.

Payment methods (value → label): `cash` Cash, `airtel_money` Airtel Money, `tnm_mpamba` TNM Mpamba, `card` Card, `bank_transfer` Bank transfer, `cheque` Cheque.

Invoice and payment **lists contain `customer_id` only, not the customer's name.** The app loads the customers list once, keeps it in a provider, and looks names up by id.

---

## 5. Endpoints the app uses

`W` = needs write role (owner, admin, staff). `A` = needs admin role (owner, admin).

**Open and user**

| Call | Purpose |
|---|---|
| `POST /auth/signup`, `POST /auth/login`, `POST /auth/logout` | Account |
| `GET /me` | User and their organizations |
| `GET /organizations`, `POST /organizations` | List and create organizations |

**Organization** (need `X-Organization-ID`)

| Call | Purpose |
|---|---|
| `GET /organization`, `PUT /organization` (A) | Current organization |
| `GET /members`, `POST /members` (A) `{email, role}` | Members |
| `/customers`, `/suppliers` | `GET ?q=`, `POST` (W), `GET /{id}`, `PUT /{id}` (W), `DELETE /{id}` (W) |
| `/products` | Same, plus `?category_id=` |
| `/categories`, `/tax-rates`, `/warehouses` | Same CRUD (no `?q=`) |
| `GET /stock-levels`, `GET /stock-movements` | Filters `?product_id=` `?warehouse_id=` |
| `POST /stock-adjustments` (W) | `{product_id, warehouse_id, quantity, unit_cost?, note?}` |
| `GET /sales-invoices` | Filters `?status=` `?customer_id=` |
| `POST /sales-invoices` (W) | Creates a **draft** |
| `GET /sales-invoices/{id}` | Invoice with items |
| `DELETE /sales-invoices/{id}` (W) | Drafts only |
| `POST /sales-invoices/{id}/issue` (W), `/void` (W) | Change status |
| `GET /sales-payments` | Filter `?customer_id=` |
| `POST /sales-payments` (W) | Record payment and allocate |
| `GET /sales-payments/{id}` | Payment with allocations |
| `GET /accounts` | Chart of accounts, read-only |

### Request bodies

**Customer / Supplier** (`name` required). Customer: `code, name, email, phone, address, tax_number, credit_limit, payment_terms_days, currency, is_active`. Supplier: the same without `credit_limit`.

**Product** (`sku`, `name` required): `category_id, tax_rate_id, sku, barcode, name, description, unit, cost_price, sale_price, track_stock, reorder_level, is_active`

**Category**: `parent_id, name` (name required). **TaxRate**: `name, rate, is_default, is_active` (name and rate required). **Warehouse**: `code, name, address, is_default, is_active` (code and name required).

**Create invoice** (`customer_id` and at least one item required):

    {
      "customer_id": "...", "issue_date": "2026-12-10", "due_date": "2026-12-31",
      "currency": "MWK", "exchange_rate": 1, "tax_inclusive": false, "notes": "...",
      "items": [
        {"product_id": "...", "quantity": 2},
        {"description": "Delivery", "quantity": 1, "unit_price": 1000, "tax_rate": 0}
      ]
    }

Everything except `customer_id` and `items` is optional. With a `product_id`, description, `unit_price` and `tax_rate` default from the product. `discount_pct` is optional per item. `exchange_rate` is required only when `currency` is not the organization's base currency.

**Create payment** (`customer_id`, `method`, `amount` required; amount must be greater than zero):

    {
      "customer_id": "...", "method": "airtel_money", "amount": 50000,
      "reference": "AM123456", "idempotency_key": "<uuid>", "paid_at": "2026-12-10T09:00:00Z",
      "allocations": [{"sales_invoice_id": "...", "amount": 40000}]
    }

Rules: allocations together must not exceed `amount`; each invoice must be issued or partially paid, belong to the same customer, share the payment's currency, and have a `balance_due` at least as large as the allocation. Money not allocated is reported back as `unallocated` (a customer deposit). **Status 201** = new payment. **Status 200** = the same `idempotency_key` was already used, and the original payment is returned.

---

## 6. Folder structure

Feature-first. Each feature owns its model, repository, providers and pages.

    lib/
      main.dart                  runApp(ProviderScope(child: App()))
      app.dart                   MaterialApp.router, theme
      core/
        theme/
          tokens.dart            copy of tokens.css plus type sizes (the ONLY place hex codes live)
          app_theme.dart         light and dark ThemeData built from tokens.dart
        config.dart              API_BASE_URL from --dart-define
        api/
          api_client.dart        get / post / put / delete, headers, JSON, timeouts
          api_exception.dart     ApiException(status, message)
        session/
          session_storage.dart   token + last organization id
          session.dart           providers: token, current organization, role, canWrite, canAdmin
        router.dart              go_router + redirect guards
        format.dart              Money.format, date helpers
        widgets/                 AsyncValueView, EmptyState, ErrorView, ConfirmDialog, SearchField, MoneyField,
                                 NtLogo, StatusBadge, StatCard, PrimaryButton, SecondaryButton
      features/
        auth/                    login_page, signup_page, auth_controller, auth_repository
        organizations/           organization model, pick/create pages, members, settings
        customers/               customer.dart, customers_repository.dart, customers_providers.dart,
                                 customers_list_page.dart, customer_form_page.dart
        suppliers/
        catalog/                 products, categories, tax_rates, warehouses
        stock/
        sales/                   invoices
        payments/
        home/
    test/
    assets/
      logo/                    the SVG files from the design system (never edit or redraw them)
      fonts/                   Inter 400, 500, 600, 700

One feature = the same four kinds of file. Once you have read `customers/`, you can read every other feature.

---

## 7. Code conventions

**Keep it simple.** Prefer the boring, obvious way. No abstract base classes, no generic repository, no code generation, no clever extensions. Repeating a few lines in three features is better than a framework nobody understands.

- One widget per file when it is a page. Small private widgets can share the file.
- Files stay under about 250 lines. If a page grows, split out a widget.
- Comments explain **why**, not what. Public classes get a one-line summary.
- Use `async`/`await`. Never ignore a `Future`.
- Check `context.mounted` after every `await` before using `context`.
- Naming: `CustomersRepository`, `customersProvider`, `CustomersListPage`, `CustomerFormPage`.
- Run `dart format .` and `flutter analyze` before finishing every step. Both must be clean.

### The shape of a feature

**Repository**: the only code that knows URLs. It returns models or throws `ApiException`.

    class CustomersRepository {
      CustomersRepository(this._api);
      final ApiClient _api;

      Future<List<Customer>> list({String q = '', int offset = 0}) async {
        final json = await _api.get('/customers', query: {'q': q, 'offset': '$offset'});
        return (json as List).map((e) => Customer.fromJson(e)).toList();
      }

      Future<Customer> create(CustomerInput input) async =>
          Customer.fromJson(await _api.post('/customers', input.toJson()));
      // get, update (PUT), delete follow the same pattern
    }

**Provider**: exposes the repository and the list state to the UI.

**Page**: shows loading, error with Retry, empty state, or data. Every page handles all four.

### Forms

- Load the existing object first, fill **every** field, send **every** field on `PUT`.
- Validate required fields on the device, but always show the server's error message too.
- Disable the Save button while a request is running, to prevent double taps.
- Money fields: numeric keyboard, accept decimals, send a number. Empty optional field → send `null` or omit it.

### Errors and loading

- `ApiClient` throws `ApiException(status, message)`. Pages show `message`.
- Lists: pull-to-refresh and "load more" (offset paging, 50 at a time).
- Slow networks: 20-second timeout, then "Cannot reach the server" with Retry.
- After a successful create, update or delete, refresh the list the user returns to.

### Role-aware UI

`canWrite` and `canAdmin` come from the role of the current organization. Hide Add, Edit, Delete and Issue actions for viewers. Hide Members and Organization settings for non-admins.

### How to add a resource

Customers (`lib/features/customers/`) is the reference. To add a new resource, for example `categories`:

1. Copy the six files in `features/customers/` into `features/<name>/` and rename them (`customer.dart` to `category.dart`, and so on).
2. In the copies, rename the classes, providers and URLs (`/customers` to `/categories`), then edit the model fields to match section 4. Remove any field the API does not have.
3. Fix what the new resource does differently: list tile text, detail rows, form boxes, and whether `?q=` search exists (drop `SearchField` if not).
4. Add the routes in `core/router.dart` (put `new` before `:id`) and link to the list from its tab or from More.
5. Add a repository test like `test/customers_test.dart`, then run `dart format .`, `flutter analyze` and `flutter test`.

---

## 8. Screens and navigation

Bottom navigation with five tabs:

| Tab | Contents |
|---|---|
| Home | Quick actions (New invoice, Record payment, Adjust stock), recent invoices |
| Sales | Invoices, Payments |
| Stock | Stock levels, Movements, Adjust |
| Contacts | Customers, Suppliers |
| More | Products, Categories, Tax rates, Warehouses, Accounts, Members (admin), Organization (admin), Switch organization, Profile, Sign out |

Route guards: not logged in → login. Logged in but no organization chosen → organization picker.

Invoice detail actions depend on status:

| Status | Actions |
|---|---|
| `draft` | Issue, Delete |
| `issued`, `partially_paid` | Record payment, Void (the server refuses if payments exist, so show its message) |
| `paid`, `void` | View only |

The API has no "edit draft" call. If the user wants to change a draft, offer **Delete and recreate**: open the create form prefilled from the draft, and delete the old draft only after the new one is saved.

---

## 9. Malawi context

- Default currency is `MWK` (kwacha). Show amounts like `MWK 50,000` (see `Money` in section 13). Take the currency from the invoice or organization, never hard-code it.
- Mobile money (Airtel Money, TNM Mpamba) is a main payment method. Ask for the `reference` (the transaction id) when one of those is chosen.
- Connections are slow and drop often. Show progress, keep taps safe to repeat, and never lose what the user typed when a request fails.
- **Payments must be retry-safe.** Generate one `idempotency_key` (a UUID) when the payment form opens. Reuse the **same key** for every retry of that form. A new form gets a new key.

---

## 10. Testing

- **Repositories**: unit test with a fake `ApiClient` (JSON in, models out, errors thrown).
- **Models**: `fromJson` tests using the sample JSON in this file.
- **Forms**: widget tests for validation and for the server-error display.
- **Manual**: run the backend (`go run .`) and click through each flow. The backend repo's `scripts/smoke.sh` creates test data you can log in to.
- `flutter analyze` and `flutter test` must pass before a step is called done.

---

## 11. Roadmap and status

Tick a box only when the step's acceptance checklist (in `flutter_build_prompt.md`) passes.

- [ ] **Step 0**: Project setup, structure, theme, shared widgets
- [ ] **Step 1**: API client, login, signup, session
- [ ] **Step 2**: Organizations: pick, create, switch, roles, app shell
- [ ] **Step 3**: Customers (the reference feature), then Suppliers
- [ ] **Step 4**: Catalog: tax rates, categories, warehouses, products
- [ ] **Step 5**: Stock: levels, movements, adjustments
- [ ] **Step 6**: Sales invoices
- [ ] **Step 7**: Payments and allocations
- [ ] **Step 8**: Home, members, organization settings, accounts
- [ ] **Step 9**: Polish, tests, release build

**TODO (Step 0):** the logo SVGs (`assets/logo/`) and Inter font files (`assets/fonts/`) have not been added yet. `NtLogo` shows a plain placeholder box until they are; then set `NtLogo.assetsReady = true` and uncomment the fonts block in `pubspec.yaml`. Also still missing: `DESIGN_SYSTEM.md`, `tokens.css` (so `tokens.dart` has not been checked against it) and `mockups/`.

**Not available yet in the API** (do not build screens for these):
deliveries, credit notes, sales orders, journal entries and reports, purchasing (orders, receipts, supplier bills and payments), HR, voiding a payment, editing a draft invoice, subscription limits.
When the backend adds them, add a new step here.

**Known backend limits that affect the app**
- Issuing an invoice or recording a payment does **not** change stock or the ledger yet. Only manual stock adjustments move stock.
- Invoice lines come back in entry order but have no line number.
- A tax rate or warehouse marked `is_default` fails with 409 if another one already is. Tell the user to un-default the other first.

---

## 12. Running the project

    # backend (separate repo)
    go run .

    # app
    flutter pub get
    flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8090

For a real phone, use your computer's LAN address, and make sure the backend is reachable on that port.


---

## 13. Design system in Flutter

`DESIGN_SYSTEM.md` is the brand spec (written for web and print). This section says how it applies in the app.
**If this section and `DESIGN_SYSTEM.md` disagree, `DESIGN_SYSTEM.md` wins. If a mockup disagrees with both, ask the owner.**
Items marked *(mobile adaptation)* are choices made here because the spec describes a desktop sidebar layout. Confirm them with the owner.

The spec says to import `tokens.css`. Flutter cannot read CSS, so `core/theme/tokens.dart` is a 1:1 copy of it. **A ready-made `tokens.dart`, generated from the real `tokens.css`, is supplied with these docs. Copy it in; do not retype the values.**
Names follow the CSS: `--nt-orange-press` becomes `NtColors.orangePress`, `--nt-surface-dark-2` becomes `NtColors.surfaceDark2`, `--nt-mod-sage` becomes `NtColors.modSage`. Radii are `NtRadius`, spacing is `NtSpace`, type is `NtFont`.
If `tokens.css` changes, change `tokens.dart` in the same commit. **No hex colour, font name, radius or spacing number appears anywhere else in the code.**

### 13.1 Tokens

| Token | Value |
|---|---|
| Colours | Exactly the table in `DESIGN_SYSTEM.md` section 2 |
| Radius | `sm` 8 buttons, inputs, chips. `md` 12 cards. `lg` 20 modals and the login panel. `pill` 999 pills and avatars. App icon corners 22% of the side |
| Spacing | 4-point grid, exactly the tokens `--nt-s1` to `--nt-s7`: 4, 8, 12, 16, 24, 32, 48. Card padding 24 (`s5`). Gap between cards 16 to 24 |
| Type sizes | 12 caption, 14 small body, 16 body, 20 title, 24 heading, 32 display, 48 hero |
| Weights | 400 body, 500 labels, 600 headings and buttons, 700 big numbers |
| Line height | 1.5 body, 1.2 headings |

### 13.2 Theme

- Material 3, with a `ColorScheme` built from the tokens (not `fromSeed`): primary = orange, onPrimary = white, surface = white, background = canvas. Dark: background = ink, surface = surfaceDark, same orange.
- Font family `Inter` for everything, one family only. Numbers use tabular figures (`FontFeature.tabularFigures()`), so columns of amounts line up.
- Sentence case everywhere. No all-caps labels, no letter-spaced small headings.
- `CardTheme`: elevation 0, radius 12, **1px border** (`NtColors.border` in light, `NtColors.surfaceDark2` in dark). `AppBar`: no shadow. **Borders, not shadows.** Only modal dialogs and bottom sheets may have a shadow.
- Primary button: orange fill, white 600 text at **16 or larger**, radius 8, height 44, full width in forms. Pressed colour `orangePress`. Secondary button: transparent, 1px `borderStrong`, ink text. **Never put small text on orange; use ink.**
- Inputs: height 44, radius 8. Light: white fill with a border. Dark: `surfaceDark2` fill with muted placeholder. Focus: **2px orange border**.
- Respect reduced motion: when `MediaQuery.disableAnimationsOf(context)` is true, skip animations and transitions.

### 13.3 Light and dark

Follow the system setting. **The login and signup screens are always dark** (ink canvas, white wordmark).

### 13.4 Logo

- Use `NtLogo` (a small widget wrapping `flutter_svg`) that loads a file from `assets/logo/`. Never write "NTCHITO" in a text widget, never recolour the asterisk, never put the wordmark on orange or a photo.
- Variants: `ntchito-wordmark-ink.svg` on light, `ntchito-wordmark-white.svg` on dark, `ntchito-symbol-ink.svg` or `-white.svg` when the wordmark would be under 120 px wide (avatars, small headers), `ntchito-app-icon.svg` for the launcher icon.
- Wordmark at least 96 px wide, symbol at least 16 px. Clear space around it equals the height of the ring.
- The text "Ntchito+" is allowed only as the launcher icon caption. Everywhere else write "Ntchito Plus".

### 13.5 The one orange rule

Each screen has **one** orange emphasis: the primary button, or the active item, or the highlighted number. Do not make everything orange.

- The "+" floating action button counts as the screen's orange. Do not add a second filled orange button on a list screen.
- On forms, the Save button is the single orange. Cancel is secondary.
- Do not use orange for statuses, errors or warnings.

### 13.6 Colour for status and meaning

The palette is muted on purpose. Never rely on colour alone: always pair it with a word or icon.

| Meaning | Colour |
|---|---|
| Invoice `draft` | `NtColors.modGrey` |
| `issued` | `NtColors.modSlate` |
| `partially_paid` | `NtColors.modClay` |
| `paid` | `NtColors.modSage` |
| `void` | `NtColors.modRose` |
| Stock in, stock out | sage with a `+` sign, rose with a `-` sign |
| Errors | rose text and icon, message in plain words |

`StatusBadge`: pill shape (999), tinted background, readable text label (for example "Partially paid", sentence case). The badge text must still meet 4.5:1 contrast on its background.

### 13.7 Money and numbers

`Money` in `core/format.dart` has two formats. Both show the currency code first, then a space.

| Use | Format | Example |
|---|---|---|
| Everywhere by default (`Money.format`) | thousands separators, no decimals when the amount is whole, two decimals otherwise | `MWK 2,400,000` and `MWK 1,250.50` |
| Stat cards and the home screen (`Money.compact`) | one decimal, suffix K, M or B | `MWK 48.2M` |

Quantities and percentages are shown as received (`16.5%`, `2.5`). Use tabular figures wherever numbers sit in columns.

### 13.8 Components

| Component | Rule |
|---|---|
| Card / stat card | White (or `surfaceDark`), radius 12, padding 24, 14 px muted label above a 24 to 32 px bold value |
| Navigation *(mobile adaptation)* | Bottom bar. Inactive: muted icon and 12 px label. Active: ink 600 label, orange icon, `orangeTint` pill behind the icon. The More tab's list uses the spec's nav row: active row `orangeTint`, 3 px orange left bar, ink 600 text |
| List tile | 14 px or 16 px text, hairline divider, minimum height 56 |
| Empty state | Plain sentence that says what to do ("No customers yet. Add your first customer."), one primary action if the user can write |
| Charts (if ever added) | Ink bars with rounded tops, **one** orange bar for the current period, no gradients, no grid clutter |
| Invoice document *(future PDF or share)* | White page, wordmark top-left, "Invoice" top-right, hairline rows, total in an orange pill, footer `Ntchito Plus · Lilongwe, Malawi` |

### 13.9 Copy

- Plain, direct, active. Say what happens: **Sign in**, **Sign out**, **Create account**, **Save changes**, **Create invoice**, **Record payment**, **Issue invoice**. Use the same verb for the same action in every flow.
- Use "Sign in" and "Sign out" everywhere in the UI (never "Log in" or "Login"). In this file and the prompts "login" is just a technical word.
- Error messages say what failed and how to fix it, with no apologies. Show the server's `error` text. For network and 500 errors use: "Cannot reach the server. Check your connection and try again." and "The server had a problem. Try again in a moment."
- Tagline, if one is needed on the sign-in screen: "Run your whole business in one place".
- Sample and test data is Malawian: MWK, Lilongwe, Blantyre, Mzuzu, local names and shops.

### 13.10 Accessibility

- Body text contrast at least 4.5:1. White text on orange only at 16 px and semibold or larger.
- Every tap target at least 44 x 44. Every control shows a visible focus state.
- Never use colour alone (see 13.6). Give icon buttons a `tooltip` or `Semantics` label.
- Test at 1.3x text size on a 360 dp wide screen: nothing overflows.

### 13.11 Checklist before a step is done

1. No hex code, font name, radius or spacing number outside `core/theme/`.
2. Logo comes from `assets/logo/`, correct variant for the background.
3. One orange emphasis per screen.
4. Inter, sentence case, no all-caps labels, money formatted with `Money`.
5. Borders instead of shadows (modals excepted).
6. Copy is plain and active, uses "Sign in" and "Sign out", and sample data is Malawian.
7. Compared against `mockups/ntchito-mockups-sheet.png` when the mockups are available.

---

## 14. Release (Android)

A release build is the app you give to real users. Do these once, then repeat 14.4 for every new version.

### 14.1 App name, id and permission
1. App name: in `android/app/src/main/AndroidManifest.xml` set `android:label="Ntchito Plus"` on the `<application>` tag.
   iOS: `CFBundleDisplayName` in `ios/Runner/Info.plist`.
2. Application id: change `com.example.ntchito_plus` to your own (for example `mw.co.yourcompany.ntchitoplus`) in
   `android/app/build.gradle.kts` (`namespace` and `applicationId`). It cannot be changed after the app is on Google Play.
3. **Internet permission.** A new Flutter project only has it in the debug manifest. Add this line inside `<manifest>`
   in `android/app/src/main/AndroidManifest.xml`, above `<application>`, or the release app cannot reach the server:
   `<uses-permission android:name="android.permission.INTERNET"/>`
4. Recommended: add `android:allowBackup="false"` to the `<application>` tag so a restored phone backup cannot
   bring back an unreadable saved sign-in.
5. `minSdk` must be at least 23 (`flutter_secure_storage`).

### 14.2 Plain http only for development
Remove `android:usesCleartextTraffic="true"` from the main `AndroidManifest.xml`. For development keep it in a
debug-only file, `android/app/src/debug/AndroidManifest.xml`, which Flutter merges into debug builds and never into release:

    <manifest xmlns:android="http://schemas.android.com/apk/res/android">
        <application android:usesCleartextTraffic="true" />
    </manifest>

The release server address must be `https://`. It comes from `--dart-define=API_BASE_URL=...` and is never written in
code. A release build started without an https address shows "This build has no secure server address" instead of the app.

### 14.3 Signing (once)
1. Create a key (keep the answers and passwords safe):
       keytool -genkey -v -keystore ~/ntchito-upload-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
2. Create `android/key.properties` (add it and `*.jks` to `.gitignore`, never commit them):
       storePassword=YOUR_STORE_PASSWORD
       keyPassword=YOUR_KEY_PASSWORD
       keyAlias=upload
       storeFile=/full/path/to/ntchito-upload-key.jks
3. In `android/app/build.gradle.kts` add at the top:
       import java.io.FileInputStream
       import java.util.Properties

       val keystoreProperties = Properties()
       val keystorePropertiesFile = rootProject.file("key.properties")
       if (keystorePropertiesFile.exists()) {
           keystoreProperties.load(FileInputStream(keystorePropertiesFile))
       }
   and inside `android { ... }`:
       signingConfigs {
           create("release") {
               keyAlias = keystoreProperties["keyAlias"] as String
               keyPassword = keystoreProperties["keyPassword"] as String
               storeFile = file(keystoreProperties["storeFile"] as String)
               storePassword = keystoreProperties["storePassword"] as String
           }
       }
       buildTypes {
           release {
               signingConfig = signingConfigs.getByName("release")
           }
       }
   (If your project still uses `build.gradle` with Groovy, the same blocks are written `keyAlias keystoreProperties['keyAlias']`
   and `signingConfig signingConfigs.release`.)
4. Back up the `.jks` file and its passwords somewhere safe. If you lose them you cannot update the app on Google Play.

### 14.4 Build
1. Raise the version in `pubspec.yaml`: `version: 1.0.0+1` (the number after `+` must go up for every upload).
2. APK, to install directly on phones:
       flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com
   Result: `build/app/outputs/flutter-apk/app-release.apk`
3. App bundle, for Google Play:
       flutter build appbundle --release --dart-define=API_BASE_URL=https://api.example.com
   Result: `build/app/outputs/bundle/release/app-release.aab`
4. Install on a connected phone: `adb install -r build/app/outputs/flutter-apk/app-release.apk`

### 14.5 Before you hand it out
- On a real phone: sign in, create a customer, issue an invoice, record a payment.
- Switch on airplane mode on each tab: a friendly "Cannot reach the server" message with Retry, never a crash.
- Set the phone's text size to the largest and look at Home, a list and a form.
- Both `flutter analyze` and `dart format --set-exit-if-changed .` and `flutter test` pass.

### 14.6 Launcher icon and splash screen
Needs the supplied `ntchito-app-icon.svg` and `ntchito-symbol-white.svg`.
1. Export `ntchito-app-icon.svg` to a 1024 x 1024 PNG (the caption "Ntchito+" belongs only on the icon) as
   `assets/icon/ntchito-app-icon.png`. Export the symbol alone, with transparent background and some margin, as
   `assets/icon/ntchito-app-icon-foreground.png`.
2. Add to `pubspec.yaml` (the colour is the ink token) and run `dart run flutter_launcher_icons`:
       flutter_launcher_icons:
         android: true
         ios: true
         image_path: "assets/icon/ntchito-app-icon.png"
         adaptive_icon_background: "#0D0D0F"
         adaptive_icon_foreground: "assets/icon/ntchito-app-icon-foreground.png"
         remove_alpha_ios: true
3. Splash screen, ink background with the white symbol (no extra package needed). Export the white symbol as
   `android/app/src/main/res/drawable/splash_symbol.png`, then:
   - `android/app/src/main/res/values/colors.xml`:
         <resources>
             <color name="ntchito_ink">#0D0D0F</color>
         </resources>
   - `android/app/src/main/res/drawable/launch_background.xml`:
         <layer-list xmlns:android="http://schemas.android.com/apk/res/android">
             <item android:drawable="@color/ntchito_ink" />
             <item>
                 <bitmap android:gravity="center" android:src="@drawable/splash_symbol" />
             </item>
         </layer-list>
   - Android 12 and newer: in `android/app/src/main/res/values-v31/styles.xml` (create it) inside the `LaunchTheme` style add
     `<item name="android:windowSplashScreenBackground">@color/ntchito_ink</item>` and
     `<item name="android:windowSplashScreenAnimatedIcon">@drawable/splash_symbol</item>`.
   - iOS: open `ios/Runner/Assets.xcassets`, add the white symbol as `LaunchImage`, and set the background colour of
     `LaunchScreen.storyboard` to the ink colour in Xcode.
