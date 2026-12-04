import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final fontLoader = FontLoader('Rubik')
      ..addFont(rootBundle.load('assets/fonts/Rubik-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Rubik-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Rubik-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Rubik-Bold.ttf'));

    await fontLoader.load();
  });

  await testMain();
}
