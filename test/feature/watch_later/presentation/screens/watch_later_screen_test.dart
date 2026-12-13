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
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_widget.dart';
import 'package:stream_pro/core/shared/widgets/shimmer_list/shimmer_list.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_widget.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_channel_entity.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_feed_entity.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_item_entity.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_video_entity.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/get_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/remove_from_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_cubit/watch_later_cubit.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_cubit/watch_later_state.dart';
import 'package:stream_pro/feature/watch_later/presentation/screens/watch_later_screen.dart';
import 'package:stream_pro/generated/l10n.dart';

// ======================================================
// Mocks
// ======================================================

class MockGetWatchLaterUseCase extends Mock implements GetWatchLaterUseCase {}

class MockRemoveFromWatchLaterUseCase extends Mock
    implements RemoveFromWatchLaterUseCase {}

const testVideoId = 'video-123';

void main() {
  late MockGetWatchLaterUseCase getWatchLaterUseCase;
  late MockRemoveFromWatchLaterUseCase removeFromWatchLaterUseCase;

  late WatchLaterCubit cubit;

  setUp(() {
    getWatchLaterUseCase = MockGetWatchLaterUseCase();
    removeFromWatchLaterUseCase = MockRemoveFromWatchLaterUseCase();

    cubit = WatchLaterCubit(
      getWatchLaterUseCase: getWatchLaterUseCase,
      removeFromWatchLaterUseCase: removeFromWatchLaterUseCase,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  group('WatchLaterScreen - Initial States', () {
    testWidgets('should display shimmer while fetching watch later', (
      tester,
    ) async {
      // Arrange
      final completer = Completer<Either<Failure, WatchLaterFeedEntity>>();

      when(() => getWatchLaterUseCase()).thenAnswer((_) => completer.future);

      await pumpWatchLaterScreen(tester, cubit);

      // Act
      final fetchFuture = cubit.fetchWatchLater();

      await tester.pump();

      // Assert: Request is still pending.
      expect(cubit.state, isA<WatchLaterLoading>());
      expect(find.byType(ShimmerList), findsOneWidget);
      expect(find.byType(VideoCardWidget), findsNothing);

      // Complete the request to clean up the pending operation.
      completer.complete(
        Right<Failure, WatchLaterFeedEntity>(createWatchLaterFeed()),
      );

      await fetchFuture;
      await tester.pump();
    });

    testWidgets('should display videos when fetching succeeds', (tester) async {
      // Arrange
      final feed = createWatchLaterFeed(
        items: [
          createWatchLaterItem('video-1', title: 'Flutter Testing'),
          createWatchLaterItem('video-2', title: 'Dart Fundamentals'),
        ],
      );

      when(
        () => getWatchLaterUseCase(),
      ).thenAnswer((_) async => Right<Failure, WatchLaterFeedEntity>(feed));

      await pumpWatchLaterScreen(tester, cubit);

      // Act
      await cubit.fetchWatchLater();
      await tester.pump();

      // Assert
      expect(find.byType(VideoCardWidget), findsNWidgets(2));

      expect(find.text('Flutter Testing'), findsOneWidget);
      expect(find.text('Dart Fundamentals'), findsOneWidget);

      expect(find.byType(ShimmerList), findsNothing);
      expect(find.byType(AppEmptyWidget), findsNothing);
      expect(find.byType(AppErrorWidget), findsNothing);

      verify(() => getWatchLaterUseCase()).called(1);
    });

    testWidgets('should display empty widget when watch later is empty', (
      tester,
    ) async {
      // Arrange
      final emptyFeed = createWatchLaterFeed(items: []);

      when(() => getWatchLaterUseCase()).thenAnswer(
        (_) async => Right<Failure, WatchLaterFeedEntity>(emptyFeed),
      );

      await pumpWatchLaterScreen(tester, cubit);

      // Act
      await cubit.fetchWatchLater();
      await tester.pump();

      // Assert
      expect(find.byType(AppEmptyWidget), findsOneWidget);
      expect(find.text(S.current.watchLaterEmptyMessage), findsOneWidget);

      expect(find.byType(VideoCardWidget), findsNothing);
      expect(find.byType(ShimmerList), findsNothing);

      verify(() => getWatchLaterUseCase()).called(1);
    });

    testWidgets('should display error and retry fetching watch later', (
      tester,
    ) async {
      // Arrange
      const errorMessage = 'Failed to load watch later';

      when(() => getWatchLaterUseCase()).thenAnswer(
        (_) async => const Left<Failure, WatchLaterFeedEntity>(
          ServerFailure(errorMessage),
        ),
      );

      await pumpWatchLaterScreen(tester, cubit);

      // Initial fetch
      await cubit.fetchWatchLater();
      await tester.pump();

      // Assert: Initial error.
      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);
      expect(find.text(S.current.retry), findsOneWidget);

      expect(find.byType(VideoCardWidget), findsNothing);

      // Arrange: Retry succeeds.
      final feed = createWatchLaterFeed();

      when(
        () => getWatchLaterUseCase(),
      ).thenAnswer((_) async => Right<Failure, WatchLaterFeedEntity>(feed));

      // Act: Retry.
      await tester.tap(find.text(S.current.retry));
      await tester.pump();
      await tester.pump();

      // Assert: Videos are displayed.
      expect(find.byType(VideoCardWidget), findsOneWidget);
      expect(find.text('Video video-1'), findsOneWidget);
      expect(find.byType(AppErrorWidget), findsNothing);

      verify(() => getWatchLaterUseCase()).called(2);
    });
  });

  group('WatchLaterScreen - Pagination', () {
    testWidgets(
      'should load more videos when scrolling near the end of the list',
      (tester) async {
        // Arrange
        final firstPageItems = List.generate(
          8,
          (index) => createWatchLaterItem('video-${index + 1}'),
        );

        final firstPage = createWatchLaterFeed(
          items: firstPageItems,
          videoCount: 9,
        );

        final nextPage = createWatchLaterFeed(
          items: [createWatchLaterItem('video-9')],
          videoCount: 9,
        );

        final completer = Completer<Either<Failure, WatchLaterFeedEntity>>();

        when(() => getWatchLaterUseCase()).thenAnswer(
          (_) async => Right<Failure, WatchLaterFeedEntity>(firstPage),
        );

        when(
          () => getWatchLaterUseCase(cursor: 'item-video-8'),
        ).thenAnswer((_) => completer.future);

        await pumpWatchLaterScreen(tester, cubit);

        await cubit.fetchWatchLater();
        await tester.pump();

        // Act: Scroll near the end of the list.
        await tester.drag(find.byType(ListView), const Offset(0, -5000));

        await tester.pump();

        // Assert: Load more request is running.
        expect(
          cubit.state,
          isA<WatchLaterLoaded>().having(
            (state) => state.isLoadingMore,
            'isLoadingMore',
            true,
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        verify(() => getWatchLaterUseCase(cursor: 'item-video-8')).called(1);

        // Complete the next page request.
        completer.complete(Right<Failure, WatchLaterFeedEntity>(nextPage));

        await tester.pump();
        await tester.pump();

        // Assert: New videos are appended.
        expect(find.text('Video video-9'), findsOneWidget);

        expect(cubit.state, isA<WatchLaterLoaded>());

        expect(cubit.state.feed!.items, hasLength(9));
        expect(cubit.state.feed!.videoCount, 9);

        expect((cubit.state as WatchLaterLoaded).isLoadingMore, false);
      },
    );

    testWidgets(
      'should preserve previous videos and retry after pagination failure',
      (tester) async {
        // Arrange
        const errorMessage = 'Could not load more videos';

        final firstPageItems = List.generate(
          8,
          (index) => createWatchLaterItem('video-${index + 1}'),
        );

        final firstPage = createWatchLaterFeed(
          items: firstPageItems,
          videoCount: 9,
        );

        final nextPage = createWatchLaterFeed(
          items: [createWatchLaterItem('video-9')],
          videoCount: 9,
        );

        var paginationRequestCount = 0;

        when(() => getWatchLaterUseCase()).thenAnswer(
          (_) async => Right<Failure, WatchLaterFeedEntity>(firstPage),
        );

        when(() => getWatchLaterUseCase(cursor: 'item-video-8')).thenAnswer((
          _,
        ) async {
          paginationRequestCount++;

          if (paginationRequestCount == 1) {
            return const Left<Failure, WatchLaterFeedEntity>(
              ServerFailure(errorMessage),
            );
          }

          return Right<Failure, WatchLaterFeedEntity>(nextPage);
        });

        await pumpWatchLaterScreen(tester, cubit);

        await cubit.fetchWatchLater();
        await tester.pump();

        // Act: Trigger pagination.
        await tester.drag(find.byType(ListView), const Offset(0, -5000));

        await tester.pump();
        await tester.pump();

        // Assert: Previous videos are preserved.
        expect(
          cubit.state,
          isA<WatchLaterError>().having(
            (state) => state.type,
            'errorType',
            WatchLaterErrorType.pagination,
          ),
        );

        expect(cubit.state.feed!.items, hasLength(8));

        expect(find.byType(LoadMoreErrorWidget), findsOneWidget);
        expect(find.text(errorMessage), findsOneWidget);
        expect(find.text(S.current.retry), findsOneWidget);

        // Retry pagination.
        await tester.ensureVisible(find.text(S.current.retry));
        await tester.pump();

        await tester.tap(find.text(S.current.retry));

        await tester.pump();
        await tester.pump();

        // Assert: Retry succeeds and appends the new video.
        expect(find.text('Video video-9'), findsOneWidget);

        expect(cubit.state, isA<WatchLaterLoaded>());
        expect(cubit.state.feed!.items, hasLength(9));

        expect(find.byType(LoadMoreErrorWidget), findsNothing);

        verify(() => getWatchLaterUseCase(cursor: 'item-video-8')).called(2);
      },
    );
  });

  group('WatchLaterScreen - Refresh', () {
    testWidgets('should replace current videos when pull-to-refresh succeeds', (
      tester,
    ) async {
      // Arrange
      final currentFeed = createWatchLaterFeed(
        items: List.generate(
          8,
          (index) => createWatchLaterItem('old-${index + 1}'),
        ),
        videoCount: 8,
      );

      final refreshedFeed = createWatchLaterFeed(
        items: [createWatchLaterItem('new-1'), createWatchLaterItem('new-2')],
        videoCount: 2,
      );

      var requestCount = 0;

      when(() => getWatchLaterUseCase()).thenAnswer((_) async {
        requestCount++;

        if (requestCount == 1) {
          return Right<Failure, WatchLaterFeedEntity>(currentFeed);
        }

        return Right<Failure, WatchLaterFeedEntity>(refreshedFeed);
      });

      await pumpWatchLaterScreen(tester, cubit);

      await cubit.fetchWatchLater();
      await tester.pump();

      expect(find.text('Video old-1'), findsOneWidget);

      // Act: Pull to refresh.
      await tester.drag(find.byType(ListView), const Offset(0, 400));

      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      // Assert: The refreshed feed replaces the previous feed.
      expect(find.text('Video new-1'), findsOneWidget);
      expect(find.text('Video new-2'), findsOneWidget);
      expect(find.text('Video old-1'), findsNothing);

      expect(cubit.state, isA<WatchLaterLoaded>());
      expect(cubit.state.feed!.items, hasLength(2));

      verify(() => getWatchLaterUseCase()).called(2);
    });

    testWidgets(
      'should preserve current videos and show an error message when refresh fails',
      (tester) async {
        // Arrange
        const errorMessage = 'Refresh failed';

        final currentFeed = createWatchLaterFeed(
          items: List.generate(
            8,
            (index) => createWatchLaterItem('old-${index + 1}'),
          ),
          videoCount: 8,
        );

        var requestCount = 0;

        when(() => getWatchLaterUseCase()).thenAnswer((_) async {
          requestCount++;

          if (requestCount == 1) {
            return Right<Failure, WatchLaterFeedEntity>(currentFeed);
          }

          return const Left<Failure, WatchLaterFeedEntity>(
            ServerFailure(errorMessage),
          );
        });

        await pumpWatchLaterScreen(tester, cubit);

        await cubit.fetchWatchLater();
        await tester.pump();

        // Act: Pull to refresh.
        await tester.drag(find.byType(ListView), const Offset(0, 400));

        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();

        // Assert: The previous feed is preserved.
        expect(
          cubit.state,
          isA<WatchLaterError>().having(
            (state) => state.type,
            'errorType',
            WatchLaterErrorType.refresh,
          ),
        );

        expect(cubit.state.feed!.items, hasLength(8));
        expect(find.text('Video old-1'), findsOneWidget);

        // The screen should show the refresh failure message.
        expect(find.text(S.current.watchLaterRefreshFailed), findsOneWidget);

        verify(() => getWatchLaterUseCase()).called(2);
      },
    );
  });

  group('WatchLaterScreen - Remove', () {
    testWidgets(
      'should remove the selected video and preserve the remaining videos',
      (tester) async {
        // Arrange
        final feed = createWatchLaterFeed(
          items: [
            createWatchLaterItem('video-1'),
            createWatchLaterItem('video-2'),
          ],
          videoCount: 2,
        );

        when(
          () => getWatchLaterUseCase(),
        ).thenAnswer((_) async => Right<Failure, WatchLaterFeedEntity>(feed));

        when(
          () => removeFromWatchLaterUseCase(videoId: 'video-1'),
        ).thenAnswer((_) async => Right<Failure, void>(null));

        await pumpWatchLaterScreen(tester, cubit);

        await cubit.fetchWatchLater();
        await tester.pump();

        expect(find.text('Video video-1'), findsOneWidget);
        expect(find.text('Video video-2'), findsOneWidget);

        // Act: Open the first video's menu and select Remove.
        await openWatchLaterRemoveMenu(tester);

        await tester.tap(find.text(S.current.removeFromWatchLater));
        await tester.pump();

        // Assert
        expect(find.text('Video video-1'), findsNothing);
        expect(find.text('Video video-2'), findsOneWidget);

        expect(cubit.state, isA<WatchLaterLoaded>());
        expect(cubit.state.feed!.items, hasLength(1));

        verify(() => removeFromWatchLaterUseCase(videoId: 'video-1')).called(1);
      },
    );

    testWidgets('should show empty state when the last video is removed', (
      tester,
    ) async {
      // Arrange
      final feed = createWatchLaterFeed(
        items: [createWatchLaterItem('video-1')],
        videoCount: 1,
      );

      when(
        () => getWatchLaterUseCase(),
      ).thenAnswer((_) async => Right<Failure, WatchLaterFeedEntity>(feed));

      when(
        () => removeFromWatchLaterUseCase(videoId: 'video-1'),
      ).thenAnswer((_) async => Right<Failure, void>(null));

      await pumpWatchLaterScreen(tester, cubit);

      await cubit.fetchWatchLater();
      await tester.pump();

      expect(find.text('Video video-1'), findsOneWidget);

      // Act
      await openWatchLaterRemoveMenu(tester);

      await tester.tap(find.text(S.current.removeFromWatchLater));
      await tester.pump();

      // Assert
      expect(cubit.state, isA<WatchLaterEmpty>());

      expect(find.byType(AppEmptyWidget), findsOneWidget);
      expect(find.text(S.current.watchLaterEmptyMessage), findsOneWidget);

      expect(find.text('Video video-1'), findsNothing);

      verify(() => removeFromWatchLaterUseCase(videoId: 'video-1')).called(1);
    });

    testWidgets(
      'should preserve videos and show an error message when removal fails',
      (tester) async {
        // Arrange
        final feed = createWatchLaterFeed(
          items: [
            createWatchLaterItem('video-1'),
            createWatchLaterItem('video-2'),
          ],
          videoCount: 2,
        );

        when(
          () => getWatchLaterUseCase(),
        ).thenAnswer((_) async => Right<Failure, WatchLaterFeedEntity>(feed));

        when(() => removeFromWatchLaterUseCase(videoId: 'video-1')).thenAnswer(
          (_) async =>
              const Left<Failure, void>(ServerFailure('Remove failed')),
        );

        await pumpWatchLaterScreen(tester, cubit);

        await cubit.fetchWatchLater();
        await tester.pump();

        // Act
        await openWatchLaterRemoveMenu(tester);

        await tester.tap(find.text(S.current.removeFromWatchLater));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Assert: Previous videos are preserved.
        expect(cubit.state, isA<WatchLaterError>());

        expect(cubit.state.feed!.items, hasLength(2));

        expect(find.text('Video video-1'), findsOneWidget);
        expect(find.text('Video video-2'), findsOneWidget);

        // Assert: The screen shows the removal failure message.
        expect(find.text(S.current.watchLaterRemoveFailed), findsOneWidget);

        verify(() => removeFromWatchLaterUseCase(videoId: 'video-1')).called(1);
      },
    );
  });
}

// ======================================================
// Fixtures
// ======================================================

WatchLaterItemEntity createWatchLaterItem(String videoId, {String? title}) {
  return WatchLaterItemEntity(
    id: 'item-$videoId',
    createdAt: DateTime.utc(2026, 12, 1),
    video: WatchLaterVideoEntity(
      id: videoId,
      title: title ?? 'Video $videoId',
      thumbnailUrl: '',
      durationSeconds: 180,
      views: 1500,
      createdAt: DateTime.utc(2026, 11, 30),
      channel: const WatchLaterChannelEntity(
        id: 'channel-123',
        title: 'Stream Pro',
        channelImageUrl: '',
      ),
    ),
  );
}

WatchLaterFeedEntity createWatchLaterFeed({
  List<WatchLaterItemEntity>? items,
  int? videoCount,
}) {
  final resolvedItems = items ?? [createWatchLaterItem('video-1')];

  return WatchLaterFeedEntity(
    items: resolvedItems,
    videoCount: videoCount ?? resolvedItems.length,
  );
}

// ======================================================
// Pump Helper
// ======================================================

Future<void> pumpWatchLaterScreen(
  WidgetTester tester,
  WatchLaterCubit cubit,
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
          home: BlocProvider<WatchLaterCubit>.value(
            value: cubit,
            child: const WatchLaterScreen(),
          ),
        );
      },
    ),
  );

  // Avoid pumpAndSettle because Shimmer animation is continuous.
  await tester.pump();
}

Future<void> openWatchLaterRemoveMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.more_vert).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}
