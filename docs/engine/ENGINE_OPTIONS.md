# Engine architecture options and launch recommendation

**Status:** decision record for prompt D0. No engine code, dependency or app behaviour was changed.
**Inputs:** `docs/engine/DATA_SOURCES.md` and `docs/engine/PACKAGES.md`, both read 7 December 2026.
**Not legal advice.** The recommendation below is an engineering position; the legal questions in §9 need a lawyer.

---

## 1. What the engine must produce

The UI contract already exists in `lib/domain/repositories/lead_search_engine.dart`: `SearchRequest` in, `Stream<SearchEvent>` out, with `SearchStage` (`querying`, `parsing`, `enriching`, `validating`, `deduplicating`), `SourceStatus`, `SearchSummary` and terminal `SearchCompleted`/`SearchFailed`. Today it is implemented by a fake. D0 chooses the data behind it.

The `Lead` model and the mockup README §7 already mark rating, review count and "open now" as **Maps only** and require them to be hidden for other sources. That design decision is what makes a non-Google engine possible at all.

---

## 2. Option A — fully on-device engine (recommended)

**Sources.** Overture Places city packs built from a pinned monthly release (CDLA-Permissive-2.0, Foursquare-sourced rows Apache-2.0), stored as compact SQLite files — bundled for the first cities, downloaded from static storage for the rest — plus the business's own website for email/phone enrichment.

**How a search works.** The query is parsed to a niche and a city, the city pack is queried locally (category + text + radius), and only the enrichment step touches the network, fetching a handful of pages from each business's own site.

| Screen | What it can truthfully show |
|---|---|
| Results | name, category, area/city, phone (when present), website, email count, social-link count, confidence, "unverified" notice |
| Lead Detail | address, coordinates, phones with type labels, emails with source URL, website, social links found on the site, hours when the dataset has them |
| Not shown | rating, review count, open now, Google-style photos, "verified" anything |

**Effect on promises the UI already makes.** Rating/review sorts and the `minRating`/`minReviews` filters have no data and must be hidden. Open-now is unavailable. Social *sources* do not exist; social *links from the business's own site* do. Deep search becomes the headline feature because it is the only way emails appear. Max 50/200 results is a display cap, not a supply guarantee: a small city may have fewer than 50 dentists. The daily limit works unchanged.

**Legal / Play risk.** Low. The data licence permits storage, modification and redistribution with attribution; the crawl reads pages the business publishes for contact. Residual risks: Overture's per-record source licences must be honoured, and named individuals' contact details remain personal data under DPDP/GDPR.

**Cost.** ₹0 in API fees. Static hosting and pack builds cost cents per month. At 100, 1,000 or 10,000 searches/day the marginal cost stays ~$0; the real cost is a monthly rebuild job and 20–40 MB of downloads per active city set.

**Engineering size.** ~6–8 prompts (pack builder, loader, local search, normalization/dedupe, enrichment, validation, copy changes, tests).

**Main failure modes.** (1) Overture's India contact fill-rate is unmeasured — if a city pack has few phones, the product looks empty. (2) Data is one to two months old. (3) City coverage is finite: a user searching an unbuilt city gets a clear "not available yet" state. (4) A permanently closed business can appear (mitigated by `operating_status` and `confidence`).

---

## 3. Option B — on-device engine plus a thin backend

**Sources.** The same crawl, but listings come from a live API — Geoapify's OSM Places (free 3,000 credits/day, 1 credit per 20 results) or a server-side Overture/OSM database — through a serverless function that holds the key, caches per source rules, enforces quotas and can do DNS/MX checks.

**What it adds.** A key that cannot be extracted from the APK, national coverage without packs, fresher listings, server-side MX checks, and one place to change providers.

**What the server would see and store.** The search query, the client IP, and timing. It needs no account and no contact data: results can stream back without being logged. Design rule: no query text in logs, IP kept only as a hashed rate-limit counter, no analytics on search terms.

| Volume | Searches/month | Place credits/day | Infrastructure | Monthly cost |
|---|---|---|---|---|
| 100 searches/day | ~3,000 | ~100 | Cloudflare Workers free tier | **$0** |
| 1,000 searches/day | ~30,000 | ~1,000 | Workers free/paid + Geoapify free | **$0–5** |
| 10,000 searches/day | ~300,000 | ~10,000 | Workers paid + Geoapify paid | **~$64** ($59 Geoapify + $5 Workers) |

For comparison, the same volume on Google Places (India, Enterprise SKUs, ~$0.13/search): 100/day free, 1,000/day ≈ $2,600/month before credits, 10,000/day ≈ $25,900/month — and still not permitted for export.

**Legal / Play risk.** Low–medium. Geoapify's free plan needs written confirmation for commercial production use (DATA_SOURCES §B). ODbL attribution and share-alike still apply to OSM-derived data. The privacy policy and Data safety form must declare the backend.

**Engineering size.** ~10–12 prompts (everything in A, minus packs, plus server, client, key handling, deployment, monitoring).

**Main failure modes.** A vendor price or policy change; a backend outage becomes "no search at all"; the owner now operates a service; Play's data-safety declaration must stay accurate.

---

## 4. Option C — licensed vendor as the main source

**Sources.** Hunter or Apollo (or a negotiated OEM agreement) for contacts, with listings from the vendor's own graph. **This is the only route to verified emails and large-scale person-level data.**

**Reality check.** Apollo forbids resale and customer-facing integration without a separate agreement; Hunter permits embedding but forbids cloning its core product. Neither publishes an India-specific coverage figure. Commercial terms are enterprise-shaped, and per-search cost dominates (~$10–$100 per 1,000 searches is the order of magnitude; **(c) UNVERIFIED** for both vendors).

**Effect on the UI.** Rating/reviews still absent. Email availability improves sharply. Cost makes the current ₹299/month Pro price unviable without re-pricing.

**Legal / Play risk.** Medium: contractual rather than statutory, but a vendor audit or termination is a business-ending event for a paid feature.

**Engineering size.** ~4–5 prompts (thin client, entitlement, error handling) — the smallest build, the largest bill.

**Main failure modes.** Contract limits, per-seat pricing, vendor data-accuracy complaints landing on ClientHunt, no ability to export what the user paid for.

---

## 5. Option D — hybrid: compliant free core, paid sources behind Pro

Launch A (or B), then add a paid source for Pro only: Geoapify paid tier for freshness, Brave for discovery, or a vendor for verified emails. The free tier keeps working with the same fields and the same honesty; Pro adds *more and fresher*, never *different legal status*.

**Effect on Pro.** This is the only version where the existing Pro price can survive, because the marginal cost is carried by the users who pay.

**Engineering size.** ~12–14 prompts (A plus entitlements, metering, per-source Pro routing, cost caps).

**Main failure modes.** Two data qualities in one list (free vs Pro leads look different); cost overrun if Pro usage is unmetered; complexity in the source-status UI.

---

## 6. Comparison

| | A: on-device | B: thin backend | C: vendor | D: hybrid |
|---|---|---|---|---|
| Launch sources | Overture city packs + business sites | Geoapify/OSM API + business sites | Vendor graph | A/B core + paid tier |
| Phone | yes, where data has it | yes | yes | yes |
| Email | crawl only | crawl only | vendor-verified | both |
| Rating / reviews / open now | no | no | no | no (no free source with storage rights) |
| Social links | from business site | from business site | from business site | from business site |
| National coverage at launch | only built cities | yes | yes | tiered |
| Freshness | 1–2 months | days | days | mixed |
| Cost at 10,000 searches/day | ~$0 + hosting | ~$64/month | enterprise, **(c) UNVERIFIED** | ~$64 + vendor |
| Needs a server | no (static hosting only) | yes | no | yes |
| Legal risk | **low** | low–medium | medium | low–medium |
| Play risk | low | low | low | low |
| Engineering | 6–8 prompts | 10–12 | 4–5 | 12–14 |
| Biggest failure | India fill-rate unknown | vendor dependency | price | two-tier quality |

---

## 7. Recommendation

**Launch with Option A: an on-device engine over Overture Places city packs, enriched by crawling the business's own website.** Add Option B only if D1 shows the packs cannot cover enough of India or the data is too stale to sell; the client interface does not change either way, so this is a reversible decision.

**Why not the obvious alternatives.** Google Places is prohibited for this use (DATA_SOURCES §A). Public OSM instances are prohibited for commercial apps and returned 10–33% phone coverage in the one city measured. Social sources cannot be delivered at all. A vendor at launch would put a per-search cost under a ₹299/month product before there is revenue.

**Staged plan.**

1. **Launch (D1–D7):** free core. Overture packs for a measured set of cities, deep search for emails, no ratings, no social sources, no backend. Pro = deep search, 200 results, no-website filter, unlimited saved, ad-free.
2. **After launch evidence (D8):** if users search cities without packs, add the thin backend for live listings — same `LeadSearchEngine`, new data adapter.
3. **Pro expansion (D9+):** a paid vendor or Geoapify paid tier behind Pro, only after the price and the metering exist.

**The first task of D1 is not code: it is measuring Overture's India coverage** on the same three cities and three niches used here, plus phone/email/website fill rates. If those numbers are close to OSM's, the recommendation changes to B before an engine is written.

---

## 8. Minimum viable pipeline

| Stage | Work | `SearchStage` | Network |
|---|---|---|---|
| 1 | Parse `SearchQuery` into niches, city, country; resolve city pack | — (before `SearchStarted`) | pack download only, once |
| 2 | Filter the pack by category, text match, radius, `maxResults` | `querying` | no |
| 3 | Normalize name/category/address; build the dedupe signature | `parsing` | no |
| 4 | Deep search only: fetch up to 4 pages per business site (robots first) | `enriching` | yes |
| 5 | Validate phones (E.164 + line type), emails (syntax, role, disposable, optional MX), compute confidence | `validating` | MX only if enabled |
| 6 | Merge duplicates, sort, cap, emit | `deduplicating` | no |

**Event mapping.** `SearchStarted(sources: [maps])` once the pack is open (rename the source in copy, not in the enum, in D2). One `SearchProgress` per stage entry, with `sourceStatuses` and `leadsFoundSoFar`. `SearchPartialResults` every ~20 validated leads so the list renders while enrichment continues. Exactly one `SearchCompleted` with `SearchSummary(total, withEmail, withPhone, duration, perSource)` or `SearchFailed` with a typed `SearchError`. Cancellation aborts the HTTP client and emits `cancelled`.

**Honest degradation.** If enrichment fails for every site, the search still completes with listings and `SourceResult(status: done, message: 'Website details unavailable')`; no zero-rating, no empty "verified" badge.

---

## 9. Data quality plan

**Normalization.** Trim/collapse whitespace; strip legal suffixes only for matching (never for display); canonicalize category through a niche→category map; parse address into area/city/state/pin with a country whitelist; store the original strings alongside the normalized ones.

**Validation.** Phone: parse with `phone_numbers_parser` using the country default, require a valid national number, classify mobile/fixed/toll-free, reject short codes. Email: syntax via `email_validator`, reject role-address guess lists only as a *flag* (never delete `info@`), flag disposable domains, check MX only in deep search and only for the lead's own domain, require `found_on_url` provenance.

**Confidence (0–100), computed not asserted.** Base 40 for a listing; +15 phone present, +10 email present, +10 website reachable, +10 domain matches email domain, +10 two sources agree on name and phone, +5 hours present; −20 name-only record, −30 `operating_status: permanently_closed`. Never shown as a percentage that implies verification — the UI shows "High/Medium/Low detail".

**Dedupe.** Signature = folded name + last 7 phone digits (or registrable domain) + first address token. Jaro-Winkler ≥ 0.92 on names plus one matching contact point merges; merged leads keep the best confidence and union of contacts with provenance.

**"Unverified" honesty.** Every contact point shows where it came from ("Found on their website"). The existing strings stay: "Public contact details", "Found on a public page, not verified." No green tick, no "verified" verb.

**Freshness.** Each lead carries `discoveredAt` and the pack's release date; Lead Detail says "Listing data from November 2026" when the pack is older than 60 days.

---

## 10. Test strategy

- **Recorded fixtures only.** A `test/engine/fixtures/` tree of HTML pages, pack slices and HTTP transcripts; tests never touch the network. One opt-in manual script (not part of `flutter test`) refreshes fixtures.
- **Contract tests.** The existing `LeadSearchEngine` contract suite runs against both the fake and the real engine: exactly one terminal event, ids echoed, cancellation, no event after terminal, partial results monotonic.
- **Golden query set.** ~12 queries ("dentists in Ahmedabad", "cafes in Mumbai", "gyms in Jaipur", a no-result niche, a boundary radius, a diacritic name) with expected *properties*, not exact lists: at least N results, every result has a city, no duplicate signatures, no invalid phone, deterministic order.
- **Offline determinism.** Same pack + same fixtures = byte-identical `Lead` list and confidence scores across runs; a test asserts it.
- **Accuracy sample.** 50 leads drawn from the golden queries, checked by hand: is the phone dialable and the business's? Is the email on the business's own domain? Record phone precision (target ≥ 95%), email deliverable-domain rate (target ≥ 90%), and the false-positive count. Store the *counts*, never the sampled contacts.
- **Regression guard.** A pack-loading test pins the schema and fails if a pack lacks required fields.

---

## 11. Observability without personal data

Local, on-device counters only: searches run, median duration per stage, enrichment success rate per host, validation rejection counts, pack version, engine errors by `SearchErrorType`. No query text, no business names, no phone/email values, no URLs with query strings, no user identifiers. If crash reporting is added later, it must strip the lead and query payloads; Data safety must then declare it.

---

## 12. Changes the recommendation implies for the existing app

**UI copy and features**
- Rename the "Maps" source to "Listings" (the data is not Google Maps, and calling it Maps would misrepresent the source). Remove the four social source chips and the `reasonSocialSources` paywall line.
- Reword `reasonSocialProfiles`/`benefitSocialProfiles` to "Social links found on business websites" — links still exist, platform search does not.
- Hide rating, review count, "open now", `minRating`/`minReviews` filters and rating/review sorts for launch data (README §7 already defines this behaviour).
- Results notice stays "Contact details are sourced publicly and unverified."
- Add "Data from November 2026" freshness line in Lead Detail.

**Entitlements**
- `canUseSource` returns false for all social sources (kept in the enum for a later licensed source).
- `socialProfilesVisible` still gates links, now sourced from websites.
- Deep search, 200 results, no-website filter, saved/list limits, daily limit: unchanged. Consider raising the Free daily limit only if supply, not cost, is the constraint.

**Policies**
- Privacy policy: what is stored on the device (the user's leads and notes), what leaves it (requests to business websites and the static pack host), no account, no analytics on search terms, retention until the user deletes or uninstalls, contact address, DPDP rights wording.
- Terms: accuracy disclaimer, acceptable use (no bulk unsolicited messaging, no resale of exported data), third-party data attribution, limitation of liability.
- Play Data safety: no collection or sharing *if* the app truly stores everything locally and logs nothing server-side; revisit the moment a backend or crash reporter is added.
- In-app guidance for users who message leads: "Contact only businesses you may lawfully contact. Consent and DLT registration rules apply to bulk SMS and calls in India."
- Attribution screen: Overture Maps Foundation and its sources (CDLA-Permissive-2.0), Foursquare NOTICE if OS Places rows are used, and ODbL/OpenStreetMap only if an OSM-derived pack is ever added. Keep it next to the existing open-source licences page.

**Not changed by D0:** `pubspec.yaml`, `lib/`, `test/`, Android files. All of the above belongs to D2 onward.
