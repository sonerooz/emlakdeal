import 'dart:math';
/// Level/XP/altın kuralları (uygulama ve sunucu ortak).
///
/// Level L'den L+1'e geçiş eşiği: L*100 + fib(min(L,12))*10, fib(1)=1, fib(2)=2, fib(3)=3, fib(4)=5…
/// (1→2: 110, 2→3: 220, 3→4: 330, 4→5: 450). En yüksek level 80.
const maxLevel = 80;

int fib(int n) {
  var a = 1, b = 2; // fib(1)=1, fib(2)=2
  if (n <= 1) return 1;
  for (var i = 2; i < n; i++) {
    final t = a + b;
    a = b;
    b = t;
  }
  return b;
}

/// [level]'den bir sonrakine geçmek için gereken XP.
/// fib terimi 12'de sabitlenir (üstel patlamayı önler): 80. seviyeye toplam ≈ 450 bin XP.
int levelEsigi(int level) => level >= maxLevel ? 0 : level * 100 + fib(level < 12 ? level : 12) * 10;

/// Toplam XP'den level ve o leveldeki ilerleme.
({int level, int levelXp, int esik}) levelHesapla(int toplamXp) {
  var level = 1, kalan = toplamXp;
  while (level < maxLevel && kalan >= levelEsigi(level)) {
    kalan -= levelEsigi(level);
    level++;
  }
  return (level: level, levelXp: kalan, esik: levelEsigi(level));
}

/// Oyun sonu ödülü. [rakip]: rakip sayısı, [zorluk]: bot zorluğu (0-2), online'da 1.
({int xp, int altin}) odul({required bool kazandi, required int rakip, required bool online, int zorluk = 1}) {
  var xp = kazandi ? 100 : 30;
  var altin = kazandi ? 50 : 10;
  xp += (rakip - 1) * (kazandi ? 20 : 5);
  altin += (rakip - 1) * (kazandi ? 10 : 2);
  final carpan = online ? 1.5 : (zorluk == 0 ? 0.7 : zorluk == 2 ? 1.3 : 1.0);
  return (xp: (xp * carpan).round(), altin: (altin * carpan).round());
}

/// Seviye atlama altın ödülü: yeni seviye × 50 (2. seviye 100, 10. seviye 500).
int levelAltinOdulu(int yeniLevel) => yeniLevel * 50;

/// Günün tüm görevlerini bitirme ödülü.
const tumGorevOdulu = (xp: 150, altin: 300);

/// Dükkândaki x2 XP güçlendiricisinin süresi.
const xp2Suresi = Duration(hours: 1);

/// Bot takma adları (nick göstermek için).
const botAdlari = ['Kerem', 'Elif', 'Can', 'Zeynep', 'Mert', 'Defne', 'Emre', 'Nehir', 'Burak', 'Ece', 'Deniz', 'Selin', 'Arda', 'Lara', 'Kaan', 'Mina'];
/// Herkese açık avatarlar: hayvanlar + insanlar.
const avatarlar = ['🦊', '🐻', '🐼', '🦁', '🐯', '🐸', '🐵', '🦄', '🐙', '🦉', '🐧', '🐨', '🐲', '🦋', '🐺', '🦩', '🐘', '😎', '🤠', '🧑', '👩', '👨', '🧔', '👵', '👴', '👧', '🧒'];

/// Dükkândan alınan avatar paketleri: eşya kimliği → avatarlar.
const avatarPaketleri = <String, List<String>>{
  'avatar_paket': ['🐉', '🦅', '🦈', '🐬', '🦖', '🦚', '🦂', '🐆'],
  'avatar_meslek': ['🧑‍💼', '👷', '🕵️', '🧑‍🍳', '🧑‍🚀', '🧑‍⚖️', '🧑‍🎨', '🧑‍🔧'],
  'avatar_emlak': ['🏠', '🏰', '🏦', '💎', '💰', '🎩', '🔑', '🚀'],
  'avatar_efsane': ['🧙', '🦸', '🥷', '🧛', '🧞', '🤴', '👸', '🤖'],
};

/// Bu eşyalara sahip oyuncunun seçebileceği tüm avatarlar.
List<String> kullanilabilirAvatarlar(Iterable<String> esyalar) => [...avatarlar, for (final e in avatarPaketleri.entries) if (esyalar.contains(e.key)) ...e.value];

/// Oyun içi sesler: 0,2,4 erkek; 1,3,5 kadın (klip dosyalarındaki ses sırası).
const sesAdlari = ['Orus', 'Kore', 'Puck', 'Leda', 'Charon', 'Aoede'];
const sesTanimlari = ['kararlı', 'kararlı', 'neşeli', 'genç', 'ağırbaşlı', 'hafif'];
bool sesKadin(int s) => s.isOdd;
const kadinBotAdlari = {'Elif', 'Zeynep', 'Defne', 'Nehir', 'Ece', 'Selin', 'Lara', 'Mina'};
bool kadinAdi(String ad) => kadinBotAdlari.contains(ad);

/// Bot adlarının cinsiyetine göre ses atar; önce insan seslerinden ve birbirinden farklı olanı seçer.
List<int> botSesleri(List<String> adlar, Iterable<int> insanSesleri, [Random? rng]) {
  final r = rng ?? Random();
  final kullanilan = {...insanSesleri};
  final sonuc = <int>[];
  for (final ad in adlar) {
    final kadin = kadinAdi(ad);
    final havuz = [for (var s = 0; s < sesAdlari.length; s++) if (sesKadin(s) == kadin) s]..shuffle(r);
    final secilen = havuz.firstWhere((s) => !kullanilan.contains(s), orElse: () => havuz.first);
    kullanilan.add(secilen);
    sonuc.add(secilen);
  }
  return sonuc;
}
