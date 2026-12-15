import '../models/ilac.dart';
import '../utils/zaman.dart';

/// Sesli anonsta okunacak cümleler.
/// Okuma yazma bilmeyen yaşlı kullanıcılar için kısa, sade ve
/// hapın rengi / türü gibi ayırt edici bilgilerle kurulur.
class AnonsMetinleri {
  static String _hitap(String isim) => isim.trim().isEmpty ? '' : '${isim.trim()}, ';

  /// "Ayşe Teyze, saat 8, sabah ilacınızın zamanı geldi.
  ///  Kırmızı renkli hap: Tansiyon ilacı. 1 tablet alın. Tok karnına, yemekten sonra."
  static String dozZamani(String isim, Ilac ilac, String saat) {
    final bolum = GunBolumu.saattenBul(saat).ad.toLowerCase();
    final parcalar = <String>[
      '${_hitap(isim)}${saatSesli(saat)}, $bolum ilacınızın zamanı geldi.',
      '${_buyukHarf(ilac.renkAdi)} renkli ${ilac.tur.sesliAd}: ${ilac.ad}.',
      '${ilac.miktar} ${ilac.tur.birim} alın.',
      if (ilac.aclik.sesli.isNotEmpty) '${_buyukHarf(ilac.aclik.sesli)}.',
      if (ilac.not.trim().isNotEmpty) '${ilac.not.trim()}.',
    ];
    return parcalar.join(' ');
  }

  /// İlaç kartındaki "Dinle" düğmesi için.
  static String ilacTanit(Ilac ilac) {
    final saatler = ilac.saatler.map(saatSesli).join(', ');
    final parcalar = <String>[
      '${ilac.ad}.',
      '${_buyukHarf(ilac.renkAdi)} renkli ${ilac.tur.sesliAd}.',
      'Her seferinde ${ilac.miktar} ${ilac.tur.birim}.',
      'Günde ${ilac.saatler.length} kez: $saatler.',
      if (ilac.aclik.sesli.isNotEmpty) '${_buyukHarf(ilac.aclik.sesli)}.',
      if (ilac.stok != null) '${ilac.stok} tane kaldı.',
    ];
    return parcalar.join(' ');
  }

  /// Ana ekranda büyük "Bugünü Dinle" düğmesi için.
  static String gunOzeti(
    String isim, {
    required int toplam,
    required int alinan,
    required List<PlanliDoz> gecikenler,
    PlanliDoz? sonraki,
  }) {
    if (toplam == 0) {
      return '${_hitap(isim)}bugün için kayıtlı ilacınız yok.';
    }
    final parcalar = <String>[
      '${_hitap(isim)}bugün $toplam ilacınız var.',
      alinan == 0
          ? 'Henüz hiç ilaç almadınız.'
          : alinan == toplam
              ? 'Hepsini aldınız. Aferin!'
              : '$alinan tanesini aldınız.',
    ];
    for (final g in gecikenler) {
      parcalar.add(
          'Dikkat! ${saatSesli(g.saat)} ilacınız ${g.ilac.ad} alınmadı.');
    }
    if (sonraki != null && alinan < toplam) {
      parcalar.add('Sıradaki ilacınız ${saatSesli(sonraki.saat)}, '
          '${sonraki.ilac.ad}, ${sonraki.ilac.miktar} ${sonraki.ilac.tur.birim}.');
    }
    return parcalar.join(' ');
  }

  static String alindi(Ilac ilac) {
    final stokCumlesi =
        ilac.stokAz ? ' ${stokAz(ilac)}' : '';
    return 'Aferin, ${ilac.ad} alındı.$stokCumlesi';
  }

  static String atlandi(Ilac ilac) => 'Tamam, ${ilac.ad} bu sefer atlandı.';

  static String ertelendi(Ilac ilac, int dakika) =>
      'Tamam, $dakika dakika sonra tekrar hatırlatacağım.';

  static String stokAz(Ilac ilac) =>
      'Dikkat, ${ilac.ad} azaldı. ${ilac.stok} tane kaldı. '
      'Eczaneye gitmeyi unutmayın.';

  static String _buyukHarf(String s) {
    if (s.isEmpty) return s;
    final ilk = s[0] == 'i' ? 'İ' : s[0].toUpperCase();
    return ilk + s.substring(1);
  }
}
