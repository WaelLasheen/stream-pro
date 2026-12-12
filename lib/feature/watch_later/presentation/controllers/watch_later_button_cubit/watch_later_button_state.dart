import 'package:equatable/equatable.dart';

sealed class WatchLaterButtonState extends Equatable {
  final String? videoId;
  final bool? isInWatchLater;

  const WatchLaterButtonState({this.videoId, this.isInWatchLater});

  bool get isBusy => this is WatchLaterButtonLoading;

  @override
  List<Object?> get props => [videoId, isInWatchLater];
}

final class WatchLaterButtonInitial extends WatchLaterButtonState {
  const WatchLaterButtonInitial();
}

final class WatchLaterButtonLoading extends WatchLaterButtonState {
  final bool isLoadingStatus;
  final bool isUpdating;

  const WatchLaterButtonLoading({
    required super.videoId,
    super.isInWatchLater,
    this.isLoadingStatus = false,
    this.isUpdating = false,
  });

  @override
  List<Object?> get props => [...super.props, isLoadingStatus, isUpdating];
}

final class WatchLaterButtonLoaded extends WatchLaterButtonState {
  final bool? actionChangedStatus;

  const WatchLaterButtonLoaded({
    required super.videoId,
    required bool super.isInWatchLater,
    this.actionChangedStatus,
  });

  @override
  List<Object?> get props => [...super.props, actionChangedStatus];
}

final class WatchLaterButtonError extends WatchLaterButtonState {
  final String message;

  const WatchLaterButtonError({
    required super.videoId,
    super.isInWatchLater,
    required this.message,
  });

  @override
  List<Object?> get props => [...super.props, message];
}
