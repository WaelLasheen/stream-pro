import 'package:dartz/dartz.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/feature/watch_later/domain/repositories/watch_later_repository.dart';

class ToggleWatchLaterUseCase {
  final WatchLaterRepository repository;

  ToggleWatchLaterUseCase(this.repository);

  Future<Either<Failure, bool>> call({required String videoId}) async {
    final statusResult = await repository.isInWatchLater(videoId);

    return await statusResult.fold<Future<Either<Failure, bool>>>(
      (failure) async => Left<Failure, bool>(failure),
      (isInWatchLater) async {
        final operationResult = isInWatchLater
            ? await repository.removeFromWatchLater(videoId)
            : await repository.addToWatchLater(videoId);

        return operationResult.fold<Either<Failure, bool>>(
          (failure) => Left<Failure, bool>(failure),
          (_) => Right<Failure, bool>(!isInWatchLater),
        );
      },
    );
  }
}
