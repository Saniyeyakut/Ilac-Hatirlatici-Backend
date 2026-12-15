import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/ilac.dart';
import '../services/aile_servisi.dart';
import '../services/anons_metinleri.dart';
import '../services/depo.dart';
import '../services/ses_servisi.dart';
import '../tema.dart';
import '../utils/zaman.dart';
import '../widgets/ortak.dart';

/// Ana ekran: bugünün ilaçları, sıradaki doz, sesli özet ve aile düğmeleri.
class AnaEkran extends StatelessWidget {
  final VoidCallback ilacEkleSekmesineGit;
  const AnaEkran({super.key, required this.ilacEkleSekmesineGit});

  String _selam(DateTime s) {
    if (s.hour >= 5 && s.hour < 12) return 'Günaydın';
    if (s.hour >= 12 && s.hour < 18) return 'İyi günler';
    return 'İyi akşamlar';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: depo,
      builder: (context, _) {
        final simdi = DateTime.now();
        final dozlar = depo.gununDozlari(simdi);
        final alinan =
            dozlar.where((d) => d.kayit?.durum == DozDurumu.alindi).length;
        final gecikenler = dozlar.where((d) => d.gecikti(simdi)).toList();
        final sonraki = depo.sonrakiDoz(simdi);
        final isim = depo.ayarlar.kullaniciAdi;

        String ozet() => AnonsMetinleri.gunOzeti(isim,
            toplam: dozlar.length,
            alinan: alinan,
            gecikenler: gecikenler,
            sonraki: sonraki);

        return Scaffold(
          appBar: AppBar(title: const Text('💊 İlaç Hatırlatıcı')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              // Selamlama + tarih
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                child: Text(
                  '${_selam(simdi)}${isim.isEmpty ? '' : ', $isim'} 👋',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  DateFormat('d MMMM y, EEEE', 'tr_TR').format(simdi),
                  style: const TextStyle(fontSize: 18, color: Renkler.soluk),
                ),
              ),
              const SizedBox(height: 12),

              // Büyük "Bugünü Dinle" düğmesi
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: FilledButton.icon(
                  onPressed: () => SesServisi.konus(ozet()),
                  icon: const Icon(Icons.volume_up_rounded, size: 34),
                  label: const Text('BUGÜNÜ SESLİ DİNLE'),
                ),
              ),

              // İlerleme
              if (dozlar.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Bugün: $alinan / ${dozlar.length} ilaç alındı',
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: alinan / dozlar.length,
                            minHeight: 18,
                            color: Renkler.alindi,
                            backgroundColor: Colors.black12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Sıradaki doz
              if (sonraki != null)
                Card(
                  color: Renkler.bekliyor.withValues(alpha: 0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        IlacSimgesi(ilac: sonraki.ilac, boyut: 72),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('SIRADAKİ İLAÇ',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Renkler.bekliyor)),
                              Text(
                                  '${GunBolumu.saattenBul(sonraki.saat).resim} ${sonraki.saat}  •  ${sonraki.ilac.ad}',
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              Text(
                                  '${sureYaz(sonraki.zaman.difference(simdi))} sonra',
                                  style: const TextStyle(fontSize: 18)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Kaçırılan doz uyarısı + aileye haber
              if (gecikenler.isNotEmpty)
                Card(
                  color: Renkler.gecikti.withValues(alpha: 0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '⚠️ ${gecikenler.length} ilaç zamanında alınmadı!',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Renkler.gecikti),
                        ),
                        if (depo.ayarlar.aileVar) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => aileyeHaberVerPenceresi(
                              context,
                              mesaj: AileServisi.kacirildiMesaji(gecikenler),
                              dozlar: gecikenler,
                            ),
                            icon: const Icon(Icons.family_restroom),
                            label: const Text('Aileme haber ver'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

              // Bugünün dozları
              if (depo.ilaclar.isEmpty)
                BosDurum(
                  resim: '💊',
                  yazi: 'Henüz ilaç eklemediniz.',
                  dugme: FilledButton.icon(
                    onPressed: ilacEkleSekmesineGit,
                    icon: const Icon(Icons.add, size: 30),
                    label: const Text('İLAÇ EKLE'),
                  ),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: Text('Bugünkü ilaçlarım',
                      style: Theme.of(context).textTheme.titleLarge),
                ),
                for (final d in dozlar) DozKarti(doz: d),
              ],

              // Yakınımı ara
              if (depo.ayarlar.aileVar)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                              backgroundColor: Renkler.uyari),
                          onPressed: AileServisi.ara,
                          icon: const Icon(Icons.call, size: 30),
                          label: Text(
                              '${depo.ayarlar.aileAdi.isEmpty ? 'YAKINIMI' : depo.ayarlar.aileAdi.toUpperCase()} ARA'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        iconSize: 34,
                        tooltip: 'Bugünün durumunu aileme gönder',
                        onPressed: () => aileyeHaberVerPenceresi(context,
                            baslik: 'Bugünkü durumu gönder',
                            mesaj: AileServisi.gunDurumuMesaji(simdi)),
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
