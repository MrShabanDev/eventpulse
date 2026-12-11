#!/usr/bin/env python3
"""Temporary CI transport for full-resolution synthetic target review images.

Lossless 1170 x 2532 PNGs are uploaded as a separate Actions artifact. This
transport retains those dimensions but uses JPEG to fit the check-run limit.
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
PACKAGE = ROOT / 'review-full-resolution.zip'
ENCODED = ROOT / 'review-full-resolution.b64'
CHUNK_SIZE = 40000
MAX_CHUNKS = 49  # GitHub retains at most 50 annotations, including metadata.


def prepare():
    images = sorted(ROOT.glob('*.png'))
    if len(images) != 5:
        raise SystemExit(f'expected five target captures, found {len(images)}')
    for quality in (86, 80, 74, 68, 62, 56):
        with zipfile.ZipFile(PACKAGE, 'w', compression=zipfile.ZIP_STORED) as archive:
            for path in images:
                with Image.open(path) as source:
                    image = source.convert('RGB')
                    if image.size != (1170, 2532):
                        raise SystemExit(f'unexpected dimensions: {path} {image.size}')
                    data = io.BytesIO()
                    image.save(data, format='JPEG', quality=quality, optimize=True, subsampling=0)
                    archive.writestr(path.stem + '.jpg', data.getvalue())
        raw = PACKAGE.read_bytes()
        encoded = base64.b64encode(raw).decode('ascii')
        count = math.ceil(len(encoded) / CHUNK_SIZE)
        if count <= MAX_CHUNKS:
            break
    else:
        raise SystemExit(f'full-resolution review package exceeds transport limit: {count} chunks')
    ENCODED.write_text(encoded)
    print(f'::notice::EP_TARGET_META:{hashlib.sha256(raw).hexdigest()}:{len(raw)}:{count}:{quality}')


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
