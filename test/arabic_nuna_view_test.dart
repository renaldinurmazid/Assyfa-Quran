import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:quran_app/screen/arabic-quran/arabic_widgets.dart';

Widget _host(Widget child, {bool reduceMotion = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Center(child: child),
  ),
);

void main() {
  for (final pose in NunaPose.values) {
    testWidgets('$pose plays its Lottie animation', (tester) async {
      await tester.runAsync(() async {
        await AssetLottie(pose.animation).load();
      });
      await tester.pumpWidget(_host(NunaView(pose, width: 172)));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byType(RawLottie), findsOneWidget);
      expect(find.byType(SvgPicture), findsNothing);
      // Takes the same room as the still picture did.
      expect(tester.getSize(find.byType(NunaView)), const Size(172, 166));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows the still picture when motion is off', (tester) async {
    await tester.pumpWidget(
      _host(const NunaView(NunaPose.senang), reduceMotion: true),
    );

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.byType(LottieBuilder), findsNothing);
  });
}
