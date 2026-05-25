# -*- coding: utf-8 -*-
with open('app/services/medicine_service.py', 'r', encoding='utf-8') as f:
    lines = f.readlines()

# Fix line 165 (index 164)
lines[164] = '            "vitamins": "Витамины и БАДы",\n'

with open('app/services/medicine_service.py', 'w', encoding='utf-8') as f:
    f.writelines(lines)

print("Fixed line 165!")
