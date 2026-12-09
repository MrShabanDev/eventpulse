#!/usr/bin/env python3
"""Decode the synthetic rendered ticket image using an independent decoder."""
from pathlib import Path

import zxingcpp
from PIL import Image

path = Path('build/design-captures/04-ticket.png')
with Image.open(path) as image:
    decoded = zxingcpp.read_barcodes(image.convert('RGB'))
values = [item.text for item in decoded]
expected = 'EP-0123456789ABCDEF0123456789ABCDEF'
if values != [expected]:
    raise SystemExit(f'Unexpected decoded QR payloads: {values!r}')
print('Decoded the synthetic ticket QR payload successfully.')
