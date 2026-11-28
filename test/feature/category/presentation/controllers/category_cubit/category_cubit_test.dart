import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/core/shared/entity/category_entity.dart';
import 'package:stream_pro/feature/category/domain/use_cases/get_categories_use_case.dart';
import 'package:stream_pro/feature/category/presentation/controllers/category_cubit/category_cubit.dart';
import 'package:stream_pro/feature/category/presentation/controllers/category_cubit/category_state.dart';

class MockGetCategoriesUseCase extends Mock implements GetCategoriesUseCase {}

void main() {
  late MockGetCategoriesUseCase mockGetCategoriesUseCase;

  const serverFailure = ServerFailure('Server error', statusCode: 500);

  const categories = [
    CategoryEntity(id: '1', name: 'Music'),
    CategoryEntity(id: '2', name: 'Gaming'),
  ];

  setUp(() {
    mockGetCategoriesUseCase = MockGetCategoriesUseCase();
  });

  group('fetchCategories', () {
    blocTest<CategoryCubit, CategoryState>(
      'should emit loading then loaded when fetching categories succeeds',
      build: () {
        when(() => mockGetCategoriesUseCase()).thenAnswer(
          (_) async => Right<Failure, List<CategoryEntity>>(categories),
        );

        return CategoryCubit(mockGetCategoriesUseCase);
      },
      act: (cubit) => cubit.fetchCategories(),
      expect: () => [const CategoryLoading(), const CategoryLoaded(categories)],
      verify: (_) {
        verify(() => mockGetCategoriesUseCase()).called(1);
      },
    );

    blocTest<CategoryCubit, CategoryState>(
      'should emit loading then error when fetching categories fails',
      build: () {
        when(() => mockGetCategoriesUseCase()).thenAnswer(
          (_) async => const Left<Failure, List<CategoryEntity>>(serverFailure),
        );

        return CategoryCubit(mockGetCategoriesUseCase);
      },
      act: (cubit) => cubit.fetchCategories(),
      expect: () => [
        const CategoryLoading(),
        CategoryError(serverFailure.message),
      ],
      verify: (_) {
        verify(() => mockGetCategoriesUseCase()).called(1);
      },
    );
  });

  group('close', () {
    test(
      'should not emit a state when request completes after cubit is closed',
      () async {
        final request = Completer<Either<Failure, List<CategoryEntity>>>();

        when(
          () => mockGetCategoriesUseCase(),
        ).thenAnswer((_) => request.future);

        final cubit = CategoryCubit(mockGetCategoriesUseCase);

        // Listen before starting the request.
        final firstEmission = cubit.stream.first;

        final fetchFuture = cubit.fetchCategories();

        // Ensure the request started and loading was emitted.
        expect(await firstEmission, const CategoryLoading());

        verify(() => mockGetCategoriesUseCase()).called(1);

        // Close the cubit while the request is still pending.
        await cubit.close();

        // Complete the request after closing.
        request.complete(
          const Right<Failure, List<CategoryEntity>>(categories),
        );

        await expectLater(fetchFuture, completes);

        // No Loaded state should be emitted.
        expect(cubit.state, const CategoryLoading());
      },
    );
  });
}
