"""Write the original score and a portable render from the same note events.

Run with Python and NumPy. Use ffmpeg to encode the resulting WAV for Godot.
"""

from dataclasses import dataclass
from pathlib import Path
import argparse
import math
import struct
import wave

import numpy as np


TEMPO = 76
TICKS = 480
RATE = 44100
BEATS_PER_BAR = 3
# Voicings leave space for the flute. The last bar leads back to D minor.
HARMONY = [
    (50, 57, 62, 65, 69), (46, 53, 58, 62, 67), (48, 55, 60, 64, 67), (45, 52, 57, 60, 64),
    (43, 50, 55, 58, 62), (46, 53, 58, 62, 65), (45, 52, 57, 62, 64), (45, 52, 57, 61, 64),
    (53, 60, 65, 69, 72), (48, 55, 60, 64, 67), (50, 57, 62, 65, 69), (46, 53, 58, 62, 65),
    (43, 50, 55, 59, 62), (48, 55, 60, 64, 67), (46, 53, 58, 62, 65), (45, 52, 57, 61, 64),
    (50, 57, 62, 65, 69), (46, 53, 58, 62, 67), (48, 55, 60, 64, 67), (45, 52, 57, 60, 64),
    (43, 50, 55, 58, 62), (46, 53, 58, 62, 65), (45, 52, 57, 62, 64), (45, 52, 57, 61, 64),
]
# In each bar: beat offset, written duration, MIDI pitch.
MELODY = [
    ((0.5, 0.5, 69), (1, 0.5, 74), (1.5, 1.4, 76)),
    ((0, 0.75, 77), (0.75, 0.25, 76), (1, 1.8, 74)),
    ((0.25, 0.75, 72), (1, 0.5, 67), (1.5, 1.25, 76)),
    ((0, 1.25, 74), (1.25, 0.5, 72), (1.75, 1.1, 69)),
    ((0, 0.75, 70), (0.75, 0.75, 74), (1.5, 1.4, 79)),
    ((0.25, 0.75, 77), (1, 0.5, 74), (1.5, 1.35, 72)),
    ((0, 1.5, 76), (1.5, 0.5, 74), (2, 0.8, 72)),
    ((0, 0.6, 73), (0.65, 1.6, 69)),
    ((0, 0.75, 77), (0.75, 0.75, 81), (1.5, 1.45, 84)),
    ((0, 0.5, 83), (0.5, 0.5, 79), (1, 1.8, 76)),
    ((0, 0.75, 81), (0.75, 0.25, 79), (1, 0.5, 77), (1.5, 1.35, 74)),
    ((0.5, 0.5, 72), (1, 1.65, 77)),
    ((0, 1.15, 79), (1.25, 0.5, 83), (1.75, 1.15, 81)),
    ((0, 0.7, 76), (0.75, 0.75, 79), (1.5, 1.35, 74)),
    ((0.5, 0.75, 77), (1.25, 0.75, 72), (2, 0.75, 70)),
    ((0, 1, 69), (1.25, 0.5, 73), (1.75, 0.95, 76)),
    ((0, 0.75, 77), (0.75, 0.75, 76), (1.5, 1.4, 74)),
    ((0, 1, 69), (1, 0.5, 65), (1.5, 1.4, 67)),
    ((0.25, 0.75, 72), (1, 0.5, 74), (1.5, 1.4, 76)),
    ((0, 0.75, 74), (0.75, 0.75, 72), (1.5, 1.4, 69)),
    ((0.25, 0.75, 70), (1, 0.5, 74), (1.5, 1.4, 79)),
    ((0, 1.4, 77), (1.5, 0.5, 74), (2, 0.85, 72)),
    ((0, 0.5, 69), (0.5, 0.5, 72), (1, 1.65, 74)),
    ((0, 0.6, 73), (0.65, 1.55, 69)),
]
TOTAL_TICKS = len(HARMONY) * BEATS_PER_BAR * TICKS
TRACKS = [("Flute", 73, 56), ("Harp", 46, 75), ("Strings", 48, 62), ("Cello", 42, 59)]


@dataclass(frozen=True)
class Note:
    track: int
    start: int
    length: int
    pitch: int
    velocity: int


def arrange():
    notes = []

    def add(track, beat, length, pitch, velocity):
        start = round(beat * TICKS)
        notes.append(Note(track, start, min(round(length * TICKS), TOTAL_TICKS - start), pitch, velocity))

    for bar, chord in enumerate(HARMONY):
        beat = bar * BEATS_PER_BAR
        bright = 8 <= bar < 16
        add(3, beat + 0.025, 2.85, chord[0], 56 if bright else 50)
        if bar % 2:
            add(3, beat + 2.10, 0.82, chord[1], 42)
        pattern = (0, 1, 2, 4, 3, 1) if bar % 2 == 0 else (0, 2, 3, 1, 4, 2)
        for i, index in enumerate(pattern):
            add(1, beat + i * 0.5 + (0.025 if i % 2 else 0), 0.85, chord[index], (64, 50, 56, 49, 56, 48)[i])
        for i, pitch in enumerate(chord[1:4]):
            add(2, beat + 0.07 + 0.04 * i, 2.78, pitch, 45 + int(bright) * 7 - i * 2)
        for i, (offset, duration, pitch) in enumerate(MELODY[bar]):
            add(0, beat + offset + 0.015, duration * 0.95, pitch, 74 + int(bright) * 6 - i * 4)
    return notes


def vlq(number):
    parts = [number & 127]
    while number > 127:
        number >>= 7
        parts.append(128 | (number & 127))
    return bytes(reversed(parts))


def midi_track(events):
    encoded = bytearray()
    previous = 0
    for tick, data in sorted(events, key=lambda event: event[0]):
        encoded += vlq(tick - previous) + data
        previous = tick
    encoded += vlq(max(0, TOTAL_TICKS - previous)) + b"\xff\x2f\x00"
    return b"MTrk" + struct.pack(">I", len(encoded)) + encoded


def save_midi(path, notes):
    tempo = round(60_000_000 / TEMPO)
    tracks = [midi_track([(0, b"\xff\x51\x03" + tempo.to_bytes(3, "big")),
                         (0, b"\xff\x58\x04\x03\x02\x18\x08")])]
    for channel, (name, program, pan) in enumerate(TRACKS):
        label = name.encode("ascii")
        events = [(0, b"\xff\x03" + vlq(len(label)) + label),
                  (0, bytes((0xC0 + channel, program))),
                  (0, bytes((0xB0 + channel, 10, pan)))]
        for note in notes:
            if note.track != channel:
                continue
            events.append((note.start, bytes((0x90 + channel, note.pitch, note.velocity))))
            events.append((note.start + note.length, bytes((0x80 + channel, note.pitch, 0))))
        tracks.append(midi_track(events))
    path.write_bytes(b"MThd" + struct.pack(">IHHH", 6, 1, len(tracks), TICKS) + b"".join(tracks))


def smooth(value):
    clipped = np.clip(value, 0, 1)
    return clipped * clipped * (3 - 2 * clipped)


def loop_add(mix, voice, offset):
    first = min(len(voice), len(mix) - offset)
    mix[offset:offset + first] += voice[:first]
    mix[:len(voice) - first] += voice[first:]


def render(path, notes):
    rng = np.random.default_rng(882)
    seconds_per_tick = 60 / TEMPO / TICKS
    mix = np.zeros((round(TOTAL_TICKS * seconds_per_tick * RATE), 2))
    for note in notes:
        duration = note.length * seconds_per_tick
        attack, release, gain = [(0.11, 0.22, 0.20), (0.012, 0.63, 0.19),
                                 (0.58, 0.67, 0.085), (0.23, 0.45, 0.13)][note.track]
        t = np.arange(round((duration + release) * RATE)) / RATE
        hz = 440 * 2 ** ((note.pitch - 69) / 12)
        phase = math.tau * hz * t
        envelope = smooth(t / attack) * smooth((duration + release - t) / release)
        if note.track == 0:
            vibrato = 0.105 * np.sin(math.tau * 5.2 * t) * smooth((t - 0.22) / 0.6)
            voice = np.sin(phase + vibrato) + 0.20 * np.sin(2 * phase + vibrato) + 0.06 * np.sin(3 * phase)
            voice += rng.normal(0, 0.025, len(t)) * np.exp(-3.2 * t)
        elif note.track == 1:
            voice = (np.sin(phase) * np.exp(-2.2 * t) + 0.38 * np.sin(2 * phase) * np.exp(-4.3 * t)
                     + 0.18 * np.sin(3.008 * phase) * np.exp(-8 * t))
        else:
            wobble = 0.16 * np.sin(math.tau * 4.1 * t + note.pitch)
            voice = 0.70 * np.sin(phase + wobble) + 0.24 * np.sin(2 * phase) + 0.1 * np.sin(3 * phase)
            voice += 0.22 * np.sin(phase * 1.003)
        pan = TRACKS[note.track][2] / 127
        stereo = np.array([math.cos(pan * math.pi / 2), math.sin(pan * math.pi / 2)])
        signal = (voice * envelope * gain * (note.velocity / 90) ** 1.5)[:, None] * stereo[None, :]
        loop_add(mix, signal, round(note.start * seconds_per_tick * RATE))
    dry = mix.copy()
    for delay, gain in [(0.089, 0.13), (0.151, 0.10), (0.239, 0.085), (0.377, 0.052), (0.563, 0.028)]:
        mix += np.roll(dry[:, ::-1], round(delay * RATE), axis=0) * gain
    mix *= 0.76 / np.max(np.abs(mix))
    with wave.open(str(path), "wb") as file:
        file.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
        file.writeframes(np.rint(mix * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--midi", type=Path, required=True)
    parser.add_argument("--wav", type=Path, required=True)
    args = parser.parse_args()
    score = arrange()
    save_midi(args.midi, score)
    render(args.wav, score)
