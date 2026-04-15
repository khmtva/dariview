import base64
import json
import urllib.request
import urllib.error

path = 'test_aspirin.png'
with open(path, 'rb') as f:
    image_data = f.read()

payload = {
    'image': 'data:image/png;base64,' + base64.b64encode(image_data).decode('utf-8')
}

req = urllib.request.Request(
    'http://127.0.0.1:8008/api/v1/medicines/recognize-base64',
    data=json.dumps(payload).encode('utf-8'),
    headers={'Content-Type': 'application/json'},
)

try:
    with urllib.request.urlopen(req, timeout=20) as resp:
        print('STATUS', resp.status)
        print(resp.read(2000).decode('utf-8', errors='replace'))
except urllib.error.HTTPError as e:
    print('HTTP', e.code)
    print(e.read().decode('utf-8', errors='replace'))
except Exception as e:
    print('ERROR', repr(e))
