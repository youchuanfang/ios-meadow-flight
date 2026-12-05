"""Check codec, orientation, running time, and visible changes in the animation area."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys


video = Path(sys.argv[1])
metadata = json.loads(subprocess.check_output([
    "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_streams", "-show_format",
    "-of", "json", str(video),
]))
stream = metadata["streams"][0]
duration = float(metadata["format"]["duration"])
assert stream["codec_name"] == "h264", stream["codec_name"]
assert stream["height"] > stream["width"] >= 600, "Expected portrait simulator resolution"
assert 25 <= duration <= 55, f"Unexpected recording duration: {duration:.1f}s"

# Decode the full movie, then compare the image area while excluding controls and the status bar.
width, height = 88, 148
decoded = subprocess.check_output([
    "ffmpeg", "-nostdin", "-v", "error", "-xerror", "-i", str(video), "-map", "0:v:0",
    "-vf", f"fps=4,scale={width}:{height},format=gray", "-c:v", "rawvideo", "-threads", "1",
    "-f", "rawvideo", "-",
])
frame_len = width * height
assert len(decoded) % frame_len == 0, "Incomplete last frame"
frames = [decoded[pos + 15 * width:pos + 78 * width] for pos in range(0, len(decoded), frame_len)]
assert len(frames) >= 62, "Too few decoded frames"
changes = [sum(abs(a - b) for a, b in zip(left, right)) / len(left)
           for left, right in zip(frames, frames[1:])]
scene_changes = [index / 4 for index, delta in enumerate(changes) if delta >= 12]
assert len(scene_changes) >= 2, "Expected to see transitions into and out of the forest"
assert sum(delta > 0.15 for delta in changes) >= 8, "The animation area appears static"
with video.open("rb") as source:
    digest = hashlib.sha256()
    for chunk in iter(lambda: source.read(1024 * 1024), b""):
        digest.update(chunk)
print(f"Original simctl MP4 SHA-256: {digest.hexdigest()}")
print(f"Verified {video.name}: H.264, {stream['width']}×{stream['height']}, "
      f"{duration:.1f}s, {len(frames)} decoded samples, major scene changes at {scene_changes}")
