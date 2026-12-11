import os

os.environ.update({
    'DATABASE_URL': 'sqlite:///:memory:',
    'JWT_SECRET': 'test-secret-that-is-at-least-32-characters-long',
    'DEMO_MODE': 'false',
    'AI_PROVIDER': 'mock',
    'AUTO_CREATE_TABLES': 'false',
})

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from app.core.database import Base, get_db
from app.core.limiter import limiter
from app.main import app


@pytest.fixture()
def client():
    limiter._storage.reset()
    engine = create_engine('sqlite://', connect_args={'check_same_thread': False}, poolclass=StaticPool)
    @event.listens_for(engine, 'connect')
    def _foreign_keys(connection, _record):
        cursor = connection.cursor()
        cursor.execute('PRAGMA foreign_keys=ON')
        cursor.close()
    Base.metadata.create_all(engine)
    test_sessions = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        db = test_sessions()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = override_get_db
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()
    limiter._storage.reset()
    Base.metadata.drop_all(engine)
    engine.dispose()


def register(client: TestClient, email: str = 'person@example.com', name: str = 'Test Person') -> dict:
    response = client.post('/api/v1/auth/register', json={'name': name, 'email': email, 'password': 'testing-pass-123'})
    assert response.status_code == 201, response.text
    return response.json()


def auth(token: str) -> dict[str, str]:
    return {'Authorization': f'Bearer {token}'}
