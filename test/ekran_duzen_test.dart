import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:emlakdeal/ui/game_screen.dart';

/// Gerçek font ölçüleriyle (Roboto ≈ SF) oyun ekranı telefon ve iPad boyutlarında taşmamalı.
Future<void> _fontlar() async {
  final kok = Platform.environment['FLUTTER_ROOT'] ?? '${Platform.environment['HOME']}/development/flutter';
  final d = Directory('$kok/bin/cache/artifacts/material_fonts');
  if (!d.existsSync()) return;
  final roboto = FontLoader('Roboto');
  for (final f in d.listSync().whereType<File>().where((f) => f.path.contains('Roboto-') && f.path.endsWith('.ttf'))) {
    roboto.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  }
  await roboto.load();
  final ikon = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(File('${d.path}/MaterialIcons-Regular.otf').readAsBytesSync().buffer)));
  await ikon.load();
}

void main() {
  setUpAll(_fontlar);
  for (final (ad, boyut) in [('iphone69', Size(440, 956)), ('iphone_se', Size(375, 667)), ('ipad11', Size(834, 1194)), ('ipad13', Size(1032, 1376))]) {
    for (final bot in [1, 3]) {
      testWidgets('oyun ekrani tasmaz: $ad, $bot bot', (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = boyut * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final tasmalar = <String>[];
        final eski = FlutterError.onError;
        addTearDown(() => FlutterError.onError = eski);
        FlutterError.onError = (d) {
          final m = d.exceptionAsString();
          if (m.contains('overflowed')) tasmalar.add('$m @ ${d.informationCollector?.call().take(2).join(' ')}');
        };
        await tester.pumpWidget(MaterialApp(theme: ThemeData(fontFamily: 'Roboto'), home: GameScreen(botSayisi: bot)));
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        if (Platform.environment['DUZEN_GOLDEN'] == '1') {
          await expectLater(find.byType(GameScreen), matchesGoldenFile('duzen/${ad}_$bot.png'));
        }
        FlutterError.onError = eski;
        expect(tasmalar, isEmpty);
        // botun bekleyen zamanlayıcıları test dışı: ağacı kapat, süreleri boşalt, artık hataları yut
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(minutes: 1));
        while (tester.takeException() != null) {}
      });
    }
  }
}
