"""Record the same simulator used by XCTest, from the app's first screen to the final control state."""
import os
from pathlib import Path
import re
import signal
import subprocess
import sys
import threading
import time


CUES = {
    "ready": re.compile(r'MEADOW_CAPTURE_BEGIN|Waiting [\d.]+s for "sceneValue" StaticText to exist'),
    "finished": re.compile(r'MEADOW_CAPTURE_END|Waiting [\d.]+s for "playbackButton" Button to exist'),
}


def watch_log(stream, cues):
    for line in stream:
        print(line, end="", flush=True)
        # Native activity timestamps and the two marker prints are the only capture signals.
        if line.strip() in {"MEADOW_CAPTURE_BEGIN", "MEADOW_CAPTURE_END"} or re.match(r"\s*t =\s*[\d.]+s", line):
            for name, pattern in CUES.items():
                if pattern.search(line):
                    cues[name].set()


def await_cue(name, cues, test, seconds, recorder=None):
    deadline = time.monotonic() + seconds
    while not cues[name].wait(0.25):
        if test.poll() is not None:
            raise RuntimeError(f"XCTest exited ({test.returncode}) before {name}")
        if recorder is not None and recorder.poll() is not None:
            raise RuntimeError(f"simctl recorder exited early ({recorder.returncode})")
        if time.monotonic() >= deadline:
            raise TimeoutError(f"Timed out waiting for XCTest cue: {name}")


def stop_recorder(recorder):
    if recorder.poll() is not None:
        raise RuntimeError(f"Recording ended early ({recorder.returncode})")
    recorder.send_signal(signal.SIGINT)
    try:
        status = recorder.wait(timeout=18)
    except subprocess.TimeoutExpired:
        recorder.kill()
        recorder.wait()
        raise RuntimeError("simctl did not finalize demo.mp4")
    if status not in (0, 130, -signal.SIGINT):
        raise RuntimeError(f"simctl could not finalize recording ({status})")


def record(command):
    cues = {name: threading.Event() for name in CUES}
    test = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True, start_new_session=True)
    reader = threading.Thread(target=watch_log, args=(test.stdout, cues), daemon=True)
    reader.start()
    recorder = None
    try:
        await_cue("ready", cues, test, 180)
        target = Path("artifacts/demo.mp4")
        target.parent.mkdir(exist_ok=True)
        recorder = subprocess.Popen(["xcrun", "simctl", "io", os.environ["SIMULATOR_UDID"],
                                     "recordVideo", "--codec=h264", "--force", str(target)])
        await_cue("finished", cues, test, 90, recorder)
        time.sleep(1.65)
    finally:
        try:
            if recorder is not None:
                stop_recorder(recorder)
        finally:
            try:
                status = test.wait(timeout=35)
            except subprocess.TimeoutExpired:
                os.killpg(test.pid, signal.SIGTERM)
                try:
                    test.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    os.killpg(test.pid, signal.SIGKILL)
                    test.wait()
                raise RuntimeError("XCTest did not finish after recording")
            reader.join(timeout=3)
    return status


if __name__ == "__main__":
    raise SystemExit(record(sys.argv[1:]))
