import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/shared/widgets/app_buttons/video_actions_popup.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/add_to_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/is_in_watch_later_use_case.dart';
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

  group('VideoActionsPopup', () {
    testWidgets('should display popup menu items when tapped', (tester) async {
      // Arrange
      await pumpVideoActionsPopup(tester, cubit);

      // Act
      await openPopupMenu(tester);

      // Assert
      expect(find.text(S.current.saveToPlaylist), findsOneWidget);
      expect(find.text(S.current.addToWatchLater), findsOneWidget);
      expect(find.text(S.current.share), findsOneWidget);
    });

    testWidgets('should add video and show success message when selected', (
      tester,
    ) async {
      // Arrange
      when(
        () => isInWatchLaterUseCase(videoId: testVideoId),
      ).thenAnswer((_) async => const Right<Failure, bool>(false));

      when(
        () => addToWatchLaterUseCase(videoId: testVideoId),
      ).thenAnswer((_) async => const Right<Failure, void>(null));

      await pumpVideoActionsPopup(tester, cubit);

      // Act
      await openPopupMenu(tester);

      await tester.tap(find.text(S.current.addToWatchLater));
      await pumpPopupTransition(tester);

      // Assert
      expect(find.text(S.current.addedToWatchLater), findsOneWidget);

      verifyInOrder([
        () => isInWatchLaterUseCase(videoId: testVideoId),
        () => addToWatchLaterUseCase(videoId: testVideoId),
      ]);
    });

    testWidgets(
      'should show already in watch later message when video already exists',
      (tester) async {
        // Arrange
        when(
          () => isInWatchLaterUseCase(videoId: testVideoId),
        ).thenAnswer((_) async => const Right<Failure, bool>(true));

        await pumpVideoActionsPopup(tester, cubit);

        // Act
        await openPopupMenu(tester);

        await tester.tap(find.text(S.current.addToWatchLater));
        await pumpPopupTransition(tester);

        // Assert
        expect(find.text(S.current.alreadyInWatchLater), findsOneWidget);

        verify(() => isInWatchLaterUseCase(videoId: testVideoId)).called(1);

        verifyNever(() => addToWatchLaterUseCase(videoId: testVideoId));
      },
    );
  });
}

Future<void> pumpVideoActionsPopup(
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
              body: Center(child: VideoActionsPopup(videoId: testVideoId)),
            ),
          ),
        );
      },
    ),
  );

  await tester.pump();
}

Future<void> openPopupMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.more_vert));
  await pumpPopupTransition(tester);
}

Future<void> pumpPopupTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}
