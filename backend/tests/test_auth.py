from fastapi.testclient import TestClient
from tests.conftest import auth, register


def test_register_login_and_me(client: TestClient):
    tokens = register(client)
    assert tokens['user']['email'] == 'person@example.com'
    assert client.get('/api/v1/auth/me', headers=auth(tokens['access_token'])).json()['name'] == 'Test Person'
    login = client.post('/api/v1/auth/login', json={'email': 'PERSON@example.com', 'password': 'testing-pass-123'})
    assert login.status_code == 200
    assert login.json()['refresh_token'] != tokens['refresh_token']


def test_invalid_password_and_protected_route(client: TestClient):
    register(client)
    response = client.post('/api/v1/auth/login', json={'email': 'person@example.com', 'password': 'incorrect'})
    assert response.status_code in (401, 422)
    assert client.get('/api/v1/expenses').status_code == 401


def test_refresh_rotates_and_rejects_replay(client: TestClient):
    tokens = register(client)
    response = client.post('/api/v1/auth/refresh', json={'refresh_token': tokens['refresh_token']})
    assert response.status_code == 200
    rotated = response.json()
    assert rotated['refresh_token'] != tokens['refresh_token']
    replay = client.post('/api/v1/auth/refresh', json={'refresh_token': tokens['refresh_token']})
    assert replay.status_code == 401


def test_logout_revokes_refresh_token_and_delete_account_cascades(client: TestClient):
    tokens = register(client)
    headers = auth(tokens['access_token'])
    logged_out = client.post('/api/v1/auth/logout', headers=headers, json={'refresh_token': tokens['refresh_token']})
    assert logged_out.status_code == 204
    assert client.post('/api/v1/auth/refresh', json={'refresh_token': tokens['refresh_token']}).status_code == 401
    assert client.delete('/api/v1/auth/me', headers=headers).status_code == 204
    assert client.get('/api/v1/auth/me', headers=headers).status_code == 401
