import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../data/ilac_katalogu.dart';
import '../models/ilac.dart';

/// OCR sonucu: fotoğraftaki yazı ve bulunan ilaç.
class OcrSonucu {
  final String hamMetin; // fotoğrafta okunan tüm yazı
  final KatalogIlaci? katalogIlaci; // hazır listede bulunduysa
  final String onerilenAd; // forma yazılacak ad
  final IlacTuru? tur; // yazıdan tahmin edilen tür (tablet, şurup…)

  const OcrSonucu({
    required this.hamMetin,
    required this.onerilenAd,
    this.katalogIlaci,
    this.tur,
  });

  bool get bulundu => onerilenAd.isNotEmpty;
}

/// İlaç kutusunun fotoğrafından yazıyı okur (internetsiz, telefonun içinde).
class OcrServisi {
  static final _secici = ImagePicker();

  /// Kamerayla (veya galeriden) fotoğraf alır ve okur.
  /// Kullanıcı vazgeçerse null döner.
  static Future<OcrSonucu?> fotograftanOku({bool kamera = true}) async {
    if (kIsWeb) return null;
    final foto = await _secici.pickImage(
      source: kamera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2000,
      imageQuality: 90,
    );
    if (foto == null) return null;

    final tanima = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final sonuc =
          await tanima.processImage(InputImage.fromFilePath(foto.path));
      // Satırları, harf boyutuyla birlikte topla (büyük yazı = ilaç adı olabilir).
      final satirlar = <(String, double)>[
        for (final blok in sonuc.blocks)
          for (final satir in blok.lines)
            (satir.text, satir.boundingBox.height),
      ];
      return metniCozumle(sonuc.text, satirlar);
    } finally {
      await tanima.close();
    }
  }

  /// Okunan yazıdan ilacı bulur. (Test edilebilsin diye ayrı ve saf fonksiyon.)
  ///
  /// 1) Hazır ilaç listesinde adı geçen bir ilaç varsa onu seçer.
  /// 2) Yoksa fotoğraftaki en büyük harfli satırı ilaç adı olarak önerir.
  static OcrSonucu metniCozumle(
      String metin, List<(String, double)> satirlar) {
    final sade = sadelestir(metin);
    final tur = turTahmin(sade);

    // 1) Hazır listede ara (en uzun eşleşme kazanır: "Co-Diovan" > "Diovan").
    KatalogIlaci? bulunan;
    var enUzun = 0;
    for (final k in ilacKatalogu) {
      final anahtar = sadelestir(_temelAd(k.ad));
      if (anahtar.length < 3) continue;
      if (RegExp('(^| )${RegExp.escape(anahtar)}( |\$)').hasMatch(sade) &&
          anahtar.length > enUzun) {
        bulunan = k;
        enUzun = anahtar.length;
      }
    }
    if (bulunan != null) {
      return OcrSonucu(
        hamMetin: metin,
        katalogIlaci: bulunan,
        onerilenAd: bulunan.ad,
        tur: bulunan.tur,
      );
    }

    // 2) En büyük yazılı, harf içeren, kısa satırı seç.
    final adaylar = satirlar
        .map((s) => (s.$1.trim(), s.$2))
        .where((s) =>
            s.$1.length >= 3 &&
            s.$1.length <= 30 &&
            RegExp(r'[A-Za-zÇĞİÖŞÜçğıöşü]{3,}').hasMatch(s.$1))
        .toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));
    return OcrSonucu(
      hamMetin: metin,
      onerilenAd: adaylar.isEmpty ? '' : _duzgunYaz(adaylar.first.$1),
      tur: tur,
    );
  }

  /// "Lasix (idrar söktürücü)" -> "Lasix", "Coraspin 100" -> "Coraspin 100"
  static String _temelAd(String ad) => ad.split('(').first.trim();

  /// Küçük harf, Türkçe karaktersiz (ı/İ/I→i, ş→s …), noktalama yok, tek boşluk.
  /// Kutularda "CORASPIN", "Coraspin", "CORASPİN" gibi farklı yazımlar eşleşsin diye.
  static String sadelestir(String s) {
    var k = s.toLowerCase();
    const harfler = {
      '̇': '', // "İ".toLowerCase() = "i" + üst nokta; noktayı at
      'ı': 'i', 'ç': 'c', 'ğ': 'g', 'ö': 'o', 'ş': 's', 'ü': 'u',
      'â': 'a', 'î': 'i', 'û': 'u',
    };
    harfler.forEach((tr, en) => k = k.replaceAll(tr, en));
    return k.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  }

  /// Kutudaki "tablet", "şurup", "damla" gibi kelimelerden türü tahmin eder.
  static IlacTuru? turTahmin(String sade) {
    // Anahtarlar sadelestir() çıktısıyla aynı biçimde (Türkçe karaktersiz).
    const kelimeler = <String, IlacTuru>{
      'efervesan': IlacTuru.efervesan,
      'kapsul': IlacTuru.kapsul,
      'surup': IlacTuru.surup,
      'suspansiyon': IlacTuru.surup,
      'damla': IlacTuru.damla,
      'ampul': IlacTuru.igne,
      'enjeksiyon': IlacTuru.igne,
      'flakon': IlacTuru.igne,
      'insulin': IlacTuru.insulin,
      'inhaler': IlacTuru.sprey,
      'sprey': IlacTuru.sprey,
      'krem': IlacTuru.krem,
      'merhem': IlacTuru.krem,
      'pomad': IlacTuru.krem,
      'jel': IlacTuru.krem,
      'sase': IlacTuru.sase,
      'fitil': IlacTuru.fitil,
      'supozituvar': IlacTuru.fitil,
      'flaster': IlacTuru.bant,
      'tablet': IlacTuru.hap,
    };
    for (final e in kelimeler.entries) {
      if (sade.contains(e.key)) return e.value;
    }
    return null;
  }

  /// "CORASPIN" -> "Coraspin"
  static String _duzgunYaz(String s) {
    if (s.toUpperCase() != s) return s;
    return s
        .split(' ')
        .map((k) => k.isEmpty ? k : k[0] + k.substring(1).toLowerCase())
        .join(' ');
  }
}
