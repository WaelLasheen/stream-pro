import 'package:dartz/dartz.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/safe_call/safe_call.dart';
import 'package:stream_pro/core/services/session/session_cache.dart';
import 'package:stream_pro/feature/watch_later/data/datasources/watch_later_remote_datasource.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_feed_entity.dart';
import 'package:stream_pro/feature/watch_later/domain/repositories/watch_later_repository.dart';

class WatchLaterRepositoryImpl implements WatchLaterRepository, SessionCache {
  final WatchLaterRemoteDataSource remoteDataSource;
  final Map<String, bool> _statusCache = {};

  WatchLaterRepositoryImpl({required this.remoteDataSource});

  @override
  void clearSessionCache() {
    _statusCache.clear();
  }

  @override
  Future<Either<Failure, WatchLaterFeedEntity>> getWatchLater({
    String? cursor,
  }) {
    return safeCall(() async {
      final model = await remoteDataSource.getWatchLater(cursor: cursor);
      final feed = model.toEntity();

      for (final item in feed.items) {
        _statusCache[item.video.id] = true;
      }

      return feed;
    });
  }

  @override
  Future<Either<Failure, bool>> isInWatchLater(String videoId) {
    return safeCall(() => _resolveStatus(videoId));
  }

  @override
  Future<Either<Failure, void>> addToWatchLater(String videoId) {
    return safeCall(() async {
      final isInWatchLater = await _resolveStatus(videoId);

      if (isInWatchLater) return;

      await remoteDataSource.addToWatchLater(videoId);
      _statusCache[videoId] = true;
    });
  }

  @override
  Future<Either<Failure, void>> removeFromWatchLater(String videoId) {
    return safeCall(() async {
      final isInWatchLater = await _resolveStatus(videoId);

      if (!isInWatchLater) return;

      await remoteDataSource.removeFromWatchLater(videoId);
      _statusCache[videoId] = false;
    });
  }

  Future<bool> _resolveStatus(String videoId) async {
    final cachedStatus = _statusCache[videoId];
    if (cachedStatus != null) return cachedStatus;

    final isInWatchLater = await remoteDataSource.isInWatchLater(videoId);
    _statusCache[videoId] = isInWatchLater;
    return isInWatchLater;
  }
}
