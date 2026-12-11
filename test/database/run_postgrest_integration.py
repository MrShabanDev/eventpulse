#!/usr/bin/env python3
"""Run Flutter repository tests against an isolated local PostgREST fixture.

The CI job starts a disposable PostgREST/SQL stack with synthetic data. This
proxy only accepts loopback traffic and maps Supabase's /rest/v1 prefix to
PostgREST's root. It is not Supabase Auth, a hosted service or a load test.
"""
import base64
import hashlib
import hmac
import http.client
import json
import os
import subprocess
import threading
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

POSTGREST_HOST = '127.0.0.1'
POSTGREST_PORT = 3000
PREFIX = '/rest/v1'
USERS = {
    'FIRST': '00000000-0000-0000-0000-000000000002',
    'SECOND': '00000000-0000-0000-0000-000000000003',
    'VOLUNTEER': '00000000-0000-0000-0000-000000000004',
}


def b64url(value):
    return base64.urlsafe_b64encode(value).rstrip(b'=')


def fixture_token(user_id, secret):
    header = b64url(b'{"alg":"HS256","typ":"JWT"}')
    payload = b64url(json.dumps({
        'role': 'authenticated', 'sub': user_id,
        'exp': int(time.time()) + 900,
    }, separators=(',', ':')).encode())
    data = header + b'.' + payload
    signature = b64url(hmac.new(secret, data, hashlib.sha256).digest())
    return (data + b'.' + signature).decode()


def wait_for_postgrest():
    deadline = time.monotonic() + 45
    last_error = None
    while time.monotonic() < deadline:
        try:
            with urllib.request.urlopen(
                f'http://{POSTGREST_HOST}:{POSTGREST_PORT}/events?select=id&limit=0',
                timeout=2,
            ) as response:
                if response.status == 200:
                    return
        except (urllib.error.URLError, OSError) as error:
            last_error = error
        time.sleep(0.25)
    raise RuntimeError(f'Local PostgREST fixture did not become ready: {last_error}')


class LocalProxy(BaseHTTPRequestHandler):
    def do_GET(self):
        self.forward()

    def do_POST(self):
        self.forward()

    def forward(self):
        if not self.path.startswith(PREFIX + '/'):
            self.send_error(404)
            return
        length = int(self.headers.get('Content-Length', '0'))
        body = self.rfile.read(length) if length else None
        excluded = {'host', 'connection', 'content-length', 'transfer-encoding'}
        headers = {k: v for k, v in self.headers.items() if k.lower() not in excluded}
        headers['Accept-Encoding'] = 'identity'
        upstream = http.client.HTTPConnection(POSTGREST_HOST, POSTGREST_PORT, timeout=15)
        try:
            upstream.request(self.command, self.path[len(PREFIX):], body=body, headers=headers)
            response = upstream.getresponse()
            payload = response.read()
            self.send_response(response.status)
            for key, value in response.getheaders():
                if key.lower() not in {'connection', 'transfer-encoding', 'content-length'}:
                    self.send_header(key, value)
            self.send_header('Content-Length', str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)
        except OSError as error:
            self.send_error(502, str(error))
        finally:
            upstream.close()

    def log_message(self, _format, *args):
        # Avoid logging even synthetic bearer tokens or query strings.
        pass


def main():
    secret = os.environ['EP_FIXTURE_JWT_SECRET'].encode()
    if len(secret) < 32:
        raise RuntimeError('The synthetic fixture JWT key must be at least 32 bytes')
    wait_for_postgrest()
    with ThreadingHTTPServer(('127.0.0.1', 0), LocalProxy) as proxy:
        worker = threading.Thread(target=proxy.serve_forever, daemon=True)
        worker.start()
        environment = os.environ.copy()
        environment['EP_REST_FIXTURE_URL'] = f'http://127.0.0.1:{proxy.server_port}'
        for name, user_id in USERS.items():
            environment[f'EP_REST_TOKEN_{name}'] = fixture_token(user_id, secret)
        try:
            print('Running repository tests against the isolated PostgREST fixture.', flush=True)
            result = subprocess.run([
                'flutter', 'test', '--no-pub', '--reporter', 'expanded',
                'test/postgrest_integration_test.dart',
            ], env=environment, check=False)
            return result.returncode
        finally:
            proxy.shutdown()
            worker.join(timeout=5)


if __name__ == '__main__':
    raise SystemExit(main())
