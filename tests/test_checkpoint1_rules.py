# Checkpoint 1: bad input is refused. FastAPI answers 422 before our code runs, so no database is needed.
import pytest


@pytest.mark.parametrize("bad_item", [
    {"name": "Milk", "price": -1},                       # negative price
    {"name": "", "price": 10},                           # no name
    {"name": "Milk", "price": 10, "quantity": -5},       # negative stock
    {"name": "Milk", "price": 10, "barcode": "abc"},     # not a barcode
])
def test_bad_item_is_refused(client, bad_item):
    assert client.post("/items", json=bad_item).status_code == 422
