import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/exceptions/server_exception.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/core/shared/entity/category_entity.dart';
import 'package:stream_pro/feature/category/data/datasources/category_remote_datasource.dart';
import 'package:stream_pro/feature/category/data/models/category_model.dart';
import 'package:stream_pro/feature/category/data/repositories/category_repository_impl.dart';

class MockCategoryRemoteDatasource extends Mock
    implements CategoryRemoteDatasource {}

void main() {
  late MockCategoryRemoteDatasource remoteDataSource;
  late CategoryRepositoryImpl repository;

  setUp(() {
    remoteDataSource = MockCategoryRemoteDatasource();
    repository = CategoryRepositoryImpl(remoteDataSource);
  });

  group('getCategories', () {
    test(
      'should return CategoryEntity list when data source succeeds',
      () async {
        // Arrange
        final models = [
          const CategoryModel(id: '1', name: 'Technology'),
          const CategoryModel(id: '2', name: 'Education'),
        ];

        final expectedEntities = [
          const CategoryEntity(id: '1', name: 'Technology'),
          const CategoryEntity(id: '2', name: 'Education'),
        ];

        when(
          () => remoteDataSource.getCategories(),
        ).thenAnswer((_) async => models);

        // Act
        final result = await repository.getCategories();

        // Assert
        List<CategoryEntity>? actualEntities;

        result.fold((_) {}, (categories) => actualEntities = categories);

        expect(actualEntities, isNotNull);
        expect(actualEntities, expectedEntities);

        verify(() => remoteDataSource.getCategories()).called(1);
      },
    );

    test(
      'should return ServerFailure when data source throws ServerException',
      () async {
        // Arrange
        const exception = ServerException('Server error', statusCode: 500);

        when(() => remoteDataSource.getCategories()).thenThrow(exception);

        // Act
        final result = await repository.getCategories();

        // Assert
        Failure? actualFailure;

        result.fold((failure) => actualFailure = failure, (_) {});

        expect(actualFailure, isA<ServerFailure>());

        final serverFailure = actualFailure as ServerFailure;

        expect(serverFailure.message, 'Server error');
        expect(serverFailure.statusCode, 500);

        verify(() => remoteDataSource.getCategories()).called(1);
      },
    );
  });
}
