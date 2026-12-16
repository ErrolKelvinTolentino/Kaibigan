import 'dart:math' as math;

import 'package:flutter/material.dart';

/// An asset image that decodes at the size it is shown and fades in over a
/// soft colour block, so cards never flash blank while art loads.
class CozyAssetImage extends StatelessWidget {
  const CozyAssetImage(
    this.assetPath, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholderColor,
    this.errorBuilder,
  });

  final String assetPath;
  final double? width;
  final double? height;
  final BoxFit fit;

  /// Shown until the first frame decodes. Defaults to a faint surface tint.
  final Color? placeholderColor;
  final ImageErrorWidgetBuilder? errorBuilder;

  /// Largest decode width. The bundled art is at most 768 px, so asking for
  /// more would only upscale in memory.
  static const int maxDecodeWidth = 1024;

  /// Decode width in physical pixels for a box of [width] × [height].
  ///
  /// Uses the longer side so `BoxFit.cover` on square art stays sharp in
  /// tall boxes too. Returns null when the box has no finite size.
  static int? decodeWidthFor({
    double? width,
    double? height,
    required double devicePixelRatio,
  }) {
    final sides = [width, height]
        .whereType<double>()
        .where((side) => side.isFinite && side > 0);
    if (sides.isEmpty) return null;
    final logical = sides.reduce(math.max);
    return math.min((logical * devicePixelRatio).ceil(), maxDecodeWidth);
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = placeholderColor ??
        Theme.of(context).colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.5,
            );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final boxWidth = (width?.isFinite ?? false)
            ? width
            : (constraints.hasBoundedWidth ? constraints.maxWidth : null);
        final boxHeight = (height?.isFinite ?? false)
            ? height
            : (constraints.hasBoundedHeight ? constraints.maxHeight : null);
        return Image.asset(
          assetPath,
          width: width,
          height: height,
          fit: fit,
          filterQuality: FilterQuality.medium,
          isAntiAlias: true,
          cacheWidth: decodeWidthFor(
            width: boxWidth,
            height: boxHeight,
            devicePixelRatio: dpr,
          ),
          errorBuilder: errorBuilder,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
            if (wasSynchronouslyLoaded) return child;
            return Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(child: ColoredBox(color: placeholder)),
                AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  child: child,
                ),
              ],
            );
          },
        );
      },
    );
  }
}
