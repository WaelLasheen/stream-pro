import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/watch_history/domain/entities/watch_history_channel_entity.dart';
import 'package:stream_pro/feature/watch_history/domain/entities/watch_history_entity.dart';
import 'package:stream_pro/feature/watch_history/domain/entities/watch_history_item_entity.dart';
import 'package:stream_pro/feature/watch_history/domain/entities/watch_history_video_entity.dart';
import 'package:stream_pro/feature/watch_history/domain/use_cases/get_watch_history_use_case.dart';
import 'package:stream_pro/feature/watch_history/presentation/controllers/watch_history_cubit/watch_history_cubit.dart';
import 'package:stream_pro/feature/watch_history/presentation/controllers/watch_history_cubit/watch_history_state.dart';

class MockGetWatchHistoryUseCase extends Mock
    implements GetWatchHistoryUseCase {}

typedef WatchHistoryResult = Either<Failure, List<WatchHistoryEntity>>;

WatchHistoryItemEntity createItem(String id) {
  return WatchHistoryItemEntity(
    id: id,
    video: WatchHistoryVideoEntity(
      id: 'video-$id',
      title: 'Video $id',
      thumbnailUrl: 'https://example.com/$id.jpg',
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

WatchHistoryEntity createGroup(
  String label,
  List<WatchHistoryItemEntity> items,
) {
  return WatchHistoryEntity(label: label, items: items);
}

void main() {
  late MockGetWatchHistoryUseCase getWatchHistoryUseCase;
  late WatchHistoryCubit cubit;

  setUp(() {
    getWatchHistoryUseCase = MockGetWatchHistoryUseCase();
    cubit = WatchHistoryCubit(getWatchHistoryUseCase);
  });

  final todayGroup = createGroup('Today', [
    createItem('item-1'),
    createItem('item-2'),
  ]);

  final updatedTodayGroup = createGroup('Today', [createItem('item-3')]);

  final yesterdayGroup = createGroup('Yesterday', [createItem('item-4')]);

  const failure = ServerFailure('Something went wrong', statusCode: 500);

  group('fetchWatchHistory', () {
    blocTest<WatchHistoryCubit, WatchHistoryState>(
      'should emit loading then loaded when fetch succeeds',
      build: () {
        when(() => getWatchHistoryUseCase.call(cursor: null)).thenAnswer(
          (_) async => Right<Failure, List<WatchHistoryEntity>>([todayGroup]),
        );

        return cubit;
      },
      act: (cubit) => cubit.fetchWatchHistory(),
      expect: () => [
        WatchHistoryLoading(),
        WatchHistoryLoaded(groups: [todayGroup]),
      ],
      verify: (_) {
        verify(() => getWatchHistoryUseCase.call(cursor: null)).called(1);
      },
    );

    blocTest<WatchHistoryCubit, WatchHistoryState>(
      'should emit loading and error when fetch fails, then allow retry',
      build: () {
        var attempts = 0;

        when(() => getWatchHistoryUseCase.call(cursor: null)).thenAnswer((
          _,
        ) async {
          attempts++;

          if (attempts == 1) {
            return const Left<Failure, List<WatchHistoryEntity>>(failure);
          }

          return Right<Failure, List<WatchHistoryEntity>>([todayGroup]);
        });

        return cubit;
      },
      act: (cubit) async {
        await cubit.fetchWatchHistory();
        await cubit.fetchWatchHistory();
      },
      expect: () => [
        WatchHistoryLoading(),
        WatchHistoryError(message: failure.message),
        WatchHistoryLoading(),
        WatchHistoryLoaded(groups: [todayGroup]),
      ],
      verify: (_) {
        verify(() => getWatchHistoryUseCase.call(cursor: null)).called(2);
      },
    );

    blocTest<WatchHistoryCubit, WatchHistoryState>(
      'should emit loading then empty when fetch returns empty data',
      build: () {
        when(() => getWatchHistoryUseCase.call(cursor: null)).thenAnswer(
          (_) async => const Right<Failure, List<WatchHistoryEntity>>([]),
        );

        return cubit;
      },
      act: (cubit) => cubit.fetchWatchHistory(),
      expect: () => [WatchHistoryLoading(), WatchHistoryEmpty()],
      verify: (_) {
        verify(() => getWatchHistoryUseCase.call(cursor: null)).called(1);
      },
    );
  });

  group('silent refresh', () {
    blocTest<WatchHistoryCubit, WatchHistoryState>(
      'should update groups without emitting loading when refresh succeeds',
      build: () {
        when(() => getWatchHistoryUseCase.call(cursor: null)).thenAnswer(
          (_) async =>
              Right<Failure, List<WatchHistoryEntity>>([yesterdayGroup]),
        );

        return cubit;
      },
      seed: () => WatchHistoryLoaded(groups: [todayGroup]),
      act: (cubit) => cubit.fetchWatchHistory(silent: true),
      expect: () => [
        WatchHistoryLoaded(groups: [yesterdayGroup]),
      ],
      verify: (_) {
        verify(() => getWatchHistoryUseCase.call(cursor: null)).called(1);
      },
    );

    blocTest<WatchHistoryCubit, WatchHistoryState>(
      'should preserve current state when silent refresh fails and allow retry',
      build: () {
        var attempts = 0;

        when(() => getWatchHistoryUseCase.call(cursor: null)).thenAnswer((
          _,
        ) async {
          attempts++;

          if (attempts == 1) {
            return const Left<Failure, List<WatchHistoryEntity>>(failure);
          }

          return Right<Failure, List<WatchHistoryEntity>>([yesterdayGroup]);
        });

        return cubit;
      },
      seed: () => WatchHistoryLoaded(groups: [todayGroup]),
      act: (cubit) async {
        await cubit.fetchWatchHistory(silent: true);

        expect(cubit.state, WatchHistoryLoaded(groups: [todayGroup]));

        await cubit.fetchWatchHistory(silent: true);
      },
      expect: () => [
        WatchHistoryLoaded(groups: [yesterdayGroup]),
      ],
      verify: (_) {
        verify(() => getWatchHistoryUseCase.call(cursor: null)).called(2);
      },
    );
  });

  group('fetchMore', () {
    blocTest<WatchHistoryCubit, WatchHistoryState>(
      'should merge incoming groups and items when fetch more succeeds',
      build: () {
        when(() => getWatchHistoryUseCase.call(cursor: 'item-2')).thenAnswer(
          (_) async => Right<Failure, List<WatchHistoryEntity>>([
            updatedTodayGroup,
            yesterdayGroup,
          ]),
        );

        return cubit;
      },
      seed: () => WatchHistoryLoaded(groups: [todayGroup]),
      act: (cubit) => cubit.fetchMore(),
      expect: () => [
        WatchHistoryLoaded(groups: [todayGroup], isLoadingMore: true),
        WatchHistoryLoaded(
          groups: [
            createGroup('Today', [
              createItem('item-1'),
              createItem('item-2'),
              createItem('item-3'),
            ]),
            yesterdayGroup,
          ],
        ),
      ],
      verify: (_) {
        verify(() => getWatchHistoryUseCase.call(cursor: 'item-2')).called(1);

        // The original state must remain unchanged.
        expect(todayGroup.items, hasLength(2));
      },
    );

    blocTest<WatchHistoryCubit, WatchHistoryState>(
      'should preserve current groups when fetch more fails and allow retry',
      build: () {
        var attempts = 0;

        when(() => getWatchHistoryUseCase.call(cursor: 'item-2')).thenAnswer((
          _,
        ) async {
          attempts++;

          if (attempts == 1) {
            return const Left<Failure, List<WatchHistoryEntity>>(failure);
          }

          return Right<Failure, List<WatchHistoryEntity>>([yesterdayGroup]);
        });

        return cubit;
      },
      seed: () => WatchHistoryLoaded(groups: [todayGroup]),
      act: (cubit) async {
        await cubit.fetchMore();
        await cubit.fetchMore();
      },
      expect: () => [
        WatchHistoryLoaded(groups: [todayGroup], isLoadingMore: true),
        WatchHistoryError(message: failure.message, groups: [todayGroup]),
        WatchHistoryLoaded(groups: [todayGroup], isLoadingMore: true),
        WatchHistoryLoaded(groups: [todayGroup, yesterdayGroup]),
      ],
      verify: (_) {
        verify(() => getWatchHistoryUseCase.call(cursor: 'item-2')).called(2);
      },
    );

    blocTest<WatchHistoryCubit, WatchHistoryState>(
      'should stop pagination when fetch more returns empty data',
      build: () {
        when(() => getWatchHistoryUseCase.call(cursor: 'item-2')).thenAnswer(
          (_) async => const Right<Failure, List<WatchHistoryEntity>>([]),
        );

        return cubit;
      },
      seed: () => WatchHistoryLoaded(groups: [todayGroup]),
      act: (cubit) => cubit.fetchMore(),
      expect: () => [
        WatchHistoryLoaded(groups: [todayGroup], isLoadingMore: true),
        WatchHistoryLoaded(groups: [todayGroup], hasMore: false),
      ],
      verify: (_) {
        verify(() => getWatchHistoryUseCase.call(cursor: 'item-2')).called(1);
      },
    );
  });

  group('processing guard', () {
    late Completer<WatchHistoryResult> completer;

    blocTest<WatchHistoryCubit, WatchHistoryState>(
      'should ignore other operations while normal fetch is processing',
      build: () {
        completer = Completer<WatchHistoryResult>();

        when(
          () => getWatchHistoryUseCase.call(cursor: any(named: 'cursor')),
        ).thenAnswer((_) => completer.future);

        return cubit;
      },
      act: (cubit) async {
        final request = cubit.fetchWatchHistory();

        await cubit.fetchWatchHistory();
        await cubit.fetchWatchHistory(silent: true);
        await cubit.fetchMore();

        completer.complete(
          Right<Failure, List<WatchHistoryEntity>>([todayGroup]),
        );

        await request;
      },
      expect: () => [
        WatchHistoryLoading(),
        WatchHistoryLoaded(groups: [todayGroup]),
      ],
      verify: (_) {
        verify(
          () => getWatchHistoryUseCase.call(cursor: any(named: 'cursor')),
        ).called(1);
      },
    );

    blocTest<WatchHistoryCubit, WatchHistoryState>(
      'should ignore other operations while silent refresh is processing',
      build: () {
        completer = Completer<WatchHistoryResult>();

        when(
          () => getWatchHistoryUseCase.call(cursor: any(named: 'cursor')),
        ).thenAnswer((_) => completer.future);

        return cubit;
      },
      seed: () => WatchHistoryLoaded(groups: [todayGroup]),
      act: (cubit) async {
        final request = cubit.fetchWatchHistory(silent: true);

        await cubit.fetchMore();
        await cubit.fetchWatchHistory();
        await cubit.fetchWatchHistory(silent: true);

        completer.complete(
          Right<Failure, List<WatchHistoryEntity>>([yesterdayGroup]),
        );

        await request;
      },
      expect: () => [
        WatchHistoryLoaded(groups: [yesterdayGroup]),
      ],
      verify: (_) {
        verify(
          () => getWatchHistoryUseCase.call(cursor: any(named: 'cursor')),
        ).called(1);
      },
    );

    blocTest<WatchHistoryCubit, WatchHistoryState>(
      'should ignore other operations while fetch more is processing',
      build: () {
        completer = Completer<WatchHistoryResult>();

        when(
          () => getWatchHistoryUseCase.call(cursor: any(named: 'cursor')),
        ).thenAnswer((_) => completer.future);

        return cubit;
      },
      seed: () => WatchHistoryLoaded(groups: [todayGroup]),
      act: (cubit) async {
        final request = cubit.fetchMore();

        await cubit.fetchMore();
        await cubit.fetchWatchHistory(silent: true);
        await cubit.fetchWatchHistory();

        completer.complete(
          Right<Failure, List<WatchHistoryEntity>>([yesterdayGroup]),
        );

        await request;
      },
      expect: () => [
        WatchHistoryLoaded(groups: [todayGroup], isLoadingMore: true),
        WatchHistoryLoaded(groups: [todayGroup, yesterdayGroup]),
      ],
      verify: (_) {
        verify(
          () => getWatchHistoryUseCase.call(cursor: any(named: 'cursor')),
        ).called(1);
      },
    );
  });
}
