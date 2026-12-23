# Checkpoint 2: the API and a real (temporary) Postgres work together.
import pytest

pytestmark = pytest.mark.usefixtures("empty_db")

MILK = {"name": "Milk 1L", "category": "Dairy", "quantity": 5, "price": 68, "barcode": "8901262260091"}


def test_health(client):
    assert client.get("/health").json() == {"status": "ok"}


def test_add_edit_delete(client):
    item = client.post("/items", json=MILK).json()
    assert client.get("/items").json() == [item]

    edited = client.put(f"/items/{item['id']}", json={**MILK, "quantity": 4}).json()
    assert edited["quantity"] == 4

    assert client.delete(f"/items/{item['id']}").status_code == 200
    assert client.get(f"/items/{item['id']}").status_code == 404


def test_same_barcode_twice_is_refused(client):
    assert client.post("/items", json=MILK).status_code == 201
    assert client.post("/items", json=MILK).status_code == 409
