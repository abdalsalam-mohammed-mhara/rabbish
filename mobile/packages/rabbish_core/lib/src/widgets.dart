import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'api_client.dart';
import 'format.dart';
import 'i18n.dart';
import 'models.dart';
import 'session.dart';
import 'theme.dart';

const _tone = {
  'completed': 'good', 'delivered': 'good', 'active': 'good', 'available': 'good',
  'accepted': 'info', 'preparing': 'info', 'ready_for_delivery': 'info', 'assigned': 'info', 'acknowledged': 'info', 'in_use': 'info',
  'out_for_delivery': 'accent', 'on_delivery': 'accent', 'picked_up': 'accent', 'on_the_way': 'accent',
  'pending': 'warn', 'maintenance': 'warn', 'needs_inspection': 'warn', 'fair': 'warn',
  'rejected': 'bad', 'cancelled': 'bad', 'suspended': 'bad', 'failed': 'bad', 'returned': 'bad', 'out_of_service': 'bad',
  'like_new': 'good', 'excellent': 'good', 'good': 'info',
};

(Color, Color) toneColors(String status) => switch (_tone[status]) {
      'good' => (RC.good, RC.goodSoft),
      'info' => (RC.info, RC.infoSoft),
      'accent' => (RC.accentInk, RC.accentSoft),
      'warn' => (RC.warn, RC.warnSoft),
      'bad' => (RC.bad, RC.badSoft),
      _ => (RC.text2, RC.neutralSoft),
    };

/// Dot + label — status is never conveyed by colour alone.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.label});
  final String status;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = toneColors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label ?? context.t('st.$status'), style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class ConditionChip extends StatelessWidget {
  const ConditionChip(this.condition, {super.key});
  final String condition;
  @override
  Widget build(BuildContext context) => StatusChip(condition, label: context.t('cond.$condition'));
}

class PlateBadge extends StatelessWidget {
  const PlateBadge(this.plate, {super.key});
  final String plate;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: RC.ink700, width: 1.5), borderRadius: BorderRadius.circular(4)),
        child: Directionality(textDirection: TextDirection.ltr, child: Text(plate, style: monoStyle(12))),
      );
}

class Mono extends StatelessWidget {
  const Mono(this.text, {super.key, this.size = 13, this.color});
  final String text;
  final double size;
  final Color? color;
  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.ltr, child: Text(text, style: monoStyle(size).copyWith(color: color)));
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction}) : _inset = 16;
  /// For lists that already have a side padding: lines up with the cards.
  const SectionTitle.flush(this.text, {super.key, this.action, this.onAction}) : _inset = 0;
  final double _inset;
  final String text;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsetsDirectional.fromSTEB(_inset, 22, _inset / 2, 10),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!, style: const TextStyle(color: RC.accentInk))),
        ]),
      );
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) => Material(
        color: color ?? RC.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(RC.radius), side: BorderSide(color: color == null ? RC.line : color!)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

class KpiTile extends StatelessWidget {
  const KpiTile({super.key, required this.label, required this.value, this.icon, this.hero = false, this.footer});
  final String label;
  final String value;
  final IconData? icon;
  final bool hero;
  final Widget? footer;
  @override
  Widget build(BuildContext context) {
    final fg = hero ? Colors.white : RC.text1;
    return Panel(
      color: hero ? RC.ink800 : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (icon != null) Icon(icon, size: 16, color: hero ? RC.ink300 : RC.text3),
          if (icon != null) const SizedBox(width: 6),
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(label, style: TextStyle(fontSize: 12.5, color: hero ? RC.ink300 : RC.text2)))),
        ]),
        const SizedBox(height: 8),
        // Fixed height: a long amount that scales down keeps its tile level with its neighbours.
        SizedBox(height: MediaQuery.textScalerOf(context).scale(34), child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: fg, fontFeatures: const [FontFeature.tabularFigures()])))),
        if (footer != null) ...[const SizedBox(height: 6), footer!],
      ]),
    );
  }
}

/// Icon of a top-level category (`categories.icon` in the backend).
IconData categoryIcon(String? key) =>
    const {
      'engine': Icons.settings_rounded,
      'transmission': Icons.settings_input_component_rounded,
      'body': Icons.directions_car_filled_rounded,
      'lighting': Icons.highlight_rounded,
      'suspension': Icons.height_rounded,
      'brakes': Icons.album_rounded,
      'electrical': Icons.electrical_services_rounded,
      'interior': Icons.event_seat_rounded,
      'ac': Icons.ac_unit_rounded,
      'wheels': Icons.tire_repair_rounded,
    }[key] ??
    Icons.settings_rounded;

/// A part photo. Without one, the icon of its category on a plain studio background.
class PartImage extends StatelessWidget {
  const PartImage(this.url, {super.key, this.icon = Icons.settings_rounded, this.size, this.radius = 10, this.aspect});
  PartImage.of(Part? part, {super.key, this.size, this.radius = 10, this.aspect})
      : url = part?.thumb,
        icon = categoryIcon(part?.categoryIconKey);
  final String? url;
  final IconData icon;
  final double? size;
  final double radius;
  final double? aspect;
  @override
  Widget build(BuildContext context) {
    final placeholder = DecoratedBox(
      decoration: const BoxDecoration(gradient: RadialGradient(radius: .9, colors: [Colors.white, Color(0xFFE9E7E2)])),
      child: Center(child: FractionallySizedBox(widthFactor: .46, heightFactor: .46, child: FittedBox(child: Icon(icon, color: const Color(0xFFB4B2AC))))),
    );
    Widget img = url == null
        ? placeholder
        // Photos added in demo mode are kept in memory as data URIs.
        : url!.startsWith('data:')
            ? Image.memory(base64Decode(url!.substring(url!.indexOf(',') + 1)), fit: BoxFit.cover, gaplessPlayback: true)
            : Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder, loadingBuilder: (c, w, p) => p == null ? w : placeholder);
    img = ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
    if (aspect != null) return AspectRatio(aspectRatio: aspect!, child: img);
    return SizedBox(width: size, height: size, child: img);
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle, this.action});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 72, height: 72, decoration: const BoxDecoration(color: RC.neutralSoft, shape: BoxShape.circle), child: Icon(icon, size: 32, color: RC.ink400)),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
            if (subtitle != null) ...[const SizedBox(height: 6), Text(subtitle!, style: const TextStyle(color: RC.text3), textAlign: TextAlign.center)],
            if (action != null) ...[const SizedBox(height: 18), action!],
          ]),
        ),
      );
}

/// Loads a future and renders loading / error (with retry) / data states.
class AsyncView<T> extends StatefulWidget {
  const AsyncView({super.key, required this.load, required this.builder, this.loading, this.live = false});
  final Future<T> Function() load;

  /// Shown during the first load instead of a spinner, usually a [SkeletonList].
  final Widget? loading;

  /// Reload whenever a notification arrives or the app returns to the foreground.
  final bool live;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;
  @override
  State<AsyncView<T>> createState() => _AsyncViewState<T>();
}

class _AsyncViewState<T> extends State<AsyncView<T>> {
  late Future<T> _future = widget.load();
  StreamSubscription<void>? _events;

  @override
  void initState() {
    super.initState();
    if (widget.live) _events = context.push.events.stream.listen((_) => _reload());
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    final f = widget.load();
    if (mounted) setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError && !snap.hasData) {
            return EmptyState(
              icon: Icons.wifi_off_rounded,
              title: snap.error is ApiException ? (snap.error as ApiException).display : '${snap.error}',
              action: OutlinedButton(onPressed: _reload, child: Text(context.t('common.retry'))),
            );
          }
          if (!snap.hasData) return widget.loading ?? const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator(color: RC.accent)));
          return widget.builder(context, snap.data as T, _reload);
        },
      );
}

/// Softly pulsing placeholder block.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 14, this.radius = 8});
  final double? width;
  final double height;
  final double radius;
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), lowerBound: .45)..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _c,
        child: Container(width: widget.width, height: widget.height, decoration: BoxDecoration(color: RC.line, borderRadius: BorderRadius.circular(widget.radius))),
      );
}

/// Placeholder rows shaped like the cards of most lists.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 5, this.height = 92, this.padding = const EdgeInsets.all(16)});
  final int count;
  final double height;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: padding,
        children: [for (var i = 0; i < count; i++) Padding(padding: const EdgeInsets.only(bottom: 10), child: Skeleton(height: height, radius: RC.radius))],
      );
}

class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: RC.warnSoft, borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.science_outlined, size: 16, color: RC.warn),
          const SizedBox(width: 6),
          Flexible(child: Text(context.t('common.demo'), style: const TextStyle(color: RC.warn, fontSize: 12.5, fontWeight: FontWeight.w500))),
        ]),
      );
}

class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});
  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: context.i18n.toggle,
        icon: const Icon(Icons.translate_rounded, size: 18),
        label: Text(context.i18n.isAr ? 'English' : 'العربية'),
        style: TextButton.styleFrom(foregroundColor: RC.text2),
      );
}

/// Vertical status timeline.
class Timeline extends StatelessWidget {
  const Timeline({super.key, required this.steps});
  final List<(String label, String time, bool done)> steps;
  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(
                  width: 22,
                  child: Column(children: [
                    Container(
                      width: 12, height: 12, margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == steps.length - 1 && steps[i].$3 ? RC.accent : (steps[i].$3 ? RC.surface : RC.surface2),
                        border: Border.all(color: steps[i].$3 ? (i == steps.length - 1 ? RC.accent : RC.ink600) : RC.lineStrong, width: 2),
                      ),
                    ),
                    if (i < steps.length - 1) Expanded(child: Container(width: 2, color: RC.line)),
                  ]),
                ),
                const SizedBox(width: 10),
                Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 16), child: Text(steps[i].$1, style: TextStyle(fontWeight: FontWeight.w500, color: steps[i].$3 ? RC.text1 : RC.text3)))),
                Text(steps[i].$2, style: const TextStyle(fontSize: 12, color: RC.text3)),
              ]),
            ),
        ],
      );
}

class KV extends StatelessWidget {
  const KV(this.k, this.v, {super.key});
  final String k;
  final Widget v;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 120, child: Text(k, style: const TextStyle(color: RC.text3))),
          Expanded(child: v),
        ]),
      );
}

/// Profile photo, or the first letter of the name.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.url, this.size = 44});
  final String name;
  final String? url;
  final double size;
  @override
  Widget build(BuildContext context) {
    final letter = Container(
      color: RC.accentSoft,
      alignment: Alignment.center,
      child: Text(name.trim().isEmpty ? '؟' : name.trim().characters.first, style: TextStyle(fontSize: size * .42, fontWeight: FontWeight.w700, color: RC.accentInk, height: 1.2)),
    );
    return ClipOval(
      child: SizedBox(width: size, height: size, child: url == null ? letter : Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => letter)),
    );
  }
}

class ErrorBox extends StatelessWidget {
  const ErrorBox(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: RC.badSoft, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          const Icon(Icons.error_outline_rounded, color: RC.bad, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: const TextStyle(color: RC.bad, height: 1.5))),
        ]),
      );
}

String money(BuildContext context, int dirhams) => Fmt.money(dirhams, context.lang);

void toast(BuildContext context, String msg) => ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(msg)));

/// Runs an API call and shows its error as a snackbar. Returns null on failure.
Future<T?> guarded<T>(BuildContext context, Future<T> Function() fn) async {
  try {
    return await fn();
  } on ApiException catch (e) {
    if (context.mounted) toast(context, e.display);
    return null;
  }
}
