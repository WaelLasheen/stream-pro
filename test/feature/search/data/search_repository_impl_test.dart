import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/exceptions/server_exception.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/search/data/datasources/search_remote_datasource.dart';
import 'package:stream_pro/feature/search/data/models/paginated_search_result_model.dart';
import 'package:stream_pro/feature/search/data/models/search_suggestion_model.dart';
import 'package:stream_pro/feature/search/data/models/search_video_model.dart';
import 'package:stream_pro/feature/search/data/repositories/search_repository_impl.dart';
import 'package:stream_pro/feature/search/domain/entities/paginated_search_result_entity.dart';
import 'package:stream_pro/feature/search/domain/entities/search_suggestion_entity.dart';

class MockSearchRemoteDataSource extends Mock
    implements SearchRemoteDataSource {}

void main() {
  late MockSearchRemoteDataSource remoteDataSource;
  late SearchRepositoryImpl repository;

  setUp(() {
    remoteDataSource = MockSearchRemoteDataSource();
    repository = SearchRepositoryImpl(remoteDataSource);
  });

  group('searchVideos', () {
    test(
      'should return PaginatedSearchResultEntity when data source succeeds',
      () async {
        // Arrange
        const model = PaginatedSearchResultModel(
          items: [
            SearchVideoModel(
              videoId: 'video-1',
              title: 'Flutter Testing',
              thumbnailUrl: 'thumbnail.jpg',
              durationSeconds: 120,
              views: 150,
              channelId: 'channel-1',
              channelName: 'Stream Pro',
              channelProfileImageUrl: 'channel.jpg',
              updatedAt: '2026-11-28T10:00:00.000Z',
            ),
          ],
          pageNumber: 2,
          pageSize: 5,
          totalCount: 11,
          hasNextPage: true,
        );

        when(
          () => remoteDataSource.searchVideos(
            query: 'flutter',
            category: 'Technology',
            pageNumber: 2,
            pageSize: 5,
          ),
        ).thenAnswer((_) async => model);

        // Act
        final result = await repository.searchVideos(
          query: 'flutter',
          category: 'Technology',
          pageNumber: 2,
          pageSize: 5,
        );

        // Assert
        PaginatedSearchResultEntity? actualResult;

        result.fold((_) {}, (value) => actualResult = value);

        expect(actualResult, isNotNull);

        expect(actualResult!.items, hasLength(1));

        final video = actualResult!.items.first;

        expect(video.videoId, 'video-1');
        expect(video.title, 'Flutter Testing');
        expect(video.views, 150);
        expect(video.updatedAt, DateTime.parse('2026-11-28T10:00:00.000Z'));

        expect(actualResult!.pageNumber, 2);
        expect(actualResult!.pageSize, 5);
        expect(actualResult!.totalCount, 11);
        expect(actualResult!.hasNextPage, isTrue);

        verify(
          () => remoteDataSource.searchVideos(
            query: 'flutter',
            category: 'Technology',
            pageNumber: 2,
            pageSize: 5,
          ),
        ).called(1);
      },
    );

    test(
      'should return ServerFailure when data source throws ServerException',
      () async {
        // Arrange
        const exception = ServerException('Server error', statusCode: 500);

        when(
          () => remoteDataSource.searchVideos(
            query: 'flutter',
            category: null,
            pageNumber: 1,
            pageSize: 10,
          ),
        ).thenThrow(exception);

        // Act
        final result = await repository.searchVideos(query: 'flutter');

        // Assert
        Failure? actualFailure;

        result.fold((failure) => actualFailure = failure, (_) {});

        expect(actualFailure, isA<ServerFailure>());

        final serverFailure = actualFailure as ServerFailure;

        expect(serverFailure.message, 'Server error');
        expect(serverFailure.statusCode, 500);

        verify(
          () => remoteDataSource.searchVideos(
            query: 'flutter',
            category: null,
            pageNumber: 1,
            pageSize: 10,
          ),
        ).called(1);
      },
    );
  });

  group('getSuggestions', () {
    test(
      'should return SearchSuggestionEntity list when data source succeeds',
      () async {
        // Arrange
        const models = [
          SearchSuggestionModel(
            id: 'video-1',
            title: 'Flutter Testing',
            thumbnailUrl: 'thumbnail.jpg',
          ),
          SearchSuggestionModel(
            id: 'video-2',
            title: 'Dart Testing',
            thumbnailUrl: 'thumbnail2.jpg',
          ),
        ];

        when(
          () => remoteDataSource.getSuggestions('flutter'),
        ).thenAnswer((_) async => models);

        // Act
        final result = await repository.getSuggestions('flutter');

        // Assert
        List<SearchSuggestionEntity>? actualSuggestions;

        result.fold((_) {}, (suggestions) => actualSuggestions = suggestions);

        expect(actualSuggestions, isNotNull);
        expect(actualSuggestions, hasLength(2));

        expect(actualSuggestions![0].id, 'video-1');
        expect(actualSuggestions![0].title, 'Flutter Testing');
        expect(actualSuggestions![0].thumbnailUrl, 'thumbnail.jpg');

        expect(actualSuggestions![1].id, 'video-2');
        expect(actualSuggestions![1].title, 'Dart Testing');

        verify(() => remoteDataSource.getSuggestions('flutter')).called(1);
      },
    );

    test(
      'should return ServerFailure when data source throws ServerException',
      () async {
        // Arrange
        const exception = ServerException('Server error', statusCode: 500);

        when(
          () => remoteDataSource.getSuggestions('flutter'),
        ).thenThrow(exception);

        // Act
        final result = await repository.getSuggestions('flutter');

        // Assert
        Failure? actualFailure;

        result.fold((failure) => actualFailure = failure, (_) {});

        expect(actualFailure, isA<ServerFailure>());

        final serverFailure = actualFailure as ServerFailure;

        expect(serverFailure.message, 'Server error');
        expect(serverFailure.statusCode, 500);

        verify(() => remoteDataSource.getSuggestions('flutter')).called(1);
      },
    );
  });
}
