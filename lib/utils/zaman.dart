import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Tarihi "yyyy-MM-dd" anahtarına çevirir.
String gunAnahtari(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// "08:30" -> TimeOfDay(8, 30)
TimeOfDay saatCoz(String s) {
  final p = s.split(':');
  return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
}

/// TimeOfDay(8, 30) -> "08:30"
String saatYaz(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Verilen günün o saatine ait DateTime.
DateTime gununSaati(DateTime gun, String saat) {
  final t = saatCoz(saat);
  return DateTime(gun.year, gun.month, gun.day, t.hour, t.minute);
}

/// Günün bölümü: okuma bilmeyenler için resimle gösterilir, sesle söylenir.
enum GunBolumu {
  sabah('Sabah', '🌅'),
  ogle('Öğle', '☀️'),
  aksam('Akşam', '🌇'),
  gece('Gece', '🌙');

  final String ad;
  final String resim;
  const GunBolumu(this.ad, this.resim);

  static GunBolumu saattenBul(String saat) {
    final s = saatCoz(saat).hour;
    if (s >= 5 && s < 11) return sabah;
    if (s >= 11 && s < 16) return ogle;
    if (s >= 16 && s < 21) return aksam;
    return gece;
  }
}

/// "08:30" -> "saat 8 buçuk" (konuşma motoru için doğal okunuş)
String saatSesli(String saat) {
  final t = saatCoz(saat);
  final sa = t.hour;
  if (t.minute == 0) return 'saat $sa';
  if (t.minute == 30) return 'saat $sa buçuk';
  return 'saat $sa ${t.minute}';
}

/// "2 sa 15 dk" gibi okunur süre.
String sureYaz(Duration d) {
  if (d.inMinutes < 1) return 'şimdi';
  final sa = d.inHours;
  final dk = d.inMinutes % 60;
  if (sa == 0) return '$dk dk';
  if (dk == 0) return '$sa sa';
  return '$sa sa $dk dk';
}
