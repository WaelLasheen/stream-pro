import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stream_pro/core/routing/app_routes.dart';
import 'package:stream_pro/core/shared/widgets/app_refresh_indicator.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_data.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_widget.dart';
import 'package:stream_pro/core/utils/extensions/navigation_extension.dart';
import 'package:stream_pro/feature/Likes/domain/entities/liked_video_item_entity.dart';
import 'package:stream_pro/feature/Likes/presentation/mapper/liked_video_mapper.dart';
import 'package:stream_pro/feature/video_details/presentation/args/video_details_args.dart';

class LikedVideosList extends StatelessWidget {
  final List<LikedVideoItemEntity> items;
  final Future<void> Function() onRefresh;

  const LikedVideosList({
    super.key,
    required this.items,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(16.r),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];

          return VideoCardWidget(
            video: item.toVideoCardData(),
            variant: VideoCardVariant.horizontal,
            onTap: () {
              context.navigateTo(
                AppRoutes.videoDetails,
                arguments: VideoDetailsArgs(item.video.id),
              );
            },
            onChannelTap: () {
              context.navigateTo(
                AppRoutes.channelDetails,
                arguments: item.video.channel.id,
              );
            },
          );
        },
      ),
    );
  }
}
