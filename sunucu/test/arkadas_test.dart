import 'package:test/test.dart';

import '../bin/db.dart';

void main() {
  test('istek -> kabul -> karşılıklı; ret isteği siler', () {
    final db = Db(':memory:');
    final a = db.sosyal('google', 'g-a', nick: 'Ayse').id!;
    final b = db.sosyal('google', 'g-b', nick: 'Burak').id!;
    final c = db.sosyal('google', 'g-c', nick: 'Cem').id!;

    expect(db.arkadasEkle(a, 'Burak'), isNull);
    expect(db.arkadasIstekleri(b).map((e) => e['nick']), ['Ayse']);
    expect(db.profil(b)['arkadasIstek'], 1);
    expect(db.arkadasIstekleri(a), isEmpty);
    expect(db.oyuncuProfil(a, 'Burak')!['iliski'], 'giden');
    expect(db.oyuncuProfil(b, 'Ayse')!['iliski'], 'gelen');
    expect(db.arkadaslar(a).single['karsilikli'], isFalse);

    expect(db.arkadasEkle(b, 'Ayse'), isNull); // kabul
    expect(db.arkadasIstekleri(b), isEmpty);
    expect(db.oyuncuProfil(a, 'Burak')!['iliski'], 'arkadas');
    expect(db.arkadaslar(a).single['karsilikli'], isTrue);

    expect(db.arkadasEkle(c, 'Ayse'), isNull);
    expect(db.arkadasIstekleri(a).map((e) => e['nick']), ['Cem']);
    db.arkadasReddet(a, 'Cem');
    expect(db.arkadasIstekleri(a), isEmpty);
    expect(db.oyuncuProfil(c, 'Ayse')!['iliski'], '');
    expect(db.arkadaslar(c), isEmpty);
  });

  test('oyuncu profili: sayılar, rozetler, kendisi ve olmayan oyuncu', () {
    final db = Db(':memory:');
    final a = db.sosyal('google', 'g-a', nick: 'Ayse').id!;
    final b = db.sosyal('google', 'g-b', nick: 'Burak').id!;
    db.sonuc(b, kazandi: true, rakip: 1, online: true, altinVer: false);
    db.sonuc(b, kazandi: false, rakip: 1, online: false, altinVer: false);
    db.basarimEkle(b, 'ilk_galibiyet');
    final p = db.oyuncuProfil(a, 'Burak')!;
    expect((p['oyun'], p['galibiyet'], p['onlineGalibiyet'], p['haftaPuan']), (2, 1, 1, 27));
    expect(p['basarimlar'], ['ilk_galibiyet']);
    expect(p.containsKey('id'), isFalse);
    expect(p.containsKey('eposta'), isFalse);
    expect(db.oyuncuProfil(a, 'Ayse')!['iliski'], 'ben');
    expect(db.oyuncuProfil(a, 'Yok Boyle'), isNull);
  });
}
