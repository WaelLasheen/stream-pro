import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/networking/api_constants.dart';
import 'package:stream_pro/core/networking/api_service.dart';
import 'package:stream_pro/feature/owner_channel/data/datasources/owner_channel_remote_datasource_impl.dart';

class MockApiService extends Mock implements ApiService {}

Response<dynamic> createResponse(dynamic data) {
  return Response<dynamic>(
    requestOptions: RequestOptions(path: ''),
    data: data,
  );
}

void main() {
  late MockApiService apiService;
  late OwnerChannelRemoteDataSourceImpl dataSource;
  late Directory tempDirectory;

  setUp(() async {
    apiService = MockApiService();
    dataSource = OwnerChannelRemoteDataSourceImpl(apiService);

    tempDirectory = await Directory.systemTemp.createTemp(
      'owner_channel_test_',
    );
  });

  tearDown(() async {
    await tempDirectory.delete(recursive: true);
  });

  Future<String> createTempFile(String fileName) async {
    final file = File('${tempDirectory.path}/$fileName');
    await file.writeAsBytes([1, 2, 3]);

    return file.path;
  }

  group('getOwnerChannel', () {
    test('calls GET owner channel endpoint and parses the response', () async {
      final responseData = {
        'channelId': 'channel-1',
        'title': 'My Channel',
        'description': 'My channel description',
        'channelImageUrl': 'https://example.com/avatar.jpg',
        'thumbnailUrl': 'https://example.com/thumbnail.jpg',
        'videosCount': 12,
        'subscriptionsCount': 30,
        'totalViews': 500,
        'isSubscribed': false,
        'isOwner': true,
        'createdAt': '2025-01-01T10:00:00.000Z',
        'updatedAt': '2025-01-02T10:00:00.000Z',
      };

      when(
        () => apiService.get(ApiConstants.ownerChannels),
      ).thenAnswer((_) async => createResponse(responseData));

      final result = await dataSource.getOwnerChannel();

      expect(result.id, 'channel-1');
      expect(result.title, 'My Channel');
      expect(result.description, 'My channel description');
      expect(result.channelImageUrl, 'https://example.com/avatar.jpg');
      expect(result.thumbnailUrl, 'https://example.com/thumbnail.jpg');
      expect(result.videosCount, 12);
      expect(result.subscriptionsCount, 30);
      expect(result.totalViews, 500);
      expect(result.isOwner, isTrue);

      verify(
        () => apiService.get(ApiConstants.ownerChannels),
      ).called(1);
    });
  });

  group('createOwnerChannel', () {
    test('calls POST owner channel endpoint', () async {
      when(
        () => apiService.post(ApiConstants.ownerChannels),
      ).thenAnswer((_) async => createResponse(null));

      await dataSource.createOwnerChannel();

      verify(
        () => apiService.post(ApiConstants.ownerChannels),
      ).called(1);
    });
  });

  group('updateChannelInfo', () {
    test('calls PATCH with title and description', () async {
      when(
        () => apiService.patch(
          ApiConstants.ownerChannels,
          data: {
            'title': 'Updated Channel',
            'description': 'Updated description',
          },
        ),
      ).thenAnswer((_) async => createResponse(null));

      await dataSource.updateChannelInfo(
        title: 'Updated Channel',
        description: 'Updated description',
      );

      verify(
        () => apiService.patch(
          ApiConstants.ownerChannels,
          data: {
            'title': 'Updated Channel',
            'description': 'Updated description',
          },
        ),
      ).called(1);
    });
  });

  group('uploadChannelAvatar', () {
    test('sends avatar as multipart file and returns its URL', () async {
      final filePath = await createTempFile('avatar.png');

      when(
        () => apiService.patch(
          ApiConstants.uploadChannelAvatar,
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => createResponse({
          'data': {
            'channelImageUrl': 'https://example.com/new-avatar.jpg',
          },
        }),
      );

      final result = await dataSource.uploadChannelAvatar(filePath);

      expect(result, 'https://example.com/new-avatar.jpg');

      final capturedData = verify(
        () => apiService.patch(
          ApiConstants.uploadChannelAvatar,
          data: captureAny(named: 'data'),
        ),
      ).captured.single;

      expect(capturedData, isA<FormData>());

      final formData = capturedData as FormData;

      expect(formData.files, hasLength(1));
      expect(formData.files.single.key, 'avatar');
      expect(formData.files.single.value.filename, 'avatar.png');
    });
  });

  group('uploadChannelThumbnail', () {
    test('sends thumbnail as multipart file and returns its URL', () async {
      final filePath = await createTempFile('thumbnail.png');

      when(
        () => apiService.patch(
          ApiConstants.uploadChannelThumbnail,
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => createResponse({
          'data': {
            'thumbnailUrl': 'https://example.com/new-thumbnail.jpg',
          },
        }),
      );

      final result = await dataSource.uploadChannelThumbnail(filePath);

      expect(result, 'https://example.com/new-thumbnail.jpg');

      final capturedData = verify(
        () => apiService.patch(
          ApiConstants.uploadChannelThumbnail,
          data: captureAny(named: 'data'),
        ),
      ).captured.single;

      expect(capturedData, isA<FormData>());

      final formData = capturedData as FormData;

      expect(formData.files, hasLength(1));
      expect(formData.files.single.key, 'thumbnail');
      expect(formData.files.single.value.filename, 'thumbnail.png');
    });
  });

  group('getOwnerVideos', () {
    test('calls GET with pagination parameters and parses the response', () async {
      const pageNumber = 2;
      const pageSize = 15;

      final responseData = {
        'items': [
          {
            'videoId': 'video-1',
            'title': 'My Video',
            'videoUrl': 'https://example.com/video.mp4',
            'hlsUrl': 'https://example.com/video.m3u8',
            'thumbnailUrl': 'https://example.com/video.jpg',
            'channelId': 'channel-1',
            'channelTitle': 'My Channel',
            'channelImageUrl': 'https://example.com/avatar.jpg',
            'durationSeconds': 120,
            'views': 500,
            'isPublished': true,
            'description': 'Video description',
            'createdAt': '2025-01-01T10:00:00.000Z',
          },
        ],
        'pageNumber': pageNumber,
        'pageSize': pageSize,
        'totalCount': 40,
        'totalPages': 3,
        'hasNextPage': true,
      };

      when(
        () => apiService.get(
          ApiConstants.ownerVideos,
          queryParameters: {
            'pageNumber': pageNumber,
            'pageSize': pageSize,
          },
        ),
      ).thenAnswer((_) async => createResponse(responseData));

      final result = await dataSource.getOwnerVideos(
        pageNumber: pageNumber,
        pageSize: pageSize,
      );

      expect(result.pageNumber, pageNumber);
      expect(result.pageSize, pageSize);
      expect(result.totalCount, 40);
      expect(result.totalPages, 3);
      expect(result.hasNextPage, isTrue);

      expect(result.items, hasLength(1));
      expect(result.items.first.id, 'video-1');
      expect(result.items.first.title, 'My Video');
      expect(result.items.first.durationSeconds, 120);
      expect(result.items.first.views, 500);
      expect(result.items.first.isPublished, isTrue);

      verify(
        () => apiService.get(
          ApiConstants.ownerVideos,
          queryParameters: {
            'pageNumber': pageNumber,
            'pageSize': pageSize,
          },
        ),
      ).called(1);
    });
  });

  group('getOwnerPlaylists', () {
    test('calls GET and parses the playlists response', () async {
      final responseData = [
        {
          'id': 'playlist-1',
          'title': 'My Playlist',
          'description': 'Playlist description',
          'isPublic': true,
          'createdAt': '2025-01-01T10:00:00.000Z',
          'updatedAt': '2025-01-02T10:00:00.000Z',
          'videoCount': 2,
          'videos': [
            {'thumbnailUrl': 'https://example.com/video-1.jpg'},
            {'thumbnailUrl': 'https://example.com/video-2.jpg'},
          ],
        },
      ];

      when(
        () => apiService.get(ApiConstants.ownerPlaylists),
      ).thenAnswer((_) async => createResponse(responseData));

      final result = await dataSource.getOwnerPlaylists();

      expect(result, hasLength(1));
      expect(result.first.id, 'playlist-1');
      expect(result.first.title, 'My Playlist');
      expect(result.first.description, 'Playlist description');
      expect(result.first.isPublic, isTrue);
      expect(result.first.videoCount, 2);
      expect(
        result.first.thumbnails,
        [
          'https://example.com/video-1.jpg',
          'https://example.com/video-2.jpg',
        ],
      );

      verify(
        () => apiService.get(ApiConstants.ownerPlaylists),
      ).called(1);
    });

    test('returns an empty list when the response data is null', () async {
      when(
        () => apiService.get(ApiConstants.ownerPlaylists),
      ).thenAnswer((_) async => createResponse(null));

      final result = await dataSource.getOwnerPlaylists();

      expect(result, isEmpty);

      verify(
        () => apiService.get(ApiConstants.ownerPlaylists),
      ).called(1);
    });
  });

  group('getSubscribers', () {
    test('calls GET with pagination parameters and parses the response', () async {
      const pageNumber = 2;
      const pageSize = 15;

      final responseData = {
        'items': [
          {
            'subscriptionId': 'subscription-1',
            'userChannelId': 'user-channel-1',
            'avatarUrl': 'https://example.com/subscriber.jpg',
            'name': 'Subscriber',
            'email': 'subscriber@example.com',
            'createdAt': '2025-01-01T10:00:00.000Z',
          },
        ],
        'pageNumber': pageNumber,
        'pageSize': pageSize,
      };

      when(
        () => apiService.get(
          ApiConstants.subscribers,
          queryParameters: {
            'pageNumber': pageNumber,
            'pageSize': pageSize,
          },
        ),
      ).thenAnswer((_) async => createResponse(responseData));

      final result = await dataSource.getSubscribers(
        pageNumber: pageNumber,
        pageSize: pageSize,
      );

      expect(result.pageNumber, pageNumber);
      expect(result.pageSize, pageSize);

      expect(result.items, hasLength(1));
      expect(result.items.first.subscriptionId, 'subscription-1');
      expect(result.items.first.userChannelId, 'user-channel-1');
      expect(result.items.first.name, 'Subscriber');
      expect(result.items.first.email, 'subscriber@example.com');

      verify(
        () => apiService.get(
          ApiConstants.subscribers,
          queryParameters: {
            'pageNumber': pageNumber,
            'pageSize': pageSize,
          },
        ),
      ).called(1);
    });
  });
}
