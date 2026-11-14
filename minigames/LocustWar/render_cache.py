"""Offline replay rasterization, indexed disk frames and a bounded decode buffer.

No Tk calls occur in the baking/decoding workers. Playback uploads one already
composited picture; plant geometry, feeding badges, effects and JSON decoding
are never calculated on the playback thread.
"""
from __future__ import annotations

from collections import OrderedDict
from dataclasses import dataclass
from functools import lru_cache
import io
import math
from pathlib import Path
import tempfile
import threading
import time

from PIL import Image, ImageDraw, ImageFont

from .art import Assets, FieldRenderer
from .replay import interpolate_frame

TURN_SECONDS = .18
MAX_DISPLAY_FPS = 60


@dataclass(frozen=True)
class Camera:
    width: int
    height: int
    zoom: float | None = None
    x: int = 0
    y: int = 0


@dataclass(frozen=True)
class Stamp:
    turn_index: int
    fraction: float
    tail: float
    turn: int
    eaten: int
    alive: int
    spawned: int


class RenderCancelled(Exception):
    pass


@lru_cache(maxsize=48)
def _font(size, bold):
    size = max(6, round(size * 96 / 72))
    for name in ('DejaVuSans-Bold.ttf' if bold else 'DejaVuSans.ttf',
                 'Arial Bold.ttf' if bold else 'Arial.ttf', 'arialbd.ttf' if bold else 'arial.ttf'):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


class PixelCanvas:
    """The field renderer's small Canvas surface, implemented with Pillow."""
    def __init__(self, camera):
        self.camera = camera
        self.background = '#1a2d24'
        self.image = None
        self.static = None
        self.static_key = None

    def winfo_width(self): return self.camera.width
    def winfo_height(self): return self.camera.height
    def canvasx(self, x): return x + self.camera.x
    def canvasy(self, y): return y + self.camera.y

    def delete(self, tag):
        self.image = Image.new('RGB', (self.camera.width, self.camera.height), self.background)
        self.draw = ImageDraw.Draw(self.image)

    def configure(self, **kwargs):
        self.background = kwargs.get('bg', self.background)

    def reuse_static(self, key):
        if self.static is not None and self.static_key == key:
            self.image = self.static.copy()
            self.draw = ImageDraw.Draw(self.image)
            return True
        self.static_key = key
        return False

    def save_static(self):
        self.static = self.image.copy()

    def _points(self, coords):
        if len(coords) == 1:
            coords = coords[0]
        return [(coords[i]-self.camera.x, coords[i+1]-self.camera.y) for i in range(0, len(coords), 2)]

    def create_image(self, x, y, image, **kwargs):
        x, y = round(x-self.camera.x-image.width/2), round(y-self.camera.y-image.height/2)
        if x+image.width < 0 or y+image.height < 0 or x >= self.camera.width or y >= self.camera.height:
            return
        self.image.paste(image, (x, y), image if image.mode == 'RGBA' else None)

    def create_rectangle(self, *coords, **kwargs):
        self.draw.rectangle(self._points(coords), fill=kwargs.get('fill') or None,
                            outline=kwargs.get('outline') or None, width=max(1, round(kwargs.get('width', 1))))

    def create_oval(self, *coords, **kwargs):
        self.draw.ellipse(self._points(coords), fill=kwargs.get('fill') or None,
                          outline=kwargs.get('outline') or None, width=max(1, round(kwargs.get('width', 1))))

    def create_polygon(self, *coords, **kwargs):
        self.draw.polygon(self._points(coords), fill=kwargs.get('fill') or None, outline=kwargs.get('outline') or None)

    def create_line(self, *coords, **kwargs):
        self.draw.line(self._points(coords), fill=kwargs.get('fill', '#ffffff'),
                       width=max(1, round(kwargs.get('width', 1))), joint='curve')

    def create_arc(self, *coords, **kwargs):
        start, extent = kwargs.get('start', 0), kwargs.get('extent', 90)
        self.draw.arc(self._points(coords), -start-extent, -start, fill=kwargs.get('outline', '#ffffff'),
                      width=max(1, round(kwargs.get('width', 1))))

    def create_text(self, x, y, **kwargs):
        font = kwargs.get('font', ('DejaVu Sans', 9))
        face = _font(font[1], len(font) > 2 and font[2] == 'bold')
        text = kwargs.get('text', '')
        box = self.draw.multiline_textbbox((0, 0), text, font=face, spacing=2)
        width, height = box[2]-box[0], box[3]-box[1]
        anchor = kwargs.get('anchor', 'center')
        x, y = x-self.camera.x, y-self.camera.y
        if 'w' not in anchor: x -= width if 'e' in anchor else width/2
        if 'n' not in anchor: y -= height if 's' in anchor else height/2
        self.draw.multiline_text((round(x-box[0]), round(y-box[1])), text, font=face,
                                 fill=kwargs.get('fill', '#ffffff'), spacing=2, align='center')


class FrameArchive:
    """An indexed temporary movie. Random seeks never walk preceding frames."""
    def __init__(self, camera, steps):
        self.camera, self.steps = camera, steps
        self.frame_seconds = TURN_SECONDS / steps
        self.stamps, self.index, self.layout = [], [], {}
        self._directory = tempfile.TemporaryDirectory(prefix='locust-war-replay-')
        self.path = Path(self._directory.name)/'frames.bin'
        self._file = self.path.open('w+b')
        self._lock = threading.Lock()
        self.closed = False

    def __len__(self): return len(self.stamps)

    def append(self, image, stamp):
        stream = io.BytesIO()
        image.save(stream, 'JPEG', quality=94, subsampling=0)
        payload = stream.getvalue()
        offset = self._file.tell()
        self._file.write(payload)
        self.index.append((offset, len(payload)))
        self.stamps.append(stamp)

    def finish(self):
        self._file.flush()

    def decode(self, index):
        offset, size = self.index[index]
        with self._lock:
            self._file.seek(offset)
            data = self._file.read(size)
        with Image.open(io.BytesIO(data)) as image:
            rgb = image.convert('RGB')
            # Tk's binary PPM path uploads RGB directly, without PNG decoding.
            return f'P6\n{rgb.width} {rgb.height}\n255\n'.encode() + rgb.tobytes()

    def close(self):
        if not self.closed:
            self.closed = True
            self._file.close()
            self._directory.cleanup()


def bake_replay(frames, rows, cols, intermediate_frames, camera, progress=None, cancel=None):
    """Finish every image before returning, including the final effects tail."""
    steps = max(1, intermediate_frames+1)
    archive = FrameArchive(camera, steps)
    canvas = PixelCanvas(camera)
    assets = Assets(tk_images=False)
    renderer = FieldRenderer(canvas, assets)
    renderer.zoom = camera.zoom
    total = 1+(len(frames)-1+7)*steps
    def render(previous, current, index, fraction, tail=0):
        if cancel is not None and cancel.is_set():
            raise RenderCancelled()
        frame = interpolate_frame(previous, current, fraction, tail)
        renderer.draw(frame, rows, cols, placement_mode=False)
        archive.append(canvas.image, Stamp(index, fraction, tail, current['turn'],
                                           current['eaten'], len(current['locusts']), current['spawned']))
    try:
        render(frames[0], frames[0], 0, 1.)
        previous = frames[0]
        for index in range(1, len(frames)):
            current = frames[index]
            for subframe in range(1, steps+1):
                render(previous, current, index, subframe/steps)
            previous = current
            if progress:
                progress(len(archive), total)
        for tail in range(1, 7*steps+1):
            render(previous, previous, len(frames)-1, 1., tail/steps)
        if cancel is not None and cancel.is_set():
            raise RenderCancelled()
        archive.layout = dict(renderer.layout)
        archive.finish()
        if progress:
            progress(total, total)
        return archive
    except BaseException:
        archive.close()
        raise


class FrameReader:
    """Background random-access decoding with a bounded, speed-aware buffer."""
    def __init__(self, archive, memory_bytes=96*1024*1024):
        self.archive = archive
        pixels = archive.camera.width*archive.camera.height*3+64
        self.capacity = max(3, min(160, memory_bytes//pixels))
        self.cache = OrderedDict()
        self.error = None
        self._condition = threading.Condition()
        self._stop, self._generation = False, 0
        self._target, self._stride = 0, 1.
        self.thread = threading.Thread(target=self._run, name='locust-war-decode', daemon=True)
        self.thread.start()

    def request(self, index, stride=1.):
        with self._condition:
            index = max(0, min(len(self.archive)-1, index))
            if index != self._target or stride != self._stride:
                self._target, self._stride = index, max(1., stride)
                self._generation += 1
            self._condition.notify()

    def get(self, index):
        with self._condition:
            packet = self.cache.get(index)
            if packet is not None:
                self.cache.move_to_end(index)
            return packet

    def _run(self):
        try:
            while True:
                with self._condition:
                    if self._stop: return
                    target, stride, generation = self._target, self._stride, self._generation
                    requested = [round(target)]
                    # Neighbor samples absorb small timer jitter at fast speeds.
                    for i in range(self.capacity):
                        point = round(target+i*stride)
                        requested.extend((point, point-1, point+1, point-2, point+2))
                    requested = list(dict.fromkeys(i for i in requested if 0 <= i < len(self.archive)))[:self.capacity]
                for index in requested:
                    with self._condition:
                        if self._stop: return
                        if generation != self._generation: break
                        if index in self.cache:
                            self.cache.move_to_end(index)
                            continue
                    packet = self.archive.decode(index)
                    with self._condition:
                        if self._stop: return
                        self.cache[index] = packet
                        while len(self.cache) > self.capacity:
                            self.cache.popitem(last=False)
                with self._condition:
                    if not self._stop and generation == self._generation:
                        self._condition.wait(.05)
        except BaseException as exc:
            self.error = exc

    def close(self):
        with self._condition:
            self._stop = True
            self._condition.notify()
        self.thread.join()


class PlaybackClock:
    """Absolute time, independent of the duration of the last image upload."""
    def __init__(self, archive, now=time.perf_counter):
        self.archive, self.now = archive, now
        self.speed, self.playing, self.anchor = 1., False, 0.
        self.started = now()

    def position(self):
        extra = (self.now()-self.started)*self.speed/self.archive.frame_seconds if self.playing else 0.
        return min(len(self.archive)-1, max(0., self.anchor+extra))

    def seek(self, index):
        self.anchor = max(0., min(len(self.archive)-1, index))
        self.started = self.now()

    def pause(self):
        self.seek(self.position())
        self.playing = False

    def play(self):
        self.started = self.now()
        self.playing = True

    def set_speed(self, speed):
        self.seek(self.position())
        self.speed = speed
