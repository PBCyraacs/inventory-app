# Supermarket Inventory: questions and answers

A small app for tracking supermarket stock, built to learn how a web page, an API and a database fit together. This file explains **why each thing is used**, as answers to the questions that came up along the way.

_Last updated: 2026-12-17_

**Jump to:** [The big picture](#the-big-picture) · [CRUD](#crud) · [Backend](#backend) · [Outside APIs](#outside-apis) · [Database](#database) · [Frontend](#frontend) · [Docker](#docker) · [Links and ports](#links-and-ports) · [Git, secrets and setup](#git-secrets-and-setup) · [Running it](#running-it) · [What is left](#what-is-left)

## The big picture

### What are the parts, and how do they connect?

```
Browser (React page)  →  Uvicorn  →  FastAPI (main.py)  →  psycopg  →  PostgreSQL
                                           ↓
                                  outside.py  →  4 outside APIs
```

The answer comes back the same way. Like a restaurant: the page is the customer, Uvicorn is the waiter, FastAPI is the kitchen and PostgreSQL is the pantry.

### Why not let the page talk to the database directly?

Anyone can read and change what runs in their own browser, so the page would give away the database password. The API sits in between: it keeps the password and decides what is allowed.

## CRUD

### What is CRUD?

The four things almost every app does with data: **C**reate, **R**ead, **U**pdate and **D**elete.

### Where does this app use it?

Each operation passes through all three layers. Follow a row from left to right:

| | What you do on the page | Page code (`frontend/src/`) | Request | API code (`main.py`) | SQL |
|---|---|---|---|---|---|
| **Create** | Add product | `handleSubmit` in `ItemForm.jsx` | `POST /items` | `create_item` | `INSERT` |
| **Read** (all) | Open the page | `loadItems` in `App.jsx` | `GET /items` | `list_items` | `SELECT` |
| **Read** (one) | Happens just before a − / + change | `changeQuantity` in `App.jsx` | `GET /items/5` | `get_item` | `SELECT ... WHERE id` |
| **Update** | Edit a product | `handleSubmit` in `ItemForm.jsx` | `PUT /items/5` | `update_item` | `UPDATE` |
| **Update** | Press − / + or type a quantity | `changeQuantity` in `App.jsx` | `PUT /items/5` | `update_item` | `UPDATE` |
| **Delete** | Delete, then confirm | `deleteItem` in `App.jsx` | `DELETE /items/5` | `delete_item` | `DELETE` |

### Do search, filters and sorting use CRUD?

No. The page already has every item from the first Read, so it searches, filters and sorts them in the browser without asking the API again.

### Why does − / + read the item before updating it?

`PUT` replaces the whole item. Reading the latest copy first means a change made in another tab is much less likely to be overwritten.

### Is that 5 different APIs?

No, it is one API with 5 **endpoints**, meaning 5 things you can ask it to do. They all come from the same program, like 5 dishes from one kitchen. The different APIs are in [Outside APIs](#outside-apis).

### How can I try the API without the page?

Start the API and open http://127.0.0.1:8000/docs. FastAPI makes that page by itself.

## Backend

### Why Python and FastAPI?

FastAPI turns an ordinary Python function into an API with one line, such as `@app.get("/items")`. It also checks incoming data and creates the `/docs` page, so there is little code to write.

### What is Uvicorn, and why is it needed?

It is the web server that runs the backend. FastAPI says what to do with each request, but it can't listen on the network itself. Uvicorn listens and passes requests to it. In `uvicorn main:app`, `main` is the file `main.py` and `app` is the variable inside it.

### Why does the API check the input when the form already does?

Anyone can send requests straight to the API without using the form. The backend is the last guard before the database, so it refuses blank names, negative numbers and huge numbers with status **422**: "I understood you, but the values break the rules".

### Why a `.venv` folder?

It keeps this project's Python packages separate from every other project's. `requirements.txt` lists them with exact versions, so every computer gets the same ones.

## Outside APIs

### Which APIs does this app use?

Five, counting its own. The other four belong to other people, are free, and need no account or key:

| API | What it is used for | Our endpoint |
|---|---|---|
| **Our Inventory API** | Storing and changing the stock | `/items`, `/items/{id}` |
| **Open Food Facts** | A barcode fills in the product's name and category | `GET /barcode/{code}` |
| **Open-Meteo** | The weather for the next 3 days | `GET /weather` |
| **Google's India holidays calendar** | The next 2 holidays | `GET /holidays` |
| **goqr.me** | The QR code on a shelf label | `GET /items/{id}/label` |

Strictly speaking, Google's is a public calendar file rather than an API that returns JSON. `outside.py` picks the dates and names out of it.

### Why does a stock app need weather and holidays?

They change what people buy. When a day reaches 34°, the page suggests checking Beverages. Heavy rain suggests Household, and some holidays within 14 days suggest a category too, such as Bakery for Christmas. Clicking a suggestion shows those products.

### Why doesn't the page call the outside APIs itself?

It asks our API, which asks them. That keeps all the outside calls in one file, `outside.py`, lets answers be saved and reused, and means the page only has to know one API.

### What happens if an outside API is down?

Only that extra is missing. The API answers **502** ("a server I depend on failed"), the page hides the weather or shows a short note, and stock keeps working.

### Why are the answers saved for a while?

The weather is kept for an hour and the holidays for a day, so the page loads faster and we don't keep asking free services for the same thing.

### Why isn't my barcode found?

Open Food Facts is filled in by volunteers, so many Indian products are missing. Type the details in by hand. The barcode itself isn't saved; it is only used for the look-up.

### What do the outside APIs get to see?

Only what they need: the barcode, the city's location, or the name and ID on a label. Your stock list is never sent.

### How do I change the city?

Change `CITY`, `LATITUDE` and `LONGITUDE` at the top of `outside.py`.

### Why httpx?

It is the Python library that sends requests to other websites. FastAPI answers requests, and httpx makes them.

## Database

### Why PostgreSQL?

The items must survive a restart, and a database is built for that. PostgreSQL is free and widely used, and it enforces rules such as "every item needs a name". Prices use its `NUMERIC` type, which stores them exactly to the paisa.

### Why psycopg and plain SQL?

psycopg is what lets Python talk to PostgreSQL. Writing the SQL by hand shows exactly what each API does, which is the point of a learning project. The `%s` placeholders keep user input separate from the SQL, so typed text can't run as a command.

### Why two SQL files?

`schema.sql` creates the empty table. `seed.sql` fills it with 100 sample products. `seed.sql` **deletes every existing item first**, so run it only to reset the data.

## Frontend

### Are we using React? Why?

Yes. With plain JavaScript, every change meant rebuilding the table by hand. With React, you change the data and it redraws what changed. The page is also split into small pieces called components, each with one job.

### What does each component do?

| File in `frontend/src/` | Its job |
|---|---|
| `App.jsx` | Holds the data, talks to the API and lays out the page |
| `StockTiles.jsx` | The big counts at the top, which also filter the list |
| `Upcoming.jsx` | The weather and holidays line, with its suggestions |
| `Toolbar.jsx` | Search, category and sort |
| `ItemTable.jsx` | The list of products |
| `QuantityControl.jsx` | The − 12 + control in each row |
| `StockBadge.jsx` | The stock label in each row |
| `ItemForm.jsx` | The add and edit form |
| `BarcodeLookup.jsx` | The barcode box in the add form |
| `ShelfLabel.jsx` | The printable label with a QR code |
| `Modal.jsx` | The pop-up that holds the form, the label and the delete question |
| `stock.js` | The rule for "out", "low" and "in stock" |
| `index.css` | All styles, with every colour named at the top |

### What is the stock badge?

The label showing whether a product needs restocking: **Out of stock** at 0, **Running low** from 1 to 9, and **In stock** from 10. It has an icon and words as well as a colour, so it still works for people who can't tell the colours apart.

### Why Node.js and Vite?

Browsers can't run React's JSX code directly, so it has to be converted first. **Vite** does that, and updates the page as you save. **Node.js** is what runs Vite. Both are only needed to develop and build the page, not to use it.

### Why does `vite.config.js` have a proxy?

While developing, the page is on port 5173 and the API is on port 8000. Browsers restrict requests between the two, so Vite passes `/items`, `/barcode`, `/weather` and `/holidays` on to the API.

### Why is the page designed this way?

The main question is "what needs restocking?", so the counts come first and the lowest stock is at the top of the list. The most common job, changing a quantity, can be done in the list without opening a form.

## Docker

### Why Docker?

Without it, another computer needs Python, Node.js, PostgreSQL and the setup steps. With it, that computer needs only Docker and one command. Day-to-day development here doesn't use it.

### What are an image, a container and a volume?

- **Image:** a packaged copy of the app.
- **Container:** that image, running.
- **Volume:** where the data is kept, so it survives when the container is replaced.

### Why is everything in one image?

To make it as easy as possible to run. Bigger projects usually put the database in its own container, so each part can be updated separately.

### What do the Docker files do?

`Dockerfile` is the recipe for the image. `start.sh` starts the database and then the API inside the container. `.dockerignore` lists what to leave out.

### How do I build and upload the image?

```bash
docker build -t pbcyraacs/inventory-app .
docker login -u pbcyraacs
docker push pbcyraacs/inventory-app
```

To try it on this computer first, run this and open http://localhost:8080. Nothing you change there is kept.

```bash
docker run --rm -p 127.0.0.1:8080:8000 pbcyraacs/inventory-app
```

### How do I run it on another laptop?

Install Docker there, then run this as one line and open http://localhost:8000:

```bash
docker run -d --name inventory --restart unless-stopped -p 127.0.0.1:8000:8000 -v inventory-data:/var/lib/postgresql/data pbcyraacs/inventory-app
```

It starts with the 100 sample products, not the items from this computer. The barcode, weather, holiday and label extras need internet; the stock list doesn't.

| To | Run |
|---|---|
| Stop / start it | `docker stop inventory` / `docker start inventory` |
| See what went wrong | `docker logs inventory` |
| Update it | `docker pull pbcyraacs/inventory-app`, then `docker rm -f inventory`, then the `docker run` command again |

The image is built for Intel and AMD chips. On an ARM computer, such as an M-series Mac, try adding `--platform linux/amd64` right after `docker run`.

## Links and ports

### Why did the links stop working?

`localhost` links exist only on your own computer, and only while the server behind them is running. Closing the terminal or pressing `Ctrl+C` stops it. The data is safe in the database either way.

### Which link shows what?

| Link | What is running | What you see |
|---|---|---|
| http://localhost:5173 | Vite, while developing | The page |
| http://localhost:8000/docs | Uvicorn, while developing | The API's endpoints (`/` shows "Not Found") |
| http://localhost:8080 | Docker trial run on this computer | The page |
| http://localhost:8000 | Docker on another laptop | The page |

### Docker's log said port 8000, so why did only 8080 work?

In `-p 127.0.0.1:8080:8000`, the first port (8080) is on your computer and the second (8000) is inside the container. The log is written inside the container, so it only knows about 8000. Open the first one.

## Git, secrets and setup

### What is the difference between GitHub and Docker Hub?

**GitHub** stores the code, for changing the app. **Docker Hub** stores the finished image, for running it. Pushing to one doesn't update the other.

### Why is the database password in `.env`?

So it isn't written in `main.py`, and each computer can have its own. Git ignores `.env`, so it is never uploaded. `.env.example` is the template. The practice password, `inventory`, is still visible in the template and setup files, so use a real one before putting this online.

### Why is there an `install.sh`?

It does the whole setup in one go: system packages, Node.js, Python and frontend packages, `.env` and the database. It is safe to run again, because it skips what exists and adds the sample products only if the table is empty.

### Why is there a `CLAUDE.md`?

It tells Claude Code how to work on this project, including keeping this file up to date.

## Running it

### How do I set it up the first time? (Ubuntu)

```bash
./install.sh
```

### How do I start it every time?

```bash
# Terminal 1: the API
.venv/bin/uvicorn main:app --reload
```

```bash
# Terminal 2: the page
cd frontend
npm run dev
```

Then open http://localhost:5173.

### How do I reset the data to the samples?

This deletes every item first. The password is `inventory`.

```bash
psql -h localhost -U inventory -d inventory -f seed.sql
```

## What is left

### What is done?

- [x] Database with 100 sample products
- [x] Our API with its 5 stock endpoints and input checks
- [x] 4 outside APIs: barcode look-up, weather, holidays and QR shelf labels
- [x] React page: add, edit, delete, change stock, search, filter and sort
- [x] Light, dark and phone layouts
- [x] Install script
- [x] Docker image built, tested on this computer and uploaded to Docker Hub

### What is next?

- [ ] Rebuild and upload the Docker image, so it includes the input checks and the outside APIs
- [ ] Run the Docker image on another computer
