from datetime import date
from fastapi.testclient import TestClient
from tests.conftest import auth, register


def test_expense_crud_filters_and_ownership(client: TestClient):
    first = register(client)
    headers = auth(first['access_token'])
    created = client.post('/api/v1/expenses', headers=headers, json={
        'title': 'Market groceries', 'merchant': 'Marjane', 'category': 'Groceries', 'amount': 125.5,
        'date': date.today().isoformat(), 'note': 'weekly shop',
    })
    assert created.status_code == 201, created.text
    expense_id = created.json()['id']
    listed = client.get('/api/v1/expenses?q=Marjane&category=Groceries', headers=headers).json()
    assert listed['total'] == 1
    changed = client.put(f'/api/v1/expenses/{expense_id}', headers=headers, json={'amount': 99.25})
    assert changed.status_code == 200 and changed.json()['amount'] == 99.25

    second = register(client, 'another@example.com', 'Other Person')
    other_headers = auth(second['access_token'])
    assert client.get(f'/api/v1/expenses/{expense_id}', headers=other_headers).status_code == 404
    assert client.get('/api/v1/expenses', headers=other_headers).json()['total'] == 0
    assert client.delete(f'/api/v1/expenses/{expense_id}', headers=other_headers).status_code == 404
    assert client.delete(f'/api/v1/expenses/{expense_id}', headers=headers).status_code == 204


def test_expense_rejects_non_positive_amount(client: TestClient):
    token = register(client)['access_token']
    response = client.post('/api/v1/expenses', headers=auth(token), json={
        'title': 'Invalid', 'category': 'Other', 'amount': -10,
    })
    assert response.status_code == 422


def test_budget_upsert_is_scoped_to_current_user(client: TestClient):
    first = register(client)
    headers = auth(first['access_token'])
    body = {'category': 'Groceries', 'amount': 900, 'period': date.today().isoformat(), 'currency': 'MAD'}
    created = client.post('/api/v1/budgets', headers=headers, json=body)
    body['amount'] = 1200
    updated = client.post('/api/v1/budgets', headers=headers, json=body)
    assert created.status_code == 201
    assert updated.status_code == 201
    assert created.json()['id'] == updated.json()['id']
    assert updated.json()['amount'] == 1200
    second = register(client, 'another@example.com', 'Other Person')
    assert client.get('/api/v1/budgets', headers=auth(second['access_token'])).json() == []
