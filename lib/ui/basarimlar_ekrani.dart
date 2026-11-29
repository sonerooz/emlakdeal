import 'package:flutter/material.dart';
import '../ayarlar.dart';
import '../dil.dart';
import '../basarimlar.dart';
import '../hesap.dart';
import 'guvenlik.dart';

/// Başarımlar ve sunucudaki liderlik tablosu.
class BasarimlarEkrani extends StatefulWidget {
  const BasarimlarEkrani({super.key});
  @override
  State<BasarimlarEkrani> createState() => _BasarimlarEkraniState();
}

class _BasarimlarEkraniState extends State<BasarimlarEkrani> with SingleTickerProviderStateMixin {
  late final _tab = TabController(length: 3, vsync: this);
  Map<String, dynamic>? _hafta;
  String? _haftaHata;
  List<Map<String, dynamic>>? _lider;
  String? _hata;

  @override
  void initState() {
    super.initState();
    _liderlikYukle();
    _haftaYukle();
  }

  Future<void> _haftaYukle() async {
    try {
      final h = await Hesap.o.haftaLiderlik();
      if (!mounted) return;
      setState(() => _hafta = h);
      final o = h['odul'];
      if (o is Map) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(t('🏆 Geçen haftanın ödülü')),
            content: Text(t('Haftayı {sira}. sırada bitirdin ve {altin} altın kazandın!', {'sira': o['sira'], 'altin': o['altin']})),
            actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(t('Harika')))],
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _haftaHata = t('Sunucuya ulaşılamadı.'));
    }
  }

  String _kalan(int sn) {
    final g = sn ~/ 86400, s = (sn % 86400) ~/ 3600, d = (sn % 3600) ~/ 60;
    return g > 0 ? t('{g} gün {s} saat', {'g': g, 's': s}) : t('{s} saat {d} dk', {'s': s, 'd': d});
  }

  Widget _haftaSekmesi() {
    final h = _hafta;
    if (h == null) {
      return Center(child: _haftaHata != null ? Text(sunucuMesaj(_haftaHata!), style: const TextStyle(color: Colors.white70)) : const CircularProgressIndicator(color: Colors.amber));
    }
    final ilk = [for (final e in (h['ilk'] as List)) Map<String, dynamic>.from(e as Map)];
    final ben = h['ben'] is Map ? Map<String, dynamic>.from(h['ben'] as Map) : null;
    final od = Map<String, dynamic>.from(h['oduller'] as Map);
    final odIlk = [for (final x in (od['ilk'] as List)) x as int];
    int odul(int sira) => sira <= odIlk.length ? odIlk[sira - 1] : (sira <= 10 ? od['diger'] as int : 0);
    return RefreshIndicator(
      onRefresh: _haftaYukle,
      child: ListView(padding: const EdgeInsets.all(12), children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.amber.withValues(alpha: 0.5))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('Haftalık yarış · bitmesine {sure}', {'sure': _kalan((h['kalanSaniye'] as num).toInt())}), style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 4),
            Text(t('Her oyun puan kazandırır; online galibiyet en çok puanı verir. Hafta bitince ilk 10 altın alır: 🥇 {a} · 🥈 {b} · 🥉 {c} · 4-10. {d}', {'a': odIlk[0], 'b': odIlk[1], 'c': odIlk[2], 'd': od['diger']}),
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
            if (ben != null) ...[
              const SizedBox(height: 8),
              Text(
                  ben['misafir'] == true
                      ? t('Puanın: {p} · Sıralamaya girmek için giriş yap.', {'p': ben['puan']})
                      : ((ben['sira'] as int) > 0 ? t('Sıran: {s}. · Puanın: {p}', {'s': ben['sira'], 'p': ben['puan']}) : t('Bu hafta henüz oynamadın. İlk oyununla sıralamaya gir!')),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ],
          ]),
        ),
        if (ilk.isEmpty)
          Padding(padding: const EdgeInsets.all(24), child: Text(t('Bu hafta henüz kimse puan almadı. İlk sen ol!'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
        for (var i = 0; i < ilk.length; i++)
          ListTile(
            onTap: () => kullaniciMenusu(context, ilk[i]['nick'] as String, baglam: 'profil'),
            leading: Text(i < 3 ? ['🥇', '🥈', '🥉'][i] : '${i + 1}.', style: TextStyle(color: Colors.white, fontSize: i < 3 ? 24 : 16, fontWeight: FontWeight.w800)),
            title: Text('${ilk[i]['avatar'] ?? ''} ${ilk[i]['nick']}  ·  ${t('Sv')} ${ilk[i]['level']}',
                style: TextStyle(color: ilk[i]['nick'] == Hesap.o.nick ? Colors.amber : Colors.white, fontWeight: FontWeight.w800)),
            subtitle: Text(t('{p} puan · {gal} galibiyet / {oyun} oyun', {'p': ilk[i]['puan'], 'gal': ilk[i]['galibiyet'], 'oyun': ilk[i]['oyun']}), style: const TextStyle(color: Colors.white70)),
            trailing: odul(i + 1) > 0 ? Text('🪙 ${odul(i + 1)}', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.w800)) : null,
          ),
      ]),
    );
  }

  Future<void> _liderlikYukle() async {
    try {
      final l = await Hesap.o.liderlik();
      if (mounted) setState(() => _lider = l);
    } catch (e) {
      if (mounted) setState(() => _hata = t('Sunucuya ulaşılamadı.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = BasarimDurumu.o;
    return Scaffold(
      backgroundColor: const Color(0xFF0F3D25),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F3D25),
        foregroundColor: Colors.white,
        title: Text(t('Başarımlar')),
        bottom: TabBar(controller: _tab, indicatorColor: Colors.amber, labelColor: Colors.amber, unselectedLabelColor: Colors.white70, tabs: [
          Tab(text: t('Rozetler {a}/{b}', {'a': d.acik.length, 'b': basarimlar.length})),
          Tab(text: t('Bu Hafta')),
          Tab(text: t('Tüm Zamanlar')),
        ]),
      ),
      body: TabBarView(controller: _tab, children: [
        ListView(padding: const EdgeInsets.all(12), children: [
          for (final b in basarimlar)
            Opacity(
              opacity: d.acik.contains(b.id) ? 1 : 0.45,
              child: ListTile(
                leading: Text(b.ikon, style: const TextStyle(fontSize: 30)),
                title: Text(b.ad, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                subtitle: Text(b.aciklama, style: const TextStyle(color: Colors.white70)),
                trailing: d.acik.contains(b.id) ? const Icon(Icons.check_circle, color: Colors.amber) : const Icon(Icons.lock_outline, color: Colors.white30),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(t('Seri: {seri} galibiyet · Toplam {oyun} oyun, {gal} galibiyet', {'seri': d.seri, 'oyun': Ayarlar.o.oynanan, 'gal': Ayarlar.o.kazanilan}),
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ),
        ]),
        _haftaSekmesi(),
        _lider == null
            ? Center(child: _hata != null ? Text(sunucuMesaj(_hata!), style: const TextStyle(color: Colors.white70)) : const CircularProgressIndicator(color: Colors.amber))
            : RefreshIndicator(
                onRefresh: _liderlikYukle,
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _lider!.length,
                  itemBuilder: (_, i) {
                    final e = _lider![i];
                    final ben = e['nick'] == Hesap.o.nick;
                    return ListTile(
                      onTap: () => kullaniciMenusu(context, e['nick'] as String, baglam: 'profil'),
                      leading: Text(i < 3 ? ['🥇', '🥈', '🥉'][i] : '${i + 1}.', style: TextStyle(color: Colors.white, fontSize: i < 3 ? 24 : 16, fontWeight: FontWeight.w800)),
                      title: Text('${e['avatar'] ?? ''} ${e['nick']}  ·  ${t('Sv')} ${e['level']}', style: TextStyle(color: ben ? Colors.amber : Colors.white, fontWeight: FontWeight.w800)),
                      subtitle: Text('${t('{xp} XP · {gal} galibiyet / {oyun} oyun', {'xp': e['xp'], 'gal': e['galibiyet'], 'oyun': e['oyun']})}${(e['onlineGalibiyet'] ?? 0) > 0 ? ' · ${t('{n} online', {'n': e['onlineGalibiyet']})}' : ''}', style: const TextStyle(color: Colors.white70)),
                    );
                  },
                ),
              ),
      ]),
    );
  }
}
