"""
Сервис для работы с Государственным реестром лекарственных средств Казахстана (data.egov.kz)
"""

import httpx
from typing import List, Optional, Dict, Any


class KazakhstanRegistryService:
    """
    Сервис для поиска лекарств в государственном реестре Казахстана.
    API: https://data.egov.kz/api/v4/pharmaceutical_registry
    """

    def __init__(self, base_url: str = "https://data.egov.kz/api/v4/pharmaceutical_registry"):
        self.base_url = base_url
        self.client = httpx.AsyncClient(timeout=30.0)

    async def search_medicines_in_registry(self, medicine_name: str) -> List[Dict[str, Any]]:
        """
        Поиск лекарства в госреестре Казахстана по торговому названию или МНН.

        Args:
            medicine_name: Торговое название или МНН лекарства

        Returns:
            Список найденных лекарств с данными из реестра
        """
        try:
            # Сначала пробуем поиск по торговому названию
            encoded_name = medicine_name.replace(' ', '%20')
            response = await self.client.get(
                f"{self.base_url}?query=trade_name%3D%22{encoded_name}%22",
                headers={"Accept": "application/json"}
            )
            response.raise_for_status()
            data = response.json()

            # Если по торговому названию не найдено → пробуем по МНН
            if not data or len(data) == 0:
                response = await self.client.get(
                    f"{self.base_url}?query=inn%3D%22{encoded_name}%22",
                    headers={"Accept": "application/json"}
                )
                response.raise_for_status()
                data = response.json()

            # Обработка результата
            results = []
            for item in data:
                results.append({
                    "id": item.get("id") or item.get("registration_number", ""),
                    "trade_name": item.get("trade_name") or item.get("name", ""),
                    "inn": item.get("inn") or item.get("active_substance", ""),
                    "form": item.get("form") or item.get("dosage_form", ""),
                    "manufacturer": item.get("manufacturer") or item.get("producer", ""),
                    "country": item.get("country", "Казахстан"),
                    "registration_number": item.get("registration_number", ""),
                    "valid_until": item.get("valid_until", ""),
                })

            return results

        except httpx.HTTPError as e:
            print(f"Ошибка при запросе к госреестру: {e}")
            return []
        except Exception as e:
            print(f"Неожиданная ошибка: {e}")
            return []

    async def close(self):
        """Закрыть HTTP клиент"""
        await self.client.aclose()
