import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/load_more_error_widget.dart';
import 'package:stream_pro/core/shared/widgets/app_refresh_indicator.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_widget.dart';
import 'package:stream_pro/core/shared/widgets/shimmer_list/shimmer_list.dart';
import 'package:stream_pro/core/shared/widgets/subscriber_card/subscriber_card_widget.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/subscriptions/domain/entities/paginated_subscriptions_entity.dart';
import 'package:stream_pro/feature/subscriptions/domain/entities/subscription_entity.dart';
import 'package:stream_pro/feature/subscriptions/domain/entities/subscription_channel_entity.dart';
import 'package:stream_pro/feature/subscriptions/domain/use_cases/get_subscriptions_use_case.dart';
import 'package:stream_pro/feature/subscriptions/presentation/controllers/subscriptions_cubit/subscriptions_cubit.dart';
import 'package:stream_pro/feature/subscriptions/presentation/controllers/subscriptions_cubit/subscriptions_state.dart';
import 'package:stream_pro/feature/subscriptions/presentation/screens/subscriptions_screen.dart';
import 'package:stream_pro/generated/l10n.dart';

class MockGetSubscriptionsUseCase extends Mock
    implements GetSubscriptionsUseCase {}

void main() {
  late MockGetSubscriptionsUseCase getSubscriptionsUseCase;
  late SubscriptionsCubit cubit;

  setUp(() {
    getSubscriptionsUseCase = MockGetSubscriptionsUseCase();

    cubit = SubscriptionsCubit(
      getSubscriptionsUseCase: getSubscriptionsUseCase,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  group('SubscriptionsScreen - Initial States', () {
    testWidgets('should display shimmer while fetching subscriptions', (
      tester,
    ) async {
      // Arrange
      final completer =
          Completer<Either<Failure, PaginatedSubscriptionsEntity>>();

      when(() => getSubscriptionsUseCase()).thenAnswer((_) => completer.future);

      // Start fetching before displaying the screen.
      final fetchRequest = cubit.fetchUserSubscriptions();

      // Act
      await pumpSubscriptionsScreen(tester, cubit);

      // Assert
      expect(find.byType(ShimmerList), findsOneWidget);
      expect(find.byType(SubscriberCardWidget), findsNothing);
      expect(find.byType(AppErrorWidget), findsNothing);

      // Complete the pending request.
      completer.complete(
        Right<Failure, PaginatedSubscriptionsEntity>(
          createSubscriptionsEntity(),
        ),
      );

      await fetchRequest;
      await tester.pump();
    });

    testWidgets('should display subscriptions when fetch succeeds', (
      tester,
    ) async {
      // Arrange
      when(() => getSubscriptionsUseCase()).thenAnswer(
        (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
          createSubscriptionsEntity(),
        ),
      );

      await cubit.fetchUserSubscriptions();

      // Act
      await pumpSubscriptionsScreen(tester, cubit);

      // Assert
      expect(find.byType(SubscriberCardWidget), findsNWidgets(2));

      expect(find.text('Flutter Channel 1'), findsOneWidget);
      expect(find.text('Flutter Channel 2'), findsOneWidget);

      expect(find.byType(ShimmerList), findsNothing);
      expect(find.byType(AppErrorWidget), findsNothing);
      expect(find.byType(AppEmptyWidget), findsNothing);
    });

    testWidgets('should display empty widget when subscriptions are empty', (
      tester,
    ) async {
      // Arrange
      when(() => getSubscriptionsUseCase()).thenAnswer(
        (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
          createSubscriptionsEntity(count: 0),
        ),
      );

      await cubit.fetchUserSubscriptions();

      // Act
      await pumpSubscriptionsScreen(tester, cubit);

      // Assert
      expect(find.byType(AppEmptyWidget), findsOneWidget);
      expect(find.text(S.current.noSubscriptionsYet), findsOneWidget);

      expect(find.byType(SubscriberCardWidget), findsNothing);
      expect(find.byType(AppErrorWidget), findsNothing);
    });

    testWidgets('should display error widget when initial fetch fails', (
      tester,
    ) async {
      // Arrange
      const errorMessage = 'Failed to load subscriptions';

      when(() => getSubscriptionsUseCase()).thenAnswer(
        (_) async => const Left<Failure, PaginatedSubscriptionsEntity>(
          ServerFailure(errorMessage, statusCode: 500),
        ),
      );

      await cubit.fetchUserSubscriptions();

      // Act
      await pumpSubscriptionsScreen(tester, cubit);

      // Assert
      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);

      expect(find.byType(SubscriberCardWidget), findsNothing);
      expect(find.byType(ShimmerList), findsNothing);
    });

    testWidgets('should retry fetching subscriptions when retry is tapped', (
      tester,
    ) async {
      // Arrange
      const errorMessage = 'Failed to load subscriptions';

      var requestCount = 0;

      when(() => getSubscriptionsUseCase()).thenAnswer((_) async {
        requestCount++;

        if (requestCount == 1) {
          return const Left<Failure, PaginatedSubscriptionsEntity>(
            ServerFailure(errorMessage, statusCode: 500),
          );
        }

        return Right<Failure, PaginatedSubscriptionsEntity>(
          createSubscriptionsEntity(),
        );
      });

      // First fetch fails.
      await cubit.fetchUserSubscriptions();

      await pumpSubscriptionsScreen(tester, cubit);

      expect(find.byType(AppErrorWidget), findsOneWidget);

      // Act
      await tester.tap(find.text(S.current.retry));

      await tester.pump();

      // Assert
      expect(find.byType(SubscriberCardWidget), findsNWidgets(2));
      expect(find.text('Flutter Channel 1'), findsOneWidget);
      expect(find.text('Flutter Channel 2'), findsOneWidget);

      expect(find.byType(AppErrorWidget), findsNothing);

      verify(() => getSubscriptionsUseCase()).called(2);
    });
  });

  group('SubscriptionsScreen - Load More', () {
    testWidgets(
      'should display loading indicator and append new subscriptions on success',
      (tester) async {
        // Arrange
        final completer =
            Completer<Either<Failure, PaginatedSubscriptionsEntity>>();

        when(() => getSubscriptionsUseCase()).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
            createSubscriptionsEntity(),
          ),
        );

        when(
          () => getSubscriptionsUseCase(cursor: 'next-cursor'),
        ).thenAnswer((_) => completer.future);

        await cubit.fetchUserSubscriptions();

        await pumpSubscriptionsScreen(tester, cubit);

        // Act
        final loadMoreRequest = cubit.loadMore();

        await tester.pump();

        // Assert: Loading indicator is displayed.
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        // Complete the request.
        completer.complete(
          Right<Failure, PaginatedSubscriptionsEntity>(
            createNextSubscriptionsEntity(),
          ),
        );

        await loadMoreRequest;
        await tester.pump();

        // Assert: Old and new subscriptions are displayed.
        expect(find.text('Flutter Channel 1'), findsOneWidget);
        expect(find.text('Flutter Channel 2'), findsOneWidget);
        expect(find.text('Flutter Channel 3'), findsOneWidget);

        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(LoadMoreErrorWidget), findsNothing);

        verify(() => getSubscriptionsUseCase(cursor: 'next-cursor')).called(1);
      },
    );

    testWidgets(
      'should preserve old subscriptions and display load more error on failure',
      (tester) async {
        // Arrange
        const errorMessage = 'Failed to load more subscriptions';

        when(() => getSubscriptionsUseCase()).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
            createSubscriptionsEntity(),
          ),
        );

        when(() => getSubscriptionsUseCase(cursor: 'next-cursor')).thenAnswer(
          (_) async => const Left<Failure, PaginatedSubscriptionsEntity>(
            ServerFailure(errorMessage, statusCode: 500),
          ),
        );

        await cubit.fetchUserSubscriptions();

        await pumpSubscriptionsScreen(tester, cubit);

        // Act
        await cubit.loadMore();

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Assert: Load more error is displayed.
        expect(find.byType(LoadMoreErrorWidget), findsOneWidget);

        expect(
          find.descendant(
            of: find.byType(LoadMoreErrorWidget),
            matching: find.text(errorMessage),
          ),
          findsOneWidget,
        );

        // Assert: Previous subscriptions are preserved.
        expect(find.text('Flutter Channel 1'), findsOneWidget);
        expect(find.text('Flutter Channel 2'), findsOneWidget);

        // Assert: Error snackbar is displayed.
        expect(find.byType(SnackBar), findsOneWidget);

        verify(() => getSubscriptionsUseCase(cursor: 'next-cursor')).called(1);
      },
    );

    testWidgets(
      'should retry loading more subscriptions and display new data on success',
      (tester) async {
        // Arrange
        const errorMessage = 'Failed to load more subscriptions';

        var loadMoreRequests = 0;

        when(() => getSubscriptionsUseCase()).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
            createSubscriptionsEntity(),
          ),
        );

        when(() => getSubscriptionsUseCase(cursor: 'next-cursor')).thenAnswer((
          _,
        ) async {
          loadMoreRequests++;

          if (loadMoreRequests == 1) {
            return const Left<Failure, PaginatedSubscriptionsEntity>(
              ServerFailure(errorMessage, statusCode: 500),
            );
          }

          return Right<Failure, PaginatedSubscriptionsEntity>(
            createNextSubscriptionsEntity(),
          );
        });

        await cubit.fetchUserSubscriptions();

        await pumpSubscriptionsScreen(tester, cubit);

        // First load more request fails.
        await cubit.loadMore();

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(LoadMoreErrorWidget), findsOneWidget);

        // Act: Retry.
        await tester.tap(find.text(S.current.retry));

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Assert: New subscriptions are displayed.
        expect(find.text('Flutter Channel 1'), findsOneWidget);
        expect(find.text('Flutter Channel 2'), findsOneWidget);
        expect(find.text('Flutter Channel 3'), findsOneWidget);

        expect(find.byType(LoadMoreErrorWidget), findsNothing);

        // Both requests should use the same cursor.
        expect(loadMoreRequests, 2);

        verify(() => getSubscriptionsUseCase(cursor: 'next-cursor')).called(2);
      },
    );
  });

  group('SubscriptionsScreen - Refresh', () {
    testWidgets(
      'should replace previous pages with refreshed data on success',
      (tester) async {
        // Arrange
        final refreshCompleter =
            Completer<Either<Failure, PaginatedSubscriptionsEntity>>();

        var fetchRequests = 0;

        when(() => getSubscriptionsUseCase()).thenAnswer((_) {
          fetchRequests++;

          if (fetchRequests == 1) {
            return Future.value(
              Right<Failure, PaginatedSubscriptionsEntity>(
                createSubscriptionsEntity(count: 5),
              ),
            );
          }

          return refreshCompleter.future;
        });

        when(() => getSubscriptionsUseCase(cursor: 'next-cursor')).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
            createSecondPageForRefreshTest(),
          ),
        );

        // Load the first page.
        await cubit.fetchUserSubscriptions();

        // Load the second page.
        await cubit.loadMore();

        await pumpSubscriptionsScreen(tester, cubit);

        // Verify that both pages are displayed.
        expect(find.byType(SubscriberCardWidget), findsNWidgets(6));
        expect(find.text('Flutter Channel 1'), findsOneWidget);
        expect(find.text('Second Page Channel'), findsOneWidget);

        // Act: Pull to refresh.
        await tester.drag(
          find.byType(AppRefreshIndicator),
          const Offset(0, 400),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // The refresh request should have started.
        expect(fetchRequests, 2);

        // Previous data should remain visible while refreshing.
        expect(find.text('Flutter Channel 1'), findsOneWidget);
        expect(find.text('Second Page Channel'), findsOneWidget);
        expect(find.byType(ShimmerList), findsNothing);

        // Complete refresh successfully.
        refreshCompleter.complete(
          Right<Failure, PaginatedSubscriptionsEntity>(
            createRefreshedFirstPageEntity(),
          ),
        );

        await tester.pump();

        // Assert: Only refreshed first-page data remains.
        expect(find.byType(SubscriberCardWidget), findsOneWidget);
        expect(find.text('Updated Flutter Channel'), findsOneWidget);

        expect(find.text('Flutter Channel 1'), findsNothing);
        expect(find.text('Second Page Channel'), findsNothing);

        expect(find.byType(LoadMoreErrorWidget), findsNothing);

        verify(() => getSubscriptionsUseCase()).called(2);
        verify(() => getSubscriptionsUseCase(cursor: 'next-cursor')).called(1);
      },
    );

    testWidgets(
      'should preserve previous pages and show snackbar when refresh fails',
      (tester) async {
        // Arrange
        const errorMessage = 'Failed to refresh subscriptions';

        var fetchRequests = 0;

        when(() => getSubscriptionsUseCase()).thenAnswer((_) async {
          fetchRequests++;

          if (fetchRequests == 1) {
            return Right<Failure, PaginatedSubscriptionsEntity>(
              createSubscriptionsEntity(count: 5),
            );
          }

          return const Left<Failure, PaginatedSubscriptionsEntity>(
            ServerFailure(errorMessage, statusCode: 500),
          );
        });

        when(() => getSubscriptionsUseCase(cursor: 'next-cursor')).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
            createSecondPageForRefreshTest(),
          ),
        );

        // Load the first page.
        await cubit.fetchUserSubscriptions();

        // Load the second page.
        await cubit.loadMore();

        await pumpSubscriptionsScreen(tester, cubit);

        expect(find.byType(SubscriberCardWidget), findsNWidgets(6));

        // Act: Pull to refresh.
        await tester.drag(find.byType(ListView), const Offset(0, 400));

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Assert: Both previous pages are preserved.
        expect(find.byType(SubscriberCardWidget), findsNWidgets(6));

        expect(find.text('Flutter Channel 1'), findsOneWidget);
        expect(find.text('Second Page Channel'), findsOneWidget);

        // Refresh error should not be treated as Load More error.
        expect(find.byType(LoadMoreErrorWidget), findsNothing);
        expect(find.byType(AppErrorWidget), findsNothing);

        // Error is displayed through Snackbar.
        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.text(errorMessage), findsOneWidget);

        verify(() => getSubscriptionsUseCase()).called(2);

        verify(() => getSubscriptionsUseCase(cursor: 'next-cursor')).called(1);
      },
    );
  });

  group("Scroll Integration", () {
    testWidgets(
      'should trigger load more when scrolling near the bottom while loaded',
      (tester) async {
        // Arrange
        when(() => getSubscriptionsUseCase()).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
            createSubscriptionsEntity(count: 15),
          ),
        );

        when(() => getSubscriptionsUseCase(cursor: 'next-cursor')).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
            createSecondPageForRefreshTest(),
          ),
        );

        await cubit.fetchUserSubscriptions();

        await pumpSubscriptionsScreen(tester, cubit);

        // Act: Scroll near the bottom.
        await tester.drag(find.byType(ListView), const Offset(0, -1200));

        await tester.pump(const Duration(milliseconds: 500));

        // Assert: Load more was triggered exactly once.
        verify(() => getSubscriptionsUseCase(cursor: 'next-cursor')).called(1);

        // Both pages are stored in the Cubit.
        expect(cubit.state.subscriptions!.subscriptions, hasLength(16));

        // Verify that the new subscription can be rendered.
        await tester.ensureVisible(find.text('Second Page Channel'));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Second Page Channel'), findsOneWidget);
      },
    );
    testWidgets(
      'should trigger load more when scrolling after refresh failure',
      (tester) async {
        // Arrange
        var fetchRequests = 0;

        when(() => getSubscriptionsUseCase()).thenAnswer((_) async {
          fetchRequests++;

          if (fetchRequests == 1) {
            return Right<Failure, PaginatedSubscriptionsEntity>(
              createSubscriptionsEntity(count: 15),
            );
          }

          return const Left<Failure, PaginatedSubscriptionsEntity>(
            ServerFailure('Refresh failed', statusCode: 500),
          );
        });

        when(() => getSubscriptionsUseCase(cursor: 'next-cursor')).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
            createSecondPageForRefreshTest(),
          ),
        );

        // Initial fetch.
        await cubit.fetchUserSubscriptions();

        // Refresh failure.
        await cubit.fetchUserSubscriptions(showLoading: false);

        expect(cubit.state, isA<SubscriptionsErrorState>());
        expect(cubit.state.subscriptions!.subscriptions, hasLength(15));

        // Pump screen with Refresh Error state.
        await pumpSubscriptionsScreen(tester, cubit);

        // Assert: The old list is still displayed.
        expect(find.byType(SubscriberCardWidget), findsWidgets);
        expect(find.byType(LoadMoreErrorWidget), findsNothing);

        // Act: Scroll near the bottom.
        await tester.drag(find.byType(ListView), const Offset(0, -1200));

        await tester.pump(const Duration(milliseconds: 500));

        // Assert: Load more was triggered using the preserved cursor.
        verify(() => getSubscriptionsUseCase(cursor: 'next-cursor')).called(1);

        expect(cubit.state.subscriptions!.subscriptions, hasLength(16));

        await tester.ensureVisible(find.text('Second Page Channel'));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Second Page Channel'), findsOneWidget);
      },
    );
  });
}

PaginatedSubscriptionsEntity createSubscriptionsEntity({
  int count = 2,
  bool hasMore = true,
  String? nextCursor = 'next-cursor',
}) {
  return PaginatedSubscriptionsEntity(
    subscriptions: List.generate(
      count,
      (index) => SubscriptionEntity(
        id: 'subscription-${index + 1}',
        createdAt: DateTime.utc(2026, 12, 1, 10).add(Duration(days: index)),
        channel: SubscriptionChannelEntity(
          id: 'channel-${index + 1}',
          title: 'Flutter Channel ${index + 1}',
          thumbnailUrl: 'https://example.com/channel-${index + 1}.png',
          description: 'Channel description ${index + 1}',
          subscriberCount: 1000 + index,
        ),
      ),
    ),
    hasMore: hasMore,
    nextCursor: nextCursor,
  );
}

PaginatedSubscriptionsEntity createNextSubscriptionsEntity() {
  return PaginatedSubscriptionsEntity(
    subscriptions: [
      SubscriptionEntity(
        id: 'subscription-3',
        createdAt: DateTime.utc(2026, 12, 3, 10),
        channel: const SubscriptionChannelEntity(
          id: 'channel-3',
          title: 'Flutter Channel 3',
          thumbnailUrl: 'https://example.com/channel-3.png',
          description: 'Channel description 3',
          subscriberCount: 3000,
        ),
      ),
    ],
    hasMore: false,
    nextCursor: null,
  );
}

PaginatedSubscriptionsEntity createSecondPageForRefreshTest() {
  return PaginatedSubscriptionsEntity(
    subscriptions: [
      SubscriptionEntity(
        id: 'second-page-subscription',
        createdAt: DateTime.utc(2026, 12, 3, 10),
        channel: const SubscriptionChannelEntity(
          id: 'second-page-channel',
          title: 'Second Page Channel',
          thumbnailUrl: 'https://example.com/second-page.png',
          description: 'Second page description',
          subscriberCount: 5000,
        ),
      ),
    ],
    hasMore: false,
    nextCursor: null,
  );
}

PaginatedSubscriptionsEntity createRefreshedFirstPageEntity() {
  return PaginatedSubscriptionsEntity(
    subscriptions: [
      SubscriptionEntity(
        id: 'refreshed-subscription',
        createdAt: DateTime.utc(2026, 12, 6, 10),
        channel: const SubscriptionChannelEntity(
          id: 'refreshed-channel',
          title: 'Updated Flutter Channel',
          thumbnailUrl: 'https://example.com/updated.png',
          description: 'Updated channel description',
          subscriberCount: 6000,
        ),
      ),
    ],
    hasMore: false,
    nextCursor: null,
  );
}

Future<void> pumpSubscriptionsScreen(
  WidgetTester tester,
  SubscriptionsCubit cubit,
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
          home: Scaffold(
            body: BlocProvider<SubscriptionsCubit>.value(
              value: cubit,
              child: const SubscriptionsScreen(),
            ),
          ),
        );
      },
    ),
  );

  // Avoid pumpAndSettle because shimmer animation is continuous.
  await tester.pump();
}
