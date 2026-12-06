import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/networking/api_constants.dart';
import 'package:stream_pro/core/networking/api_service.dart';
import 'package:stream_pro/feature/subscriptions/data/datasources/subscriptions_remote_datasource_impl.dart';
import 'package:stream_pro/feature/subscriptions/data/models/paginated_subscriptions_model.dart';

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
  late SubscriptionsRemoteDataSourceImpl dataSource;

  setUp(() {
    apiService = MockApiService();
    dataSource = SubscriptionsRemoteDataSourceImpl(apiService);
  });

  group('subscribeToChannel', () {
    test('should send POST request with correct channel endpoint', () async {
      // Arrange
      const channelId = 'channel-1';
      final endpoint = ApiConstants.subscription(channelId);

      when(
        () => apiService.post(endpoint),
      ).thenAnswer((_) async => createApiResponse(endpoint, null));

      // Act
      await dataSource.subscribeToChannel(channelId);

      // Assert
      verify(() => apiService.post(endpoint)).called(1);
    });
  });

  group('unsubscribeToChannel', () {
    test('should send DELETE request with correct channel endpoint', () async {
      // Arrange
      const channelId = 'channel-1';
      final endpoint = ApiConstants.subscription(channelId);

      when(
        () => apiService.delete(endpoint),
      ).thenAnswer((_) async => createApiResponse(endpoint, null));

      // Act
      await dataSource.unsubscribeToChannel(channelId);

      // Assert
      verify(() => apiService.delete(endpoint)).called(1);
    });
  });

  group('getSubscriptions', () {
    test(
      'should return PaginatedSubscriptionsModel with parsed data and pass cursor',
      () async {
        // Arrange
        final endpoint = ApiConstants.subscriptions;
        const cursor = 'next-cursor';

        final responseData = <String, dynamic>{
          'subscriptions': [
            {
              'id': 'subscription-1',
              'createdAt': '2026-12-01T10:00:00.000Z',
              'channel': {
                'id': 'channel-1',
                'title': 'Flutter Development',
                'thumbnailUrl': 'https://example.com/channel.png',
                'description': 'Flutter and programming',
                'subscriberCount': 2500,
              },
            },
          ],
          'hasMore': true,
          'nextCursor': 'next-page-cursor',
        };

        when(
          () => apiService.get(endpoint, queryParameters: {'cursor': cursor}),
        ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

        // Act
        final result = await dataSource.getSubscriptions(cursor: cursor);

        // Assert
        expect(result, isA<PaginatedSubscriptionsModel>());

        expect(result.subscriptions, hasLength(1));

        final subscription = result.subscriptions.single;

        expect(subscription.id, 'subscription-1');
        expect(
          subscription.createdAt,
          DateTime.parse('2026-12-01T10:00:00.000Z'),
        );

        final channel = subscription.channel;

        expect(channel.id, 'channel-1');
        expect(channel.title, 'Flutter Development');
        expect(channel.thumbnailUrl, 'https://example.com/channel.png');
        expect(channel.description, 'Flutter and programming');
        expect(channel.subscriberCount, 2500);

        expect(result.hasMore, isTrue);
        expect(result.nextCursor, 'next-page-cursor');

        verify(
          () => apiService.get(endpoint, queryParameters: {'cursor': cursor}),
        ).called(1);
      },
    );

    test(
      'should return empty subscriptions when first page has no data',
      () async {
        // Arrange
        final endpoint = ApiConstants.subscriptions;

        final responseData = <String, dynamic>{
          'subscriptions': [],
          'hasMore': false,
        };

        when(
          () => apiService.get(endpoint, queryParameters: <String, dynamic>{}),
        ).thenAnswer((_) async => createApiResponse(endpoint, responseData));

        // Act
        final result = await dataSource.getSubscriptions();

        // Assert
        expect(result.subscriptions, isEmpty);
        expect(result.hasMore, isFalse);
        expect(result.nextCursor, isNull);

        verify(
          () => apiService.get(endpoint, queryParameters: <String, dynamic>{}),
        ).called(1);
      },
    );
  });
}
