import pytest
from fastapi.testclient import TestClient

import main


@pytest.fixture(autouse=True)
def reset_state():
    main.memos.clear()
    main.next_id = 1


@pytest.fixture
def client():
    return TestClient(main.app)


def test_health(client):
    res = client.get("/health")
    assert res.status_code == 200
    assert res.json() == {"status": "ok"}


def test_create_memo(client):
    res = client.post("/memos", json={"text": "hello"})
    assert res.status_code == 201
    assert res.json() == {"id": 1, "text": "hello"}


def test_list_memos(client):
    client.post("/memos", json={"text": "hello"})
    res = client.get("/memos")
    assert res.status_code == 200
    assert res.json() == [{"id": 1, "text": "hello"}]


def test_delete_memo(client):
    client.post("/memos", json={"text": "hello"})
    res = client.delete("/memos/1")
    assert res.status_code == 204
    assert client.get("/memos").json() == []


def test_delete_missing_memo(client):
    res = client.delete("/memos/999")
    assert res.status_code == 404