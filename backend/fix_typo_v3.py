# -*- coding: utf-8 -*-
with open('app/services/medicine_service.py', 'r', encoding='utf-8') as f:
    lines = f.readlines()

# Line 165 (index 164) has the typo "Витамины" instead of "Витамины"
lines[164] = lines[164].replace('Витамины', 'Витамины')

with open('app/services/medicine_service.py', 'w', encoding='utf-8') as f:
    f.writelines(lines)

print(f"Fixed! Line 165 now: {repr(lines[164])}")
