import 'package:dartz/dartz.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/feature/watch_later/domain/repositories/watch_later_repository.dart';

class AddToWatchLaterUseCase {
  final WatchLaterRepository repository;

  AddToWatchLaterUseCase(this.repository);

  Future<Either<Failure, void>> call({required String videoId}) {
    return repository.addToWatchLater(videoId);
  }
}
