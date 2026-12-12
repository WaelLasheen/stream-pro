import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_channel_entity.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_feed_entity.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_item_entity.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_video_entity.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/get_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/remove_from_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_cubit/watch_later_cubit.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_cubit/watch_later_state.dart';

class MockGetWatchLaterUseCase extends Mock implements GetWatchLaterUseCase {}

class MockRemoveFromWatchLaterUseCase extends Mock
    implements RemoveFromWatchLaterUseCase {}

class MockFailure extends Mock implements Failure {}

WatchLaterFeedEntity createWatchLaterFeed({
  required List<String> videoIds,
  required int videoCount,
}) {
  return WatchLaterFeedEntity(
    items: videoIds.map((videoId) {
      return WatchLaterItemEntity(
        id: 'item-$videoId',
        createdAt: DateTime.utc(2026, 12, 1, 10),
        video: WatchLaterVideoEntity(
          id: videoId,
          title: 'Video $videoId',
          thumbnailUrl: 'https://example.com/$videoId.png',
          durationSeconds: 600,
          views: 1000,
          createdAt: DateTime.utc(2026, 11, 30, 8),
          channel: const WatchLaterChannelEntity(
            id: 'channel-1',
            title: 'Flutter Development',
            channelImageUrl: 'https://example.com/channel.png',
          ),
        ),
      );
    }).toList(),
    videoCount: videoCount,
  );
}

void main() {
  late MockGetWatchLaterUseCase getWatchLaterUseCase;
  late MockRemoveFromWatchLaterUseCase removeFromWatchLaterUseCase;
  late MockFailure failure;

  const failureMessage = 'Something went wrong';

  setUp(() {
    getWatchLaterUseCase = MockGetWatchLaterUseCase();
    removeFromWatchLaterUseCase = MockRemoveFromWatchLaterUseCase();

    failure = MockFailure();

    when(() => failure.message).thenReturn(failureMessage);
  });

  WatchLaterCubit buildCubit() {
    return WatchLaterCubit(
      getWatchLaterUseCase: getWatchLaterUseCase,
      removeFromWatchLaterUseCase: removeFromWatchLaterUseCase,
    );
  }

  group('Fetch Watch Later', () {
    final feed = createWatchLaterFeed(
      videoIds: ['video-1', 'video-2'],
      videoCount: 2,
    );

    final emptyFeed = createWatchLaterFeed(videoIds: [], videoCount: 0);

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should emit Loading then Loaded when fetch succeeds',
      build: () {
        when(
          () => getWatchLaterUseCase(),
        ).thenAnswer((_) async => Right<Failure, WatchLaterFeedEntity>(feed));

        return buildCubit();
      },
      act: (cubit) => cubit.fetchWatchLater(),
      expect: () => [const WatchLaterLoading(), WatchLaterLoaded(feed: feed)],
      verify: (_) {
        verify(() => getWatchLaterUseCase()).called(1);
      },
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should emit Loading then Initial Error when fetch fails',
      build: () {
        when(
          () => getWatchLaterUseCase(),
        ).thenAnswer((_) async => Left<Failure, WatchLaterFeedEntity>(failure));

        return buildCubit();
      },
      act: (cubit) => cubit.fetchWatchLater(),
      expect: () => [
        const WatchLaterLoading(),
        WatchLaterError(
          message: failureMessage,
          type: WatchLaterErrorType.initial,
        ),
      ],
      verify: (_) {
        verify(() => getWatchLaterUseCase()).called(1);
      },
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should emit Loading then Empty when fetched feed has no items',
      build: () {
        when(() => getWatchLaterUseCase()).thenAnswer(
          (_) async => Right<Failure, WatchLaterFeedEntity>(emptyFeed),
        );

        return buildCubit();
      },
      act: (cubit) => cubit.fetchWatchLater(),
      expect: () => [const WatchLaterLoading(), const WatchLaterEmpty()],
      verify: (_) {
        verify(() => getWatchLaterUseCase()).called(1);
      },
    );
  });

  group('Refresh Watch Later', () {
    final oldFeed = createWatchLaterFeed(
      videoIds: ['old-video'],
      videoCount: 1,
    );

    final updatedFeed = createWatchLaterFeed(
      videoIds: ['new-video-1', 'new-video-2'],
      videoCount: 2,
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should replace the old feed when refresh succeeds',
      build: () {
        when(() => getWatchLaterUseCase()).thenAnswer(
          (_) async => Right<Failure, WatchLaterFeedEntity>(updatedFeed),
        );

        return buildCubit();
      },
      seed: () => WatchLaterLoaded(feed: oldFeed),
      act: (cubit) => cubit.fetchWatchLater(showLoading: false),
      expect: () => [WatchLaterLoaded(feed: updatedFeed)],
      verify: (_) {
        verify(() => getWatchLaterUseCase()).called(1);
      },
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should preserve the old feed and emit Refresh Error when refresh fails',
      build: () {
        when(
          () => getWatchLaterUseCase(),
        ).thenAnswer((_) async => Left<Failure, WatchLaterFeedEntity>(failure));

        return buildCubit();
      },
      seed: () => WatchLaterLoaded(feed: oldFeed),
      act: (cubit) => cubit.fetchWatchLater(showLoading: false),
      expect: () => [
        WatchLaterError(
          message: failureMessage,
          type: WatchLaterErrorType.refresh,
          feed: oldFeed,
        ),
      ],
      verify: (_) {
        verify(() => getWatchLaterUseCase()).called(1);
      },
    );
  });

  group('Fetch More Watch Later', () {
    final currentFeed = createWatchLaterFeed(
      videoIds: ['video-1', 'video-2'],
      videoCount: 4,
    );

    final nextPage = createWatchLaterFeed(
      videoIds: ['video-3', 'video-4'],
      videoCount: 4,
    );

    final expectedFeed = createWatchLaterFeed(
      videoIds: ['video-1', 'video-2', 'video-3', 'video-4'],
      videoCount: 4,
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should append new items and update videoCount when fetch more succeeds',
      build: () {
        when(() => getWatchLaterUseCase(cursor: 'item-video-2')).thenAnswer(
          (_) async => Right<Failure, WatchLaterFeedEntity>(nextPage),
        );

        return buildCubit();
      },
      seed: () => WatchLaterLoaded(feed: currentFeed),
      act: (cubit) => cubit.fetchMore(),
      expect: () => [
        WatchLaterLoaded(feed: currentFeed, isLoadingMore: true),
        WatchLaterLoaded(feed: expectedFeed),
      ],
      verify: (_) {
        verify(() => getWatchLaterUseCase(cursor: 'item-video-2')).called(1);
      },
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should preserve current feed and emit Pagination Error when fetch more fails',
      build: () {
        when(
          () => getWatchLaterUseCase(cursor: 'item-video-2'),
        ).thenAnswer((_) async => Left<Failure, WatchLaterFeedEntity>(failure));

        return buildCubit();
      },
      seed: () => WatchLaterLoaded(feed: currentFeed),
      act: (cubit) => cubit.fetchMore(),
      expect: () => [
        WatchLaterLoaded(feed: currentFeed, isLoadingMore: true),
        WatchLaterError(
          message: failureMessage,
          type: WatchLaterErrorType.pagination,
          feed: currentFeed,
        ),
      ],
      verify: (_) {
        verify(() => getWatchLaterUseCase(cursor: 'item-video-2')).called(1);
      },
    );
  });

  group('Remove From Watch Later', () {
    final currentFeed = createWatchLaterFeed(
      videoIds: ['video-1', 'video-2'],
      videoCount: 2,
    );

    final expectedFeed = createWatchLaterFeed(
      videoIds: ['video-2'],
      videoCount: 1,
    );

    final singleItemFeed = createWatchLaterFeed(
      videoIds: ['video-1'],
      videoCount: 1,
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should remove the selected video and update videoCount when removal succeeds',
      build: () {
        when(
          () => removeFromWatchLaterUseCase(videoId: 'video-1'),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        return buildCubit();
      },
      seed: () => WatchLaterLoaded(feed: currentFeed),
      act: (cubit) => cubit.removeFromWatchLater('video-1'),
      expect: () => [WatchLaterLoaded(feed: expectedFeed)],
      verify: (_) {
        verify(() => removeFromWatchLaterUseCase(videoId: 'video-1')).called(1);
      },
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should emit Empty when the last loaded video is removed successfully',
      build: () {
        when(
          () => removeFromWatchLaterUseCase(videoId: 'video-1'),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        return buildCubit();
      },
      seed: () => WatchLaterLoaded(feed: singleItemFeed),
      act: (cubit) => cubit.removeFromWatchLater('video-1'),
      expect: () => [const WatchLaterEmpty()],
      verify: (_) {
        verify(() => removeFromWatchLaterUseCase(videoId: 'video-1')).called(1);
      },
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should preserve current feed and emit Remove Error when removal fails',
      build: () {
        when(
          () => removeFromWatchLaterUseCase(videoId: 'video-1'),
        ).thenAnswer((_) async => Left<Failure, void>(failure));

        return buildCubit();
      },
      seed: () => WatchLaterLoaded(feed: currentFeed),
      act: (cubit) => cubit.removeFromWatchLater('video-1'),
      expect: () => [
        WatchLaterError(
          message: failureMessage,
          type: WatchLaterErrorType.remove,
          feed: currentFeed,
        ),
      ],
      verify: (_) {
        verify(() => removeFromWatchLaterUseCase(videoId: 'video-1')).called(1);
      },
    );
  });

  group('Operation Guards', () {
    final currentFeed = createWatchLaterFeed(
      videoIds: ['video-1', 'video-2'],
      videoCount: 4,
    );

    final refreshedFeed = createWatchLaterFeed(
      videoIds: ['video-3', 'video-4'],
      videoCount: 4,
    );

    final nextPage = createWatchLaterFeed(
      videoIds: ['video-3', 'video-4'],
      videoCount: 4,
    );

    final expectedFeedAfterPagination = createWatchLaterFeed(
      videoIds: ['video-1', 'video-2', 'video-3', 'video-4'],
      videoCount: 4,
    );

    final expectedFeedAfterRemove = createWatchLaterFeed(
      videoIds: ['video-2'],
      videoCount: 3,
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should prevent fetch more and remove while refresh is processing',
      build: () => buildCubit(),
      seed: () => WatchLaterLoaded(feed: currentFeed),
      act: (cubit) async {
        final refreshCompleter =
            Completer<Either<Failure, WatchLaterFeedEntity>>();

        when(
          () => getWatchLaterUseCase(),
        ).thenAnswer((_) => refreshCompleter.future);

        // Start refresh without waiting for its completion.
        final refreshFuture = cubit.fetchWatchLater(showLoading: false);

        // These operations should be ignored by the guard.
        await cubit.fetchMore();
        await cubit.removeFromWatchLater('video-1');

        // Complete the refresh.
        refreshCompleter.complete(
          Right<Failure, WatchLaterFeedEntity>(refreshedFeed),
        );

        await refreshFuture;
      },
      expect: () => [WatchLaterLoaded(feed: refreshedFeed)],
      verify: (_) {
        verify(() => getWatchLaterUseCase()).called(1);

        verifyNever(() => getWatchLaterUseCase(cursor: 'item-video-2'));

        verifyNever(() => removeFromWatchLaterUseCase(videoId: 'video-1'));
      },
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should prevent refresh and remove while fetch more is processing',
      build: () => buildCubit(),
      seed: () => WatchLaterLoaded(feed: currentFeed),
      act: (cubit) async {
        final completer = Completer<Either<Failure, WatchLaterFeedEntity>>();

        when(
          () => getWatchLaterUseCase(cursor: 'item-video-2'),
        ).thenAnswer((_) => completer.future);

        // Start pagination.
        final fetchMoreFuture = cubit.fetchMore();

        // These operations should be ignored.
        await cubit.fetchWatchLater(showLoading: false);
        await cubit.removeFromWatchLater('video-1');

        // Complete pagination.
        completer.complete(Right<Failure, WatchLaterFeedEntity>(nextPage));

        await fetchMoreFuture;
      },
      expect: () => [
        WatchLaterLoaded(feed: currentFeed, isLoadingMore: true),
        WatchLaterLoaded(feed: expectedFeedAfterPagination),
      ],
      verify: (_) {
        verify(() => getWatchLaterUseCase(cursor: 'item-video-2')).called(1);

        verifyNever(() => getWatchLaterUseCase());

        verifyNever(() => removeFromWatchLaterUseCase(videoId: 'video-1'));
      },
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should prevent refresh and fetch more while remove is processing',
      build: () => buildCubit(),
      seed: () => WatchLaterLoaded(feed: currentFeed),
      act: (cubit) async {
        final completer = Completer<Either<Failure, void>>();

        when(
          () => removeFromWatchLaterUseCase(videoId: 'video-1'),
        ).thenAnswer((_) => completer.future);

        // Start remove.
        final removeFuture = cubit.removeFromWatchLater('video-1');

        // These operations should be ignored.
        await cubit.fetchWatchLater(showLoading: false);
        await cubit.fetchMore();

        // Complete remove.
        completer.complete(const Right<Failure, void>(null));

        await removeFuture;
      },
      expect: () => [WatchLaterLoaded(feed: expectedFeedAfterRemove)],
      verify: (_) {
        verify(() => removeFromWatchLaterUseCase(videoId: 'video-1')).called(1);

        verifyNever(() => getWatchLaterUseCase());

        verifyNever(() => getWatchLaterUseCase(cursor: 'item-video-2'));
      },
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should not fetch more when there are no more items',
      build: () => buildCubit(),
      seed: () => WatchLaterLoaded(
        feed: createWatchLaterFeed(
          videoIds: ['video-1', 'video-2'],
          videoCount: 2,
        ),
      ),
      act: (cubit) => cubit.fetchMore(),
      expect: () => [],
      verify: (_) {
        verifyNever(() => getWatchLaterUseCase(cursor: 'item-video-2'));
      },
    );

    blocTest<WatchLaterCubit, WatchLaterState>(
      'should not remove video when it does not exist in current feed',
      build: () => buildCubit(),
      seed: () => WatchLaterLoaded(feed: currentFeed),
      act: (cubit) => cubit.removeFromWatchLater('video-3'),
      expect: () => [],
      verify: (_) {
        verifyNever(() => removeFromWatchLaterUseCase(videoId: 'video-3'));
      },
    );
  });
}
