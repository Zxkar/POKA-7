import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/node_status.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/status_badge.dart';

class NodeStatusCard extends StatelessWidget {
  final String label;
  final NodeStatus node;
  final int nowMs;
  final bool showReaderStatus;
  final bool showActiveTask;

  const NodeStatusCard({
    super.key,
    required this.label,
    required this.node,
    required this.nowMs,
    this.showReaderStatus = false,
    this.showActiveTask = false,
  });

  @override
  Widget build(BuildContext context) {
    final online = node.isOnline(nowMs);
    final dotColor = online ? AppColors.statusOk : AppColors.redAlert;
    final formattedTs = node.ts > 0
        ? DateFormat('HH:mm:ss')
            .format(DateTime.fromMillisecondsSinceEpoch(node.ts))
        : '--:--:--';

    return CyberCard(
      padding: const EdgeInsets.all(12),
      accentColor: online ? AppColors.matrixGreen : AppColors.redAlert,
      glowing: online,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: dotColor.withValues(alpha: 0.7),
                      blurRadius: 7,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.badge.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            online ? 'ONLINE' : 'OFFLINE',
            style: AppTextStyles.badge.copyWith(
              color: dotColor,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'UP: ${node.uptimeS}s',
            style: AppTextStyles.bodySmall,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            'HB: $formattedTs',
            style: AppTextStyles.monoDim,
            overflow: TextOverflow.ellipsis,
          ),
          if (showActiveTask) ...[
            const SizedBox(height: 6),
            Text(
              'TASK: ${node.activeTask}',
              style: AppTextStyles.monoDim.copyWith(color: AppColors.cyan),
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (showReaderStatus) ...[
            const SizedBox(height: 8),
            StatusBadge.fromStatus(node.readerStatus),
          ],
        ],
      ),
    );
  }
}
