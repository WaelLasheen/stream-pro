import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/Likes/domain/use_cases/toggle_like_use_case.dart';
import 'package:stream_pro/feature/Likes/presentation/controllers/likes_cubit/likes_cubit.dart';
import 'package:stream_pro/feature/Likes/presentation/controllers/likes_cubit/likes_state.dart';

class MockToggleLikeUseCase extends Mock implements ToggleLikeUseCase {}

void main() {
  late MockToggleLikeUseCase toggleLikeUseCase;
  late Completer<Either<Failure, void>> completer;

  setUp(() {
    toggleLikeUseCase = MockToggleLikeUseCase();
  });

  const videoId = 'video-1';

  group('init', () {
    blocTest<LikesCubit, LikesState>(
      'should emit LikesInitial with provided values',
      build: () => LikesCubit(toggleLikeUseCase),
      act: (cubit) {
        cubit.init(isLiked: true, likesCount: 10);
      },
      expect: () => [const LikesInitial(isLiked: true, likesCount: 10)],
    );
  });

  group('toggleLike - Like', () {
    blocTest<LikesCubit, LikesState>(
      'should emit LikesUpdated when like succeeds',
      build: () {
        when(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: false),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        return LikesCubit(toggleLikeUseCase);
      },
      act: (cubit) => cubit.toggleLike(videoId),
      expect: () => [const LikesUpdated(isLiked: true, likesCount: 1)],
      verify: (_) {
        verify(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: false),
        ).called(1);

        verifyNever(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: true),
        );
      },
    );

    blocTest<LikesCubit, LikesState>(
      'should restore previous values when like fails',
      build: () {
        when(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: false),
        ).thenAnswer(
          (_) async => const Left<Failure, void>(
            ServerFailure('Like failed', statusCode: 500),
          ),
        );

        return LikesCubit(toggleLikeUseCase);
      },
      act: (cubit) => cubit.toggleLike(videoId),
      expect: () => [
        const LikesUpdated(isLiked: true, likesCount: 1),
        const LikesFailure(
          isLiked: false,
          likesCount: 0,
          errorMessage: 'Like failed',
        ),
      ],
      verify: (_) {
        verify(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: false),
        ).called(1);
      },
    );
  });

  group('toggleLike - Unlike', () {
    blocTest<LikesCubit, LikesState>(
      'should emit LikesUpdated when unlike succeeds',
      build: () {
        when(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: true),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        final cubit = LikesCubit(toggleLikeUseCase);
        cubit.init(isLiked: true, likesCount: 10);

        return cubit;
      },
      act: (cubit) => cubit.toggleLike(videoId),
      expect: () => [const LikesUpdated(isLiked: false, likesCount: 9)],
      verify: (_) {
        verify(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: true),
        ).called(1);

        verifyNever(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: false),
        );
      },
    );

    blocTest<LikesCubit, LikesState>(
      'should restore previous values when unlike fails',
      build: () {
        when(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: true),
        ).thenAnswer(
          (_) async => const Left<Failure, void>(
            ServerFailure('Unlike failed', statusCode: 500),
          ),
        );

        final cubit = LikesCubit(toggleLikeUseCase);
        cubit.init(isLiked: true, likesCount: 10);

        return cubit;
      },
      act: (cubit) => cubit.toggleLike(videoId),
      expect: () => [
        const LikesUpdated(isLiked: false, likesCount: 9),
        const LikesFailure(
          isLiked: true,
          likesCount: 10,
          errorMessage: 'Unlike failed',
        ),
      ],
      verify: (_) {
        verify(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: true),
        ).called(1);
      },
    );
  });

  group('toggleLike - Guard', () {
    blocTest<LikesCubit, LikesState>(
      'should ignore concurrent toggle and allow another toggle after completion',
      build: () {
        completer = Completer<Either<Failure, void>>();

        when(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: false),
        ).thenAnswer((_) => completer.future);

        when(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: true),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        return LikesCubit(toggleLikeUseCase);
      },
      act: (cubit) async {
        // First request.
        final firstRequest = cubit.toggleLike(videoId);

        // A second toggle while the first request is pending is ignored.
        await cubit.toggleLike(videoId);

        // Complete the first request.
        completer.complete(const Right<Failure, void>(null));

        await firstRequest;

        // The guard should now be released.
        await cubit.toggleLike(videoId);
      },
      expect: () => [
        const LikesUpdated(isLiked: true, likesCount: 1),
        const LikesUpdated(isLiked: false, likesCount: 0),
      ],
      verify: (_) {
        verify(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: false),
        ).called(1);

        verify(
          () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: true),
        ).called(1);
      },
    );
  });

  test(
    'should not emit failure after cubit is closed during request',
    () async {
      final completer = Completer<Either<Failure, void>>();

      when(
        () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: false),
      ).thenAnswer((_) => completer.future);

      final cubit = LikesCubit(toggleLikeUseCase);

      // Start the request.
      final request = cubit.toggleLike(videoId);

      // Close the cubit before the request completes.
      await cubit.close();

      // Complete with failure. The cubit must not emit after being closed.
      completer.complete(
        const Left<Failure, void>(
          ServerFailure('Like failed', statusCode: 500),
        ),
      );

      await expectLater(request, completes);

      verify(
        () => toggleLikeUseCase(videoId: videoId, isCurrentlyLiked: false),
      ).called(1);
    },
  );
}
