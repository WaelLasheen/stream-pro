import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/watch_history/domain/use_cases/track_watch_history_use_case.dart';
import 'package:stream_pro/feature/watch_history/presentation/controllers/video_track_cubit/video_track_cubit.dart';
import 'package:stream_pro/feature/watch_history/presentation/controllers/video_track_cubit/video_track_state.dart';

class MockTrackWatchHistoryUseCase extends Mock
    implements TrackWatchHistoryUseCase {}

typedef TrackResult = Either<Failure, void>;

void main() {
  late MockTrackWatchHistoryUseCase trackWatchHistoryUseCase;
  late VideoTrackCubit cubit;

  setUp(() {
    trackWatchHistoryUseCase = MockTrackWatchHistoryUseCase();
    cubit = VideoTrackCubit(trackWatchHistoryUseCase);
  });

  const videoId = 'video-123';
  const watchedSeconds = 40;

  const failure = ServerFailure('Something went wrong', statusCode: 500);

  group('syncProgress', () {
    blocTest<VideoTrackCubit, VideoTrackState>(
      'should not track when there is no active video',
      build: () => cubit,
      act: (cubit) => cubit.syncProgress(),
      expect: () => [],
      verify: (_) {
        verifyNever(
          () => trackWatchHistoryUseCase.call(
            videoId: any(named: 'videoId'),
            watchedSeconds: any(named: 'watchedSeconds'),
          ),
        );
      },
    );

    blocTest<VideoTrackCubit, VideoTrackState>(
      'should not track when progress has not changed',
      build: () => cubit,
      act: (cubit) async {
        cubit.startTracking(
          videoId: videoId,
          initialWatchedSeconds: watchedSeconds,
        );

        await cubit.syncProgress();
      },
      expect: () => [],
      verify: (_) {
        verifyNever(
          () => trackWatchHistoryUseCase.call(
            videoId: any(named: 'videoId'),
            watchedSeconds: any(named: 'watchedSeconds'),
          ),
        );
      },
    );

    blocTest<VideoTrackCubit, VideoTrackState>(
      'should track current progress and emit success when sync succeeds',
      build: () {
        when(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        return cubit;
      },
      act: (cubit) async {
        cubit.startTracking(videoId: videoId);
        cubit.updatePosition(watchedSeconds);

        await cubit.syncProgress();
      },
      expect: () => [VideoTrackSuccess()],
      verify: (_) {
        verify(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).called(1);
      },
    );

    blocTest<VideoTrackCubit, VideoTrackState>(
      'should emit failure when sync request fails',
      build: () {
        when(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).thenAnswer((_) async => const Left<Failure, void>(failure));

        return cubit;
      },
      act: (cubit) async {
        cubit.startTracking(videoId: videoId);
        cubit.updatePosition(watchedSeconds);

        await cubit.syncProgress();
      },
      expect: () => [VideoTrackFailure(failure.message)],
      verify: (_) {
        verify(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).called(1);
      },
    );

    blocTest<VideoTrackCubit, VideoTrackState>(
      'should not retry the same checkpoint after sync failure',
      build: () {
        when(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).thenAnswer((_) async => const Left<Failure, void>(failure));

        return cubit;
      },
      act: (cubit) async {
        cubit.startTracking(videoId: videoId);
        cubit.updatePosition(watchedSeconds);

        await cubit.syncProgress();
        await cubit.syncProgress();
      },
      expect: () => [VideoTrackFailure(failure.message)],
      verify: (_) {
        verify(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).called(1);
      },
    );

    blocTest<VideoTrackCubit, VideoTrackState>(
      'should track new progress after a previous sync failure',
      build: () {
        when(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: 40,
          ),
        ).thenAnswer((_) async => const Left<Failure, void>(failure));

        when(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: 45,
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        return cubit;
      },
      act: (cubit) async {
        cubit.startTracking(videoId: videoId);

        cubit.updatePosition(40);
        await cubit.syncProgress();

        cubit.updatePosition(45);
        await cubit.syncProgress();
      },
      expect: () => [VideoTrackFailure(failure.message), VideoTrackSuccess()],
      verify: (_) {
        verifyInOrder([
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: 40,
          ),
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: 45,
          ),
        ]);
      },
    );

    blocTest<VideoTrackCubit, VideoTrackState>(
      'should ignore duplicate sync while the same request is pending',
      build: () {
        when(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return const Right<Failure, void>(null);
        });

        return cubit;
      },
      act: (cubit) async {
        cubit.startTracking(videoId: videoId);
        cubit.updatePosition(watchedSeconds);

        final firstRequest = cubit.syncProgress();

        // Same checkpoint while the first request is pending.
        await cubit.syncProgress();

        await firstRequest;
      },
      expect: () => [VideoTrackSuccess()],
      verify: (_) {
        verify(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).called(1);
      },
    );
  });

  group('startTracking', () {
    blocTest<VideoTrackCubit, VideoTrackState>(
      'should initialize video tracking with the provided position',
      build: () {
        when(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: 50,
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        return cubit;
      },
      act: (cubit) async {
        cubit.startTracking(videoId: videoId, initialWatchedSeconds: 20);

        // Initial position is already the last attempted position.
        await cubit.syncProgress();

        cubit.updatePosition(50);
        await cubit.syncProgress();
      },
      expect: () => [VideoTrackSuccess()],
      verify: (_) {
        verify(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: 50,
          ),
        ).called(1);

        verifyNever(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: 20,
          ),
        );
      },
    );

    test('should sync changed progress after ten seconds', () {
      fakeAsync((async) {
        when(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: 10,
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        final timerCubit = VideoTrackCubit(trackWatchHistoryUseCase);

        timerCubit.startTracking(videoId: videoId);
        timerCubit.updatePosition(10);

        async.elapse(const Duration(seconds: 9));
        async.flushMicrotasks();

        verifyNever(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: 10,
          ),
        );

        async.elapse(const Duration(seconds: 1));
        async.flushMicrotasks();

        verify(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: 10,
          ),
        ).called(1);

        unawaited(timerCubit.close());
      });
    });

    test('should not sync when progress has not changed after ten seconds', () {
      fakeAsync((async) {
        final timerCubit = VideoTrackCubit(trackWatchHistoryUseCase);

        timerCubit.startTracking(videoId: videoId, initialWatchedSeconds: 10);

        async.elapse(const Duration(seconds: 10));
        async.flushMicrotasks();

        verifyNever(
          () => trackWatchHistoryUseCase.call(
            videoId: any(named: 'videoId'),
            watchedSeconds: any(named: 'watchedSeconds'),
          ),
        );

        unawaited(timerCubit.close());
      });
    });
  });

  group('flushCurrentProgress', () {
    blocTest<VideoTrackCubit, VideoTrackState>(
      'should sync unsynced progress and clear the active tracking session',
      build: () {
        when(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        return cubit;
      },
      act: (cubit) async {
        cubit.startTracking(videoId: videoId);
        cubit.updatePosition(watchedSeconds);

        await cubit.flushCurrentProgress();

        // No active video remains after flush.
        await cubit.syncProgress();
      },
      expect: () => [VideoTrackSuccess()],
      verify: (_) {
        verify(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).called(1);
      },
    );

    blocTest<VideoTrackCubit, VideoTrackState>(
      'should not track when there is no active session to flush',
      build: () => cubit,
      act: (cubit) => cubit.flushCurrentProgress(),
      expect: () => [],
      verify: (_) {
        verifyNever(
          () => trackWatchHistoryUseCase.call(
            videoId: any(named: 'videoId'),
            watchedSeconds: any(named: 'watchedSeconds'),
          ),
        );
      },
    );

    blocTest<VideoTrackCubit, VideoTrackState>(
      'should not track when current watched seconds are zero',
      build: () => cubit,
      act: (cubit) async {
        cubit.startTracking(videoId: videoId);
        await cubit.flushCurrentProgress();
      },
      expect: () => [],
      verify: (_) {
        verifyNever(
          () => trackWatchHistoryUseCase.call(
            videoId: any(named: 'videoId'),
            watchedSeconds: any(named: 'watchedSeconds'),
          ),
        );
      },
    );

    blocTest<VideoTrackCubit, VideoTrackState>(
      'should not send the same progress again when it was already synced',
      build: () {
        when(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        return cubit;
      },
      act: (cubit) async {
        cubit.startTracking(videoId: videoId);
        cubit.updatePosition(watchedSeconds);

        await cubit.syncProgress();
        await cubit.flushCurrentProgress();
      },
      expect: () => [VideoTrackSuccess()],
      verify: (_) {
        verify(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).called(1);
      },
    );
  });

  group('close', () {
    test('should cancel periodic timer when cubit is closed', () {
      fakeAsync((async) {
        when(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        final timerCubit = VideoTrackCubit(trackWatchHistoryUseCase);

        timerCubit.startTracking(videoId: videoId);
        timerCubit.updatePosition(watchedSeconds);

        unawaited(timerCubit.close());

        async.elapse(const Duration(seconds: 10));
        async.flushMicrotasks();

        verifyNever(
          () => trackWatchHistoryUseCase.call(
            videoId: videoId,
            watchedSeconds: watchedSeconds,
          ),
        );
      });
    });
  });
}
