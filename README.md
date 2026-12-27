# Elif-Ba Adası

4–10 yaş arası çocuklara Kur'an-ı Kerim harflerini, harekeleri, kelime okumayı ve
namaz surelerini/dualarını "ada keşfi" temasıyla öğreten, **offline-first** çalışan
bir Flutter uygulaması.

## Özellikler

| Bölüm | İçerik |
| --- | --- |
| **Harfler Takımadası** (Ada 1–6) | 30 harf. Her harf 4 adımlı derstir: *Keşfet & Dinle* → *Parmağınla Çiz* → *Nokta / Parça Yerleştir* → *Hızlı Seçim* |
| **Ada sonu mini oyunlar** | Her adada 6 oyun: *Ses Balonları*, *Harf Rallisi* (kaşifin arabasıyla şerit değiştirip duyulan harfe ulaş), *Şeker Bahçesi* (her türün kendi şekli ve rengi olan şekerlerden aynı üçünü yan yana getir; seviyenin hedef harfini topla; ilk hamlede parmak ipucu), *Balık Avı*, *Hazine Sandığı* ve adaya özel oyun: harf adalarında *İkiz Harfler ve Nokta Avı*, hareke adalarında *Hareke Ustası*, Kelimeler Adası'nda *Eksik Parça*. Her oyun 3 seviyelidir; seviye atladıkça hız, seçenek sayısı ve zorluk artar. Ders bitince bütün oyunlar açılır; istenen herhangi 3 oyun bitince bir sonraki adanın köprüsü açılır. Doğru cevaplarda renkli parçacıklar ve "Harika!", "Maşallah!" gibi övgüler uçuşur. |
| **Ada görünümleri** | Her adanın kendi şekli ve harf taşıyıcısı vardır: kumsalda çiçekler, mağarada kaplumbağalar, koyda deniz kabukları, Rüzgar Tepesi'nde ormandaki rüzgâr gülleri, Hazine Ormanı'nda dev hazine sandığı ve altın paralar, Zirve'de dağ yamacındaki bayraklar, harekelerde ayçiçekleri, Tenvin Adası'nda kelebekler, cezm/şeddede tabela tutan sincaplar, medde balonlar, Kelimeler Adası'nda açık kitaplar. |
| **Harekeler Takımadası** (Ada 7–10) | Üstün/Esre/Ötre, Tenvin (iki üstün, iki esre, iki ötre), Cezm ve Şedde, Med harfleri. Dokun-dinle örnekleri, kısa/uzun karşılaştırmaları ve "dinle-seç" alıştırması. |
| **Kelimeler Adası** (Ada 11) | 2, 3 ve 4 harfli Kur'an kelimeleri. Harf parçaları sürüklenip bırakılır, kutularda baş/orta/son yazılış formuna dönüşür ve kelime birleşir. |
| **Deniz Feneri** (Ada 12) | Sübhaneke, Fâtiha, İhlâs, Kevser, Felak, Nâs, Rabbenâ duaları. Ayet ayet dinleme, ayet tekrarı (loop), kelime kelime altın karaoke vurgusu, Türkçe okunuş aç/kapa, kısa meal. |
| **Eğlence Adası** (Ada 13) | Deniz fenerinden sonra. *Büyük Yarışma* (harf, hareke, tenvin, cezm, şedde, med ve kelime soruları; üç can, usta modda süre ve seri) ile bütün müfredatı karıştıran *Harf Rallisi*, *Şeker Bahçesi*, *Ses Balonları*, *Balık Avı*, *Hareke Ustası*, *Eksik Parça* ve *Hazine Sandığı*. Oyunların hepsi baştan açıktır. |
| **Yakında adaları** | Haritanın en üstünde sisler içinde, iskeleli "YAKINDA" adaları. Henüz adları yok; dokununca "Gizemli Ada, çok yakında açılıyor" penceresi çıkar. İçerikleri belirlenince gerçek adaya dönüşecekler. |
| **Ebeveyn paneli** | Çarpma işlemiyle korunan ebeveyn kilidinin arkasında: gelişim raporu (yıldızlar, doğruluk, süre, en çok zorlanılan harfler), harf tablosu ve ayarlar (yaş modu, kaşif, sesler, okunuş, tüm adaları aç, sıfırla). |

**Yaş modları**

| | 4–6 yaş · Minik Kaşif | 7–10 yaş · Usta Kaşif |
| --- | --- | --- |
| Yönlendirme | Metinsiz baykuş balonu, tamamen sesli | Metinli baykuş balonu |
| Harf çizimi | Kontrol noktalarının %80'i, geniş tolerans | %90, dar tolerans |
| Hafıza oyunu | 3 seviye: 4 / 6 / 8 kart | 3 seviye: 8 / 12 / 16 kart; 2. seviyeden itibaren yazı ↔ adı/okunuşu |
| Ses Balonları / Balık Avı | 3 seviye: 5 / 6 / 7 balon (balıkta 4 / 5 / 6), yavaş | 3 seviye: 8 / 10 / 12 balon (balıkta 6 / 8 / 10); her seviyede hızlanır, çeldiriciler hedefe benzer (ikiz harf, aynı harfin başka harekesi), kaçırılan hedef balon hata sayılır |
| Diğer oyunlar | 3 seviye, toplam 10–13 tur; son seviyede 4 seçenek | Nokta Avı 4+5+6 tur ve artan "noktasız" tuzaklar; Hareke Ustası 5+6+7 tur, 4 seçenek, işaret adları gizli; Eksik Parça 4+5+6 tur; Büyük Yarışma 5+6+7 soru ve 15 / 12 / 9 saniye. Canlar bitince yalnızca o seviye baştan oynanır |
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
│   ├── mini_games/                     # Oyun merkezi + 9 mini oyun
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
