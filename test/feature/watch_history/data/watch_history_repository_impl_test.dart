import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/exceptions/server_exception.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/watch_history/data/datasources/watch_history_remote_datasource.dart';
import 'package:stream_pro/feature/watch_history/data/models/watch_history_channel_model.dart';
import 'package:stream_pro/feature/watch_history/data/models/watch_history_item_model.dart';
import 'package:stream_pro/feature/watch_history/data/models/watch_history_model.dart';
import 'package:stream_pro/feature/watch_history/data/models/watch_history_video_model.dart';
import 'package:stream_pro/feature/watch_history/data/repositories/watch_history_repository_impl.dart';
import 'package:stream_pro/feature/watch_history/domain/entities/watch_history_channel_entity.dart';
import 'package:stream_pro/feature/watch_history/domain/entities/watch_history_entity.dart';
import 'package:stream_pro/feature/watch_history/domain/entities/watch_history_item_entity.dart';
import 'package:stream_pro/feature/watch_history/domain/entities/watch_history_video_entity.dart';

class MockWatchHistoryRemoteDataSource extends Mock
    implements WatchHistoryRemoteDataSource {}

void main() {
  late MockWatchHistoryRemoteDataSource remoteDataSource;
  late WatchHistoryRepositoryImpl repository;

  setUp(() {
    remoteDataSource = MockWatchHistoryRemoteDataSource();
    repository = WatchHistoryRepositoryImpl(remoteDataSource: remoteDataSource);
  });

  group('getWatchHistory', () {
    test('should return watch history entities successfully', () async {
      // Arrange
      const cursor = 'cursor-123';

      final models = [
        WatchHistoryModel(
          label: 'Today',
          items: [
            WatchHistoryItemModel(
              id: 'history-1',
              video: const WatchHistoryVideoModel(
                id: 'video-1',
                title: 'Test Video',
                thumbnailUrl: 'https://example.com/video.jpg',
                durationSeconds: 300,
              ),
              watchedSeconds: 120,
              videoDuration: 300,
              completionRate: 0.4,
              lastWatchedAt: '2026-12-14T10:00:00.000Z',
              channel: const WatchHistoryChannelModel(
                id: 'channel-1',
                title: 'Test Channel',
                channelImageUrl: 'https://example.com/channel.jpg',
              ),
            ),
          ],
        ),
      ];

      when(
        () => remoteDataSource.getWatchHistory(cursor: cursor),
      ).thenAnswer((_) async => models);

      // Act
      final result = await repository.getWatchHistory(cursor: cursor);

      // Assert
      result.fold(
        (failure) => fail('Expected Right but received ${failure.message}'),
        (entities) {
          expect(entities, [
            WatchHistoryEntity(
              label: 'Today',
              items: [
                WatchHistoryItemEntity(
                  id: 'history-1',
                  video: const WatchHistoryVideoEntity(
                    id: 'video-1',
                    title: 'Test Video',
                    thumbnailUrl: 'https://example.com/video.jpg',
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
                ),
              ],
            ),
          ]);
        },
      );

      verify(() => remoteDataSource.getWatchHistory(cursor: cursor)).called(1);
    });

    test('should return empty list when remote data is empty', () async {
      // Arrange
      when(
        () => remoteDataSource.getWatchHistory(cursor: null),
      ).thenAnswer((_) async => []);

      // Act
      final result = await repository.getWatchHistory();

      // Assert
      result.fold(
        (failure) => fail('Expected Right but received ${failure.message}'),
        (entities) => expect(entities, isEmpty),
      );

      verify(() => remoteDataSource.getWatchHistory(cursor: null)).called(1);
    });

    test('should return ServerFailure when remote request fails', () async {
      // Arrange
      const cursor = 'cursor-123';

      when(() => remoteDataSource.getWatchHistory(cursor: cursor)).thenThrow(
        const ServerException('Something went wrong', statusCode: 500),
      );

      // Act
      final result = await repository.getWatchHistory(cursor: cursor);

      // Assert
      result.fold((failure) {
        expect(failure, isA<ServerFailure>());

        final serverFailure = failure as ServerFailure;

        expect(serverFailure.message, 'Something went wrong');
        expect(serverFailure.statusCode, 500);
      }, (_) => fail('Expected Left but received Right'));

      verify(() => remoteDataSource.getWatchHistory(cursor: cursor)).called(1);
    });
  });

  group('trackWatchHistory', () {
    test('should track watch history successfully', () async {
      // Arrange
      const videoId = 'video-123';
      const watchedSeconds = 120;

      when(
        () => remoteDataSource.trackWatchHistory(
          videoId: videoId,
          watchedSeconds: watchedSeconds,
        ),
      ).thenAnswer((_) async {});

      // Act
      final result = await repository.trackWatchHistory(
        videoId: videoId,
        watchedSeconds: watchedSeconds,
      );

      // Assert
      expect(result.isRight(), isTrue);

      verify(
        () => remoteDataSource.trackWatchHistory(
          videoId: videoId,
          watchedSeconds: watchedSeconds,
        ),
      ).called(1);
    });

    test('should return ServerFailure when tracking fails', () async {
      // Arrange
      const videoId = 'video-123';
      const watchedSeconds = 120;

      when(
        () => remoteDataSource.trackWatchHistory(
          videoId: videoId,
          watchedSeconds: watchedSeconds,
        ),
      ).thenThrow(
        const ServerException('Something went wrong', statusCode: 500),
      );

      // Act
      final result = await repository.trackWatchHistory(
        videoId: videoId,
        watchedSeconds: watchedSeconds,
      );

      // Assert
      result.fold((failure) {
        expect(failure, isA<ServerFailure>());

        final serverFailure = failure as ServerFailure;

        expect(serverFailure.message, 'Something went wrong');
        expect(serverFailure.statusCode, 500);
      }, (_) => fail('Expected Left but received Right'));

      verify(
        () => remoteDataSource.trackWatchHistory(
          videoId: videoId,
          watchedSeconds: watchedSeconds,
        ),
      ).called(1);
    });
  });
}
