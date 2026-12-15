import 'dart:async';

import 'package:flutter/material.dart';

import '../services/aile_servisi.dart';
import '../services/anons_metinleri.dart';
import '../services/bildirim_servisi.dart';
import '../services/depo.dart';
import '../services/ses_servisi.dart';
import '../utils/zaman.dart';
import '../widgets/ortak.dart';
import 'ana_ekran.dart';
import 'ayarlar_ekrani.dart';
import 'ilaclarim_ekrani.dart';
import 'istatistik_ekrani.dart';
import 'takvim_ekrani.dart';

/// Alt menülü ana iskelet: Ana Ekran, İlaçlarım, Takvim, İstatistik, Ayarlar.
///
/// Ayrıca uygulama açıkken:
///  - ilaç saatinden 10 dk önce ve tam saatinde SESLİ ANONS yapar,
///  - bildirime dokunularak açılınca o ilacı sesli okur,
///  - kaçırılan doz varsa aileye haber vermeyi önerir.
class AnaIskelet extends StatefulWidget {
  const AnaIskelet({super.key});

  @override
  State<AnaIskelet> createState() => _AnaIskeletState();
}

class _AnaIskeletState extends State<AnaIskelet> with WidgetsBindingObserver {
  int _sekme = 0;
  Timer? _zamanlayici;
  final Set<String> _anonsYapilanlar = {};
  bool _aileSorusuAcik = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    BildirimServisi.bildirimeDokunuldu = _bildirimAcildi;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await BildirimServisi.izinIste();
      final p = await BildirimServisi.acilisBildirimi();
      if (p != null) {
        _bildirimAcildi(p);
      } else {
        _kontrolEt();
      }
    });
    _zamanlayici =
        Timer.periodic(const Duration(seconds: 30), (_) => _kontrolEt());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _zamanlayici?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {}); // ekranı güncelle (saat ilerlemiş olabilir)
      _kontrolEt();
    }
  }

  /// Bildirime dokunuldu: ana ekrana geç ve o ilacı sesli oku.
  void _bildirimAcildi(String payload) {
    final parca = payload.split('|');
    if (parca.length != 2) return;
    final doz = depo.dozBul(int.tryParse(parca[0]) ?? -1, DateTime.now(), parca[1]);
    setState(() => _sekme = 0);
    if (doz != null) {
      SesServisi.konus(AnonsMetinleri.dozZamani(
          depo.ayarlar.kullaniciAdi, doz.ilac, doz.saat));
    }
  }

  /// Her 30 saniyede bir: anons zamanı geldi mi, kaçırılan doz var mı?
  void _kontrolEt() {
    if (!mounted) return;
    final simdi = DateTime.now();

    if (depo.ayarlar.otomatikSes) {
      for (final d in depo.gununDozlari(simdi)) {
        if (!d.bekliyor) continue;
        final anahtar = '${d.ilac.id}|${gunAnahtari(simdi)}|${d.saat}';
        final fark = d.zaman.difference(simdi).inSeconds;

        // Tam saatinde (0–90 sn içinde)
        if (fark <= 0 && fark > -90 && _anonsYapilanlar.add('$anahtar|tam')) {
          SesServisi.konus(AnonsMetinleri.dozZamani(
              depo.ayarlar.kullaniciAdi, d.ilac, d.saat));
          break;
        }
        // 10 dakika önce
        final onceSn = BildirimServisi.onceDakika * 60;
        if (fark <= onceSn &&
            fark > onceSn - 90 &&
            _anonsYapilanlar.add('$anahtar|once')) {
          SesServisi.konus('${BildirimServisi.onceDakika} dakika sonra '
              '${d.ilac.ad} ilacınızı alacaksınız. '
              '${d.ilac.miktar} ${d.ilac.tur.birim}.');
          break;
        }
      }
    }

    final kacanlar = depo.aileyeBildirilecekler(simdi);
    if (kacanlar.isNotEmpty && !_aileSorusuAcik) {
      _aileSorusuAcik = true;
      aileyeHaberVerPenceresi(
        context,
        baslik: 'İlaç kaçırıldı. Ailenize haber verilsin mi?',
        mesaj: AileServisi.kacirildiMesaji(kacanlar),
        dozlar: kacanlar,
      ).whenComplete(() => _aileSorusuAcik = false);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final sayfalar = [
      AnaEkran(ilacEkleSekmesineGit: () => setState(() => _sekme = 1)),
      const IlaclarimEkrani(),
      const TakvimEkrani(),
      const IstatistikEkrani(),
      const AyarlarEkrani(),
    ];
    return ListenableBuilder(
      listenable: depo,
      builder: (context, _) => Scaffold(
        body: IndexedStack(index: _sekme, children: sayfalar),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _sekme,
          onDestinationSelected: (i) => setState(() => _sekme = i),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Ana Ekran'),
            NavigationDestination(
                icon: Icon(Icons.medication_outlined),
                selectedIcon: Icon(Icons.medication),
                label: 'İlaçlarım'),
            NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: 'Takvim'),
            NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart),
                label: 'İstatistik'),
            NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Ayarlar'),
          ],
        ),
      ),
    );
  }
}
