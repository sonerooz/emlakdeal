import 'package:test/test.dart';

import '../bin/db.dart';

void main() {
  test('bilet: erken sonuç reddedilir, süre dolunca bir kez kullanılır, ayarlar biletten gelir', () {
    final db = Db(':memory:');
    final a = db.misafir('cihaz-a-0123456789abcdef').id;
    final b = db.misafir('cihaz-b-0123456789abcdef').id;
    final bilet = db.biletAc(a, rakip: 3, zorluk: 2);
    expect(db.biletKullan(a, bilet).hata, 'erken');
    expect(db.biletKullan(b, bilet).hata, 'yok', reason: 'başkasının bileti kullanılamaz');
    final eski = DateTime.now().toUtc().subtract(const Duration(seconds: Db.biletEnAzSaniye + 5)).toIso8601String();
    db.testSql("UPDATE biletler SET baslangic = '$eski'");
    final r = db.biletKullan(a, bilet);
    expect(r.hata, isNull);
    expect((r.rakip, r.zorluk), (3, 2));
    expect(db.biletKullan(a, bilet).hata, 'yok', reason: 'ikinci kez kullanılamaz');
  });

  test('oyuncu başına en çok 5 açık bilet', () {
    final db = Db(':memory:');
    final a = db.misafir('cihaz-a-0123456789abcdef').id;
    for (var i = 0; i < 9; i++) {
      db.biletAc(a, rakip: 1, zorluk: 1);
    }
    expect(db.testSayi('SELECT count(*) FROM biletler'), 5);
  });

  test('başarımlar: yalnız bilinenler eklenir ve listelenir', () {
    final db = Db(':memory:');
    final a = db.sosyal('google', 'g-a', nick: 'Ayse').id!;
    for (final x in ['ilk_galibiyet', 'seri', 'uydurma_rozet']) {
      if (Db.bilinenBasarimlar.contains(x)) db.basarimEkle(a, x);
    }
    expect(db.basarimListe(a)..sort(), ['ilk_galibiyet', 'seri']);
    expect(db.profil(a)['basarimlar'], hasLength(2));
  });
}
