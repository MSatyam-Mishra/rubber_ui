"""Serves documentation/build/web without caching, for checking a fresh build.

    python tool/serve.py [port]
"""
import functools
import http.server
import os
import sys


class NoCacheHandler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        # As in vercel.json: lets the WebAssembly build use a second thread.
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "credentialless")
        super().end_headers()


def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8099
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build", "web")
    handler = functools.partial(NoCacheHandler, directory=os.path.normpath(root))
    with http.server.ThreadingHTTPServer(("127.0.0.1", port), handler) as server:
        print(f"Serving {root} on http://localhost:{port}")
        server.serve_forever()


if __name__ == "__main__":
    main()
