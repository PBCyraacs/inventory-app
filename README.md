# Supermarket Inventory

A small app for tracking supermarket stock, built step by step to learn how a web page, an API and a database fit together. It is kept simple on purpose.

_Last updated: 2026-12-17_

## Tech

| Part | Choice |
|---|---|
| Backend | Python, FastAPI (run by uvicorn) |
| Database | PostgreSQL, installed directly (no Docker) |
| Python to database | psycopg 3, with plain SQL |
| Frontend | One HTML file with plain JavaScript and CSS |
| New frontend (in progress) | React, built with Vite, in `frontend/` |

## Done

- [x] **Step 1: setup.** Postgres database, `items` table, Python virtual environment
- [x] **Step 2: first API.** `GET /items`
- [x] **Step 3: the other 4 APIs.** Get one, create, update, delete
- [x] **Sample data.** 100 products in 10 categories, priced in rupees
- [x] **Step 4: web page.** Table of items, with a form to add and edit, and delete buttons
- [x] **Low-stock warning.** Banner and badges for items with fewer than 10 in stock
- [x] **Nicer styling.** Simple CSS, no framework
- [x] **Code on GitHub**
- [x] **React starter.** Vite app in `frontend/` (JavaScript)
- [x] **Install script.** `install.sh` sets up everything on a new machine
- [x] **React `ItemTable`.** Shows the real items from `GET /items`
- [x] **React `StockBadge`.** In stock / Low stock / Out of stock label in each row
- [x] **React `LowStockBanner`.** Restocking warning above the table, emptiest items first

## Next: React frontend

The backend and its 5 APIs stay the same. `index.html` stays until the React version works.

- [ ] `ItemForm`: add and edit items (`POST` and `PUT`)
- [ ] Delete buttons (`DELETE`)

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
| `install.sh` | Installs everything the app needs and sets up the database |
| `requirements.txt` | Python packages and their versions |
| `frontend/` | The new React frontend. `src/App.jsx` is the page, `src/ItemTable.jsx` is the table, `src/StockBadge.jsx` is the stock label, `src/LowStockBanner.jsx` is the restocking warning, `package.json` lists its packages |
| `CLAUDE.md` | Instructions for Claude Code, including keeping this README up to date |

## Run it

First time only (Ubuntu):

```bash
./install.sh
```

It asks for your Linux password, then installs PostgreSQL, Python's venv support, Node.js, and the Python and frontend packages. It also creates the database and adds the sample products if the table is empty. It is safe to run again.

To reset the data to the samples (password: `inventory`):

```bash
psql -h localhost -U inventory -d inventory -f seed.sql
```

`seed.sql` deletes every existing item before adding the samples. Run it again only when you want to reset the data.

Every time:

```bash
.venv/bin/uvicorn main:app --reload
```

Then open http://127.0.0.1:8000.

For the React version, keep that running (it supplies the items) and in a second terminal:

```bash
cd frontend
npm run dev
```

Then open http://localhost:5173.
