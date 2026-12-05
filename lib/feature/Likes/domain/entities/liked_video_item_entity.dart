import 'package:equatable/equatable.dart';
import 'package:stream_pro/feature/Likes/domain/entities/video_entity.dart';

class LikedVideoItemEntity extends Equatable {
  final String id;
  final DateTime createdAt;
  final VideoEntity video;

  const LikedVideoItemEntity({
    required this.id,
    required this.createdAt,
    required this.video,
  });

  @override
  List<Object?> get props => [id, createdAt, video];
}
