import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/feature/Likes/domain/repositories/likes_repository.dart';
import 'package:stream_pro/feature/Likes/domain/use_cases/toggle_like_use_case.dart';

class MockLikesRepository extends Mock implements LikesRepository {}

void main() {
  late MockLikesRepository repository;
  late ToggleLikeUseCase useCase;

  setUp(() {
    repository = MockLikesRepository();
    useCase = ToggleLikeUseCase(repository);
  });

  group('call', () {
    test('should call likeVideo when video is not currently liked', () async {
      // Arrange
      const videoId = 'video-1';

      when(
        () => repository.likeVideo(videoId),
      ).thenAnswer((_) async => const Right<Failure, void>(null));

      // Act
      final result = await useCase(videoId: videoId, isCurrentlyLiked: false);

      // Assert
      expect(result, const Right<Failure, void>(null));

      verify(() => repository.likeVideo(videoId)).called(1);

      verifyNever(() => repository.unlikeVideo(videoId));
    });

    test('should call unlikeVideo when video is currently liked', () async {
      // Arrange
      const videoId = 'video-1';

      when(
        () => repository.unlikeVideo(videoId),
      ).thenAnswer((_) async => const Right<Failure, void>(null));

      // Act
      final result = await useCase(videoId: videoId, isCurrentlyLiked: true);

      // Assert
      expect(result, const Right<Failure, void>(null));

      verify(() => repository.unlikeVideo(videoId)).called(1);

      verifyNever(() => repository.likeVideo(videoId));
    });
  });
}
