"""Supply decoded Sonata cover frames to Noctalia's pull-based pixel stream."""
import array
import fcntl
import json
import os
from pathlib import Path
import socket
import struct
import subprocess
import tempfile
import time

runtime = Path(os.environ["XDG_RUNTIME_DIR"])
telemetry = runtime / "sonata/now_playing.json"
size = 280
frame_bytes = size * size * 4


def serve(client):
    if client.recv(128) != struct.pack("<II", 1, 1):
        return
    item = json.loads(telemetry.read_bytes())
    art = item.get("artwork", {})
    path = art.get("motion_path") or item.get("motion_art_path")
    if not path and (url := art.get("motion_url", "") or "").startswith("file://"):
        from urllib.parse import unquote, urlsplit
        path = unquote(urlsplit(url).path)
    if not path or not Path(path).is_file():
        return
    fd = os.memfd_create("sonata-cover", os.MFD_ALLOW_SEALING)
    decoder = None
    try:
        os.ftruncate(fd, frame_bytes)
        fcntl.fcntl(fd, fcntl.F_ADD_SEALS, fcntl.F_SEAL_SHRINK)
        client.sendmsg([struct.pack("<IIII", 1, 0, size, size)],
                       [(socket.SOL_SOCKET, socket.SCM_RIGHTS, array.array("i", [fd]))])
        args = ["ffmpeg", "-v", "error", "-nostdin", "-threads", "1", "-stream_loop", "-1",
                "-protocol_whitelist", "file,pipe", "-i", path, "-an", "-vf",
                f"fps=12,scale={size}:{size}:force_original_aspect_ratio=increase,crop={size}:{size}",
                "-pix_fmt", "rgba", "-f", "rawvideo", "pipe:1"]
        decoder = subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        deadline = time.monotonic()
        while client.recv(128) == struct.pack("<II", 2, 0):
            frame = decoder.stdout.read(frame_bytes)
            if len(frame) != frame_bytes:
                print(json.dumps({"failed": path}), flush=True)
                return
            time.sleep(max(0, deadline - time.monotonic()))
            os.pwrite(fd, frame, 0)
            client.sendall(struct.pack("<II", 2, 0))
            deadline = time.monotonic() + 1 / 12
    finally:
        if decoder:
            decoder.terminate()
            decoder.stdout.close()
            decoder.wait()
        os.close(fd)


with tempfile.TemporaryDirectory(prefix="sonata-cover-", dir=runtime) as directory:
    address = str(Path(directory) / "frames")
    with socket.socket(socket.AF_UNIX, socket.SOCK_SEQPACKET) as server:
        server.bind(address)
        server.listen(1)
        print(json.dumps({"socket": address}), flush=True)
        while True:
            connection, _ = server.accept()
            with connection:
                try:
                    serve(connection)
                except (OSError, ValueError):
                    pass
