import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/colors.dart';
import '../theme/text_styles.dart';

// ===========================================================================
// Khdoum hub UI kit — the building blocks of the hub panel preview:
// page frame, two-tone titles, stat tiles, pill buttons, section cards,
// labelled pill fields, dialogs, option rows and toasts.
// ===========================================================================

/// Breakpoints taken from the preview.
class KBreakpoints {
  KBreakpoints._();
  static const double phone = 620;
  static const double tablet = 980;
  static const double wide = 1180;
}

/// Adds [gap] between [children].
List<Widget> spaced(List<Widget> children, double gap, {Axis axis = Axis.vertical}) {
  final out = <Widget>[];
  for (var i = 0; i < children.length; i++) {
    if (i > 0) {
      out.add(axis == Axis.vertical ? SizedBox(height: gap) : SizedBox(width: gap));
    }
    out.add(children[i]);
  }
  return out;
}

// ---------------------------------------------------------------------------
// Icons from bundled assets
// ---------------------------------------------------------------------------

/// A single-colour asset icon (SVG or PNG) tinted to [color].
class BrandIcon extends StatelessWidget {
  const BrandIcon(this.asset, {super.key, this.size = 20, this.color});

  final String asset;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (asset.toLowerCase().endsWith('.svg')) {
      return SvgPicture.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        colorFilter: color == null ? null : ColorFilter.mode(color!, BlendMode.srcIn),
      );
    }
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: color,
      colorBlendMode: color == null ? null : BlendMode.srcIn,
      filterQuality: FilterQuality.medium,
    );
  }
}

/// Re-colours the provided red tracker SVGs (#DF2429 + white) to a brand
/// colour while keeping their white detail white.
ColorFilter brandRecolor(Color target) {
  const source = Color(0xffDF2429);
  final r0 = source.r;
  final g0 = source.g;
  List<double> row(double t) {
    final p = (t - g0) / (r0 - g0);
    return [p, 1 - p, 0, 0, 0];
  }

  return ColorFilter.matrix(<double>[...row(target.r), ...row(target.g), ...row(target.b), 0, 0, 0, 1, 0]);
}

/// Shelf glyph from the preview (no shelf icon ships with the assets).
class ShelfGlyph extends StatelessWidget {
  const ShelfGlyph({super.key, this.size = 20, this.color = kDeepNavy});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _ShelfGlyphPainter(color));
  }
}

class _ShelfGlyphPainter extends CustomPainter {
  _ShelfGlyphPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2 * s
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(4 * s, 3 * s), Offset(4 * s, 21 * s), paint);
    canvas.drawLine(Offset(20 * s, 3 * s), Offset(20 * s, 21 * s), paint);
    for (final y in [8.0, 14.0, 20.0]) {
      canvas.drawLine(Offset(4 * s, y * s), Offset(20 * s, y * s), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ShelfGlyphPainter oldDelegate) => oldDelegate.color != color;
}

// ---------------------------------------------------------------------------
// Page frame
// ---------------------------------------------------------------------------

/// Cream scrolling page, max 1480 wide, with the preview's gutters.
class KhdoumPage extends StatelessWidget {
  const KhdoumPage({super.key, required this.children, this.controller, this.maxWidth = 1480, this.gap = 24, this.onRefresh});

  final List<Widget> children;
  final ScrollController? controller;
  final double maxWidth;
  final double gap;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kWarmCream,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = math.max(16.0, constraints.maxWidth * 0.025);
            final scroll = SingleChildScrollView(
              controller: controller,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(side, 24, side, 40),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced(children, gap)),
                ),
              ),
            );
            if (onRefresh == null) return scroll;
            return RefreshIndicator(color: kSacredOrange, onRefresh: onRefresh!, child: scroll);
          },
        ),
      ),
    );
  }
}

/// "SHIPMENTS MAP" style two-tone uppercase title with a muted subtitle.
class PageTitle extends StatelessWidget {
  const PageTitle({super.key, required this.title, this.accent, this.subtitle});

  final String title;
  final String? accent;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final size = width < KBreakpoints.phone
        ? 40.0
        : width < KBreakpoints.tablet
        ? 48.0
        : 58.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: title.toUpperCase()),
              if (accent != null)
                TextSpan(
                  text: ' ${accent!.toUpperCase()}',
                  style: const TextStyle(color: kSacredOrange),
                ),
            ],
          ),
          style: AppTextStyles.heading(fontSize: size),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(subtitle!, style: AppTextStyles.body(fontSize: 16, color: kMuted)),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Buttons
// ---------------------------------------------------------------------------

enum KButtonTone { orange, navy, white, danger }

/// Pill button from the preview. [icon] receives the foreground colour.
class KButton extends StatelessWidget {
  const KButton({
    super.key,
    required this.label,
    required this.onTap,
    this.tone = KButtonTone.orange,
    this.icon,
    this.trailing,
    this.isLoading = false,
    this.small = false,
    this.expand = false,
    this.tooltip,
  });

  final String label;
  final VoidCallback? onTap;
  final KButtonTone tone;
  final Widget Function(Color color)? icon;
  final Widget? trailing;
  final bool isLoading;
  final bool small;
  final bool expand;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !isLoading;
    late final Color bg;
    late final Color fg;
    BorderSide side = BorderSide.none;
    switch (tone) {
      case KButtonTone.orange:
        bg = kSacredOrange;
        fg = kDeepNavy;
      case KButtonTone.navy:
        bg = kDeepNavy;
        fg = kCream;
      case KButtonTone.white:
        bg = Colors.white;
        fg = kDeepNavy;
        side = const BorderSide(color: kRowLine, width: 2);
      case KButtonTone.danger:
        bg = Colors.transparent;
        fg = kDanger;
        side = const BorderSide(color: kSignalOrange, width: 2);
    }

    final height = small ? 40.0 : 50.0;
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
        else if (icon != null)
          SizedBox(width: 20, height: 20, child: Center(child: icon!(fg))),
        if (isLoading || icon != null) const SizedBox(width: 10),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.strong(fontSize: small ? 16 : 18, color: fg),
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 10), trailing!],
      ],
    );

    final button = Opacity(
      opacity: enabled || isLoading ? 1 : 0.45,
      child: Material(
        color: bg,
        shape: StadiumBorder(side: side),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: small ? 18 : 26),
              child: content,
            ),
          ),
        ),
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// Small orange count badge used on the Filters button.
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: kSacredOrange, borderRadius: BorderRadius.circular(11)),
      child: Text('$count', style: AppTextStyles.strong(fontSize: 14)),
    );
  }
}

/// Navy square back button.
class BackSquareButton extends StatelessWidget {
  const BackSquareButton({super.key, required this.onTap, this.tooltip = 'Back'});

  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: kDeepNavy,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: const SizedBox(width: 48, height: 48, child: Icon(Icons.chevron_left_rounded, color: kCream, size: 28)),
        ),
      ),
    );
  }
}

/// White square map control (zoom in / out).
class MapControlButton extends StatelessWidget {
  const MapControlButton({super.key, required this.icon, required this.onTap, required this.tooltip});

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        elevation: 3,
        shadowColor: kDeepNavy.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(width: 44, height: 44, child: Icon(icon, color: kDeepNavy, size: 22)),
        ),
      ),
    );
  }
}

/// Pickup / drop-off legend chip.
class MapLegend extends StatelessWidget {
  const MapLegend({super.key, this.flat = false});

  final bool flat;

  @override
  Widget build(BuildContext context) {
    Widget dot(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(label, style: AppTextStyles.strong(fontSize: 15)),
      ],
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: flat ? kField : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: flat
            ? null
            : [BoxShadow(color: kDeepNavy.withValues(alpha: 0.12), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [dot(kSignalOrange, 'Pickup'), const SizedBox(width: 16), dot(kDeepNavy, 'Drop-off')],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Stat tiles
// ---------------------------------------------------------------------------

enum TileTone { orange, navy, sand }

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.tone,
    required this.icon,
    required this.value,
    required this.label,
    this.onTap,
    this.selected = false,
  });

  final TileTone tone;
  final Widget Function(Color color) icon;
  final String value;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < KBreakpoints.phone;
    late final Color bg;
    late final Color fg;
    late final Color iconBg;
    late final Color iconFg;
    late final Color ring;
    switch (tone) {
      case TileTone.orange:
        bg = kSacredOrange;
        fg = kDeepNavy;
        iconBg = kDeepNavy;
        iconFg = Colors.white;
        ring = kDeepNavy;
      case TileTone.navy:
        bg = kDeepNavy;
        fg = kCream;
        iconBg = Colors.white;
        iconFg = kSignalOrange;
        ring = kSacredOrange;
      case TileTone.sand:
        bg = kSand;
        fg = kDeepNavy;
        iconBg = kDeepNavy;
        iconFg = Colors.white;
        ring = kDeepNavy;
    }

    final tile = Container(
      height: compact ? 96 : 112,
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: compact ? 28 : 32,
            height: compact ? 28 : 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(9)),
            child: SizedBox(width: 18, height: 18, child: icon(iconFg)),
          ),
          const Spacer(),
          Text(
            value,
            style: AppTextStyles.heading(
              fontSize: compact ? 22 : 28,
              color: fg,
            ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          const SizedBox(height: 3),
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.eyebrow(fontSize: compact ? 9.5 : 11, color: fg),
          ),
        ],
      ),
    );

    // A transparent ring keeps sizes equal whether or not a tile is selected.
    final framed = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: selected ? ring : Colors.transparent, width: 3),
      ),
      child: tile,
    );

    if (onTap == null) return framed;
    return Semantics(
      button: true,
      selected: selected,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(onTap: onTap, child: framed),
      ),
    );
  }
}

/// Three tiles: equal columns on phones, 220px tiles otherwise.
class StatTileRow extends StatelessWidget {
  const StatTileRow({super.key, required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < KBreakpoints.phone;
    if (compact) {
      return Row(
        children: spaced(tiles.map((t) => Expanded(child: t)).toList(), 8, axis: Axis.horizontal),
      );
    }
    return Row(
      children: spaced(tiles.map((t) => SizedBox(width: 226, child: t)).toList(), 18, axis: Axis.horizontal),
    );
  }
}

// ---------------------------------------------------------------------------
// Section cards
// ---------------------------------------------------------------------------

enum CardTone { orange, white, navy }

class CardPalette {
  const CardPalette._({
    required this.background,
    required this.foreground,
    required this.iconBackground,
    required this.iconForeground,
    required this.fieldFill,
    required this.fieldText,
    required this.fieldBorder,
    required this.focusBorder,
    required this.chipFill,
    required this.chipText,
    required this.divider,
    required this.muted,
  });

  final Color background;
  final Color foreground;
  final Color iconBackground;
  final Color iconForeground;
  final Color fieldFill;
  final Color fieldText;
  final Color fieldBorder;
  final Color focusBorder;
  final Color chipFill;
  final Color chipText;
  final Color divider;
  final Color muted;

  static CardPalette of(CardTone tone) {
    switch (tone) {
      case CardTone.orange:
        return CardPalette._(
          background: kSacredOrange,
          foreground: Colors.white,
          iconBackground: kDeepNavy,
          iconForeground: Colors.white,
          fieldFill: kPeach,
          fieldText: Colors.white,
          fieldBorder: kPeach,
          focusBorder: Colors.white,
          chipFill: Colors.white,
          chipText: kDeepNavy,
          divider: Colors.white.withValues(alpha: 0.22),
          muted: Colors.white.withValues(alpha: 0.8),
        );
      case CardTone.white:
        return CardPalette._(
          background: Colors.white,
          foreground: kDeepNavy,
          iconBackground: kSacredOrange,
          iconForeground: Colors.white,
          fieldFill: kField,
          fieldText: kDeepNavy,
          fieldBorder: kFieldBorder,
          focusBorder: kDeepNavy,
          chipFill: kSand,
          chipText: kDeepNavy,
          divider: kFieldBorder,
          muted: kMuted,
        );
      case CardTone.navy:
        return const CardPalette._(
          background: kDeepNavy,
          foreground: kCream,
          iconBackground: Colors.white,
          iconForeground: kSignalOrange,
          fieldFill: kNavy2,
          fieldText: kCream,
          fieldBorder: kNavy3,
          focusBorder: kSacredOrange,
          chipFill: kNavy3,
          chipText: kCream,
          divider: kNavy3,
          muted: kMutedOnNavy,
        );
    }
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.tone,
    required this.title,
    required this.icon,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final CardTone tone;
  final String title;
  final String? subtitle;
  final Widget Function(Color color) icon;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = CardPalette.of(tone);
    final compact = MediaQuery.sizeOf(context).width < KBreakpoints.phone;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 18 : 26, vertical: compact ? 20 : 24),
      decoration: BoxDecoration(color: p.background, borderRadius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: p.iconBackground, borderRadius: BorderRadius.circular(12)),
                child: SizedBox(width: 22, height: 22, child: icon(p.iconForeground)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title.toUpperCase(), style: AppTextStyles.heading(fontSize: 26, color: p.foreground)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(subtitle!.toUpperCase(), style: AppTextStyles.eyebrow(fontSize: 11, color: p.muted)),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

/// Label / value rows inside a section card ("Courier name ...... Adeel").
class KeyValueList extends StatelessWidget {
  const KeyValueList({super.key, required this.tone, required this.rows});

  final CardTone tone;
  final List<(String label, String value, bool muted)> rows;

  @override
  Widget build(BuildContext context) {
    final p = CardPalette.of(tone);
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              border: i == rows.length - 1 ? null : Border(bottom: BorderSide(color: p.divider)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rows[i].$1, style: AppTextStyles.body(fontSize: 17, color: p.foreground)),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    rows[i].$2,
                    textAlign: TextAlign.right,
                    style: AppTextStyles.label(
                      fontSize: 17,
                      fontWeight: rows[i].$3 ? FontWeight.w500 : FontWeight.w600,
                    ).copyWith(color: rows[i].$3 ? p.muted : p.foreground, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Fields
// ---------------------------------------------------------------------------

/// Uppercase field label.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.color = kDeepNavy});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(), style: AppTextStyles.eyebrow(color: color));
  }
}

/// Labelled pill input that adapts to the card it sits on.
///
/// Pass [controller] for an editable field or [value] for a read-only one.
class KField extends StatelessWidget {
  const KField({
    super.key,
    required this.label,
    this.tone = CardTone.white,
    this.controller,
    this.value,
    this.hint,
    this.trailing,
    this.maxLines = 1,
    this.enabled = true,
    this.keyboardType,
  });

  final String label;
  final CardTone tone;
  final TextEditingController? controller;
  final String? value;
  final String? hint;
  final Widget? trailing;
  final int maxLines;
  final bool enabled;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final p = CardPalette.of(tone);
    final radius = BorderRadius.circular(maxLines > 1 ? 22 : 999);
    final textStyle = AppTextStyles.body(fontSize: 17, color: p.fieldText);

    Widget field;
    if (controller != null) {
      OutlineInputBorder border(Color c) => OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: c, width: 1.5),
      );
      field = TextField(
        controller: controller,
        enabled: enabled,
        maxLines: maxLines,
        minLines: maxLines > 1 ? 3 : 1,
        keyboardType: keyboardType,
        cursorColor: p.fieldText,
        style: textStyle,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: textStyle.copyWith(color: p.muted),
          filled: true,
          fillColor: p.fieldFill,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          enabledBorder: border(p.fieldBorder),
          disabledBorder: border(p.fieldBorder),
          focusedBorder: border(p.focusBorder),
          border: border(p.fieldBorder),
          suffixIcon: trailing == null ? null : Padding(padding: const EdgeInsets.only(right: 6), child: trailing),
          suffixIconConstraints: const BoxConstraints(minHeight: 38),
        ),
      );
    } else {
      final shown = (value == null || value!.trim().isEmpty) ? '—' : value!;
      field = Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: EdgeInsets.fromLTRB(20, 6, trailing == null ? 20 : 6, 6),
        decoration: BoxDecoration(
          color: p.fieldFill,
          borderRadius: radius,
          border: Border.all(color: p.fieldBorder, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: SelectableText(shown, style: textStyle),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FieldLabel(label, color: p.foreground),
        const SizedBox(height: 7),
        field,
      ],
    );
  }
}

/// The small "MAP" chip that sits inside a field.
class FieldChip extends StatelessWidget {
  const FieldChip({super.key, required this.label, required this.tone, required this.onTap});

  final String label;
  final CardTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = CardPalette.of(tone);
    return Material(
      color: p.chipFill,
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          child: Text(label.toUpperCase(), style: AppTextStyles.eyebrow(fontSize: 12, color: p.chipText)),
        ),
      ),
    );
  }
}

/// Two-column grid of fields that collapses to one column on phones.
class FieldGrid extends StatelessWidget {
  const FieldGrid({super.key, required this.children, this.columns = 2});

  /// Pass `null` in place of a widget to make the previous one span the row.
  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < KBreakpoints.phone;
    if (compact) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced(children, 14));
    }
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      final slice = children.sublist(i, math.min(i + columns, children.length));
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: spaced(
            [
              for (final c in slice) Expanded(child: c),
              for (var k = slice.length; k < columns; k++) const Expanded(child: SizedBox()),
            ],
            18,
            axis: Axis.horizontal,
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: spaced(rows, 14));
  }
}

// ---------------------------------------------------------------------------
// Pills, chips, avatars
// ---------------------------------------------------------------------------

/// Navy status pill with an orange dot.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(color: kDeepNavy, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(color: kSacredOrange, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              label.toUpperCase(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.label(fontSize: 15, fontWeight: FontWeight.w700).copyWith(color: kCream, letterSpacing: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

enum TagTone { orange, navy, white, peach }

/// Small uppercase tag ("ACTIVE", "ONWARD COURIER ASSIGN").
class KTag extends StatelessWidget {
  const KTag(this.label, {super.key, this.tone = TagTone.orange});

  final String label;
  final TagTone tone;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (tone) {
      TagTone.orange => (kSacredOrange, kDeepNavy),
      TagTone.navy => (kDeepNavy, kCream),
      TagTone.white => (Colors.white, kDeepNavy),
      TagTone.peach => (kPeach, kDanger),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label.toUpperCase(), style: AppTextStyles.eyebrow(fontSize: 12, color: fg)),
    );
  }
}

/// Orange circle with an initial (or any child).
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({super.key, this.text, this.child, this.size = 34});

  final String? text;
  final Widget? child;
  final double size;

  @override
  Widget build(BuildContext context) {
    final letter = (text ?? '').trim();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: kSacredOrange, shape: BoxShape.circle),
      child:
          child ??
          Text(
            letter.isEmpty ? '?' : letter.characters.first.toUpperCase(),
            style: AppTextStyles.heading(fontSize: size * 0.42, color: Colors.white),
          ),
    );
  }
}

// ---------------------------------------------------------------------------
// Segmented control and yes / no switch
// ---------------------------------------------------------------------------

class KSegmented<T> extends StatelessWidget {
  const KSegmented({super.key, required this.options, required this.value, required this.onChanged});

  final List<(T value, String label)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: kSand, borderRadius: BorderRadius.circular(999)),
      child: Wrap(
        spacing: 2,
        runSpacing: 2,
        children: [
          for (final option in options)
            _SegmentButton(label: option.$2, selected: option.$1 == value, onTap: () => onChanged(option.$1)),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? kDeepNavy : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
            child: Text(
              label,
              style: AppTextStyles.label(
                fontSize: 16,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ).copyWith(color: selected ? kCream : kDeepNavy),
            ),
          ),
        ),
      ),
    );
  }
}

/// Navy "Yes / No" switch from the preview.
class YesNoSwitch extends StatelessWidget {
  const YesNoSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(String label, bool selected, bool target) => Material(
      color: selected ? kSacredOrange : Colors.transparent,
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: () => onChanged(target),
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Text(label, style: AppTextStyles.eyebrow(fontSize: 14, color: selected ? kDeepNavy : kMutedOnNavy)),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: kDeepNavy, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [option('Yes', value, true), const SizedBox(width: 2), option('No', !value, false)],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dialogs and option rows
// ---------------------------------------------------------------------------

const Color kDialogBarrier = Color(0x9917222B);

/// White rounded dialog with an orange icon square, uppercase title, scrolling
/// body and an optional footer — the preview's modal.
class BrandDialog extends StatelessWidget {
  const BrandDialog({
    super.key,
    required this.title,
    required this.icon,
    required this.body,
    this.subtitle,
    this.header,
    this.footer,
    this.maxWidth = 540,
    this.iconBackground = kSacredOrange,
    this.iconForeground = Colors.white,
  });

  final String title;
  final String? subtitle;
  final Widget Function(Color color) icon;
  final Widget body;

  /// Optional content shown above [body] that stays in place while the body scrolls.
  final Widget? header;
  final Widget? footer;
  final double maxWidth;
  final Color iconBackground;
  final Color iconForeground;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: size.height * 0.9),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          elevation: 24,
          shadowColor: kDeepNavy.withValues(alpha: 0.35),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 16, 16),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: iconBackground, borderRadius: BorderRadius.circular(12)),
                      child: SizedBox(width: 22, height: 22, child: icon(iconForeground)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title.toUpperCase(), style: AppTextStyles.heading(fontSize: 28)),
                          if (subtitle != null && subtitle!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(subtitle!.toUpperCase(), style: AppTextStyles.eyebrow(fontSize: 12, color: kMuted)),
                          ],
                        ],
                      ),
                    ),
                    Tooltip(
                      message: 'Close',
                      child: Material(
                        color: kField,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(context).pop(),
                          child: const SizedBox(width: 42, height: 42, child: Icon(Icons.close_rounded, color: kDeepNavy)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (header != null) Padding(padding: const EdgeInsets.fromLTRB(24, 4, 24, 10), child: header),
              Flexible(
                child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 4, 24, 18), child: body),
              ),
              if (footer != null) ...[
                const Divider(height: 1, thickness: 1, color: Color(0xffEEE8DC)),
                Padding(padding: const EdgeInsets.fromLTRB(24, 16, 24, 22), child: footer),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Radio-style row used in the courier / status pickers.
class OptionRow extends StatelessWidget {
  const OptionRow({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.leading,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: selected ? kField : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? kDeepNavy : const Color(0xffECE6DA), width: 2),
        ),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 14)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTextStyles.strong(fontSize: 19)),
                      if (subtitle != null && subtitle!.isNotEmpty)
                        Text(subtitle!, style: AppTextStyles.body(fontSize: 14, color: kMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: selected ? kSignalOrange : const Color(0xff9AA0A6), width: 2),
                  ),
                  child: selected
                      ? Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(color: kSignalOrange, shape: BoxShape.circle),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded search box used inside dialogs.
class DialogSearchField extends StatelessWidget {
  const DialogSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(999)),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: kMuted, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              onChanged: onChanged,
              cursorColor: kDeepNavy,
              style: AppTextStyles.body(fontSize: 17, color: kDeepNavy),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: AppTextStyles.hint(fontSize: 17),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Toast
// ---------------------------------------------------------------------------

/// Navy pill toast with a green check (replaces "success" dialogs).
void showBrandToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        duration: const Duration(milliseconds: 2600),
        content: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            decoration: BoxDecoration(
              color: kDeepNavy,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [BoxShadow(color: kDeepNavy.withValues(alpha: 0.3), blurRadius: 30, offset: const Offset(0, 10))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: kSuccess, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 16),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(message, style: AppTextStyles.strong(fontSize: 17, color: kCream)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
}
