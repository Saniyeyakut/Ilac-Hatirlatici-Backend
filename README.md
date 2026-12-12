# 💊 İlaç Hatırlatıcı

Yaşlı, kronik hasta ve **okuma yazma bilmeyen** kullanıcılar için sesli ve resimli
akıllı ilaç hatırlatma uygulaması. Mobil Uygulama Geliştirme dersi final projesi.

**Teknoloji:** Flutter 3.50 · Dart 3.14 · Android (Kotlin) · VS Code · Figma Education

## Özellikler

- 🔊 **Türkçe sesli anons** – "Ayşe Teyze, saat 9, sabah ilacınızın zamanı geldi. Kırmızı renkli hap: Beloc Zok. 1 tablet alın. Tok karnına."
- 💊 **12 ilaç türü** – hap, kapsül, şurup, damla, iğne, insülin, sprey, krem, saşe, efervesan, fitil, bant
- 📋 **Hazır ilaç listesi** – Parol, Coraspin, Glifor, Beloc, Lansor, Euthyrox, Ventolin… (kullanım alanına göre)
- 📷 **OCR ile ilaç tanıma** – ilaç kutusunun fotoğrafı çekilince adı ve türü otomatik bulunur, sesli söylenir (internetsiz, Google ML Kit)
- ⏰ **Günde kaç doz ve saatleri** – her dozdan **10 dakika önce** ve **tam saatinde** bildirim
- 👨‍👩‍👧 **Aile bildirimi** – ilaç 30 dk içinde alınmazsa yakına **otomatik SMS** (uygulama kapalıyken de)
- 📊 **İstatistik** – 7 / 30 günlük ilaç uyumu yüzdesi, günlük grafik, ilaç bazında uyum
- 📅 **Takvim** – her gün renkle: yeşil (hepsi alındı), turuncu (bir kısmı), kırmızı (alınmadı)
- 📦 **Stok takibi** – ilaç bitmeden uyarı
- 🔠 **Büyük yazı ve düğmeler** – yaşlılar için 3 yazı boyutu

## Ekip ve görev dağılımı

| Kişi | Görev | Branch |
|---|---|---|
| 1. kişi | Tasarım ve ekranlar (Figma + UI) | `tasarim-ekranlar` |
| 2. kişi | Backend / veri, istatistik | `backend-veri` |
| 3. kişi | Bildirim, ses, aile SMS, ayarlar | `bildirim-ses-aile` |

Ayrıntılar: [GOREV_DAGILIMI.md](GOREV_DAGILIMI.md)

## Klasör yapısı

```
lib/
├── main.dart                  Uygulamanın başlangıcı
├── tema.dart                  Renkler ve yazı tipleri (Figma)
├── models/ilac.dart           İlaç, ilaç türü, doz kaydı
├── data/ilac_katalogu.dart    Hazır ilaç listesi
├── services/
│   ├── depo.dart              Veri kaydetme ve istatistik
│   ├── bildirim_servisi.dart  Bildirimler
│   ├── ses_servisi.dart       Türkçe sesli okuma
│   ├── anons_metinleri.dart   Sesli okunacak cümleler
│   └── aile_servisi.dart      Aile SMS / WhatsApp / arama
├── screens/                   5 ekran (Ana, İlaçlarım, Takvim, İstatistik, Ayarlar)
├── widgets/ortak.dart         Ortak parçalar
└── utils/zaman.dart           Saat yardımcıları
android/app/src/main/kotlin/   Otomatik aile SMS'i (AileKontrol.kt)
test/                          Testler
```

## Çalıştırma

```powershell
flutter pub get
flutter test
flutter run
```

> ⚠️ Windows kullanıcı adında Türkçe karakter (İ, Ş, Ğ…) varsa önce
> `PUB_CACHE=C:\pub-cache` ayarlayın ve projeyi Türkçe karakter içermeyen
> bir klasöre koyun. Ayrıntı: GOREV_DAGILIMI.md → "Herkes için kurulum".
