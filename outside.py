"""Everything that talks to other people's APIs. None of them needs an account or a key."""
import re
import time
from datetime import datetime, timedelta, timezone

import httpx

# Where the shop is, for the weather. To change city, change all three.
CITY, LATITUDE, LONGITUDE = "Chennai", 13.08, 80.27

INDIA_TIME = timezone(timedelta(hours=5, minutes=30))

# Open Food Facts category -> our category. The first match wins.
CATEGORIES = [
    ("en:noodles", "Snacks"), ("en:breakfast-cereals", "Breakfast"), ("en:breads", "Bakery"), ("en:rusks", "Bakery"),
    ("en:chocolates", "Chocolates"), ("en:biscuits", "Biscuits"), ("en:teas", "Tea"),
    ("en:instant-beverages", "Breakfast"),                            # Horlicks, Bournvita
    ("en:butters", "Dairy"), ("en:ghee", "Dairy"), ("en:dairies", "Dairy"),
    ("en:spices", "Spices & Oils"), ("en:salts", "Spices & Oils"), ("en:vegetable-oils", "Spices & Oils"),
    ("en:sauces", "Sauces & Spreads"), ("en:spreads", "Sauces & Spreads"),
    ("en:snacks", "Snacks"), ("en:fried-foods", "Snacks"), ("en:nuts", "Snacks"),  # before legumes: moong dal, peanuts
    ("en:rices", "Grains & Pulses"), ("en:flours", "Grains & Pulses"), ("en:legumes", "Grains & Pulses"),
    ("en:beverages", "Beverages"),
]

saved = {}  # answers we already have: {name: (time it was fetched, answer)}


def remember(name, seconds, fetch):
    """Return the saved answer if it is recent enough. Otherwise fetch a new one and save it."""
    if name in saved and time.monotonic() - saved[name][0] < seconds:
        return saved[name][1]
    answer = fetch()
    saved[name] = (time.monotonic(), answer)
    return answer


def get(url, **params):
    """Send a GET request. Gives up after 8 seconds, so a slow API can't hold us up for long."""
    return httpx.get(url, params=params or None, timeout=8, follow_redirects=True,
                     headers={"User-Agent": "supermarket-inventory-app/1.0"})


# Open Food Facts: what product has this barcode? Returns None if it isn't known.
def find_barcode(code):
    response = get(f"https://world.openfoodfacts.org/api/v2/product/{code}.json",
                   fields="product_name,brands,quantity,categories_tags")
    if response.status_code == 404:
        return None
    product = response.raise_for_status().json().get("product") or {}
    name = (product.get("product_name") or "").strip()
    if not name:
        return None

    brand = (product.get("brands") or "").split(",")[0].strip()
    if brand and brand.split()[0].lower() not in name.lower():
        name = f"{brand} {name}"                                  # "maggi" -> "Nestlé maggi"
    size = (product.get("quantity") or "").replace(".0 ", " ").strip()
    if re.search("[a-z]", size, re.IGNORECASE):                   # skip sizes with no unit, like "70"
        name = f"{name} {size}"
    tags = product.get("categories_tags") or []
    category = next((ours for theirs, ours in CATEGORIES if theirs in tags), None)
    return {"name": name, "category": category}


# Open-Meteo: the next 3 days.
def get_weather():
    def fetch():
        daily = get("https://api.open-meteo.com/v1/forecast", latitude=LATITUDE, longitude=LONGITUDE,
                    daily="temperature_2m_max,precipitation_sum", timezone="Asia/Kolkata",
                    forecast_days=3).raise_for_status().json()["daily"]
        days = zip(daily["time"], daily["temperature_2m_max"], daily["precipitation_sum"])
        return {"city": CITY, "days": [{"date": d, "max": high, "rain": rain} for d, high, rain in days]}

    return remember("weather", 60 * 60, fetch)                    # 1 hour


# Google's public "Holidays in India" calendar: the next 2 holidays.
def get_next_holidays():
    def fetch():
        text = get("https://calendar.google.com/calendar/ical/"
                   "en.indian%23holiday%40group.v.calendar.google.com/public/basic.ics").raise_for_status().text
        # A calendar file is plain text: each event has a DTSTART line (the date) and a SUMMARY line (the name).
        events = []
        for event in text.replace("\r\n", "\n").replace("\n ", "").split("BEGIN:VEVENT")[1:]:
            date = re.search(r"DTSTART;VALUE=DATE:(\d{4})(\d\d)(\d\d)", event)
            name = re.search(r"SUMMARY:(.+)", event)
            if date and name:
                events.append({"date": "-".join(date.groups()), "name": name[1].replace("\\", "")})
        return sorted(events, key=lambda event: event["date"])

    today = datetime.now(INDIA_TIME).date()
    coming = [event for event in remember("holidays", 24 * 60 * 60, fetch) if event["date"] >= today.isoformat()]
    return [{**event, "days_away": (datetime.fromisoformat(event["date"]).date() - today).days}
            for event in coming[:2]]                              # remembered for 1 day


# goqr.me: a QR code picture (PNG) that holds the given text.
def make_qr(text):
    return get("https://api.qrserver.com/v1/create-qr-code/", size="300x300", margin=8, data=text).raise_for_status().content
