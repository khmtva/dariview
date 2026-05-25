# -*- coding: utf-8 -*-
with open('app/services/medicine_service.py', 'r', encoding='utf-8') as f:
    lines = f.readlines()

print(f"Line 165: {repr(lines[164])}")
print(f"Line 165 contains 'vitamins': {'vitamins' in lines[164]}")
print(f"Line 165 contains 'Витамины': {'Витамины' in lines[164]}")
print(f"Line 165 contains 'Витамины': {'Витамины' in lines[164]}")

# Try to fix it
lines[164] = lines[164].replace('Витамины', 'Витамины')

with open('app/services/medicine_service.py', 'w', encoding='utf-8') as f:
    f.writelines(lines)

print(f"Fixed line 165 to: {repr(lines[164])}")
