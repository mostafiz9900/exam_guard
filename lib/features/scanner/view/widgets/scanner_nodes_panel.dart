import 'package:material_ui/material_ui.dart';

import 'package:exam_guard/core/localization/app_localization.dart';
import 'package:exam_guard/core/theme/app_colors.dart';
import 'package:exam_guard/core/theme/app_dimens.dart';
import 'package:exam_guard/core/utils/size_extensions.dart';
import 'package:exam_guard/features/dashboard/view/widgets/signal_strength.dart';
import 'package:exam_guard/features/hall/model/hall_models.dart';
import 'package:exam_guard/features/scanner/model/scanned_device_model.dart';
import 'package:exam_guard/features/scanner/view/device_type_labels.dart';
import 'package:exam_guard/features/scanner/view/distance_text.dart';

/// Live ESP32 sensor node (and hall peer) sightings inside Wireless Scanner,
/// with quick access to the Hall Map and Sensor Nodes management screen.
class ScannerNodesPanel extends StatelessWidget {
  const ScannerNodesPanel({
    super.key,
    required this.liveNodes,
    required this.offlineCount,
    required this.devices,
    required this.totalRemoteCount,
    required this.onOpenHallMap,
    required this.onOpenNodes,
    required this.onLogDevice,
    this.onHostHall,
    this.isStartingHost = false,
    this.onShowAll,
  });

  final List<HallMember> liveNodes;
  final int offlineCount;
  final List<RemoteDevice> devices;
  final int totalRemoteCount;
  final VoidCallback onOpenHallMap;
  final VoidCallback onOpenNodes;
  final ValueChanged<ScannedDeviceModel> onLogDevice;
  final VoidCallback? onHostHall;
  final bool isStartingHost;
  final VoidCallback? onShowAll;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasLive = liveNodes.isNotEmpty;
    final accent = offlineCount > 0
        ? colors.error
        : hasLive
        ? AppColors.success
        : colors.primary;

    final statusText = offlineCount > 0
        ? 'node_header_offline'.tr(
            args: {'live': '${liveNodes.length}', 'offline': '$offlineCount'},
          )
        : hasLive
        ? 'node_header_live'.tr(args: {'count': '${liveNodes.length}'})
        : 'node_header_none'.tr();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: const Key('scanner_nodes_summary'),
          margin: EdgeInsets.zero,
          elevation: 0,
          color: accent.withValues(alpha: 0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.radiusMedium),
            side: BorderSide(color: accent.withValues(alpha: 0.35)),
          ),
          child: Padding(
            padding: EdgeInsets.all(AppDimens.spacingSmall),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      offlineCount > 0
                          ? Icons.sensors_off_rounded
                          : Icons.sensors_rounded,
                      color: accent,
                      size: 20.w,
                    ),
                    SizedBox(width: AppDimens.spacingSmall),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'node_header_title'.tr(),
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            statusText,
                            style: textTheme.labelSmall?.copyWith(
                              color: offlineCount > 0
                                  ? colors.error
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                          if (hasLive)
                            Text(
                              liveNodes.map((n) => n.name).join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppDimens.spacingSmall),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 6.h,
                  children: [
                    if (onHostHall != null || isStartingHost)
                      FilledButton.icon(
                        key: const Key('scanner_nodes_host_button'),
                        onPressed: isStartingHost ? null : onHostHall,
                        icon: isStartingHost
                            ? SizedBox(
                                width: 16.w,
                                height: 16.w,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.hub_rounded, size: 18),
                        label: Text('hall_host'.tr()),
                      ),
                    FilledButton.tonalIcon(
                      key: const Key('scanner_nodes_open_map'),
                      onPressed: onOpenHallMap,
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: Text('hall_map_open'.tr()),
                    ),
                    OutlinedButton.icon(
                      key: const Key('scanner_nodes_manage'),
                      onPressed: onOpenNodes,
                      icon: const Icon(Icons.sensors_rounded, size: 18),
                      label: Text('node_title'.tr()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: AppDimens.spacingSmall),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: AppDimens.spacingSmall),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDimens.spacingMedium,
                  ),
                  child: Text(
                    'hall_devices_title'.tr(args: {'count': '${devices.length}'}),
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (devices.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(AppDimens.spacingMedium),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          totalRemoteCount > 0
                              ? 'scan_empty_no_match'.tr()
                              : 'hall_devices_empty'.tr(),
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        if (totalRemoteCount > 0 && onShowAll != null) ...[
                          SizedBox(height: 6.h),
                          TextButton(
                            onPressed: onShowAll,
                            child: Text('scan_show_all'.tr()),
                          ),
                        ],
                      ],
                    ),
                  ),
                for (final r in devices)
                  ListTile(
                    key: Key('scanner_node_device_${r.sourceId}_${r.device.id}'),
                    dense: true,
                    onTap: () => onLogDevice(r.device),
                    leading: Icon(
                      transportIcon(r.device.transport),
                      color: SignalStrength.color(r.device.rssi, colors),
                    ),
                    title: Text(
                      r.device.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${deviceTypeShortLabel(r.device.deviceType)} · '
                      '${'hall_heard_by'.tr(args: {'name': r.sourceName})}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          signalSummaryText(
                            r.device.rssi,
                            r.device.transport,
                            txPower: r.device.txPower,
                          ),
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: SignalStrength.color(r.device.rssi, colors),
                          ),
                        ),
                        SizedBox(width: 4.w),
                        Icon(
                          Icons.flag_outlined,
                          size: 16.w,
                          color: colors.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
