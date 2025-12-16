import random
from typing import Dict, Optional

class ImageRecognitionService:
    def __init__(self):
        pass
    
    async def recognize_medicine(self, image_path: str) -> Optional[Dict]:
        return {
            'medicine_id': 'med_1234',
            'medicine_name': 'Аспирин',
            'confidence': 0.85
        }