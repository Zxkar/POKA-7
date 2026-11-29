import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/models/ir_code.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/ir_provider.dart';
import '../widgets/ir_library_table.dart';
import '../widgets/tvbgone_progress.dart';

class IRPanel extends ConsumerWidget {
  const IRPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.surface.withValues(alpha: 0.9),
            child: const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.center,
              labelPadding: EdgeInsets.symmetric(horizontal: 18),
              tabs: [
                Tab(text: 'LIBRARY'),
                Tab(text: 'SNIFFER'),
                Tab(text: 'TV-B GONE'),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              physics: NeverScrollableScrollPhysics(),
              children: [
                _IRLibraryTab(),
                _IRSnifferTab(),
                _IRTVBGoneTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IRLibraryTab extends ConsumerWidget {
  const _IRLibraryTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final libraryAsync = ref.watch(irLibraryListProvider);

    return libraryAsync.when(
      loading: () => const HackerLoadingIndicator(
        message: 'LOADING IR LIBRARY FROM FIRESTORE...',
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: ErrorBanner(
          message: 'IR LIBRARY ERROR: $err',
          onRetry: () => ref.invalidate(irLibraryProvider),
        ),
      ),
      data: (codes) => IRLibraryTable(
        codes: codes,
        onRefresh: () async {
          await ref.read(firestoreServiceProvider).fetchIRLibrary();
          ref.invalidate(irLibraryProvider);
        },
      ),
    );
  }
}

class _IRSnifferTab extends ConsumerWidget {
  const _IRSnifferTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final irAsync = ref.watch(irPanelStatusProvider);
    final library = ref.watch(irLibraryListProvider).valueOrNull ?? const [];

    return irAsync.when(
      loading: () => const HackerLoadingIndicator(
        message: 'CONNECTING TO IR SNIFFER STREAM...',
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: ErrorBanner(
          message: 'IR SNIFFER ERROR: $err',
          onRetry: () => ref.invalidate(irStatusProvider),
        ),
      ),
      data: (ir) {
        final latestCode = library.isNotEmpty ? library.first : null;
        final protocol = ir.lastProtocol.isNotEmpty
            ? ir.lastProtocol
            : (latestCode?.protocol ?? '—');
        final hexCode = ir.lastHexCode.isNotEmpty
            ? ir.lastHexCode
            : (latestCode?.irHexCode ?? '—');
        final bits = ir.lastBits > 0 ? ir.lastBits : (latestCode?.bits ?? 0);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.border, width: 1),
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('CAPTURE MODE', style: AppTextStyles.bodySmall),
                        StatusBadge.fromStatus(
                          ir.captureMode == 'TVBGONE'
                              ? 'IDLE'
                              : ir.captureMode,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('REPLAY STATUS', style: AppTextStyles.bodySmall),
                        StatusBadge.fromStatus(ir.replayStatus),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text('// LAST CAPTURED CODE',
                        style: AppTextStyles.sectionTitle),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.bg,
                        border: Border.all(color: AppColors.borderBright),
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bits > 0
                                ? 'PROTOCOL: $protocol ($bits bits)'
                                : 'PROTOCOL: $protocol',
                            style: AppTextStyles.badge.copyWith(
                              color: AppColors.cyan,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SelectableText(
                            hexCode,
                            style: AppTextStyles.headerLarge.copyWith(
                              fontSize: 22,
                              color: AppColors.matrixGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Replay diinisiasi dari antarmuka lokal POKA-7 (ILI9341)',
                      style: AppTextStyles.monoDim.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _IRTVBGoneTab extends ConsumerWidget {
  const _IRTVBGoneTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final irAsync = ref.watch(irPanelStatusProvider);

    return irAsync.when(
      loading: () => const HackerLoadingIndicator(
        message: 'SYNCING TV-B GONE TELEMETRY...',
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: ErrorBanner(
          message: 'TV-B GONE ERROR: $err',
          onRetry: () => ref.invalidate(irStatusProvider),
        ),
      ),
      data: (IRStatus ir) => TVBGoneProgress(status: ir),
    );
  }
}
