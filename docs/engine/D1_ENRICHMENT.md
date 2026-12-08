# D1 — Enrichment yield sample (what "deep search" adds)

Engineering research, **not legal advice**. This estimates the value of the
proposed second step of the engine: politely fetching a business's **own
website** to find a contact the pack does not have.

## 1. What was run

`tools/pack_research/enrichment_sample.py`, on 2026-12-08.

| Rule | Value used |
| --- | --- |
| Sample pool | own-domain websites from the Ahmedabad + Mumbai slices (76,786 unique registrable domains) |
| Sample | 40, `random.Random(20261208)` — fixed seed, so it is reproducible |
| Robots | `robots.txt` fetched and parsed first; a disallowed site is skipped unseen |
| Pages | homepage + at most 2 same-host links whose URL matches contact/about/reach/enquiry |
| Rate limit | 1 request/second per host |
| Limits | 10 s timeout, 1.5 MB per page |
| User-Agent | `ClientHunt-D1-research/1.0` |
| Stop rules | 401, 403, 429 end that site; cross-domain links are never followed |
| Recorded | booleans and counts only — no URL, email, phone or name was stored or committed |

## 2. Results

| Outcome | Sites |
| --- | --- |
| Sampled | 40 |
| Blocked by `robots.txt` | **0** |
| Unreachable | **15** (14 connection failures/timeouts, 1 HTTP 404) |
| Reachable | 25 |

Among the **25 reachable** sites:

| Signal | Found | Share |
| --- | --- | --- |
| Any email address on the page (text or `mailto:`) | 20 | **80 %** |
| `mailto:` link specifically | 16 | 64 % |
| Email on the business's own domain | 9 | **36 %** |
| `tel:` link / phone number | 12 | **48 %** |
| JSON-LD `LocalBusiness` (or a close schema.org type) | 5 | **20 %** |
| Any social link | 17 | 68 % |

| Cost | Value |
| --- | --- |
| Median pages used per reachable site | 2 (12 sites needed the full 3) |
| Total HTTP requests | 114 |
| Total bytes fetched | 10,096,164 (10.1 MB) |
| Mean bytes per site | ~252 KB |

Recomputed over **all 40** sampled sites — which is the number that matters for
planning, because the dead ones are part of the population:

| Signal | Share of all sampled sites |
| --- | --- |
| Any email | 50 % |
| Own-domain email | 22.5 % |
| Phone | 30 % |
| Reachable at all | 62.5 % |

## 3. What this means for the "deep search" promise

**The good news.** Not one site blocked the crawler, the cost is trivial
(~250 KB and 4 requests per site), and where a site resolves, **80 % of them do
publish an email address**. That is a genuinely useful signal and it is much
cheaper than fetching directories.

**The uncomfortable news, in three parts.**

1. **Almost a third of "own-domain websites" do not work.** 15 of 40 failed to
   resolve, time out, or 404. A listing's website field is therefore a weaker
   asset than its fill rate suggests: 46.7 % of Ahmedabad dentists have an
   own-domain site, but only about 62.5 % of those sites answer. The pack cannot
   tell a live site from a dead one without trying.
2. **The crawl mostly re-finds what the pack already has.** The pack already has
   a plausible phone for ~90 % of places and an email for 48–66 %. The crawl finds
   a phone on only 48 % of reachable sites, so it adds essentially nothing on
   phones. On email it finds 80 % of reachable sites, but the overlap with the
   emails already in the pack is unknown from this sample — and the marginal
   figure (own-domain email, 36 % of reachable, 22.5 % of all) is the honest
   upper bound on new information.
3. **Therefore "deep search" is a filler, not a multiplier.** It cannot rescue a
   thin cell: if the pack has 20 places with 6 emails, a crawl of the 9 sites
   that resolve might add a couple of addresses. It makes a good cell better and
   a bad cell barely different.

**Recommended positioning.** Do not lead Pro with "deep search finds emails we
don't have". Lead with what is measured and true: the pack already carries a
phone for roughly nine in ten businesses, which is the number no competitor
shows for free, and deep search is a bonus that fills gaps on the businesses that
have a working website. The existing copy rules already forbid claiming a
business was "verified", which is the right instinct — a crawl result is not
verification either.

## 4. Caveats on the sample

- **n = 40, and 25 usable.** The 80 % email rate has a wide confidence interval
  at this size; treat it as "roughly three in four to nine in ten", not as a
  precise figure.
- **HTTP status 0 is a bucket, not a cause.** It covers DNS failure, TLS errors,
  connection refused and timeouts. A production crawler should log the exception
  class (never the URL) so dead-domain causes can be separated.
- **Ahmedabad and Mumbai only**, and only businesses that already had an
  own-domain website. This says nothing about tier-2 cities.
- **A real contact URL is required before D4.** The User-Agent here
  (`ClientHunt-D1-research/1.0`) is a research token. A production crawler needs
  a documentation/contact page reachable from that identifier, and that page does
  not exist yet. This is a hard prerequisite, not a nicety.
- **robots.txt is not the only rule.** `robots.txt` is a crawling convention, not
  a licence. Whether fetching and reusing a contact address found on a business's
  own page is permitted is a legal question in `LAWYER_BRIEF.md` (question 4),
  and it is not answered here.

## 5. Reproduce

```bash
"$PY" tools/pack_research/enrichment_sample.py
```

Outputs `docs/engine/data/d1_enrichment_sites.csv` (one row per site, booleans
only) and `docs/engine/data/d1_enrichment_summary.csv`.
