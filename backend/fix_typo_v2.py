# -*- coding: utf-8 -*-
with open('app/services/medicine_service.py', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i, line in enumerate(lines):
    if '"vitamins"' in line and 'Витамины' in line:
        print(f"Found line {i+1}: {repr(line)}")
        lines[i] = line.replace('Витамины', 'Витамины')
        print(f"Fixed to: {repr(lines[i])}")

with open('app/services/medicine_service.py', 'w', encoding='utf-8') as f:
    f.writelines(lines)

print("Done!")
