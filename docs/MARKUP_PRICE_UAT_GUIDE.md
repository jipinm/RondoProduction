# Mark-up Price Feature — UAT Guide

**Audience:** Client testers and administrators  
**Production data snapshot reviewed:** `rondosports_db.sql`, generated November 25, 2026 at 08:16  
**Purpose:** Verify the currently implemented mark-up pricing and currency display workflows.

## 1. Feature overview

Administrators can add a mark-up rule to a sport, tournament, team, event, or ticket category. The storefront applies the most specific active rule that matches the ticket. Rules do not stack: a more specific rule replaces a less specific one.

There are two rule types:

- **Percentage:** adds the configured percentage of the ticket's base price.
- **Fixed amount:** adds a fixed amount configured in USD. The storefront converts this amount to the currency selected by the visitor.

Visitors can choose an available currency in the storefront header. The displayed base price and mark-up are converted for that selection; changing currency does not change the stored rule.

## 2. Current production configuration

The supplied production dump contains these active hierarchical rules:

| Scope | Rule type | Amount | Status |
|---|---|---:|---|
| Soccer | Percentage | 10% | Active |
| Rugby | Percentage | 10% | Active |
| Tennis | Percentage | 10% | Active |

No tournament-, team-, event-, or ticket-category-level rules are present in this snapshot. No fixed-amount hierarchical rules are present. The dump includes the older `ticket_markups` table structure but no markup rows in that table.

The currency table in the same snapshot contains:

| Currency | Availability | Default |
|---|---|---|
| USD | Active | Yes |
| EUR | Active | No |
| GBP | Active | No |
| INR | Active | No |
| AUD | Active | No |
| JPY | Active | No |
| CAD | Inactive | No |
| BRL | Inactive | No |

This is a point-in-time database snapshot. If production has been updated since it was generated, confirm the current values in the admin panel before testing.

## 3. Admin configuration

### 3.1 Create or update a mark-up rule

1. Sign in to the admin panel.
2. Open **Ticket Markup Pricing** from the dashboard menu.
3. In **Hierarchical Markup Manager**, choose a sport.
4. Choose the level at which the rule should apply:
   - **Sport:** all matching events and tickets for the sport.
   - **Tournament:** all matching events and tickets in the selected tournament.
   - **Team:** matching events and tickets for the selected team. This level is available where team data applies.
   - **Event:** all tickets for the selected event.
   - **Ticket Category:** only the selected ticket category.
5. Select the required tournament, team, event, or ticket category to make that level available.
6. Choose **Fixed Amount ($)** or **Percentage (%)**, enter the amount, and select **Save** for the selected level.
7. Check the existing-rules list for the saved rule and its status.

Rules saved from this form are active. The list provides **Edit** and **Delete** actions; it displays rule status but does not provide an active/inactive toggle. To change an existing rule, use its **Edit** action rather than saving another rule for the same scope.

The entry form requires a non-negative amount. Percentage values are limited to 1,000% by the API. Fixed amounts are in USD, regardless of the currencies shown on the storefront.

### 3.2 Rule precedence

For ticket prices, the most specific matching hierarchical rule is used:

**Ticket Category → Event → Team → Tournament → Sport**

For example, if a sport has a 10% rule and one event has a fixed USD rule, tickets for that event use the event rule only. The two values are not added together.

The event-list “From” price has less specific context than an individual ticket. It can use team-, tournament-, or sport-level rules. Event- and ticket-category-level rules are resolved on the event’s ticket page, where those identifiers are available.

### 3.3 Manage available storefront currencies

1. Open **Currency Management** in the admin dashboard.
2. Use **Active/Inactive** controls to manage which currencies are offered in the storefront selector.
3. Use the star action to set a currency as the default.
4. Use **Edit** to update a currency’s name, symbol, or display order; use **Add Currency** to add a supported currency.

The currency code list is supplied by Frankfurter. The default currency is automatically active and cannot be deactivated or deleted. Selecting a new default makes it active and replaces the previous default.

## 4. Frontend behaviour and price calculation

### 4.1 Where data comes from

- The event-list page obtains event prices from the event minimum-price endpoint. It uses native ticket-currency minimums where available and falls back to the event’s EUR minimum price when needed.
- The event ticket page obtains ticket face values and asks the API to resolve the effective rule for each ticket.
- The event-list page requests a context rule using sport, tournament, and (where present) team. The ticket page resolves the full hierarchy, including event and ticket category.
- Ticket and event price values returned in minor units are normalized by the frontend before display.

Relevant API routes include:

| Purpose | Endpoint |
|---|---|
| Active storefront currencies and default | `GET /api/v1/currencies` |
| Exchange rate from one currency to another | `GET /api/v1/exchange-rates?from={code}&to={code}` |
| Mark-up context for an event-list price | `GET /v1/markup-context?sport_type=...` (with optional tournament/team IDs) |
| Effective ticket mark-ups | `GET /v1/events/{eventId}/effective-markups` (with sport, tournament, team, and ticket IDs) |
| Event-list minimum prices | `GET /v1/events/min-ticket-prices?event_ids=...` |
| Tickets for an event | `GET /v1/tickets?event_id=...` |

### 4.2 Calculation

The storefront first converts the base price to the visitor’s selected currency. It then calculates and adds the applicable mark-up:

- **Percentage:** `final price = converted base price × (1 + percentage / 100)`
- **Fixed USD amount:** `final price = converted base price + converted USD mark-up`
- **No matching active rule:** the base price is displayed without a mark-up.

For example, a 10% rule adds 10% of the base price after conversion into the selected display currency. A fixed `$5.00` rule adds the current USD-to-selected-currency equivalent of USD 5.00.

Ticket prices on the event page and in the cart are shown to two decimal places. A ticket without an available price may have no price label; missing price data does not by itself prevent the event or ticket from appearing.

## 5. Currency selection and conversion

1. The currency selector is in the storefront header and shows the selected currency’s symbol and code.
2. The selector lists currencies returned as active by the API. The initial selection is the configured default, unless the browser has a previously selected currency that is still active.
3. The selected code is saved in that browser and restored on a later visit. To test the default, use a fresh browser session or clear the saved `rondo_selected_currency` selection.
4. When a different display currency is selected, the storefront retrieves the required exchange rates and recalculates displayed prices.
5. Rates are requested through the API’s exchange-rate endpoint, which obtains current rates from Frankfurter. Rates are not stored in the production SQL dump. The mark-up rules themselves are not currency-specific: fixed amounts are USD-denominated, while percentages apply to the converted base price.

If the currency API is unavailable, the storefront has a fallback currency list (USD, EUR, GBP, and AED). That fallback is not the production currency configuration shown in the SQL snapshot. Exchange-rate lookup is also required for reliable cross-currency totals. If a rate request fails, treat the conversion test as **Blocked** rather than accepting an unconverted amount as a pass.

## 6. UAT test scenarios

Use the UAT/staging environment for tests that create or change rules or currency settings. Do not create test rules or deactivate currencies in live production.

| ID | Steps | Expected result | Status / notes |
|---|---|---|---|
| UAT-01 — Production rule baseline | In **Ticket Markup Pricing**, refresh the rules list and compare it with the current production configuration above. | The snapshot baseline is three active 10% sport-level rules: Soccer, Rugby, and Tennis. Confirm the live admin values before relying on the snapshot. | |
| UAT-02 — Existing percentage rule | Choose an event and ticket under a sport with an active 10% rule. Select USD in the storefront and record the displayed base price and final price. | With no more-specific rule, the final price is the USD base price plus 10%, subject to display rounding. | |
| UAT-03 — No matching rule | Choose an event/ticket for a sport with no matching active rule in the UAT data. Check that no tournament, team, event, or ticket-category rule applies. | The storefront displays the base price without an added mark-up. | |
| UAT-04 — Fixed mark-up | In UAT, create a fixed USD 5.00 rule on a test ticket category with no more-specific rule. View the ticket in USD, then in EUR or GBP. | USD display is the converted base plus USD 5.00. Other-currency display is the converted base plus the converted value of USD 5.00. Remove the test rule after the check. | |
| UAT-05 — More-specific rule overrides | In UAT, use an existing sport-level percentage rule and add a fixed rule to one test event. Compare that event’s ticket page with another event under the sport. | The test event’s ticket uses the event-level rule only; the other event continues to use the sport-level rule. The event-list “From” price uses sport/tournament/team context and does not resolve an event-specific rule. | |
| UAT-06 — Currency selector | On a ticket with a known active rule, note its displayed price in USD. Select EUR, then GBP, and compare the results while exchange rates load. | Prices recalculate in the selected currency. Percentage mark-up remains the same percentage; a fixed mark-up is converted from USD. The selected currency remains selected after refresh if it is still active. | |
| UAT-07 — Currency availability/default | In UAT, deactivate a non-default currency, reload the storefront, then activate it again. If approved, set another currency as default and test in a fresh browser session. | Inactive currency is absent from the selector; active currency is available. The selected default is active and cannot be deactivated. Existing saved selections may continue to override the default while still active. | |
| UAT-08 — Cart consistency | Add a ticket with a matching rule to the cart. Compare its price and subtotal with the ticket page, using the same selected currency. Stop before payment unless the UAT payment flow is explicitly approved. | The cart shows the same selected-currency ticket price with the applicable mark-up and calculates the subtotal from that price and quantity. | |

Record the test environment, event/ticket selected, base price, selected currency, expected calculation, actual result, and any exchange-rate/API errors in the status/notes column.

## 7. End-to-end UAT flow

1. Confirm the test environment has the required event and ticket data and that the currency and mark-up APIs are responding.
2. In admin, verify the existing rule or create a rule on a dedicated UAT scope.
3. Record the rule level, type, amount, and status.
4. Open the corresponding storefront event and ticket page; record the base price and selected currency.
5. Verify the rule precedence and calculate the expected final price using the formula above.
6. Change the currency and repeat the calculation using the exchange rate returned by the API.
7. Add the ticket to the cart and check the same final price and quantity subtotal.
8. Remove temporary UAT rules and restore any currency settings changed for testing.

## 8. Notes and conditions

- The production SQL dump is a snapshot, not a live view. The ticket inventory and current base prices come from the event/ticket API and can change independently of the dump.
- Only active rules apply. The snapshot contains percentage rules only; use a UAT rule to test fixed amounts or more-specific hierarchy levels.
- A fixed mark-up is always configured in USD. There is no separate fixed mark-up amount per display currency.
- The currency list in the storefront follows active currency records, but a previously selected active currency can override the default for that browser.
- The storefront caches currency data for a short period. Reload the storefront after changing currency availability or the default in admin.
- Cross-currency results depend on a successful exchange-rate response. Same-currency display does not require a conversion rate.
- The production snapshot shows CAD and BRL as inactive; USD, EUR, GBP, INR, AUD, and JPY as active; and USD as default.
