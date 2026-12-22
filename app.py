from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
import signal
import sys
import tempfile
import threading
from urllib.error import HTTPError, URLError
from urllib.parse import quote
from urllib.request import Request, urlopen


class ReusableThreadingHTTPServer(ThreadingHTTPServer):
    allow_reuse_address = True
    daemon_threads = True


def _resolve_region() -> str:
    return (
        os.environ.get("GOOGLE_CLOUD_LOCATION")
        or os.environ.get("REGION")
        or os.environ.get("AWS_REGION")
        or os.environ.get("OCI_REGION")
        or "asia-south1"
    )


DEMO_PROVIDERS = {
    "/v1/demo/gemini": "gemini",
    "/v1/demo/groq": "groq",
}


class Handler(BaseHTTPRequestHandler):
    def _demo_enabled(self) -> bool:
        return os.environ.get("MCORE_ENABLE_DEMO") == "1"

    def _build_payload(self) -> bytes:
        return json.dumps(
            {
                "status": "ok",
                "engine": "mcoreai-gcp-engine",
                "region": _resolve_region(),
            }
        ).encode("utf-8")

    def _send_json(
        self, include_body: bool = True, status: int = 200, data: dict | None = None
    ) -> None:
        payload = self._build_payload() if data is None else json.dumps(data).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        if include_body:
            self.wfile.write(payload)

    def do_GET(self) -> None:
        if self.path == "/v1/demo/knowledge":
            if not self._demo_enabled():
                self._send_json(status=404, data={"error": "unknown route"})
                return
            self._send_json(data={
                "mode": "demo",
                "source": "local-fixture",
                "documents": [{
                    "id": "fixture-workspace-policy",
                    "revision": "1",
                    "title": "Workspace operating policy",
                    "excerpt": "Start with read-only tools. Request approval for writes and deployment.",
                }],
            })
            return
        if self.path == "/v1/demo/cloudflare":
            if not self._demo_enabled():
                self._send_json(status=404, data={"error": "unknown route"})
                return
            self._send_json(data={
                "provider": "cloudflare",
                "mode": "demo",
                "origin": "reachable",
                "tunnel": "unverified",
                "access": "unverified",
                "worker": "unverified",
            })
            return
        # /health and existing routes share fast zero-provider JSON contract
        self._send_json(include_body=True)

    def do_HEAD(self) -> None:
        self._send_json(include_body=False)

    def do_POST(self) -> None:
        demo_provider = DEMO_PROVIDERS.get(self.path)
        if self.path != "/v1/generate" and not (demo_provider and self._demo_enabled()):
            self._send_json(status=404, data={"error": "unknown route"})
            return
        if self.headers.get_content_type() != "application/json":
            self._send_json(status=415, data={"error": "expected application/json"})
            return

        api_key = os.environ.get("GEMINI_API_KEY", "").strip()
        model = os.environ.get("GEMINI_MODEL", "").strip().removeprefix("models/")
        if not demo_provider and (not api_key or not model):
            self._send_json(status=503, data={"error": "configure GEMINI_API_KEY and GEMINI_MODEL"})
            return

        try:
            length = int(self.headers.get("Content-Length", "0"))
            if not 0 < length <= 16384:
                raise ValueError("invalid request size")
            self.connection.settimeout(10)
            body = json.loads(self.rfile.read(length))
            prompt = body.get("prompt") if isinstance(body, dict) else None
            if not isinstance(prompt, str) or not prompt.strip():
                raise ValueError("missing prompt")
        except (ValueError, TimeoutError):
            self._send_json(status=400, data={"error": "expected a nonempty prompt in a small JSON body"})
            return

        if demo_provider:
            self._send_json(data={
                "provider": demo_provider,
                "mode": "demo",
                "model": f"{demo_provider}-demo",
                "text": f"Local {demo_provider} demo response",
            })
            return

        request = Request(
            "https://generativelanguage.googleapis.com/v1beta/models/"
            + quote(model, safe="")
            + ":generateContent",
            data=json.dumps({"contents": [{"parts": [{"text": prompt}]}]}).encode(),
            headers={"Content-Type": "application/json", "x-goog-api-key": api_key},
            method="POST",
        )
        try:
            with urlopen(request, timeout=30) as response:
                result = json.load(response)
            parts = result.get("candidates", [{}])[0].get("content", {}).get("parts", [])
            answer = "".join(part.get("text", "") for part in parts if not part.get("thought"))
        except HTTPError as error:
            code = error.code
            error.close()
            self._send_json(status=429 if code == 429 else 502, data={
                "error": "Gemini request failed", "provider_status": code
            })
            return
        except (URLError, TimeoutError, ValueError, IndexError, AttributeError, TypeError):
            self._send_json(status=502, data={"error": "Gemini response unavailable"})
            return
        if not answer.strip():
            self._send_json(status=422, data={"error": "Gemini returned no text"})
            return
        self._send_json(data={"provider": "gemini", "model": model, "text": answer})

    def log_message(self, format: str, *args) -> None:
        sys.stdout.write(
            f"{self.address_string()} - {self.command} {self.path} - {format % args}\n"
        )
        sys.stdout.flush()


def main() -> int:
    tempfile.tempdir = os.environ.get("TMPDIR", "/tmp")
    host = os.environ.get("HOST", "0.0.0.0")
    port = int(os.environ.get("PORT", "8080"))
    server = ReusableThreadingHTTPServer((host, port), Handler)
    bound_host, bound_port = server.server_address[:2]
    shutdown_started = threading.Event()

    def _handle_signal(signum: int, _frame) -> None:
        if shutdown_started.is_set():
            return
        shutdown_started.set()
        sys.stderr.write(f"mcoreai-gcp-engine: received signal {signum}, shutting down\n")
        sys.stderr.flush()
        threading.Thread(target=server.shutdown, daemon=True).start()

    signal.signal(signal.SIGTERM, _handle_signal)
    signal.signal(signal.SIGINT, _handle_signal)

    sys.stdout.write(
        f"mcoreai-gcp-engine: listening on {bound_host}:{bound_port} region={_resolve_region()} "
        f"provider={os.environ.get('CLOUD_PROVIDER', 'neutral')} tmpdir={tempfile.tempdir}\n"
    )
    sys.stdout.flush()

    try:
        server.serve_forever(poll_interval=0.2)
    finally:
        server.server_close()
        sys.stderr.write("mcoreai-gcp-engine: shutdown complete\n")
        sys.stderr.flush()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
