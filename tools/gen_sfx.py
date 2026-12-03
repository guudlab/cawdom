#!/usr/bin/env python3
"""Oyunun ses efektlerini üretir (geçici, el yapımı olmayan asset).

Bütün sesler burada, sinüs dalgaları ve süzülmüş gürültüden sentezlenir; hiçbir
kayıt ya da başka oyunun sesi kullanılmaz. Çıktılar game/assets/audio/sfx/
altına 32 kHz, tek kanal, 16 bit WAV olarak yazılır. Sonuç her çalıştırmada
aynıdır (sabit tohum).

PLACEHOLDER: Gerçek ses paketi geldiğinde dosyalar aynı adlarla değiştirilir;
oyun kodu (game/core/sfx_catalog.gd) adlara bağlıdır, içeriğe değil.

Gereken: numpy.
Kullanım: python3 tools/gen_sfx.py
"""
from pathlib import Path
import wave

import numpy as np

OUT = Path(__file__).resolve().parent.parent / "game/assets/audio/sfx"
RATE = 32000
PEAK = 0.89
SEED = 20261203


def seconds(duration):
    return np.arange(int(round(duration * RATE))) / RATE


# Telefon hoparlörü yaklaşık 300 Hz'in altını duyurmaz; bu yüzden vuruş gibi
# "tok" seslerin bile enerjisi 300-3500 Hz bandında tutulur.


def sweep(duration, start_hz, end_hz, curve=1.0):
    """Frekansı başlangıçtan bitişe kayan sinüs. curve > 1 ise kayma başta hızlıdır."""
    t = seconds(duration)
    progress = (t / max(duration, 1e-9)) ** (1.0 / curve)
    freq = start_hz + (end_hz - start_hz) * progress
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE)


def decay(duration, tau, attack=0.002):
    """Hızlı yükselip üstel sönen zarf."""
    t = seconds(duration)
    return np.minimum(t / attack, 1.0) * np.exp(-t / tau)


def hump(duration, attack, release_power=2.0):
    """Yükselip yumuşakça inen zarf (savurma sesleri için)."""
    t = seconds(duration)
    rise = np.minimum(t / attack, 1.0)
    fall = np.clip(1.0 - (t - attack) / max(duration - attack, 1e-9), 0.0, 1.0) ** release_power
    return rise * np.where(t < attack, 1.0, fall)


def noise(duration, rng, low_hz, high_hz):
    """Verilen bandın dışı kesilmiş beyaz gürültü."""
    count = int(round(duration * RATE))
    spectrum = np.fft.rfft(rng.standard_normal(count))
    freqs = np.fft.rfftfreq(count, 1.0 / RATE)
    # Kenarlar yumuşak olsun diye bant sınırlarında kademeli geçiş.
    gain = np.clip((freqs - low_hz * 0.7) / (low_hz * 0.3 + 1.0), 0.0, 1.0)
    gain *= np.clip((high_hz * 1.3 - freqs) / (high_hz * 0.3 + 1.0), 0.0, 1.0)
    out = np.fft.irfft(spectrum * gain, count)
    return out / (np.max(np.abs(out)) + 1e-9)


def swept_noise(duration, rng, start_hz, peak_hz, end_hz, width=0.6):
    """Merkez frekansı kayan gürültü (hava sesi). Kısa parçalar üst üste bindirilir."""
    count = int(round(duration * RATE))
    out = np.zeros(count)
    frame = int(0.024 * RATE)
    hop = frame // 4
    window = np.hanning(frame)
    for start in range(0, count - frame, hop):
        x = start / max(count - frame, 1)
        center = start_hz + (peak_hz - start_hz) * (x / 0.4) if x < 0.4 \
            else peak_hz + (end_hz - peak_hz) * ((x - 0.4) / 0.6)
        chunk = noise(frame / RATE, rng, center * (1.0 - width / 2), center * (1.0 + width / 2))
        out[start:start + frame] += chunk[:frame] * window
    return out / (np.max(np.abs(out)) + 1e-9)


def note(freq, duration, tau, partials=((1.0, 1.0), (2.0, 0.35), (3.0, 0.12))):
    """Tokmakla vurulan tahta/çan benzeri nota: üst sesler daha çabuk söner."""
    t = seconds(duration)
    out = np.zeros_like(t)
    for ratio, level in partials:
        out += level * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-t / (tau / ratio))
    return out * np.minimum(t / 0.002, 1.0)


def place(parts, duration):
    """(başlangıç saniyesi, dalga, seviye) parçalarını tek dalgada toplar."""
    out = np.zeros(int(round(duration * RATE)))
    for start, samples, level in parts:
        begin = int(round(start * RATE))
        end = min(len(out), begin + len(samples))
        out[begin:end] += samples[:end - begin] * level
    return out


def finish(samples, fade_out=0.008):
    """Tepe seviyesini ayarlar, başa ve sona tıklamayı önleyen kısa geçiş koyar."""
    samples = samples - np.mean(samples)
    samples = samples / (np.max(np.abs(samples)) + 1e-9) * PEAK
    fade_in = int(0.001 * RATE)
    fade = int(fade_out * RATE)
    samples[:fade_in] *= np.linspace(0.0, 1.0, fade_in)
    samples[-fade:] *= np.linspace(1.0, 0.0, fade)
    return samples


# --- Arayüz ---

def ui_tap(_rng):
    return sweep(0.07, 560, 330, 2.0) * decay(0.07, 0.016)


def ui_confirm(_rng):
    return place([
        (0.00, note(659.3, 0.16, 0.05), 0.8),
        (0.07, note(987.8, 0.24, 0.08), 1.0),
    ], 0.31)


def ui_open(rng):
    return place([
        (0.00, sweep(0.14, 300, 640, 1.6) * decay(0.14, 0.05, 0.01), 1.0),
        (0.00, swept_noise(0.14, rng, 900, 2600, 1800) * hump(0.14, 0.05), 0.12),
    ], 0.16)


def ui_close(_rng):
    return sweep(0.12, 560, 270, 1.6) * decay(0.12, 0.04, 0.006)


def ui_toggle(_rng):
    return note(880.0, 0.08, 0.012, ((1.0, 1.0), (1.5, 0.4)))


# --- Dövüş ---

def swing(rng):
    return swept_noise(0.19, rng, 500, 2600, 900) * hump(0.19, 0.045)


def skill(rng):
    return place([
        (0.00, swept_noise(0.46, rng, 400, 3200, 700) * hump(0.46, 0.12), 1.0),
        (0.10, swept_noise(0.30, rng, 900, 4200, 1500) * hump(0.30, 0.08), 0.5),
        (0.00, sweep(0.40, 380, 190, 1.4) * hump(0.40, 0.05), 0.4),
    ], 0.48)


def dodge(rng):
    return swept_noise(0.17, rng, 1400, 4200, 2200, 0.8) * hump(0.17, 0.03, 1.5)


def hit(rng):
    return place([
        (0.00, np.tanh(sweep(0.13, 560, 260, 1.4) * 1.8) * decay(0.13, 0.035), 1.0),
        (0.00, noise(0.05, rng, 600, 4000) * decay(0.05, 0.012), 0.8),
    ], 0.14)


def hit_strong(rng):
    return place([
        (0.00, np.tanh(sweep(0.24, 460, 170, 1.4) * 2.0) * decay(0.24, 0.07), 1.0),
        (0.00, noise(0.09, rng, 500, 4500) * decay(0.09, 0.022), 0.8),
        (0.01, note(1174.7, 0.16, 0.04, ((1.0, 1.0), (2.4, 0.3))), 0.22),
    ], 0.26)


def enemy_die(rng):
    return place([
        (0.00, sweep(0.22, 520, 110, 1.8) * decay(0.22, 0.07), 1.0),
        (0.02, swept_noise(0.26, rng, 2400, 1500, 500) * hump(0.26, 0.03), 0.4),
    ], 0.30)


def hurt(rng):
    body = sweep(0.17, 400, 230, 1.3)
    # Hafif kare dalga tadı: sesi "acı" yapan tek harmonikler.
    body = np.tanh(body * 2.2)
    return place([
        (0.00, body * decay(0.17, 0.05), 1.0),
        (0.00, noise(0.04, rng, 600, 2600) * decay(0.04, 0.01), 0.35),
    ], 0.18)


def down(_rng):
    return place([
        (0.00, note(440.0, 0.30, 0.12), 1.0),
        (0.14, note(329.6, 0.34, 0.14), 0.95),
        (0.30, note(220.0, 0.36, 0.18), 0.9),
    ], 0.68)


def revive(_rng):
    return place([
        (0.00, note(523.3, 0.22, 0.09), 0.8),
        (0.08, note(659.3, 0.22, 0.09), 0.85),
        (0.16, note(784.0, 0.24, 0.10), 0.9),
        (0.24, note(1046.5, 0.38, 0.16), 1.0),
    ], 0.64)


# --- Av durumu ---

def brass(freq, duration, attack=0.05):
    """Boru benzeri ton: yumuşak yükselen, harmonikleri zengin."""
    t = seconds(duration)
    out = np.zeros_like(t)
    for k in range(1, 9):
        out += np.sin(2 * np.pi * freq * k * t) / k
    return np.tanh(out * 0.9) * hump(duration, attack, 1.2)


def wave_start(rng):
    return place([
        (0.00, np.tanh(sweep(0.20, 320, 140, 1.4) * 1.8) * decay(0.20, 0.07), 0.9),
        (0.00, noise(0.05, rng, 300, 1800) * decay(0.05, 0.015), 0.4),
        (0.03, brass(329.6, 0.62), 0.5),
        (0.03, brass(493.9, 0.62), 0.4),
    ], 0.70)


def boss_warning(_rng):
    def pulse(freq):
        t = seconds(0.42)
        tremolo = 0.75 + 0.25 * np.sin(2 * np.pi * 9.0 * t)
        return brass(freq, 0.42, 0.04) * tremolo
    return place([
        (0.00, pulse(220.0), 1.0),
        (0.00, pulse(311.1), 0.6),
        (0.50, pulse(207.7), 1.0),
        (0.50, pulse(293.7), 0.6),
    ], 1.00)


def victory(_rng):
    return place([
        (0.00, note(523.3, 0.18, 0.07), 0.8),
        (0.11, note(659.3, 0.18, 0.07), 0.8),
        (0.22, note(784.0, 0.18, 0.07), 0.85),
        (0.33, note(1046.5, 0.80, 0.30), 1.0),
        (0.33, note(784.0, 0.80, 0.30), 0.55),
        (0.33, note(659.3, 0.80, 0.30), 0.45),
    ], 1.20)


def defeat(_rng):
    return place([
        (0.00, note(659.3, 0.36, 0.16), 0.9),
        (0.22, note(587.3, 0.36, 0.16), 0.9),
        (0.44, note(523.3, 0.40, 0.18), 0.95),
        (0.68, note(440.0, 0.50, 0.24), 1.0),
        (0.68, note(523.3, 0.50, 0.24), 0.45),
    ], 1.20)


def coin(_rng):
    bell = ((1.0, 1.0), (2.76, 0.3), (5.4, 0.1))
    return place([
        (0.00, note(1318.5, 0.14, 0.05, bell), 0.8),
        (0.07, note(1975.5, 0.30, 0.10, bell), 1.0),
    ], 0.38)


SOUNDS = {
    "ui_tap": ui_tap,
    "ui_confirm": ui_confirm,
    "ui_open": ui_open,
    "ui_close": ui_close,
    "ui_toggle": ui_toggle,
    "swing": swing,
    "skill": skill,
    "dodge": dodge,
    "hit": hit,
    "hit_strong": hit_strong,
    "enemy_die": enemy_die,
    "hurt": hurt,
    "down": down,
    "revive": revive,
    "wave_start": wave_start,
    "boss_warning": boss_warning,
    "victory": victory,
    "defeat": defeat,
    "coin": coin,
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for index, (name, build) in enumerate(SOUNDS.items()):
        # Her sesin kendi tohumu var; birini değiştirmek diğerlerini etkilemez.
        samples = finish(build(np.random.default_rng(SEED + index)))
        data = np.round(samples * 32767.0).astype("<i2")
        with wave.open(str(OUT / f"{name}.wav"), "wb") as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(RATE)
            out.writeframes(data.tobytes())
        print(f"{name}.wav  {len(data) / RATE:.2f} sn")


if __name__ == "__main__":
    main()
