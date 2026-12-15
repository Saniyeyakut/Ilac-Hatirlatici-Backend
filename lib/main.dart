import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'screens/ana_iskelet.dart';
import 'services/aile_servisi.dart';
import 'services/bildirim_servisi.dart';
import 'services/depo.dart';
import 'services/ses_servisi.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  await depo.yukle();
  await BildirimServisi.baslat();
  await SesServisi.baslat(hiz: depo.ayarlar.sesHizi);
  // Hatırlatmaları her açılışta yeniden kur (telefon saati / ilaç değişmiş olabilir).
  await BildirimServisi.tumunuKur(depo.ilaclar,
      isim: depo.ayarlar.kullaniciAdi);
  await AileServisi.smsIzniKontrol();
  await AileServisi.otomatikKontrolleriKur();
  runApp(const IlacHatirlaticiUygulamasi());
}

class IlacHatirlaticiUygulamasi extends StatelessWidget {
  const IlacHatirlaticiUygulamasi({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: depo,
      builder: (context, _) => MaterialApp(
        title: 'İlaç Hatırlatıcı',
        debugShowCheckedModeBanner: false,
        theme: Tema.acik,
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        // Ayarlardaki yazı boyutu tüm uygulamaya uygulanır.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(depo.ayarlar.yaziBoyutu),
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        ),
        home: const AnaIskelet(),
      ),
    );
  }
}
