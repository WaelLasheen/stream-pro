import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/add_to_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/is_in_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/toggle_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_state.dart';

class WatchLaterButtonCubit extends Cubit<WatchLaterButtonState> {
  final IsInWatchLaterUseCase isInWatchLaterUseCase;
  final AddToWatchLaterUseCase addToWatchLaterUseCase;
  final ToggleWatchLaterUseCase toggleWatchLaterUseCase;

  bool _isProcessing = false;

  WatchLaterButtonCubit({
    required this.isInWatchLaterUseCase,
    required this.addToWatchLaterUseCase,
    required this.toggleWatchLaterUseCase,
  }) : super(const WatchLaterButtonInitial());

  bool _tryStartProcessing() {
    if (_isProcessing || isClosed) return false;

    _isProcessing = true;
    return true;
  }

  bool? _getCurrentStatus(String videoId) {
    if (state.videoId != videoId) return null;

    return state.isInWatchLater;
  }

  Future<void> loadStatus(String videoId) async {
    if (!_tryStartProcessing()) return;

    final currentStatus = _getCurrentStatus(videoId);

    emit(
      WatchLaterButtonLoading(
        videoId: videoId,
        isInWatchLater: currentStatus,
        isLoadingStatus: true,
      ),
    );

    final result = await isInWatchLaterUseCase(videoId: videoId);
    _isProcessing = false;
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        WatchLaterButtonError(
          videoId: videoId,
          isInWatchLater: currentStatus,
          message: failure.message,
        ),
      ),
      (isInWatchLater) => emit(
        WatchLaterButtonLoaded(
          videoId: videoId,
          isInWatchLater: isInWatchLater,
        ),
      ),
    );
  }

  Future<void> addToWatchLater(String videoId) async {
    if (!_tryStartProcessing()) return;

    final currentStatus = _getCurrentStatus(videoId);

    emit(
      WatchLaterButtonLoading(
        videoId: videoId,
        isInWatchLater: currentStatus,
        isUpdating: true,
      ),
    );

    final statusResult = await isInWatchLaterUseCase(videoId: videoId);
    if (isClosed) return;

    await statusResult.fold<Future<void>>(
      (failure) async => emit(
        WatchLaterButtonError(
          videoId: videoId,
          isInWatchLater: currentStatus,
          message: failure.message,
        ),
      ),
      (isInWatchLater) async {
        // Already added.
        if (isInWatchLater) {
          emit(
            WatchLaterButtonLoaded(
              videoId: videoId,
              isInWatchLater: true,
              actionChangedStatus: false,
            ),
          );
          _isProcessing = false;
          return;
        }

        // Add the video.
        final addResult = await addToWatchLaterUseCase(videoId: videoId);
        if (isClosed) return;

        addResult.fold(
          (failure) => emit(
            WatchLaterButtonError(
              videoId: videoId,
              isInWatchLater: false,
              message: failure.message,
            ),
          ),
          (_) => emit(
            WatchLaterButtonLoaded(
              videoId: videoId,
              isInWatchLater: true,
              actionChangedStatus: true,
            ),
          ),
        );
      },
    );
    _isProcessing = false;
  }

  Future<void> toggle(String videoId) async {
    if (!_tryStartProcessing()) return;

    final currentStatus = _getCurrentStatus(videoId);

    emit(
      WatchLaterButtonLoading(
        videoId: videoId,
        isInWatchLater: currentStatus,
        isUpdating: true,
      ),
    );

    final result = await toggleWatchLaterUseCase(videoId: videoId);
    _isProcessing = false;
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        WatchLaterButtonError(
          videoId: videoId,
          isInWatchLater: currentStatus,
          message: failure.message,
        ),
      ),
      (isInWatchLater) => emit(
        WatchLaterButtonLoaded(
          videoId: videoId,
          isInWatchLater: isInWatchLater,
          actionChangedStatus: true,
        ),
      ),
    );
  }
}
