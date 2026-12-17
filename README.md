# Supermarket Inventory

A small app for tracking supermarket stock, built step by step to learn how a web page, an API and a database fit together. It is kept simple on purpose.

_Last updated: 2026-12-17_

## Tech

| Part | Choice |
|---|---|
| Backend | Python, FastAPI (run by uvicorn) |
| Database | PostgreSQL, installed directly (no Docker) |
| Python to database | psycopg 3, with plain SQL |
| Frontend | One HTML file with plain JavaScript and CSS (React is next) |

## Done

- [x] **Step 1: setup.** Postgres database, `items` table, Python virtual environment
- [x] **Step 2: first API.** `GET /items`
- [x] **Step 3: the other 4 APIs.** Get one, create, update, delete
- [x] **Sample data.** 100 products in 10 categories, priced in rupees
- [x] **Step 4: web page.** Table of items, with a form to add and edit, and delete buttons
- [x] **Low-stock warning.** Banner and badges for items with fewer than 10 in stock
- [x] **Nicer styling.** Simple CSS, no framework
- [x] **Code on GitHub**

## Next: React frontend

The backend and its 5 APIs stay the same. `index.html` stays until the React version works.

- [ ] Install Node.js
- [ ] Create a React app with Vite in `frontend/` (JavaScript, not TypeScript)
- [ ] Rebuild the page as components: `App`, `ItemForm`, `ItemTable`, `StockBadge`, `LowStockBanner`
- [ ] Connect it to the `/items` APIs

## Later: optional ideas

- [ ] Stricter input checks in the backend (only the page blocks negative quantities and prices today)
- [ ] Search by name or category
- [ ] Move the database password out of `main.py` into an environment variable

## APIs

| Action | Request | CRUD |
|---|---|---|
| List all items | `GET /items` | Read |
| Get one item | `GET /items/{id}` | Read |
| Add an item | `POST /items` | Create |
| Change an item | `PUT /items/{id}` | Update |
| Remove an item | `DELETE /items/{id}` | Delete |

`GET /` serves the web page. With the server running, you can try every API at http://127.0.0.1:8000/docs.

## Files

| File | What it is |
|---|---|
| `main.py` | Backend: the 5 APIs, plus the route that serves the page |
| `index.html` | Frontend |
| `schema.sql` | Creates the `items` table |
| `seed.sql` | Fills the table with the 100 sample products |
| `requirements.txt` | Python packages and their versions |
| `CLAUDE.md` | Instructions for Claude Code, including keeping this README up to date |

## Run it

First time only (Ubuntu):

```bash
sudo apt install -y postgresql python3-venv
sudo -u postgres psql -c "CREATE USER inventory WITH PASSWORD 'inventory';"
sudo -u postgres psql -c "CREATE DATABASE inventory OWNER inventory;"

python3 -m venv .venv
.venv/bin/pip install -r requirements.txt

# Both ask for the password: inventory
psql -h localhost -U inventory -d inventory -f schema.sql
psql -h localhost -U inventory -d inventory -f seed.sql
```

`seed.sql` deletes every existing item before adding the samples. Run it again only when you want to reset the data.

Every time:

```bash
.venv/bin/uvicorn main:app --reload
```

Then open http://127.0.0.1:8000.
