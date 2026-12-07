# Package evaluation for the lead engine

**Status:** research and decision record for prompt D0. No dependency was added and `pubspec.yaml` is unchanged.
**Evaluated:** 7 December 2026 against the live pub.dev API (`/api/packages/<name>` and `/api/packages/<name>/score`), not from memory.
**Project baseline:** Dart SDK `^3.12.2`, Flutter 3.44.9, Android only, minimum SDK 21, release APK about 60.7 MB after C1.
**Policy applied:** "Client Hunt Mockups/README.md" §13 — package first, custom code only where no package qualifies: maintained, permissive licence, Android support, no unacceptable data-source terms, small footprint.

## How the table was built

For every package: latest version and publish date, publisher name as shown on pub.dev, licence string on the package page, likes, pub points out of 160, SDK constraint, and whether it ships native code (16 KB page relevance). "n/a" for 16 KB means pure Dart: there is no native library to align.

**Note on licences:** pub.dev reports `html` as "unknown" even though its repository is BSD-3-Clause; `dns_client` and `dio_cache_interceptor` show only "See LICENSE file". Those three are marked as they appear, not as assumed. `public_suffix` and `beautiful_soup_dart` are unusable for a different reason: their SDK constraint is `<3.0.0`, so they cannot resolve on Dart 3.12.

## 1. Decision table

| Capability | Chosen | Version / published | Publisher, licence | Signals | Reason |
|---|---|---|---|---|---|
| HTTP with timeouts, retries, cancellation | **dio** | 5.11.1, 2026-09-04 | flutter.dev / CFUG-adjacent, MIT | 160/160, 8,380 likes | Only mainstream client with first-class `CancelToken`, per-request timeouts and an interceptor chain for retry, rate limiting and caching. `http` 1.6.0 (BSD-3, 8,483 likes) is simpler but cannot cancel an in-flight search stream cleanly. |
| Concurrency pools | **async** (`Pool`) | 2.13.1, 2026-03-26 | dart.dev, BSD-3 | 150/160, 638 likes | Already in the transitive graph; `Pool` bounds parallel host fetches without new code. |
| Rate limiting / token bucket | **Custom** (~60 lines) | — | — | — | No maintained Dart package models *per-host* limits plus global daily caps plus `Retry-After`. Every candidate was a generic limiter that would need the same wrapper anyway. |
| Retry / backoff | **Custom** interceptor (~40 lines) | — | — | — | `dio_smart_retry` 7.0.1 (2024-10-22, 145/160, 315 likes) exists, but the engine needs per-source policies (never retry a 403, honour `Retry-After`, cap total attempts per search) that the package does not express. |
| Response caching with per-source retention | **Custom** on disk (`path_provider`) | — | — | — | Caching is a *legal* control here, not a performance feature: Google forbids caching, Geoapify allows it, OSM packs never need it. A generic HTTP-cache package would hide the retention decision. `dio_cache_interceptor` 4.1.0 (160/160) rejected for that reason, not for quality. |
| HTML parsing / CSS selection | **html** | 0.15.7, 2026-08-28 | dart.dev, page says "unknown" (repo BSD-3) | 150/160, 663 likes | The standard DOM + `querySelector`. `beautiful_soup_dart` 0.3.0 is stuck on SDK `<3.0.0` and cannot be used at all. |
| robots.txt parsing | **robots_txt** | 2.3.1, 2024-11-17 | MIT | 150/160, 4 likes | Small, pure Dart, does the RFC 9309 group matching. Low popularity is acceptable for a 300-line parser; a custom parser is the fallback if it mis-handles wildcards (verify in D1). |
| URL parsing and registrable domain | **Custom** (Dart `Uri` + a small suffix table) | — | — | — | `public_suffix` 3.0.0 is SDK `<3.0.0` (dead). `url` 2.0.0 is discontinued. A bundled full public-suffix list is MPL-2.0 data with a monthly update job; a curated table covering launch markets (`co.in`, `com.au`, `co.uk`, …) is enough for dedupe and can grow. |
| Phone parsing, E.164, line type | **phone_numbers_parser** | 9.2.5, 2026-12-07 | MIT | 160/160, 278 likes | Pure Dart, its own metadata, published *today*, supports India mobile/fixed-line/toll-free classification and E.164 formatting. No native library, so 16 KB pages are not a concern. |
| (alternative) libphonenumber binding | rejected: `flutter_libphonenumber` | 2.8.4, 2026-07-19 | MIT | 140/160, 192 likes, SDK `^3.9.2`, Flutter `>=3.41.0` | Ships native libphonenumber; duplicates metadata, adds per-ABI size, and its 16 KB alignment would have to be verified on the built `.so`. No accuracy advantage for Indian numbers. |
| Email syntax validation | **email_validator** | 3.0.0, 2024-06-21 | MIT | 160/160, 1,229 likes | Correct, small, stable; validation semantics have not changed since 2024. Role/disposable/domain-match rules are ours anyway. |
| MX lookup | **Custom DoH client** over dio | — | — | — | `dart:io` has no MX lookup (`InternetAddress.lookup` is A/AAAA only). `dns_client` 1.3.1 (2026-01-06, 140/160, 16 likes, licence "See LICENSE file") is the only maintained pure-Dart DNS package; its DoH support and resolver terms must be confirmed in D1. A ~60-line DoH JSON client lets us choose and disclose the resolver. |
| Disposable / role address detection | **Custom** with a bundled domain list | — | — | — | Data problem, not a code problem. The list's licence must be recorded before bundling (UNVERIFIED today). Role detection is a short prefix list (`info`, `sales`, `contact`, `admin`, `support`, `enquiry`). |
| Fuzzy matching for dedupe | **string_similarity** | 2.2.0, 2026-04-04 | MIT | 160/160, 129 likes | Jaro-Winkler and Dice are exactly what name dedupe needs. `fuzzywuzzy` 1.2.0 (2024) is stale; `rapidfuzz` 0.1.1 has 3 likes and is too young to trust. |
| Diacritics / text folding | **Keep existing** `SavedQueryEngine.foldText` | in-repo | — | tested | The app already folds Latin diacritics and the same function builds `search_text`/`name_fold` in SQLite. Adding `diacritic` 0.1.6 (BSD-3, 292 likes) would create two folding rules and break the engine/SQL parity tests. Revisit only if non-Latin markets are added. |
| CSV writing | **Keep existing** export writers | in-repo | — | — | B6 already writes CSV/XLSX/PDF/VCF and is covered by tests. `csv` 8.0.2 (MIT, 2026-12-06) is the package to adopt if the writer is ever replaced. |
| JSON | **dart:convert** | SDK | — | — | No package needed. |
| JSON-LD / microdata extraction | **Custom** on `html` | — | — | — | schema.org `LocalBusiness` is a small, well-known shape; a generic JSON-LD package adds a parser we would still post-process. ~80 lines for `telephone`, `email`, `address`, `openingHours`, `sameAs`. |
| Complete lead/place search package | **None exists** | — | — | — | See §3. |

## 2. What must be custom, and why

| Area | Custom because |
|---|---|
| Source adapters | Each source has different field names, licence duties and failure modes. A generic "places SDK" would hide the retention rules that D0 exists to enforce. |
| Rate limiting and quotas | Limits are per host, per source, per day and per user; no package models that combination. |
| Caching and retention | Retention is a legal obligation (30 days for some sources, forever for others, never for Google). It must be explicit code with tests. |
| Deduplication and confidence | Product rules: name similarity + phone digits + registrable domain + address token overlap, with a visible confidence score. No package knows these weights. |
| Email validation policy | Syntax (package) is the easy part; role, disposable, domain-match, MX and "found on URL" provenance are policy. |
| Contact extraction from HTML | Business sites are messy and inconsistent; `mailto:`/`tel:`/`wa.me` plus visible text plus JSON-LD, with per-site caps. |
| Query parsing ("dentists in Ahmedabad") | Niche/city vocabulary, category mapping and the existing `SearchRequest` contract are app-specific. |

## 3. Packages that claim to be a complete lead search

Checked because the owner asked that a package be the first choice if one fits.

| Package | What it is | Why it does not fit |
|---|---|---|
| `google_places_flutter` 2.1.1 (2025-08-21, 130/160, 100 likes) | UI widget over Google Places | Wraps Google Places, so every D0 conclusion about Google's storage ban applies; it is a picker, not a lead engine. |
| `flutter_google_places` 0.3.0 (2021-04-06, SDK `<3.0.0`) | Older Google Places wrapper | Does not resolve on Dart 3.12, unmaintained. |
| Places/B2B "lead finder" packages on pub.dev | Search, scraping or vendor SDKs | No package found that combines a lawful listing source, contact enrichment, dedupe and export. **(c) UNVERIFIED:** a broader sweep of pub.dev search terms could surface something obscure, but nothing with maintenance and licence signals worth adopting was found. |

**Conclusion:** the engine is ~90% custom code over four small, well-maintained packages (`dio`, `html`, `phone_numbers_parser`, `string_similarity`) plus `async` and `robots_txt`. That is the correct outcome under the README policy: the packages cover parsing and transport; the product logic is ours.

## 4. Footprint and dependency discipline

- **One HTTP stack only.** `dio` replaces nothing today because the app has no HTTP client; `http` is not added alongside it.
- **No native libraries added.** Every chosen package is pure Dart, so no new `.so`, no per-ABI APK growth, and no 16 KB page question. `flutter_libphonenumber` was rejected partly for this reason.
- **No second database.** Caching uses files under the app documents directory (`path_provider`, already present); the SQLite/Drift store stays the only database.
- **Estimated size impact:** well under 1 MB of Dart code and data, excluding any bundled place packs (a data decision, not a package one).
- **Already-present dependencies used without change:** `path_provider`, `path`, `async` (transitive), `dart:convert`, `dart:io`.

## 5. Versions to pin in D2/D3

`dio: ^5.11.1`, `html: ^0.15.7`, `phone_numbers_parser: ^9.2.5`, `string_similarity: ^2.2.0`, `robots_txt: ^2.3.1`, `email_validator: ^3.0.0`. Caret ranges are consistent with the rest of `pubspec.yaml`; the lockfile pins exact versions.
