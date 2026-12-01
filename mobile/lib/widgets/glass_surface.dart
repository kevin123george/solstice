import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atmosphere.dart';
import '../models/session_models.dart';
import '../state/solstice_controller.dart';

/// Sculptural Liquid Glass surface with top-lit specular edge refraction
/// instead of flat uniform outlines.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? fillColor;
  final Color? tintColor;
  final double blurSigma;
  final double specularStrength;

  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.padding,
    this.fillColor,
    this.tintColor,
    this.blurSigma = 24,
    this.specularStrength = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final tint = tintColor ?? Colors.white;
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: CustomPaint(
          foregroundPainter: _SpecularRimPainter(
            borderRadius: borderRadius,
            highlightColor: tint,
            strength: specularStrength,
          ),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  (fillColor ?? Colors.white.withValues(alpha: 0.085)),
                  (fillColor ?? Colors.black.withValues(alpha: 0.20)).withValues(alpha: 0.28),
                ],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _SpecularRimPainter extends CustomPainter {
  final BorderRadius borderRadius;
  final Color highlightColor;
  final double strength;

  _SpecularRimPainter({
    required this.borderRadius,
    required this.highlightColor,
    required this.strength,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect).deflate(0.5);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.32, 0.72, 1.0],
        colors: [
          Colors.white.withValues(alpha: (0.28 * strength).clamp(0.0, 1.0)),
          highlightColor.withValues(alpha: (0.11 * strength).clamp(0.0, 1.0)),
          Colors.white.withValues(alpha: (0.03 * strength).clamp(0.0, 1.0)),
          highlightColor.withValues(alpha: (0.14 * strength).clamp(0.0, 1.0)),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _SpecularRimPainter old) {
    return old.borderRadius != borderRadius ||
        old.highlightColor != highlightColor ||
        old.strength != strength;
  }
}

/// Editorial serif style helper for poetic titles & headings.
TextStyle solsticeSerifStyle({
  double fontSize = 18,
  FontWeight fontWeight = FontWeight.w400,
  Color color = Colors.white,
  double letterSpacing = 0.2,
  FontStyle fontStyle = FontStyle.normal,
}) {
  return TextStyle(
    fontFamily: 'serif',
    fontFamilyFallback: const ['Georgia', 'Times New Roman'],
    fontSize: fontSize,
    fontWeight: fontWeight,
    fontStyle: fontStyle,
    color: color,
    letterSpacing: letterSpacing,
  );
}

Future<void> showAtmospherePickerSheet(
  BuildContext context,
  SolsticeController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final current = controller.atmosphere;
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: GlassSurface(
                borderRadius: BorderRadius.circular(30),
                fillColor: current.baseTop.withValues(alpha: 0.88),
                tintColor: current.accent,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Atmospheres',
                      style: solsticeSerifStyle(fontSize: 22, letterSpacing: 0.4),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Curated visual sanctuaries paired with evolving harmonic chords',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.52),
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...Atmosphere.all.map((atm) {
                      final selected = controller.atmosphereId == atm.id;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: GestureDetector(
                          onTap: () {
                            controller.selectAtmosphere(atm.id);
                            Navigator.of(ctx).pop();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                            decoration: BoxDecoration(
                              gradient: selected
                                  ? LinearGradient(
                                      colors: [
                                        atm.accent.withValues(alpha: 0.22),
                                        atm.secondaryAccent.withValues(alpha: 0.08),
                                      ],
                                    )
                                  : null,
                              color: selected ? null : Colors.white.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: selected
                                    ? atm.accent.withValues(alpha: 0.55)
                                    : Colors.white.withValues(alpha: 0.07),
                                width: 0.9,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      center: const Alignment(-0.3, -0.3),
                                      colors: [
                                        Colors.white.withValues(alpha: 0.9),
                                        atm.accent,
                                        atm.secondaryAccent,
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: atm.accent.withValues(alpha: selected ? 0.55 : 0.22),
                                        blurRadius: 12,
                                      ),
                                    ],
                                  ),
                                  child: Icon(atm.icon, size: 16, color: Colors.black.withValues(alpha: 0.82)),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        atm.name,
                                        style: solsticeSerifStyle(fontSize: 16),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        atm.tagline,
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.52),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (selected)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: atm.accent,
                                      shape: BoxShape.circle,
                                      boxShadow: [BoxShadow(color: atm.accent, blurRadius: 8)],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showParkThoughtSheet(
  BuildContext context,
  SolsticeController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _MobileParkNoteSheet(controller: controller),
  );
}

class _MobileParkNoteSheet extends StatefulWidget {
  final SolsticeController controller;
  const _MobileParkNoteSheet({required this.controller});

  @override
  State<_MobileParkNoteSheet> createState() => _MobileParkNoteSheetState();
}

class _MobileParkNoteSheetState extends State<_MobileParkNoteSheet> {
  final TextEditingController _textCtrl = TextEditingController();
  ThoughtTag _selectedTag = ThoughtTag.note;
  bool _showAll = false;
  String? _copiedId;

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  IconData _tagIcon(ThoughtTag tag) => switch (tag) {
        ThoughtTag.note => CupertinoIcons.doc_text,
        ThoughtTag.idea => CupertinoIcons.lightbulb,
        ThoughtTag.task => CupertinoIcons.checkmark_circle,
        ThoughtTag.later => CupertinoIcons.clock,
      };

  String _relativeTime(DateTime createdAt) {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inSeconds < 45) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${createdAt.month}/${createdAt.day}';
  }

  void _submit() {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    widget.controller.addParkedThought(text, tag: _selectedTag);
    _textCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final atm = controller.atmosphere;
          final notes = _showAll
              ? controller.parkedThoughts
              : controller.unresolvedThoughts;
          final openCount = controller.unresolvedThoughts.length;
          final hasResolved = controller.parkedThoughts.any((t) => t.isResolved);

          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: GlassSurface(
                borderRadius: BorderRadius.circular(30),
                fillColor: atm.baseTop.withValues(alpha: 0.92),
                tintColor: atm.accent,
                blurSigma: 32,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: atm.accent.withValues(alpha: 0.16),
                          ),
                          child: Icon(
                            CupertinoIcons.tray_arrow_down_fill,
                            color: atm.accent,
                            size: 15,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Park a Note',
                              style: solsticeSerifStyle(fontSize: 20),
                            ),
                            Text(
                              openCount == 0
                                  ? 'Clear your head without leaving flow'
                                  : '$openCount ${openCount == 1 ? 'note' : 'notes'} waiting for your break',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.46),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                            child: Text(
                              'Done',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.86),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Composer with Tag Pills
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.065),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: atm.accent.withValues(alpha: 0.48),
                          width: 0.9,
                        ),
                      ),
                      child: Column(
                        children: [
                          TextField(
                            controller: _textCtrl,
                            autofocus: true,
                            style: const TextStyle(color: Colors.white, fontSize: 14.5),
                            decoration: InputDecoration(
                              hintText: 'Set a thought aside for your break…',
                              hintStyle: TextStyle(
                                color: Colors.white.withValues(alpha: 0.38),
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.only(bottom: 8),
                            ),
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: ThoughtTag.values.map((tag) {
                                      final active = _selectedTag == tag;
                                      return Padding(
                                        padding: const EdgeInsets.only(right: 6),
                                        child: GestureDetector(
                                          onTap: () => setState(() => _selectedTag = tag),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 4.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: active
                                                  ? atm.accent.withValues(alpha: 0.22)
                                                  : Colors.white.withValues(alpha: 0.045),
                                              borderRadius: BorderRadius.circular(99),
                                              border: Border.all(
                                                color: active
                                                    ? atm.accent.withValues(alpha: 0.55)
                                                    : Colors.white.withValues(alpha: 0.08),
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  _tagIcon(tag),
                                                  size: 11,
                                                  color: active
                                                      ? atm.accent
                                                      : Colors.white.withValues(alpha: 0.45),
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  tag.title,
                                                  style: TextStyle(
                                                    color: active
                                                        ? Colors.white
                                                        : Colors.white.withValues(alpha: 0.52),
                                                    fontSize: 11,
                                                    fontWeight: active
                                                        ? FontWeight.w600
                                                        : FontWeight.w400,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: _submit,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [Colors.white, atm.accent],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                  ),
                                  child: Icon(
                                    CupertinoIcons.arrow_up,
                                    color: Colors.black.withValues(alpha: 0.85),
                                    size: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    if (controller.parkedThoughts.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => setState(() => _showAll = false),
                            child: Text(
                              'Open ($openCount)',
                              style: TextStyle(
                                color: !_showAll
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.44),
                                fontSize: 12,
                                fontWeight: !_showAll ? FontWeight.w600 : FontWeight.w400,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          GestureDetector(
                            onTap: () => setState(() => _showAll = true),
                            child: Text(
                              'All (${controller.parkedThoughts.length})',
                              style: TextStyle(
                                color: _showAll
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.44),
                                fontSize: 12,
                                fontWeight: _showAll ? FontWeight.w600 : FontWeight.w400,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (hasResolved)
                            GestureDetector(
                              onTap: controller.clearResolvedThoughts,
                              child: Text(
                                'Clear checked',
                                style: TextStyle(
                                  color: atm.accent,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (notes.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Center(
                            child: Text(
                              'All parked notes checked off.',
                              style: solsticeSerifStyle(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.44),
                              ),
                            ),
                          ),
                        )
                      else
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 230),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: notes.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 7),
                            itemBuilder: (_, idx) {
                              final t = notes[idx];
                              final isCopied = _copiedId == t.id;
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.06),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    GestureDetector(
                                      onTap: () => controller.toggleThoughtResolved(t.id),
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 1),
                                        child: Icon(
                                          t.isResolved
                                              ? CupertinoIcons.checkmark_circle_fill
                                              : CupertinoIcons.circle,
                                          color: t.isResolved
                                              ? atm.accent
                                              : Colors.white.withValues(alpha: 0.42),
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            t.text,
                                            style: TextStyle(
                                              color: t.isResolved
                                                  ? Colors.white.withValues(alpha: 0.36)
                                                  : Colors.white.withValues(alpha: 0.92),
                                              decoration: t.isResolved
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: atm.accent.withValues(
                                                    alpha: t.isResolved ? 0.06 : 0.13,
                                                  ),
                                                  borderRadius: BorderRadius.circular(99),
                                                ),
                                                child: Text(
                                                  t.tag.title,
                                                  style: TextStyle(
                                                    color: t.isResolved
                                                        ? Colors.white.withValues(alpha: 0.30)
                                                        : atm.accent.withValues(alpha: 0.88),
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                _relativeTime(t.createdAt),
                                                style: TextStyle(
                                                  color: Colors.white.withValues(alpha: 0.36),
                                                  fontSize: 10,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!t.isResolved) ...[
                                      const SizedBox(width: 6),
                                      GestureDetector(
                                        onTap: () {
                                          controller.promoteThoughtToIntention(t);
                                          Navigator.of(context).pop();
                                        },
                                        child: Container(
                                          width: 26,
                                          height: 26,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: atm.secondaryAccent.withValues(alpha: 0.15),
                                          ),
                                          child: Icon(
                                            CupertinoIcons.sparkles,
                                            color: atm.secondaryAccent,
                                            size: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () {
                                        Clipboard.setData(ClipboardData(text: t.text));
                                        HapticFeedback.selectionClick();
                                        setState(() => _copiedId = t.id);
                                        Future.delayed(const Duration(seconds: 1), () {
                                          if (mounted && _copiedId == t.id) {
                                            setState(() => _copiedId = null);
                                          }
                                        });
                                      },
                                      child: Container(
                                        width: 26,
                                        height: 26,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white.withValues(alpha: 0.06),
                                        ),
                                        child: Icon(
                                          isCopied
                                              ? CupertinoIcons.checkmark
                                              : CupertinoIcons.doc_on_doc,
                                          color: isCopied
                                              ? atm.accent
                                              : Colors.white.withValues(alpha: 0.55),
                                          size: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () => controller.deleteParkedThought(t.id),
                                      child: Container(
                                        width: 26,
                                        height: 26,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white.withValues(alpha: 0.05),
                                        ),
                                        child: Icon(
                                          CupertinoIcons.xmark,
                                          color: Colors.white.withValues(alpha: 0.36),
                                          size: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

Future<void> showMobileSettingsSheet(
  BuildContext context,
  SolsticeController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      return _MobileSettingsSheet(controller: controller);
    },
  );
}

class _MobileSettingsSheet extends StatefulWidget {
  final SolsticeController controller;
  const _MobileSettingsSheet({required this.controller});

  @override
  State<_MobileSettingsSheet> createState() => _MobileSettingsSheetState();
}

class _MobileSettingsSheetState extends State<_MobileSettingsSheet> {
  late final TextEditingController _cityController;

  @override
  void initState() {
    super.initState();
    _cityController = TextEditingController(text: widget.controller.weatherCityOverride);
  }

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: AnimatedBuilder(
        animation: controller,
        builder: (_, _) {
          final atm = controller.atmosphere;
          final resolvedCount =
              controller.parkedThoughts.where((t) => t.isResolved).length;
          final volPct = (controller.masterVolume * 100).round();
          final snap = controller.weatherSnapshot;

          return GlassSurface(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            tintColor: atm.accent,
            fillColor: const Color(0xFF0A0D16).withValues(alpha: 0.88),
            blurSigma: 34,
            child: SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.84,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.24),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Text(
                            'Studio Preferences',
                            style: solsticeSerifStyle(
                              fontSize: 22,
                              color: Colors.white.withValues(alpha: 0.94),
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.09),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.14),
                                ),
                              ),
                              child: Text(
                                'Done',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Ambient Clock & Opt-In Live Weather
                      _SettingsSectionLabel(title: 'AMBIENT CLOCK & WEATHER'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.09),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SettingsSwitchRow(
                              icon: CupertinoIcons.clock,
                              label: 'Subtle Clock',
                              value: controller.showAmbientClock,
                              accent: atm.accent,
                              onChanged: controller.setShowAmbientClock,
                            ),
                            Divider(
                              color: Colors.white.withValues(alpha: 0.07),
                              height: 14,
                            ),
                            _SettingsSwitchRow(
                              icon: CupertinoIcons.cloud_sun,
                              label: 'Live Weather',
                              subtitle: controller.weatherEnabled
                                  ? (controller.isLoadingWeather
                                      ? 'Locating…'
                                      : controller.weatherError ??
                                          (snap != null
                                              ? '${snap.cityName} · ${snap.conditionLabel} · ${snap.formattedTemperature(useFahrenheit: controller.weatherUseFahrenheit)}'
                                              : 'Ready'))
                                  : 'Off · Zero network requests',
                              value: controller.weatherEnabled,
                              accent: atm.accent,
                              onChanged: controller.setWeatherEnabled,
                            ),
                            if (controller.weatherEnabled) ...[
                              Divider(
                                color: Colors.white.withValues(alpha: 0.07),
                                height: 14,
                              ),
                              _SettingsSwitchRow(
                                icon: CupertinoIcons.sparkles,
                                label: 'Sync Atmosphere to Weather',
                                value: controller.syncAtmosphereToWeather,
                                accent: atm.accent,
                                onChanged: controller.setSyncAtmosphereToWeather,
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.06),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Colors.white.withValues(alpha: 0.1),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            CupertinoIcons.location,
                                            size: 13,
                                            color: atm.accent.withValues(alpha: 0.85),
                                          ),
                                          const SizedBox(width: 7),
                                          Expanded(
                                            child: TextField(
                                              controller: _cityController,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 13,
                                              ),
                                              decoration: InputDecoration(
                                                hintText: 'City (blank = auto)',
                                                hintStyle: TextStyle(
                                                  color: Colors.white.withValues(alpha: 0.36),
                                                  fontSize: 12.5,
                                                ),
                                                border: InputBorder.none,
                                                isDense: true,
                                                contentPadding: const EdgeInsets.symmetric(
                                                  vertical: 8,
                                                ),
                                              ),
                                              onSubmitted: controller.setWeatherCityOverride,
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () => controller
                                                .setWeatherCityOverride(_cityController.text),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: atm.accent.withValues(alpha: 0.18),
                                                borderRadius: BorderRadius.circular(99),
                                              ),
                                              child: Text(
                                                _cityController.text.trim().isEmpty
                                                    ? 'Auto'
                                                    : 'Set',
                                                style: TextStyle(
                                                  color: atm.accent,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => controller.setWeatherUseFahrenheit(
                                      !controller.weatherUseFahrenheit,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.07),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Colors.white.withValues(alpha: 0.1),
                                        ),
                                      ),
                                      child: Text(
                                        controller.weatherUseFahrenheit ? '°F' : '°C',
                                        style: TextStyle(
                                          color: atm.accent,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Sound & Synthesis section
                      _SettingsSectionLabel(title: 'ACOUSTICS'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.09),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  CupertinoIcons.speaker_2_fill,
                                  size: 15,
                                  color: atm.accent,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Master Volume',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '$volPct%',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.56),
                                    fontSize: 12.5,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: atm.accent,
                                inactiveTrackColor:
                                    Colors.white.withValues(alpha: 0.12),
                                thumbColor: Colors.white,
                                overlayColor:
                                    atm.accent.withValues(alpha: 0.18),
                                trackHeight: 3,
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 7,
                                ),
                              ),
                              child: Slider(
                                value: controller.masterVolume,
                                min: 0.0,
                                max: 1.0,
                                onChanged: controller.setMasterVolume,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Divider(
                              color: Colors.white.withValues(alpha: 0.07),
                              height: 16,
                            ),
                            _SettingsSwitchRow(
                              icon: CupertinoIcons.pause_circle,
                              label: 'Pause Sound With Timer',
                              value: controller.pauseSoundWithTimer,
                              accent: atm.accent,
                              onChanged: controller.setPauseSoundWithTimer,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _SettingsActionButton(
                                    icon: CupertinoIcons.bell_fill,
                                    label: 'Test Chime',
                                    accent: atm.accent,
                                    onTap: controller.previewChime,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _SettingsActionButton(
                                    icon: CupertinoIcons.arrow_counterclockwise,
                                    label: 'Reset Mix',
                                    accent: atm.accent,
                                    onTap: controller.resetMixToAtmosphere,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Session & Data section
                      _SettingsSectionLabel(title: 'STUDIO DATA'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.09),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _SettingsActionButton(
                                icon: CupertinoIcons.checkmark_circle,
                                label: resolvedCount > 0
                                    ? 'Clear Done ($resolvedCount)'
                                    : 'Clear Done',
                                accent: atm.accent,
                                enabled: resolvedCount > 0,
                                onTap: controller.clearResolvedThoughts,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _SettingsActionButton(
                                icon: CupertinoIcons.trash,
                                label: 'Clear History',
                                accent: const Color(0xFFFF8577),
                                enabled: controller.sessions.isNotEmpty,
                                onTap: controller.clearHistory,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const AtelierAstraMark(size: 20),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Solstice 2.0 — by Atelier Astra',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Calm things, carefully made.',
                                  style: TextStyle(
                                    fontFamily: 'Georgia',
                                    fontStyle: FontStyle.italic,
                                    color: Colors.white.withValues(alpha: 0.42),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SettingsSwitchRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final bool value;
  final Color accent;
  final ValueChanged<bool> onChanged;

  const _SettingsSwitchRow({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: accent),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.90),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        ),
        Transform.scale(
          scale: 0.82,
          alignment: Alignment.centerRight,
          child: CupertinoSwitch(
            value: value,
            activeTrackColor: accent,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _SettingsSectionLabel extends StatelessWidget {
  final String title;
  const _SettingsSectionLabel({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.44),
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.5,
      ),
    );
  }
}

class _SettingsActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final bool enabled;
  final VoidCallback onTap;

  const _SettingsActionButton({
    required this.icon,
    required this.label,
    required this.accent,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final opacity = enabled ? 1.0 : 0.38;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: opacity,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.065),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AtelierAstraMark extends StatelessWidget {
  final double size;

  const AtelierAstraMark({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * (96.0 / 512.0)),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 0.6,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * (96.0 / 512.0)),
        child: CustomPaint(painter: _AtelierAstraMarkPainter()),
      ),
    );
  }
}

class _AtelierAstraMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFF070B12));
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.7, 1.1),
          radius: 0.95,
          colors: [
            Color(0x4DFFB45E),
            Color(0x2E4F5688),
            Color(0x00070B12),
          ],
          stops: [0.0, 0.6, 1.0],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.7, -0.9),
          radius: 0.8,
          colors: [Color(0x243FF2FF), Color(0x003FF2FF)],
        ).createShader(rect),
    );

    final s = size.width / 512.0;
    canvas.save();
    canvas.scale(s, s);
    canvas.translate(-32, -18);
    canvas.scale(1.06, 1.06);

    final aPath = Path()
      ..moveTo(108, 392)
      ..lineTo(196, 124)
      ..lineTo(284, 392);
    canvas.drawPath(
      aPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xFFC4F4FF)
        ..strokeWidth = 58
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final star = Path()
      ..moveTo(196, 254)
      ..quadraticBezierTo(204.8, 285.2, 236, 294)
      ..quadraticBezierTo(204.8, 302.8, 196, 334)
      ..quadraticBezierTo(187.2, 302.8, 156, 294)
      ..quadraticBezierTo(187.2, 285.2, 196, 254)
      ..close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFFFB45E));

    final cyanPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFF3FF2FF)
      ..strokeWidth = 47.6
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(const Offset(374, 338), 54, cyanPaint);
    canvas.drawLine(const Offset(428, 266), const Offset(428, 392), cyanPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
