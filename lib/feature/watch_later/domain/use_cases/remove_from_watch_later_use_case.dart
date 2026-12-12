import 'package:dartz/dartz.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/feature/watch_later/domain/repositories/watch_later_repository.dart';

class RemoveFromWatchLaterUseCase {
  final WatchLaterRepository repository;

  RemoveFromWatchLaterUseCase(this.repository);

  Future<Either<Failure, void>> call({required String videoId}) {
    return repository.removeFromWatchLater(videoId);
  }
}
