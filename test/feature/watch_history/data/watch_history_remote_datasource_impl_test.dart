import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/exceptions/server_exception.dart';
import 'package:stream_pro/core/networking/api_constants.dart';
import 'package:stream_pro/core/networking/api_service.dart';
import 'package:stream_pro/feature/watch_history/data/datasources/watch_history_remote_datasource_impl.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
  late MockApiService apiService;
  late WatchHistoryRemoteDataSourceImpl dataSource;

  setUp(() {
    apiService = MockApiService();
    dataSource = WatchHistoryRemoteDataSourceImpl(apiService);
  });

  group('getWatchHistory', () {
    test('should return parsed watch history and pass cursor', () async {
      // Arrange
      const cursor = 'cursor-123';

      final response = Response(
        data: [
          {
            'label': 'Today',
            'items': [
              {
                'id': 'history-1',
                'video': {
                  'id': 'video-1',
                  'title': 'Test Video',
                  'thumbnailUrl': 'https://example.com/video.jpg',
                  'durationSeconds': 300,
                },
                'watchedSeconds': 120,
                'videoDuration': 300,
                'completionRate': 0.4,
                'lastWatchedAt': '2026-12-14T10:00:00.000Z',
                'channel': {
                  'id': 'channel-1',
                  'title': 'Test Channel',
                  'channelImageUrl': 'https://example.com/channel.jpg',
                },
              },
            ],
          },
        ],
        requestOptions: RequestOptions(path: ApiConstants.watchHistory),
      );

      when(
        () => apiService.get(
          ApiConstants.watchHistory,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => response);

      // Act
      final result = await dataSource.getWatchHistory(cursor: cursor);

      // Assert
      expect(result, hasLength(1));

      final group = result.single;
      expect(group.label, 'Today');
      expect(group.items, hasLength(1));

      final item = group.items.single;

      expect(item.id, 'history-1');
      expect(item.watchedSeconds, 120);
      expect(item.videoDuration, 300);
      expect(item.completionRate, 0.4);
      expect(item.lastWatchedAt, '2026-12-14T10:00:00.000Z');

      expect(item.video.id, 'video-1');
      expect(item.video.title, 'Test Video');
      expect(item.video.thumbnailUrl, 'https://example.com/video.jpg');
      expect(item.video.durationSeconds, 300);

      expect(item.channel.id, 'channel-1');
      expect(item.channel.title, 'Test Channel');
      expect(item.channel.channelImageUrl, 'https://example.com/channel.jpg');

      verify(
        () => apiService.get(
          ApiConstants.watchHistory,
          queryParameters: {'cursor': cursor},
        ),
      ).called(1);
    });

    test('should return empty list when response data is empty', () async {
      // Arrange
      final response = Response(
        data: <dynamic>[],
        requestOptions: RequestOptions(path: ApiConstants.watchHistory),
      );

      when(
        () => apiService.get(
          ApiConstants.watchHistory,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => response);

      // Act
      final result = await dataSource.getWatchHistory();

      // Assert
      expect(result, isEmpty);

      verify(
        () => apiService.get(ApiConstants.watchHistory, queryParameters: {}),
      ).called(1);
    });

    test('should return empty list when response data is null', () async {
      // Arrange
      final response = Response(
        requestOptions: RequestOptions(path: ApiConstants.watchHistory),
      );

      when(
        () => apiService.get(
          ApiConstants.watchHistory,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => response);

      // Act
      final result = await dataSource.getWatchHistory();

      // Assert
      expect(result, isEmpty);
    });

    test('should rethrow exception when request fails', () async {
      // Arrange
      final exception = ServerException(
        'Something went wrong',
        statusCode: 500,
      );

      when(
        () => apiService.get(
          ApiConstants.watchHistory,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenThrow(exception);

      // Act & Assert
      await expectLater(dataSource.getWatchHistory(), throwsA(same(exception)));
    });
  });

  group('trackWatchHistory', () {
    test('should send tracking data successfully', () async {
      // Arrange
      const videoId = 'video-123';
      const watchedSeconds = 120;

      final response = Response(
        requestOptions: RequestOptions(path: ApiConstants.trackWatchHistory),
      );

      when(
        () => apiService.post(
          ApiConstants.trackWatchHistory,
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => response);

      // Act
      await dataSource.trackWatchHistory(
        videoId: videoId,
        watchedSeconds: watchedSeconds,
      );

      // Assert
      verify(
        () => apiService.post(
          ApiConstants.trackWatchHistory,
          data: {'videoId': videoId, 'watchedSeconds': watchedSeconds},
        ),
      ).called(1);
    });

    test('should rethrow exception when tracking request fails', () async {
      // Arrange
      final exception = ServerException(
        'Something went wrong',
        statusCode: 500,
      );

      when(
        () => apiService.post(
          ApiConstants.trackWatchHistory,
          data: any(named: 'data'),
        ),
      ).thenThrow(exception);

      // Act & Assert
      await expectLater(
        dataSource.trackWatchHistory(videoId: 'video-123', watchedSeconds: 120),
        throwsA(same(exception)),
      );
    });
  });
}
