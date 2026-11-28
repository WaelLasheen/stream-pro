import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/networking/api_constants.dart';
import 'package:stream_pro/core/networking/api_service.dart';
import 'package:stream_pro/feature/search/data/datasources/search_remote_datasource_impl.dart';
import 'package:stream_pro/feature/search/data/models/paginated_search_result_model.dart';
import 'package:stream_pro/feature/search/data/models/search_suggestion_model.dart';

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
  late SearchRemoteDataSourceImpl dataSource;

  setUp(() {
    apiService = MockApiService();
    dataSource = SearchRemoteDataSourceImpl(apiService);
  });

  group('searchVideos', () {
    test(
      'should return PaginatedSearchResultModel and send correct query parameters',
      () async {
        // Arrange
        final response = createResponse({
          'items': [
            {
              'videoId': 'video-1',
              'title': 'Flutter Testing',
              'thumbnailUrl': 'thumbnail.jpg',
              'durationSeconds': 120,
              'views': 150,
              'channelId': 'channel-1',
              'channelName': 'Stream Pro',
              'channelProfileImageUrl': 'channel.jpg',
              'updatedAt': '2026-11-28T10:00:00.000Z',
            },
          ],
          'pageNumber': 2,
          'pageSize': 5,
          'totalCount': 11,
          'hasNextPage': true,
        }, ApiConstants.videoSearch);

        when(
          () => apiService.get(
            ApiConstants.videoSearch,
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async => response);

        // Act
        final result = await dataSource.searchVideos(
          query: 'flutter',
          category: 'Technology',
          pageNumber: 2,
          pageSize: 5,
        );

        // Assert
        expect(result, isA<PaginatedSearchResultModel>());
        expect(result.items, hasLength(1));

        expect(result.items.first.videoId, 'video-1');
        expect(result.items.first.title, 'Flutter Testing');
        expect(result.items.first.views, 150);

        expect(result.pageNumber, 2);
        expect(result.pageSize, 5);
        expect(result.totalCount, 11);
        expect(result.hasNextPage, isTrue);

        final verification = verify(
          () => apiService.get(
            ApiConstants.videoSearch,
            queryParameters: captureAny(named: 'queryParameters'),
          ),
        );

        verification.called(1);

        final parameters = verification.captured.single as Map<String, dynamic>;

        expect(parameters, {
          'query': 'flutter',
          'pageNumber': 2,
          'pageSize': 5,
          'category': 'Technology',
        });
      },
    );

    test('should omit category when no category is selected', () async {
      // Arrange
      final response = createResponse({
        'items': [],
        'pageNumber': 1,
        'pageSize': 10,
        'totalCount': 0,
        'hasNextPage': false,
      }, ApiConstants.videoSearch);

      when(
        () => apiService.get(
          ApiConstants.videoSearch,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => response);

      // Act
      final result = await dataSource.searchVideos(query: 'flutter');

      // Assert
      expect(result.items, isEmpty);

      final verification = verify(
        () => apiService.get(
          ApiConstants.videoSearch,
          queryParameters: captureAny(named: 'queryParameters'),
        ),
      );

      verification.called(1);

      final parameters = verification.captured.single as Map<String, dynamic>;

      expect(parameters, {'query': 'flutter', 'pageNumber': 1, 'pageSize': 10});

      expect(parameters.containsKey('category'), isFalse);
    });
  });

  group('getSuggestions', () {
    test(
      'should return SearchSuggestionModel list from nested API response',
      () async {
        // Arrange
        final response = createResponse({
          'videos': {
            'items': [
              {
                'id': 'video-1',
                'title': 'Flutter Testing',
                'thumbnailUrl': 'thumbnail.jpg',
              },
              {
                'id': 'video-2',
                'title': 'Dart Testing',
                'thumbnailUrl': 'thumbnail2.jpg',
              },
            ],
          },
          'trendingTerms': [],
        }, ApiConstants.searchSuggestions);

        when(
          () => apiService.get(
            ApiConstants.searchSuggestions,
            queryParameters: any(named: 'queryParameters'),
          ),
        ).thenAnswer((_) async => response);

        // Act
        final result = await dataSource.getSuggestions('flutter');

        // Assert
        expect(result, hasLength(2));
        expect(result.first, isA<SearchSuggestionModel>());

        expect(result[0].id, 'video-1');
        expect(result[0].title, 'Flutter Testing');
        expect(result[0].thumbnailUrl, 'thumbnail.jpg');

        expect(result[1].id, 'video-2');
        expect(result[1].title, 'Dart Testing');

        final verification = verify(
          () => apiService.get(
            ApiConstants.searchSuggestions,
            queryParameters: captureAny(named: 'queryParameters'),
          ),
        );

        verification.called(1);

        final parameters = verification.captured.single as Map<String, dynamic>;

        expect(parameters, {'query': 'flutter'});
      },
    );

    test('should return empty list when suggestions are empty', () async {
      // Arrange
      final response = createResponse({
        'videos': {'items': []},
        'trendingTerms': [],
      }, ApiConstants.searchSuggestions);

      when(
        () => apiService.get(
          ApiConstants.searchSuggestions,
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => response);

      // Act
      final result = await dataSource.getSuggestions('flutter');

      // Assert
      expect(result, isEmpty);

      verify(
        () => apiService.get(
          ApiConstants.searchSuggestions,
          queryParameters: {'query': 'flutter'},
        ),
      ).called(1);
    });
  });
}
