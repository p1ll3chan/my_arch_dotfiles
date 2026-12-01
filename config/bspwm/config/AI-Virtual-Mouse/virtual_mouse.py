"""
Gesture-controlled mouse / trackpad for Linux (X11).

Gestures (one hand, palm facing the camera):
  Index finger up                 -> move cursor (like sliding on a trackpad)
  Fist or open palm               -> "lift": move your hand without moving
                                     the cursor (to reposition)
  Thumb + index pinch (tap)       -> left click   (tap twice = double click)
  (drag is disabled for now - see "DRAG DISABLED" comments)
  Thumb + middle pinch            -> right click
  Index + middle up, move hand    -> scroll (vertical and horizontal)
  Index + middle + ring up, swipe -> 3-finger swipe (switch desktop etc.)

Run:   python virtual_mouse.py            (preview window, ESC/q to quit)
       python virtual_mouse.py --headless (no window, Ctrl+C to quit)
       python virtual_mouse.py --dry-run  (print actions, don't touch the mouse)
       python virtual_mouse.py --record   (teach it YOUR hand: record gestures)
       python virtual_mouse.py --rules    (ignore the trained model)
"""

import argparse
import math
import os
import shlex
import subprocess
import threading
import time
from collections import Counter

import cv2
import mediapipe as mp
import numpy as np

# ============================ CONFIGURATION ============================
CAMERA_INDEX = 0
CAM_W, CAM_H = 640, 480
MODEL_COMPLEXITY = 1          # 0 = faster, 1 = more accurate

# "relative": trackpad-like with pointer acceleration (precise).
# "absolute": hand position inside ROI maps directly to screen position.
POINTER_MODE = "relative"

# Pointer acceleration (relative mode). Hand speed is in camera pixels/s,
# gain is screen pixels moved per camera pixel of hand movement.
# Slow hand -> SLOW_GAIN (fine aiming), fast hand -> FAST_GAIN (cross screen).
ACCEL_SLOW_SPEED, ACCEL_FAST_SPEED = 40, 500
SLOW_GAIN, FAST_GAIN = 1.0, 7.0

# Region of the camera image (normalized 0..1) mapped to the full screen
# in absolute mode. Also the area drawn on the preview.
ROI = (0.20, 0.15, 0.80, 0.65)  # x0, y0, x1, y1

# One-Euro filter on the hand position (normalized image coords).
# Lower MIN_CUTOFF = steadier when still, higher BETA = less lag when fast.
MIN_CUTOFF = 1.2
BETA = 40.0

# --- rule-based detection (used when no trained model exists) ---
# Pinch thresholds as a fraction of hand size (wrist -> middle knuckle).
PINCH_PRESS = 0.30
PINCH_RELEASE = 0.45
# A pinch only counts if the fingertip is away from the palm.
PINCH_MIN_REACH = 1.0
# Finger straight/bent hysteresis (joint bend in degrees).
CURL_UP = 60
CURL_DOWN = 100

# --- trained model (python virtual_mouse.py --record) ---
DATA_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                         "gesture_data.npz")
KNN_K = 7
MODEL_MIN_CONF = 0.6          # below this the previous mode is kept
RECORD_SAMPLES = 120          # good frames to collect per gesture
RECORD_MAX_SECONDS = 20       # give up after this long
PINCH_FRAMES = 2              # frames to confirm a pinch start/end (model)

STABLE_FRAMES = 3             # frames a pose must persist before switching
DRAG_HOLD_S = 0.35            # hold a pinch this long to start dragging

SCROLL_STEP = 0.025           # hand travel (fraction of frame) per scroll tick
NATURAL_SCROLL = True         # trackpad-style: hand up = content up
SWIPE_DIST = 0.12             # hand travel (fraction of frame) to trigger a swipe

# 3-finger swipe commands (same as ~/.config/libinput-gestures.conf).
# To MOVE the focused window to the next desktop instead, use e.g.
#   "bspc node -d next.local --follow"
SWIPE_COMMANDS = {
    "left": "bspc desktop -f next.local",
    "right": "bspc desktop -f prev.local",
    "up": "bspc node -f north",
    "down": "bspc node -f south",
}
# =======================================================================

WRIST, THUMB_TIP = 0, 4
INDEX = (5, 6, 7, 8)          # MCP, PIP, DIP, TIP
MIDDLE = (9, 10, 11, 12)
RING = (13, 14, 15, 16)
PINKY = (17, 18, 19, 20)
FINGERS = (INDEX, MIDDLE, RING, PINKY)

# Gestures you can record (key -> label). palm and fist both mean "idle".
RECORD_KEYS = {
    "1": "move", "2": "scroll", "3": "swipe", "4": "pinch_left",
    "5": "pinch_right", "6": "palm", "7": "fist",
}
RECORD_HINTS = {
    "move": "index finger up (thumb relaxed)",
    "scroll": "index + middle up",
    "swipe": "index + middle + ring up",
    "pinch_left": "thumb touching index tip",
    "pinch_right": "thumb touching middle tip",
    "palm": "open hand, all fingers up",
    "fist": "closed fist",
}
IDLE_LABELS = {"palm", "fist"}


class OneEuroFilter:
    """Adaptive low-pass filter: smooth when slow, responsive when fast."""

    def __init__(self, min_cutoff, beta, d_cutoff=1.0):
        self.min_cutoff, self.beta, self.d_cutoff = min_cutoff, beta, d_cutoff
        self.reset()

    def reset(self):
        self.x_prev = self.dx_prev = self.t_prev = None

    @staticmethod
    def _alpha(dt, cutoff):
        tau = 1.0 / (2 * math.pi * cutoff)
        return 1.0 / (1.0 + tau / dt)

    def __call__(self, x, t):
        if self.t_prev is None:
            self.x_prev, self.dx_prev, self.t_prev = x, 0.0, t
            return x
        dt = max(t - self.t_prev, 1e-3)
        dx = (x - self.x_prev) / dt
        a_d = self._alpha(dt, self.d_cutoff)
        dx_hat = a_d * dx + (1 - a_d) * self.dx_prev
        cutoff = self.min_cutoff + self.beta * abs(dx_hat)
        a = self._alpha(dt, cutoff)
        x_hat = a * x + (1 - a) * self.x_prev
        self.x_prev, self.dx_prev, self.t_prev = x_hat, dx_hat, t
        return x_hat


class CameraStream:
    """Reads frames on a background thread so we always process the newest one."""

    def __init__(self, index, w, h):
        # Many UVC webcams halve their frame rate in dim light
        # ("dynamic framerate"). Lock it to the full 30 fps if possible.
        try:
            subprocess.run(["v4l2-ctl", "-d", f"/dev/video{index}",
                            "-c", "exposure_dynamic_framerate=0"],
                           capture_output=True, timeout=2)
        except (FileNotFoundError, subprocess.TimeoutExpired):
            pass
        self.cap = cv2.VideoCapture(index)
        self.cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*"MJPG"))
        self.cap.set(cv2.CAP_PROP_FRAME_WIDTH, w)
        self.cap.set(cv2.CAP_PROP_FRAME_HEIGHT, h)
        self.cap.set(cv2.CAP_PROP_FPS, 30)
        self.cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)
        if not self.cap.isOpened():
            raise RuntimeError(f"Cannot open camera {index}")
        self.frame, self.seq = None, 0
        self.lock = threading.Lock()
        self.running = True
        threading.Thread(target=self._loop, daemon=True).start()

    def _loop(self):
        while self.running:
            ok, frame = self.cap.read()
            if ok:
                with self.lock:
                    self.frame, self.seq = frame, self.seq + 1
            else:
                time.sleep(0.01)

    def read(self, last_seq):
        """Wait for a frame newer than last_seq."""
        while self.running:
            with self.lock:
                if self.seq != last_seq and self.frame is not None:
                    return self.frame.copy(), self.seq
            time.sleep(0.002)
        return None, last_seq

    def release(self):
        self.running = False
        self.cap.release()


class Output:
    """Sends mouse events (pynput) and shell commands; prints in dry-run mode."""

    def __init__(self, dry_run):
        self.dry = dry_run
        from Xlib import display as xdisplay
        scr = xdisplay.Display().screen()
        self.screen_w, self.screen_h = scr.width_in_pixels, scr.height_in_pixels
        self._pos = (self.screen_w / 2, self.screen_h / 2)
        if not dry_run:
            from pynput.mouse import Button, Controller
            self.mouse, self.Button = Controller(), Button

    def position(self):
        return self._pos if self.dry else self.mouse.position

    def move(self, x, y):
        self._pos = (x, y)
        if not self.dry:
            self.mouse.position = (int(round(x)), int(round(y)))

    def click(self, right=False):
        print("right click" if right else "left click")
        if not self.dry:
            self.mouse.click(self.Button.right if right else self.Button.left)

    def press(self):
        print("drag start")
        if not self.dry:
            self.mouse.press(self.Button.left)

    def release(self):
        print("drag end")
        if not self.dry:
            self.mouse.release(self.Button.left)

    def scroll(self, dx, dy):
        print(f"scroll dx={dx} dy={dy}")
        if not self.dry:
            self.mouse.scroll(dx, dy)

    def run(self, cmd):
        print(f"swipe -> {cmd}")
        if not self.dry and cmd:
            subprocess.Popen(shlex.split(cmd), stdout=subprocess.DEVNULL,
                             stderr=subprocess.DEVNULL)


# ----------------------------- hand geometry -----------------------------
# All geometry uses MediaPipe's 3D *world* landmarks (metres, centred on the
# hand), so it doesn't depend on distance from the camera.

def to_array(landmarks):
    return np.array([[p.x, p.y, p.z] for p in landmarks], dtype=np.float64)


def _angle(v1, v2):
    cos = np.dot(v1, v2) / (np.linalg.norm(v1) * np.linalg.norm(v2) + 1e-9)
    return math.degrees(math.acos(max(-1.0, min(1.0, cos))))


def finger_curl(pts, finger):
    """Total bend (degrees) of the PIP and DIP joints: ~0 straight, ~150+ fist."""
    mcp, pip, dip, tip = finger
    return (_angle(pts[pip] - pts[mcp], pts[dip] - pts[pip]) +
            _angle(pts[dip] - pts[pip], pts[tip] - pts[dip]))


def hand_size(pts):
    return float(np.linalg.norm(pts[MIDDLE[0]] - pts[WRIST])) + 1e-9


def hand_features(pts):
    """Feature vector for the classifier: the hand's shape with position,
    size and rotation removed, plus the measurements that matter most."""
    p = (pts - pts[WRIST]) / hand_size(pts)
    # Hand-local axes: y = wrist -> middle knuckle, x = across the knuckles
    y = p[9] / (np.linalg.norm(p[9]) + 1e-9)
    x = p[5] - p[17]
    x = x - np.dot(x, y) * y
    x = x / (np.linalg.norm(x) + 1e-9)
    z = np.cross(x, y)
    local = p @ np.stack([x, y, z]).T
    curls = np.array([finger_curl(pts, f) for f in FINGERS]) / 180.0
    thumb = np.array([np.linalg.norm(p[THUMB_TIP] - p[f[3]]) for f in FINGERS])
    reach = np.array([np.linalg.norm(p[f[3]]) for f in FINGERS])
    # Weights: pinch distances and finger bends are the most telling.
    return np.concatenate([local[1:].ravel(), 2 * curls, 3 * thumb, reach])


def thumb_gap(pts, tip):
    """Thumb tip -> fingertip distance relative to hand size."""
    return float(np.linalg.norm(pts[THUMB_TIP] - pts[tip])) / hand_size(pts)


def sample_is_valid(pts, label):
    """Reject mislabelled recording frames: a pinch sample must really be
    touching, and other gestures must not be accidentally pinching."""
    gi, gm = thumb_gap(pts, INDEX[3]), thumb_gap(pts, MIDDLE[3])
    if label == "pinch_left":
        return gi < PINCH_RELEASE
    if label == "pinch_right":
        return gm < PINCH_RELEASE
    # Thumb resting on a curled finger (pointing pose, fist) is fine;
    # thumb touching an extended fingertip is a pinch.
    size = hand_size(pts)
    reach_i = np.linalg.norm(pts[INDEX[3]] - pts[WRIST]) / size
    reach_m = np.linalg.norm(pts[MIDDLE[3]] - pts[WRIST]) / size
    return not ((gi < PINCH_PRESS and reach_i > PINCH_MIN_REACH) or
                (gm < PINCH_PRESS and reach_m > PINCH_MIN_REACH))


class GestureModel:
    """k-nearest-neighbour classifier trained on your own recorded gestures.
    'Training' is just loading the samples, so re-recording is instant."""

    def __init__(self, path):
        data = np.load(path)
        ok = np.array([sample_is_valid(p, str(l))
                       for p, l in zip(data["landmarks"], data["labels"])], dtype=bool)
        self.labels = data["labels"][ok]
        self.X = np.stack([hand_features(p) for p in data["landmarks"][ok]])
        self.counts = Counter(self.labels.tolist())
        self.dropped = int((~ok).sum())

    def predict(self, pts):
        d = np.linalg.norm(self.X - hand_features(pts), axis=1)
        k = min(KNN_K, len(d))
        idx = np.argpartition(d, k - 1)[:k]
        votes = Counter()
        for i in idx:
            label = str(self.labels[i])
            votes["idle" if label in IDLE_LABELS else label] += 1.0 / (d[i] + 1e-3)
        label, score = votes.most_common(1)[0]
        return label, score / sum(votes.values())


def load_dataset(path):
    if not os.path.exists(path):
        return np.zeros((0, 21, 3)), np.array([], dtype="<U16")
    data = np.load(path)
    return data["landmarks"], data["labels"]


# ----------------------------- controller -----------------------------

class GestureController:
    def __init__(self, out, model=None):
        self.out = out
        self.model = model
        self.fx = OneEuroFilter(MIN_CUTOFF, BETA)
        self.fy = OneEuroFilter(MIN_CUTOFF, BETA)
        self.mode = "none"
        self.candidate, self.candidate_count = "none", 0
        self.left_pinch = self.right_pinch = False
        self.finger_up = [False] * 4
        self.pinch_start = 0.0
        self.dragging = False
        self.mode_origin = None     # anchor position when scroll/swipe started
        self.scroll_acc = [0.0, 0.0]
        self.swipe_fired = False
        self.prev_anchor = None     # for relative pointer movement
        self.cursor = None
        self.debug = {}
        self.verbose = False

    # anchor = between index and middle knuckles: stays still while pinching,
    # so clicks don't knock the cursor off target.
    @staticmethod
    def anchor(lm):
        return ((lm[5].x + lm[9].x) / 2, (lm[5].y + lm[9].y) / 2)

    def classify_rules(self, pts):
        size = hand_size(pts)
        d_index = np.linalg.norm(pts[THUMB_TIP] - pts[INDEX[3]]) / size
        d_middle = np.linalg.norm(pts[THUMB_TIP] - pts[MIDDLE[3]]) / size
        reach_i = np.linalg.norm(pts[INDEX[3]] - pts[WRIST]) / size
        reach_m = np.linalg.norm(pts[MIDDLE[3]] - pts[WRIST]) / size

        # Pinch hysteresis; a pinch can only START with the fingertip out of
        # the palm, and if the thumb is near both tips the closer one wins.
        self.right_pinch = (not self.left_pinch) and (
            d_middle < PINCH_RELEASE if self.right_pinch else
            d_middle < PINCH_PRESS and reach_m > PINCH_MIN_REACH
            and d_middle < d_index)
        self.left_pinch = d_index < PINCH_RELEASE if self.left_pinch else \
            d_index < PINCH_PRESS and reach_i > PINCH_MIN_REACH and \
            not self.right_pinch

        curls = [finger_curl(pts, f) for f in FINGERS]
        for k, c in enumerate(curls):
            if c < CURL_UP:
                self.finger_up[k] = True
            elif c > CURL_DOWN:
                self.finger_up[k] = False
        self.debug = {"pinchI": d_index, "pinchM": d_middle,
                      "reachI": reach_i, "reachM": reach_m, "curls": curls,
                      "fingers": "".join("1" if x else "0" for x in self.finger_up)}

        if self.left_pinch:
            return "pinch_left"
        if self.right_pinch:
            return "pinch_right"
        i, m, r, p = self.finger_up
        if i and m and r and not p:
            return "swipe"
        if i and m and not r and not p:
            return "scroll"
        if i and not m and not r and not p:
            return "move"
        return "idle"

    def classify(self, pts):
        rule = self.classify_rules(pts)   # always run: keeps debug info fresh
        if self.model is None:
            return rule, 1.0
        label, conf = self.model.predict(pts)
        self.debug["model"] = (label, conf)
        # Sanity check: a pinch needs the thumb actually near that fingertip,
        # so e.g. a scroll pose with a drifting thumb can't right-click.
        tip_dist = {"pinch_left": self.debug["pinchI"],
                    "pinch_right": self.debug["pinchM"]}.get(label)
        if tip_dist is not None and tip_dist > PINCH_RELEASE:
            conf = 0.0
        if conf < MODEL_MIN_CONF:
            # Unsure: stick with the current mode rather than guess
            return (self.mode if self.mode != "none" else "idle"), conf
        return label, conf

    def update(self, lm, pts, t):
        raw, conf = self.classify(pts)
        ax, ay = self.anchor(lm)
        fax, fay = self.fx(ax, t), self.fy(ay, t)

        if raw == self.candidate:
            self.candidate_count += 1
        else:
            self.candidate, self.candidate_count = raw, 1
        pinchy = raw.startswith("pinch") or self.mode.startswith("pinch")
        if self.model is None:
            # Rule pinches have their own hysteresis: react immediately.
            need = 1 if raw.startswith("pinch") else STABLE_FRAMES
        else:
            need = PINCH_FRAMES if pinchy else STABLE_FRAMES
        new_mode = raw if self.candidate_count >= need else self.mode

        if new_mode != self.mode:
            if self.verbose:
                d = self.debug
                extra = f" model={d['model'][0]}:{d['model'][1]:.2f}" if "model" in d else ""
                print(f"[{self.mode} -> {new_mode}] fingers={d['fingers']} "
                      f"curl={[round(c) for c in d['curls']]} "
                      f"pinchI={d['pinchI']:.2f} pinchM={d['pinchM']:.2f}{extra}")
            self._leave(self.mode, t)
            self._enter(new_mode, ax, ay, t)
            self.mode = new_mode

        if self.mode == "move":
            self._move_cursor(fax, fay, t)
        # DRAG DISABLED: tap vs hold on the same thumb+index pinch was too
        # easy to confuse. To re-enable, restore these lines (and the ones in
        # _enter/_leave marked DRAG DISABLED).
        # if self.mode == "move" or (self.mode == "pinch_left" and self.dragging):
        #     self._move_cursor(fax, fay, t)
        # elif self.mode == "pinch_left" and t - self.pinch_start >= DRAG_HOLD_S:
        #     self.dragging = True
        #     self.prev_anchor = None     # start drag from where the hand is now
        #     self.out.press()
        elif self.mode == "scroll":
            self._scroll(ax, ay)
        elif self.mode == "swipe":
            self._swipe(ax, ay)
        return ax, ay

    def hand_lost(self, t):
        self._leave(self.mode, t)
        self.mode = self.candidate = "none"
        self.left_pinch = self.right_pinch = False
        self.prev_anchor = None

    def _enter(self, mode, ax, ay, t):
        self.prev_anchor = None   # relative movement restarts with no jump
        if mode == "pinch_left":
            self.pinch_start = t
            # Click as soon as the fingers touch (no need to wait for release
            # now that there is no drag to tell apart).
            self.out.click()
        elif mode == "pinch_right":
            self.out.click(right=True)
        elif mode in ("scroll", "swipe"):
            self.mode_origin = (ax, ay)
            self.scroll_acc = [0.0, 0.0]
            self.swipe_fired = False

    def _leave(self, mode, t):
        # DRAG DISABLED: the left click now fires in _enter. Original:
        # if mode == "pinch_left":
        #     if self.dragging:
        #         self.out.release()
        #         self.dragging = False
        #     else:
        #         self.out.click()
        if mode == "pinch_left" and self.dragging:   # safety: never leave it held
            self.out.release()
            self.dragging = False

    def _move_cursor(self, ax, ay, t):
        W, H = self.out.screen_w, self.out.screen_h
        if POINTER_MODE == "absolute":
            x0, y0, x1, y1 = ROI
            nx = np.clip((ax - x0) / (x1 - x0), 0, 1)
            ny = np.clip((ay - y0) / (y1 - y0), 0, 1)
            self.out.move(nx * (W - 1), ny * (H - 1))
            return

        # Relative: move by hand displacement x speed-dependent gain
        if self.prev_anchor is None:
            self.prev_anchor = (ax, ay, t)
            self.cursor = list(self.out.position())  # in case the real mouse moved
            return
        px, py, pt = self.prev_anchor
        self.prev_anchor = (ax, ay, t)
        dx, dy = (ax - px) * CAM_W, (ay - py) * CAM_H   # camera pixels
        speed = math.hypot(dx, dy) / max(t - pt, 1e-3)
        s = np.clip((speed - ACCEL_SLOW_SPEED) /
                    (ACCEL_FAST_SPEED - ACCEL_SLOW_SPEED), 0, 1)
        s = s * s * (3 - 2 * s)                          # smooth curve
        gain = SLOW_GAIN + (FAST_GAIN - SLOW_GAIN) * s
        self.cursor[0] = float(np.clip(self.cursor[0] + dx * gain, 0, W - 1))
        self.cursor[1] = float(np.clip(self.cursor[1] + dy * gain, 0, H - 1))
        self.out.move(*self.cursor)

    def _scroll(self, ax, ay):
        ox, oy = self.mode_origin
        self.mode_origin = (ax, ay)
        up, right = (oy - ay) / SCROLL_STEP, (ax - ox) / SCROLL_STEP
        # pynput: dy > 0 scrolls up, dx > 0 scrolls right.
        # Natural (trackpad) scrolling: content follows the hand, i.e. reversed.
        sign = -1 if NATURAL_SCROLL else 1
        self.scroll_acc[0] += sign * right
        self.scroll_acc[1] += sign * up
        ticks = [int(v) for v in self.scroll_acc]
        if ticks[0] or ticks[1]:
            self.scroll_acc = [v - k for v, k in zip(self.scroll_acc, ticks)]
            self.out.scroll(ticks[0], ticks[1])

    def _swipe(self, ax, ay):
        if self.swipe_fired:
            return
        dx, dy = ax - self.mode_origin[0], ay - self.mode_origin[1]
        if max(abs(dx), abs(dy)) < SWIPE_DIST:
            return
        if abs(dx) > abs(dy):
            direction = "right" if dx > 0 else "left"
        else:
            direction = "down" if dy > 0 else "up"
        self.swipe_fired = True  # one action per swipe; lower fingers to re-arm
        self.out.run(SWIPE_COMMANDS.get(direction))


# ------------------------------------------------------------------------

def put(img, text, y, scale=0.55, color=(0, 255, 255), thick=1):
    cv2.putText(img, text, (10, y), cv2.FONT_HERSHEY_SIMPLEX, scale, (0, 0, 0), thick + 2)
    cv2.putText(img, text, (10, y), cv2.FONT_HERSHEY_SIMPLEX, scale, color, thick)


def draw_overlay(img, ctrl, anchor, fps):
    h, w = img.shape[:2]
    if POINTER_MODE == "absolute":
        x0, y0, x1, y1 = ROI
        cv2.rectangle(img, (int(x0 * w), int(y0 * h)), (int(x1 * w), int(y1 * h)),
                      (255, 0, 255), 2)
    if anchor:
        cv2.circle(img, (int(anchor[0] * w), int(anchor[1] * h)), 10,
                   (0, 255, 0) if ctrl.mode.startswith("pinch") else (255, 0, 255),
                   cv2.FILLED)
    label = ctrl.mode + (" (drag)" if ctrl.dragging else "")
    put(img, f"FPS {fps:.0f}  {label}", 30, 0.8, thick=2)
    d = ctrl.debug
    if d:
        put(img, f"pinchI {d['pinchI']:.2f}  pinchM {d['pinchM']:.2f}  "
                 f"fingers {d['fingers']}", 60)
        put(img, "curl I/M/R/P " + " ".join(f"{c:.0f}" for c in d["curls"]), 85)
        if "model" in d:
            put(img, f"model: {d['model'][0]} ({d['model'][1]:.0%})", 110)


def record_overlay(img, state, counts):
    y = 30
    put(img, "RECORD MODE - press a key, then hold the gesture", y, 0.6, thick=2)
    for key, label in RECORD_KEYS.items():
        y += 22
        put(img, f"{key}: {label:<12} {counts.get(label, 0):>4} samples  "
                 f"({RECORD_HINTS[label]})", y, 0.45,
            (0, 255, 0) if counts.get(label) else (200, 200, 200))
    y += 30
    if state["label"]:
        if state["phase"] == "countdown":
            put(img, f"Get ready: {state['label']} ...", y, 0.8, (0, 200, 255), 2)
        else:
            put(img, f"RECORDING {state['label']}: {len(state['samples'])}"
                     f"/{RECORD_SAMPLES} - move/tilt your hand a bit",
                y, 0.7, (0, 0, 255), 2)
            ok = state.get("valid")
            if ok is not None:
                if state["label"].startswith("pinch"):
                    msg = "TOUCHING - good" if ok else "NOT TOUCHING - press fingertips together"
                else:
                    msg = "OK" if ok else "thumb touching a finger - keep it away"
                put(img, f"{msg}  (gap {state['gap']:.2f})", y + 30, 0.7,
                    (0, 255, 0) if ok else (0, 0, 255), 2)
    else:
        put(img, "ESC/q: save & quit.  Record every gesture for best results.",
            y, 0.5)


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--camera", type=int, default=CAMERA_INDEX)
    ap.add_argument("--headless", action="store_true", help="no preview window")
    ap.add_argument("--dry-run", action="store_true", help="don't control the mouse")
    ap.add_argument("--verbose", action="store_true",
                    help="log every mode change with finger measurements")
    ap.add_argument("--record", action="store_true",
                    help="record your own gesture samples to train the model")
    ap.add_argument("--rules", action="store_true",
                    help="use the built-in rules even if a trained model exists")
    args = ap.parse_args()

    model = None
    if not args.record and not args.rules and os.path.exists(DATA_FILE):
        model = GestureModel(DATA_FILE)
        weak = [l for l in RECORD_KEYS.values() if model.counts.get(l, 0) < 30]
        print(f"Using trained gesture model ({len(model.labels)} samples, "
              f"{model.dropped} mislabelled ones ignored).")
        if weak:
            print(f"  Too few good samples, re-record with --record: {', '.join(weak)}")
    elif not args.record:
        print("No trained model - using built-in rules. "
              "Run with --record to train on your hand.")

    out = Output(args.dry_run or args.record)
    ctrl = GestureController(out, model)
    ctrl.verbose = args.verbose
    cam = CameraStream(args.camera, CAM_W, CAM_H)
    hands = mp.solutions.hands.Hands(
        max_num_hands=1, model_complexity=MODEL_COMPLEXITY,
        min_detection_confidence=0.7, min_tracking_confidence=0.6)
    drawer = mp.solutions.drawing_utils

    rec_L, rec_y = load_dataset(DATA_FILE)
    rec = {"label": None, "phase": None, "t0": 0.0, "samples": []}

    seq, fps, t_prev = 0, 0.0, time.time()
    try:
        while True:
            frame, seq = cam.read(seq)
            if frame is None:
                break
            frame = cv2.flip(frame, 1)  # mirror so moving right = cursor right
            t = time.time()
            res = hands.process(cv2.cvtColor(frame, cv2.COLOR_BGR2RGB))

            anchor, pts = None, None
            if res.multi_hand_landmarks and res.multi_hand_world_landmarks:
                lm = res.multi_hand_landmarks[0].landmark
                pts = to_array(res.multi_hand_world_landmarks[0].landmark)
                if not args.record:
                    anchor = ctrl.update(lm, pts, t)
                if not args.headless:
                    drawer.draw_landmarks(frame, res.multi_hand_landmarks[0],
                                          mp.solutions.hands.HAND_CONNECTIONS)
            elif not args.record:
                ctrl.hand_lost(t)

            fps = 0.9 * fps + 0.1 / max(t - t_prev, 1e-3)
            t_prev = t

            if args.record:
                if rec["label"] and rec["phase"] == "countdown" and t - rec["t0"] > 1.5:
                    rec["phase"], rec["t0"] = "record", t
                if rec["label"] and rec["phase"] == "record":
                    rec["valid"] = None
                    if pts is not None:
                        rec["valid"] = sample_is_valid(pts, rec["label"])
                        rec["gap"] = thumb_gap(pts, MIDDLE[3] if rec["label"] ==
                                               "pinch_right" else INDEX[3])
                        if rec["valid"]:
                            rec["samples"].append(pts)
                    if len(rec["samples"]) >= RECORD_SAMPLES or \
                            t - rec["t0"] > RECORD_MAX_SECONDS:
                        keep = rec_y != rec["label"]   # re-recording replaces
                        if rec["samples"]:
                            rec_L = np.concatenate([rec_L[keep], np.stack(rec["samples"])])
                            rec_y = np.concatenate([rec_y[keep],
                                                    [rec["label"]] * len(rec["samples"])])
                            np.savez(DATA_FILE, landmarks=rec_L, labels=rec_y)
                        print(f"Saved {len(rec['samples'])} samples of {rec['label']}")
                        rec["label"] = None
                record_overlay(frame, rec, Counter(rec_y.tolist()))
            elif not args.headless:
                draw_overlay(frame, ctrl, anchor, fps)

            if not args.headless:
                cv2.imshow("Virtual Mouse", frame)
                key = cv2.waitKey(1) & 0xFF
                if key in (27, ord("q")):
                    break
                if args.record and rec["label"] is None and chr(key) in RECORD_KEYS:
                    rec.update(label=RECORD_KEYS[chr(key)], phase="countdown",
                               t0=t, samples=[])
    except KeyboardInterrupt:
        pass
    finally:
        ctrl.hand_lost(time.time())  # make sure no button stays pressed
        cam.release()
        hands.close()
        cv2.destroyAllWindows()


if __name__ == "__main__":
    main()
