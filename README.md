# Supermarket Inventory

A small app for tracking supermarket stock, built step by step to learn how a web page, an API and a database fit together. It is kept simple on purpose.

_Last updated: 2026-12-17_

## Tech

| Part | Choice |
|---|---|
| Backend | Python, FastAPI (run by uvicorn) |
| Database | PostgreSQL, installed directly |
| Running it elsewhere | One Docker image holding the page, the API and the database |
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
- [x] **React `LowStockBanner`.** Since replaced by the stock counts at the top
- [x] **React `ItemForm`.** Add and edit items with `POST` and `PUT`
- [x] **React delete buttons.** Remove an item with `DELETE`, after asking
- [x] **New design.** Stock counts that double as filters, lowest stock first, and light, dark and phone layouts
- [x] **Change stock in the list.** − and + buttons, or type a number
- [x] **Search, category filter and sorting**
- [x] **Docker image.** Built, tested on this computer and uploaded to Docker Hub as `pbcyraacs/inventory-app`

## Next: React frontend

The backend and its 5 APIs stay the same. `index.html` stays until the React version works.

- [ ] Run the Docker image on another computer
- [ ] Retire `index.html`: the backend already serves the React page when it has been built, so the old one can go

## Later: optional ideas

- [ ] Stricter input checks in the backend (only the page blocks negative quantities and prices today)
- [ ] Move the database password out of `main.py` into an environment variable

## APIs

| Action | Request | CRUD |
|---|---|---|
| List all items | `GET /items` | Read |
| Get one item | `GET /items/{id}` | Read |
| Add an item | `POST /items` | Create |
| Change an item | `PUT /items/{id}` | Update |
| Remove an item | `DELETE /items/{id}` | Delete |

`GET /` serves the web page: the React one if `frontend/dist` exists, otherwise `index.html`. With the server running, you can try every API at http://127.0.0.1:8000/docs.

## Files

| File | What it is |
|---|---|
| `main.py` | Backend: the 5 APIs, plus the route that serves the page |
| `index.html` | Frontend |
| `schema.sql` | Creates the `items` table |
| `seed.sql` | Fills the table with the 100 sample products |
| `install.sh` | Installs everything the app needs and sets up the database |
| `Dockerfile` | Recipe for the Docker image |
| `start.sh` | Starts the database and the API inside the Docker container |
| `.dockerignore` | What to leave out of the Docker image |
| `requirements.txt` | Python packages and their versions |
| `frontend/` | The React frontend. `package.json` lists its packages; the components are in `src/`, listed below |
| `CLAUDE.md` | Instructions for Claude Code, including keeping this README up to date |

In `frontend/src/`:

| File | What it is |
|---|---|
| `App.jsx` | Holds the data, talks to the API and lays out the page |
| `StockTiles.jsx` | The big counts at the top, which also filter the list |
| `Toolbar.jsx` | Search, category and sort |
| `ItemTable.jsx` | The list of products |
| `QuantityControl.jsx` | The − 12 + control in each row |
| `StockBadge.jsx` | The stock level label in each row |
| `ItemForm.jsx` | The add and edit form |
| `Modal.jsx` | The pop-up window that holds the form and the delete question |
| `stock.js` | The rule for "out", "low" and "in stock" |
| `index.css` | All styles, with every colour named at the top |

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

## Run it on another computer (Docker)

Build and upload, on this computer:

```bash
docker build -t pbcyraacs/inventory-app .
docker login
docker push pbcyraacs/inventory-app
```

Run it on the other computer, which only needs Docker:

```bash
docker run -d --name inventory --restart unless-stopped -p 127.0.0.1:8000:8000 -v inventory-data:/var/lib/postgresql/data pbcyraacs/inventory-app
```

Then open http://localhost:8000. It starts with the 100 sample products, not the items from this computer. Changes are kept in the `inventory-data` volume, even if the container is removed.

| To | Run |
|---|---|
| Stop / start it | `docker stop inventory` / `docker start inventory` |
| See what went wrong | `docker logs inventory` |
| Update it | `docker pull pbcyraacs/inventory-app`, then `docker rm -f inventory`, then the `docker run` command again |
