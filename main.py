from pathlib import Path

import psycopg
from fastapi import FastAPI, HTTPException
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from psycopg.rows import dict_row
from pydantic import BaseModel

# How to reach the database (moved out of the code in a later step).
DATABASE_URL = "host=localhost dbname=inventory user=inventory password=inventory"

app = FastAPI(title="Supermarket Inventory")


def get_db():
    """Open a connection to Postgres. Rows come back as dicts, e.g. {"id": 1, "name": "Milk 1L"}."""
    return psycopg.connect(DATABASE_URL, row_factory=dict_row)


class ItemIn(BaseModel):
    """What the client must send to create or update an item (the id is never sent; Postgres picks it)."""
    name: str
    category: str | None = None
    quantity: int = 0
    price: float  # rupees


# READ (all items): GET /items
@app.get("/items")
def list_items():
    with get_db() as conn:
        rows = conn.execute("SELECT * FROM items ORDER BY id").fetchall()
    return rows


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
            "INSERT INTO items (name, category, quantity, price) VALUES (%s, %s, %s, %s) RETURNING *",
            (item.name, item.category, item.quantity, item.price),
        ).fetchone()
    return row


# UPDATE: PUT /items/5   (sends the full new details for item 5)
@app.put("/items/{item_id}")
def update_item(item_id: int, item: ItemIn):
    with get_db() as conn:
        row = conn.execute(
            "UPDATE items SET name = %s, category = %s, quantity = %s, price = %s WHERE id = %s RETURNING *",
            (item.name, item.category, item.quantity, item.price, item_id),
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


# The web page. If the React page has been built (as it is in the Docker image), send that.
# Otherwise GET / sends the old index.html. This comes last, so /items is matched first.
if Path("frontend/dist").is_dir():
    app.mount("/", StaticFiles(directory="frontend/dist", html=True))
else:
    @app.get("/", include_in_schema=False)
    def home():
        return FileResponse("index.html")
