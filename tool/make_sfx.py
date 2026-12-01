"""효과음 합성기. 외부 음원 없이 사인파·노이즈로 직접 만든다.

    python3 tool/make_sfx.py      # assets/sfx/*.wav 다시 생성

플랫한 디자인에 맞춰 짧고 둥근 소리(마림바·벨 계열)를 쓴다.
줄 소리(line_0..11)는 펜타토닉으로 한 단계씩 올라가서, 정산 콤보가 이어질수록 음이 높아진다.
"""

import math
import os
import random
import struct
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sfx')
rng = random.Random(7)


def silence(sec):
    return [0.0] * int(SR * sec)


def env(i, n, attack=0.004, decay=None):
    """빠른 어택 + 지수 감쇠."""
    t = i / SR
    a = min(1.0, t / attack) if attack > 0 else 1.0
    d = math.exp(-t / decay) if decay else max(0.0, 1 - i / n)
    return a * d


def tone(freq, sec, decay=0.15, harm=((1, 1.0),), attack=0.004, glide=0.0):
    """배음이 있는 감쇠 음. glide = 끝 주파수 비율 변화 (음수면 내려감)."""
    n = int(SR * sec)
    out = []
    ph = [0.0] * len(harm)
    for i in range(n):
        f = freq * (1 + glide * i / n)
        e = env(i, n, attack, decay)
        s = 0.0
        for k, (mul, amp) in enumerate(harm):
            ph[k] += 2 * math.pi * f * mul / SR
            s += amp * math.sin(ph[k])
        out.append(s * e)
    return out


def noise(sec, decay=0.05, lp=0.5):
    """간단한 저역 통과 노이즈 (lp: 0..1, 클수록 거침)."""
    n = int(SR * sec)
    out, y = [], 0.0
    for i in range(n):
        y += lp * (rng.uniform(-1, 1) - y)
        out.append(y * env(i, n, 0.001, decay))
    return out


def hp_noise(sec, decay=0.08):
    """고역 노이즈 (유리 깨짐·반짝임)."""
    n = int(SR * sec)
    out, prev = [], 0.0
    for i in range(n):
        x = rng.uniform(-1, 1)
        out.append((x - prev) * 0.5 * env(i, n, 0.001, decay))
        prev = x
    return out


def mix(*parts, at=None):
    """parts를 at(초) 위치에 겹쳐 더한다."""
    at = at or [0.0] * len(parts)
    n = max(int(a * SR) + len(p) for p, a in zip(parts, at))
    out = [0.0] * n
    for p, a in zip(parts, at):
        o = int(a * SR)
        for i, v in enumerate(p):
            out[o + i] += v
    return out


def gain(x, g):
    return [v * g for v in x]


def save(name, x, peak=0.85):
    m = max(1e-9, max(abs(v) for v in x))
    x = [v / m * peak for v in x]
    # 끝 20ms 페이드아웃 (딸깍 방지)
    f = int(SR * 0.02)
    for i in range(min(f, len(x))):
        x[-1 - i] *= i / f
    path = os.path.join(OUT, f'{name}.wav')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(v * 32767)) for v in x))


MARIMBA = ((1, 1.0), (4.0, 0.25), (10.0, 0.05))
BELL = ((1, 1.0), (2.0, 0.4), (3.0, 0.2), (4.2, 0.12))


def note(semi):
    """C5 기준 반음 → 주파수."""
    return 523.25 * 2 ** (semi / 12)


def main():
    os.makedirs(OUT, exist_ok=True)

    # 버튼
    save('tap', tone(1100, 0.05, 0.012), 0.5)
    # 내 돌 놓기: 나무 '톡'
    save('place', mix(tone(560, 0.12, 0.03, MARIMBA), gain(noise(0.02, 0.004, 0.9), 0.4)), 0.7)
    # 라이벌 돌: 낮은 '톡'
    save('rival', mix(tone(330, 0.12, 0.03, MARIMBA), gain(noise(0.02, 0.004, 0.6), 0.3)), 0.55)

    # 줄 소리: C 메이저 펜타토닉으로 12단계
    penta = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26]
    for k, s in enumerate(penta):
        f = note(s - 5)
        x = mix(tone(f, 0.4, 0.12, MARIMBA), gain(tone(f * 2, 0.3, 0.07, BELL), 0.25))
        save(f'line_{k}', x, 0.75)

    # 계산 칩: 파랑 '뽁', 빨강 배율 '쿵'
    save('chip', tone(1320, 0.07, 0.02, ((1, 1.0), (2, 0.3))), 0.55)
    save('mult', mix(tone(180, 0.18, 0.06, ((1, 1), (2, .5)), glide=-0.3),
                     tone(990, 0.06, 0.015), gain(noise(0.03, 0.006, 0.8), 0.5)), 0.85)

    # 큰 줄 착지: 낮은 쿵 + 반짝
    save('big', mix(tone(110, 0.45, 0.14, ((1, 1), (2, .4)), glide=-0.4),
                    gain(noise(0.12, 0.03, 0.4), 0.6),
                    gain(tone(note(12), 0.5, 0.18, BELL), 0.35), at=[0, 0, 0.02]), 0.9)
    # 40점+ : 아르페지오 + 반짝임
    arp = [tone(note(s), 0.7, 0.25, BELL) for s in (0, 4, 7, 12, 16)]
    save('epic', mix(tone(80, 0.6, 0.2, ((1, 1), (2, .5)), glide=-0.3),
                     *[gain(a, 0.5) for a in arp], gain(hp_noise(0.9, 0.3), 0.25),
                     at=[0, 0.0, 0.06, 0.12, 0.18, 0.24, 0.05]), 0.9)

    # 라이벌 줄 차감: 내려가는 '부웅'
    save('minus', tone(300, 0.3, 0.12, ((1, 1), (2, .5), (3, .3)), glide=-0.45), 0.6)
    # 유물 보너스: 동전 두 번
    coin = tone(note(19), 0.25, 0.08, BELL)
    save('bonus', mix(coin, tone(note(24), 0.35, 0.1, BELL), at=[0, 0.08]), 0.7)

    # 목표 돌파: 유리 깨짐 + 팡파레
    fan = [tone(note(s), 0.9, 0.35, BELL) for s in (0, 4, 7, 12)]
    save('goal', mix(gain(hp_noise(0.5, 0.12), 0.9), *[gain(f, 0.45) for f in fan],
                     at=[0, 0.1, 0.18, 0.26, 0.34]), 0.9)

    # 별 도장: 쿵 + 벨 (별마다 음 올라감)
    for k, s in enumerate((7, 12, 19)):
        save(f'star_{k}', mix(tone(140, 0.2, 0.05, ((1, 1), (2, .4))),
                              gain(noise(0.04, 0.01, 0.7), 0.5),
                              gain(tone(note(s), 0.6, 0.2, BELL), 0.6), at=[0, 0, 0.02]), 0.85)
    # 실패: 내려가는 두 음
    save('fail', mix(tone(note(-5), 0.35, 0.15, MARIMBA), tone(note(-9), 0.6, 0.25, MARIMBA),
                     at=[0, 0.22]), 0.7)
    # 유물 등장 / 선택
    sweep = [gain(tone(note(s), 0.35, 0.12, BELL), 0.5) for s in (0, 7, 12, 19)]
    save('relic', mix(*sweep, gain(hp_noise(0.5, 0.15), 0.15), at=[0, 0.05, 0.1, 0.15, 0]), 0.7)
    save('pick', mix(*[gain(tone(note(s), 0.6, 0.22, BELL), 0.5) for s in (12, 16, 19)]), 0.75)
    # 리롤: 쉭
    save('reroll', mix(gain(noise(0.22, 0.08, 0.3), 0.9), gain(tone(700, 0.18, 0.06, glide=0.6), 0.3)), 0.55)
    # 폭탄
    save('bomb', mix(tone(70, 0.4, 0.12, ((1, 1), (2, .5)), glide=-0.4), gain(noise(0.3, 0.08, 0.5), 0.9)), 0.9)


if __name__ == '__main__':
    main()
