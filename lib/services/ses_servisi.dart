import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Türkçe sesli anons servisi (telefonun konuşma motorunu kullanır).
///
/// Not: Telefonda Türkçe ses paketi yüklü olmalı. Android'de:
/// Ayarlar > Sistem > Dil > Metin okuma (TTS) > Google Konuşma Hizmetleri > Türkçe.
class SesServisi {
  static final FlutterTts _tts = FlutterTts();
  static bool _hazir = false;
  static bool turkceVar = true;

  static Future<void> baslat({double hiz = 0.42}) async {
    if (kIsWeb) return;
    try {
      turkceVar = await _tts.isLanguageAvailable('tr-TR') == true;
      await _tts.setLanguage('tr-TR');
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      await hizAyarla(hiz);
      _hazir = true;
    } catch (e) {
      debugPrint('Ses motoru başlatılamadı: $e');
    }
  }

  /// 0.3 (yavaş) – 0.6 (hızlı). Yaşlılar için varsayılan biraz yavaş.
  static Future<void> hizAyarla(double hiz) async {
    try {
      await _tts.setSpeechRate(hiz);
    } catch (_) {}
  }

  /// Metni sesli okur. Önceki konuşma varsa keser.
  static Future<void> konus(String metin) async {
    if (!_hazir) return;
    await _tts.stop();
    await _tts.speak(metin);
  }

  static Future<void> sus() async {
    if (_hazir) await _tts.stop();
  }
}
