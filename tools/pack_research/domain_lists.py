"""Domain and pattern lists used to classify Overture contact fields.

Kept in one file so every classification rule in D1 is auditable and can be
reviewed independently of the measurement code. Pure data, no logic.
"""

from __future__ import annotations

# Role mailboxes: an address that belongs to the business rather than a person.
ROLE_EMAIL_PREFIXES = frozenset(
    {
        "info",
        "contact",
        "contactus",
        "sales",
        "support",
        "enquiry",
        "enquiries",
        "inquiry",
        "inquiries",
        "admin",
        "administrator",
        "hello",
        "hi",
        "office",
        "help",
        "helpdesk",
        "service",
        "services",
        "care",
        "careers",
        "jobs",
        "hr",
        "team",
        "mail",
        "email",
        "reception",
        "frontdesk",
        "booking",
        "bookings",
        "appointments",
        "orders",
        "billing",
        "accounts",
        "marketing",
        "webmaster",
        "noreply",
        "no-reply",
    }
)

# Free mailbox providers common in India, plus the global majors.
FREEMAIL_DOMAINS = frozenset(
    {
        "gmail.com",
        "googlemail.com",
        "yahoo.com",
        "yahoo.in",
        "yahoo.co.in",
        "ymail.com",
        "rocketmail.com",
        "outlook.com",
        "outlook.in",
        "hotmail.com",
        "hotmail.co.uk",
        "live.com",
        "live.in",
        "msn.com",
        "rediffmail.com",
        "rediff.com",
        "aol.com",
        "icloud.com",
        "me.com",
        "protonmail.com",
        "proton.me",
        "zoho.com",
        "zohomail.in",
        "yandex.com",
        "gmx.com",
        "mail.com",
        "inbox.com",
        "sify.com",
        "indiatimes.com",
        "bsnl.in",
        "airtelmail.in",
    }
)

# Social and link-in-bio hosts. A website pointing here is not an own domain.
SOCIAL_DOMAINS = frozenset(
    {
        "facebook.com",
        "fb.com",
        "fb.me",
        "m.facebook.com",
        "instagram.com",
        "instagr.am",
        "linkedin.com",
        "lnkd.in",
        "twitter.com",
        "x.com",
        "t.co",
        "youtube.com",
        "youtu.be",
        "wa.me",
        "api.whatsapp.com",
        "chat.whatsapp.com",
        "linktr.ee",
        "linkin.bio",
        "bio.link",
        "beacons.ai",
        "t.me",
        "telegram.me",
        "pinterest.com",
        "snapchat.com",
        "threads.net",
        "tiktok.com",
        "justdial.com",
    }
)

# Directories, aggregators and marketplaces. A "website" here is a listing page,
# not the business's own site, so it cannot be crawled for contacts.
DIRECTORY_DOMAINS = frozenset(
    {
        "justdial.com",
        "indiamart.com",
        "sulekha.com",
        "tripadvisor.com",
        "tripadvisor.in",
        "zomato.com",
        "swiggy.com",
        "google.com",
        "goo.gl",
        "maps.google.com",
        "maps.app.goo.gl",
        "business.google.com",
        "yelp.com",
        "practo.com",
        "1mg.com",
        "urbanclap.com",
        "urbancompany.com",
        "nobroker.in",
        "99acres.com",
        "magicbricks.com",
        "housing.com",
        "olx.in",
        "quikr.com",
        "amazon.in",
        "flipkart.com",
        "bookmyshow.com",
        "makemytrip.com",
        "goibibo.com",
        "yatra.com",
        "booking.com",
        "agoda.com",
        "oyo.com",
        "oyorooms.com",
        "zomato.in",
        "dineout.co.in",
        "eazydiner.com",
        "bharatlisting.com",
        "yellowpages.in",
        "cybo.com",
        "trip.com",
        "foursquare.com",
        "mapquest.com",
        "bing.com",
        "waze.com",
        "here.com",
        "trustpilot.com",
        "glassdoor.co.in",
        "zaubacorp.com",
        "tofler.in",
        "indiafilings.com",
    }
)

# Hosts that are social but reachable as a "socials[]" entry, for the socials share.
SOCIAL_HOST_HINTS = ("facebook", "instagram", "linkedin", "twitter", "x.com",
                     "youtube", "wa.me", "whatsapp", "t.me", "linktr.ee")

# Multi-label public suffixes we care about, so "example.co.in" is one domain and
# "example.co.uk" is not read as "co.uk".
MULTI_LABEL_SUFFIXES = frozenset(
    {
        "co.in",
        "net.in",
        "org.in",
        "gen.in",
        "firm.in",
        "ind.in",
        "co.uk",
        "org.uk",
        "ac.uk",
        "com.au",
        "net.au",
        "co.nz",
        "co.za",
        "com.sg",
        "com.my",
        "co.jp",
        "com.br",
        "co.ae",
    }
)
