import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/exceptions/server_exception.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/owner_channel/data/datasources/owner_channel_remote_datasource.dart';
import 'package:stream_pro/feature/owner_channel/data/models/owner_channel_model.dart';
import 'package:stream_pro/feature/owner_channel/data/models/owner_playlist_model.dart';
import 'package:stream_pro/feature/owner_channel/data/models/owner_video_model.dart';
import 'package:stream_pro/feature/owner_channel/data/models/paginated_owner_videos_model.dart';
import 'package:stream_pro/feature/owner_channel/data/models/paginated_subscribers_model.dart';
import 'package:stream_pro/feature/owner_channel/data/models/subscriber_model.dart';
import 'package:stream_pro/feature/owner_channel/data/repositories/owner_channel_repository_impl.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/owner_channel_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/owner_playlist_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/owner_video_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/paginated_owner_videos_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/paginated_subscribers_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/subscriber_entity.dart';

class MockOwnerChannelRemoteDataSource extends Mock
    implements OwnerChannelRemoteDataSource {}

void expectServerFailure<T>(Either<Failure, T> result) {
  expect(result.isLeft(), isTrue);

  final failure = result.fold<Failure?>((failure) => failure, (_) => null);

  expect(failure, isNotNull);
  expect(failure, const ServerFailure('Server error', statusCode: 500));
}

void main() {
  late MockOwnerChannelRemoteDataSource remoteDataSource;
  late OwnerChannelRepositoryImpl repository;
  const serverException = ServerException('Server error', statusCode: 500);

  setUp(() {
    remoteDataSource = MockOwnerChannelRemoteDataSource();
    repository = OwnerChannelRepositoryImpl(remoteDataSource: remoteDataSource);
  });

  group('getOwnerChannel', () {
    test('returns OwnerChannelEntity when the call succeeds', () async {
      final createdAt = DateTime.utc(2025, 1, 1);
      final updatedAt = DateTime.utc(2025, 1, 2);

      final model = OwnerChannelModel(
        id: 'channel-1',
        title: 'My Channel',
        description: 'Channel description',
        channelImageUrl: 'https://example.com/avatar.jpg',
        thumbnailUrl: 'https://example.com/thumbnail.jpg',
        videosCount: 12,
        subscriptionsCount: 30,
        totalViews: 500,
        isSubscribed: false,
        createdAt: createdAt,
        updatedAt: updatedAt,
        isOwner: true,
      );

      final expectedEntity = OwnerChannelEntity(
        id: 'channel-1',
        title: 'My Channel',
        description: 'Channel description',
        channelImageUrl: 'https://example.com/avatar.jpg',
        thumbnailUrl: 'https://example.com/thumbnail.jpg',
        videosCount: 12,
        subscriptionsCount: 30,
        totalViews: 500,
        isSubscribed: false,
        createdAt: createdAt,
        updatedAt: updatedAt,
        isOwner: true,
      );

      when(
        () => remoteDataSource.getOwnerChannel(),
      ).thenAnswer((_) async => model);

      final result = await repository.getOwnerChannel();

      expect(result, Right<Failure, OwnerChannelEntity>(expectedEntity));

      verify(() => remoteDataSource.getOwnerChannel()).called(1);
    });

    test(
      'returns ServerFailure when the call throws ServerException',
      () async {
        when(
          () => remoteDataSource.getOwnerChannel(),
        ).thenThrow(serverException);

        final result = await repository.getOwnerChannel();

        expectServerFailure(result);

        verify(() => remoteDataSource.getOwnerChannel()).called(1);
      },
    );
  });

  group('createOwnerChannel', () {
    test('returns Right when the call succeeds', () async {
      when(
        () => remoteDataSource.createOwnerChannel(),
      ).thenAnswer((_) async {});

      final result = await repository.createOwnerChannel();

      expect(result.isRight(), isTrue);

      verify(() => remoteDataSource.createOwnerChannel()).called(1);
    });

    test(
      'returns ServerFailure when the call throws ServerException',
      () async {
        when(
          () => remoteDataSource.createOwnerChannel(),
        ).thenThrow(serverException);

        final result = await repository.createOwnerChannel();

        expectServerFailure(result);

        verify(() => remoteDataSource.createOwnerChannel()).called(1);
      },
    );
  });

  group('updateChannelInfo', () {
    test('forwards title and description and returns Right', () async {
      when(
        () => remoteDataSource.updateChannelInfo(
          title: 'Updated Channel',
          description: 'Updated description',
        ),
      ).thenAnswer((_) async {});

      final result = await repository.updateChannelInfo(
        title: 'Updated Channel',
        description: 'Updated description',
      );

      expect(result.isRight(), isTrue);

      verify(
        () => remoteDataSource.updateChannelInfo(
          title: 'Updated Channel',
          description: 'Updated description',
        ),
      ).called(1);
    });

    test(
      'returns ServerFailure when the call throws ServerException',
      () async {
        when(
          () => remoteDataSource.updateChannelInfo(
            title: 'Updated Channel',
            description: 'Updated description',
          ),
        ).thenThrow(serverException);

        final result = await repository.updateChannelInfo(
          title: 'Updated Channel',
          description: 'Updated description',
        );

        expectServerFailure(result);

        verify(
          () => remoteDataSource.updateChannelInfo(
            title: 'Updated Channel',
            description: 'Updated description',
          ),
        ).called(1);
      },
    );
  });

  group('uploadChannelAvatar', () {
    const filePath = '/storage/avatar.png';
    const avatarUrl = 'https://example.com/avatar.jpg';

    test('returns the uploaded avatar URL', () async {
      when(
        () => remoteDataSource.uploadChannelAvatar(filePath),
      ).thenAnswer((_) async => avatarUrl);

      final result = await repository.uploadChannelAvatar(filePath);

      expect(result, const Right<Failure, String>(avatarUrl));

      verify(() => remoteDataSource.uploadChannelAvatar(filePath)).called(1);
    });

    test(
      'returns ServerFailure when the call throws ServerException',
      () async {
        when(
          () => remoteDataSource.uploadChannelAvatar(filePath),
        ).thenThrow(serverException);

        final result = await repository.uploadChannelAvatar(filePath);

        expectServerFailure(result);

        verify(() => remoteDataSource.uploadChannelAvatar(filePath)).called(1);
      },
    );
  });

  group('uploadChannelThumbnail', () {
    const filePath = '/storage/thumbnail.png';
    const thumbnailUrl = 'https://example.com/thumbnail.jpg';

    test('returns the uploaded thumbnail URL', () async {
      when(
        () => remoteDataSource.uploadChannelThumbnail(filePath),
      ).thenAnswer((_) async => thumbnailUrl);

      final result = await repository.uploadChannelThumbnail(filePath);

      expect(result, const Right<Failure, String>(thumbnailUrl));

      verify(() => remoteDataSource.uploadChannelThumbnail(filePath)).called(1);
    });

    test(
      'returns ServerFailure when the call throws ServerException',
      () async {
        when(
          () => remoteDataSource.uploadChannelThumbnail(filePath),
        ).thenThrow(serverException);

        final result = await repository.uploadChannelThumbnail(filePath);

        expectServerFailure(result);

        verify(
          () => remoteDataSource.uploadChannelThumbnail(filePath),
        ).called(1);
      },
    );
  });

  group('getOwnerVideos', () {
    const pageNumber = 2;
    const pageSize = 15;

    test(
      'forwards pagination parameters and maps the response to entity',
      () async {
        final createdAt = DateTime.utc(2025, 1, 1);

        final videoModel = OwnerVideoModel(
          id: 'video-1',
          title: 'My Video',
          videoUrl: 'https://example.com/video.mp4',
          hlsUrl: 'https://example.com/video.m3u8',
          thumbnailUrl: 'https://example.com/video.jpg',
          channelId: 'channel-1',
          channelTitle: 'My Channel',
          channelImageUrl: 'https://example.com/avatar.jpg',
          durationSeconds: 120,
          views: 500,
          isPublished: true,
          description: 'Video description',
          createdAt: createdAt,
        );

        final model = PaginatedOwnerVideosModel(
          items: [videoModel],
          pageNumber: pageNumber,
          pageSize: pageSize,
          totalCount: 40,
          totalPages: 3,
          hasNextPage: true,
        );

        final expectedEntity = PaginatedOwnerVideosEntity(
          items: [
            OwnerVideoEntity(
              id: 'video-1',
              title: 'My Video',
              videoUrl: 'https://example.com/video.mp4',
              hlsUrl: 'https://example.com/video.m3u8',
              thumbnailUrl: 'https://example.com/video.jpg',
              channelId: 'channel-1',
              channelTitle: 'My Channel',
              channelImageUrl: 'https://example.com/avatar.jpg',
              durationSeconds: 120,
              views: 500,
              isPublished: true,
              description: 'Video description',
              createdAt: createdAt,
            ),
          ],
          pageNumber: pageNumber,
          pageSize: pageSize,
          totalCount: 40,
          totalPages: 3,
          hasNextPage: true,
        );

        when(
          () => remoteDataSource.getOwnerVideos(
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).thenAnswer((_) async => model);

        final result = await repository.getOwnerVideos(
          pageNumber: pageNumber,
          pageSize: pageSize,
        );

        expect(
          result,
          Right<Failure, PaginatedOwnerVideosEntity>(expectedEntity),
        );

        verify(
          () => remoteDataSource.getOwnerVideos(
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).called(1);
      },
    );

    test(
      'returns ServerFailure when the call throws ServerException',
      () async {
        when(
          () => remoteDataSource.getOwnerVideos(
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).thenThrow(serverException);

        final result = await repository.getOwnerVideos(
          pageNumber: pageNumber,
          pageSize: pageSize,
        );

        expectServerFailure(result);

        verify(
          () => remoteDataSource.getOwnerVideos(
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).called(1);
      },
    );
  });

  group('getOwnerPlaylists', () {
    test('maps playlist models to entities', () async {
      final createdAt = DateTime.utc(2025, 1, 1);
      final updatedAt = DateTime.utc(2025, 1, 2);

      final models = [
        OwnerPlaylistModel(
          id: 'playlist-1',
          title: 'My Playlist',
          description: 'Playlist description',
          isPublic: true,
          createdAt: createdAt,
          updatedAt: updatedAt,
          videoCount: 2,
          thumbnails: [
            'https://example.com/video-1.jpg',
            'https://example.com/video-2.jpg',
          ],
        ),
      ];

      final expectedEntities = [
        OwnerPlaylistEntity(
          id: 'playlist-1',
          title: 'My Playlist',
          description: 'Playlist description',
          isPublic: true,
          createdAt: createdAt,
          updatedAt: updatedAt,
          videoCount: 2,
          thumbnails: [
            'https://example.com/video-1.jpg',
            'https://example.com/video-2.jpg',
          ],
        ),
      ];

      when(
        () => remoteDataSource.getOwnerPlaylists(),
      ).thenAnswer((_) async => models);

      final result = await repository.getOwnerPlaylists();

      expect(result.isRight(), isTrue);

      final ownerPlaylists = result.fold<List<OwnerPlaylistEntity>?>(
        (_) => null,
        (result) => result,
      );

      expect(ownerPlaylists, isNotNull);
      expect(ownerPlaylists, expectedEntities);

      verify(() => remoteDataSource.getOwnerPlaylists()).called(1);
    });

    test(
      'returns ServerFailure when the call throws ServerException',
      () async {
        when(
          () => remoteDataSource.getOwnerPlaylists(),
        ).thenThrow(serverException);

        final result = await repository.getOwnerPlaylists();

        expectServerFailure(result);

        verify(() => remoteDataSource.getOwnerPlaylists()).called(1);
      },
    );
  });

  group('getSubscribers', () {
    const pageNumber = 2;
    const pageSize = 15;

    test(
      'forwards pagination parameters and maps the response to entity',
      () async {
        final createdAt = DateTime.utc(2025, 1, 1);

        final model = PaginatedSubscribersModel(
          items: [
            SubscriberModel(
              subscriptionId: 'subscription-1',
              userChannelId: 'user-channel-1',
              avatarUrl: 'https://example.com/subscriber.jpg',
              name: 'Subscriber',
              email: 'subscriber@example.com',
              createdAt: createdAt,
            ),
          ],
          pageNumber: pageNumber,
          pageSize: pageSize,
        );

        final expectedEntity = PaginatedSubscribersEntity(
          items: [
            SubscriberEntity(
              subscriptionId: 'subscription-1',
              userChannelId: 'user-channel-1',
              avatarUrl: 'https://example.com/subscriber.jpg',
              name: 'Subscriber',
              email: 'subscriber@example.com',
              createdAt: createdAt,
            ),
          ],
          pageNumber: pageNumber,
          pageSize: pageSize,
        );

        when(
          () => remoteDataSource.getSubscribers(
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).thenAnswer((_) async => model);

        final result = await repository.getSubscribers(
          pageNumber: pageNumber,
          pageSize: pageSize,
        );

        expect(
          result,
          Right<Failure, PaginatedSubscribersEntity>(expectedEntity),
        );

        verify(
          () => remoteDataSource.getSubscribers(
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).called(1);
      },
    );

    test(
      'returns ServerFailure when the call throws ServerException',
      () async {
        when(
          () => remoteDataSource.getSubscribers(
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).thenThrow(serverException);

        final result = await repository.getSubscribers(
          pageNumber: pageNumber,
          pageSize: pageSize,
        );

        expectServerFailure(result);

        verify(
          () => remoteDataSource.getSubscribers(
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).called(1);
      },
    );
  });
}
