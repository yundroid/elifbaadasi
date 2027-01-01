#!/usr/bin/env python3
"""Elif-Ba Adası seslendirme üreticisi.

tool/voice/voice_manifest.json içindeki her satır için bir MP3 üretir ve
uygulamanın beklediği yola yazar (assets/audio/...). Uygulama bu dosyaları
otomatik bulur; kod değişikliği gerekmez.

Desteklenen servisler:
  * ElevenLabs   (en doğal, en canlı ses)        ELEVENLABS_API_KEY
  * Google Cloud Text-to-Speech                   GOOGLE_TTS_API_KEY

Sureler bilerek üretilmez: Kur'an tilaveti bir hafızın gerçek kaydı olmalıdır.

Örnekler:
  # Kaç dosya, kaç karakter? (hiçbir istek atılmaz)
  python3 tool/voice/generate_voice.py --provider elevenlabs --dry-run

  # Ses seçmek için hesabınızdaki sesleri listeleyin
  python3 tool/voice/generate_voice.py --provider elevenlabs --list-voices

  # Önce birkaç dosyayla deneyin
  python3 tool/voice/generate_voice.py --provider elevenlabs \\
      --voice-tr <SES_ID> --voice-ar <SES_ID> --limit 5

  # Her rehber karakteri kendi sesiyle (Google Chirp 3 HD)
  python3 tool/voice/generate_voice.py --provider google --guides owl teacherF teacherM cat book rose

  # Hepsini üretin (var olan dosyalar atlanır; yeniden üretmek için --force)
  python3 tool/voice/generate_voice.py --provider elevenlabs \\
      --voice-tr <SES_ID> --voice-ar <SES_ID>

Yalnızca Python standart kütüphanesini kullanır.
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MANIFEST = ROOT / "tool" / "voice" / "voice_manifest.json"
OVERRIDES = ROOT / "tool" / "voice" / "overrides.json"
CATEGORIES = ("guide", "letters", "harakat", "words")

ELEVEN_URL = "https://api.elevenlabs.io"
GOOGLE_URL = "https://texttospeech.googleapis.com"

GOOGLE_LANG = {"tr": "tr-TR", "ar": "ar-XA"}
GOOGLE_DEFAULT_VOICE = {"tr": "tr-TR-Wavenet-A", "ar": "ar-XA-Wavenet-A"}

# --guides: her rehber karakter kendi sesiyle konuşur (Google Chirp 3 HD,
# insan sesine en yakın Google sesleri). Dosyalar
# assets/audio/guide/<rehber>/ altına yazılır; uygulama önce oraya bakar.
GUIDE_VOICES = {
    "owl": "tr-TR-Chirp3-HD-Achird",        # Bilge Baykuş: güler yüzlü, sıcak erkek
    "teacherF": "tr-TR-Chirp3-HD-Sulafat",  # Meryem Öğretmen: sıcak kadın sesi
    "teacherM": "tr-TR-Chirp3-HD-Algieba",  # Yusuf Hoca: yumuşak, olgun erkek
    "cat": "tr-TR-Chirp3-HD-Leda",          # Pamuk Kedi: genç, tatlı
    "book": "tr-TR-Chirp3-HD-Umbriel",      # Kitap Dostu: rahat, samimi erkek
    "rose": "tr-TR-Chirp3-HD-Laomedeia",    # Gül Kız: neşeli, genç kız
}


class ApiError(Exception):
    pass


# ---------------------------------------------------------------------------
# HTTP
# ---------------------------------------------------------------------------


def http(method: str, url: str, *, headers: dict | None = None,
         body: dict | None = None, retries: int = 4) -> bytes:
    data = json.dumps(body).encode("utf-8") if body is not None else None
    hdrs = {"Content-Type": "application/json", **(headers or {})}
    for attempt in range(retries + 1):
        req = urllib.request.Request(url, data=data, headers=hdrs, method=method)
        try:
            with urllib.request.urlopen(req, timeout=60) as resp:
                return resp.read()
        except urllib.error.HTTPError as e:
            detail = e.read().decode("utf-8", "replace")[:500]
            # Hız sınırı ve geçici sunucu hatalarında bekleyip tekrar dene.
            if e.code in (429, 500, 502, 503, 504) and attempt < retries:
                wait = 2 ** (attempt + 1)
                print(f"  ! HTTP {e.code}, {wait} sn sonra tekrar denenecek")
                time.sleep(wait)
                continue
            raise ApiError(f"HTTP {e.code}: {detail}") from None
        except urllib.error.URLError as e:
            if attempt < retries:
                time.sleep(2 ** (attempt + 1))
                continue
            raise ApiError(f"Bağlantı hatası: {e.reason}") from None
    raise ApiError("Beklenmeyen hata")


# ---------------------------------------------------------------------------
# Servisler
# ---------------------------------------------------------------------------


class ElevenLabs:
    def __init__(self, args: argparse.Namespace):
        self.key = os.environ.get("ELEVENLABS_API_KEY")
        if not self.key:
            sys.exit("ELEVENLABS_API_KEY ortam değişkenini ayarlayın.")
        self.model = args.model or "eleven_multilingual_v2"
        self.voices = {
            "tr": args.voice_tr or os.environ.get("ELEVENLABS_VOICE_TR"),
            "ar": args.voice_ar or os.environ.get("ELEVENLABS_VOICE_AR"),
        }
        self.settings = {
            "stability": args.stability,
            "similarity_boost": 0.8,
            "style": args.style,
            "use_speaker_boost": True,
            "speed": args.speed,
        }

    def check_voices(self, langs: set[str]) -> None:
        missing = [l for l in sorted(langs) if not self.voices.get(l)]
        if missing:
            flags = ", ".join(f"--voice-{l}" for l in missing)
            sys.exit(f"Ses kimliği eksik: {flags}. Kimlikleri görmek için --list-voices.")

    def list_voices(self, lang: str | None) -> None:
        raw = http("GET", f"{ELEVEN_URL}/v1/voices", headers={"xi-api-key": self.key})
        for v in json.loads(raw).get("voices", []):
            labels = v.get("labels") or {}
            info = ", ".join(f"{k}={val}" for k, val in labels.items())
            print(f"{v['voice_id']}  {v.get('name', '')}  ({info})")

    def synthesize(self, text: str, lang: str) -> bytes:
        url = (f"{ELEVEN_URL}/v1/text-to-speech/{self.voices[lang]}"
               "?output_format=mp3_44100_128")
        return http("POST", url, headers={"xi-api-key": self.key}, body={
            "text": text,
            "model_id": self.model,
            "voice_settings": self.settings,
        })


class GoogleTts:
    def __init__(self, args: argparse.Namespace):
        self.key = os.environ.get("GOOGLE_TTS_API_KEY")
        if not self.key:
            sys.exit("GOOGLE_TTS_API_KEY ortam değişkenini ayarlayın.")
        self.headers = {"X-Goog-Api-Key": self.key}
        self.voices = {
            "tr": args.voice_tr or GOOGLE_DEFAULT_VOICE["tr"],
            "ar": args.voice_ar or GOOGLE_DEFAULT_VOICE["ar"],
        }
        self.speed = args.speed
        self.pitch = args.pitch

    def check_voices(self, langs: set[str]) -> None:
        pass

    def list_voices(self, lang: str | None) -> None:
        query = {}
        if lang:
            query["languageCode"] = GOOGLE_LANG[lang]
        raw = http("GET", f"{GOOGLE_URL}/v1/voices?{urllib.parse.urlencode(query)}",
                   headers=self.headers)
        for v in json.loads(raw).get("voices", []):
            print(f"{v['name']}  {v.get('ssmlGender', '')}  {','.join(v['languageCodes'])}")

    def synthesize(self, text: str, lang: str, voice: str | None = None,
                   speed: float | None = None) -> bytes:
        voice = voice or self.voices[lang]
        audio = {"audioEncoding": "MP3", "speakingRate": speed or self.speed}
        # Chirp 3 HD sesleri perde (pitch) ayarını kabul etmez.
        if "Chirp" not in voice:
            audio["pitch"] = self.pitch
        raw = http(
            "POST",
            f"{GOOGLE_URL}/v1/text:synthesize",
            headers=self.headers,
            body={
                "input": {"text": text},
                "voice": {"languageCode": GOOGLE_LANG[lang], "name": voice},
                "audioConfig": audio,
            },
        )
        return base64.b64decode(json.loads(raw)["audioContent"])


PROVIDERS = {"elevenlabs": ElevenLabs, "google": GoogleTts}


# ---------------------------------------------------------------------------
# Ana akış
# ---------------------------------------------------------------------------


def load_items(args: argparse.Namespace) -> list[dict]:
    items = json.loads(MANIFEST.read_text(encoding="utf-8"))
    overrides = {}
    if OVERRIDES.exists():
        # Telaffuzu düzeltmek için: {"assets/audio/...mp3": "okunacak metin"}
        overrides = json.loads(OVERRIDES.read_text(encoding="utf-8"))
    for item in items:
        item["speak"] = overrides.get(item["path"], item["text"])
    only = set(args.only or CATEGORIES)
    items = [i for i in items if i["category"] in only]
    if args.guides:
        # Her rehber için ayrı dosya. Yetişkin cümleleri doğal hızda, çocuk
        # cümleleri biraz yavaş ve tane tane.
        expanded = []
        for item in items:
            if item["category"] != "guide":
                continue
            name = item["path"].rsplit("/", 1)[1]
            adult = name.startswith("adult_")
            for guide in args.guides:
                expanded.append({
                    **item,
                    "path": f"assets/audio/guide/{guide}/{name}",
                    "voice": GUIDE_VOICES[guide],
                    "speed": 1.0 if adult else 0.92,
                })
        items = expanded
    if args.match:
        items = [i for i in items if args.match in i["path"]]
    return items


def parse_args(argv: list[str]) -> argparse.Namespace:
    p = argparse.ArgumentParser(
        description="Elif-Ba Adası ses dosyalarını üretir.",
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    p.add_argument("--provider", choices=sorted(PROVIDERS), required=True)
    p.add_argument("--voice-tr", help="Türkçe baykuş sesi (ElevenLabs ses kimliği / Google ses adı)")
    p.add_argument("--voice-ar", help="Arapça harf, hece ve kelime sesi")
    p.add_argument("--only", nargs="+", choices=CATEGORIES,
                   help="Yalnızca bu kategoriler (varsayılan: hepsi)")
    p.add_argument("--match", help="Yalnızca yolu bu metni içerenler (ör. lesson_be_)")
    p.add_argument("--guides", nargs="+", choices=sorted(GUIDE_VOICES),
                   help="Rehber cümlelerini bu karakterlerin kendi sesiyle üret "
                        "(yalnızca --provider google)")
    p.add_argument("--limit", type=int, help="En fazla bu kadar dosya üret (deneme için)")
    p.add_argument("--force", action="store_true", help="Var olan dosyaların üzerine yaz")
    p.add_argument("--dry-run", action="store_true", help="İstek atmadan ne üretileceğini göster")
    p.add_argument("--list-voices", nargs="?", const="", metavar="DIL",
                   help="Kullanılabilir sesleri listele (Google için dil: tr veya ar)")
    p.add_argument("--model", help="ElevenLabs model kimliği (varsayılan: eleven_multilingual_v2)")
    p.add_argument("--stability", type=float, default=0.35,
                   help="ElevenLabs: düşük değer daha duygulu ve değişken (varsayılan 0.35)")
    p.add_argument("--style", type=float, default=0.45,
                   help="ElevenLabs: anlatım abartısı, 0..1 (varsayılan 0.45)")
    p.add_argument("--speed", type=float, default=0.95,
                   help="Konuşma hızı (varsayılan 0.95, çocuklar için biraz yavaş)")
    p.add_argument("--pitch", type=float, default=2.0,
                   help="Google: perde, yarım ton (varsayılan +2, daha neşeli)")
    p.add_argument("--delay", type=float, default=0.3,
                   help="İstekler arası bekleme, saniye")
    return p.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    # Windows konsolunda Türkçe/Arapça karakterler yüzünden çökmesin.
    for stream in (sys.stdout, sys.stderr):
        try:
            stream.reconfigure(errors="replace")
        except AttributeError:
            pass
    args = parse_args(sys.argv[1:] if argv is None else argv)

    if args.list_voices is not None:
        provider = PROVIDERS[args.provider](args)
        provider.list_voices(args.list_voices or None)
        return 0

    items = load_items(args)
    todo = [i for i in items if args.force or not (ROOT / i["path"]).exists()]
    skipped = len(items) - len(todo)
    if args.limit is not None:
        todo = todo[: args.limit]

    chars = sum(len(i["speak"]) for i in todo)
    print(f"Üretilecek: {len(todo)} dosya, {chars} karakter"
          f" (zaten var, atlandı: {skipped})")
    if args.dry_run:
        for i in todo:
            print(f"  [{i['lang']}] {i['path']}  ←  {i['speak']}")
        return 0
    if not todo:
        return 0

    provider = PROVIDERS[args.provider](args)
    provider.check_voices({i["lang"] for i in todo})

    failed = []
    done = 0
    for n, item in enumerate(todo, 1):
        out = ROOT / item["path"]
        print(f"[{n}/{len(todo)}] {item['path']}")
        try:
            if "voice" in item:
                audio = provider.synthesize(item["speak"], item["lang"],
                                            item["voice"], item["speed"])
            else:
                audio = provider.synthesize(item["speak"], item["lang"])
        except ApiError as e:
            print(f"  ✗ {e}")
            failed.append(item["path"])
            if "HTTP 401" in str(e) or "HTTP 403" in str(e):
                print("Yetki hatası: API anahtarını kontrol edin. Durduruldu.")
                break
            continue
        out.parent.mkdir(parents=True, exist_ok=True)
        tmp = out.with_suffix(".tmp")
        tmp.write_bytes(audio)
        tmp.replace(out)
        done += 1
        time.sleep(args.delay)

    print(f"\nBitti: {done} başarılı, {len(failed)} hatalı,"
          f" {len(todo) - done - len(failed)} yapılmadı.")
    for f in failed:
        print(f"  - {f}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
