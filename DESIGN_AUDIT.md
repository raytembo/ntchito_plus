# Step 9 audit: what was checked, what was fixed, what needs a decision

Checked from the code and the colour tokens. Things that need eyes on a real phone
(mockup comparison, logo, real fonts) are listed at the end. Nothing here was run on a device.

## 1. Contrast (WCAG: 4.5:1 for text, 3:1 for icons and borders), computed from tokens.dart

| Pair | Ratio | Result |
|---|---|---|
| ink on white / canvas | 19.4 / 17.7 | pass |
| white on surfaceDark / ink | 16.4 / 19.4 | pass |
| muted on white / canvas (secondary text) | 4.98 / 4.52 | pass |
| rose error text on white | 4.61 | pass |
| Status badge text (ink on the 18% tints) | 15.2 to 16.5 | pass |
| Low-stock row (ink on clay tint) | 16.4 | pass |
| **muted on surfaceDark / ink / surfaceDark2 (dark mode secondary text, hints)** | 3.30 / 3.90 / 2.79 | **fixed in code**: dark mode now uses white at 70% (8.65 / 9.58 / 7.63) via `mutedOf(context)` and the theme |
| **rose error text on surfaceDark (sign-in screens are always dark)** | 3.56 | **fixed in code**: dark mode writes the words in white; the rose icon stays (16.4) |
| **white on orange, primary button label (16px semibold)** | 3.37 | **needs a design decision** (below) |
| white on orangePress (pressed button) | 4.25 | same decision |
| **sage "+" quantities on white (stock movements)** | 2.99 | **needs a design decision** |
| Selected nav icon: orange on orangeTint (needs 3:1) | 2.92 | marginal, needs a decision |
| Input borders on white: border / borderStrong (need 3:1) | 1.26 / 1.61 | needs a decision |
| Status dot sage / grey on tint (need 3:1) | 2.53 / 2.72 | acceptable: the dot is decoration, the word next to it carries the meaning |

### Decisions for the design owner (these are palette values, so I did not change them)
1. **White on orange is 3.37:1.** The design system allows it "at 16px semibold or larger", but WCAG AA wants
   4.5:1 at that size. Options: keep (brand look), darken the button orange to about `#CD4C1F` (4.52:1 with
   white text), or use ink text on orange (5.76:1).
2. **Sage "+10" is 2.99:1.** The sign is always printed, so meaning is not lost. A text-only sage of about
   `#607D64` (4.55:1) would pass.
3. **Input borders are 1.26:1.** A border of about `#919398` (3.07:1) would pass 3:1 for form fields.
4. **Selected nav icon** is 2.92:1 on its pill, just under 3:1; the label (ink, semibold) also marks the selected tab.

## 2. One orange emphasis per screen
Every screen below has exactly one orange action. The selected bottom-nav icon is the design system's own
orange and is not counted. Loading spinners, the date picker (a modal) and an "on" Switch are orange by
default Material behaviour; I treated them as control states.

| Screen | The orange element |
|---|---|
| Sign in, Sign up, Create organization | the main button |
| Organization picker | the check mark on the current organization |
| Home | New invoice |
| Contacts, Products, Categories, Tax rates, Warehouses, Members lists | + button (or "Add ..." in the empty state, never both) |
| Customer, Supplier, Product detail | Edit |
| Forms (customer, product, invoice, payment, member, settings, adjust stock) | the Save/Create button |
| Sales: Invoices and Payments lists | + button (or the empty-state button) |
| Invoice detail | draft: Issue invoice; issued: Record payment; paid or void: none |
| Stock | Adjust stock (or the empty-state button) |
| More, Profile, Accounts | none |

## 3. Shadows
Only modals have them: dialogs, bottom sheets and menus. Cards, app bars, navigation bar and the + button use
borders and zero elevation. Step 9 also set SnackBar elevation to 0. A search of the code found no
`BoxShadow` and no `elevation:` outside the theme.

## 4. Tap targets (44 px minimum)
Buttons: 44 minimum from the theme. They no longer have a fixed height, so a label that wraps at large text grows
the button instead of being clipped (this fixed the Home quick actions at 1.3x text). Icon buttons 48, list rows
56, filter chips 48, switch rows 56, date boxes 44, the In/Out control 44.

## 5. Reduced motion
Page transitions are off when the system asks for it (Step 0). Step 9 adds the Contacts and Sales tab slide.

## 6. The four states on every page
| Page type | Loading | Error with Retry | Empty | Data |
|---|---|---|---|---|
| Customer, supplier, product, category, tax rate, warehouse, invoice, payment, stock, member, account lists | spinner | ErrorView + Retry | message (+ action when allowed) | list |
| Detail pages (customer, supplier, product, invoice, payment) | spinner | ErrorView + Retry | n/a | fields |
| Edit forms that load first (customer, supplier, product) | spinner | ErrorView + Retry | n/a | form |
| Stock movements | spinner | ErrorView + Retry | "No movements yet." | list |
| Home recent invoices | spinner | InlineError + Retry | message | list |
| Drop-downs (ChoiceField) | "Loading…" | error + Retry | "None" option | options |
| Settings | spinner | ErrorView + Retry | n/a | form |
| Splash (saved sign-in check) | spinner | ErrorView + Retry | n/a | n/a |
No gaps found. One real gap was fixed: error screens could show raw technical text (`error.toString()`) for
non-API errors. All error screens now go through `friendlyError()`.

## 7. Forms
All 14 forms keep typed text after a failure, show the server's message, validate required fields before sending,
disable Cancel while saving, and ignore taps while saving (the button shows a spinner and swallows taps). The payment
form reuses one idempotency key for every attempt. New widget tests cover: empty submit, server error with
typed text kept, double tap, and the login form.

## 8. `mounted` after `await`
A scan for `context.` or `setState` after an `await` without a `mounted` check found 12 candidates; all 12 are
tap handlers (synchronous), none is a real problem.

## 9. Lists refresh after changes
Create, edit and delete invalidate their list, and the lookup lists that other screens read (all customers, all
products, categories, tax rates, warehouses, recent invoices, payable invoices). Every organization-scoped
provider watches the current organization id, so switching organization reloads everything.

## 10. Offline
`ApiClient` now treats every `IOException` (no route, bad certificate, broken HTTP) as "Cannot reach the server.
Check your connection and try again." Before, only `SocketException` was. Timeouts, client errors and
unreadable answers were already covered. Tests cover all four.

## 11. Still to check by eye
- Compare screens with `mockups/ntchito-mockups-sheet.png` (not available to me).
- Logo files and the Inter font are not in the project yet, so the logo is a placeholder box and text uses the
  system font. Item 2 and 4 of the 13.11 checklist stay open until they are added.
- 1.3x text on a real 360dp phone (the widget tests cover login and the customer form only).
