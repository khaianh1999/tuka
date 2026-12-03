# Tổng hợp 2 bản nhạc nền GỐC cho TuKA bằng code.
# Không dùng bất kỳ mẫu âm thanh / bản ghi / giai điệu nào của người khác:
# mọi nốt nhạc được viết tay trong file này và mọi tiếng đàn được tạo bằng
# công thức toán học (cộng hoạ âm), nên TuKA sở hữu toàn bộ, không cần giấy phép.
#
#   xuan-sum-vay.wav  : đàn tranh (ngũ cung Sol) + sáo + pad, 88 BPM, 45 s
#   am-ap-dau-nam.wav : piano + dây nhẹ, 72 BPM, 50 s
#
# Chạy lại (cần numpy, scipy và ffmpeg):
#   python tool/music/synth_music.py <thư-mục-ra>
#   ffmpeg -i <ra>/xuan-sum-vay.wav -af loudnorm=I=-16:TP=-1.5:LRA=11 #          -c:a aac -b:a 160k -movflags +faststart firebase/seed/storage/music/xuan-sum-vay.m4a
#   (tương tự cho am-ap-dau-nam)
# Kết quả có tính tất định (seed cố định) nên chạy lại ra đúng bản cũ.
import sys, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(2027)


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


class Mix:
    def __init__(self, seconds):
        self.buf = np.zeros((2, int(seconds * SR) + SR * 4))

    def add(self, sig, t, gain=1.0, pan=0.0):
        i = int(t * SR)
        n = min(len(sig), self.buf.shape[1] - i)
        if n <= 0:
            return
        l = np.cos((pan + 1) * np.pi / 4)
        r = np.sin((pan + 1) * np.pi / 4)
        self.buf[0, i:i + n] += sig[:n] * gain * l
        self.buf[1, i:i + n] += sig[:n] * gain * r


def env_adsr(n, a, r, sustain_len):
    e = np.ones(n)
    na = max(1, int(a * SR))
    e[:na] = np.linspace(0, 1, na) ** 1.5
    ns = int(sustain_len * SR)
    nr = max(1, int(r * SR))
    if ns < n:
        tail = np.exp(-np.arange(n - ns) / nr * 4)
        e[ns:] *= tail
    return e


def lowpass(x, cutoff):
    # một cực, đủ mượt cho tiếng thở / pad
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    # vector hoá bằng lfilter thủ công theo khối
    try:
        from scipy.signal import lfilter  # noqa
        return lfilter([1 - a], [1, -a], x)
    except Exception:
        for i, v in enumerate(x):
            acc = (1 - a) * v + a * acc
            y[i] = acc
        return y


# ---------------------------------------------------------------- nhạc cụ
def tranh(m, vel=1.0, dur=2.6, bend=False):
    """Đàn tranh: dây gảy, hoạ âm tắt nhanh dần, có 'rung' (vibrato) cuối nốt."""
    f = hz(m)
    n = int(dur * SR)
    t = np.arange(n) / SR
    vib = np.where(t > 0.35, 0.006 * np.sin(2 * np.pi * 5.2 * (t - 0.35)) * np.minimum(1, (t - 0.35) * 2), 0)
    if bend:  # nhấn: trượt lên nửa cung rồi về
        vib += 0.03 * np.exp(-((t - 0.25) / 0.12) ** 2)
    phase = 2 * np.pi * f * np.cumsum(1 + vib) / SR
    sig = np.zeros(n)
    p = 0.18  # điểm gảy
    for k in range(1, 14):
        if f * k > 12000:
            break
        a = abs(np.sin(np.pi * k * p)) / k ** 1.05
        decay = (1.1 + 0.55 * (k - 1)) * (f / 300) ** 0.35
        inh = np.sqrt(1 + 0.00015 * k * k)
        sig += a * np.sin(k * inh * phase) * np.exp(-decay * t)
    click = rng.standard_normal(n) * np.exp(-t * 300) * 0.25
    sig = sig + click
    att = np.minimum(1, t / 0.003)
    tail = np.minimum(1, (dur - t) / 0.25)  # tắt dần 0.25 s cuối, tránh tiếng 'tách'
    return sig * att * tail * vel * 0.32


def flute(m, dur, vel=1.0):
    f = hz(m)
    n = int((dur + 0.25) * SR)
    t = np.arange(n) / SR
    vib_depth = np.clip((t - 0.25) * 1.5, 0, 1) * 0.0045
    vib = vib_depth * np.sin(2 * np.pi * 5.0 * t)
    phase = 2 * np.pi * f * np.cumsum(1 + vib) / SR
    sig = np.sin(phase) + 0.22 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase) + 0.03 * np.sin(4 * phase)
    breath = lowpass(rng.standard_normal(n), 2500) * 0.18
    breath *= (0.5 + 0.5 * np.exp(-t * 6))
    e = env_adsr(n, 0.07, 0.18, dur)
    swell = 0.85 + 0.15 * np.minimum(1, t / max(dur, 0.2))
    return (sig * 0.9 + breath) * e * swell * vel * 0.22


def pad(ms, dur, vel=1.0):
    n = int((dur + 1.2) * SR)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for m in ms:
        f = hz(m)
        for det in (-0.004, 0.0, 0.0045):
            ph = 2 * np.pi * f * (1 + det) * t + rng.uniform(0, 6.28)
            for k in range(1, 7):
                sig += np.sin(k * ph) / (k ** 1.6)
    sig = lowpass(sig, 1400)
    e = env_adsr(n, 0.9, 1.0, dur)
    return sig * e * vel * 0.018


def soft_bass(m, dur, vel=1.0):
    f = hz(m)
    n = int((dur + 0.4) * SR)
    t = np.arange(n) / SR
    sig = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(4 * np.pi * f * t)
    e = env_adsr(n, 0.01, 0.3, dur) * np.exp(-t * 0.9)
    return sig * e * vel * 0.28


def piano(m, dur, vel=1.0):
    f = hz(m)
    n = int((dur + 1.6) * SR)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    bright = 0.6 + 0.4 * vel
    for det in (-0.0005, 0.0005):
        for k in range(1, 16):
            fk = f * k * np.sqrt(1 + 0.00035 * k * k) * (1 + det)
            if fk > 14000:
                break
            a = (1 / k ** (1.7 - 0.5 * bright)) * (1 if k == 1 else 0.9)
            tau1 = 0.35 / (1 + 0.25 * k) * (440 / f) ** 0.3
            tau2 = 3.2 / (1 + 0.15 * k) * (440 / f) ** 0.45
            envk = 0.55 * np.exp(-t / tau1) + 0.45 * np.exp(-t / tau2)
            sig += a * np.sin(2 * np.pi * fk * t + rng.uniform(0, 6.28)) * envk
    hammer = lowpass(rng.standard_normal(n), 3000) * np.exp(-t * 180) * 0.15
    sig = sig * 0.5 + hammer
    att = np.minimum(1, t / 0.002)
    ns = int(dur * SR)
    rel = np.ones(n)
    if ns < n:
        rel[ns:] = np.exp(-np.arange(n - ns) / (0.18 * SR) * 3)
    return sig * att * rel * vel * 0.2


# ---------------------------------------------------------------- hiệu ứng
def reverb(stereo, seconds=2.4, wet=0.22):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    out = np.empty_like(stereo)
    L = stereo.shape[1] + n
    size = 1 << int(np.ceil(np.log2(L)))
    for ch in range(2):
        ir = rng.standard_normal(n) * np.exp(-t * 6.9 / seconds)
        ir = lowpass(ir, 5000)
        ir[: int(0.012 * SR)] = 0
        ir /= np.sqrt(np.sum(ir ** 2))
        y = np.fft.irfft(np.fft.rfft(stereo[ch], size) * np.fft.rfft(ir, size), size)[: stereo.shape[1]]
        out[ch] = stereo[ch] * (1 - wet) + y * wet * 1.4
    return out


def write(path, stereo, total):
    x = stereo[:, : int(total * SR)]
    fade = int(2.5 * SR)
    x[:, -fade:] *= np.linspace(1, 0, fade) ** 2
    x[:, : int(0.02 * SR)] *= np.linspace(0, 1, int(0.02 * SR))
    peak = np.max(np.abs(x))
    x = x / peak * 0.89
    pcm = (x.T * 32767).astype(np.int16)
    with wave.open(path, 'wb') as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


# ======================================================= 1. Xuân sum vầy
def xuan_sum_vay(path):
    bpm = 88
    beat = 60 / bpm
    bar = 4 * beat
    total = 45.0
    mix = Mix(total)
    prog = ['G', 'Em', 'C', 'D', 'G', 'Em', 'Am', 'D', 'C', 'G', 'Em', 'D', 'C', 'G', 'D', 'G']
    arp = {
        'G': [55, 62, 67, 71, 74, 71, 67, 62],
        'Em': [52, 59, 64, 67, 71, 67, 64, 59],
        'C': [52, 55, 64, 67, 74, 67, 64, 55],
        'Am': [57, 64, 69, 71, 76, 71, 69, 64],
        'D': [50, 57, 62, 69, 74, 69, 62, 57],
    }
    pads = {'G': [55, 59, 62], 'Em': [52, 55, 59], 'C': [52, 55, 60], 'Am': [57, 60, 64], 'D': [50, 54, 57]}
    roots = {'G': 43, 'Em': 40, 'C': 36, 'Am': 45, 'D': 38}
    penta = [55, 57, 59, 62, 64, 67, 69, 71, 74, 76, 79, 81]

    def gliss(t0, up=True, span=10, step=0.055):
        notes = penta[:span] if up else penta[-span:][::-1]
        for i, m in enumerate(notes):
            mix.add(tranh(m, 0.55 + 0.04 * i, 2.4), t0 + i * step, pan=-0.25)

    gliss(0.0)
    start = 10 * 0.055 + 0.15
    for b, ch in enumerate(prog):
        t0 = start + b * bar
        last = b == len(prog) - 1
        if last:
            for i, m in enumerate([43, 55, 62, 67, 71, 74, 79]):
                mix.add(tranh(m, 0.8, 5.5, bend=(m == 74)), t0 + i * 0.07, pan=-0.2)
            mix.add(soft_bass(43, 4 * beat), t0, 0.9, pan=0)
            mix.add(pad(pads[ch], 3.5 * beat), t0, 0.9, pan=0.1)
            break
        notes = arp[ch]
        for i, m in enumerate(notes):
            vel = 0.85 if i % 4 == 0 else 0.62
            if b < 2 and i > 5:
                vel *= 0.8
            mix.add(tranh(m, vel, 3.0, bend=(i == 4 and b % 4 == 3)), t0 + i * beat / 2 + rng.normal(0, 0.006), pan=-0.3)
        if b >= 2:
            mix.add(pad(pads[ch], bar), t0, 0.8 if b < 4 else 1.0, pan=0.15)
        if b >= 4:
            mix.add(soft_bass(roots[ch], beat * 1.5), t0, 0.9)
            mix.add(soft_bass(roots[ch] + 7, beat), t0 + 2 * beat, 0.6)
        if b in (8, 12):
            gliss(t0 - 0.6, up=True, span=8, step=0.05)

    melody = [
        # (bar, [(midi | None, beats), ...])
        (4, [(74, 1.5), (76, .5), (74, 1), (71, 1)]),
        (5, [(69, 1), (71, .5), (69, .5), (67, 2)]),
        (6, [(69, 1.5), (71, .5), (74, 1), (76, 1)]),
        (7, [(74, 3), (None, 1)]),
        (8, [(76, 1.5), (79, .5), (76, 1), (74, 1)]),
        (9, [(71, 1), (74, 1), (67, 2)]),
        (10, [(69, 1), (71, 1), (74, .5), (76, .5), (74, 1)]),
        (11, [(69, 3), (None, 1)]),
        (12, [(76, 1), (79, 1), (81, 1.5), (79, .5)]),
        (13, [(76, 1), (74, 1), (71, 2)]),
        (14, [(69, 1), (71, .5), (74, .5), (69, 2)]),
        (15, [(67, 4)]),
    ]
    for b, notes in melody:
        t = start + b * bar
        for m, beats in notes:
            d = beats * beat
            if m is not None:
                mix.add(flute(m, d * 0.96 if beats < 3 else d * 0.9, 0.95), t, pan=0.25)
            t += d
    out = reverb(mix.buf, 2.6, 0.26)
    write(path, out, total)


# ======================================================= 2. Ấm áp đầu năm
def am_ap_dau_nam(path):
    bpm = 72
    beat = 60 / bpm
    bar = 4 * beat
    total = 50.0
    mix = Mix(total)
    prog = ['C', 'G/B', 'Am', 'F', 'C', 'G', 'F', 'G', 'Am', 'Em', 'F', 'C', 'Dm', 'G', 'C']
    lh = {
        'C': [48, 55, 60, 64, 67, 64, 60, 55],
        'G/B': [47, 55, 59, 62, 67, 62, 59, 55],
        'Am': [45, 52, 57, 60, 64, 60, 57, 52],
        'F': [41, 48, 53, 57, 60, 57, 53, 48],
        'G': [43, 50, 55, 59, 62, 59, 55, 50],
        'Em': [40, 47, 52, 55, 59, 55, 52, 47],
        'Dm': [38, 45, 50, 53, 57, 53, 50, 45],
    }
    strings = {'C': [60, 64, 67], 'G/B': [59, 62, 67], 'Am': [57, 60, 64], 'F': [57, 60, 65],
               'G': [59, 62, 67], 'Em': [55, 59, 64], 'Dm': [57, 62, 65]}
    start = 0.15
    for b, ch in enumerate(prog):
        t0 = start + b * bar
        if b == len(prog) - 1:
            for i, m in enumerate([36, 48, 55, 60, 64, 67, 72]):
                mix.add(piano(m, 6.0, 0.55 + 0.03 * i), t0 + i * 0.045, pan=-0.1 + 0.04 * i)
            mix.add(pad(strings[ch], 2.5 * beat), t0, 0.7, pan=0.2)
            break
        for i, m in enumerate(lh[ch]):
            vel = 0.55 if i == 0 else 0.38
            hold = bar - i * beat / 2 + 0.15  # giữ pedal tới hết ô nhịp
            mix.add(piano(m, hold, vel), t0 + i * beat / 2 + rng.normal(0, 0.005), pan=-0.2)
        if b >= 4:
            mix.add(pad(strings[ch], bar), t0, 0.55 if b < 8 else 0.75, pan=0.25)

    melody = [
        (2, [(72, 1.5), (71, .5), (72, 1), (76, 1)]),
        (3, [(77, 2), (76, 1), (74, 1)]),
        (4, [(76, 3), (79, 1)]),
        (5, [(79, 1.5), (77, .5), (76, 1), (74, 1)]),
        (6, [(72, 1), (74, 1), (76, 1), (77, 1)]),
        (7, [(74, 4)]),
        (8, [(76, 1.5), (77, .5), (79, 1), (81, 1)]),
        (9, [(79, 2), (76, 2)]),
        (10, [(77, 1), (76, 1), (74, 1), (72, 1)]),
        (11, [(76, 3), (None, 1)]),
        (12, [(77, 1.5), (76, .5), (74, 1), (77, 1)]),
        (13, [(79, 2), (74, 2)]),
    ]
    for b, notes in melody:
        t = start + b * bar
        for m, beats in notes:
            d = beats * beat
            if m is not None:
                v = 0.78 if beats >= 1 else 0.66
                mix.add(piano(m, d + 0.1, v), t + rng.normal(0, 0.004), pan=0.12)
                if b >= 8:  # quãng tám thấp hơn cho dày tiếng ở đoạn cao trào
                    mix.add(piano(m - 12, d + 0.1, v * 0.45), t, pan=0.05)
            t += d
    out = reverb(mix.buf, 2.8, 0.28)
    write(path, out, total)


if __name__ == '__main__':
    outdir = sys.argv[1]
    xuan_sum_vay(f'{outdir}/xuan-sum-vay.wav')
    am_ap_dau_nam(f'{outdir}/am-ap-dau-nam.wav')
    print('ok')
