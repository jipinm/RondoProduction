# Sports Price Markup: Bug Analysis and Technical Gap Assessment

**Investigation date:** 16 November 2026  
**Scope:** Read-only review of the Admin Dashboard, PHP API, frontend, runtime API responses, and `database.sql`. No pricing, application, or database changes were made.

## 1. Executive Summary

The reported Rugby pricing discrepancy is **confirmed**. The current configuration includes an active Rugby sport-level markup of 10% (percentage), and the backend resolves that rule for Rugby tickets. The Available Tickets page fetches the effective rule and applies it to displayed ticket prices. The Events page, however, only requests contextual markups when the selected `sport_type` is exactly `soccer`. For `rugby`, it passes an empty list to the markup hook, so the event summary price is converted but remains unmarked.

The issue was reproduced for **France vs Argentina** with the browser’s currency set to USD:

- Events page: `FROM USD 33.05`
- Lowest Available Tickets price: `USD 36.35`
- Rugby sport rule: 10% percentage

The ticket price is consistent with the 10% markup on the converted base price (with two-decimal JavaScript rounding); the Events-page starting price is not.

A second, independently confirmed Events-page gap suppresses a price when the upstream event’s `min_ticket_price_eur` is null, even if the native minimum-ticket-price endpoint returns available ticket prices. For example, Scotland vs Japan had native minimum inventory prices but no price label on the event card.

The supplied SQL dump and the live Admin rule list both show three active sport-level rules: Rugby 10%, Soccer 10%, and Tennis 10%. Other reviewed sports had no sport-level rule. The current defect therefore affects configured non-Soccer sports; unconfigured sports have no markup to apply.

## 2. Existing Price Markup Architecture

Markup is stored in the PHP application’s MariaDB database, but source event and ticket inventory/prices are retrieved from XS2Event by the API. Markup is **not** added by the event or ticket proxy controllers. The frontend receives the source prices, requests markup rules through separate endpoints, converts currencies, calculates the display price, and renders it.

There are two coexisting markup stores:

1. **`markup_rules`** — hierarchical rules at sport, tournament, team, event, or ticket level. The most-specific applicable rule wins.
2. **`ticket_markups`** — legacy per-event/per-ticket markup records, retained as the ticket-level source for backward compatibility.

The Events page and Available Tickets page use different resolution paths:

- **Events page:** batch-loads minimum available ticket prices and, when enabled, asks for a team/tournament/sport contextual rule; applies that rule in the frontend.
- **Available Tickets page:** loads individual tickets, requests effective per-ticket rules with event context, then applies each rule in the frontend.

Relevant API routes are registered in [`Application.php`](../api/src/Application.php#L1061):

- `GET /v1/events`
- `GET /v1/events/min-ticket-prices`
- `GET /v1/events/{id}`
- `GET /v1/tickets`
- `GET /v1/markup-context`
- `GET /v1/events/{eventId}/effective-markups`

The admin routes for legacy ticket markups and hierarchical rules are registered at [`Application.php`](../api/src/Application.php#L591) and [`Application.php`](../api/src/Application.php#L606).

## 3. Admin Configuration Logic

The Admin Dashboard’s **Ticket Markup Pricing** route renders both the legacy ticket-markup interface and [`HierarchicalMarkupManager`](../admin/src/pages/TicketMarkupManagement.tsx#L681).

### Hierarchical rules

The hierarchy manager:

- Lists sports using an XS2Event sports API response, filtered through a known-sports list that includes Soccer, Rugby, Tennis, Basketball, Cricket, Motorsport, and other sports ([`HierarchicalMarkupManager.tsx`](../admin/src/components/HierarchicalMarkupManager.tsx#L67)).
- Allows rules at sport, tournament, team, event, and ticket levels.
- Retrieves existing rules with `GET /admin/markup-rules` and writes through `POST /admin/markup-rules`, exposed by [`markupRuleService.ts`](../admin/src/services/markupRuleService.ts#L108).
- Derives a rule’s level from its most-specific populated identifier. The stored `markup_type` is `fixed` or `percentage`; `markup_amount` is a USD amount for fixed rules or a percentage value for percentage rules.
- Does not provide a separate numeric priority field; hierarchy level determines precedence.

The API validates that markup is non-negative and that percentage values do not exceed 1000 ([`MarkupRuleController.php`](../api/src/Controller/MarkupRuleController.php#L35)).

### Legacy per-ticket rules

The legacy interface writes to `/admin/ticket-markups` using [`ticketMarkupService.ts`](../admin/src/services/ticketMarkupService.ts#L86). It calculates face value in major currency units from the provider’s cents, converts the base to USD, calculates either a fixed USD amount or a percentage, and saves the markup amount, base price, and final price. Its event/tournament/team selectors contain hardcoded `sport_type=soccer` queries ([`TicketMarkupManagement.tsx`](../admin/src/pages/TicketMarkupManagement.tsx#L164), [`TicketMarkupManagement.tsx`](../admin/src/pages/TicketMarkupManagement.tsx#L194)); that legacy selector is Soccer-oriented, unlike the hierarchical manager.

### Current configuration observed

The Admin rule list displayed three active sport-level rules:

| Sport type | Type | Amount | Status |
|---|---|---:|---|
| Rugby | Percentage | 10% | Active |
| Soccer (Football) | Percentage | 10% | Active |
| Tennis | Percentage | 10% | Active |

Read-only calls to the local public context endpoint resolved those same three rules. No sport-level rule was returned for Motorsport, Basketball, Cricket, American Football, Ice Hockey, Boxing, MMA, Golf, or Cycling.

## 4. Database Structure

The relevant schema is in [`database.sql`](./database.sql).

### `markup_rules`

Defined at [`database.sql`](./database.sql#L950), this table contains:

- External scope identifiers: `sport_type`, `tournament_id`, `team_id`, `event_id`, and `ticket_id`.
- `markup_type` (`fixed` or `percentage`) and `markup_amount`.
- Display names, a derived `level`, `is_active`, timestamps, and admin audit IDs.

The dump includes three active sport-level rows at [`database.sql`](./database.sql#L976): Rugby 10%, Soccer 10%, and Tennis 10%. The unique scope index and supporting indexes are defined at [`database.sql`](./database.sql#L1866). The only foreign keys on this table reference `admin_users` audit fields ([`database.sql`](./database.sql#L2323)); scope IDs are not foreign-key relationships to local event/ticket tables.

### `ticket_markups`

Defined at [`database.sql`](./database.sql#L1571), the legacy table stores `event_id`, `ticket_id`, `markup_price_usd`, `markup_type`, optional `markup_percentage`, `base_price_usd`, and `final_price_usd`. It has a unique `(event_id, ticket_id)` key ([`database.sql`](./database.sql#L1996)) and admin-user audit foreign keys ([`database.sql`](./database.sql#L2373)). The supplied dump contains the table definition but no `INSERT INTO ticket_markups` data block.

### Related data and limitations of the dump

- `currencies` is a currency-selection table ([`database.sql`](./database.sql#L691)); no exchange-rate table is present. Exchange rates are proxied from Frankfurter by [`ExchangeRateController.php`](../api/src/Controller/ExchangeRateController.php#L13).
- The dump has no `events`, `tickets`, or `sports` tables. Those records/prices come from the upstream XS2Event API through the API proxy, not from local relational event/ticket tables.
- There are no foreign keys from markup scope IDs to upstream entities because those entities are not represented in this schema.
- A MySQL composite unique index does not prevent duplicate rules when one or more indexed scope fields are `NULL`. No duplicate scopes appeared in the supplied dump or observed rule list, but the constraint alone does not guarantee uniqueness for every nullable hierarchy scope.

## 5. Backend/API Implementation

### Event listing and event minimum prices

`EventsController::listEvents` calls the upstream `/v1/events` endpoint and returns its response body; it does not fetch or apply markup ([`EventsController.php`](../api/src/Controller/EventsController.php#L61)). Event responses are cached for one hour.

`EventsController::batchMinTicketPrices` fetches available, in-stock tickets for each requested event, then selects the lowest `face_value` **per currency**. It returns these values in the provider’s minor units (for example, cents), and it does not apply markup ([`EventsController.php`](../api/src/Controller/EventsController.php#L212)). This endpoint is limited to 50 event IDs and is cached for five minutes.

`TicketsController::listTickets` forwards the event’s ticket request to XS2Event, defaults to `ticket_status=available` and `stock=gt:0`, and returns the provider’s response without applying markup ([`TicketsController.php`](../api/src/Controller/TicketsController.php#L33)). It disables caching because inventory and prices change in real time.

### Rule resolution

`GET /v1/markup-context` calls `MarkupRuleRepository::resolveContextMarkup`, which resolves only team, tournament, then sport rules ([`PublicTicketEnhancementsController.php`](../api/src/Controller/PublicTicketEnhancementsController.php#L584), [`MarkupRuleRepository.php`](../api/src/Repository/MarkupRuleRepository.php#L518)). It returns a rule descriptor, not a calculated customer price.

`GET /v1/events/{eventId}/effective-markups` resolves each ticket separately. The repository checks the legacy event/ticket row first, then hierarchical ticket, event, team, tournament, and sport rules ([`MarkupRuleRepository.php`](../api/src/Repository/MarkupRuleRepository.php#L267), [`MarkupRuleRepository.php`](../api/src/Repository/MarkupRuleRepository.php#L375)). The response includes the selected rule’s type and amount; the frontend calculates its monetary effect.

Markup-context and effective-markup responses are cached for five minutes. This means a changed admin rule may not be reflected immediately by clients or intermediaries using those responses.

### Currency conversion

The API’s `/api/v1/exchange-rates` endpoint proxies Frankfurter and caches successful exchange-rate responses for five minutes ([`ExchangeRateController.php`](../api/src/Controller/ExchangeRateController.php#L31)). Exchange rates are not stored in `database.sql`.

## 6. Frontend Price Display Implementation

### Events page

[`useEvents.ts`](../frontend/src/hooks/useEvents.ts#L13) normalizes upstream `min_ticket_price_eur` and `max_ticket_price_eur` from cents to major units. Separately, [`useEventMinPrices.ts`](../frontend/src/hooks/useEventMinPrices.ts#L7) calls `/v1/events/min-ticket-prices` and also divides returned ticket cents by 100.

The Events page converts real minimum ticket prices into the selected display currency and prefers those prices over the event-level EUR estimate. Its intended contextual rule lookup is performed by `useEventsListMarkup`, which can de-duplicate calls by sport/tournament/team context ([`useTicketEnhancements.ts`](../frontend/src/hooks/useTicketEnhancements.ts#L395)). However, the caller currently supplies event contexts only when `sport_type === 'soccer'` ([`EventsPage.tsx`](../frontend/src/pages/EventsPage.tsx#L124)). In every other case, including Rugby, the hook receives an empty list and there is no event markup in the resulting map.

When a rule is available, `EventsPage.formatPrice` adds it to the converted minimum price ([`EventsPage.tsx`](../frontend/src/pages/EventsPage.tsx#L187)). Its JSX also gates the entire price column on `event.min_ticket_price_eur > 0` ([`EventsPage.tsx`](../frontend/src/pages/EventsPage.tsx#L564)).

### Available Tickets page

[`useTickets.ts`](../frontend/src/hooks/useTickets.ts#L20) converts ticket `face_value` and `net_rate` from cents to major currency units. [`EventTicketsPage.tsx`](../frontend/src/pages/EventTicketsPage.tsx#L156) passes the event’s actual `sport_type`, tournament, team, and ticket IDs to `useEventEffectiveMarkups`. Its formatter converts the ticket base to the selected currency, calculates the effective markup, and adds it to the base ([`EventTicketsPage.tsx`](../frontend/src/pages/EventTicketsPage.tsx#L268)).

The shared calculator applies percentage markup to the display-currency base. For fixed markup, it treats the amount as USD and converts it to the display currency when a converter is supplied ([`ticketEnhancementsService.ts`](../frontend/src/services/ticketEnhancementsService.ts#L228)). The cart and checkout path also carry the effective markup and recalculate final prices ([`CartPanel.tsx`](../frontend/src/components/CartPanel.tsx#L118), [`EventTicketsPage.tsx`](../frontend/src/pages/EventTicketsPage.tsx#L407)).

## 7. Price Markup Calculation Logic

For a selected display currency:

- **Percentage:** `markup = converted base price × (percentage / 100)`; `final = converted base + markup`.
- **Fixed:** `markup = fixed USD amount converted to the display currency`; `final = converted base + converted markup`.

The event listing uses the lowest available ticket price after converting the per-currency minima to the selected currency, then adds a contextual markup if one was resolved. The available-ticket view applies the rule separately to each ticket.

### Reproduced Rugby example

For France vs Argentina, the provider’s lowest ticket was EUR 29.90. With USD selected, the event listing displayed `FROM USD 33.05`; the Available Tickets page displayed the corresponding ticket at `USD 36.35`. The active Rugby rule is 10%. The ticket-screen result is consistent with a 10% uplift on the converted USD base, rounded to two decimals. The Events listing result is the converted base without the 10% uplift.

The amount fields are not interchangeable across the two stores:

- Hierarchical percentage `markup_amount` is a percentage value (10 means 10%).
- Hierarchical fixed `markup_amount` is a USD amount.
- Legacy `ticket_markups.markup_price_usd` is the stored USD markup amount; `markup_percentage` separately records the percentage where applicable.

## 8. End-to-End Execution Flow

### Events page

```mermaid
flowchart LR
  A[Admin sport-level markup] --> B[(markup_rules)]
  C[XS2Event events] --> D[GET /v1/events]
  E[XS2Event available tickets] --> F[GET /v1/events/min-ticket-prices]
  D --> G[Frontend normalizes event price cents]
  F --> H[Frontend normalizes ticket minimum cents]
  B --> I[GET /v1/markup-context]
  I --> J[EventsPage context hook]
  H --> K[Convert minimum to selected currency]
  J --> K
  K --> L[Add resolved markup and display]
  M[EventsPage soccer-only caller gate] -. Rugby receives no context .-> J
```

### Available Tickets page

```mermaid
flowchart LR
  A[XS2Event tickets] --> B[GET /v1/tickets]
  B --> C[Normalize face_value cents]
  D[Event sport/tournament/team and ticket IDs] --> E[GET /v1/events/{id}/effective-markups]
  F[(markup_rules / ticket_markups)] --> E
  C --> G[Convert each ticket to selected currency]
  E --> G
  G --> H[Apply percentage or fixed markup]
  H --> I[Ticket, cart, and checkout display]
```

### Admin to customer price

```mermaid
flowchart LR
  A[HierarchicalMarkupManager] -->|POST /admin/markup-rules| B[MarkupRuleController]
  B --> C[(markup_rules)]
  C --> D[MarkupRuleRepository resolves effective scope]
  D --> E[Public markup endpoint returns rule]
  E --> F[Frontend calculation]
  F --> G[Customer price]
```

## 9. Football vs Rugby vs Other Sports

| Area | Football / Soccer | Rugby | Other sports |
|---|---|---|---|
| Active sport-level admin rule | Yes: 10% percentage | Yes: 10% percentage | Tennis: 10%; none found for other reviewed sports |
| Hierarchical admin support | Yes | Yes | Yes for sports in the known-sports list |
| Event-list markup lookup | Enabled when query type is exactly `soccer` | Not called; the caller passes an empty event list | Not called for Tennis or other non-Soccer types |
| Available-ticket lookup | Uses effective per-ticket endpoint and event context | Same generic flow; local API returned sport-level 10% | Same generic flow when a matching rule exists |
| Frontend markup calculation | Applied when rule is returned | Applied on ticket screen; omitted on Events page | Depends on rule; Tennis event listing has the same caller gate |
| Runtime result observed | The listing code path is active | Listing $33.05 vs ticket $36.35 for the reproduced event | No sport-level rule for remaining reviewed sports; no markup expected from these rules |

The API and hierarchy are not inherently Soccer-only. The decisive Soccer-only behavior is the Events page caller guard.

## 10. Bug Verification and Findings

### F-01 — Rugby markup omitted from Events page

- **Classification:** Confirmed Bug
- **Area:** Frontend Events page
- **Evidence:** Active Rugby sport rule is 10%; `GET /v1/markup-context?sport_type=rugby` and the event effective-markup endpoint resolve it. For France vs Argentina, the Events card showed `FROM USD 33.05`; the matching Available Tickets price showed `USD 36.35`.
- **Source:** [`EventsPage.tsx`](../frontend/src/pages/EventsPage.tsx#L124), [`useTicketEnhancements.ts`](../frontend/src/hooks/useTicketEnhancements.ts#L395), [`EventTicketsPage.tsx`](../frontend/src/pages/EventTicketsPage.tsx#L168), [`MarkupRuleRepository.php`](../api/src/Repository/MarkupRuleRepository.php#L518).
- **Root cause:** The Events page passes `eventListEntries` to the markup hook only for `sport_type === 'soccer'`. Rugby therefore has no resolved markup map; `formatPrice` adds zero.
- **Impact:** Rugby event summary prices understate the configured price by the applicable markup. The same caller gate affects Tennis and any other non-Soccer sport with an applicable context rule.

### F-02 — Native event minimum prices hidden when the event EUR estimate is null

- **Classification:** Confirmed Bug
- **Area:** Frontend Events page price rendering
- **Evidence:** Runtime event data for Scotland vs Japan had `min_ticket_price_eur = null`, while `/v1/events/min-ticket-prices` returned an available EUR minimum of 10,209 cents (EUR 102.09). The rendered event card had no price label.
- **Source:** [`EventsPage.tsx`](../frontend/src/pages/EventsPage.tsx#L564), [`useEventMinPrices.ts`](../frontend/src/hooks/useEventMinPrices.ts#L24), [`EventsController.php`](../api/src/Controller/EventsController.php#L212).
- **Root cause:** JSX gates price rendering on `event.min_ticket_price_eur > 0` before it calls `formatPrice`, despite `formatPrice` preferring the native minimum-ticket-price map.
- **Impact:** Some events with purchasable tickets do not show any Events-page starting price, so the configured markup cannot be seen there either.

### F-03 — Events context lookup cannot represent event/ticket overrides

- **Classification:** Potential Gap
- **Area:** Events summary pricing and rule resolution
- **Evidence:** The event-list endpoint resolves only team, tournament, or sport context. The ticket endpoint can resolve event/ticket-level rules and legacy ticket rows.
- **Source:** [`MarkupRuleRepository.php`](../api/src/Repository/MarkupRuleRepository.php#L518), [`MarkupRuleRepository.php`](../api/src/Repository/MarkupRuleRepository.php#L267), [`HierarchicalMarkupManager.tsx`](../admin/src/components/HierarchicalMarkupManager.tsx#L454).
- **Impact:** If an event or ticket override is configured, the Events-page starting price may not represent the lowest final ticket price even after the Rugby caller gate is corrected. No such override appeared in the observed three-rule hierarchy.

### F-04 — Legacy ticket-markup selector is Soccer-specific

- **Classification:** Potential Gap
- **Area:** Admin legacy per-event/per-ticket markup management
- **Evidence:** The legacy page’s tournament and team requests hardcode `sport_type=soccer`; the separate hierarchical manager supports multiple sports.
- **Source:** [`TicketMarkupManagement.tsx`](../admin/src/pages/TicketMarkupManagement.tsx#L164), [`TicketMarkupManagement.tsx`](../admin/src/pages/TicketMarkupManagement.tsx#L194).
- **Impact:** The legacy workflow may not allow admins to select Rugby entities to create or edit individual legacy markups. This does not explain the observed Rugby sport-level rule, and the supplied SQL dump has no legacy `ticket_markups` data rows.

### F-05 — Duplicate nullable markup scopes are not excluded by the current unique key

- **Classification:** Potential Gap
- **Area:** Database integrity / rule selection
- **Evidence:** The unique key spans `sport_type`, `tournament_id`, `team_id`, `event_id`, and `ticket_id`; the latter four are nullable. MySQL permits multiple unique-key rows when one or more indexed values are `NULL`. Context resolution selects one matching row with `LIMIT 1` and no deterministic secondary ordering.
- **Source:** [`database.sql`](./database.sql#L950), [`database.sql`](./database.sql#L1866), [`MarkupRuleRepository.php`](../api/src/Repository/MarkupRuleRepository.php#L518).
- **Impact:** Duplicate same-scope rules could make the chosen result ambiguous. No duplicate scope was observed in the supplied dump or live rule list; this is not the cause of F-01.

## 11. Gap Analysis

### What works

- The backend recognizes Rugby and resolves its active sport-level rule.
- The Available Tickets page sends the actual event sport and ticket IDs to the effective-markup endpoint.
- The frontend normalizes provider ticket prices from cents and applies the returned percentage or fixed markup.
- The Soccer Events-page context path is wired and can apply hierarchical context rules.
- The API separates source-price retrieval from markup lookup, making the source of each value identifiable.

### What does not work

- The Events page’s rule lookup is explicitly restricted to Soccer even though the hook, API, and admin hierarchy support other sports.
- The Events page suppresses a starting price when the event EUR estimate is absent, even if the separate native ticket-minimum endpoint has usable prices.
- The Events context endpoint cannot resolve event/ticket/legacy overrides, so its summary price is not guaranteed to match the minimum final price on the ticket screen.
- The legacy ticket-markup selector is hardcoded to Soccer.

### Scope and runtime caveats

- The observed local frontend uses `VITE_XS2EVENT_BASE_URL=http://rondoapi.local`; the Admin app’s `VITE_API_URL` is `https://api.rondosportstravel.com`. These base URLs differ. The admin rule list, supplied database dump, and local Rugby context response agreed during this investigation, but future local testing should ensure the admin and frontend are reading the intended same database.
- The first Rugby event opened during testing had no available tickets, so it was not suitable for a price comparison. The France vs Argentina event had available tickets and was used for the confirmed reproduction.
- The current public markup-context and effective-markup responses use five-minute HTTP caching. Currency rates also have five-minute caching and are cached in the frontend module for the browser session.
- Markup API failures can result in no effective rule being used: the frontend context service returns `null` on failure and the ticket hook clears its markup map. This is a resilience consideration, not what happened in the successful Rugby reproduction.

## 12. Recommended Fix Approach

Recommendations only; no changes were made.

1. **Remove the Soccer-only Events-page gate.** Pass the available event context entries through for every sport, letting the existing context resolver choose team, tournament, or sport rules. Preserve “no markup” when no applicable rule exists.
2. **Use native minima as a render condition.** Render a starting price when either the event estimate is positive or the native minimum-price map has a usable value. Keep the existing currency conversion/readiness checks.
3. **Align event summary semantics with the ticket page.** If the desired “From” price must reflect event/ticket overrides, compute the minimum final ticket price using the same effective rule resolution as the ticket page, rather than requesting only team/tournament/sport context.
4. **Unify or clearly separate the legacy admin workflow.** Make non-Soccer selection possible if individual legacy markup management is still required; otherwise document the hierarchical workflow as the supported cross-sport configuration path.
5. **Add deterministic scope uniqueness.** Ensure the database and upsert path enforce one rule per normalized hierarchy scope, including scopes with nullable ancestors.
6. **Keep caching in mind.** After a rule update, verify that both contextual and effective markup results refresh once their five-minute cache expires.

## 13. Testing Recommendations

- Compare Soccer and Rugby sport-level percentage rules on both Events and Available Tickets pages.
- Verify Tennis and each other configured sport; verify no markup for sports with no applicable rule.
- Include all-sports/general Events routes, not only routes with a `sport_type` query parameter.
- Test team, tournament, event, and ticket overrides against the precedence order, including a legacy ticket row.
- Use events with multiple ticket categories, currencies, unavailable stock, no available tickets, and `min_ticket_price_eur` absent while native minima exist.
- Verify that the event “From” price equals the minimum final ticket price when ticket/event overrides are enabled.
- Test percentage and fixed USD markups with USD and non-USD display currencies, including missing exchange rates and conversion failures.
- Test a price update during the five-minute cache window and after expiry.
- Add database tests for duplicate sport, tournament, and team scopes containing nullable identifiers.
- Regression-test the cart and checkout totals against the displayed Available Tickets prices.

## 14. Conclusion

The client-reported Rugby markup discrepancy is confirmed. A live 10% Rugby rule is resolved and applied on the Available Tickets screen, but the Events page only requests markup for Soccer. The reproduced Rugby starting price is therefore unmarked. There is also a separate confirmed condition that can hide an event starting price even when available ticket minima exist.

The recommended follow-up is to make the event-list path sport-agnostic, render prices from native minima when available, and define whether “From” must account for event/ticket-level overrides. This document is the analysis deliverable; no frontend, admin, API, database schema, database records, or configuration was changed as part of this investigation.
