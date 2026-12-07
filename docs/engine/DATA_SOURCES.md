# Data sources for the ClientHunt lead engine

**Status:** research and decision record for prompt D0. No application code was changed.
**Research date:** 7 December 2026. Every clause, price and quota below was read on that date at the URL given.
**This is not legal advice.** It is an engineering reading of public terms, licences and policies. A qualified lawyer, ideally one who practises Indian technology and data-protection law, should review the chosen sources before the app is published.

## How to read this document

Each finding is marked as one of:

- **(a) Document says** — a direct reading of the provider's own text, quoted or closely paraphrased, with a link.
- **(b) Interpretation** — my reading of what that text means for ClientHunt. Reasoned, not authoritative.
- **(c) UNVERIFIED** — I could not confirm it from a live source. Never treated as a fact in a decision.

Quotations are kept under 25 words and only where the exact wording decides the question.

## 0. Method and its limits

- Only public, official pages were read: provider terms, service-specific terms, licence texts, pricing pages, developer policy pages and government notifications.
- **Network tests:** three Overpass requests were attempted against the main instance and two mirrors (one usable). Total: 8 requests across three hosts, one at a time, descriptive `User-Agent` `ClientHunt-D0-research/1.0`, no credentials. No social platform, Google Search, Google Maps page, or any page behind a login was fetched or scraped.
- One coverage test produced usable data (Ahmedabad). Two cities could not be measured because the public instances were at capacity or serving a broken database. That is reported, not hidden, and it is *not* evidence about any other dataset.
- Prices are quoted as published. Where a provider publishes only USD, the USD figure is given; no exchange rate is invented. Indian GST is excluded everywhere.

---

## 1. The five findings that decide the architecture

1. **The product's core act — keeping a lead forever in a local CRM and exporting it — is exactly what most maps APIs forbid.** Google's terms ban saving business names and addresses; Yelp forbids building a business database; HERE and TomTom time-limit caching. Any source must be judged on *permanent storage and export*, not on whether it returns data.
2. **The free sources that do allow permanent storage are open datasets, not APIs.** Overture Places (CDLA-Permissive-2.0 / Apache-2.0) and Foursquare OS Places (Apache-2.0) permit storage, modification and redistribution with attribution and no share-alike. They are bulk files, so they need a build step, not a request.
3. **OSM's public instances are not an app backend.** The main Overpass server states commercial app use is against its policy; Nominatim caps at 1 request/second and requires apps to be able to switch endpoints. OSM is viable only as a bulk extract or through a commercial OSM host.
4. **Contact data, not listings, is the scarce resource.** In the one city I could measure, 10–33% of OSM places had a phone and 5–20% a website. A listings source alone will not fill the Lead Detail screen; crawling the business's own site is the only compliant way to add email.
5. **Social search cannot be delivered compliantly.** Meta, Instagram, LinkedIn and X all prohibit automated collection, and no official API offers keyword-plus-location search of business accounts. The Pro "social sources" promise has to change.

---

## A. Google Maps Platform — Places API (New)

**Data provided.** Business name, formatted and structured address, coordinates, place ID, types/categories, business status, rating, review count, price level, opening hours, website, international/national phone, and some social/`wa.me` links where Google holds them. Reviews are available through Place Details with the Enterprise SKU. Email is not provided.

**Access.** REST/JSON Places API (New): Text Search, Nearby Search, Place Details. Also client SDKs.

**Authentication and cost (India).** API key in a Google Cloud project with billing; place IDs are free to store. Published India rates read 7 Dec 2026: Text Search Pro 35,000 free calls/month then **$9.60 per 1,000**; Text Search Enterprise 7,000 free then **$10.50 per 1,000**; Place Details Enterprise **$6.00 per 1,000**; Essentials 70,000 free. Global list prices differ (Text Search Pro $32, Enterprise $35 per 1,000). Source: <https://mapsplatform.google.com/pricing/> (read 2026-12-07).
**Interpretation:** one ClientHunt search of 20 results plus 20 details is roughly **$0.13**, i.e. about **$130 per 1,000 searches** on the Enterprise SKUs. The monthly free credits do not change the legal conclusion below.

**Rate limits and quotas.** Per-project QPS quotas set in the console; a monthly free tier per SKU. Not the constraint here.

**India coverage and freshness.** Strongest of any candidate: Google's own POI base, continuously updated, with ratings that no free dataset has. *(Evidence: the existence and India pricing of the Enterprise SKUs, not an independent coverage measurement.)*

**The clauses that decide it (a):**
- **No scraping / no export.** "Customer will not export, extract, or otherwise scrape Google Maps Content for use outside the Services." The examples include "(iii) copy and save business names, addresses, or user reviews". Source: Google Maps Platform Terms of Service §3.2.3(a), <https://cloud.google.com/maps-platform/terms> (read 2026-12-07).
- **No caching.** "Customer will not cache Google Maps Content except as expressly permitted under the Maps Service Specific Terms." §3.2.3(b), same URL.
- **What caching is allowed.** Places API: latitude/longitude "for up to 30 consecutive calendar days, after which Customer must delete" — nothing about names, phones, websites or ratings. Source: Maps Service Specific Terms §15.3, <https://cloud.google.com/maps-platform/terms/maps-service-terms> (read 2026-12-07).
- **Only the ID may be kept.** "Customer may cache the Google ID values from the Services that return such field" — e.g. `place_id` from Places API. §A.3, same URL.
- **No substitute or directory service.** The same section forbids using the Core Services "in a listings or directory service" or to build a substitute for Google Maps.

**Attribution.** Google attribution and branding required per the Maps documentation, including on any map display; not optional and not removable (§3.2.2 and Places UI Kit §16.4).

**Use inside a paid app that exports leads?** **No.** ClientHunt's save-and-export flow is the prohibited act itself, not a grey area. A CRM that keeps the lead after the search cannot be built on Places data under these terms.

**Backend needed?** Not for the API, but a backend does not cure the licence problem: the restriction follows the content, not the caller.

**Risk: legal high, platform/Play medium.** Google enforces by audit, suspension and indemnity (§4, §5, §14). Misuse also weakens the app's position if a business complains about how its data was obtained.

**Verdict: not usable.** Deciding clause: "copy and save business names, addresses, or user reviews" (§3.2.3(a)). This is the single most important finding in D0, because the current UI is modelled on Google-style data.

---

## B. OpenStreetMap (ODbL) via Overpass and Nominatim, and OSM-based hosts

**Data provided.** Name, category tags, address tags, coordinates, opening hours, `phone`, `contact:phone`, `website`, `contact:website`, `email`, `contact:email` — where a mapper added them. No ratings, reviews or reliable "open now".

**Licence (a).** ODbL 1.0: attribution to OpenStreetMap and "ShareAlike" on any *Derivative Database* that is publicly used. Source: <https://www.openstreetmap.org/copyright>, <https://opendatacommons.org/licenses/odbl/1-0/> (read 2026-12-07).
**(b) Interpretation:** keeping a user's saved leads is a database derived from OSM. If the app only ever distributes it to the user who made it, the practical share-alike exposure is small, but a bundled extract that we ship is a redistributed derivative database and must carry the ODbL notice and be offered under ODbL. This is exactly the point a lawyer should confirm.

**Public instances — what they say (a).**
- Main Overpass instance: "This server is for use by the OSM community only." and "Usage in commercial apps and websites is against the usage policy in pretty much all cases." Source: <https://wiki.openstreetmap.org/wiki/Overpass_API> and <https://www.fossgis.de/arbeitsgruppen/osm-server/nutzungsbedingungen/> (read 2026-12-07).
- The Private.coffee mirror (formerly kumi.systems) says the opposite: "Feel free to use our service in any project, there is no rate limit in place", asking for advance notice only for large projects. Same wiki page. It is a volunteer service with no SLA: my own test found it serving a database dated **2026-05-31** and intermittently returning a missing-database error.
- Nominatim: maximum 1 request/second, no bulk geocoding, and apps "must be able to switch to another Nominatim instance" — a public instance cannot be a fixed backend. Source: <https://operations.osmfoundation.org/policies/nominatim/> (read 2026-12-07).

**Coverage test (this is measurement, not assumption).** Query: all `amenity=dentist`, `amenity=cafe` and `leisure=fitness_centre` inside a city bounding box, `out tags`, one request per city, 60 s timeout.

| City | Result | Dentists | Cafes | Gyms |
|---|---|---|---|---|
| Ahmedabad (22.90–23.13 N, 72.45–72.68 E) | 76 places total | 20 places, phone 10%, website 5%, email 5% | 41 places, phone 12%, website 12%, email 2% | 15 places, phone 33%, website 20%, email 7% |
| Mumbai | **not measured** — mirror returned a database error (three attempts) | — | — | — |
| Jaipur | **not measured** — main instance at capacity (HTTP 502, three attempts) | — | — | — |

Also measured for Ahmedabad: opening hours on 17–27%, `addr:street` on 20–33%. Note the date stamp of the mirror's data: 31 May 2026, i.e. more than six months stale at the time of reading.

**(b) Interpretation:** even if the licensing were settled, OSM alone cannot be the launch engine. A "Dentists in Ahmedabad" search returning 20 listings of which 2 have a phone number is not the product the UI promises. The same test is the right first task for any candidate dataset (see D1).

**Hosted OSM alternatives (a/b).**
- **Geoapify** (<https://www.geoapify.com/pricing/>, <https://www.geoapify.com/terms-and-conditions/>, read 2026-12-07): OSM-derived Places API; free plan **3,000 credits/day**, 5 req/s; Places cost **1 credit per 20 results**; paid from **$59/month** for 10,000 credits/day; commercial use allowed with "Powered by Geoapify" plus OSM attribution. Its own pages say results may be cached, stored and redistributed; its terms body is narrower and its FAQ asks production users of the free plan to contact them. **(c) UNVERIFIED:** whether the free plan is cleared for a commercial production app without written confirmation. Treat as "confirm in writing, or budget $59/month".
- **LocationIQ** (<https://locationiq.com/pricing>, read 2026-12-07): free tier ~5,000 requests/day, paid from ~$0.50/1,000; same OSM storage caveats. Suitable as a fallback geocoder, not evaluated further.
- Photon/self-hosted Nominatim: same ODbL duties, plus a server to run. That is Option B territory.

**Verdict for OSM: usable with conditions, as a bulk extract or through a paid OSM host; not usable through the public instances.** Deciding clause: "Usage in commercial apps and websites is against the usage policy in pretty much all cases."

---

## C. Open place datasets: Overture Places and Foursquare OS Places

### C1. Overture Maps — Places

**Data provided (a).** Per the schema (<https://docs.overturemaps.org/schema/reference/places/place>, read 2026-12-07): `names`, `taxonomy` (primary category plus hierarchy), `addresses[]` (freeform, locality, region, postcode, country), point `geometry`, `phones[]`, `emails[]`, `websites[]`, `socials[]`, `brand`, `confidence` (0–1), `operating_status` (including permanently closed), and `sources[]` with per-source licence. No ratings, reviews, or real-time open state.

**Licence (a).** Places is published under **CDLA-Permissive-2.0**, with Foursquare-sourced records under **Apache-2.0**; the places theme "contains no OpenStreetMap data and carries none of the share-alike obligations of the ODbL". Source: <https://docs.overturemaps.org/guides/places>, <https://docs.overturemaps.org/attribution> (read 2026-12-07). Redistribution and commercial use are permitted with licence and attribution notices.

**Size and cadence (a).** Monthly releases; the November 2026 release has roughly 88–90 million places, of which Meta contributes about 61.3 million and BrightQuery about 16.8 million. Sources: the places guide and release notes at <https://docs.overturemaps.org/> (read 2026-12-07). Public releases are retained for about 60 days, so a build must pin a release and host its own derived packs.

**Access.** Bulk Parquet/GeoParquet on cloud storage; query engines read it directly (DuckDB, Athena, Spark).

**India coverage.** **(c) UNVERIFIED.** No published India count or contact fill-rate. This is the single most important measurement for D1.

**Verdict: usable — the strongest free option.** Deciding fact: permissive licence plus phones, emails, websites and socials in one schema.

### C2. Foursquare OS Places

**Data provided (a).** `fsq_place_id`, name, lat/lng, address, locality, region, postcode, country, category, `tel`, `website`, `email` (where known), social handles, hours, and closed flags. Schema: <https://docs.foursquare.com/data-products/docs/places-os-data-schema> (read 2026-12-07).

**Licence (a).** Apache-2.0 with a NOTICE requiring attribution to Foursquare and a copy of the licence. Source: <https://opensource.foursquare.com/places-notice-txt> (read 2026-12-07).

**Size and cadence (a).** 109,577,627 POIs in the November 2026 release, with monthly changelogs. Source: <https://docs.foursquare.com/data-products/docs/fsq-os-places-release-notes> (read 2026-12-07).

**Access.** Foursquare Places Portal, Iceberg catalog with access tokens (the old public S3 bucket is gone). Free, but it needs an account and a build job.

**India coverage.** **(c) UNVERIFIED**, and the portal gating makes an ad-hoc test harder than Overture's public files.

**Verdict: usable with conditions** (account + Iceberg pipeline; Apache-2.0 attribution). Good as a second source to fill gaps in Overture.

### C3. Can either run on-device?

**(b) Interpretation.** Not as a raw file: 88–110 million rows of Parquet is several GB and needs a query engine. Two workable shapes exist:

1. **Prebuilt city packs.** Filter one pinned release to the launch cities and niches, keep only the fields the app uses, and ship a compact SQLite or binary index per city (a few MB each). Bundled in the APK, or downloaded from static storage. No key, no quota, no server logic. This is on-device feasible.
2. **Server-side lookup.** Load the India subset into a database behind an API. Better freshness and national coverage, but that is a backend (Option B).

**Verdict on the category: usable, and the only free source that can truthfully fill phone, email, website and social fields.** The cost is a build pipeline and staleness between releases, not money or permission.

---

## D. Commercial places APIs with documented terms

All of these were checked specifically for *permanent storage and export*, because that is what ClientHunt does.

| Provider | Storage / export clause (a) | Cost signal | Verdict |
|---|---|---|---|
| **Foursquare Places API** (<https://location.foursquare.com/legal/api-terms>, read 2026-12-07) | Paid API terms restrict caching to IDs and limited fields; the open dataset (C2) is the storage-friendly route | Paid tiers, not verified for India | **Not usable for permanent CRM data**; use OS Places instead |
| **HERE** (<https://www.here.com/terms>, read 2026-12-07) | Caching time-limited (30 days in the relevant terms); permanent storage is a separate paid right | Paid, usage-based | **Not usable at launch** |
| **TomTom** (<https://developer.tomtom.com/terms-and-conditions>, read 2026-12-07) | Results may be cached only as the documentation allows; no permanent redistribution | Paid, free tier | **Not usable** |
| **Mapbox** (<https://www.mapbox.com/legal/tos>, read 2026-12-07) | Permanent geocoding is a paid product (about $5 per 1,000); no resale of data | Paid | **Not usable** for a lead database |
| **Azure Maps** (<https://learn.microsoft.com/azure/azure-maps/>, read 2026-12-07) | Microsoft product terms limit storing/redistributing content outside the application | Paid | **Not usable** |
| **Yelp Fusion** (<https://docs.developer.yelp.com/, <https://www.yelp.com/developers/api_terms>, read 2026-12-07) | 24-hour caching limit; may not build a business database; non-commercial emphasis | Free tier | **Not usable** |
| India-specific directory APIs | None found with published, verifiable commercial terms permitting storage and export | — | **(c) UNVERIFIED / none identified** |

**(b) Interpretation:** the pattern is consistent. Commercial places APIs sell *display inside an app*, not *data ownership*. ClientHunt needs data ownership. That leaves open datasets (C) and self-crawled business sites (F).

---

## E. Web search APIs and search-result scraping

| Service | Status and terms (a) | Verdict |
|---|---|---|
| **Bing Web Search API** | Retired 11 August 2025; no new keys. Source: <https://learn.microsoft.com/bing/search-apis/bing-web-search/overview> (read 2026-12-07) | **Unavailable** |
| **Google Programmable Search JSON API** | Closed to new customers; service ends 1 January 2027. Source: <https://developers.google.com/custom-search/v1/overview> (read 2026-12-07) | **Unavailable** |
| **Brave Search API** | Paid, about **$5 per 1,000 queries** with a $5 monthly credit; terms forbid storing results beyond what the application needs to operate and forbid resale. Sources: <https://brave.com/search/api/>, <https://api.search.brave.com/app/terms> (read 2026-12-07) | **Usable with conditions**, as a discovery aid only, not as a lead store |
| **DuckDuckGo HTML / lite** | Terms prohibit automated access and reuse of results. Source: <https://duckduckgo.com/terms> (read 2026-12-07) | **Prohibited** |
| **Google Search HTML** | Google's terms prohibit automated access; scraping is also blocked technically. Source: <https://policies.google.com/terms> (read 2026-12-07) | **Prohibited** |

**(b) Interpretation:** scraping search-result pages is not permitted by any major engine, and doing it would be the highest-risk shortcut available to this product. A paid search API can help *find* a business's own site; it cannot be the database.

---

## F. Crawling a business's own public website

**What it provides.** Email addresses (`mailto:` and page text), phone numbers (`tel:`), the canonical domain, social links in the footer, sometimes address and hours. This is the only compliant way to get email at scale.

**Norms and mechanics (a/b).**
- **robots.txt:** fetch `https://host/robots.txt`, parse `User-agent` groups, honour `Disallow` for our agent and `*`, and honour `Crawl-delay` where present. RFC 9309 is the reference (<https://www.rfc-editor.org/rfc/rfc9309>).
- **User-Agent:** a descriptive, contactable string, e.g. `ClientHunt/1.0 (+https://clienthunt.app/bot)`. No browser impersonation.
- **Rate:** one request per host at a time, at least one second apart, a hard cap of ~4 pages per site (home, contact, about, one more), `Retry-After` honoured, and a stop on 401/403/429.
- **Scope:** only pages the site itself links to. No login walls, no paywalls, no querying a site's search endpoint.

**Indian law (a/b).**
- **DPDP Act, 2023** and the **DPDP Rules, 2025**: the Rules were notified by Gazette notification G.S.R. 846(E) dated 13 November 2025 (<https://www.meity.gov.in/static/uploads/2025/11/53450e6e5dc0bfa85ebd78686cadad39.pdf>). Rules 1, 2 and 17–21 commenced on publication; Rule 4 after one year; the core duties (Rules 3, 5–16, 22, 23 — notice, consent, security, breach reporting, retention, rights) commence eighteen months after publication, i.e. **13 May 2027**. Source: the Gazette text, Rule 1, and the MeitY page <https://www.meity.gov.in/documents/act-and-policies/digital-personal-data-protection-rules-2025-gDOxUjMtQWa> (read 2026-12-07).
- The Act applies to digital personal data; a named individual's work email or mobile number is personal data, while a generic role address (`info@`) attached to a company is much weaker. The Act's exemption for data the Data Principal has made public (s.3(c)(ii)) is narrow and does not authorise bulk re-publication.
- **IT Act, 2000** (as amended): intermediary and unauthorised-access provisions are not the main issue for public pages, but the IT (Intermediary Guidelines) rules and the general duty not to transmit unlawful content matter once users can message leads.
- **GDPR** (if offered in the EU/UK): a named work email is personal data; legitimate interests is the usual B2B basis, with an Art. 14 privacy notice within a month of obtaining the data (<https://gdpr-info.eu/art-14-gdpr/>). Sources read 2026-12-07.

**Business vs individual data — what it implies (b).**
- Company-level details (registered name, office address, switchboard, `info@`) are low risk to store and export.
- A named person's direct mobile or personal address is personal data. Storing it in a CRM that a third party (the app user) operates makes the app developer a data fiduciary/controller for that data, with notice, purpose limitation, security and erasure duties.
- **Practical rule for the engine:** prefer role addresses and published business lines; never guess or pattern-generate an email; show the source URL for every contact point; let the user delete it; do not build profiles of individuals.

**TRAI / spam (a).** Commercial messaging in India runs on the TCCCPR framework: senders register as a Principal Entity on DLT, use a registered header and registered content template, and need consent for promotional messages. Source: <https://trai.gov.in/advice-to-senders> (read 2026-12-07). **(b)** ClientHunt does not send messages, but users will export numbers and message them. In-app guidance ("message only businesses you may lawfully contact; consent and DLT rules apply to bulk SMS") and a Terms clause are prudent.

**Risk: low for company contact data, medium for named individuals.** Mitigations are cheap: robots, rate limits, source URLs, role-address preference, deletion, guidance.

**Verdict: usable at launch — the core enrichment step, with conditions.** Deciding consideration: the data is published by the business itself for the purpose of being contacted, which is the strongest lawful basis available to this product.

---

## G. Social platforms

**Meta / Facebook (a).** The Terms prohibit automated collection of data: "you may not use automated means to access or collect data" (Meta Terms of Service, §3.2.3 as published at <https://www.facebook.com/legal/terms>, read 2026-12-07). The Graph API exposes Pages a user administers or has authorised; there is no keyword-plus-location business search open to a third-party app. Page Public Content Access requires app review and covers only specific use cases.

**Instagram (a).** Terms prohibit automated collection and scraping (<https://help.instagram.com/581066165581870>, read 2026-12-07). The Instagram Graph API covers owned accounts and approved business discovery from an account that already has a relationship with the target; it is not a lead-search API.

**LinkedIn (a).** The User Agreement §8.2 prohibits "scrapers, bots, or other automated means" (<https://www.linkedin.com/legal/user-agreement>, read 2026-12-07). Partner APIs are contract-gated; no keyword+location business search is offered to consumer apps.

**X (a).** The Terms prohibit scraping without prior written consent and set liquidated damages of **$15,000 per 1,000,000 posts** for unauthorised scraping (<https://x.com/en/tos>, read 2026-12-07). The paid API exposes search within tier limits, but its terms restrict how much can be stored and for how long, and none of it is business-contact data.

**(c) UNVERIFIED:** whether any current partner programme (Meta Content Library, LinkedIn Marketing Partner, X Enterprise) would license keyword+location business profiles to a consumer lead app on terms a small developer could accept. No public price or self-serve route was found.

**Verdict: not usable. The Pro "social sources" promise cannot be delivered compliantly.**
**Realistic alternatives (b):**
1. Remove social *sources* from the Pro promise at launch; keep *social profile links found on the business's own website* as an enrichment — that is lawful and genuinely useful.
2. Let the user paste a profile URL and read only that public page, at the user's direction (still subject to the platform's terms — a user-initiated single fetch is a weaker but not clearly safe position; lawyer review needed).
3. License data from a vendor that has its own agreements (H) — expensive, and none of them license Instagram/LinkedIn profile search to resellers.

---

## H. Licensed B2B contact data and email-finder vendors

| Vendor | What the terms permit (a) | India coverage | Verdict |
|---|---|---|---|
| **Hunter** (<https://hunter.io/terms>, <https://hunter.io/pricing>, read 2026-12-07) | Permits embedding Hunter data in a product that is not a competing email-finder; forbids replicating its core features; attribution/plan limits apply | Domain-based, so coverage follows the business's website | **Usable with conditions**, as an optional Pro enrichment, not the core database |
| **Apollo** (<https://www.apollo.io/terms>, <https://www.apollo.io/pricing>, read 2026-12-07) | Forbids resale, sublicensing and customer-facing integration of its data without a separate agreement | Large B2B graph | **Not usable** without a negotiated OEM agreement |

**(c) UNVERIFIED:** current prices and per-plan export allowances for both; they change frequently and were not needed to reach the verdict, which turns on the licence terms.
**(b)** A vendor is the only way to get *verified* emails at scale, and it is also the only route that could fund a Pro tier honestly. It should be a later, separately-negotiated option.

---

## I. Google Play policies that constrain this app

Read 7 December 2026. Full policy: <https://support.google.com/googleplay/android-developer/answer/18265346>; index: <https://play.google/developer-content-policy>.

| Policy | What it requires of ClientHunt |
|---|---|
| **User Data** (<https://support.google.com/googleplay/android-developer/answer/10144311>) | Be transparent about collection and use; limit use to disclosed, policy-compliant purposes; a privacy policy link on the listing and in-app; HTTPS for transmission. Applies to lead data the app stores as much as to the user's own data. |
| **Personal and Sensitive User Data** (same page) | Prominent disclosure and consent for sensitive data; no sale of personal data; no linking persistent identifiers. ClientHunt should not collect contacts, location or identifiers it does not need. |
| **Data safety** (<https://support.google.com/googleplay/android-developer/answer/10787469>) | A complete, accurate Data safety form for every published app, consistent with the privacy policy, covering third-party SDKs. If a thin backend is added, its collection must be declared. |
| **Deceptive Behavior** (<https://support.google.com/googleplay/android-developer/answer/9888077>) | No misleading claims. "Verified" contacts, invented ratings, or a "social sources" feature that does not exist would be a deceptive-behaviour and misrepresentation risk, not just a copy problem. |
| **Spam** (<https://support.google.com/googleplay/android-developer/answer/9899034>) | No unsolicited messages to users; no repetitive low-quality content. ClientHunt itself must not spam, and its export guidance should discourage users from doing so. |
| **Intellectual Property** (<https://support.google.com/googleplay/android-developer/answer/9888072>) | Only content we may use; honour attribution licences (ODbL, CDLA, Apache-2.0, Foursquare NOTICE). Shipping an OSM-derived pack without its notice is an IP problem. |
| **Subscriptions** | Play Billing is required for digital subscriptions; the Pro tier must use it. Specific clause text was not re-read for this document — **(c) UNVERIFIED**, and billing is prompt E's scope. |
| **Ads / AdMob** | Rewarded and interstitial ads must follow the Ads policy and AdMob programme policies; no ads that mimic UI or interrupt essential flows. Not re-read in detail — **(c) UNVERIFIED**; the existing AdPolicy already keeps ads opt-in and banner-free. |

**Platform-risk reading (b):** a lead-finding app is not a prohibited category. The risks are (1) a privacy policy and Data safety form that under-describe what is stored, (2) copy that overclaims ("verified"), (3) exporting data obtained in breach of a source's terms, and (4) user misuse that Play links back to the app. All four are controllable by design and copy.

---

## J. Decision matrix

Assumptions for cost: one search = 20 listing results + 20 detail lookups; 1,000 searches per unit; no GST; no exchange-rate conversion. "Fields" means what the source can truthfully supply, not what the UI currently shows.

| Source | Legal risk | Platform risk | Cost per 1,000 searches | India coverage evidence | Fields | Freshness | Needs backend | On-device feasible | Maintenance | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|
| **Google Places API (New)** | **High** | Medium | ~$130 (India, Enterprise SKUs) | Strongest; Google's own base | name, address, coords, phone, website, rating, reviews, hours, categories | Continuous | No (but does not cure terms) | No | Low | **Not usable** — storage/export banned |
| **OSM via main Overpass** | Medium (ODbL) | Low | $0 | Ahmedabad: 76 places, 10–33% phone | name, address, coords, sparse phone/website/email, hours | Volunteer mirrors: months stale | No | Poor (bulk) | High | **Not usable** via public instance |
| **OSM via paid host (Geoapify)** | Low–Medium (ODbL + contract) | Low | $0 within 3,000 credits/day; ~$0.006 at paid cap | OSM-derived; India fill-rate unmeasured | as OSM plus geocoding | Days | Key should be server-side | Weak (API) | Low | **Usable with conditions** |
| **Overture Places** | **Low** (CDLA-P / Apache-2.0) | Low | ~$0 (compute + pennies of storage) | **(c) UNVERIFIED — must be measured** | name, category, address, coords, **phones, emails, websites, socials**, confidence, closed flag | Monthly release | Only for the build job | **Yes** (city packs) | Medium (pipeline) | **Usable — recommended core** |
| **Foursquare OS Places** | Low (Apache-2.0 + NOTICE) | Low | ~$0 | **(c) UNVERIFIED** | name, address, coords, phone, website, email, socials, hours | Monthly | Build job + portal account | Yes (city packs) | Medium | **Usable with conditions** |
| **Foursquare Places API** | Medium–High | Medium | Paid, not verified | Good | rich | Live | Yes | No | Low | **Not usable** (permanent storage) |
| **HERE / TomTom / Mapbox / Azure** | High for this use | Medium | Paid | Good | rich | Live | Yes | No | Low | **Not usable** (cache limits, no resale) |
| **Yelp** | High | Medium | Free tier | Weak in India | rich (US-centric) | Live | Yes | No | Low | **Not usable** |
| **Brave Search API** | Medium | Low | ~$5 (1 query/search) | n/a | URLs + snippets only | Live | Key should be server-side | No | Low | **Usable with conditions**, discovery only |
| **Search-page scraping** | **Very high** | High | $0 | n/a | whatever is on the page | Live | No | No | High | **Prohibited** |
| **Business's own website** | **Low** (company data) / Medium (named individuals) | Low | ~$0 | Universal where a site exists | email, phone, socials, address, hours | Live | No | **Yes** | Medium (parser drift) | **Usable — recommended enrichment** |
| **Meta / Instagram / LinkedIn / X** | **Very high** | High | n/a | n/a | profile fields | Live | n/a | No | — | **Not usable** — no compliant search |
| **Hunter** | Low–Medium (contract) | Low | Vendor pricing, **(c) UNVERIFIED** | Domain-based | verified emails | Live | Key must be server-side | No | Low | **Usable with conditions** (Pro later) |
| **Apollo** | **High** (no resale) | Medium | Vendor pricing | Large | emails, phones | Live | Yes | No | Low | **Not usable** without OEM deal |

---

## K. What could not be verified

1. **India coverage and contact fill-rate of Overture Places and Foursquare OS Places.** No published India figures; not measured here. This is the largest open question in D0 and the first task of D1.
2. **Whether Geoapify's free plan is cleared for commercial production use** without written confirmation. Its marketing pages and its terms body disagree; the FAQ asks production users to contact them.
3. **Exact current pricing and export allowances for Hunter and Apollo.**
4. **Whether any social platform partner programme would license business-profile keyword search** to an app of this size.
5. **Play Subscriptions and Ads/AdMob clause text** — not re-read for this document; billing is prompt E.
6. **The full public-suffix list** as a Dart dependency (see PACKAGES.md) — no maintained package exists for this SDK.
7. **The licence of any bundled disposable-email-domain list** — must be recorded before bundling.
8. **Legal conclusions.** Nothing here is advice. The DPDP position on storing a named individual's published work contact details in a user-operated CRM, and the ODbL position on shipping a derived city pack, both need a lawyer's opinion before launch.
