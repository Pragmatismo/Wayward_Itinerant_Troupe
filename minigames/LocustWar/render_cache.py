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
import os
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
class View:
    """A display viewport projected into the saved full-board raster."""
    camera: Camera
    box: tuple[float, float, float, float]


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
        self.is_raster = True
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
        self.mip_levels, self.mips = (), {}
        self._directory = tempfile.TemporaryDirectory(prefix='locust-war-replay-')
        self.path = Path(self._directory.name)/'frames.bin'
        self._file = self.path.open('w+b')
        self._lock = threading.Lock()
        self._image_lock = threading.Lock()
        self._images = OrderedDict()
        self._image_bytes = 0
        self.image_memory_bytes = 32*1024*1024
        self.resolution_scale = 1.
        self.closed = False

    def __len__(self): return len(self.stamps)

    def append(self, image, stamp):
        self.index.append(self._write_image(image))
        index = len(self.stamps)
        for denominator in self.mip_levels:
            mip = image.resize((math.ceil(image.width/denominator), math.ceil(image.height/denominator)),
                               Image.Resampling.BILINEAR)
            self.mips[index, denominator] = self._write_image(mip, quality=86)
        self.stamps.append(stamp)

    def _write_image(self, image, quality=90):
        stream = io.BytesIO()
        image.save(stream, 'JPEG', quality=quality, subsampling=0)
        payload = stream.getvalue()
        offset = self._file.tell()
        self._file.write(payload)
        return offset, len(payload)

    def finish(self):
        self._file.flush()

    def _decode_image(self, index, denominator=1):
        key = index, denominator
        with self._image_lock:
            if key in self._images:
                self._images.move_to_end(key)
                return self._images[key]
        saved_denominator = max((level for level in self.mip_levels if level <= denominator), default=1)
        offset, size = self.mips.get((index, saved_denominator), self.index[index])
        with self._lock:
            self._file.seek(offset)
            data = self._file.read(size)
        with Image.open(io.BytesIO(data)) as image:
            draft = max(1, denominator//saved_denominator)
            if draft > 1:
                image.draft('RGB', (max(1, image.width//draft), max(1, image.height//draft)))
            image.load()
            rgb = image if image.mode == 'RGB' else image.convert('RGB')
        byte_count = rgb.width*rgb.height*3
        if byte_count <= self.image_memory_bytes:
            with self._image_lock:
                # Another worker may already have decoded the same source.
                if key not in self._images:
                    self._images[key] = rgb
                    self._image_bytes += byte_count
                while self._image_bytes > self.image_memory_bytes:
                    _, old = self._images.popitem(last=False)
                    self._image_bytes -= old.width*old.height*3
        return rgb

    @staticmethod
    def _packet(rgb):
        # Tk's binary PPM path uploads RGB directly, without PNG decoding.
        return f'P6\n{rgb.width} {rgb.height}\n255\n'.encode() + rgb.tobytes()

    def decode(self, index):
        """Decode the complete saved raster, for export and inspection."""
        return self._packet(self._decode_image(index))

    def project_view(self, camera, display_layout):
        """Map plant coordinates, including staging/aprons, between views."""
        factor = self.layout['cell']/display_layout['cell']
        left = self.layout['left']+(camera.x-display_layout['left'])*factor
        top = self.layout['top']+(camera.y-display_layout['top'])*factor
        return View(camera, (left, top, left+camera.width*factor, top+camera.height*factor))

    def decode_view(self, index, view):
        factor = (view.box[2]-view.box[0])/view.camera.width
        # JPEG's native 1/2, 1/4, 1/8 DCT scaling avoids decoding unnecessary
        # high-resolution pixels while showing Fit or a zoomed-out view.
        denominator = max((level for level in (1,2,4,8,*self.mip_levels) if level <= factor+1e-9), default=1)
        image = self._decode_image(index, denominator)
        sx, sy = image.width/self.camera.width, image.height/self.camera.height
        box = (view.box[0]*sx, view.box[1]*sy, view.box[2]*sx, view.box[3]*sy)
        width, height = view.camera.width, view.camera.height
        if image.size == (width,height) and all(abs(a-b)<1e-5 for a,b in zip(box,(0,0,width,height))):
            return self._packet(image)
        # resize(box=...) uses Pillow's fast separable resampler. Generic affine
        # transforms are much slower for these axis-aligned view changes.
        if 0 <= box[0] and 0 <= box[1] and box[2] <= image.width and box[3] <= image.height:
            rgb = image.resize((width,height), Image.Resampling.BILINEAR, box=box)
        elif box[2] <= 0 or box[3] <= 0 or box[0] >= image.width or box[1] >= image.height:
            rgb = Image.new('RGB',(width,height),'#1a2d24')
        else:
            left, top = math.floor(box[0]), math.floor(box[1])
            right, bottom = math.ceil(box[2]), math.ceil(box[3])
            padded = Image.new('RGB',(right-left,bottom-top),'#1a2d24')
            a,b,c,d = max(0,left),max(0,top),min(image.width,right),min(image.height,bottom)
            padded.paste(image.crop((a,b,c,d)),(a-left,b-top))
            adjusted = box[0]-left,box[1]-top,box[2]-left,box[3]-top
            rgb = padded.resize((width,height), Image.Resampling.BILINEAR, box=adjusted)
        return self._packet(rgb)

    def close(self):
        if not self.closed:
            self.closed = True
            self._file.close()
            self._directory.cleanup()
            with self._image_lock:
                self._images.clear()
                self._image_bytes = 0


def bake_replay(frames, rows, cols, intermediate_frames, camera, progress=None, cancel=None,
                resolution_scale=2.0):
    """Save the whole Fit board once; later views only crop/scale the pictures."""
    if not math.isfinite(resolution_scale) or not .5 <= resolution_scale <= 4:
        raise ValueError('Render resolution scale must be between 0.5 and 4.')
    camera = Camera(max(160, round(camera.width*resolution_scale)),
                    max(40, round(camera.height*resolution_scale)))
    steps = max(1, intermediate_frames+1)
    archive = FrameArchive(camera, steps)
    archive.resolution_scale = resolution_scale
    archive.mip_levels = tuple(level for level in (1.25,1.5,2,3,4) if level <= resolution_scale)
    canvas = PixelCanvas(camera)
    assets = Assets(tk_images=False)
    renderer = FieldRenderer(canvas, assets)
    renderer.zoom = None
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
        self.memory_bytes = memory_bytes
        self.capacity = self._capacity(archive.camera)
        self.cache = OrderedDict()
        self.view = None
        self.error = None
        self._condition = threading.Condition()
        self._stop, self._generation = False, 0
        self._view_generation = 0
        self._inflight = set()
        self._target, self._stride = 0, 1.
        self.threads = [threading.Thread(target=self._run, name=f'locust-war-decode-{i}', daemon=True)
                        for i in range(max(1,min(3,os.cpu_count() or 2)))]
        self.thread = self.threads[0]  # Existing callers may inspect this worker.
        for thread in self.threads:
            thread.start()

    def _capacity(self, camera):
        pixels = camera.width*camera.height*3+64
        return max(3, min(160, self.memory_bytes//pixels))

    def set_view(self, camera, display_layout):
        view = self.archive.project_view(camera, display_layout)
        with self._condition:
            if view == self.view:
                return False
            self.view = view
            self.capacity = self._capacity(camera)
            self.cache.clear()
            self._view_generation += 1
            self._generation += 1
            self._condition.notify_all()
        return True

    def request(self, index, stride=1.):
        with self._condition:
            index = max(0, min(len(self.archive)-1, index))
            if index != self._target or stride != self._stride:
                self._target, self._stride = index, max(1., stride)
                self._generation += 1
            self._condition.notify_all()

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
                    view, view_generation = self.view, self._view_generation
                    # Fast playback samples a stable source-frame grid. Decode
                    # that grid first, rather than spending most CPU on pictures
                    # between display samples which can never be presented.
                    requested = list(dict.fromkeys(round(target+i*stride) for i in range(self.capacity)
                                                   if 0 <= round(target+i*stride) < len(self.archive)))
                    if requested and requested[-1] >= len(self.archive)-1-stride:
                        requested.append(len(self.archive)-1)
                    requested = list(dict.fromkeys(requested))[:self.capacity]
                for index in requested:
                    with self._condition:
                        if self._stop: return
                        if generation != self._generation: break
                        if index in self.cache:
                            self.cache.move_to_end(index)
                            continue
                        job = view_generation, index
                        if job in self._inflight:
                            continue
                        self._inflight.add(job)
                    try:
                        packet = (self.archive.decode(index) if view is None
                                  else self.archive.decode_view(index, view))
                    finally:
                        with self._condition:
                            self._inflight.discard(job)
                    with self._condition:
                        if self._stop: return
                        if view_generation != self._view_generation:
                            continue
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
            self._condition.notify_all()
        for thread in self.threads:
            thread.join()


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
