import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/ap_data.dart';
import '../../../shared/widgets/status_badge.dart';

class AttackStatusCards extends StatelessWidget {
  final BeaconFloodStatus beaconFlood;
  final DeauthStatus deauth;
  final EvilTwinStatus evilTwin;
  final String? targetPmfStatus;

  const AttackStatusCards({
    super.key,
    required this.beaconFlood,
    required this.deauth,
    required this.evilTwin,
    this.targetPmfStatus,
  });

  @override
  Widget build(BuildContext context) {
    final effectivePmf = (targetPmfStatus ?? deauth.pmfStatus).toUpperCase();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Beacon Flood Card
        _CardFrame(
          title: 'BEACON FLOOD',
          status: beaconFlood.status,
          child: Column(
            children: [
              _kvRow('SSID COUNT ACTIVE', '${beaconFlood.ssidCountActive}'),
              _kvRow('FRAME RATE', '${beaconFlood.frameRatePerS} frames/s'),
              _kvRow('EXECUTING NODE', beaconFlood.node),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. Deauth Card
        _CardFrame(
          title: 'DEAUTHENTICATION',
          status: deauth.status,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _kvRow('TARGET BSSID', deauth.targetBssid),
              _kvRow('TARGET CLIENT', deauth.targetClient),
              _kvRow('FRAME RATE', '${deauth.frameRatePerS} frames/s'),
              _kvRow('PMF CHECK', deauth.pmfBlocked ? 'BLOCKED' : effectivePmf),
              if (deauth.pmfBlocked || effectivePmf == 'PMF_REQUIRED') ...[
                const SizedBox(height: 10),
                _PmfWarningBanner(
                  text: 'AP MEWAJIBKAN PMF — DEAUTH TIDAK EFEKTIF',
                  color: AppColors.redAlert,
                  bg: AppColors.redDim.withValues(alpha: 0.45),
                ),
              ] else if (effectivePmf == 'PMF_CAPABLE') ...[
                const SizedBox(height: 10),
                _PmfWarningBanner(
                  text:
                      'AP MENDUKUNG PMF — EFEKTIVITAS DEAUTH TIDAK TERJAMIN',
                  color: AppColors.amber,
                  bg: AppColors.amber.withValues(alpha: 0.16),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 3. Evil Twin Card
        _CardFrame(
          title: 'EVIL TWIN + CAPTIVE PORTAL',
          status: evilTwin.status,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _kvRow('ACTIVE SSID', evilTwin.evilTwinSsid),
              _kvRow('CLIENTS CONNECTED', '${evilTwin.clientsConnected}'),
              const SizedBox(height: 10),
              Text(
                'CAPTIVE LOG (${evilTwin.captiveLog.length})',
                style: AppTextStyles.sectionTitle.copyWith(fontSize: 11),
              ),
              const SizedBox(height: 8),
              if (evilTwin.captiveLog.isEmpty)
                Text(
                  '> Belum ada submission captive portal.',
                  style: AppTextStyles.monoDim,
                )
              else
                ...evilTwin.captiveLog.map((entry) {
                  final tsText = entry.ts > 0
                      ? DateFormat('HH:mm:ss').format(
                          DateTime.fromMillisecondsSinceEpoch(entry.ts),
                        )
                      : '--:--:--';
                  final emailHint = _maskEmailHint(entry.inputEmail);
                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$tsText | $emailHint | ${entry.osHint}',
                          style: AppTextStyles.monoData.copyWith(fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'CREDENTIAL: ${entry.hasPassword ? '[CAPTURED]' : '[EMPTY]'}',
                              style: AppTextStyles.badge.copyWith(
                                fontSize: 10,
                                color: entry.hasPassword
                                    ? AppColors.amber
                                    : AppColors.textDim,
                              ),
                            ),
                            if (entry.userAgent.isNotEmpty)
                              Flexible(
                                child: Text(
                                  entry.userAgent,
                                  style: AppTextStyles.monoDim
                                      .copyWith(fontSize: 10),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  /// Displays email hint without ever rendering passwords verbatim.
  static String _maskEmailHint(String email) {
    if (email.isEmpty) return '<UNKNOWN>';
    return email;
  }

  Widget _kvRow(String key, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(key, style: AppTextStyles.bodySmall),
          Flexible(
            child: Text(
              value,
              style: AppTextStyles.monoData,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardFrame extends StatelessWidget {
  final String title;
  final String status;
  final Widget child;

  const _CardFrame({
    required this.title,
    required this.status,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.headerMedium.copyWith(
                    fontSize: 14,
                    letterSpacing: 1.4,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge.fromStatus(status),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _PmfWarningBanner extends StatelessWidget {
  final String text;
  final Color color;
  final Color bg;

  const _PmfWarningBanner({
    required this.text,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: color, width: 1),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.badge.copyWith(color: color, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
