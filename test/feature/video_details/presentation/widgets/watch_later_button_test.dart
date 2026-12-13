import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/video_details/presentation/widgets/watch_later_button.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/is_in_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/add_to_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/toggle_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_cubit.dart';
import 'package:stream_pro/generated/l10n.dart';

class MockIsInWatchLaterUseCase extends Mock implements IsInWatchLaterUseCase {}

class MockAddToWatchLaterUseCase extends Mock
    implements AddToWatchLaterUseCase {}

class MockToggleWatchLaterUseCase extends Mock
    implements ToggleWatchLaterUseCase {}

const testVideoId = 'video-123';

void main() {
  late MockIsInWatchLaterUseCase isInWatchLaterUseCase;
  late MockAddToWatchLaterUseCase addToWatchLaterUseCase;
  late MockToggleWatchLaterUseCase toggleWatchLaterUseCase;

  late WatchLaterButtonCubit cubit;

  setUp(() {
    isInWatchLaterUseCase = MockIsInWatchLaterUseCase();
    addToWatchLaterUseCase = MockAddToWatchLaterUseCase();
    toggleWatchLaterUseCase = MockToggleWatchLaterUseCase();

    cubit = WatchLaterButtonCubit(
      isInWatchLaterUseCase: isInWatchLaterUseCase,
      addToWatchLaterUseCase: addToWatchLaterUseCase,
      toggleWatchLaterUseCase: toggleWatchLaterUseCase,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  group('WatchLaterButton', () {
    testWidgets('should display Watch Later when initial status is false', (
      tester,
    ) async {
      // Arrange
      when(
        () => isInWatchLaterUseCase(videoId: testVideoId),
      ).thenAnswer((_) async => const Right<Failure, bool>(false));

      await pumpWatchLaterButton(tester, cubit);

      // Act: Load the initial status, as the route does.
      await cubit.loadStatus(testVideoId);
      await tester.pump();

      // Assert
      expect(find.byIcon(Icons.watch_later_outlined), findsOneWidget);
      expect(find.text(S.current.watchLater), findsOneWidget);

      verify(() => isInWatchLaterUseCase(videoId: testVideoId)).called(1);
    });

    testWidgets('should display Added when initial status is true', (
      tester,
    ) async {
      // Arrange
      when(
        () => isInWatchLaterUseCase(videoId: testVideoId),
      ).thenAnswer((_) async => const Right<Failure, bool>(true));

      await pumpWatchLaterButton(tester, cubit);

      // Act
      await cubit.loadStatus(testVideoId);
      await tester.pump();

      // Assert
      expect(find.byIcon(Icons.watch_later), findsOneWidget);
      expect(find.text(S.current.added), findsOneWidget);

      verify(() => isInWatchLaterUseCase(videoId: testVideoId)).called(1);
    });

    testWidgets('should toggle to Added when Watch Later is tapped', (
      tester,
    ) async {
      // Arrange
      when(
        () => isInWatchLaterUseCase(videoId: testVideoId),
      ).thenAnswer((_) async => const Right<Failure, bool>(false));

      final toggleCompleter = Completer<Either<Failure, bool>>();

      when(
        () => toggleWatchLaterUseCase(videoId: testVideoId),
      ).thenAnswer((_) => toggleCompleter.future);

      await pumpWatchLaterButton(tester, cubit);

      await cubit.loadStatus(testVideoId);
      await tester.pump();

      // Act
      await tester.tap(find.text(S.current.watchLater));
      await tester.pump();

      // Assert: The button shows its busy state.
      expect(find.byIcon(Icons.hourglass_top_rounded), findsOneWidget);

      // Complete the toggle operation.
      toggleCompleter.complete(const Right<Failure, bool>(true));
      await tester.pump();

      // Assert: The button reflects the new status.
      expect(find.byIcon(Icons.watch_later), findsOneWidget);
      expect(find.text(S.current.added), findsOneWidget);
      expect(find.text(S.current.addedToWatchLater), findsOneWidget);

      verify(() => toggleWatchLaterUseCase(videoId: testVideoId)).called(1);
    });

    testWidgets('should toggle to Watch Later when Added is tapped', (
      tester,
    ) async {
      // Arrange
      when(
        () => isInWatchLaterUseCase(videoId: testVideoId),
      ).thenAnswer((_) async => const Right<Failure, bool>(true));

      final toggleCompleter = Completer<Either<Failure, bool>>();

      when(
        () => toggleWatchLaterUseCase(videoId: testVideoId),
      ).thenAnswer((_) => toggleCompleter.future);

      await pumpWatchLaterButton(tester, cubit);

      await cubit.loadStatus(testVideoId);
      await tester.pump();

      // Act
      await tester.tap(find.text(S.current.added));
      await tester.pump();

      // Assert: The button shows its busy state.
      expect(find.byIcon(Icons.hourglass_top_rounded), findsOneWidget);

      // Complete the toggle operation.
      toggleCompleter.complete(const Right<Failure, bool>(false));
      await tester.pump();

      // Assert: The button reflects the new status.
      expect(find.byIcon(Icons.watch_later_outlined), findsOneWidget);
      expect(find.text(S.current.watchLater), findsOneWidget);
      expect(find.text(S.current.removedFromWatchLater), findsOneWidget);

      verify(() => toggleWatchLaterUseCase(videoId: testVideoId)).called(1);
    });
  });
}

Future<void> pumpWatchLaterButton(
  WidgetTester tester,
  WatchLaterButtonCubit cubit,
) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(390, 844);

  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, _) {
        return MaterialApp(
          locale: const Locale('en'),
          theme: AppThemes.getTheme(AppThemeType.light),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: BlocProvider<WatchLaterButtonCubit>.value(
            value: cubit,
            child: const Scaffold(
              body: Center(child: WatchLaterButton(videoId: testVideoId)),
            ),
          ),
        );
      },
    ),
  );

  await tester.pump();
}
