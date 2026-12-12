import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/exceptions/server_exception.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/watch_later/data/datasources/watch_later_remote_datasource.dart';
import 'package:stream_pro/feature/watch_later/data/models/watch_later_channel_model.dart';
import 'package:stream_pro/feature/watch_later/data/models/watch_later_feed_model.dart';
import 'package:stream_pro/feature/watch_later/data/models/watch_later_item_model.dart';
import 'package:stream_pro/feature/watch_later/data/models/watch_later_video_model.dart';
import 'package:stream_pro/feature/watch_later/data/repositories/watch_later_repository_impl.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_channel_entity.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_feed_entity.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_item_entity.dart';
import 'package:stream_pro/feature/watch_later/domain/entities/watch_later_video_entity.dart';

class MockWatchLaterRemoteDataSource extends Mock
    implements WatchLaterRemoteDataSource {}

WatchLaterFeedModel createWatchLaterFeedModel() {
  return WatchLaterFeedModel(
    items: [
      WatchLaterItemModel(
        id: 'item-1',
        createdAt: DateTime.utc(2026, 12, 1, 10),
        video: WatchLaterVideoModel(
          id: 'video-1',
          title: 'Flutter Clean Architecture',
          thumbnailUrl: 'https://example.com/thumbnail.png',
          durationSeconds: 620,
          views: 1500,
          createdAt: DateTime.utc(2026, 11, 30, 8),
          channel: const WatchLaterChannelModel(
            id: 'channel-1',
            title: 'Flutter Development',
            channelImageUrl: 'https://example.com/channel.png',
          ),
        ),
      ),
    ],
    videoCount: 1,
  );
}

WatchLaterFeedEntity createExpectedWatchLaterFeedEntity() {
  return WatchLaterFeedEntity(
    items: [
      WatchLaterItemEntity(
        id: 'item-1',
        createdAt: DateTime.utc(2026, 12, 1, 10),
        video: WatchLaterVideoEntity(
          id: 'video-1',
          title: 'Flutter Clean Architecture',
          thumbnailUrl: 'https://example.com/thumbnail.png',
          durationSeconds: 620,
          views: 1500,
          createdAt: DateTime.utc(2026, 11, 30, 8),
          channel: const WatchLaterChannelEntity(
            id: 'channel-1',
            title: 'Flutter Development',
            channelImageUrl: 'https://example.com/channel.png',
          ),
        ),
      ),
    ],
    videoCount: 1,
  );
}

void main() {
  late MockWatchLaterRemoteDataSource remoteDataSource;
  late WatchLaterRepositoryImpl repository;

  const videoId = 'video-1';
  const cursor = 'cursor-1';

  const serverException = ServerException('Server error', statusCode: 500);

  setUp(() {
    remoteDataSource = MockWatchLaterRemoteDataSource();

    repository = WatchLaterRepositoryImpl(remoteDataSource: remoteDataSource);
  });

  void expectServerFailure<T>(Either<Failure, T> result) {
    expect(result.isLeft(), isTrue);

    final failure = result.fold<Failure?>((failure) => failure, (_) => null);

    expect(failure, isA<ServerFailure>());

    final actualFailure = failure as ServerFailure;

    expect(actualFailure.message, 'Server error');
    expect(actualFailure.statusCode, 500);
  }

  group('getWatchLater', () {
    test(
      'should return WatchLaterFeedEntity and cache its videos when data source succeeds',
      () async {
        // Arrange
        final model = createWatchLaterFeedModel();

        when(
          () => remoteDataSource.getWatchLater(cursor: cursor),
        ).thenAnswer((_) async => model);

        // Act
        final result = await repository.getWatchLater(cursor: cursor);

        // Assert
        expect(result.isRight(), isTrue);

        final actualEntity = result.fold<WatchLaterFeedEntity?>(
          (_) => null,
          (entity) => entity,
        );

        expect(actualEntity, isNotNull);
        expect(actualEntity, createExpectedWatchLaterFeedEntity());

        // The video returned by the feed should already be cached.
        final statusResult = await repository.isInWatchLater(videoId);

        expect(statusResult.isRight(), isTrue);

        final actualStatus = statusResult.fold<bool?>(
          (_) => null,
          (status) => status,
        );

        expect(actualStatus, isTrue);

        verify(() => remoteDataSource.getWatchLater(cursor: cursor)).called(1);

        verifyNever(() => remoteDataSource.isInWatchLater(videoId));
      },
    );

    test('should return ServerFailure when data source throws', () async {
      // Arrange
      when(
        () => remoteDataSource.getWatchLater(cursor: null),
      ).thenThrow(serverException);

      // Act
      final result = await repository.getWatchLater();

      // Assert
      expectServerFailure(result);

      verify(() => remoteDataSource.getWatchLater(cursor: null)).called(1);
    });
  });

  group('isInWatchLater', () {
    test('should fetch and cache true status on cache miss', () async {
      // Arrange
      when(
        () => remoteDataSource.isInWatchLater(videoId),
      ).thenAnswer((_) async => true);

      // Act
      final firstResult = await repository.isInWatchLater(videoId);
      final secondResult = await repository.isInWatchLater(videoId);

      // Assert
      expect(firstResult.isRight(), isTrue);
      expect(secondResult.isRight(), isTrue);

      expect(firstResult.fold<bool?>((_) => null, (status) => status), isTrue);

      expect(secondResult.fold<bool?>((_) => null, (status) => status), isTrue);

      // Only the first request should reach the data source.
      verify(() => remoteDataSource.isInWatchLater(videoId)).called(1);
    });

    test('should cache false status and avoid fetching again', () async {
      // Arrange
      when(
        () => remoteDataSource.isInWatchLater(videoId),
      ).thenAnswer((_) async => false);

      // Act
      final firstResult = await repository.isInWatchLater(videoId);
      final secondResult = await repository.isInWatchLater(videoId);

      // Assert
      expect(firstResult.isRight(), isTrue);
      expect(secondResult.isRight(), isTrue);

      expect(firstResult.fold<bool?>((_) => null, (status) => status), isFalse);

      expect(
        secondResult.fold<bool?>((_) => null, (status) => status),
        isFalse,
      );

      verify(() => remoteDataSource.isInWatchLater(videoId)).called(1);
    });

    test('should return ServerFailure when data source throws', () async {
      // Arrange
      when(
        () => remoteDataSource.isInWatchLater(videoId),
      ).thenThrow(serverException);

      // Act
      final result = await repository.isInWatchLater(videoId);

      // Assert
      expectServerFailure(result);

      verify(() => remoteDataSource.isInWatchLater(videoId)).called(1);
    });
  });

  group('addToWatchLater', () {
    test(
      'should add video and cache true when video is not in watch later',
      () async {
        // Arrange
        when(
          () => remoteDataSource.isInWatchLater(videoId),
        ).thenAnswer((_) async => false);

        when(
          () => remoteDataSource.addToWatchLater(videoId),
        ).thenAnswer((_) async {});

        // Act
        final result = await repository.addToWatchLater(videoId);

        // Assert
        expect(result.isRight(), isTrue);

        // The new status should be cached as true.
        final cachedResult = await repository.isInWatchLater(videoId);

        expect(
          cachedResult.fold<bool?>((_) => null, (status) => status),
          isTrue,
        );

        verify(() => remoteDataSource.isInWatchLater(videoId)).called(1);
        verify(() => remoteDataSource.addToWatchLater(videoId)).called(1);

        verifyNever(() => remoteDataSource.removeFromWatchLater(videoId));
      },
    );

    test(
      'should return success without adding when video is already in watch later',
      () async {
        // Arrange
        when(
          () => remoteDataSource.isInWatchLater(videoId),
        ).thenAnswer((_) async => true);

        // Act
        final result = await repository.addToWatchLater(videoId);

        // Assert
        expect(result.isRight(), isTrue);

        verify(() => remoteDataSource.isInWatchLater(videoId)).called(1);

        verifyNever(() => remoteDataSource.addToWatchLater(videoId));
        verifyNever(() => remoteDataSource.removeFromWatchLater(videoId));
      },
    );

    test(
      'should return ServerFailure and not add when status lookup fails',
      () async {
        // Arrange
        when(
          () => remoteDataSource.isInWatchLater(videoId),
        ).thenThrow(serverException);

        // Act
        final result = await repository.addToWatchLater(videoId);

        // Assert
        expectServerFailure(result);

        verify(() => remoteDataSource.isInWatchLater(videoId)).called(1);

        verifyNever(() => remoteDataSource.addToWatchLater(videoId));
        verifyNever(() => remoteDataSource.removeFromWatchLater(videoId));
      },
    );

    test(
      'should return ServerFailure and preserve false cache when adding fails',
      () async {
        // Arrange
        when(
          () => remoteDataSource.isInWatchLater(videoId),
        ).thenAnswer((_) async => false);

        when(
          () => remoteDataSource.addToWatchLater(videoId),
        ).thenThrow(serverException);

        // Act
        final result = await repository.addToWatchLater(videoId);

        // Assert
        expectServerFailure(result);

        // Failed addition must not change the cached status.
        final cachedResult = await repository.isInWatchLater(videoId);

        expect(
          cachedResult.fold<bool?>((_) => null, (status) => status),
          isFalse,
        );

        verify(() => remoteDataSource.isInWatchLater(videoId)).called(1);
        verify(() => remoteDataSource.addToWatchLater(videoId)).called(1);

        verifyNever(() => remoteDataSource.removeFromWatchLater(videoId));
      },
    );
  });

  group('removeFromWatchLater', () {
    test(
      'should remove video and cache false when video is in watch later',
      () async {
        // Arrange
        when(
          () => remoteDataSource.isInWatchLater(videoId),
        ).thenAnswer((_) async => true);

        when(
          () => remoteDataSource.removeFromWatchLater(videoId),
        ).thenAnswer((_) async {});

        // Act
        final result = await repository.removeFromWatchLater(videoId);

        // Assert
        expect(result.isRight(), isTrue);

        // The new status should be cached as false.
        final cachedResult = await repository.isInWatchLater(videoId);

        expect(
          cachedResult.fold<bool?>((_) => null, (status) => status),
          isFalse,
        );

        verify(() => remoteDataSource.isInWatchLater(videoId)).called(1);
        verify(() => remoteDataSource.removeFromWatchLater(videoId)).called(1);

        verifyNever(() => remoteDataSource.addToWatchLater(videoId));
      },
    );

    test(
      'should return success without removing when video is not in watch later',
      () async {
        // Arrange
        when(
          () => remoteDataSource.isInWatchLater(videoId),
        ).thenAnswer((_) async => false);

        // Act
        final result = await repository.removeFromWatchLater(videoId);

        // Assert
        expect(result.isRight(), isTrue);

        verify(() => remoteDataSource.isInWatchLater(videoId)).called(1);

        verifyNever(() => remoteDataSource.removeFromWatchLater(videoId));
        verifyNever(() => remoteDataSource.addToWatchLater(videoId));
      },
    );

    test(
      'should return ServerFailure and not remove when status lookup fails',
      () async {
        // Arrange
        when(
          () => remoteDataSource.isInWatchLater(videoId),
        ).thenThrow(serverException);

        // Act
        final result = await repository.removeFromWatchLater(videoId);

        // Assert
        expectServerFailure(result);

        verify(() => remoteDataSource.isInWatchLater(videoId)).called(1);

        verifyNever(() => remoteDataSource.removeFromWatchLater(videoId));
        verifyNever(() => remoteDataSource.addToWatchLater(videoId));
      },
    );

    test(
      'should return ServerFailure and preserve true cache when removing fails',
      () async {
        // Arrange
        when(
          () => remoteDataSource.isInWatchLater(videoId),
        ).thenAnswer((_) async => true);

        when(
          () => remoteDataSource.removeFromWatchLater(videoId),
        ).thenThrow(serverException);

        // Act
        final result = await repository.removeFromWatchLater(videoId);

        // Assert
        expectServerFailure(result);

        // Failed removal must not change the cached status.
        final cachedResult = await repository.isInWatchLater(videoId);

        expect(
          cachedResult.fold<bool?>((_) => null, (status) => status),
          isTrue,
        );

        verify(() => remoteDataSource.isInWatchLater(videoId)).called(1);
        verify(() => remoteDataSource.removeFromWatchLater(videoId)).called(1);

        verifyNever(() => remoteDataSource.addToWatchLater(videoId));
      },
    );
  });

  group('clearSessionCache', () {
    test('should clear cached status and fetch it again', () async {
      // Arrange
      final statuses = [true, false];

      when(
        () => remoteDataSource.isInWatchLater(videoId),
      ).thenAnswer((_) async => statuses.removeAt(0));

      // Act
      final firstResult = await repository.isInWatchLater(videoId);

      repository.clearSessionCache();

      final secondResult = await repository.isInWatchLater(videoId);

      // Assert
      expect(firstResult.fold<bool?>((_) => null, (status) => status), isTrue);

      expect(
        secondResult.fold<bool?>((_) => null, (status) => status),
        isFalse,
      );

      verify(() => remoteDataSource.isInWatchLater(videoId)).called(2);
    });
  });
}
