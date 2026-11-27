import 'package:emlakdeal/ui/guvenlik.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final boyut in const [Size(320, 568), Size(430, 932)]) {
    testWidgets('koşullar işaretlenmeden kabul edilemez (${boyut.width.toInt()}x${boyut.height.toInt()})', (tester) async {
      tester.view.physicalSize = boyut;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var kabul = 0;
      await tester.pumpWidget(MaterialApp(home: KosullarOnayEkrani(kabul: () => kabul++)));
      await tester.tap(find.byKey(const Key('kosullar_kabul')));
      await tester.pump();
      expect(kabul, 0);
      await tester.tap(find.byKey(const Key('kosullar_isaret')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('kosullar_kabul')));
      await tester.pump();
      expect(kabul, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
