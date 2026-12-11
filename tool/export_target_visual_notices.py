#!/usr/bin/env python3
"""Temporary CI transport of synthetic target-screen review thumbnails.

Full 1170 x 2532 PNG captures are uploaded separately as an Actions artifact.
"""
import base64
import hashlib
import io
import math
import sys
import zipfile
from pathlib import Path

from PIL import Image

ROOT = Path('build/target-captures')
PACKAGE = ROOT / 'review-thumbnails.zip'
ENCODED = ROOT / 'review-thumbnails.b64'
CHUNK_SIZE = 3000


def prepare():
    images = sorted(ROOT.glob('*.png'))
    if len(images) != 5:
        raise SystemExit(f'expected five target captures, found {len(images)}')
    with zipfile.ZipFile(PACKAGE, 'w', compression=zipfile.ZIP_STORED) as archive:
        for path in images:
            with Image.open(path) as source:
                image = source.convert('RGB')
                image.thumbnail((480, 1040), Image.Resampling.LANCZOS)
                data = io.BytesIO()
                image.save(data, format='JPEG', quality=50, optimize=True)
                archive.writestr(path.stem + '.jpg', data.getvalue())
    raw = PACKAGE.read_bytes()
    encoded = base64.b64encode(raw).decode('ascii')
    ENCODED.write_text(encoded)
    count = math.ceil(len(encoded) / CHUNK_SIZE)
    if count > 80:
        raise SystemExit(f'capture package exceeds transport limit: {count} chunks')
    print(f'::notice::EP_TARGET_META:{hashlib.sha256(raw).hexdigest()}:{len(raw)}:{count}')


def emit(start, end):
    data = ENCODED.read_text()
    for index in range(start, min(end, math.ceil(len(data) / CHUNK_SIZE))):
        chunk = data[index * CHUNK_SIZE:(index + 1) * CHUNK_SIZE]
        print(f'::notice::EP_TARGET_{index:03d}:{chunk}')


if __name__ == '__main__':
    if sys.argv[1] == 'prepare':
        prepare()
    elif sys.argv[1] == 'emit':
        emit(int(sys.argv[2]), int(sys.argv[3]))
    else:
        raise SystemExit('use prepare or emit START END')
