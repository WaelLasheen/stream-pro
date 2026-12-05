import 'package:equatable/equatable.dart';

class ChannelEntity extends Equatable {
  final String id;
  final String title;
  final String channelImageUrl;

  const ChannelEntity({
    required this.id,
    required this.title,
    required this.channelImageUrl,
  });

  @override
  List<Object?> get props => [id, title, channelImageUrl];
}
