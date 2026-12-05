import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/networking/api_constants.dart';
import 'package:stream_pro/core/networking/api_service.dart';
import 'package:stream_pro/feature/Likes/data/datasources/likes_remote_datasource.dart';
import 'package:stream_pro/feature/Likes/data/models/liked_videos_response_model.dart';

class MockApiService extends Mock implements ApiService {}

Response<dynamic> createResponse(dynamic data, String path) {
  return Response<dynamic>(
    data: data,
    statusCode: 200,
    requestOptions: RequestOptions(path: path),
  );
}

void main() {
  late MockApiService apiService;
  late LikesRemoteDataSourceImpl dataSource;

  setUp(() {
    apiService = MockApiService();
    dataSource = LikesRemoteDataSourceImpl(apiService);
  });

  group('likeVideo', () {
    test('should send POST request with correct video path', () async {
      // Arrange
      const videoId = 'video-1';

      final response = createResponse(null, ApiConstants.likeVideo(videoId));

      when(
        () => apiService.post(ApiConstants.likeVideo(videoId)),
      ).thenAnswer((_) async => response);

      // Act
      await dataSource.likeVideo(videoId);

      // Assert
      verify(() => apiService.post(ApiConstants.likeVideo(videoId))).called(1);
    });
  });

  group('unlikeVideo', () {
    test('should send DELETE request with correct video path', () async {
      // Arrange
      const videoId = 'video-1';

      final response = createResponse(null, ApiConstants.likeVideo(videoId));

      when(
        () => apiService.delete(ApiConstants.likeVideo(videoId)),
      ).thenAnswer((_) async => response);

      // Act
      await dataSource.unlikeVideo(videoId);

      // Assert
      verify(
        () => apiService.delete(ApiConstants.likeVideo(videoId)),
      ).called(1);
    });
  });

  group('getLikedVideos', () {
    test('should return LikedVideosResponseModel from API response', () async {
      // Arrange
      final responseData = {
        'items': [
          {
            'id': 'like-1',
            'createdAt': '2026-12-01T10:00:00.000Z',
            'video': {
              'id': 'video-1',
              'createdAt': '2026-11-28T10:00:00.000Z',
              'title': 'Flutter Testing',
              'durationSeconds': 120,
              'thumbnailUrl': 'thumbnail.jpg',
              'views': 150,
              'channel': {
                'id': 'channel-1',
                'title': 'Stream Pro',
                'channelImageUrl': 'channel.jpg',
              },
            },
          },
        ],
        'videoCount': 1,
      };

      final response = createResponse(responseData, ApiConstants.likedVideos);

      when(
        () => apiService.get(ApiConstants.likedVideos),
      ).thenAnswer((_) async => response);

      // Act
      final result = await dataSource.getLikedVideos();

      // Assert
      expect(result, isA<LikedVideosResponseModel>());
      expect(result.videoCount, 1);
      expect(result.items, hasLength(1));

      final item = result.items.first;

      expect(item.id, 'like-1');
      expect(item.createdAt, DateTime.parse('2026-12-01T10:00:00.000Z'));

      expect(item.video.id, 'video-1');
      expect(item.video.title, 'Flutter Testing');
      expect(item.video.durationSeconds, 120);
      expect(item.video.thumbnailUrl, 'thumbnail.jpg');
      expect(item.video.views, 150);

      expect(item.video.channel.id, 'channel-1');
      expect(item.video.channel.title, 'Stream Pro');
      expect(item.video.channel.channelImageUrl, 'channel.jpg');

      verify(() => apiService.get(ApiConstants.likedVideos)).called(1);
    });
  });
}
