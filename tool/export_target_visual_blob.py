#!/usr/bin/env python3
"""Temporary transport for synthetic, lossless review captures.

The runner uploads one unreferenced Git blob; it does not change a branch or
commit. The blob contains only offline fixtures from target_visual_capture_test.
The regular Actions artifact remains the canonical CI output.
"""
import base64
import hashlib
import io
import json
import os
import urllib.request
import zipfile
from pathlib import Path

root = Path('build/target-captures')
images = sorted(root.glob('*.png'))
if len(images) != 5:
    raise SystemExit(f'expected five target captures, found {len(images)}')

buffer = io.BytesIO()
with zipfile.ZipFile(buffer, 'w', compression=zipfile.ZIP_DEFLATED) as archive:
    for path in images:
        archive.write(path, arcname=path.name)
raw = buffer.getvalue()
payload = json.dumps({
    'content': base64.b64encode(raw).decode('ascii'),
    'encoding': 'base64',
}).encode('utf-8')
request = urllib.request.Request(
    f"{os.environ['GITHUB_API_URL']}/repos/{os.environ['GITHUB_REPOSITORY']}/git/blobs",
    data=payload,
    method='POST',
    headers={
        'Accept': 'application/vnd.github+json',
        'Authorization': f"Bearer {os.environ['GITHUB_TOKEN']}",
        'Content-Type': 'application/json',
        'X-GitHub-Api-Version': '2022-11-28',
    },
)
with urllib.request.urlopen(request, timeout=120) as response:
    result = json.load(response)
sha = result['sha']
if len(sha) != 40 or any(c not in '0123456789abcdef' for c in sha):
    raise SystemExit('GitHub returned an unexpected blob identifier')
print(f'::notice::EP_TARGET_BLOB:{sha}:{hashlib.sha256(raw).hexdigest()}:{len(raw)}')
