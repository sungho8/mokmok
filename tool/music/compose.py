#!/usr/bin/env python3
"""배경음악(assets/music/*.mp3)과 연주로 만든 효과음(assets/sfx/*.wav)을 만든다.

악보는 이 파일에 직접 적은 것이고, 소리는 FluidR3 GM(Frank Wen, MIT)의 녹음된 악기로 낸다.
준비: apt install fluidsynth fluid-soundfont-gm ffmpeg / pip install mido numpy
실행: python3 tool/music/compose.py [이름 ...]   (이름을 안 쓰면 전부)

모든 곡과 줄 소리(line_*)·별 소리(star_*)는 D장조(Bm)로 맞춰 두었다. 곡을 바꿔도 이 조를 지킬 것.
곡 끝은 여운으로 끝나고 처음으로 돌아간다 (mp3는 이음매에 짧은 틈이 생겨서 딱 붙는 반복은 안 됨).
"""
import os
import re
import subprocess
import sys
import tempfile
import wave

import mido
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
SF2 = os.environ.get('SF2', '/usr/share/sounds/sf2/FluidR3_GM.sf2')
RATE = 44100
TPB = 480
NAMES = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}

# GM 악기 번호 (0부터)
CELESTA, GLOCK, MUSICBOX, VIBES, MARIMBA, XYLO = 8, 9, 10, 11, 12, 13
NYLON, BASS, PIZZ, HARP, TIMPANI, STRINGS = 24, 32, 45, 46, 47, 48
HORN, BRASS, BASSOON, CLARINET, FLUTE, PAD, KALIMBA = 60, 61, 70, 71, 73, 89, 108


def pitch(s):
    m = re.fullmatch(r'([A-G])(#|b?)(\d)', s)
    return NAMES[m[1]] + {'#': 1, 'b': -1, '': 0}[m[2]] + 12 * (int(m[3]) + 1)


class Song:
    """박자 단위로 음을 적는 작은 악보."""

    def __init__(self, bpm, swing=0.0, seed=1):
        self.bpm, self.swing = bpm, swing
        self.ev, self.ch = [], {}
        self.rng = np.random.default_rng(seed)
        self.end = 0

    def inst(self, name, program, vol=100, pan=64, reverb=45):
        ch = 9 if program is None else [c for c in range(16) if c != 9][len(self.ch)]
        self.ch[name] = ch
        if program is not None:
            self.ev.append((0, 0, mido.Message('program_change', channel=ch, program=program)))
        for cc, v in ((7, vol), (10, pan), (91, reverb)):
            self.ev.append((0, 0, mido.Message('control_change', channel=ch, control=cc, value=v)))

    def note(self, name, at, dur, p, vel=80):
        if isinstance(p, str):
            p = pitch(p)
        # 반 박 뒤쪽을 살짝 늦추고, 사람이 치는 것처럼 세기·타이밍을 조금 흔든다.
        if self.swing and abs(at % 1 - 0.5) < 0.01:
            at += self.swing
        at = max(0, at + self.rng.normal(0, 0.006))
        vel = int(np.clip(vel + self.rng.normal(0, 4), 1, 127))
        c = self.ch[name]
        self.ev.append((at, 2, mido.Message('note_on', channel=c, note=p, velocity=vel)))
        self.ev.append((at + dur, 1, mido.Message('note_off', channel=c, note=p)))
        self.end = max(self.end, at + dur)

    def tune(self, name, at, text, vel=80, up=0, legato=0.95):
        """'A4 .5 D5 1 r 1' 꼴의 가락."""
        t = text.split()
        for n, d in zip(t[::2], t[1::2]):
            d = float(d)
            if n != 'r':
                self.note(name, at, d * legato, pitch(n) + up, vel)
            at += d
        return at

    def save(self, path):
        mid = mido.MidiFile(ticks_per_beat=TPB)
        tr = mido.MidiTrack()
        mid.tracks.append(tr)
        tr.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(self.bpm)))
        now = 0
        for at, _, m in sorted(self.ev, key=lambda e: (e[0], e[1])):
            tick = round(at * TPB)
            tr.append(m.copy(time=tick - now))
            now = tick
        mid.save(path)


CH = {  # 코드 구성음 (낮은 음부터)
    'D': 'D3 A3 D4 F#4', 'Bm': 'B2 F#3 B3 D4', 'G': 'G2 D3 G3 B3', 'A': 'A2 E3 A3 C#4',
    'F#m': 'F#2 C#3 F#3 A3', 'Em': 'E3 B3 E4 G4',
    'Dmaj7': 'D3 A3 C#4 F#4', 'Bm7': 'B2 F#3 A3 D4', 'Gmaj7': 'G2 D3 F#3 B3',
    'Asus': 'A2 E3 B3 D4', 'Em7': 'E3 B3 D4 G4', 'F#m7': 'F#2 C#3 E3 A3',
    'F#sus': 'F#2 C#3 F#3 B3',
}


def chord(n):
    return [pitch(x) for x in CH[n].split()]


def low(p):
    """콘트라베이스가 잘 들리는 높이(E1~D#2)로."""
    while p > 39:
        p -= 12
    while p < 28:
        p += 12
    return p


KICK, SNARE, RIM, HAT, SHAKER, TAMB, WOOD = 36, 38, 37, 42, 70, 54, 76


def home():
    s = Song(104, swing=0.09, seed=3)
    s.inst('lead', KALIMBA, 112, 58, 55)
    s.inst('flute', FLUTE, 74, 78, 65)
    s.inst('gtr', NYLON, 82, 44, 40)
    s.inst('pizz', PIZZ, 78, 84, 50)
    s.inst('bass', BASS, 98, 64, 20)
    s.inst('drum', None, 62, 64, 30)
    A = 'D Bm G A D F#m G A'.split()
    B = 'G A F#m Bm Em A D D'.split()
    ma = ('A4 .5 D5 .5 F#5 1 E5 .5 D5 .5 B4 1  D5 1 B4 .5 D5 .5 F#5 2 '
          'G5 .5 F#5 .5 D5 1 B4 1 D5 1  E5 1.5 F#5 .5 E5 2 '
          'A4 .5 D5 .5 F#5 1 A5 1 F#5 1  A5 .5 F#5 .5 C#5 1 E5 1 C#5 1 '
          'B4 .5 D5 .5 G5 1 F#5 .5 E5 .5 D5 1  E5 1 C#5 1 A4 2')
    mb = ('B5 1.5 A5 .5 G5 1 D5 1  A5 1.5 G5 .5 E5 1 C#5 1 '
          'F#5 1 A5 1 C#5 1 F#5 1  D5 1 F#5 .5 E5 .5 D5 2 '
          'G5 1 F#5 .5 E5 .5 B4 1 E5 1  C#5 1 E5 1 G5 1 E5 1 '
          'F#5 1 D5 1 A4 1 D5 1  D5 3 r 1')
    bars = ['D', 'G', 'D', 'A'] + A + A + B + A + ['G', 'D']
    n = len(bars)
    for i, name in enumerate(bars):
        c, t, last = chord(name), i * 4, i == n - 1
        if last:
            for k, p in enumerate(c + [c[1] + 12, c[2] + 12]):
                s.note('gtr', t + k * 0.12, 4, p, 72)
            s.note('bass', t, 3.5, low(c[0]), 84)
            break
        # 기타: 낮은 음과 윗줄을 번갈아 뜯기
        for k, j in enumerate([0, 2, 1, 3, 0, 3, 2, 3]):
            s.note('gtr', t + k * 0.5, 0.9, c[j], 74 if k % 4 == 0 else 58)
        if i >= 4:
            s.note('bass', t, 1.4, low(c[0]), 88)
            s.note('bass', t + 2, 0.9, low(c[1]), 76)
            if i % 2:
                s.note('bass', t + 3.5, 0.4, low(c[1]), 66)
        if i >= 12:
            for b in (1, 3):
                for p in c[2:]:
                    s.note('pizz', t + b, 0.3, p + 12, 62)
        if i >= 4 and i < n - 2:
            for k in range(8):
                s.note('drum', t + k * 0.5, 0.1, SHAKER, 58 if k % 2 else 40)
            s.note('drum', t, 0.1, KICK, 70)
            s.note('drum', t + 2, 0.1, KICK, 58)
            if i >= 12:
                s.note('drum', t + 1, 0.1, RIM, 46)
                s.note('drum', t + 3, 0.1, RIM, 50)
    s.tune('lead', 16, ma, 92)
    s.tune('lead', 48, ma, 94)
    s.tune('flute', 48, 'F#4 4 D4 4 D4 4 E4 4 F#4 4 E4 4 D4 4 C#4 4', 58, 12)
    s.tune('flute', 80, mb, 78)
    s.tune('lead', 80, 'r 2 D5 .5 G5 .5 B5 1 r 2 C#5 .5 E5 .5 A5 1 ' * 1
           + 'r 2 A4 .5 C#5 .5 F#5 1 r 2 F#5 .5 D5 .5 B4 1 '
           + 'r 2 E5 .5 G5 .5 B5 1 r 2 E5 .5 G5 .5 A5 1 '
           + 'r 2 D5 .5 F#5 .5 A5 1 A5 .5 F#5 .5 D5 .5 A4 .5 D5 2', 72)
    s.tune('lead', 112, ma, 94)
    s.tune('flute', 112, 'A5 4 F#5 4 G5 4 E5 4 A5 4 C#6 4 B5 4 A5 4', 50)
    s.tune('lead', 144, 'B4 .5 D5 .5 G5 1 F#5 .5 E5 .5 C#5 1 D5 1 A5 .5 F#5 .5 D6 2', 84)
    return s


def game():
    # 생각을 방해하지 않게: 느리고 성기게, 가락은 줄 소리와 같은 다섯 음만.
    s = Song(80, swing=0.07, seed=5)
    s.inst('mar', MARIMBA, 96, 50, 55)
    s.inst('vib', VIBES, 92, 76, 75)
    s.inst('pad', PAD, 52, 64, 70)
    s.inst('bass', BASS, 92, 64, 20)
    s.inst('box', CELESTA, 62, 84, 80)
    s.inst('drum', None, 44, 64, 35)
    A = 'Dmaj7 Bm7 Gmaj7 Asus Dmaj7 Bm7 Em7 Asus'.split()
    B = 'Gmaj7 F#m7 Em7 Bm7 Gmaj7 F#m7 Em7 Asus'.split()
    bars = A[:4] + A + B + A + ['Gmaj7', 'Dmaj7']
    n = len(bars)
    pat = [[0, 2, 3, 1, 2, 3], [0, 1, 3, 2, 1, 3]]
    pos = [0, 0.5, 1.5, 2, 2.5, 3.5]
    for i, name in enumerate(bars):
        c, t = chord(name), i * 4
        for p in c[1:]:
            s.note('pad', t, 3.95 if i < n - 1 else 5, p + 12, 50)
        if i == n - 1:
            for k, p in enumerate(c):
                s.note('mar', t + k * 0.25, 1, p + 12, 62)
            s.note('bass', t, 3.5, low(c[0]), 74)
            break
        for k, (j, b) in enumerate(zip(pat[i % 2], pos)):
            s.note('mar', t + b, 0.45, c[j] + 12, 72 if k == 0 else 54)
        if i >= 4:
            s.note('bass', t, 2.2, low(c[0]), 80)
            s.note('bass', t + 2.5, 1.2, low(c[1] if i % 2 else c[0]), 64)
        if i >= 12 and i < n - 2:
            s.note('drum', t, 0.1, KICK, 60)
            s.note('drum', t + 2.5, 0.1, KICK, 46)
            s.note('drum', t + 2, 0.1, RIM, 46)
            for k in range(8):
                s.note('drum', t + k * 0.5, 0.1, SHAKER, 44 if k % 2 else 30)
    s.tune('vib', 16, 'r 1 A4 1 D5 2  F#5 3 E5 1  D5 1.5 B4 .5 A4 2  r 2 B4 1 E5 1 '
                      'r 1 F#5 1 A5 2  F#5 2 E5 1 D5 1  E5 1.5 D5 .5 B4 2  A4 3 r 1', 70, legato=1.3)
    s.tune('vib', 48, 'B4 2 D5 1 F#5 1  E5 3 r 1  D5 2 B4 1 D5 1  F#5 3 r 1 '
                      'B5 2 A5 1 F#5 1  E5 2 A5 2  B4 1 D5 1 E5 2  A4 3 r 1', 72, legato=1.3)
    s.tune('vib', 80, 'r 1 A4 1 D5 2  F#5 3 E5 1  D5 1.5 B4 .5 A4 2  r 2 B4 1 E5 1 '
                      'r 1 F#5 1 A5 2  F#5 2 E5 1 D5 1  E5 1.5 D5 .5 B4 2  A4 3 r 1', 72, legato=1.3)
    for t, a, b in ((62, 'F#5', 'B5'), (46, 'E5', 'A5'), (78, 'E5', 'A5'), (94, 'E5', 'B5'), (114, 'F#5', 'B5')):
        s.note('box', t, 0.5, a, 60)
        s.note('box', t + 0.5, 1.4, b, 62)
    for k, p in enumerate(('D5', 'F#5', 'A5', 'D6')):
        s.note('box', 117 + k * 0.5, 1.5, p, 58)
    return s


def boss():
    # 무섭기보다 장난스러운 긴장감: 살금살금 피치카토 + 바순, 뒤로 갈수록 북과 현.
    s = Song(116, seed=7)
    s.inst('ost', PIZZ, 104, 54, 40)
    s.inst('basn', BASSOON, 84, 74, 45)
    s.inst('clar', CLARINET, 76, 48, 50)
    s.inst('str', STRINGS, 66, 64, 60)
    s.inst('bass', BASS, 96, 64, 20)
    s.inst('timp', TIMPANI, 86, 64, 50)
    s.inst('xyl', XYLO, 62, 84, 45)
    s.inst('drum', None, 66, 64, 30)
    A = 'Bm Bm G A Bm Bm Em F#sus'.split()
    B = 'G A Bm D G A Em F#sus'.split()
    bars = ['Bm', 'Bm', 'Bm', 'F#sus'] + A + A + B + A + ['Em', 'Bm']
    n = len(bars)
    ma = ('B3 .5 r .5 D4 .5 r .5 F#4 .5 E4 .5 D4 .5 E4 .5  B3 1 F#3 .5 A3 .5 B3 2 '
          'B3 .5 r .5 D4 .5 r .5 G4 .5 F#4 .5 E4 .5 D4 .5  E4 1.5 C#4 .5 A3 2 '
          'B3 .5 r .5 D4 .5 r .5 F#4 .5 E4 .5 D4 .5 E4 .5  F#4 1 A4 1 F#4 2 '
          'G4 .5 F#4 .5 E4 .5 D4 .5 E4 1 B3 1  C#4 1 B3 1 F#3 2')
    mb = ('D5 1.5 B4 .5 G4 1 B4 1  C#5 1.5 A4 .5 E4 1 A4 1  D5 1 F#5 1 E5 .5 D5 .5 B4 1  A4 1 D5 1 F#5 2 '
          'G5 1.5 F#5 .5 D5 1 B4 1  E5 1.5 C#5 .5 A4 2  G4 1 B4 1 E5 1 G5 1  F#5 3 r 1')
    for i, name in enumerate(bars):
        c, t = chord(name), i * 4
        r = low(c[0])
        if i == n - 1:
            for p in c:
                s.note('ost', t, 0.4, p + 12, 92)
                s.note('str', t, 0.5, p + 12, 80)
            s.note('timp', t, 1, 'B2', 88)
            s.note('bass', t, 1, r, 92)
            break
        for k, p in enumerate([c[0], c[1], c[2], c[1], c[0], c[2], c[1], c[2]]):
            s.note('ost', t + k * 0.5, 0.3, p + (12 if c[0] < 45 else 0), 86 if k % 4 == 0 else 62)
        if i >= 4:
            s.note('bass', t, 0.8, r, 90)
            s.note('bass', t + 1.5, 0.4, r, 70)
            s.note('bass', t + 2, 0.8, r, 82)
            s.note('drum', t, 0.1, KICK, 80)
            s.note('drum', t + 2, 0.1, KICK, 66)
            for b in (0.5, 1.5, 2.5, 3.5):
                s.note('drum', t + b, 0.1, WOOD, 40)
        if i >= 12:
            s.note('drum', t + 1, 0.1, SNARE, 40)
            s.note('drum', t + 3, 0.1, SNARE, 46)
            for p in c[1:]:
                s.note('str', t, 3.9, p + 12, 52 if i < 20 else 64)
        if i % 4 == 3:
            for k in range(4):
                s.note('timp', t + 3 + k * 0.25, 0.25, 'F#2', 50 + k * 10)
        if i % 8 == 4:
            s.note('timp', t, 1.5, 'B2', 84)
    s.tune('basn', 16, ma, 84, legato=0.75)
    s.tune('basn', 48, ma, 84, legato=0.75)
    s.tune('xyl', 48, 'r 3 F#5 .5 B5 .5 r 4 r 3 G5 .5 B5 .5 r 4 r 3 F#5 .5 B5 .5 r 4 r 3 E5 .5 B5 .5 r 4', 64)
    s.tune('clar', 80, mb, 86)
    s.tune('basn', 112, ma, 84, legato=0.75)
    s.tune('clar', 112, ma, 78, 12, legato=0.75)
    s.tune('basn', 144, 'G3 .5 F#3 .5 E3 .5 D3 .5 E3 1 F#3 1 B2 1', 88, legato=0.7)
    return s


# ── 효과음 ── (bpm 60: 1박 = 1초)
def sfx_flip():  # 라이벌 돌이 내 돌로
    s = Song(60)
    s.inst('m', MARIMBA, 120, reverb=20)
    s.inst('h', HARP, 100, reverb=30)
    for k, p in enumerate(('A4', 'D5', 'F#5', 'A5')):
        s.note('m', k * 0.055, 0.2, p, 90 + k * 8)
        s.note('h', k * 0.055, 0.4, p, 84)
    return s


def sfx_guard():  # 라이벌 줄을 막음
    s = Song(60)
    s.inst('m', MARIMBA, 120, reverb=15)
    s.inst('d', None, 110, reverb=15)
    s.note('d', 0, 0.1, 77, 110)
    s.note('m', 0, 0.2, 'D3', 118)
    s.note('m', 0.07, 0.3, 'A3', 112)
    return s


def sfx_moss():  # 이끼가 번짐
    s = Song(60)
    s.inst('k', KALIMBA, 115, reverb=35)
    for k, p in enumerate(('A3', 'G3', 'D3')):
        s.note('k', k * 0.09, 0.3, p, 100)
    return s


def sfx_tide():  # 물살
    s = Song(60)
    s.inst('h', HARP, 115, reverb=60)
    for k, p in enumerate('D4 E4 F#4 A4 B4 D5 E5 F#5 E5 D5 B4 A4'.split()):
        s.note('h', k * 0.045, 0.5, p, 62 + min(k, 11 - k) * 9)
    return s


def sfx_melt():  # 얼음이 녹음
    s = Song(60)
    s.inst('c', CELESTA, 118, reverb=60)
    for k, p in enumerate(('D6', 'A5', 'F#5', 'D5')):
        s.note('c', (0, 0.07, 0.17, 0.31)[k], 0.4, p, 100 - k * 8)
    return s


def sfx_raid():  # 내 돌을 빼앗김
    s = Song(60)
    s.inst('p', PIZZ, 120, reverb=30)
    s.inst('t', TIMPANI, 105, reverb=30)
    s.note('t', 0, 0.5, 'D2', 100)
    for k, p in enumerate(('D4', 'C#4', 'B3', 'F#3')):
        s.note('p', k * 0.075, 0.3, p, 112)
    return s


def sfx_start():  # 스테이지 시작
    s = Song(60)
    s.inst('m', MARIMBA, 115, 54, 35)
    s.inst('g', GLOCK, 80, 74, 50)
    s.inst('p', PIZZ, 110, 64, 35)
    for at, p in ((0, 'A4'), (0.11, 'D5'), (0.22, 'F#5'), (0.38, 'A5')):
        s.note('m', at, 0.3, p, 104)
        s.note('p', at, 0.3, pitch(p) - 12, 92)
    s.note('g', 0.38, 0.6, 'A5', 84)
    return s


def sfx_boss_in():  # 보스 스테이지 시작
    s = Song(60)
    s.inst('t', TIMPANI, 120, 64, 45)
    s.inst('b', BRASS, 92, 64, 50)
    s.inst('p', PIZZ, 110, 64, 40)
    for k in range(5):
        s.note('t', k * 0.075, 0.1, 'B2', 60 + k * 10)
    for p in ('B2', 'F#3', 'B3', 'D4'):
        s.note('b', 0.42, 0.55, p, 104)
        s.note('p', 0.42, 0.3, p, 110)
    s.note('t', 0.42, 0.8, 'B2', 120)
    return s


def sfx_rankup():  # 급수 상승
    s = Song(60)
    s.inst('b', BRASS, 100, 64, 50)
    s.inst('g', GLOCK, 88, 74, 60)
    s.inst('t', TIMPANI, 96, 64, 45)
    for at, d, ps in ((0, 0.12, 'A3 D4 F#4'), (0.15, 0.12, 'A3 D4 F#4'), (0.3, 0.12, 'A3 D4 F#4'),
                      (0.45, 0.28, 'B3 D4 G4'), (0.78, 0.9, 'A3 D4 F#4 A4')):
        for p in ps.split():
            s.note('b', at, d, p, 98)
    for k, p in enumerate('D5 F#5 A5 D6'.split()):
        s.note('g', 0.78 + k * 0.08, 0.8, p, 92)
    s.note('t', 0.78, 0.8, 'D3', 104)
    return s


def sfx_unlock():  # 새 돌 해금
    s = Song(60)
    s.inst('c', CELESTA, 112, 64, 60)
    s.inst('h', HARP, 100, 64, 50)
    for k, p in enumerate('D5 E5 F#5 A5 D6'.split()):
        s.note('c', k * 0.08, 0.6, p, 92 + k * 4)
        s.note('h', k * 0.08, 0.6, pitch(p) - 12, 80)
    return s


def sfx_deny():  # 아직 안 됨
    s = Song(60)
    s.inst('m', MARIMBA, 115, reverb=10)
    s.note('m', 0, 0.12, 'D3', 104)
    s.note('m', 0.1, 0.15, 'D3', 92)
    return s


SONGS = {'home': home, 'game': game, 'boss': boss}
# 효과음이 잘 들리게 음악은 작게 담는다 (iOS 웹은 앱에서 음량을 못 줄인다).
QUIET = {'home': 8, 'game': 10, 'boss': 9}
SFX = {k[4:]: f for k, f in list(globals().items()) if k.startswith('sfx_')}


def render(song, tmp):
    mid, wav = os.path.join(tmp, 'a.mid'), os.path.join(tmp, 'a.wav')
    song.save(mid)
    subprocess.run(['fluidsynth', '-ni', '-q', '-g', '0.6', '-r', str(RATE), '-F', wav, SF2, mid],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    with wave.open(wav) as w:
        return np.frombuffer(w.readframes(-1), '<i2').reshape(-1, 2).astype(float) / 32768


def write(x, path):
    with wave.open(path, 'wb') as w:
        w.setnchannels(1 if x.ndim == 1 else x.shape[1])
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes())


def cut(x, floor):
    """앞뒤의 빈 소리를 자르고 끝을 부드럽게 줄인다."""
    loud = np.where(np.abs(x).max(axis=1) > floor)[0]
    x = x[loud[0]:loud[-1] + 1].copy()
    n = min(len(x) // 4, int(RATE * 0.12))
    x[-n:] *= np.linspace(1, 0, n)[:, None]
    return x


def main(names):
    with tempfile.TemporaryDirectory() as tmp:
        for name, f in SONGS.items():
            if names and name not in names:
                continue
            x = cut(render(f(), tmp), 0.002)
            wav = os.path.join(tmp, 'b.wav')
            write(x * 0.8 / np.abs(x).max(), wav)
            out = os.path.join(ROOT, 'assets', 'music', name + '.mp3')
            subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', wav, '-af', f'loudnorm=I=-18:TP=-2:LRA=9,volume=-{QUIET[name]}dB',
                            '-ar', str(RATE), '-c:a', 'libmp3lame', '-b:a', '112k', '-map_metadata', '-1', out], check=True)
            print(name, f'{len(x) / RATE:.1f}s', os.path.getsize(out) // 1024, 'KB')
        for name, f in SFX.items():
            if names and name not in names:
                continue
            x = cut(render(f(), tmp), 0.01).mean(axis=1)
            x *= 10 ** (-4 / 20) / np.abs(x).max()
            out = os.path.join(ROOT, 'assets', 'sfx', name + '.wav')
            write(x, out)
            print(name, f'{len(x) / RATE:.2f}s', os.path.getsize(out) // 1024, 'KB')


if __name__ == '__main__':
    main(sys.argv[1:])
