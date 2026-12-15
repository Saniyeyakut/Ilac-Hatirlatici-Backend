import 'package:flutter/material.dart';

import '../models/ilac.dart';
import '../services/aile_servisi.dart';
import '../services/anons_metinleri.dart';
import '../services/bildirim_servisi.dart';
import '../services/depo.dart';
import '../services/ses_servisi.dart';
import '../tema.dart';
import '../utils/zaman.dart';

/// İlacın renkli yuvarlak resmi (okuma bilmeyenler ilacı rengiyle tanır).
class IlacSimgesi extends StatelessWidget {
  final Ilac ilac;
  final double boyut;
  const IlacSimgesi({super.key, required this.ilac, this.boyut = 64});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boyut,
      height: boyut,
      decoration: BoxDecoration(
        color: ilac.renkDegeri.withValues(alpha: 0.18),
        shape: BoxShape.circle,
        border: Border.all(color: ilac.renkDegeri, width: 4),
      ),
      alignment: Alignment.center,
      child: Text(ilac.tur.resim, style: TextStyle(fontSize: boyut * 0.5)),
    );
  }
}

/// Hoparlör düğmesi: dokununca metni sesli okur.
class DinleButonu extends StatelessWidget {
  final String Function() metin;
  final double boyut;
  const DinleButonu({super.key, required this.metin, this.boyut = 36});

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      tooltip: 'Sesli dinle',
      iconSize: boyut,
      onPressed: () => SesServisi.konus(metin()),
      icon: const Icon(Icons.volume_up_rounded),
    );
  }
}

/// Bir dozun kartı: büyük resim, saat, durum ve büyük ALDIM / ATLA düğmeleri.
class DozKarti extends StatelessWidget {
  final PlanliDoz doz;
  final bool isaretlenebilir; // gelecek günler için kapalı
  const DozKarti({super.key, required this.doz, this.isaretlenebilir = true});

  @override
  Widget build(BuildContext context) {
    final simdi = DateTime.now();
    final ilac = doz.ilac;
    final bolum = GunBolumu.saattenBul(doz.saat);

    final (Color renk, String durumYazi, IconData durumIkon) =
        switch (doz.kayit?.durum) {
      DozDurumu.alindi => (Renkler.alindi, 'ALINDI', Icons.check_circle),
      DozDurumu.atlandi => (Renkler.atlandi, 'ATLANDI', Icons.skip_next),
      null when doz.gecikti(simdi) =>
        (Renkler.gecikti, 'ALINMADI!', Icons.error),
      null => (Renkler.bekliyor, 'BEKLİYOR', Icons.schedule),
    };

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Tema.kenarYuvarlak),
        side: BorderSide(color: renk, width: 3),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IlacSimgesi(ilac: ilac),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${bolum.resim} ${doz.saat}',
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.bold)),
                      Text(ilac.ad,
                          style: Theme.of(context).textTheme.titleLarge),
                      Text(
                        '${ilac.dozMetni}'
                        '${ilac.aclik == AclikDurumu.farketmez ? '' : '  ${ilac.aclik.resim} ${ilac.aclik.ad}'}',
                        style: const TextStyle(
                            fontSize: 18, color: Renkler.soluk),
                      ),
                    ],
                  ),
                ),
                DinleButonu(
                  metin: () => AnonsMetinleri.dozZamani(
                      depo.ayarlar.kullaniciAdi, ilac, doz.saat),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(durumIkon, color: renk, size: 28),
                const SizedBox(width: 6),
                Text(durumYazi,
                    style: TextStyle(
                        color: renk,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const Spacer(),
                if (doz.kayit != null && isaretlenebilir)
                  TextButton.icon(
                    onPressed: () => depo.dozGeriAl(doz),
                    icon: const Icon(Icons.undo),
                    label: const Text('Geri al'),
                  ),
              ],
            ),
            if (doz.kayit == null && isaretlenebilir) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: Renkler.alindi),
                      onPressed: () async {
                        await depo.dozIsaretle(doz, DozDurumu.alindi);
                        await SesServisi.konus(AnonsMetinleri.alindi(ilac));
                      },
                      icon: const Icon(Icons.check, size: 30),
                      label: const Text('ALDIM'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      onPressed: () async {
                        await depo.dozIsaretle(doz, DozDurumu.atlandi);
                        await SesServisi.konus(AnonsMetinleri.atlandi(ilac));
                      },
                      child: const Text('ATLA'),
                    ),
                  ),
                ],
              ),
              if (!doz.zaman.isAfter(simdi))
                TextButton.icon(
                  onPressed: () async {
                    await BildirimServisi.ertele(ilac, doz.saat);
                    await SesServisi.konus(
                        AnonsMetinleri.ertelendi(ilac, 10));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('10 dakika sonra tekrar hatırlatılacak')));
                    }
                  },
                  icon: const Icon(Icons.snooze),
                  label: const Text('10 dk sonra hatırlat',
                      style: TextStyle(fontSize: 18)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Aileye WhatsApp veya SMS ile haber verme penceresi.
Future<void> aileyeHaberVerPenceresi(
  BuildContext context, {
  required String mesaj,
  List<PlanliDoz> dozlar = const [],
  String baslik = 'Ailenize haber verilsin mi?',
}) async {
  if (!depo.ayarlar.aileVar) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Önce Ayarlar\'dan bir yakınınızın telefonunu ekleyin')));
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('👨‍👩‍👧 $baslik',
                style: Theme.of(ctx).textTheme.titleLarge,
                textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: Renkler.arkaPlan,
                  borderRadius: BorderRadius.circular(12)),
              child: Text(mesaj, style: const TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366)),
              onPressed: () async {
                Navigator.pop(ctx);
                await AileServisi.whatsappGonder(mesaj);
                await depo.aileyeHaberVerildi(dozlar);
              },
              icon: const Icon(Icons.chat),
              label: const Text('WhatsApp ile gönder'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await AileServisi.smsGonder(mesaj);
                await depo.aileyeHaberVerildi(dozlar);
              },
              icon: const Icon(Icons.sms),
              label: const Text('SMS ile gönder'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await AileServisi.ara();
              },
              icon: const Icon(Icons.call),
              label: Text('${depo.ayarlar.aileAdi.isEmpty ? 'Yakınımı' : depo.ayarlar.aileAdi} ara'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                depo.aileyeHaberVerildi(dozlar);
              },
              child: const Text('Şimdi değil', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Liste boşken gösterilen büyük, resimli mesaj.
class BosDurum extends StatelessWidget {
  final String resim;
  final String yazi;
  final Widget? dugme;
  const BosDurum(
      {super.key, required this.resim, required this.yazi, this.dugme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(resim, style: const TextStyle(fontSize: 72)),
          const SizedBox(height: 12),
          Text(yazi,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge),
          if (dugme != null) ...[const SizedBox(height: 20), dugme!],
        ],
      ),
    );
  }
}
