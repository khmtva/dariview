"""
NDDA (ndda.kz) - Клиент для работы с API Государственного реестра
лекарственных средств Республики Казахстан.
"""

import httpx
import asyncio
import logging
from typing import Optional

logger = logging.getLogger(__name__)

BASE_URL = "https://www.ndda.kz/api"


class NDDAClient:
    """
    Асинхронный клиент для работы с API NDDA (ndda.kz).

    Доступные endpoints:
      - /Medicine       — лекарства (торговое название, МНН, производитель и т.д.)
      - /IntNames       — международные непатентованные названия (МНН)
      - /DrugTypes      — типы препаратов
      - /Dosage         — лекарственные формы
      - /Measures       — единицы измерения

    Все запросы поддерживают фильтрацию через query-параметры (LIKE %%).
    """

    def __init__(self, timeout: float = 30.0):
        self.timeout = timeout

    async def _get(self, endpoint: str, params: Optional[dict] = None) -> dict | list | None:
        url = f"{BASE_URL}/{endpoint}"
        async with httpx.AsyncClient(timeout=self.timeout) as client:
            try:
                response = await client.get(url, params=params)
                response.raise_for_status()
                data = response.json()
                if isinstance(data, dict) and data.get("status") == 200:
                    return data.get("data")
                return data
            except httpx.HTTPStatusError as e:
                logger.error(f"HTTP error {e.response.status_code} for {url}: {e}")
            except httpx.RequestError as e:
                logger.error(f"Request error for {url}: {e}")
            except Exception as e:
                logger.error(f"Unexpected error for {url}: {e}")
        return None

    # ──────────────────────────────────────────────
    # Лекарства
    # ──────────────────────────────────────────────

    async def search_medicines(self, name: str) -> list[dict]:
        """Поиск лекарств по торговому названию (LIKE %%)."""
        result = await self._get("Medicine", params={"name": name})
        if isinstance(result, list):
            return result
        if isinstance(result, dict):
            return [result]
        return []

    async def get_medicine_by_id(self, medicine_id: str) -> Optional[dict]:
        """Получить лекарство по ID."""
        result = await self._get("Medicine", params={"id": medicine_id})
        if isinstance(result, list) and result:
            return result[0]
        return result if isinstance(result, dict) else None

    # ──────────────────────────────────────────────
    # МНН (международные непатентованные названия)
    # ──────────────────────────────────────────────

    async def search_int_names(self, name_ru: str) -> list[dict]:
        """Поиск по МНН на русском (LIKE %%)."""
        result = await self._get("IntNames", params={"name_ru": name_ru})
        if isinstance(result, list):
            return result
        if isinstance(result, dict):
            return [result]
        return []

    async def get_all_int_names(self) -> list[dict]:
        """Получить все МНН из реестра."""
        result = await self._get("IntNames")
        return result if isinstance(result, list) else []

    # ──────────────────────────────────────────────
    # Справочники
    # ──────────────────────────────────────────────

    async def get_drug_types(self) -> list[dict]:
        """Типы препаратов (Лекарственный, Иммунобиологический и т.д.)."""
        result = await self._get("DrugTypes")
        return result if isinstance(result, list) else []

    async def get_dosage_forms(self, name: Optional[str] = None) -> list[dict]:
        """Лекарственные формы (Жидкие, Твёрдые и т.д.)."""
        params = {"name": name} if name else None
        result = await self._get("Dosage", params=params)
        return result if isinstance(result, list) else []

    async def get_measures(self) -> list[dict]:
        """Единицы измерения (мг, г, мл и т.д.)."""
        result = await self._get("Measures")
        return result if isinstance(result, list) else []
