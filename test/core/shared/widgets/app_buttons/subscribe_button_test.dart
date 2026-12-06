import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/di/di.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/core/shared/widgets/app_buttons/subscribe_button.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/subscriptions/domain/use_cases/subscribe_to_channel_use_case.dart';
import 'package:stream_pro/feature/subscriptions/domain/use_cases/unsubscribe_to_channel_use_case.dart';
import 'package:stream_pro/feature/subscriptions/presentation/controllers/toggle_subscription_cubit/toggle_subscription_cubit.dart';
import 'package:stream_pro/generated/l10n.dart';

class MockSubscribeToChannelUseCase extends Mock
    implements SubscribeToChannelUseCase {}

class MockUnsubscribeToChannelUseCase extends Mock
    implements UnsubscribeToChannelUseCase {}

const testChannelId = 'channel-123';

void main() {
  late MockSubscribeToChannelUseCase subscribeToChannelUseCase;
  late MockUnsubscribeToChannelUseCase unsubscribeToChannelUseCase;

  setUp(() {
    subscribeToChannelUseCase = MockSubscribeToChannelUseCase();
    unsubscribeToChannelUseCase = MockUnsubscribeToChannelUseCase();

    getIt.registerFactory<ToggleSubscriptionCubit>(
      () => ToggleSubscriptionCubit(
        subscribeToChannelUseCase: subscribeToChannelUseCase,
        unsubscribeFromChannelUseCase: unsubscribeToChannelUseCase,
      ),
    );
  });

  tearDown(() async {
    await getIt.reset();
  });

  group('SubscribeButton', () {
    testWidgets(
      'should optimistically subscribe and keep subscribed state on success',
      (tester) async {
        // Arrange
        final completer = Completer<Either<Failure, void>>();

        when(
          () => subscribeToChannelUseCase(testChannelId),
        ).thenAnswer((_) => completer.future);

        await pumpSubscribeButton(tester, isSubscribed: false);

        // Act
        await tester.tap(find.byType(InkWell));
        await tester.pump();

        // Assert: Optimistic update.
        expect(find.text(S.current.subscribed), findsOneWidget);
        expect(
          find.byIcon(Icons.notifications_active_outlined),
          findsOneWidget,
        );

        // Complete the API request.
        completer.complete(const Right<Failure, void>(null));

        await tester.pumpAndSettle();

        // Assert: Subscribed state remains.
        expect(find.text(S.current.subscribed), findsOneWidget);
        expect(
          find.byIcon(Icons.notifications_active_outlined),
          findsOneWidget,
        );

        verify(() => subscribeToChannelUseCase(testChannelId)).called(1);

        verifyNever(() => unsubscribeToChannelUseCase(testChannelId));
      },
    );

    testWidgets(
      'should restore unsubscribed state and show error when subscribe fails',
      (tester) async {
        // Arrange
        const errorMessage = 'Subscribe failed';
        final completer = Completer<Either<Failure, void>>();

        when(
          () => subscribeToChannelUseCase(testChannelId),
        ).thenAnswer((_) => completer.future);

        await pumpSubscribeButton(tester, isSubscribed: false);

        // Act
        await tester.tap(find.byType(InkWell));
        await tester.pump();

        // Assert: Optimistic update.
        expect(find.text(S.current.subscribed), findsOneWidget);

        // Complete the request with failure.
        completer.complete(
          const Left<Failure, void>(ServerFailure(errorMessage)),
        );

        await tester.pumpAndSettle();

        // Assert: Previous state is restored.
        expect(find.text(S.current.subscribe), findsOneWidget);
        expect(find.byIcon(Icons.notifications_active_outlined), findsNothing);

        // Assert: Error message is displayed.
        expect(find.text(errorMessage), findsOneWidget);

        verify(() => subscribeToChannelUseCase(testChannelId)).called(1);
      },
    );

    testWidgets(
      'should optimistically unsubscribe and keep unsubscribed state on success',
      (tester) async {
        // Arrange
        final completer = Completer<Either<Failure, void>>();

        when(
          () => unsubscribeToChannelUseCase(testChannelId),
        ).thenAnswer((_) => completer.future);

        await pumpSubscribeButton(tester, isSubscribed: true);

        // Act
        await tester.tap(find.byType(InkWell));
        await tester.pump();

        // Assert: Optimistic update.
        expect(find.text(S.current.subscribe), findsOneWidget);

        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.notifications_active_outlined), findsNothing);

        // Complete the API request.
        completer.complete(const Right<Failure, void>(null));

        await tester.pumpAndSettle();

        // Assert: Unsubscribed state remains.
        expect(find.text(S.current.subscribe), findsOneWidget);

        verify(() => unsubscribeToChannelUseCase(testChannelId)).called(1);

        verifyNever(() => subscribeToChannelUseCase(testChannelId));
      },
    );

    testWidgets(
      'should restore subscribed state and show error when unsubscribe fails',
      (tester) async {
        // Arrange
        const errorMessage = 'Unsubscribe failed';
        final completer = Completer<Either<Failure, void>>();

        when(
          () => unsubscribeToChannelUseCase(testChannelId),
        ).thenAnswer((_) => completer.future);

        await pumpSubscribeButton(tester, isSubscribed: true);

        // Act
        await tester.tap(find.byType(InkWell));
        await tester.pump();

        // Assert: Optimistic update.
        expect(find.text(S.current.subscribe), findsOneWidget);

        // Complete the request with failure.
        completer.complete(
          const Left<Failure, void>(ServerFailure(errorMessage)),
        );

        await tester.pumpAndSettle();

        // Assert: Previous state is restored.
        expect(find.text(S.current.subscribed), findsOneWidget);
        expect(
          find.byIcon(Icons.notifications_active_outlined),
          findsOneWidget,
        );

        // Assert: Error message is displayed.
        expect(find.text(errorMessage), findsOneWidget);

        verify(() => unsubscribeToChannelUseCase(testChannelId)).called(1);
      },
    );
  });
}

Future<void> pumpSubscribeButton(
  WidgetTester tester, {
  required bool isSubscribed,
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
              child: SubscribeButton(
                channelId: testChannelId,
                isSubscribed: isSubscribed,
              ),
            ),
          ),
        );
      },
    ),
  );

  await tester.pumpAndSettle();
}
