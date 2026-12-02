import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/exceptions/server_exception.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/channel/data/datasources/channel_remote_datasource.dart';
import 'package:stream_pro/feature/channel/data/models/channel_details_model.dart';
import 'package:stream_pro/feature/channel/data/models/channel_home_model.dart';
import 'package:stream_pro/feature/channel/data/models/channel_video_model.dart';
import 'package:stream_pro/feature/channel/data/models/channel_playlist_model.dart';
import 'package:stream_pro/feature/channel/data/models/paginated_channel_videos_model.dart';
import 'package:stream_pro/feature/channel/data/models/paginated_channel_playlists_model.dart';
import 'package:stream_pro/feature/channel/data/repositories/channel_repository_impl.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_details_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_home_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_video_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_playlist_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/paginated_channel_videos_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/paginated_channel_playlists_entity.dart';

class MockChannelRemoteDataSource extends Mock
    implements ChannelRemoteDataSource {}

void main() {
  late MockChannelRemoteDataSource mockRemoteDataSource;
  late ChannelRepositoryImpl repository;

  const channelId = 'channel-123';

  const serverException = ServerException(
    'Channel server error',
    statusCode: 500,
  );

  const expectedFailure = ServerFailure(
    'Channel server error',
    statusCode: 500,
  );

  final createdAt = DateTime.utc(2026, 1, 10, 12);

  // --------------------------------------------------
  // Test Models
  // --------------------------------------------------

  final videoModel = ChannelVideoModel(
    id: 'video-1',
    title: 'Flutter Testing',
    thumbnailUrl: 'https://example.com/video.png',
    duration: 180,
    views: 1500,
    createdAt: createdAt,
    isLikedByUser: true,
    isInWatchLater: false,
  );

  final playlistModel = ChannelPlaylistModel(
    id: 'playlist-1',
    title: 'Flutter Basics',
    description: 'Learn Flutter',
    thumbnails: ['https://example.com/playlist.png'],
    videosCount: 8,
    isPublic: true,
  );

  final channelDetailsModel = ChannelDetailsModel(
    channelId: channelId,
    title: 'Stream Pro',
    description: 'Flutter and programming content',
    thumbnailUrl: 'https://example.com/thumbnail.png',
    channelImageUrl: 'https://example.com/avatar.png',
    videosCount: 120,
    subscriptionsCount: 500,
    totalViews: 25000,
    isSubscribed: true,
    isOwner: false,
    createdAt: createdAt,
  );

  final channelHomeModel = ChannelHomeModel(
    videos: [videoModel],
    playlists: [playlistModel],
  );

  final paginatedVideosModel = PaginatedChannelVideosModel(
    items: [videoModel],
    pageNumber: 2,
    pageSize: 20,
    totalCount: 45,
    totalPages: 3,
    hasNextPage: true,
  );

  final paginatedPlaylistsModel = PaginatedChannelPlaylistsModel(
    items: [playlistModel],
    pageNumber: 3,
    pageSize: 15,
    totalCount: 35,
    totalPages: 3,
    hasNextPage: true,
  );

  // --------------------------------------------------
  // Expected Entities
  // --------------------------------------------------

  final expectedChannelDetails = ChannelDetailsEntity(
    channelId: channelId,
    title: 'Stream Pro',
    description: 'Flutter and programming content',
    thumbnailUrl: 'https://example.com/thumbnail.png',
    channelImageUrl: 'https://example.com/avatar.png',
    videosCount: 120,
    subscriptionsCount: 500,
    totalViews: 25000,
    isSubscribed: true,
    isOwner: false,
    createdAt: createdAt,
  );

  final expectedVideo = ChannelVideoEntity(
    id: 'video-1',
    title: 'Flutter Testing',
    thumbnailUrl: 'https://example.com/video.png',
    duration: 180,
    views: 1500,
    createdAt: createdAt,
    isLikedByUser: true,
    isInWatchLater: false,
  );

  final expectedPlaylist = ChannelPlaylistEntity(
    id: 'playlist-1',
    title: 'Flutter Basics',
    description: 'Learn Flutter',
    thumbnails: ['https://example.com/playlist.png'],
    videosCount: 8,
    isPublic: true,
  );

  final expectedChannelHome = ChannelHomeEntity(
    videos: [expectedVideo],
    playlists: [expectedPlaylist],
  );

  final expectedPaginatedVideos = PaginatedChannelVideosEntity(
    items: [expectedVideo],
    pageNumber: 2,
    pageSize: 20,
    totalCount: 45,
    totalPages: 3,
    hasNextPage: true,
  );

  final expectedPaginatedPlaylists = PaginatedChannelPlaylistsEntity(
    items: [expectedPlaylist],
    pageNumber: 3,
    pageSize: 15,
    totalCount: 35,
    totalPages: 3,
    hasNextPage: true,
  );

  setUp(() {
    mockRemoteDataSource = MockChannelRemoteDataSource();

    repository = ChannelRepositoryImpl(remoteDataSource: mockRemoteDataSource);
  });

  // Shared assertion for repository failure tests.
  void expectServerFailure<T>(Either<Failure, T> result) {
    expect(result.isLeft(), isTrue);

    final failure = result.fold<Failure?>((failure) => failure, (_) => null);

    expect(failure, isNotNull);
    expect(failure, expectedFailure);
  }

  group('getChannelDetails', () {
    test(
      'should return ChannelDetailsEntity when remote data source succeeds',
      () async {
        // Arrange
        when(
          () => mockRemoteDataSource.getChannelDetails(channelId),
        ).thenAnswer((_) async => channelDetailsModel);

        // Act
        final result = await repository.getChannelDetails(channelId);

        // Assert
        expect(result.isRight(), isTrue);

        final entity = result.fold<ChannelDetailsEntity?>(
          (_) => null,
          (entity) => entity,
        );

        expect(entity, isNotNull);
        expect(entity, expectedChannelDetails);

        verify(
          () => mockRemoteDataSource.getChannelDetails(channelId),
        ).called(1);
      },
    );

    test(
      'should return ServerFailure when remote data source throws ServerException',
      () async {
        // Arrange
        when(
          () => mockRemoteDataSource.getChannelDetails(channelId),
        ).thenThrow(serverException);

        // Act
        final result = await repository.getChannelDetails(channelId);

        // Assert
        expectServerFailure(result);

        verify(
          () => mockRemoteDataSource.getChannelDetails(channelId),
        ).called(1);
      },
    );
  });

  group('getChannelHome', () {
    test(
      'should return ChannelHomeEntity when remote data source succeeds',
      () async {
        // Arrange
        when(
          () => mockRemoteDataSource.getChannelHome(channelId),
        ).thenAnswer((_) async => channelHomeModel);

        // Act
        final result = await repository.getChannelHome(channelId);

        // Assert
        expect(result.isRight(), isTrue);

        final entity = result.fold<ChannelHomeEntity?>(
          (_) => null,
          (entity) => entity,
        );

        expect(entity, isNotNull);
        expect(entity, expectedChannelHome);

        verify(() => mockRemoteDataSource.getChannelHome(channelId)).called(1);
      },
    );

    test(
      'should return ServerFailure when remote data source throws ServerException',
      () async {
        // Arrange
        when(
          () => mockRemoteDataSource.getChannelHome(channelId),
        ).thenThrow(serverException);

        // Act
        final result = await repository.getChannelHome(channelId);

        // Assert
        expectServerFailure(result);

        verify(() => mockRemoteDataSource.getChannelHome(channelId)).called(1);
      },
    );
  });

  group('getChannelVideos', () {
    const pageNumber = 2;
    const pageSize = 20;

    test(
      'should return PaginatedChannelVideosEntity when remote data source succeeds',
      () async {
        // Arrange
        when(
          () => mockRemoteDataSource.getChannelVideos(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).thenAnswer((_) async => paginatedVideosModel);

        // Act
        final result = await repository.getChannelVideos(
          channelId,
          pageNumber: pageNumber,
          pageSize: pageSize,
        );

        // Assert
        expect(result.isRight(), isTrue);

        final entity = result.fold<PaginatedChannelVideosEntity?>(
          (_) => null,
          (entity) => entity,
        );

        expect(entity, isNotNull);
        expect(entity, expectedPaginatedVideos);

        verify(
          () => mockRemoteDataSource.getChannelVideos(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).called(1);
      },
    );

    test(
      'should return ServerFailure when remote data source throws ServerException',
      () async {
        // Arrange
        when(
          () => mockRemoteDataSource.getChannelVideos(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).thenThrow(serverException);

        // Act
        final result = await repository.getChannelVideos(
          channelId,
          pageNumber: pageNumber,
          pageSize: pageSize,
        );

        // Assert
        expectServerFailure(result);

        verify(
          () => mockRemoteDataSource.getChannelVideos(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).called(1);
      },
    );
  });

  group('getChannelPlaylists', () {
    const pageNumber = 3;
    const pageSize = 15;

    test(
      'should return PaginatedChannelPlaylistsEntity when remote data source succeeds',
      () async {
        // Arrange
        when(
          () => mockRemoteDataSource.getChannelPlaylists(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).thenAnswer((_) async => paginatedPlaylistsModel);

        // Act
        final result = await repository.getChannelPlaylists(
          channelId,
          pageNumber: pageNumber,
          pageSize: pageSize,
        );

        // Assert
        expect(result.isRight(), isTrue);

        final entity = result.fold<PaginatedChannelPlaylistsEntity?>(
          (_) => null,
          (entity) => entity,
        );

        expect(entity, isNotNull);
        expect(entity, expectedPaginatedPlaylists);

        verify(
          () => mockRemoteDataSource.getChannelPlaylists(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).called(1);
      },
    );

    test(
      'should return ServerFailure when remote data source throws ServerException',
      () async {
        // Arrange
        when(
          () => mockRemoteDataSource.getChannelPlaylists(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).thenThrow(serverException);

        // Act
        final result = await repository.getChannelPlaylists(
          channelId,
          pageNumber: pageNumber,
          pageSize: pageSize,
        );

        // Assert
        expectServerFailure(result);

        verify(
          () => mockRemoteDataSource.getChannelPlaylists(
            channelId,
            pageNumber: pageNumber,
            pageSize: pageSize,
          ),
        ).called(1);
      },
    );
  });
}
