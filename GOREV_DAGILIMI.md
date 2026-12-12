# İlaç Hatırlatıcı – Görev Dağılımı (3 kişi)

Yaşlı, kronik hasta ve okuma yazma bilmeyen kullanıcılar için sesli,
resimli ilaç hatırlatma uygulaması. **Flutter + Dart**, VS Code ile geliştirilir.

Her kişi **yalnızca kendi dosyalarında** çalışır ve **kendi branch'inde** commit atar.
Böylece GitHub'da birleştirirken çakışma (conflict) çıkmaz.

---

## 👤 1. Kişi – Tasarım ve Ekranlar (Frontend / UI)

**Branch:** `tasarim-ekranlar`

**Görevi:** Figma Education'daki tasarımı uygulamaya aktarmak.

| Dosya | Ne var? |
|---|---|
| `lib/tema.dart` | Tüm renkler, yazı boyutları, düğme şekilleri (Figma renkleri buraya) |
| `lib/main.dart` | Uygulamanın başlangıcı, Türkçe dil, yazı boyutu |
| `lib/screens/ana_iskelet.dart` | Alt menü (5 sekme) |
| `lib/screens/ana_ekran.dart` | Ana ekran: bugünkü ilaçlar, sıradaki doz |
| `lib/screens/ilaclarim_ekrani.dart` | İlaç listesi |
| `lib/screens/ilac_form_ekrani.dart` | İlaç ekleme / düzenleme formu |
| `lib/screens/ilac_sec_ekrani.dart` | Hazır ilaç listesinden seçme |
| `lib/screens/takvim_ekrani.dart` | Aylık takvim |
| `lib/screens/istatistik_ekrani.dart` | Uyum yüzdesi, grafik |
| `lib/widgets/ortak.dart` | Ortak parçalar: ilaç kartı, ALDIM/ATLA düğmeleri |

**Yapılacaklar:**
- [ ] Figma'da 5 ekranın tasarımı
- [ ] `tema.dart` içindeki renk kodlarını Figma'dakilerle değiştirmek
- [ ] Simgeler, yazı boyutları, boşlukları tasarıma uydurmak
- [ ] Uygulama simgesi (ikon) ve açılış ekranı

---

## 👤 2. Kişi – Backend / Veri

**Branch:** `backend-veri`

**Görevi:** Verinin tutulması, kaydedilmesi ve istatistik hesapları.

| Dosya | Ne var? |
|---|---|
| `lib/models/ilac.dart` | İlaç modeli, 12 ilaç türü (hap, şurup, damla, iğne…), aç/tok, doz kaydı |
| `lib/services/depo.dart` | Telefona kaydetme (shared_preferences), ayarlar, uyum ve seri hesabı |
| `lib/data/ilac_katalogu.dart` | Günlük hayatta kullanılan ilaç adları (Parol, Coraspin, Glifor…) |
| `lib/utils/zaman.dart` | Saat ve tarih yardımcıları (sabah/öğle/akşam/gece) |
| `lib/services/ocr_servisi.dart` | **OCR**: kutunun fotoğrafındaki yazıyı okuyup ilacı bulma (Google ML Kit, internetsiz) |
| `android/app/proguard-rules.pro` | OCR'ın APK'da bozulmaması için gerekli kurallar (silme!) |
| `test/widget_test.dart` | Testler |

**Yapılacaklar:**
- [ ] İlaç listesine yeni ilaçlar eklemek
- [ ] İstatistik hesaplarını kontrol etmek (7 gün / 30 gün uyum, seri)
- [ ] Testleri çalıştırmak: `flutter test`
- [ ] (İsteğe bağlı) Verileri Firebase'e taşımak – aile uygulaması için

---

## 👤 3. Kişi – Bildirim, Ses ve Aile Bildirimi

**Branch:** `bildirim-ses-aile`

**Görevi:** Hatırlatmalar, Türkçe sesli anons ve ilaç alınmazsa aileye haber.

| Dosya | Ne var? |
|---|---|
| `lib/services/bildirim_servisi.dart` | 10 dk önce + tam saatinde bildirim |
| `lib/services/ses_servisi.dart` | Türkçe sesli okuma (flutter_tts) |
| `lib/services/anons_metinleri.dart` | Sesli okunacak cümleler |
| `lib/services/aile_servisi.dart` | WhatsApp / SMS / arama, otomatik SMS köprüsü |
| `lib/screens/ayarlar_ekrani.dart` | Ayarlar ekranı (isim, ses, aile telefonu) |
| `android/app/src/main/kotlin/.../AileKontrol.kt` | İlaç alınmazsa 30 dk sonra otomatik SMS (Android) |
| `android/app/src/main/kotlin/.../MainActivity.kt` | Flutter ↔ Android köprüsü |
| `android/app/src/main/AndroidManifest.xml` | İzinler (bildirim, alarm, SMS) |

**Yapılacaklar:**
- [ ] Gerçek telefonda bildirimleri denemek (10 dk önce ve tam saatinde)
- [ ] Türkçe sesin doğru okunduğunu kontrol etmek
- [ ] Aile telefonuna otomatik SMS'in gittiğini denemek
- [ ] Telefon yeniden başlayınca hatırlatmaların devam ettiğini kontrol etmek

---

## ⚠️ Herkes için kurulum (ÖNEMLİ)

Windows kullanıcı adında Türkçe karakter (**İ, Ş, Ğ, Ü, Ö, Ç**) varsa
Flutter hata verir. Bir kez PowerShell'de çalıştırın, sonra VS Code'u kapatıp açın:

```powershell
[Environment]::SetEnvironmentVariable("PUB_CACHE", "C:\pub-cache", "User")
[Environment]::SetEnvironmentVariable("GRADLE_USER_HOME", "C:\gradle-home", "User")
```

Projeyi de **Türkçe karakter içermeyen** bir klasöre koyun: `C:\projeler\ilac_hatirlatici`

Sonra proje klasöründe:

```powershell
flutter pub get
flutter run
```

---

## 🔀 GitHub'da çalışma sırası

1. Proje sahibi depoyu oluşturur, `main` branch'ine bu projeyi yükler, arkadaşlarını
   **Settings → Collaborators** bölümünden ekler.
2. Herkes depoyu indirir ve kendi branch'ini açar:
   ```powershell
   git clone <depo-adresi>
   git checkout -b backend-veri
   ```
3. Çalıştıkça kaydeder ve gönderir:
   ```powershell
   git add .
   git commit -m "İstatistik hesabı düzeltildi"
   git push -u origin backend-veri
   ```
4. İş bitince GitHub'da **Pull Request** açılır ve `main`'e birleştirilir.
   Önerilen birleştirme sırası: **backend-veri → bildirim-ses-aile → tasarim-ekranlar**
5. Birleştirmeden sonra herkes `git pull` ile güncel hali alır.

**Kural:** Başkasının dosyasında değişiklik gerekirse önce o kişiye haber verin.
