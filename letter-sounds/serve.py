#!/usr/bin/env python3
"""Serve the letter-sound recording page and save its clips.

    python3 letter-sounds/serve.py [--port 8124]

Listens on 127.0.0.1 only. Clips go to recordings/<letter>.wav, beside this file.
"""
import argparse
import io
import json
import os
import re
import sys
import tempfile
import threading
import wave
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
PAGE = HERE / "record.html"
RECORDINGS = HERE / "recordings"
MAX_BYTES = 4 * 1024 * 1024  # the page stops a take after 6 seconds
MAX_SECONDS = 10
CLIP_PATH = re.compile(r"/clips/([a-z])\.wav", re.ASCII)
CSP = (
    "default-src 'none'; script-src 'unsafe-inline' blob:; style-src 'unsafe-inline'; "
    "connect-src 'self'; img-src data:; "
    "base-uri 'none'; form-action 'none'; frame-ancestors 'none'"
)
save_lock = threading.Lock()


class Refused(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status


def check_wav(data):
    """Raise Refused unless data is a complete 16-bit mono WAV of sensible length."""
    try:
        with wave.open(io.BytesIO(data)) as clip:
            rate, frames = clip.getframerate(), clip.getnframes()
            good = (
                clip.getnchannels() == 1
                and clip.getsampwidth() == 2
                and 8000 <= rate <= 192000
                and 0 < frames <= rate * MAX_SECONDS
                and len(clip.readframes(frames)) == frames * 2
            )
    except (wave.Error, EOFError, ValueError, RuntimeError):
        good = False
    if not good:
        raise Refused(415, "That isn't a complete 16-bit mono WAV clip.")


def write_atomically(path, data):
    """Write to a temporary file alongside, then rename it into place."""
    handle, temp = tempfile.mkstemp(dir=path.parent, prefix=".saving-")
    try:
        with os.fdopen(handle, "wb") as out:
            out.write(data)
            out.flush()
            os.fsync(out.fileno())
        os.replace(temp, path)
    except BaseException:
        Path(temp).unlink(missing_ok=True)
        raise


def save(letter, data):
    clip = RECORDINGS / f"{letter}.wav"
    with save_lock:
        RECORDINGS.mkdir(exist_ok=True)
        if clip.exists():
            old = clip.read_bytes()
            if old == data:  # the page tried again after losing our answer
                return
            write_atomically(RECORDINGS / f"{letter}.previous.wav", old)
        write_atomically(clip, data)


def saved_clips():
    clips = {}
    for letter in "abcdefghijklmnopqrstuvwxyz":
        try:
            clips[letter] = str((RECORDINGS / f"{letter}.wav").stat().st_mtime_ns)
        except FileNotFoundError:
            pass
    return clips


class Handler(BaseHTTPRequestHandler):
    timeout = 20
    server_version = "LetterSounds"

    def do_GET(self):
        self.answer(self.get)

    def do_PUT(self):
        self.answer(self.put)

    def answer(self, action):
        try:
            self.check_sender()
            action(self.path.split("?", 1)[0])
        except Refused as error:
            self.reply_json(error.status, {"error": str(error)})
        except (ConnectionError, TimeoutError):
            self.close_connection = True
        except OSError as error:
            self.log_error("%s", error)
            self.reply_json(500, {"error": f"The computer couldn't use the file: {error.strerror}."})

    def check_sender(self):
        """Refuse other websites, including ones that point their name at this computer."""
        port = self.server.server_address[1]
        hosts = {f"127.0.0.1:{port}", f"localhost:{port}"}
        if self.headers.get_all("Host", []) not in [[host] for host in hosts]:
            raise Refused(403, "Wrong host.")
        origins = self.headers.get_all("Origin", [])
        if not origins and self.command == "GET":
            return
        if origins != [f"http://{self.headers['Host']}"]:
            raise Refused(403, "Wrong origin.")

    def get(self, path):
        if path in ("/", "/record.html"):
            self.reply(200, "text/html; charset=utf-8", PAGE.read_bytes())
        elif path == "/clips":
            self.reply_json(200, {"clips": saved_clips()})
        elif match := CLIP_PATH.fullmatch(path):
            try:
                data = (RECORDINGS / f"{match[1]}.wav").read_bytes()
            except FileNotFoundError:
                raise Refused(404, "That letter isn't recorded yet.") from None
            self.reply(200, "audio/wav", data)
        else:
            raise Refused(404, "Not found.")

    def put(self, path):
        match = CLIP_PATH.fullmatch(path)
        if not match:
            raise Refused(404, "Clips are named with a single letter, a to z.")
        length = self.headers.get("Content-Length", "")
        if self.headers.get("Transfer-Encoding") or not re.fullmatch(r"[0-9]{1,12}", length):
            raise Refused(411, "The clip's size is missing.")
        if int(length) > MAX_BYTES:
            raise Refused(413, "That clip is too big.")
        data = self.rfile.read(int(length))
        if len(data) != int(length):
            raise Refused(400, "The clip arrived incomplete.")
        check_wav(data)
        save(match[1], data)
        self.reply_json(200, {"saved": match[1], "bytes": len(data)})

    def reply_json(self, status, value):
        self.reply(status, "application/json", json.dumps(value).encode())

    def reply(self, status, kind, body):
        self.close_connection = True
        self.send_response(status)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Security-Policy", CSP)
        self.send_header("Cross-Origin-Resource-Policy", "same-origin")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Connection", "close")
        self.end_headers()
        self.wfile.write(body)


def main():
    parser = argparse.ArgumentParser(description="Record the letter sounds.")
    parser.add_argument("--port", type=int, default=8124)
    port = parser.parse_args().port
    try:
        server = ThreadingHTTPServer(("127.0.0.1", port), Handler)
    except OSError as error:
        sys.exit(f"Can't use port {port}: {error.strerror}. Is it already running? Or try --port.")
    print(f"Open http://127.0.0.1:{port}/ to record. Press Ctrl+C to stop.", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopped.")


if __name__ == "__main__":
    main()
