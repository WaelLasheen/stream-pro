import 'package:equatable/equatable.dart';
import 'package:stream_pro/feature/Likes/domain/entities/channel_entity.dart';

class VideoEntity extends Equatable {
  final String id;
  final String createdAt;
  final ChannelEntity channel;
  final String title;
  final int durationSeconds;
  final String thumbnailUrl;
  final int views;

  const VideoEntity({
    required this.id,
    required this.createdAt,
    required this.channel,
    required this.title,
    required this.durationSeconds,
    required this.thumbnailUrl,
    required this.views,
  });

  @override
  List<Object?> get props => [
    id,
    createdAt,
    channel,
    title,
    durationSeconds,
    thumbnailUrl,
    views,
  ];
}
