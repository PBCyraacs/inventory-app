import os
import time
from pathlib import Path
from typing import Literal

import boto3
import httpx
import psycopg
from botocore.exceptions import BotoCoreError, ClientError
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Response
from fastapi import Path as UrlPath
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from psycopg.rows import dict_row
from pydantic import BaseModel, ConfigDict, Field

import outside

# How to reach the database, including the password. It is kept in the .env file, not in the code.
load_dotenv()
DATABASE_URL = os.environ["DATABASE_URL"]  # KeyError here? Copy .env.example to .env

app = FastAPI(title="Supermarket Inventory")

# The copy of the page hosted on AWS Amplify lives on another address, so the browser asks first
# ("may this site PUT to /items/5?"). This answers yes for that one site only.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["https://preview-g5xf--inventory-app-pm73kd.amplify.app"],
    allow_methods=["GET", "POST", "PUT", "DELETE"],
    allow_headers=["content-type"],
)


def get_db():
    """Open a connection to Postgres. Rows come back as dicts, e.g. {"id": 1, "name": "Milk 1L"}."""
    return psycopg.connect(DATABASE_URL, row_factory=dict_row)


class ItemIn(BaseModel):
    """What the client must send to create or update an item (the id is never sent; Postgres picks it).

    FastAPI checks these rules before our code runs, and answers 422 if one is broken."""
    model_config = ConfigDict(str_strip_whitespace=True)  # "  Milk " is saved as "Milk"

    name: str = Field(min_length=1)
    category: str | None = None
    quantity: int = Field(default=0, ge=0, le=999_999)    # ge: at least, le: at most
    price: float = Field(ge=0, le=9_999_999)              # rupees
    barcode: str | None = Field(default=None, pattern=r"^\d{8,14}$")  # 8 to 14 digits, or none


# A second item with the same barcode breaks the UNIQUE rule in schema.sql. Answer 409 ("conflict").
@app.exception_handler(psycopg.errors.UniqueViolation)
def barcode_taken(request, error):
    return JSONResponse(status_code=409, content={"detail": "Another product already has this barcode"})


# READ (all items): GET /items
# READ (by barcode): GET /items?barcode=8901262260091   gives [] or a list with that one item
@app.get("/items")
def list_items(barcode: str | None = None):
    with get_db() as conn:
        if barcode:
            return conn.execute("SELECT * FROM items WHERE barcode = %s", (barcode,)).fetchall()
        return conn.execute("SELECT * FROM items ORDER BY id").fetchall()


# READ (one item): GET /items/5
@app.get("/items/{item_id}")
def get_item(item_id: int):
    with get_db() as conn:
        row = conn.execute("SELECT * FROM items WHERE id = %s", (item_id,)).fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="Item not found")
    return row


# CREATE: POST /items   (the new item's details are in the request body as JSON)
@app.post("/items", status_code=201)
def create_item(item: ItemIn):
    with get_db() as conn:
        row = conn.execute(
            "INSERT INTO items (name, category, quantity, price, barcode) VALUES (%s, %s, %s, %s, %s) RETURNING *",
            (item.name, item.category, item.quantity, item.price, item.barcode),
        ).fetchone()
    return row


# UPDATE: PUT /items/5   (sends the full new details for item 5)
@app.put("/items/{item_id}")
def update_item(item_id: int, item: ItemIn):
    with get_db() as conn:
        row = conn.execute(
            "UPDATE items SET name = %s, category = %s, quantity = %s, price = %s, barcode = %s WHERE id = %s RETURNING *",
            (item.name, item.category, item.quantity, item.price, item.barcode, item_id),
        ).fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="Item not found")
    return row


# DELETE: DELETE /items/5
@app.delete("/items/{item_id}")
def delete_item(item_id: int):
    with get_db() as conn:
        row = conn.execute("DELETE FROM items WHERE id = %s RETURNING *", (item_id,)).fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="Item not found")
    return row


# ---- Extras from outside APIs (see outside.py) ----

# If an outside API is down or slow, answer 502: "the server I depend on failed". Stock is not affected.
@app.exception_handler(httpx.HTTPError)
def outside_api_failed(request, error):
    return Response(status_code=502)


# BARCODE: GET /barcode/8901058000290   (8 to 14 digits)
@app.get("/barcode/{code}")
def barcode(code: str = UrlPath(pattern=r"^\d{8,14}$")):
    product = outside.find_barcode(code)
    if product is None:
        raise HTTPException(status_code=404, detail="Barcode not known")
    return product


# WEATHER: GET /weather
@app.get("/weather")
def weather():
    return outside.get_weather()


# NEXT HOLIDAYS: GET /holidays
@app.get("/holidays")
def holidays():
    return outside.get_next_holidays()


# SHELF LABEL: GET /items/5/label   (a QR code picture)
@app.get("/items/{item_id}/label")
def item_label(item_id: int):
    item = get_item(item_id)
    return Response(outside.make_qr(f"{item['name']} (ID {item['id']})"), media_type="image/png")


# ---- Test the email alerts ----

# The CloudWatch alarms in aws-resources.md. Forcing one into ALARM sends its real email through SNS;
# a minute or so later CloudWatch checks the real numbers again and sends the "back to OK" email.
ALARMS = {
    "cpu": "inventory-app-cpu-high",
    "memory": "inventory-app-memory-high",
    "disk": "inventory-app-disk-high",
    "status": "inventory-app-status-check-failed",
}
COOLDOWN = 60                      # seconds between tests, so the public page can't flood the inbox
last_test = 0.0


# TEST ALERT: POST /alerts/cpu   (or memory, disk, status)
@app.post("/alerts/{name}")
def test_alert(name: Literal["cpu", "memory", "disk", "status"]):
    global last_test
    wait = round(last_test + COOLDOWN - time.time())
    if wait > 0:
        raise HTTPException(status_code=429, detail=f"Wait {wait} seconds before the next test")
    try:
        boto3.client("cloudwatch", region_name="ap-southeast-2").set_alarm_state(
            AlarmName=ALARMS[name], StateValue="ALARM", StateReason="Test from the inventory page")
    except (BotoCoreError, ClientError) as error:
        raise HTTPException(status_code=502, detail=f"CloudWatch refused: {error}")
    last_test = time.time()
    return {"alarm": ALARMS[name], "state": "ALARM"}


# The web page, once it has been built (as it is in the Docker image). While developing, Vite
# serves the page instead. This comes last, so /items is matched first.
if Path("frontend/dist").is_dir():
    app.mount("/", StaticFiles(directory="frontend/dist", html=True))
