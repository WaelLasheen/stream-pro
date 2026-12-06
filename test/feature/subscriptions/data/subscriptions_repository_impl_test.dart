import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/exceptions/server_exception.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/subscriptions/data/datasources/subscriptions_remote_datasource.dart';
import 'package:stream_pro/feature/subscriptions/data/models/paginated_subscriptions_model.dart';
import 'package:stream_pro/feature/subscriptions/data/models/subscription_channel_model.dart';
import 'package:stream_pro/feature/subscriptions/data/models/subscription_model.dart';
import 'package:stream_pro/feature/subscriptions/data/repositories/subscriptions_repository_impl.dart';
import 'package:stream_pro/feature/subscriptions/domain/entities/paginated_subscriptions_entity.dart';
import 'package:stream_pro/feature/subscriptions/domain/entities/subscription_channel_entity.dart';
import 'package:stream_pro/feature/subscriptions/domain/entities/subscription_entity.dart';

class MockSubscriptionsRemoteDataSource extends Mock
    implements SubscriptionsRemoteDataSource {}

PaginatedSubscriptionsModel createSubscriptionsModel() {
  return PaginatedSubscriptionsModel(
    subscriptions: [
      SubscriptionModel(
        id: 'subscription-1',
        createdAt: DateTime.utc(2026, 12, 1, 10),
        channel: const SubscriptionChannelModel(
          id: 'channel-1',
          title: 'Flutter Development',
          thumbnailUrl: 'https://example.com/channel.png',
          description: 'Flutter and programming',
          subscriberCount: 2500,
        ),
      ),
    ],
    hasMore: true,
    nextCursor: 'next-page-cursor',
  );
}

PaginatedSubscriptionsEntity createExpectedSubscriptionsEntity() {
  return PaginatedSubscriptionsEntity(
    subscriptions: [
      SubscriptionEntity(
        id: 'subscription-1',
        createdAt: DateTime.utc(2026, 12, 1, 10),
        channel: const SubscriptionChannelEntity(
          id: 'channel-1',
          title: 'Flutter Development',
          thumbnailUrl: 'https://example.com/channel.png',
          description: 'Flutter and programming',
          subscriberCount: 2500,
        ),
      ),
    ],
    hasMore: true,
    nextCursor: 'next-page-cursor',
  );
}

void main() {
  late MockSubscriptionsRemoteDataSource remoteDataSource;
  late SubscriptionsRepositoryImpl repository;

  const channelId = 'channel-1';
  const cursor = 'cursor-1';

  const serverException = ServerException('Server error', statusCode: 500);

  setUp(() {
    remoteDataSource = MockSubscriptionsRemoteDataSource();

    repository = SubscriptionsRepositoryImpl(
      remoteDataSource: remoteDataSource,
    );
  });

  void expectServerFailure<T>(Either<Failure, T> result) {
    expect(result.isLeft(), isTrue);

    final failure = result.fold<Failure?>((failure) => failure, (_) => null);

    expect(failure, isA<ServerFailure>());

    final actualFailure = failure as ServerFailure;

    expect(actualFailure.message, 'Server error');
    expect(actualFailure.statusCode, 500);
  }

  group('subscribeToChannel', () {
    test('should return Right when data source succeeds', () async {
      // Arrange
      when(
        () => remoteDataSource.subscribeToChannel(channelId),
      ).thenAnswer((_) async {});

      // Act
      final result = await repository.subscribeToChannel(channelId);

      // Assert
      expect(result.isRight(), isTrue);

      verify(() => remoteDataSource.subscribeToChannel(channelId)).called(1);
    });

    test('should return ServerFailure when data source throws', () async {
      // Arrange
      when(
        () => remoteDataSource.subscribeToChannel(channelId),
      ).thenThrow(serverException);

      // Act
      final result = await repository.subscribeToChannel(channelId);

      // Assert
      expectServerFailure(result);

      verify(() => remoteDataSource.subscribeToChannel(channelId)).called(1);
    });
  });

  group('unsubscribeToChannel', () {
    test('should return Right when data source succeeds', () async {
      // Arrange
      when(
        () => remoteDataSource.unsubscribeToChannel(channelId),
      ).thenAnswer((_) async {});

      // Act
      final result = await repository.unsubscribeToChannel(channelId);

      // Assert
      expect(result.isRight(), isTrue);

      verify(() => remoteDataSource.unsubscribeToChannel(channelId)).called(1);
    });

    test('should return ServerFailure when data source throws', () async {
      // Arrange
      when(
        () => remoteDataSource.unsubscribeToChannel(channelId),
      ).thenThrow(serverException);

      // Act
      final result = await repository.unsubscribeToChannel(channelId);

      // Assert
      expectServerFailure(result);

      verify(() => remoteDataSource.unsubscribeToChannel(channelId)).called(1);
    });
  });

  group('getSubscriptions', () {
    test(
      'should return PaginatedSubscriptionsEntity when data source succeeds',
      () async {
        // Arrange
        final model = createSubscriptionsModel();

        when(
          () => remoteDataSource.getSubscriptions(cursor: cursor),
        ).thenAnswer((_) async => model);

        // Act
        final result = await repository.getSubscriptions(cursor: cursor);

        // Assert
        expect(result.isRight(), isTrue);

        final actualEntity = result.fold<PaginatedSubscriptionsEntity?>(
          (_) => null,
          (entity) => entity,
        );

        expect(actualEntity, isNotNull);
        expect(actualEntity, createExpectedSubscriptionsEntity());

        verify(
          () => remoteDataSource.getSubscriptions(cursor: cursor),
        ).called(1);
      },
    );

    test('should return ServerFailure when data source throws', () async {
      // Arrange
      when(
        () => remoteDataSource.getSubscriptions(cursor: null),
      ).thenThrow(serverException);

      // Act
      final result = await repository.getSubscriptions(cursor: null);

      // Assert
      expectServerFailure(result);

      verify(() => remoteDataSource.getSubscriptions(cursor: null)).called(1);
    });
  });
}
