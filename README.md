# Elif-Ba Adası

4–10 yaş arası çocuklara Kur'an-ı Kerim harflerini, harekeleri, kelime okumayı ve
namaz surelerini/dualarını "ada keşfi" temasıyla öğreten, **offline-first** çalışan
bir Flutter uygulaması.

## Özellikler

| Bölüm | İçerik |
| --- | --- |
| **Harfler Takımadası** (Ada 1–6) | 30 harf. Her harf 4 adımlı derstir: *Keşfet & Dinle* → *Parmağınla Çiz* → *Nokta / Parça Yerleştir* → *Hızlı Seçim* |
| **Ada sonu mini oyunlar** | Harf adaları: *Ses Balonları*, *İkiz Harfler ve Nokta Avı*, *Hazine Sandığı*. Hareke adaları: *Ses Balonları* (hecelerle), *Hareke Ustası* (doğru işareti harfe sürükle), *Hazine Sandığı*. Kelimeler Adası: *Ses Balonları*, *Eksik Parça* (kelimenin kayıp harfini bul), *Hazine Sandığı*. Oyunlar bitince bir sonraki adanın köprüsü açılır. |
| **Harekeler Takımadası** (Ada 7–9) | Üstün/Esre/Ötre, Cezm ve Şedde, Med harfleri. Dokun-dinle örnekleri, kısa/uzun karşılaştırmaları ve "dinle-seç" alıştırması. |
| **Kelimeler Adası** (Ada 10) | 2, 3 ve 4 harfli Kur'an kelimeleri. Harf parçaları sürüklenip bırakılır, kutularda baş/orta/son yazılış formuna dönüşür ve kelime birleşir. |
| **Deniz Feneri** (Ada 11) | Sübhaneke, Fâtiha, İhlâs, Kevser, Felak, Nâs, Rabbenâ duaları. Ayet ayet dinleme, ayet tekrarı (loop), kelime kelime altın karaoke vurgusu, Türkçe okunuş aç/kapa, kısa meal. |
| **Eğlence Adası** (Ada 12) | Deniz fenerinden sonra. *Büyük Yarışma* (harf, hareke, cezm, şedde, med ve kelime soruları; üç can, usta modda süre ve seri) ile bütün müfredatı karıştıran *Ses Balonları*, *Hareke Ustası*, *Eksik Parça* ve *Hazine Sandığı*. Oyunların hepsi baştan açıktır. |
| **Ebeveyn paneli** | Çarpma işlemiyle korunan ebeveyn kilidinin arkasında: gelişim raporu (yıldızlar, doğruluk, süre, en çok zorlanılan harfler), harf tablosu ve ayarlar (yaş modu, kaşif, sesler, okunuş, tüm adaları aç, sıfırla). |

**Yaş modları**

| | 4–6 yaş · Minik Kaşif | 7–10 yaş · Usta Kaşif |
| --- | --- | --- |
| Yönlendirme | Metinsiz baykuş balonu, tamamen sesli | Metinli baykuş balonu |
| Harf çizimi | Kontrol noktalarının %80'i, geniş tolerans | %90, dar tolerans |
| Hafıza oyunu | 6 kart (aynı kartları eşleştir) | 12 kart (yazı ↔ adı/okunuşu) |
| Ses Balonları | 5 balon, yavaş | 10 balon; her doğru cevapla hızlanır, çeldiriciler hedefe benzer (ikiz harf, aynı harfin başka harekesi), kaçırılan hedef de hata sayılır |
| Diğer oyunlar | Az tur, 3 seçenek, işaret adları yazılı | Nokta Avı 7 tur ve 2 "noktasız" tuzak; Hareke Ustası 8 tur ve 4 seçenek; Eksik Parça 7 tur ve 4 seçenek; Büyük Yarışma 12 soru ve soru başına 12 saniye |
| Diğer | Kelime kutularında silik ipucu | Hızlı geçişler, harf formları |

## Teknik yapı

- Flutter (Material 3, null-safety); Material widget'ları `material_ui` paketinden gelir
- `flutter_riverpod` (Notifier) + `go_router`
- `shared_preferences`: ilerleme, yıldızlar, yaş modu, kaşif ve ayarlar JSON olarak cihazda saklanır
- `audioplayers` (düşük gecikmeli, önceden yüklenen efektler) + `flutter_tts` (yedek ses)
- `lottie`: isteğe bağlı animasyonlar; dosya yoksa CustomPainter yedekleri çizilir
- `google_fonts`: **Scheherazade New** (harekeli Arapça) ve **Nunito** (arayüz).
  Font dosyaları `assets/google_fonts/` içinde gömülüdür ve çalışma anında indirme kapalıdır,
  bu yüzden uygulama internetsiz çalışır.

```text
lib/
├── main.dart
├── core/
│   ├── theme/app_theme.dart            # Renk paleti, Arapça stil (satır yüksekliği 1.8–2.2)
│   ├── router/app_router.dart          # go_router + onboarding yönlendirmesi
│   ├── providers/app_providers.dart    # ProgressNotifier, IslandRules, servis sağlayıcıları
│   └── services/
│       ├── audio_service.dart          # Efekt önbelleği, ses dosyası → TTS yedeği, karaoke zamanlaması
│       ├── storage_service.dart
│       └── asset_registry.dart         # Asset var mı? (yedeklere geçiş için)
├── models/                             # island, lesson_unit (harf/hareke/kelime), surah, user_progress
├── data/curriculum_data.dart           # Tüm müfredat (CurriculumRepository)
├── features/
│   ├── onboarding/
│   ├── map/                            # Ada haritası, ada kartı, harf adası alt sayfası
│   ├── letter_lesson/                  # 4 adımlı ders, çizim tuvali, nokta yerleştirme tahtası
│   ├── mini_games/                     # Oyun merkezi + 6 mini oyun
│   ├── harakat_words/                  # Hareke dersi, kelime yapbozu
│   ├── surahs/surah_player_screen.dart
│   └── parent_dashboard/
└── shared/widgets/                     # Ahşap buton, Bilge Baykuş, yıldız ödülü, konfeti, ebeveyn kilidi...
```

## Çalıştırma

```bash
flutter pub get
```

```bash
flutter run
```

```bash
flutter test
```

## Ses ve animasyon dosyaları (isteğe bağlı)

Uygulama hiçbir ses dosyası olmadan da çalışır: harf, hece, kelime ve ayetler cihazın
Arapça TTS motoruyla (`ar-SA`), baykuş yönergeleri Türkçe TTS ile (`tr-TR`) okunur.
Efekt sesleri yoksa sistem tıklaması ve titreşim kullanılır. Ancak **gerçek ve doğru
telaffuz için kayıtlı ses kullanılmalıdır** (özellikle sureler için bir hafızın kaydı).
Dosyaları aşağıdaki adlarla eklemek yeterlidir; kod değişikliği gerekmez:

| Klasör | Dosya adı | Örnek |
| --- | --- | --- |
| `assets/audio/letters/` | `<harfId>.mp3` | `be.mp3`, `sin2.mp3` (Şın) |
| `assets/audio/harakat/` | `<heceId>.mp3` | `be_e.mp3` (بَ), `rabbe.mp3` |
| `assets/audio/words/` | `<kelimeId>.mp3` | `word_ketebe.mp3` |
| `assets/audio/surahs/` | `<sureId>_<ayetNo>.mp3` | `fatiha_1.mp3`, `rabbena_2.mp3` |
| `assets/audio/guide/` | `<anahtar>.mp3` | `map_intro.mp3`, `lesson_step_1.mp3` |
| `assets/audio/sfx/` | `tap`, `correct`, `wrong`, `pop`, `star`, `flip`, `unlock`, `whoosh` `.mp3` | |
| `assets/animations/` | `owl.json`, `confetti.json` (Lottie) | |

Harf, hece ve kelime kimlikleri `lib/data/curriculum_data.dart`, baykuş cümleleri ve
anahtarları `lib/data/voice_lines.dart` içindedir. Ayet ses dosyası varsa karaoke vurgusu
ses süresine ve kelime uzunluklarına göre zamanlanır. TTS kullanılıyorsa motorun kelime
ilerleme bildirimleri kullanılır, bildirim gelmezse tahmini zamanlamaya geçilir.

### Seslendirmeyi yapay zekâ ile üretmek

`tool/voice/generate_voice.py`, `tool/voice/voice_manifest.json` içindeki 302 satırın
(baykuş cümleleri, harf adları, heceler, kelimeler) her biri için MP3 üretir ve doğru
klasöre yazar. ElevenLabs ve Google Cloud Text-to-Speech desteklenir; yalnızca Python 3
gerekir. Sureler bilerek üretilmez, onlar için bir hafızın kaydını kullanın.

1. API anahtarını ortam değişkenine koyun. Komut kullandığınız terminale göre değişir;
   anahtar yalnızca o terminal penceresi açıkken geçerlidir.

   Windows Komut İstemi (cmd), tırnak ve boşluk olmadan:

```bat
set ELEVENLABS_API_KEY=anahtarınız
```

   Windows PowerShell:

```powershell
$env:ELEVENLABS_API_KEY="anahtarınız"
```

   macOS / Linux:

```bash
export ELEVENLABS_API_KEY=anahtarınız
```

   Windows'ta `python3` yerine `python` (veya `py`) yazın. Aşağıdaki komutlar tek satırdır.

2. Hesabınızdaki sesleri listeleyip baykuş için neşeli bir Türkçe, harfler için net bir
   Arapça ses seçin:

```bash
python3 tool/voice/generate_voice.py --provider elevenlabs --list-voices
```

3. Önce birkaç dosyayla deneyip dinleyin:

```bash
python3 tool/voice/generate_voice.py --provider elevenlabs --voice-tr SES_ID --voice-ar SES_ID --limit 5
```

4. Beğendiyseniz hepsini üretin (var olan dosyalar atlanır, yeniden üretmek için `--force`):

```bash
python3 tool/voice/generate_voice.py --provider elevenlabs --voice-tr SES_ID --voice-ar SES_ID
```

Google için `--provider google` ve `GOOGLE_TTS_API_KEY` kullanın; sesleri
`--list-voices tr` ile görebilirsiniz. Faydalı seçenekler: `--dry-run` (istek atmadan
liste ve karakter sayısı), `--only guide letters harakat words`, `--match lesson_be_`,
`--stability`, `--style`, `--speed`, `--pitch`.

Bir kelime yanlış okunursa `tool/voice/overrides.json` dosyasına
`{"assets/audio/letters/be.mp3": "بَاءْ"}` biçiminde düzeltilmiş metni yazıp o dosyayı
`--force --match` ile yeniden üretin. Arapça harf ve hecelerin yayından önce bir hoca
tarafından dinlenmesi önerilir.

Müfredat veya baykuş cümleleri değişince manifesti yenileyin (aksi halde `flutter test`
eski manifest uyarısı verir). Windows cmd'de önce `set UPDATE_VOICE_MANIFEST=1`, sonra
`flutter test test/voice_manifest_test.dart` çalıştırın; macOS / Linux'ta:

```bash
UPDATE_VOICE_MANIFEST=1 flutter test test/voice_manifest_test.dart
```

## Deneme modu

`lib/core/config/app_config.dart` içindeki `AppConfig.unlockAllForTesting` şu an `true`:
uygulama her açılışta tüm adaları, harfleri ve oyunları kilitsiz başlatır. Yayından önce
`false` yapın.

## İçerik notları

- Kur'an metinleri Türkiye'de yaygın mushaf imlâsına yakın, harekeli olarak girilmiştir.
  Yayından önce metinler, okunuşlar ve mealler bir din eğitimi uzmanınca gözden geçirilmelidir.
- Harf çizim iskeletleri (`strokes`) çocuklar için sadeleştirilmiş, sağdan sola sıralı kontrol
  noktalarıdır. Gerektiğinde `0..1` koordinatlarıyla kolayca ayarlanabilir.
- Font lisansları: Scheherazade New ve Nunito, SIL Open Font License 1.1 ile dağıtılır.
