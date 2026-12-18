-- Creates the one table this app uses.
-- Run it with:  psql -h localhost -U inventory -d inventory -f schema.sql
-- Then add sample products with seed.sql.

CREATE TABLE IF NOT EXISTS items (
    id       SERIAL PRIMARY KEY,              -- 1, 2, 3... filled in automatically
    name     TEXT NOT NULL,                   -- e.g. 'Toned Milk 1L' (required)
    category TEXT,                            -- e.g. 'Dairy' (optional)
    quantity INTEGER NOT NULL DEFAULT 0,      -- how many are in stock
    price    NUMERIC(10, 2) NOT NULL,         -- price in rupees (₹), exact to the paisa, e.g. 68.00
    barcode  TEXT UNIQUE                      -- e.g. '8901262260091' (optional, but no two items can share one)
);

-- Databases made before the barcode column existed: add it. Does nothing if it is already there.
ALTER TABLE items ADD COLUMN IF NOT EXISTS barcode TEXT UNIQUE;
