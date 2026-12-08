# Lawyer brief — ClientHunt data, licensing and privacy

**This is not legal advice.** It was written by the developer to give a lawyer
the facts in plain language. Nothing here has been reviewed by a lawyer, and the
question list at the end is the reason it exists. Sources are limited to the
documents already in `docs/engine/`; no external citation is invented here.

---

## 1. What the product does

ClientHunt is an Android app (package `com.craftlineinteractive.clienthunt`) for
small businesses in India that sell to other local businesses. A user picks a
city and a niche — "Dentists in Ahmedabad", "Cafes in Mumbai" — and gets a list
of local businesses with the contact details that were available for each: phone
number, email address, website, and the business's social links. The user can
save a lead, add a note, and export a list.

The value is that a user can find and contact a plausible customer without
searching directories by hand. The app does not send messages, does not call
anyone, and does not run a campaign. It is a list-making tool.

## 2. Where the data comes from and where it goes

**What is stored on the device.** The app ships or downloads one SQLite "city
pack" per city. A pack contains, for each business: its name, category, address
locality and postcode, an approximate point, phone number, email address,
website and social links, plus the name of the Overture source dataset that
record came from and that dataset's licence string. A pack is read-only. On top
of it the app stores what the user does: which leads they saved, their notes,
their saved searches and settings. Both live in the app's private storage.

**What leaves the device.** For search and for the lead list: **nothing**. There
is no account, no sign-in, no analytics, no crash reporting and no backend. The
engine is designed so that searching is entirely on-device.

Two things can leave the device, and both are worth asking about:

1. **Export.** When the user exports a list (CSV or similar), a file containing
   the contact details of the businesses in it is written where the user chooses
   and can then be shared by any means the phone offers. The app does not send it
   anywhere itself.
2. **A planned "deep search" crawl.** A later version may fetch a business's own
   website — publicly, politely, one request per second per site — to look for a
   contact address the pack does not have. That traffic goes from the user's
   device directly to the business's own web server, disclosing the user's IP
   address to that server. It is not proposed for the first release.

**What the app deliberately does not do.** It does not read Google Maps or Google
Search, does not scrape social platforms, does not read review sites, and does not
collect anything about the user beyond their own saved leads.

## 3. Sources and their licences

The data is **Overture Maps Foundation** "places" data, release `2026-11-18.0`.
In the measured areas it is a conflation of about ten providers. The licence
arrives **per record**, and three different strings actually occur:

| Source dataset | Licence string observed |
| --- | --- |
| Overture (its own conflated records), meta, Microsoft, DAC, Uberall, PinMeTo, OpenTravel, Overture-signals | CDLA-Permissive-2.0 |
| Foursquare | Apache-2.0 |
| AllThePlaces | CC0-1.0 |

Overture's own attribution page is the reference for how CDLA-Permissive-2.0
attribution should be worded. Google Places is not used at all: its terms
prohibit copying and saving business names and addresses or caching the data,
which is exactly what a lead list is (`DATA_SOURCES.md` records the clause).

## 4. The kinds of contact data actually observed

Measured on 1.26 million places across ten Indian cities; **counts and
percentages only, no record was retained**. Full numbers in `D1_RESULTS.md`.

- **Phone numbers.** 73–85 % of the valid numbers are **mobile** numbers, 14–25 %
  are landlines. A mobile number usually belongs to a person, not a switchboard.
- **Email addresses.** Of the emails present, **76–88 % are free-mail addresses**
  — Gmail, Yahoo, Rediffmail, Outlook — which look like an individual's mailbox.
  Only 8–12 % are role mailboxes (`info@`, `contact@`) and 2–12 % are a personal
  address on the business's own domain.
- **Website and social links.** 12–72 % of places have an own-domain website,
  depending on niche; 0.2–23 % list a social page instead. These are public
  business pages.
- **Business identity.** Name, category, locality, postcode and an approximate
  point. No owner name, no date of birth, no ID number, no reviews, no ratings.
- **Freshness.** Overture publishes essentially no operating status for India
  (99.78 % of records are blank), so the pack cannot distinguish an open business
  from a closed one.

## 5. Questions for the lawyer

Please answer these against Indian law as it stands, and say where the answer
changes between now and 13 May 2027.

1. **Our role.** For the contact data a user saves and exports, is ClientHunt a
   **data fiduciary**, a **data processor**, or neither? The data is compiled by
   us into a pack, shipped to the device, and then the user decides what to do
   with it — we never see the user's saved list.
2. **The public-data exemption.** Does the exemption for personal data that the
   data principal has made publicly available apply to a **mobile number** or a
   **Gmail address** published on a business's own website or on its public
   social page? If it applies to some fields and not others, which?
3. **Notice, retention and rights.** Under the DPDP Rules 2025
   (G.S.R. 846(E), 13 November 2025), the Rules commence in stages — Rules 1, 2
   and 17–21 immediately, Rule 4 at one year, and Rules 3, 5–16, 22 and 23 from
   **13 May 2027** (as recorded in `DATA_SOURCES.md`). Which notice, retention
   and data-principal-rights duties bite on a product like this, and from which
   date? Does a pack that never leaves the device change the answer?
4. **Crawling business websites.** If a later version fetches a business's own
   website to find a contact address, what notice or basis is needed, what does
   `robots.txt` mean legally, and does it matter that the request comes from the
   user's device rather than our server?
5. **Outside India.** If the app is offered outside India, when does the GDPR (or
   another regime) apply, and does shipping a pack that contains EU business
   contact data bring us into scope?
6. **Attribution wording.** What exact attribution text satisfies
   **CDLA-Permissive-2.0**, and what does the **Apache-2.0 NOTICE** require for
   the Foursquare-derived records? Where must it appear — an About screen, the
   exported CSV, or both? Does a pack that mixes three licences need three
   notices?
7. **Terms of Use and Privacy Policy.** What must each contain given that we hold
   no user data on a server, that the user's saved leads stay on the device, and
   that the app cannot promise a business is still trading?
8. **Messaging.** The app may offer a "message this business" helper that opens
   the user's own SMS or WhatsApp. Does a disclaimer that ClientHunt is not the
   sender, and that the user must not send unsolicited commercial messages,
   satisfy what TRAI's rules require, or is more needed?
9. **Play Data safety.** On the Play Console form, is "no data collected or
   shared" accurate when the app ships a pack of business contact details but
   transmits nothing? What changes if a pack is downloaded from our own host, or
   if the on-device crawl is enabled?
10. **Export.** When a user exports a list containing an individual's mobile
    number and personal email, who is responsible for that disclosure — us, or
    the user?

## 6. What we are not asking

We are not asking for a view on whether the data is accurate, whether a
particular business consented, or whether the Overture taxonomy is correct. We
are asking what we must do, say and refrain from saying, to distribute this app
in India and to keep its honesty claims defensible.
