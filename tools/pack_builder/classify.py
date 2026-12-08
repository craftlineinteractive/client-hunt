"""Classification the builder applies before writing a pack.

Three jobs, all of them the same ones the app performs at runtime for contacts
found later, so the pack and the crawler cannot disagree:

* a phone becomes E.164 plus a line type, or it is dropped;
* an email becomes a class (role / freemail / own-domain / other);
* a URL becomes a class (own / social / directory / other).

Only an ``own`` website may become the place's website (PACK_FORMAT.md §2.3).
"""

from __future__ import annotations

import re

try:  # The builder prefers the library; the app never sees this module.
    import phonenumbers
except ImportError:  # pragma: no cover - exercised only without the dep
    phonenumbers = None

MULTI_LABEL_SUFFIXES = frozenset(
    {
        "co.in", "net.in", "org.in", "gen.in", "firm.in", "ind.in", "co.uk",
        "org.uk", "ac.uk", "com.au", "net.au", "co.nz", "co.za", "com.sg",
        "com.my", "co.jp", "com.br", "co.ae",
    }
)

SOCIAL_HOSTS = frozenset(
    {
        "facebook.com", "fb.com", "instagram.com", "linkedin.com", "twitter.com",
        "x.com", "youtube.com", "youtu.be", "pinterest.com", "threads.net",
        "wa.me", "whatsapp.com", "t.me", "telegram.me", "snapchat.com",
        "tiktok.com", "linktr.ee", "beacons.ai",
    }
)

#: Aggregators and marketplaces. Stored as links, never crawled.
DIRECTORY_HOSTS = frozenset(
    {
        "justdial.com", "sulekha.com", "indiamart.com", "practo.com",
        "zomato.com", "swiggy.com", "tripadvisor.com", "tripadvisor.in",
        "yelp.com", "burrp.com", "magicpin.in", "nearbuy.com", "urbancompany.com",
        "bookmyshow.com", "makemytrip.com", "goibibo.com", "ixigo.com",
        "olx.in", "quikr.com", "99acres.com", "magicbricks.com",
        "housing.com", "nobroker.in", "google.com", "goo.gl", "maps.app.goo.gl",
        "bit.ly", "tinyurl.com", "amazon.in", "flipkart.com", "nykaa.com",
        "healthgrades.com", "lybrate.com", "credihealth.com", "medindia.net",
        "schoolmykids.com", "eduvark.com", "collegedunia.com", "shiksha.com",
    }
)

#: Free mailbox providers. Mirrors the app's list.
FREEMAIL = frozenset(
    {
        "gmail.com", "googlemail.com", "yahoo.com", "yahoo.in", "yahoo.co.in",
        "ymail.com", "rocketmail.com", "outlook.com", "outlook.in", "hotmail.com",
        "live.com", "live.in", "msn.com", "rediffmail.com", "rediff.com",
        "aol.com", "icloud.com", "me.com", "protonmail.com", "proton.me",
        "zoho.com", "zohomail.in", "yandex.com", "gmx.com", "mail.com",
        "inbox.com", "sify.com", "indiatimes.com", "bsnl.in", "airtelmail.in",
    }
)

ROLE_LOCAL = frozenset(
    {
        "info", "contact", "contactus", "sales", "support", "enquiry",
        "enquiries", "inquiry", "inquiries", "admin", "administrator", "hello",
        "hi", "office", "help", "helpdesk", "service", "services", "care",
        "careers", "jobs", "hr", "team", "mail", "email", "reception",
        "frontdesk", "booking", "bookings", "appointments", "orders", "billing",
        "accounts", "marketing", "webmaster", "noreply", "no-reply",
    }
)

_EMAIL_RE = re.compile(r"^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$")


def registrable_domain(url_or_host: str) -> str:
    """``https://www.shop.example.co.in/x`` → ``example.co.in``."""
    if not url_or_host:
        return ""
    host = url_or_host.strip().lower()
    host = re.sub(r"^[a-z]+://", "", host)
    host = host.split("/")[0].split("?")[0].split("#")[0]
    host = host.split("@")[-1].split(":")[0]
    if host.startswith("www."):
        host = host[4:]
    if not host:
        return ""
    labels = host.split(".")
    if len(labels) >= 3 and ".".join(labels[-2:]) in MULTI_LABEL_SUFFIXES:
        return ".".join(labels[-3:])
    if len(labels) >= 2:
        return ".".join(labels[-2:])
    return host


def website_class(url: str) -> str:
    """``own`` | ``social`` | ``directory`` | ``other``.

    ``own`` is the only class that may be treated as the business's website. A
    URL whose host is a social network or an aggregator is never a website, even
    when the business put it in the website field — which happens constantly.
    """
    if not url:
        return "other"
    host = re.sub(r"^[a-z]+://", "", url.strip().lower()).split("/")[0]
    host = host.split("@")[-1].split(":")[0]
    domain = registrable_domain(host)
    if not domain or "." not in domain:
        return "other"
    if domain in SOCIAL_HOSTS or host in SOCIAL_HOSTS:
        return "social"
    if domain in DIRECTORY_HOSTS or host in DIRECTORY_HOSTS:
        return "directory"
    return "own"


def email_class(address: str, own_domain: str | None = None) -> str | None:
    """``role`` | ``freemail`` | ``owndomain`` | ``other``, or None if invalid."""
    if not address:
        return None
    value = address.strip().lower()
    if " " in value or not _EMAIL_RE.match(value):
        return None
    local, _, host = value.rpartition("@")
    domain = registrable_domain(host)
    if not domain or "." not in domain:
        return None
    base = re.split(r"[._\-+]", local)[0]
    if base in ROLE_LOCAL or local in ROLE_LOCAL:
        return "role"
    if domain in FREEMAIL:
        return "freemail"
    if own_domain and domain == registrable_domain(own_domain):
        return "owndomain"
    return "other"


def normalise_phone(raw: str) -> tuple[str, str, str] | None:
    """``(e164, kind, national_digits)`` or None.

    Uses libphonenumber when available and falls back to an Indian rule set
    otherwise, so the builder still runs on a machine without the dependency.
    A number that cannot be parsed is dropped, never stored as-is.
    """
    if not raw:
        return None
    text = raw.strip()
    if not re.search(r"\d", text):
        return None

    if phonenumbers is not None:
        try:
            parsed = phonenumbers.parse(text, "IN")
        except phonenumbers.NumberParseException:
            parsed = None
        if parsed is not None and phonenumbers.is_possible_number(parsed):
            national = str(parsed.national_number)
            # 10 digits is a normal subscriber number; 1800/1860 numbers carry 11.
            if parsed.country_code == 91 and (
                len(national) == 10 or (len(national) == 11 and national[:4] in ("1800", "1860"))
            ):
                kind = _kind(national, phonenumbers.number_type(parsed))
                return (f"+91{national}", kind, national)

    digits = re.sub(r"[^0-9]", "", text)
    if len(digits) == 12 and digits.startswith("91"):
        digits = digits[2:]
    elif len(digits) == 11 and digits.startswith("0"):
        digits = digits[1:]
    if len(digits) == 11 and digits[:4] in ("1800", "1860"):
        return (f"+91{digits}", "tollfree", digits)
    if len(digits) != 10 or digits.startswith("0"):
        return None
    return (f"+91{digits}", _kind(digits, None), digits)


def _kind(digits: str, number_type) -> str:
    """Map a number to mobile / landline / tollfree / other."""
    if phonenumbers is not None and number_type is not None:
        if number_type in (
            phonenumbers.PhoneNumberType.MOBILE,
            phonenumbers.PhoneNumberType.FIXED_LINE_OR_MOBILE,
        ):
            return "mobile"
        if number_type == phonenumbers.PhoneNumberType.FIXED_LINE:
            return "landline"
        if number_type in (
            phonenumbers.PhoneNumberType.TOLL_FREE,
            phonenumbers.PhoneNumberType.UAN,
        ):
            return "tollfree"
    if digits.startswith(("1800", "1860")):
        return "tollfree"
    if digits[0] in "6789":
        return "mobile"
    return "other"
