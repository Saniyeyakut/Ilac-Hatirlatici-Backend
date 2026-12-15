import 'package:flutter/material.dart';

/// UYGULAMANIN TÜM RENKLERİ VE YAZI AYARLARI BURADA.
///
/// Figma'da tasarımı bitirince renk kodlarını (ör. #2E7D6B) buraya
/// 0xFF2E7D6B biçiminde yazmanız yeterli; bütün ekranlar değişir.
class Renkler {
  static const ana = Color(0xFF2E7D6B); // ana renk (üst bar, düğmeler)
  static const arkaPlan = Color(0xFFF6F8F7);
  static const kart = Colors.white;
  static const yazi = Color(0xFF1B1B1B);
  static const soluk = Color(0xFF6B6B6B);

  static const alindi = Color(0xFF2E7D32); // yeşil: ilaç alındı
  static const bekliyor = Color(0xFF1565C0); // mavi: zamanı gelmedi
  static const gecikti = Color(0xFFC62828); // kırmızı: kaçırıldı
  static const atlandi = Color(0xFF757575); // gri: atlandı
  static const uyari = Color(0xFFEF6C00); // turuncu: stok az, kısmen
}

class Tema {
  static const kenarYuvarlak = 20.0;
  static const dugmeYuksekligi = 64.0; // yaşlılar için büyük düğmeler

  static ThemeData get acik {
    final renkSemasi = ColorScheme.fromSeed(
      seedColor: Renkler.ana,
      primary: Renkler.ana,
      surface: Renkler.arkaPlan,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: renkSemasi,
      scaffoldBackgroundColor: Renkler.arkaPlan,
      appBarTheme: const AppBarTheme(
        backgroundColor: Renkler.ana,
        foregroundColor: Colors.white,
        centerTitle: true,
        titleTextStyle: TextStyle(
            fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
      ),
      cardTheme: CardThemeData(
        color: Renkler.kart,
        elevation: 2,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kenarYuvarlak)),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
            fontSize: 28, fontWeight: FontWeight.bold, color: Renkler.yazi),
        titleLarge: TextStyle(
            fontSize: 22, fontWeight: FontWeight.bold, color: Renkler.yazi),
        bodyLarge: TextStyle(fontSize: 18, color: Renkler.yazi),
        bodyMedium: TextStyle(fontSize: 16, color: Renkler.yazi),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, dugmeYuksekligi),
          textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kenarYuvarlak)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, dugmeYuksekligi),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kenarYuvarlak)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        labelStyle: const TextStyle(fontSize: 18),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(kenarYuvarlak)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 84,
        labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        iconTheme: WidgetStateProperty.all(const IconThemeData(size: 32)),
      ),
    );
  }
}
