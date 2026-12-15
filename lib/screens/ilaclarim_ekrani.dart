import 'package:flutter/material.dart';

import '../models/ilac.dart';
import '../services/anons_metinleri.dart';
import '../services/depo.dart';
import '../tema.dart';
import '../utils/zaman.dart';
import '../widgets/ortak.dart';
import 'ilac_form_ekrani.dart';

/// Kayıtlı ilaçların listesi; ekleme, düzenleme ve silme.
class IlaclarimEkrani extends StatelessWidget {
  const IlaclarimEkrani({super.key});

  void _formAc(BuildContext context, [Ilac? ilac]) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => IlacFormEkrani(ilac: ilac)),
    );
  }

  Future<void> _sil(BuildContext context, Ilac ilac) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${ilac.ad} silinsin mi?'),
        content: const Text(
            'Bu ilacın hatırlatmaları kapanacak. Geçmiş kayıtlar silinmez.',
            style: TextStyle(fontSize: 18)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgeç', style: TextStyle(fontSize: 18))),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: Renkler.gecikti,
                  minimumSize: const Size(100, 48)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sil')),
        ],
      ),
    );
    if (onay == true) await depo.ilacSil(ilac.id);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: depo,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('İlaçlarım')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _formAc(context),
          icon: const Icon(Icons.add, size: 32),
          label: const Text('İLAÇ EKLE',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
        body: depo.ilaclar.isEmpty
            ? Center(
                child: BosDurum(
                  resim: '💊',
                  yazi: 'İlk ilacınızı ekleyin.\nAşağıdaki “İLAÇ EKLE” düğmesine dokunun.',
                ),
              )
            : ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 100),
                children: [
                  for (final ilac in depo.ilaclar)
                    Card(
                      child: InkWell(
                        borderRadius:
                            BorderRadius.circular(Tema.kenarYuvarlak),
                        onTap: () => _formAc(context, ilac),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  IlacSimgesi(ilac: ilac),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(ilac.ad,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleLarge),
                                        Text(
                                            '${ilac.tur.ad} • ${ilac.dozMetni}',
                                            style: const TextStyle(
                                                fontSize: 18,
                                                color: Renkler.soluk)),
                                      ],
                                    ),
                                  ),
                                  DinleButonu(
                                      metin: () =>
                                          AnonsMetinleri.ilacTanit(ilac)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  for (final s in ilac.saatler)
                                    Chip(
                                      label: Text(
                                          '${GunBolumu.saattenBul(s).resim} $s',
                                          style:
                                              const TextStyle(fontSize: 18)),
                                    ),
                                  if (ilac.aclik != AclikDurumu.farketmez)
                                    Chip(
                                        label: Text(
                                            '${ilac.aclik.resim} ${ilac.aclik.ad}',
                                            style: const TextStyle(
                                                fontSize: 16))),
                                ],
                              ),
                              if (ilac.stok != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  ilac.stokAz
                                      ? '⚠️ Az kaldı: ${ilac.stok} adet'
                                      : '📦 Kalan: ${ilac.stok} adet',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: ilac.stokAz
                                          ? Renkler.uyari
                                          : Renkler.soluk),
                                ),
                              ],
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _formAc(context, ilac),
                                    icon: const Icon(Icons.edit),
                                    label: const Text('Düzenle',
                                        style: TextStyle(fontSize: 18)),
                                  ),
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                        foregroundColor: Renkler.gecikti),
                                    onPressed: () => _sil(context, ilac),
                                    icon: const Icon(Icons.delete),
                                    label: const Text('Sil',
                                        style: TextStyle(fontSize: 18)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
