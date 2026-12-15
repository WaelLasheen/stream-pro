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
import 'package:stream_pro/core/routing/app_routes.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/load_more_error_widget.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_widget.dart';
import 'package:stream_pro/core/shared/widgets/shimmer_list/shimmer_list.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_widget.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/video_details/presentation/args/video_details_args.dart';
import 'package:stream_pro/feature/watch_history/domain/entities/watch_history_channel_entity.dart';
import 'package:stream_pro/feature/watch_history/domain/entities/watch_history_entity.dart';
import 'package:stream_pro/feature/watch_history/domain/entities/watch_history_item_entity.dart';
import 'package:stream_pro/feature/watch_history/domain/entities/watch_history_video_entity.dart';
import 'package:stream_pro/feature/watch_history/domain/use_cases/get_watch_history_use_case.dart';
import 'package:stream_pro/feature/watch_history/presentation/controllers/watch_history_cubit/watch_history_cubit.dart';
import 'package:stream_pro/feature/watch_history/presentation/controllers/watch_history_cubit/watch_history_state.dart';
import 'package:stream_pro/feature/watch_history/presentation/screens/watch_history_screen.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/add_to_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/is_in_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/toggle_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_cubit.dart';
import 'package:stream_pro/generated/l10n.dart';

class MockGetWatchHistoryUseCase extends Mock
    implements GetWatchHistoryUseCase {}

class MockIsInWatchLaterUseCase extends Mock implements IsInWatchLaterUseCase {}

class MockAddToWatchLaterUseCase extends Mock
    implements AddToWatchLaterUseCase {}

class MockToggleWatchLaterUseCase extends Mock
    implements ToggleWatchLaterUseCase {}

typedef WatchHistoryResult = Either<Failure, List<WatchHistoryEntity>>;

// ======================================================
// Test Fixtures
// ======================================================

WatchHistoryItemEntity createWatchHistoryItem({
  required String historyId,
  required String videoId,
  required String title,
}) {
  return WatchHistoryItemEntity(
    id: historyId,
    video: WatchHistoryVideoEntity(
      id: videoId,
      title: title,
      thumbnailUrl: 'https://example.com/$videoId.jpg',
      durationSeconds: 300,
    ),
    watchedSeconds: 120,
    videoDuration: 300,
    completionRate: 0.4,
    lastWatchedAt: '2026-12-14T10:00:00.000Z',
    channel: const WatchHistoryChannelEntity(
      id: 'channel-1',
      title: 'Test Channel',
      channelImageUrl: 'https://example.com/channel.jpg',
    ),
  );
}

WatchHistoryEntity createWatchHistoryGroup({
  required String label,
  required List<WatchHistoryItemEntity> items,
}) {
  return WatchHistoryEntity(label: label, items: items);
}

List<WatchHistoryItemEntity> createWatchHistoryItems({
  required int count,
  String historyPrefix = 'history',
  String videoPrefix = 'video',
  String titlePrefix = 'Video',
}) {
  return List.generate(
    count,
    (index) => createWatchHistoryItem(
      historyId: '$historyPrefix-${index + 1}',
      videoId: '$videoPrefix-${index + 1}',
      title: '$titlePrefix ${index + 1}',
    ),
  );
}

void main() {
  late MockGetWatchHistoryUseCase getWatchHistoryUseCase;

  late MockIsInWatchLaterUseCase isInWatchLaterUseCase;
  late MockAddToWatchLaterUseCase addToWatchLaterUseCase;
  late MockToggleWatchLaterUseCase toggleWatchLaterUseCase;

  late WatchHistoryCubit cubit;
  late WatchLaterButtonCubit watchLaterButtonCubit;

  setUp(() {
    getWatchHistoryUseCase = MockGetWatchHistoryUseCase();

    isInWatchLaterUseCase = MockIsInWatchLaterUseCase();
    addToWatchLaterUseCase = MockAddToWatchLaterUseCase();
    toggleWatchLaterUseCase = MockToggleWatchLaterUseCase();

    cubit = WatchHistoryCubit(getWatchHistoryUseCase);

    watchLaterButtonCubit = WatchLaterButtonCubit(
      isInWatchLaterUseCase: isInWatchLaterUseCase,
      addToWatchLaterUseCase: addToWatchLaterUseCase,
      toggleWatchLaterUseCase: toggleWatchLaterUseCase,
    );
  });

  tearDown(() async {
    await cubit.close();
    await watchLaterButtonCubit.close();
  });

  group('WatchHistoryScreen - Initial States', () {
    testWidgets('should display shimmer while initial fetch is pending', (
      tester,
    ) async {
      // Arrange
      final completer = Completer<WatchHistoryResult>();

      when(
        () => getWatchHistoryUseCase(cursor: null),
      ).thenAnswer((_) => completer.future);

      await pumpWatchHistoryScreen(tester, cubit, watchLaterButtonCubit);

      // Act
      final fetchFuture = cubit.fetchWatchHistory();

      await tester.pump();

      // Assert
      expect(cubit.state, isA<WatchHistoryLoading>());
      expect(find.byType(ShimmerList), findsOneWidget);
      expect(find.byType(VideoCardWidget), findsNothing);

      // Complete the pending request.
      completer.complete(
        Right<Failure, List<WatchHistoryEntity>>([
          createWatchHistoryGroup(
            label: 'Today',
            items: createWatchHistoryItems(count: 1),
          ),
        ]),
      );

      await fetchFuture;
      await tester.pump();
    });

    testWidgets('should display watch history groups when fetch succeeds', (
      tester,
    ) async {
      // Arrange
      final group = createWatchHistoryGroup(
        label: 'Today',
        items: [
          createWatchHistoryItem(
            historyId: 'history-1',
            videoId: 'video-1',
            title: 'Flutter Testing',
          ),
          createWatchHistoryItem(
            historyId: 'history-2',
            videoId: 'video-2',
            title: 'Dart Fundamentals',
          ),
        ],
      );

      when(() => getWatchHistoryUseCase(cursor: null)).thenAnswer(
        (_) async => Right<Failure, List<WatchHistoryEntity>>([group]),
      );

      await pumpWatchHistoryScreen(tester, cubit, watchLaterButtonCubit);

      // Act
      await cubit.fetchWatchHistory();
      await tester.pump();

      // Assert
      expect(find.byType(VideoCardWidget), findsNWidgets(2));

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Flutter Testing'), findsOneWidget);
      expect(find.text('Dart Fundamentals'), findsOneWidget);

      expect(find.byType(ShimmerList), findsNothing);
      expect(find.byType(AppEmptyWidget), findsNothing);
      expect(find.byType(AppErrorWidget), findsNothing);

      verify(() => getWatchHistoryUseCase(cursor: null)).called(1);
    });

    testWidgets('should display empty widget when watch history is empty', (
      tester,
    ) async {
      // Arrange
      when(() => getWatchHistoryUseCase(cursor: null)).thenAnswer(
        (_) async => const Right<Failure, List<WatchHistoryEntity>>([]),
      );

      await pumpWatchHistoryScreen(tester, cubit, watchLaterButtonCubit);

      // Act
      await cubit.fetchWatchHistory();
      await tester.pump();

      // Assert
      expect(find.byType(AppEmptyWidget), findsOneWidget);
      expect(find.text(S.current.noWatchHistoryFoundMessage), findsOneWidget);

      expect(find.byType(VideoCardWidget), findsNothing);
      expect(find.byType(ShimmerList), findsNothing);

      verify(() => getWatchHistoryUseCase(cursor: null)).called(1);
    });

    testWidgets('should display error and retry fetching watch history', (
      tester,
    ) async {
      // Arrange
      const errorMessage = 'Failed to load watch history';

      final group = createWatchHistoryGroup(
        label: 'Today',
        items: createWatchHistoryItems(count: 1),
      );

      var requestCount = 0;

      when(() => getWatchHistoryUseCase(cursor: null)).thenAnswer((_) async {
        requestCount++;

        if (requestCount == 1) {
          return const Left<Failure, List<WatchHistoryEntity>>(
            ServerFailure(errorMessage),
          );
        }

        return Right<Failure, List<WatchHistoryEntity>>([group]);
      });

      await pumpWatchHistoryScreen(tester, cubit, watchLaterButtonCubit);

      // Initial fetch.
      await cubit.fetchWatchHistory();
      await tester.pump();

      // Assert: Initial error.
      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);
      expect(find.text(S.current.retry), findsOneWidget);

      expect(find.byType(VideoCardWidget), findsNothing);

      // Act: Retry.
      await tester.tap(find.text(S.current.retry));
      await tester.pump();
      await tester.pump();

      // Assert: Data is displayed.
      expect(find.byType(VideoCardWidget), findsOneWidget);
      expect(find.text('Video 1'), findsOneWidget);

      expect(find.byType(AppErrorWidget), findsNothing);
      expect(find.byType(ShimmerList), findsNothing);

      verify(() => getWatchHistoryUseCase(cursor: null)).called(2);
    });
  });

  group('WatchHistoryScreen - Pull To Refresh', () {
    testWidgets('should replace current groups when pull to refresh succeeds', (
      tester,
    ) async {
      // Arrange
      final oldGroup = createWatchHistoryGroup(
        label: 'Today',
        items: createWatchHistoryItems(count: 12, titlePrefix: 'Old Video'),
      );

      final updatedGroup = createWatchHistoryGroup(
        label: 'Today',
        items: createWatchHistoryItems(
          count: 2,
          historyPrefix: 'updated-history',
          videoPrefix: 'updated-video',
          titlePrefix: 'Updated Video',
        ),
      );

      final refreshCompleter = Completer<WatchHistoryResult>();
      var requestCount = 0;

      when(() => getWatchHistoryUseCase(cursor: null)).thenAnswer((_) {
        requestCount++;

        if (requestCount == 1) {
          return Future.value(
            Right<Failure, List<WatchHistoryEntity>>([oldGroup]),
          );
        }

        return refreshCompleter.future;
      });

      await pumpWatchHistoryScreen(tester, cubit, watchLaterButtonCubit);

      await cubit.fetchWatchHistory();
      await tester.pump();

      expect(find.text('Old Video 1'), findsOneWidget);

      // Act: Pull down to refresh.
      await tester.drag(find.byType(ListView).first, const Offset(0, 700));

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Assert: Refresh request is running.
      expect(cubit.state, isA<WatchHistoryLoading>());
      expect(find.byType(ShimmerList), findsOneWidget);

      verify(() => getWatchHistoryUseCase(cursor: null)).called(2);

      // Complete refresh.
      refreshCompleter.complete(
        Right<Failure, List<WatchHistoryEntity>>([updatedGroup]),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      // Assert: Updated data replaces old data.
      expect(find.text('Updated Video 1'), findsOneWidget);
      expect(find.text('Updated Video 2'), findsOneWidget);

      expect(find.text('Old Video 1'), findsNothing);
      expect(cubit.state, isA<WatchHistoryLoaded>());
    });
  });

  group('WatchHistoryScreen - Pagination', () {
    testWidgets('should load and merge next page when scrolling near the end', (
      tester,
    ) async {
      // Arrange
      final firstPage = createWatchHistoryGroup(
        label: 'Today',
        items: createWatchHistoryItems(count: 12),
      );

      final nextPage = createWatchHistoryGroup(
        label: 'Today',
        items: [
          createWatchHistoryItem(
            historyId: 'history-13',
            videoId: 'video-13',
            title: 'Video 13',
          ),
        ],
      );

      final completer = Completer<WatchHistoryResult>();

      when(() => getWatchHistoryUseCase(cursor: null)).thenAnswer(
        (_) async => Right<Failure, List<WatchHistoryEntity>>([firstPage]),
      );

      when(
        () => getWatchHistoryUseCase(cursor: 'history-12'),
      ).thenAnswer((_) => completer.future);

      await pumpWatchHistoryScreen(tester, cubit, watchLaterButtonCubit);

      await cubit.fetchWatchHistory();
      await tester.pump();

      // Act: Scroll near the end of the list.
      await tester.drag(find.byType(ListView).first, const Offset(0, -5000));

      await tester.pump();

      // Assert: Pagination is running.
      expect(
        cubit.state,
        isA<WatchHistoryLoaded>().having(
          (state) => state.isLoadingMore,
          'isLoadingMore',
          true,
        ),
      );

      verify(() => getWatchHistoryUseCase(cursor: 'history-12')).called(1);

      // Complete next page.
      completer.complete(Right<Failure, List<WatchHistoryEntity>>([nextPage]));

      await tester.pump();
      await tester.pump();

      // Assert: Groups are merged.
      expect(cubit.state, isA<WatchHistoryLoaded>());

      final loadedState = cubit.state as WatchHistoryLoaded;

      expect(loadedState.groups, hasLength(1));
      expect(loadedState.groups.first.items, hasLength(13));

      expect(find.text('Video 13'), findsOneWidget);
      expect(find.byType(LoadMoreErrorWidget), findsNothing);
    });

    testWidgets(
      'should preserve previous videos and display load more error when pagination fails',
      (tester) async {
        // Arrange
        const errorMessage = 'Could not load more videos';

        final firstPage = createWatchHistoryGroup(
          label: 'Today',
          items: createWatchHistoryItems(count: 12),
        );

        when(() => getWatchHistoryUseCase(cursor: null)).thenAnswer(
          (_) async => Right<Failure, List<WatchHistoryEntity>>([firstPage]),
        );

        when(() => getWatchHistoryUseCase(cursor: 'history-12')).thenAnswer(
          (_) async => const Left<Failure, List<WatchHistoryEntity>>(
            ServerFailure(errorMessage),
          ),
        );

        await pumpWatchHistoryScreen(tester, cubit, watchLaterButtonCubit);

        await cubit.fetchWatchHistory();
        await tester.pump();

        // Act: Trigger pagination.
        await tester.drag(find.byType(ListView).first, const Offset(0, -5000));

        await tester.pump();
        await tester.pump();

        // Assert: Previous groups are preserved.
        expect(
          cubit.state,
          isA<WatchHistoryError>().having((state) => state.groups, 'groups', [
            firstPage,
          ]),
        );

        expect(
          (cubit.state as WatchHistoryError).groups.first.items,
          hasLength(12),
        );

        expect(find.byType(LoadMoreErrorWidget), findsOneWidget);
        expect(find.text(errorMessage), findsOneWidget);
        expect(find.text(S.current.retry), findsOneWidget);

        expect(find.text('Video 1'), findsOneWidget);
      },
    );

    testWidgets(
      'should retry pagination and append new videos after retry succeeds',
      (tester) async {
        // Arrange
        const errorMessage = 'Could not load more videos';

        final firstPage = createWatchHistoryGroup(
          label: 'Today',
          items: createWatchHistoryItems(count: 12),
        );

        final nextPage = createWatchHistoryGroup(
          label: 'Today',
          items: [
            createWatchHistoryItem(
              historyId: 'history-13',
              videoId: 'video-13',
              title: 'Video 13',
            ),
          ],
        );

        var paginationRequestCount = 0;

        when(() => getWatchHistoryUseCase(cursor: null)).thenAnswer(
          (_) async => Right<Failure, List<WatchHistoryEntity>>([firstPage]),
        );

        when(() => getWatchHistoryUseCase(cursor: 'history-12')).thenAnswer((
          _,
        ) async {
          paginationRequestCount++;

          if (paginationRequestCount == 1) {
            return const Left<Failure, List<WatchHistoryEntity>>(
              ServerFailure(errorMessage),
            );
          }

          return Right<Failure, List<WatchHistoryEntity>>([nextPage]);
        });

        await pumpWatchHistoryScreen(tester, cubit, watchLaterButtonCubit);

        await cubit.fetchWatchHistory();
        await tester.pump();

        // First pagination attempt.
        await tester.drag(find.byType(ListView).first, const Offset(0, -5000));

        await tester.pump();
        await tester.pump();

        expect(find.byType(LoadMoreErrorWidget), findsOneWidget);
        expect(find.text(errorMessage), findsOneWidget);

        // Act: Retry pagination.
        await tester.ensureVisible(find.text(S.current.retry));
        await tester.pump();

        await tester.tap(find.text(S.current.retry));

        await tester.pump();
        await tester.pump();

        // Assert: Next page is appended.
        expect(cubit.state, isA<WatchHistoryLoaded>());

        final loadedState = cubit.state as WatchHistoryLoaded;

        expect(loadedState.groups.first.items, hasLength(13));
        expect(find.text('Video 13'), findsOneWidget);

        expect(find.byType(LoadMoreErrorWidget), findsNothing);

        verify(() => getWatchHistoryUseCase(cursor: 'history-12')).called(2);
      },
    );
  });

  group('WatchHistoryScreen - Silent Refresh', () {
    testWidgets(
      'should silently update history after returning from video details',
      (tester) async {
        // Arrange
        final oldGroup = createWatchHistoryGroup(
          label: 'Today',
          items: [
            createWatchHistoryItem(
              historyId: 'history-1',
              videoId: 'video-1',
              title: 'Old Video',
            ),
          ],
        );

        final updatedGroup = createWatchHistoryGroup(
          label: 'Today',
          items: [
            createWatchHistoryItem(
              historyId: 'history-2',
              videoId: 'video-2',
              title: 'Updated Video',
            ),
          ],
        );

        final silentCompleter = Completer<WatchHistoryResult>();
        var requestCount = 0;

        when(() => getWatchHistoryUseCase(cursor: null)).thenAnswer((_) {
          requestCount++;

          if (requestCount == 1) {
            return Future.value(
              Right<Failure, List<WatchHistoryEntity>>([oldGroup]),
            );
          }

          return silentCompleter.future;
        });

        await pumpWatchHistoryScreen(tester, cubit, watchLaterButtonCubit);

        await cubit.fetchWatchHistory();
        await tester.pump();

        // Act: Open video details.
        await tester.tap(find.text('Old Video'));
        await tester.pumpAndSettle();

        expect(find.text('Return from video-1'), findsOneWidget);

        // Return to watch history.
        await tester.tap(find.text('Return from video-1'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // Assert: Silent refresh started without loading UI.
        verify(() => getWatchHistoryUseCase(cursor: null)).called(2);

        expect(cubit.state, isA<WatchHistoryLoaded>());

        expect(find.text('Old Video'), findsOneWidget);
        expect(find.byType(ShimmerList), findsNothing);
        expect(find.byType(AppErrorWidget), findsNothing);

        // Complete silent refresh.
        silentCompleter.complete(
          Right<Failure, List<WatchHistoryEntity>>([updatedGroup]),
        );

        await tester.pump();
        await tester.pump();

        // Assert: New data is displayed.
        expect(find.text('Updated Video'), findsOneWidget);
        expect(find.text('Old Video'), findsNothing);
      },
    );

    testWidgets(
      'should preserve current history when silent refresh fails after returning from video details',
      (tester) async {
        // Arrange
        const errorMessage = 'Silent refresh failed';

        final currentGroup = createWatchHistoryGroup(
          label: 'Today',
          items: [
            createWatchHistoryItem(
              historyId: 'history-1',
              videoId: 'video-1',
              title: 'Current Video',
            ),
            createWatchHistoryItem(
              historyId: 'history-2',
              videoId: 'video-2',
              title: 'Another Video',
            ),
          ],
        );

        var requestCount = 0;

        when(() => getWatchHistoryUseCase(cursor: null)).thenAnswer((_) async {
          requestCount++;

          if (requestCount == 1) {
            return Right<Failure, List<WatchHistoryEntity>>([currentGroup]);
          }

          return const Left<Failure, List<WatchHistoryEntity>>(
            ServerFailure(errorMessage),
          );
        });

        await pumpWatchHistoryScreen(tester, cubit, watchLaterButtonCubit);

        await cubit.fetchWatchHistory();
        await tester.pump();

        // Act: Open video details.
        await tester.tap(find.text('Current Video'));
        await tester.pumpAndSettle();

        expect(find.text('Return from video-1'), findsOneWidget);

        // Return to watch history.
        await tester.tap(find.text('Return from video-1'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();

        // Assert: Silent failure is discarded.
        expect(cubit.state, isA<WatchHistoryLoaded>());

        expect(find.text('Current Video'), findsOneWidget);
        expect(find.text('Another Video'), findsOneWidget);

        expect(find.byType(ShimmerList), findsNothing);
        expect(find.byType(AppErrorWidget), findsNothing);

        verify(() => getWatchHistoryUseCase(cursor: null)).called(2);
      },
    );
  });
}

Future<void> pumpWatchHistoryScreen(
  WidgetTester tester,
  WatchHistoryCubit cubit,
  WatchLaterButtonCubit watchLaterButtonCubit,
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
          onGenerateRoute: (settings) {
            if (settings.name == AppRoutes.videoDetails) {
              final args = settings.arguments as VideoDetailsArgs;

              return MaterialPageRoute<void>(
                settings: settings,
                builder: (context) {
                  return Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text('Return from ${args.videoId}'),
                      ),
                    ),
                  );
                },
              );
            }

            return null;
          },
          home: MultiBlocProvider(
            providers: [
              BlocProvider<WatchHistoryCubit>.value(value: cubit),
              BlocProvider<WatchLaterButtonCubit>.value(
                value: watchLaterButtonCubit,
              ),
            ],
            child: const WatchHistoryScreen(),
          ),
        );
      },
    ),
  );

  // Avoid pumpAndSettle because Shimmer animation is continuous.
  await tester.pump();
}
