import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/ilac.dart';
import 'depo.dart';

/// Aile / bakıcı bilgilendirme.
///
/// 1) OTOMATİK SMS (yalnızca Android): ilaç saatinden 30 dk sonra doz
///    "alındı" işaretlenmemişse Android tarafı (AileKontrol.kt) kendiliğinden
///    yakına SMS gönderir. Uygulama kapalı olsa da çalışır.
/// 2) ELLE: WhatsApp / SMS mesajını hazır yazılmış açar veya yakını arar.
class AileServisi {
  static const _kanal = MethodChannel('ilac_hatirlatici/aile');
  static bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Son bilinen SMS izni durumu.
  static bool smsIzni = false;

  static Future<bool> smsIzniKontrol() async {
    if (!_android) return smsIzni = false;
    try {
      smsIzni = await _kanal.invokeMethod<bool>('smsIzniVar') ?? false;
    } catch (_) {
      smsIzni = false;
    }
    return smsIzni;
  }

  static Future<bool> smsIzniIste() async {
    if (!_android) return false;
    try {
      smsIzni = await _kanal.invokeMethod<bool>('smsIzniIste') ?? false;
    } catch (_) {
      smsIzni = false;
    }
    return smsIzni;
  }

  /// Her ilaç saati için Android'de "30 dk sonra kontrol et" alarmı kurar.
  /// Aile telefonu yoksa veya otomatik SMS kapalıysa alarmları siler.
  static Future<void> otomatikKontrolleriKur() async {
    if (!_android) return;
    final a = depo.ayarlar;
    final dozlar = <String>[
      if (a.aileVar && a.aileOtomatikSms)
        for (final ilac in depo.ilaclar)
          for (final saat in ilac.saatler) '${ilac.id}|$saat',
    ];
    try {
      await _kanal.invokeMethod('kontrolleriKur', {'dozlar': dozlar});
    } catch (e) {
      debugPrint('Otomatik aile kontrolü kurulamadı: $e');
    }
  }

  /// Ayarlar ekranındaki "Deneme SMS'i gönder" düğmesi için.
  static Future<bool> denemeSmsiGonder() async {
    if (!_android) return false;
    final mesaj = 'Merhaba ${depo.ayarlar.aileAdi}, bu bir deneme mesajıdır. '
        '${_isim()} ilacını almazsa size bu numaradan haber verilecek. '
        '(İlaç Hatırlatıcı)';
    try {
      return await _kanal.invokeMethod<bool>('denemeSmsi', {
            'telefon': depo.ayarlar.aileTelefon.replaceAll(' ', ''),
            'mesaj': mesaj,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }
  /// "0532 123 45 67" -> "905321234567" (WhatsApp için uluslararası biçim)
  static String uluslararasiNumara(String tel) {
    var r = tel.replaceAll(RegExp(r'[^0-9]'), '');
    if (r.startsWith('0')) r = '9$r';
    if (r.length == 10 && r.startsWith('5')) r = '90$r';
    return r;
  }

  static String _isim() {
    final ad = depo.ayarlar.kullaniciAdi.trim();
    return ad.isEmpty ? 'Yakınınız' : ad;
  }

  static String kacirildiMesaji(List<PlanliDoz> dozlar) {
    final satirlar = dozlar
        .map((d) => '• Saat ${d.saat} – ${d.ilac.ad} (${d.ilac.dozMetni})')
        .join('\n');
    return 'Merhaba ${depo.ayarlar.aileAdi}, ${_isim()} şu ilaçları henüz almadı:\n'
        '$satirlar\n'
        'Lütfen kendisini arayıp hatırlatır mısınız? 🙏\n'
        '(İlaç Hatırlatıcı uygulamasından gönderildi)';
  }

  static String gunDurumuMesaji(DateTime simdi) {
    final dozlar = depo.gununDozlari(simdi);
    final satirlar = dozlar.map((d) {
      final durum = switch (d.kayit?.durum) {
        DozDurumu.alindi => '✅ alındı',
        DozDurumu.atlandi => '⏭️ atlandı',
        null => d.gecikti(simdi) ? '❌ alınmadı' : '⏳ zamanı gelmedi',
      };
      return '• ${d.saat} ${d.ilac.ad}: $durum';
    }).join('\n');
    return 'Merhaba ${depo.ayarlar.aileAdi}, ${_isim()} bugünkü ilaç durumu:\n'
        '${satirlar.isEmpty ? 'Bugün için ilaç yok.' : satirlar}\n'
        '(İlaç Hatırlatıcı uygulamasından gönderildi)';
  }

  static Future<bool> whatsappGonder(String mesaj) async {
    final no = uluslararasiNumara(depo.ayarlar.aileTelefon);
    final uri =
        Uri.parse('https://wa.me/$no?text=${Uri.encodeComponent(mesaj)}');
    return _ac(uri);
  }

  static Future<bool> smsGonder(String mesaj) async {
    final no = depo.ayarlar.aileTelefon.replaceAll(' ', '');
    final uri = Uri.parse('sms:$no?body=${Uri.encodeComponent(mesaj)}');
    return _ac(uri);
  }

  static Future<bool> ara() async {
    final no = depo.ayarlar.aileTelefon.replaceAll(' ', '');
    return _ac(Uri(scheme: 'tel', path: no));
  }

  static Future<bool> _ac(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
