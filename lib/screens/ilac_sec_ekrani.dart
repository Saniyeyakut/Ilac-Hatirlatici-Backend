import 'package:flutter/material.dart';

import '../data/ilac_katalogu.dart';
import '../tema.dart';

/// Günlük hayatta kullanılan ilaçlar listesinden arayarak seçim.
/// Seçilen [KatalogIlaci] geri döner.
class IlacSecEkrani extends StatefulWidget {
  const IlacSecEkrani({super.key});

  @override
  State<IlacSecEkrani> createState() => _IlacSecEkraniState();
}

class _IlacSecEkraniState extends State<IlacSecEkrani> {
  String _arama = '';

  @override
  Widget build(BuildContext context) {
    final aranan = _arama.toLowerCase();
    final sonuc = ilacKatalogu
        .where((i) =>
            aranan.isEmpty ||
            i.ad.toLowerCase().contains(aranan) ||
            i.grup.toLowerCase().contains(aranan))
        .toList();

    // Kullanım alanına göre grupla.
    final gruplar = <String, List<KatalogIlaci>>{};
    for (final i in sonuc) {
      gruplar.putIfAbsent(i.grup, () => []).add(i);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('İlaç seç')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              autofocus: false,
              style: const TextStyle(fontSize: 20),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search, size: 30),
                labelText: 'İlaç adı veya ne için (ör. tansiyon)',
              ),
              onChanged: (v) => setState(() => _arama = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Doz ve saati her zaman doktorunuzun söylediği gibi girin.',
              style: TextStyle(fontSize: 15, color: Renkler.soluk),
            ),
          ),
          Expanded(
            child: gruplar.isEmpty
                ? const Center(
                    child: Text('Bulunamadı. Geri dönüp adını kendiniz yazın.',
                        style: TextStyle(fontSize: 18)))
                : ListView(
                    children: [
                      for (final g in gruplar.entries) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                          child: Text(
                              '${grupSimgeleri[g.key] ?? '💊'}  ${g.key}',
                              style: Theme.of(context).textTheme.titleLarge),
                        ),
                        for (final i in g.value)
                          ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 24),
                            leading: Text(i.tur.resim,
                                style: const TextStyle(fontSize: 32)),
                            title: Text(i.ad,
                                style: const TextStyle(fontSize: 20)),
                            subtitle: Text(i.tur.ad,
                                style: const TextStyle(fontSize: 16)),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.pop(context, i),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
