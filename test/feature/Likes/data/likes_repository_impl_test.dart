import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/exceptions/server_exception.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/Likes/data/datasources/likes_remote_datasource.dart';
import 'package:stream_pro/feature/Likes/data/models/channel_model.dart';
import 'package:stream_pro/feature/Likes/data/models/liked_video_item_model.dart';
import 'package:stream_pro/feature/Likes/data/models/liked_videos_response_model.dart';
import 'package:stream_pro/feature/Likes/data/models/video_model.dart';
import 'package:stream_pro/feature/Likes/data/repositories/likes_repository_impl.dart';
import 'package:stream_pro/feature/Likes/domain/entities/channel_entity.dart';
import 'package:stream_pro/feature/Likes/domain/entities/liked_video_item_entity.dart';
import 'package:stream_pro/feature/Likes/domain/entities/liked_videos_feed_entity.dart';
import 'package:stream_pro/feature/Likes/domain/entities/video_entity.dart';

class MockLikesRemoteDataSource extends Mock implements LikesRemoteDataSource {}

LikedVideosResponseModel createLikedVideosModel() {
  return LikedVideosResponseModel(
    items: [
      LikedVideoItemModel(
        id: 'like-1',
        createdAt: DateTime.parse('2026-12-01T10:00:00.000Z'),
        video: const VideoModel(
          id: 'video-1',
          createdAt: '2026-11-28T10:00:00.000Z',
          title: 'Flutter Testing',
          durationSeconds: 120,
          thumbnailUrl: 'thumbnail.jpg',
          views: 150,
          channel: ChannelModel(
            id: 'channel-1',
            title: 'Stream Pro',
            channelImageUrl: 'channel.jpg',
          ),
        ),
      ),
    ],
    videoCount: 1,
  );
}

LikedVideosFeedEntity createExpectedLikedVideosFeed() {
  return LikedVideosFeedEntity(
    items: [
      LikedVideoItemEntity(
        id: 'like-1',
        createdAt: DateTime.parse('2026-12-01T10:00:00.000Z'),
        video: VideoEntity(
          id: 'video-1',
          createdAt: '2026-11-28T10:00:00.000Z',
          title: 'Flutter Testing',
          durationSeconds: 120,
          thumbnailUrl: 'thumbnail.jpg',
          views: 150,
          channel: ChannelEntity(
            id: 'channel-1',
            title: 'Stream Pro',
            channelImageUrl: 'channel.jpg',
          ),
        ),
      ),
    ],
    videoCount: 1,
  );
}

void main() {
  late MockLikesRemoteDataSource remoteDataSource;
  late LikesRepositoryImpl repository;

  setUp(() {
    remoteDataSource = MockLikesRemoteDataSource();

    repository = LikesRepositoryImpl(likesRemoteDataSource: remoteDataSource);
  });

  group('likeVideo', () {
    test('should return Right when data source succeeds', () async {
      // Arrange
      const videoId = 'video-1';

      when(() => remoteDataSource.likeVideo(videoId)).thenAnswer((_) async {});

      // Act
      final result = await repository.likeVideo(videoId);

      // Assert
      Failure? actualFailure;
      var isSuccess = false;

      result.fold(
        (failure) => actualFailure = failure,
        (_) => isSuccess = true,
      );

      expect(actualFailure, isNull);
      expect(isSuccess, isTrue);

      verify(() => remoteDataSource.likeVideo(videoId)).called(1);
    });

    test('should return ServerFailure when data source throws', () async {
      // Arrange
      const videoId = 'video-1';
      const exception = ServerException('Server error', statusCode: 500);

      when(() => remoteDataSource.likeVideo(videoId)).thenThrow(exception);

      // Act
      final result = await repository.likeVideo(videoId);

      // Assert
      Failure? actualFailure;

      result.fold((failure) => actualFailure = failure, (_) {});

      expect(actualFailure, isA<ServerFailure>());

      final serverFailure = actualFailure as ServerFailure;

      expect(serverFailure.message, 'Server error');
      expect(serverFailure.statusCode, 500);

      verify(() => remoteDataSource.likeVideo(videoId)).called(1);
    });
  });

  group('unlikeVideo', () {
    test('should return Right when data source succeeds', () async {
      // Arrange
      const videoId = 'video-1';

      when(
        () => remoteDataSource.unlikeVideo(videoId),
      ).thenAnswer((_) async {});

      // Act
      final result = await repository.unlikeVideo(videoId);

      // Assert
      Failure? actualFailure;
      var isSuccess = false;

      result.fold(
        (failure) => actualFailure = failure,
        (_) => isSuccess = true,
      );

      expect(actualFailure, isNull);
      expect(isSuccess, isTrue);

      verify(() => remoteDataSource.unlikeVideo(videoId)).called(1);
    });

    test('should return ServerFailure when data source throws', () async {
      // Arrange
      const videoId = 'video-1';
      const exception = ServerException('Server error', statusCode: 500);

      when(() => remoteDataSource.unlikeVideo(videoId)).thenThrow(exception);

      // Act
      final result = await repository.unlikeVideo(videoId);

      // Assert
      Failure? actualFailure;

      result.fold((failure) => actualFailure = failure, (_) {});

      expect(actualFailure, isA<ServerFailure>());

      final serverFailure = actualFailure as ServerFailure;

      expect(serverFailure.message, 'Server error');
      expect(serverFailure.statusCode, 500);

      verify(() => remoteDataSource.unlikeVideo(videoId)).called(1);
    });
  });

  group('getLikedVideos', () {
    test(
      'should return LikedVideosFeedEntity when data source succeeds',
      () async {
        // Arrange
        final model = createLikedVideosModel();

        when(
          () => remoteDataSource.getLikedVideos(),
        ).thenAnswer((_) async => model);

        // Act
        final result = await repository.getLikedVideos();

        // Assert
        LikedVideosFeedEntity? actualFeed;

        result.fold((_) {}, (feed) => actualFeed = feed);

        expect(actualFeed, createExpectedLikedVideosFeed());
        verify(() => remoteDataSource.getLikedVideos()).called(1);
      },
    );

    test('should return ServerFailure when data source throws', () async {
      // Arrange
      const exception = ServerException('Server error', statusCode: 500);

      when(() => remoteDataSource.getLikedVideos()).thenThrow(exception);

      // Act
      final result = await repository.getLikedVideos();

      // Assert
      Failure? actualFailure;

      result.fold((failure) => actualFailure = failure, (_) {});

      expect(actualFailure, isA<ServerFailure>());

      final serverFailure = actualFailure as ServerFailure;

      expect(serverFailure.message, 'Server error');
      expect(serverFailure.statusCode, 500);

      verify(() => remoteDataSource.getLikedVideos()).called(1);
    });
  });
}
