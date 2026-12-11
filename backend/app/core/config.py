from functools import lru_cache
from pydantic import model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file='.env', env_file_encoding='utf-8', extra='ignore')

    app_name: str = 'SmartExpense API'
    environment: str = 'development'
    database_url: str = 'sqlite:///./smartexpense.db'
    jwt_secret: str = 'development-only-secret-change-this-before-deploying-32-chars'
    jwt_algorithm: str = 'HS256'
    access_token_minutes: int = 20
    refresh_token_days: int = 14
    cors_origins: str = 'http://localhost:3000,http://localhost:8080'
    demo_mode: bool = True
    demo_email: str = 'demo@smartexpense.local'
    demo_password: str = 'Demo-Only-Change-Me'
    ai_provider: str = 'mock'
    openai_api_key: str | None = None
    openai_model: str = 'gpt-4o-mini'
    max_receipt_bytes: int = 8 * 1024 * 1024
    auto_create_tables: bool = True

    @model_validator(mode='after')
    def production_requires_explicit_secrets(self):
        if self.environment.casefold() == 'production':
            if len(self.jwt_secret) < 32 or self.jwt_secret.startswith('development-only'):
                raise ValueError('Production requires a random JWT_SECRET of at least 32 characters')
            if self.demo_mode:
                raise ValueError('Set DEMO_MODE=false in production')
            if '*' in self.cors_origin_list:
                raise ValueError('Production CORS_ORIGINS must list specific origins')
        return self

    @property
    def cors_origin_list(self) -> list[str]:
        return [origin.strip() for origin in self.cors_origins.split(',') if origin.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
