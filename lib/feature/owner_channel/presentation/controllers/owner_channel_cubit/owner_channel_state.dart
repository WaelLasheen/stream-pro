import 'package:equatable/equatable.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/owner_channel_entity.dart';

sealed class OwnerChannelState extends Equatable {
  final OwnerChannelEntity? channel;

  const OwnerChannelState({this.channel});

  @override
  List<Object?> get props => [channel];
}

class OwnerChannelInitialState extends OwnerChannelState {
  const OwnerChannelInitialState();
}

class OwnerChannelLoadingState extends OwnerChannelState {
  const OwnerChannelLoadingState();
}

class OwnerChannelNoChannelState extends OwnerChannelState {
  const OwnerChannelNoChannelState();
}

class OwnerChannelLoadedState extends OwnerChannelState {
  final bool hasOperationFailures;

  const OwnerChannelLoadedState(
    OwnerChannelEntity channel, {
    this.hasOperationFailures = false,
  }) : super(channel: channel);

  @override
  List<Object?> get props => [channel, hasOperationFailures];
}

class OwnerChannelErrorState extends OwnerChannelState {
  final String message;
  final bool isCreationCompleted;

  const OwnerChannelErrorState({
    required this.message,
    this.isCreationCompleted = false,
    super.channel,
  });

  @override
  List<Object?> get props => [message, channel, isCreationCompleted];
}
