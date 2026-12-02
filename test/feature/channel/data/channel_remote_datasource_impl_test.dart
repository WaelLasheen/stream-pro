import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/networking/api_constants.dart';
import 'package:stream_pro/core/networking/api_service.dart';
import 'package:stream_pro/feature/channel/data/datasources/channel_remote_datasource_impl.dart';
import 'package:stream_pro/feature/channel/data/models/channel_details_model.dart';
import 'package:stream_pro/feature/channel/data/models/channel_home_model.dart';
import 'package:stream_pro/feature/channel/data/models/paginated_channel_videos_model.dart';
import 'package:stream_pro/feature/channel/data/models/paginated_channel_playlists_model.dart';

class MockApiService extends Mock implements ApiService {}

Response<dynamic> createApiResponse(String path, Map<String, dynamic> data) {
  return Response<dynamic>(
    requestOptions: RequestOptions(path: path),
    data: data,
  );
}

void main() {
  late MockApiService mockApiService;
  late ChannelRemoteDataSourceImpl dataSource;

  const channelId = 'channel-123';

  setUp(() {
    mockApiService = MockApiService();
    dataSource = ChannelRemoteDataSourceImpl(mockApiService);
  });

  group('ChannelRemoteDataSourceImpl', () {
    group('getChannelDetails', () {
      test(
        'should return ChannelDetailsModel when the API call succeeds',
        () async {
          // Arrange
          final endpoint = ApiConstants.channelDetails(channelId);
          final createdAt = DateTime.parse('2026-01-10T12:00:00.000Z');

          final responseData = <String, dynamic>{
            'channelId': channelId,
            'title': 'Stream Pro',
            'description': 'Flutter and programming content',
            'thumbnailUrl': 'https://example.com/thumbnail.png',
            'channelImageUrl': 'https://example.com/avatar.png',
            'videosCount': 120,
            'subscriptionsCount': 500,
            'totalViews': 25000,
            'isSubscribed': true,
            'isOwner': false,
            'createdAt': createdAt.toIso8601String(),
          };

          when(
            () => mockApiService.get(endpoint),
          ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

          // Act
          final result = await dataSource.getChannelDetails(channelId);

          // Assert
          expect(result, isA<ChannelDetailsModel>());

          expect(result.channelId, channelId);
          expect(result.title, 'Stream Pro');
          expect(result.description, 'Flutter and programming content');
          expect(result.thumbnailUrl, 'https://example.com/thumbnail.png');
          expect(result.channelImageUrl, 'https://example.com/avatar.png');
          expect(result.videosCount, 120);
          expect(result.subscriptionsCount, 500);
          expect(result.totalViews, 25000);
          expect(result.isSubscribed, isTrue);
          expect(result.isOwner, isFalse);
          expect(result.createdAt, createdAt);

          verify(() => mockApiService.get(endpoint)).called(1);
        },
      );

      test(
        'should apply default values when optional fields are missing',
        () async {
          // Arrange
          final endpoint = ApiConstants.channelDetails(channelId);
          final createdAt = DateTime.parse('2026-01-10T12:00:00.000Z');

          final responseData = <String, dynamic>{
            'channelId': channelId,
            'title': 'Stream Pro',
            'createdAt': createdAt.toIso8601String(),
          };

          when(
            () => mockApiService.get(endpoint),
          ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

          // Act
          final result = await dataSource.getChannelDetails(channelId);

          // Assert
          expect(result.channelId, channelId);
          expect(result.title, 'Stream Pro');
          expect(result.description, isNull);

          expect(result.thumbnailUrl, '');
          expect(result.channelImageUrl, '');

          expect(result.videosCount, 0);
          expect(result.subscriptionsCount, 0);
          expect(result.totalViews, 0);

          expect(result.isSubscribed, isFalse);
          expect(result.isOwner, isFalse);
          expect(result.createdAt, createdAt);

          verify(() => mockApiService.get(endpoint)).called(1);
        },
      );
    });

    group('getChannelHome', () {
      test(
        'should return ChannelHomeModel with videos and playlists',
        () async {
          // Arrange
          final endpoint = ApiConstants.channelHome(channelId);

          final videoCreatedAt = DateTime.parse('2026-01-10T12:00:00.000Z');

          final responseData = <String, dynamic>{
            'videos': [
              {
                'videoId': 'video-1',
                'videoTitle': 'Flutter Testing',
                'thumbnailUrl': 'https://example.com/video.png',
                'durationSeconds': 180,
                'views': 1500,
                'createdAt': videoCreatedAt.toIso8601String(),
                'isLikedByUser': true,
                'isInWatchLater': false,
              },
            ],
            'playlists': [
              {
                'id': 'playlist-1',
                'title': 'Flutter Basics',
                'description': 'Learn Flutter from scratch',
                'thumbnails': ['https://example.com/playlist.png'],
                'videosCount': 8,
                'isPublic': true,
              },
            ],
          };

          when(
            () => mockApiService.get(endpoint),
          ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

          // Act
          final result = await dataSource.getChannelHome(channelId);

          // Assert
          expect(result, isA<ChannelHomeModel>());

          expect(result.videos, hasLength(1));
          expect(result.playlists, hasLength(1));

          // Video mapping.
          final video = result.videos.first;

          expect(video.id, 'video-1');
          expect(video.title, 'Flutter Testing');
          expect(video.thumbnailUrl, 'https://example.com/video.png');
          expect(video.duration, 180);
          expect(video.views, 1500);
          expect(video.createdAt, videoCreatedAt);
          expect(video.isLikedByUser, isTrue);
          expect(video.isInWatchLater, isFalse);

          // Playlist mapping.
          final playlist = result.playlists.first;

          expect(playlist.id, 'playlist-1');
          expect(playlist.title, 'Flutter Basics');
          expect(playlist.description, 'Learn Flutter from scratch');
          expect(playlist.thumbnails, ['https://example.com/playlist.png']);
          expect(playlist.videosCount, 8);
          expect(playlist.isPublic, isTrue);

          verify(() => mockApiService.get(endpoint)).called(1);
        },
      );

      test(
        'should return empty videos and playlists when collections are missing',
        () async {
          // Arrange
          final endpoint = ApiConstants.channelHome(channelId);

          final responseData = <String, dynamic>{};

          when(
            () => mockApiService.get(endpoint),
          ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

          // Act
          final result = await dataSource.getChannelHome(channelId);

          // Assert
          expect(result.videos, isEmpty);
          expect(result.playlists, isEmpty);

          verify(() => mockApiService.get(endpoint)).called(1);
        },
      );
    });

    group('getChannelVideos', () {
      test(
        'should return paginated videos with correct query parameters',
        () async {
          // Arrange
          final endpoint = ApiConstants.channelVideos(channelId);
          const pageNumber = 2;
          const pageSize = 20;

          final createdAt = DateTime.parse('2026-01-10T12:00:00.000Z');

          final responseData = <String, dynamic>{
            'items': [
              {
                'videoId': 'video-1',
                'videoTitle': 'Flutter Testing',
                'thumbnailUrl': 'https://example.com/video.png',
                'durationSeconds': 180,
                'views': 1500,
                'createdAt': createdAt.toIso8601String(),
                'isLikedByUser': true,
                'isInWatchLater': true,
              },
            ],
            'pageNumber': pageNumber,
            'pageSize': pageSize,
            'totalCount': 45,
            'totalPages': 3,
            'hasNextPage': true,
          };

          when(
            () => mockApiService.get(
              endpoint,
              queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
            ),
          ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

          // Act
          final result = await dataSource.getChannelVideos(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          );

          // Assert
          expect(result, isA<PaginatedChannelVideosModel>());

          expect(result.items, hasLength(1));

          final video = result.items.first;

          expect(video.id, 'video-1');
          expect(video.title, 'Flutter Testing');
          expect(video.duration, 180);
          expect(video.views, 1500);
          expect(video.createdAt, createdAt);
          expect(video.isLikedByUser, isTrue);
          expect(video.isInWatchLater, isTrue);

          expect(result.pageNumber, pageNumber);
          expect(result.pageSize, pageSize);
          expect(result.totalCount, 45);
          expect(result.totalPages, 3);
          expect(result.hasNextPage, isTrue);

          verify(
            () => mockApiService.get(
              endpoint,
              queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
            ),
          ).called(1);
        },
      );

      test(
        'should return empty items while preserving pagination data',
        () async {
          // Arrange
          final endpoint = ApiConstants.channelVideos(channelId);
          const pageNumber = 3;
          const pageSize = 10;

          final responseData = <String, dynamic>{
            'pageNumber': pageNumber,
            'pageSize': pageSize,
            'totalCount': 25,
            'totalPages': 3,
            'hasNextPage': false,
          };

          when(
            () => mockApiService.get(
              endpoint,
              queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
            ),
          ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

          // Act
          final result = await dataSource.getChannelVideos(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          );

          // Assert
          expect(result.items, isEmpty);

          expect(result.pageNumber, pageNumber);
          expect(result.pageSize, pageSize);
          expect(result.totalCount, 25);
          expect(result.totalPages, 3);
          expect(result.hasNextPage, isFalse);

          verify(
            () => mockApiService.get(
              endpoint,
              queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
            ),
          ).called(1);
        },
      );

      test(
        'should apply video defaults and convert numeric views to int',
        () async {
          // Arrange
          final endpoint = ApiConstants.channelVideos(channelId);
          const pageNumber = 1;
          const pageSize = 10;

          final createdAt = DateTime.parse('2026-01-10T12:00:00.000Z');

          final responseData = <String, dynamic>{
            'items': [
              {
                'videoId': 'video-1',
                'videoTitle': 'Flutter Testing',
                'thumbnailUrl': null,
                'durationSeconds': null,
                'views': 1500.9,
                'createdAt': createdAt.toIso8601String(),
              },
            ],
            'pageNumber': pageNumber,
            'pageSize': pageSize,
            'totalCount': 1,
            'totalPages': 1,
            'hasNextPage': false,
          };

          when(
            () => mockApiService.get(
              endpoint,
              queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
            ),
          ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

          // Act
          final result = await dataSource.getChannelVideos(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          );

          // Assert
          final video = result.items.single;

          expect(video.thumbnailUrl, '');
          expect(video.duration, 0);
          expect(video.views, 1500);
          expect(video.isLikedByUser, isFalse);
          expect(video.isInWatchLater, isFalse);
          expect(video.createdAt, createdAt);
        },
      );
    });

    group('getChannelPlaylists', () {
      test(
        'should return paginated playlists with correct query parameters',
        () async {
          // Arrange
          final endpoint = ApiConstants.channelPlaylists(channelId);
          const pageNumber = 2;
          const pageSize = 15;

          final responseData = <String, dynamic>{
            'items': [
              {
                'id': 'playlist-1',
                'title': 'Flutter Basics',
                'description': 'Learn Flutter from scratch',
                'thumbnails': ['https://example.com/playlist.png'],
                'videosCount': 12,
                'isPublic': true,
              },
            ],
            'pageNumber': pageNumber,
            'pageSize': pageSize,
            'totalCount': 35,
            'totalPages': 3,
            'hasNextPage': true,
          };

          when(
            () => mockApiService.get(
              endpoint,
              queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
            ),
          ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

          // Act
          final result = await dataSource.getChannelPlaylists(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          );

          // Assert
          expect(result, isA<PaginatedChannelPlaylistsModel>());
          expect(result.items, hasLength(1));

          final playlist = result.items.first;

          expect(playlist.id, 'playlist-1');
          expect(playlist.title, 'Flutter Basics');
          expect(playlist.description, 'Learn Flutter from scratch');
          expect(playlist.thumbnails, ['https://example.com/playlist.png']);
          expect(playlist.videosCount, 12);
          expect(playlist.isPublic, isTrue);

          expect(result.pageNumber, pageNumber);
          expect(result.pageSize, pageSize);
          expect(result.totalCount, 35);
          expect(result.totalPages, 3);
          expect(result.hasNextPage, isTrue);

          verify(
            () => mockApiService.get(
              endpoint,
              queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
            ),
          ).called(1);
        },
      );

      test(
        'should return empty items while preserving pagination data',
        () async {
          // Arrange
          final endpoint = ApiConstants.channelPlaylists(channelId);
          const pageNumber = 3;
          const pageSize = 10;

          final responseData = <String, dynamic>{
            'pageNumber': pageNumber,
            'pageSize': pageSize,
            'totalCount': 25,
            'totalPages': 3,
            'hasNextPage': false,
          };

          when(
            () => mockApiService.get(
              endpoint,
              queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
            ),
          ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

          // Act
          final result = await dataSource.getChannelPlaylists(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          );

          // Assert
          expect(result.items, isEmpty);

          expect(result.pageNumber, pageNumber);
          expect(result.pageSize, pageSize);
          expect(result.totalCount, 25);
          expect(result.totalPages, 3);
          expect(result.hasNextPage, isFalse);

          verify(
            () => mockApiService.get(
              endpoint,
              queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
            ),
          ).called(1);
        },
      );

      test(
        'should apply playlist defaults and convert numeric videos count to int',
        () async {
          // Arrange
          final endpoint = ApiConstants.channelPlaylists(channelId);
          const pageNumber = 1;
          const pageSize = 10;

          final responseData = <String, dynamic>{
            'items': [
              {
                'id': 'playlist-1',
                'title': 'Flutter Basics',
                'description': null,
                'thumbnails': [],
                'videosCount': 12.9,
              },
            ],
            'pageNumber': pageNumber,
            'pageSize': pageSize,
            'totalCount': 1,
            'totalPages': 1,
            'hasNextPage': false,
          };

          when(
            () => mockApiService.get(
              endpoint,
              queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
            ),
          ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

          // Act
          final result = await dataSource.getChannelPlaylists(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          );

          // Assert
          final playlist = result.items.single;

          expect(playlist.description, isNull);
          expect(playlist.thumbnails, isEmpty);
          expect(playlist.videosCount, 12);
          expect(playlist.isPublic, isFalse);
        },
      );
    });
  });
}
