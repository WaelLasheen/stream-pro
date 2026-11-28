import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/networking/api_constants.dart';
import 'package:stream_pro/core/networking/api_service.dart';
import 'package:stream_pro/feature/category/data/datasources/category_remote_datasource_impl.dart';
import 'package:stream_pro/feature/category/data/models/category_model.dart';

class MockApiService extends Mock implements ApiService {}

void main() {
  late MockApiService apiService;
  late CategoryRemoteDatasourceImpl dataSource;

  setUp(() {
    apiService = MockApiService();
    dataSource = CategoryRemoteDatasourceImpl(apiService);
  });

  group('getCategories', () {
    test(
      'should return list of CategoryModel when API call succeeds',
      () async {
        // Arrange
        final responseData = [
          {'id': '1', 'name': 'Technology'},
          {'id': '2', 'name': 'Education'},
        ];

        final response = Response<dynamic>(
          data: responseData,
          statusCode: 200,
          requestOptions: RequestOptions(path: ApiConstants.categories),
        );

        when(
          () => apiService.get(ApiConstants.categories),
        ).thenAnswer((_) async => response);

        // Act
        final result = await dataSource.getCategories();

        // Assert
        expect(result, hasLength(2));
        expect(result.first, isA<CategoryModel>());

        expect(result[0].id, '1');
        expect(result[0].name, 'Technology');

        expect(result[1].id, '2');
        expect(result[1].name, 'Education');

        verify(() => apiService.get(ApiConstants.categories)).called(1);
      },
    );

    test('should return empty list when API response is empty', () async {
      // Arrange
      final response = Response<dynamic>(
        data: [],
        statusCode: 200,
        requestOptions: RequestOptions(path: ApiConstants.categories),
      );

      when(
        () => apiService.get(ApiConstants.categories),
      ).thenAnswer((_) async => response);

      // Act
      final result = await dataSource.getCategories();

      // Assert
      expect(result, isEmpty);

      verify(() => apiService.get(ApiConstants.categories)).called(1);
    });
  });
}
