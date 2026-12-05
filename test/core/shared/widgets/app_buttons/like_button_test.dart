import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/di/di.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/core/shared/widgets/app_buttons/like_button.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/Likes/domain/use_cases/toggle_like_use_case.dart';
import 'package:stream_pro/feature/Likes/presentation/controllers/likes_cubit/likes_cubit.dart';
import 'package:stream_pro/generated/l10n.dart';

class MockToggleLikeUseCase extends Mock implements ToggleLikeUseCase {}

const testVideoId = 'video-123';

void main() {
  late MockToggleLikeUseCase toggleLikeUseCase;

  setUp(() {
    toggleLikeUseCase = MockToggleLikeUseCase();

    getIt.registerFactory<LikesCubit>(() => LikesCubit(toggleLikeUseCase));
  });

  tearDown(() async {
    await getIt.reset();
  });

  group('LikeButton', () {
    testWidgets('should display initial liked state and count', (tester) async {
      // Arrange
      await pumpLikeButton(tester, initialIsLiked: true, initialLikesCount: 25);

      // Assert
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.text('25'), findsOneWidget);
    });

    testWidgets('should display initial unliked state and count', (
      tester,
    ) async {
      // Arrange
      await pumpLikeButton(
        tester,
        initialIsLiked: false,
        initialLikesCount: 10,
      );

      // Assert
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
    });

    testWidgets('should like video and increase likes count on success', (
      tester,
    ) async {
      // Arrange
      when(
        () => toggleLikeUseCase(videoId: testVideoId, isCurrentlyLiked: false),
      ).thenAnswer((_) async => const Right<Failure, void>(null));

      await pumpLikeButton(
        tester,
        initialIsLiked: false,
        initialLikesCount: 10,
      );

      // Act
      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.text('11'), findsOneWidget);

      verify(
        () => toggleLikeUseCase(videoId: testVideoId, isCurrentlyLiked: false),
      ).called(1);
    });

    testWidgets('should unlike video and decrease likes count on success', (
      tester,
    ) async {
      // Arrange
      when(
        () => toggleLikeUseCase(videoId: testVideoId, isCurrentlyLiked: true),
      ).thenAnswer((_) async => const Right<Failure, void>(null));

      await pumpLikeButton(tester, initialIsLiked: true, initialLikesCount: 10);

      // Act
      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(find.text('9'), findsOneWidget);

      verify(
        () => toggleLikeUseCase(videoId: testVideoId, isCurrentlyLiked: true),
      ).called(1);
    });

    testWidgets('should restore previous state and show error on failure', (
      tester,
    ) async {
      // Arrange
      const errorMessage = 'Failed to like video';

      when(
        () => toggleLikeUseCase(videoId: testVideoId, isCurrentlyLiked: false),
      ).thenAnswer(
        (_) async => const Left<Failure, void>(ServerFailure(errorMessage)),
      );

      await pumpLikeButton(
        tester,
        initialIsLiked: false,
        initialLikesCount: 10,
      );

      // Act
      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();

      // Assert: previous state is restored.
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(find.text('10'), findsOneWidget);

      // Assert: error message is displayed.
      expect(find.text(errorMessage), findsOneWidget);
    });
  });
}

Future<void> pumpLikeButton(
  WidgetTester tester, {
  required bool initialIsLiked,
  required int initialLikesCount,
}) async {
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
          home: Scaffold(
            body: Center(
              child: LikeButton(
                videoId: testVideoId,
                initialIsLiked: initialIsLiked,
                initialLikesCount: initialLikesCount,
              ),
            ),
          ),
        );
      },
    ),
  );

  await tester.pumpAndSettle();
}
