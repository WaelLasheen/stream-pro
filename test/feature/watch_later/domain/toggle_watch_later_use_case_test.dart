import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/feature/watch_later/domain/repositories/watch_later_repository.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/toggle_watch_later_use_case.dart';

class MockWatchLaterRepository extends Mock implements WatchLaterRepository {}

class MockFailure extends Mock implements Failure {}

void main() {
  late MockWatchLaterRepository repository;
  late ToggleWatchLaterUseCase useCase;
  late MockFailure failure;

  const videoId = 'video-1';

  setUp(() {
    repository = MockWatchLaterRepository();
    useCase = ToggleWatchLaterUseCase(repository);
    failure = MockFailure();
  });

  void expectSuccess(Either<Failure, bool> result, bool expectedStatus) {
    expect(result.isRight(), isTrue);

    final actualStatus = result.fold<bool?>((_) => null, (status) => status);

    expect(actualStatus, expectedStatus);
  }

  void expectFailure(Either<Failure, bool> result) {
    expect(result.isLeft(), isTrue);

    final actualFailure = result.fold<Failure?>(
      (failure) => failure,
      (_) => null,
    );

    expect(actualFailure, same(failure));
  }

  group('ToggleWatchLaterUseCase', () {
    test(
      'should remove video and return false when video is already in watch later',
      () async {
        // Arrange
        when(
          () => repository.isInWatchLater(videoId),
        ).thenAnswer((_) async => const Right<Failure, bool>(true));

        when(
          () => repository.removeFromWatchLater(videoId),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        // Act
        final result = await useCase(videoId: videoId);

        // Assert
        expectSuccess(result, false);

        verifyInOrder([
          () => repository.isInWatchLater(videoId),
          () => repository.removeFromWatchLater(videoId),
        ]);

        verifyNever(() => repository.addToWatchLater(videoId));
      },
    );

    test(
      'should add video and return true when video is not in watch later',
      () async {
        // Arrange
        when(
          () => repository.isInWatchLater(videoId),
        ).thenAnswer((_) async => const Right<Failure, bool>(false));

        when(
          () => repository.addToWatchLater(videoId),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        // Act
        final result = await useCase(videoId: videoId);

        // Assert
        expectSuccess(result, true);

        verifyInOrder([
          () => repository.isInWatchLater(videoId),
          () => repository.addToWatchLater(videoId),
        ]);

        verifyNever(() => repository.removeFromWatchLater(videoId));
      },
    );

    test(
      'should return failure and perform no mutation when status lookup fails',
      () async {
        // Arrange
        when(
          () => repository.isInWatchLater(videoId),
        ).thenAnswer((_) async => Left<Failure, bool>(failure));

        // Act
        final result = await useCase(videoId: videoId);

        // Assert
        expectFailure(result);

        verify(() => repository.isInWatchLater(videoId)).called(1);

        verifyNever(() => repository.addToWatchLater(videoId));
        verifyNever(() => repository.removeFromWatchLater(videoId));
      },
    );

    test('should return failure when adding video fails', () async {
      // Arrange
      when(
        () => repository.isInWatchLater(videoId),
      ).thenAnswer((_) async => const Right<Failure, bool>(false));

      when(
        () => repository.addToWatchLater(videoId),
      ).thenAnswer((_) async => Left<Failure, void>(failure));

      // Act
      final result = await useCase(videoId: videoId);

      // Assert
      expectFailure(result);

      verify(() => repository.isInWatchLater(videoId)).called(1);
      verify(() => repository.addToWatchLater(videoId)).called(1);

      verifyNever(() => repository.removeFromWatchLater(videoId));
    });

    test('should return failure when removing video fails', () async {
      // Arrange
      when(
        () => repository.isInWatchLater(videoId),
      ).thenAnswer((_) async => const Right<Failure, bool>(true));

      when(
        () => repository.removeFromWatchLater(videoId),
      ).thenAnswer((_) async => Left<Failure, void>(failure));

      // Act
      final result = await useCase(videoId: videoId);

      // Assert
      expectFailure(result);

      verify(() => repository.isInWatchLater(videoId)).called(1);
      verify(() => repository.removeFromWatchLater(videoId)).called(1);

      verifyNever(() => repository.addToWatchLater(videoId));
    });
  });
}
