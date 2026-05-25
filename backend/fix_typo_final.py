# -*- coding: utf-8 -*-
with open('app/services/medicine_service.py', 'r', encoding='utf-8') as f:
    content = f.read()

# The typo is "Витамины" (missing 'т') should be "Витамины"
content = content.replace('Витамины', 'Витамины')

with open('app/services/medicine_service.py', 'w', encoding='utf-8') as f:
    f.write(content)

print("Fixed!")
