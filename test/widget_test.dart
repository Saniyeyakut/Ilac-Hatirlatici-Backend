import 'package:flutter_test/flutter_test.dart';
import 'package:ilac_hatirlatici/models/ilac.dart';
import 'package:ilac_hatirlatici/services/aile_servisi.dart';
import 'package:ilac_hatirlatici/services/anons_metinleri.dart';
import 'package:ilac_hatirlatici/services/depo.dart';
import 'package:ilac_hatirlatici/services/ocr_servisi.dart';
import 'package:ilac_hatirlatici/utils/zaman.dart';

void main() {
  Ilac ornekIlac({List<String> saatler = const ['08:00', '20:00']}) => Ilac(
        id: 1,
        ad: 'Beloc Zok',
        tur: IlacTuru.hap,
        miktar: '1',
        saatler: List.of(saatler),
        aclik: AclikDurumu.tok,
        renk: 0,
        stok: 6,
        olusturma: DateTime(2026, 1, 1),
      );

  test('İlaç JSON\'a çevrilip geri okunabiliyor', () {
    final ilac = ornekIlac();
    final geri = Ilac.fromJson(ilac.toJson());
    expect(geri.ad, 'Beloc Zok');
    expect(geri.tur, IlacTuru.hap);
    expect(geri.aclik, AclikDurumu.tok);
    expect(geri.saatler, ['08:00', '20:00']);
    expect(geri.dozMetni, '1 tablet');
  });

  test('Saat yardımcıları', () {
    expect(saatSesli('08:00'), 'saat 8');
    expect(saatSesli('08:30'), 'saat 8 buçuk');
    expect(GunBolumu.saattenBul('07:00'), GunBolumu.sabah);
    expect(GunBolumu.saattenBul('13:00'), GunBolumu.ogle);
    expect(GunBolumu.saattenBul('22:00'), GunBolumu.gece);
  });

  test('Sesli anons metni ilacın rengini, türünü ve aç/tok bilgisini içeriyor',
      () {
    final m = AnonsMetinleri.dozZamani('Ayşe Teyze', ornekIlac(), '08:00');
    expect(m, contains('Ayşe Teyze, saat 8, sabah'));
    expect(m, contains('Kırmızı renkli hap: Beloc Zok'));
    expect(m, contains('1 tablet alın'));
    expect(m, contains('Tok karnına'));
  });

  test('WhatsApp için telefon numarası biçimi', () {
    expect(AileServisi.uluslararasiNumara('0532 123 45 67'), '905321234567');
    expect(AileServisi.uluslararasiNumara('532 123 45 67'), '905321234567');
  });

  group('OCR: kutudaki yazıdan ilaç bulma', () {
    test('Büyük harfli ASCII yazım hazır listedeki ilaçla eşleşir', () {
      final s = OcrServisi.metniCozumle(
          'CORASPIN 100\n100 mg\n30 enterik kaplı tablet\nBayer', []);
      expect(s.katalogIlaci?.ad, 'Coraspin 100');
      expect(s.onerilenAd, 'Coraspin 100');
      expect(s.tur, IlacTuru.hap);
    });

    test('Türkçe İ harfli yazım da eşleşir', () {
      final s = OcrServisi.metniCozumle('EUTHYROX 50 mcg\nTABLET', []);
      expect(s.katalogIlaci?.ad, 'Euthyrox');
      expect(s.katalogIlaci?.aclik, AclikDurumu.ac);
    });

    test('Daha uzun ad öncelikli: Co-Diovan, Diovan değil', () {
      final s = OcrServisi.metniCozumle('CO-DIOVAN 160/12,5 mg', []);
      expect(s.katalogIlaci?.ad, 'Co-Diovan');
    });

    test('Listede yoksa en büyük yazılı satır önerilir ve tür tahmin edilir',
        () {
      final s = OcrServisi.metniCozumle(
        'ILACIMAX\n200 mg/5 ml\nOral süspansiyon hazırlamak için toz',
        [('ILACIMAX', 80), ('200 mg/5 ml', 30), ('Oral süspansiyon', 20)],
      );
      expect(s.katalogIlaci, isNull);
      expect(s.onerilenAd, 'Ilacimax');
      expect(s.tur, IlacTuru.surup);
    });

    test('Yazı yoksa bulunamadı döner', () {
      final s = OcrServisi.metniCozumle('', []);
      expect(s.bulundu, isFalse);
    });
  });

  test('Doz işaretleme, stok ve uyum hesabı', () async {
    final d = IlacDeposu();
    d.ilaclar = [ornekIlac()];
    final dun = DateTime.now().subtract(const Duration(days: 1));
    final simdi = DateTime.now();

    final dunDozlari = d.gununDozlari(dun);
    expect(dunDozlari.length, 2);

    await d.dozIsaretle(dunDozlari[0], DozDurumu.alindi);
    expect(d.ilaclar.first.stok, 5); // 6 -> 5

    final u = d.gunUyumu(dun, simdi);
    expect(u.planlanan, 2);
    expect(u.alinan, 1);
    expect(u.kacirilan, 1);
    expect(u.yuzde, 50);

    // Geri alınca stok geri gelir
    await d.dozGeriAl(d.gununDozlari(dun)[0]);
    expect(d.ilaclar.first.stok, 6);
  });
}
