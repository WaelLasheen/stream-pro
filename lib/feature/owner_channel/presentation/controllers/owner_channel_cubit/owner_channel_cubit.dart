import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import '../../../domain/use_cases/create_owner_channel_use_case.dart';
import '../../../domain/use_cases/get_owner_channel_use_case.dart';
import '../../../domain/use_cases/update_channel_info_use_case.dart';
import '../../../domain/use_cases/upload_channel_avatar_use_case.dart';
import '../../../domain/use_cases/upload_channel_thumbnail_use_case.dart';
import 'owner_channel_state.dart';

class OwnerChannelCubit extends Cubit<OwnerChannelState> {
  final GetOwnerChannelUseCase getOwnerChannelUseCase;
  final CreateOwnerChannelUseCase createOwnerChannelUseCase;
  final UpdateChannelInfoUseCase updateChannelInfoUseCase;
  final UploadChannelAvatarUseCase uploadChannelAvatarUseCase;
  final UploadChannelThumbnailUseCase uploadChannelThumbnailUseCase;

  OwnerChannelCubit({
    required this.getOwnerChannelUseCase,
    required this.createOwnerChannelUseCase,
    required this.updateChannelInfoUseCase,
    required this.uploadChannelAvatarUseCase,
    required this.uploadChannelThumbnailUseCase,
  }) : super(const OwnerChannelInitialState());

  Future<void> fetchOwnerChannel({bool isCreationCompleted = false}) {
    return _fetchOwnerChannel(isCreationCompleted: isCreationCompleted);
  }

  Future<void> _fetchOwnerChannel({
    bool hasOperationFailures = false,
    bool isCreationCompleted = false,
  }) async {
    emit(const OwnerChannelLoadingState());

    final result = await getOwnerChannelUseCase();

    if (isClosed) return;

    result.fold(
      (failure) {
        if (failure is ServerFailure &&
            failure.statusCode == 404 &&
            !isCreationCompleted) {
          emit(const OwnerChannelNoChannelState());
        } else {
          emit(
            OwnerChannelErrorState(
              message: failure.message,
              isCreationCompleted: isCreationCompleted,
            ),
          );
        }
      },
      (channel) => emit(
        OwnerChannelLoadedState(
          channel,
          hasOperationFailures: hasOperationFailures,
        ),
      ),
    );
  }

  Future<void> createAndSetupChannel({
    required String title,
    String? description,
    String? avatarPath,
    String? thumbnailPath,
  }) async {
    emit(const OwnerChannelLoadingState());

    final createResult = await createOwnerChannelUseCase();
    if (isClosed) return;

    final isCreated = createResult.fold((failure) {
      emit(OwnerChannelErrorState(message: failure.message));
      return false;
    }, (_) => true);

    if (!isCreated) return;

    final updateTasks = <Future<Failure?>>[];

    updateTasks.add(
      _runOperation<void>(
        updateChannelInfoUseCase(title: title, description: description),
      ),
    );

    if (avatarPath != null && avatarPath.isNotEmpty) {
      updateTasks.add(
        _runOperation<String>(uploadChannelAvatarUseCase(avatarPath)),
      );
    }

    if (thumbnailPath != null && thumbnailPath.isNotEmpty) {
      updateTasks.add(
        _runOperation<String>(uploadChannelThumbnailUseCase(thumbnailPath)),
      );
    }

    final operationResults = await Future.wait(updateTasks);

    if (isClosed) return;

    final hasOperationFailures = operationResults.any(
      (failure) => failure != null,
    );

    await _fetchOwnerChannel(
      hasOperationFailures: hasOperationFailures,
      isCreationCompleted: isCreated,
    );
  }

  Future<void> updateChannelDetails({
    required String title,
    String? description,
    String? avatarPath,
    String? thumbnailPath,
  }) async {
    final currentChannel = state.channel;
    if (currentChannel == null) return;

    emit(const OwnerChannelLoadingState());

    final updateTasks = <Future<Failure?>>[];

    String updatedTitle = currentChannel.title;
    String? updatedDescription = currentChannel.description;
    bool shouldClearDescription = false;
    String? updatedAvatar = currentChannel.channelImageUrl;
    String? updatedThumbnail = currentChannel.thumbnailUrl;

    if (title != currentChannel.title ||
        description != currentChannel.description) {
      updateTasks.add(
        _runOperation<void>(
          updateChannelInfoUseCase(title: title, description: description),
          onSuccess: (_) {
            updatedTitle = title;
            updatedDescription = description;
            shouldClearDescription = description == null;
          },
        ),
      );
    }

    if (avatarPath != null && avatarPath.isNotEmpty) {
      updateTasks.add(
        _runOperation<String>(
          uploadChannelAvatarUseCase(avatarPath),
          onSuccess: (url) {
            updatedAvatar = url;
          },
        ),
      );
    }

    if (thumbnailPath != null && thumbnailPath.isNotEmpty) {
      updateTasks.add(
        _runOperation<String>(
          uploadChannelThumbnailUseCase(thumbnailPath),
          onSuccess: (url) {
            updatedThumbnail = url;
          },
        ),
      );
    }

    final operationResults = await Future.wait(updateTasks);

    if (isClosed) return;

    // All attempted operations failed.
    final allOperationsFailed =
        operationResults.isNotEmpty &&
        operationResults.every((failure) => failure != null);

    if (allOperationsFailed) {
      final firstFailure = operationResults.first!;

      emit(
        OwnerChannelErrorState(
          message: firstFailure.message,
          channel: currentChannel,
        ),
      );

      return;
    }

    final hasOperationFailures = operationResults.any(
      (failure) => failure != null,
    );

    final updatedChannel = currentChannel.copyWith(
      title: updatedTitle,
      description: updatedDescription,
      clearDescription: shouldClearDescription,
      channelImageUrl: updatedAvatar,
      thumbnailUrl: updatedThumbnail,
    );

    emit(
      OwnerChannelLoadedState(
        updatedChannel,
        hasOperationFailures: hasOperationFailures,
      ),
    );
  }

  Future<Failure?> _runOperation<T>(
    Future<Either<Failure, T>> operation, {
    void Function(T value)? onSuccess,
  }) async {
    final result = await operation;

    return result.fold((failure) => failure, (value) {
      onSuccess?.call(value);
      return null;
    });
  }
}
