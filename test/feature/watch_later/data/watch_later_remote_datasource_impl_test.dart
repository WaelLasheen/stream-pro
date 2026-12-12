import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/networking/api_constants.dart';
import 'package:stream_pro/core/networking/api_service.dart';
import 'package:stream_pro/feature/watch_later/data/datasources/watch_later_remote_datasource_impl.dart';
import 'package:stream_pro/feature/watch_later/data/models/watch_later_feed_model.dart';

class MockApiService extends Mock implements ApiService {}

Response<dynamic> createApiResponse(String path, dynamic data) {
  return Response<dynamic>(
    requestOptions: RequestOptions(path: path),
    data: data,
    statusCode: 200,
  );
}

void main() {
  late MockApiService apiService;
  late WatchLaterRemoteDataSourceImpl dataSource;

  setUp(() {
    apiService = MockApiService();
    dataSource = WatchLaterRemoteDataSourceImpl(apiService);
  });

  group('addToWatchLater', () {
    test('should send POST request with correct video ID', () async {
      // Arrange
      const videoId = 'video-1';

      when(
        () => apiService.post(
          ApiConstants.watchLaters,
          data: {'videoId': videoId},
        ),
      ).thenAnswer(
        (_) async => createApiResponse(ApiConstants.watchLaters, null),
      );

      // Act
      await dataSource.addToWatchLater(videoId);

      // Assert
      verify(
        () => apiService.post(
          ApiConstants.watchLaters,
          data: {'videoId': videoId},
        ),
      ).called(1);
    });
  });

  group('removeFromWatchLater', () {
    test('should send DELETE request with correct video endpoint', () async {
      // Arrange
      const videoId = 'video-1';

      final endpoint = ApiConstants.watchLaterById(videoId);

      when(
        () => apiService.delete(endpoint),
      ).thenAnswer((_) async => createApiResponse(endpoint, null));

      // Act
      await dataSource.removeFromWatchLater(videoId);

      // Assert
      verify(() => apiService.delete(endpoint)).called(1);
    });
  });

  group('isInWatchLater', () {
    test('should return true when video exists in watch later', () async {
      // Arrange
      const videoId = 'video-1';

      final endpoint = ApiConstants.watchLaterStatus(videoId);

      final response = createApiResponse(endpoint, {'isInWatchLater': true});

      when(() => apiService.get(endpoint)).thenAnswer((_) async => response);

      // Act
      final result = await dataSource.isInWatchLater(videoId);

      // Assert
      expect(result, isTrue);

      verify(() => apiService.get(endpoint)).called(1);
    });

    test('should return false when video is not in watch later', () async {
      // Arrange
      const videoId = 'video-1';

      final endpoint = ApiConstants.watchLaterStatus(videoId);

      final response = createApiResponse(endpoint, {'isInWatchLater': false});

      when(() => apiService.get(endpoint)).thenAnswer((_) async => response);

      // Act
      final result = await dataSource.isInWatchLater(videoId);

      // Assert
      expect(result, isFalse);

      verify(() => apiService.get(endpoint)).called(1);
    });
  });

  group('getWatchLater', () {
    test(
      'should return WatchLaterFeedModel with parsed data when request succeeds',
      () async {
        // Arrange
        final endpoint = ApiConstants.watchLaters;

        final responseData = <String, dynamic>{
          'items': [
            {
              'id': 'watch-later-1',
              'createdAt': '2026-12-01T10:00:00.000Z',
              'video': {
                'id': 'video-1',
                'title': 'Flutter Testing',
                'thumbnailUrl': 'https://example.com/video.png',
                'durationSeconds': 180,
                'views': 1500,
                'createdAt': '2026-11-28T10:00:00.000Z',
                'channel': {
                  'id': 'channel-1',
                  'title': 'Stream Pro',
                  'channelImageUrl': 'https://example.com/channel.png',
                },
              },
            },
          ],
          'videoCount': 25,
        };

        when(
          () => apiService.get(endpoint, queryParameters: <String, dynamic>{}),
        ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

        // Act
        final result = await dataSource.getWatchLater();

        // Assert
        expect(result, isA<WatchLaterFeedModel>());
        expect(result.videoCount, 25);
        expect(result.items, hasLength(1));

        final item = result.items.single;

        expect(item.id, 'watch-later-1');
        expect(item.createdAt, DateTime.parse('2026-12-01T10:00:00.000Z'));

        final video = item.video;

        expect(video.id, 'video-1');
        expect(video.title, 'Flutter Testing');
        expect(video.thumbnailUrl, 'https://example.com/video.png');
        expect(video.durationSeconds, 180);
        expect(video.views, 1500);
        expect(video.createdAt, DateTime.parse('2026-11-28T10:00:00.000Z'));

        final channel = video.channel;

        expect(channel.id, 'channel-1');
        expect(channel.title, 'Stream Pro');
        expect(channel.channelImageUrl, 'https://example.com/channel.png');

        verify(
          () => apiService.get(endpoint, queryParameters: <String, dynamic>{}),
        ).called(1);
      },
    );

    test('should send cursor in query parameters when provided', () async {
      // Arrange
      final endpoint = ApiConstants.watchLaters;
      const cursor = 'video-20';

      final responseData = <String, dynamic>{'items': [], 'videoCount': 25};

      when(
        () => apiService.get(endpoint, queryParameters: {'cursor': cursor}),
      ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

      // Act
      final result = await dataSource.getWatchLater(cursor: cursor);

      // Assert
      expect(result, isA<WatchLaterFeedModel>());
      expect(result.items, isEmpty);
      expect(result.videoCount, 25);

      verify(
        () => apiService.get(endpoint, queryParameters: {'cursor': cursor}),
      ).called(1);
    });
  });
}
