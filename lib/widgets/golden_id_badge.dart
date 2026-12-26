import 'package:flutter/material.dart';

import 'tag_glow.dart';

/// Premium golden ID chip: the supplied golden wings + crown artwork
/// (black background removed, centre plate blanked) with the user's
/// real ID overlaid on the plate — golden "ID" label and rainbow
/// digits, one colour per digit. The number is dynamic database
/// text, never a sample.
class GoldenIdBadge extends StatelessWidget {
  final String id;
  final double scale;
  const GoldenIdBadge({super.key, required this.id, this.scale = 1});

  static const asset = 'assets/id/golden-id-chip.webp';

  static const _rainbow = [
    Color(0xFFFF2D2D),
    Color(0xFFFF7A00),
    Color(0xFFFFC400),
    Color(0xFF35D435),
    Color(0xFF00B7FF),
    Color(0xFF7C4DFF),
    Color(0xFFFF2D95),
    Color(0xFF00E5C0),
  ];

  @override
  Widget build(BuildContext context) {
    final digits = id.trim().isEmpty ? '—' : id.trim();
    // Wider chip for longer IDs so digits stay big and readable.
    final width = (104.0 + digits.length * 9.0).clamp(132.0, 184.0) * scale;
    final artHeight = width * 572 / 1200;
    final layoutHeight = 44.0 * scale;
    // Plate centre sits at 54% of the artwork height; line it up
    // with the layout centre so crown/wings overflow evenly.
    final artTop = layoutHeight / 2 - artHeight * 0.54;
    final fontSize = 15.5 * scale;
    return TagGlow(
      seed: 31,
      child: Semantics(
        label: 'ID $digits',
        child: SizedBox(
          width: width,
          height: layoutHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                top: artTop,
                width: width,
                height: artHeight,
                child: Image.asset(
                  asset,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                ),
              ),
              Positioned.fill(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'ID',
                          style: TextStyle(
                            fontFamily: 'Baloo2',
                            fontSize: fontSize,
                            fontWeight: FontWeight.w800,
                            fontStyle: FontStyle.italic,
                            color: const Color(0xFFFFD54F),
                            shadows: const [
                              Shadow(
                                color: Color(0xFF5C3800),
                                offset: Offset(0, 1.2),
                              ),
                              Shadow(color: Color(0xFFFFB300), blurRadius: 5),
                            ],
                          ),
                        ),
                        SizedBox(width: 5 * scale),
                        for (var i = 0; i < digits.length; i++)
                          Text(
                            digits[i],
                            style: TextStyle(
                              fontFamily: 'Baloo2',
                              fontSize: fontSize + 1.5 * scale,
                              fontWeight: FontWeight.w800,
                              color: _rainbow[i % _rainbow.length],
                              shadows: const [
                                Shadow(
                                  color: Color(0xFF3A2400),
                                  offset: Offset(0, 1.2),
                                ),
                                Shadow(color: Color(0xFFFFD54F), blurRadius: 4),
                              ],
                            ),
                          ),
                      ],
                    ),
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

/// Exact supplied royal red/gold ID badge plate (ID emblem + copy
/// icon in the artwork) with the real dynamic ID in gold overlaid
/// where the sample number was.
class RoyalIdBadge extends StatelessWidget {
  final String id;
  final double? width;
  const RoyalIdBadge({super.key, required this.id, this.width});
  static const asset = 'assets/id/id-badge-plate.webp';
  @override
  Widget build(BuildContext context) {
    final digits = id.trim().isEmpty ? '—' : id.trim();
    return LayoutBuilder(
      builder: (context, c) {
        // Clean layout: the plate keeps its designed proportions
        // and never stretches across the whole column (Me header
        // photo 24 Dec: badge covered DP and details line).
        final w =
            width ??
            (c.maxWidth.isFinite ? c.maxWidth.clamp(0.0, 204.0) : 204.0);
        final h = w * 209 / 855;
        return TagGlow(
          seed: 37,
          child: Semantics(
            label: 'ID $digits',
            child: SizedBox(
              width: w,
              height: h,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      asset,
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                  Positioned(
                    left: w * 0.30,
                    width: w * 0.36,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: ShaderMask(
                          shaderCallback: (r) => const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFFFFE9A8),
                              Color(0xFFF5B921),
                              Color(0xFFB96A00),
                            ],
                          ).createShader(r),
                          child: Text(
                            digits,
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'Baloo2',
                              fontSize: h * 0.44,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              shadows: const [
                                Shadow(
                                  color: Color(0xFF4A1500),
                                  offset: Offset(0, 1.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Plain ID for normal users, golden chip for golden users.
/// Profile screens show the golden chip for every user directly.
class IdBadge extends StatelessWidget {
  final String id;
  final bool golden;
  final double scale;
  final Color plainColor;
  const IdBadge({
    super.key,
    required this.id,
    this.golden = false,
    this.scale = 1,
    this.plainColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    if (golden && id.trim().isNotEmpty) {
      return GoldenIdBadge(id: id, scale: scale);
    }
    return TagGlow(
      seed: 41,
      child: Text(
        'ID $id',
        style: TextStyle(
          fontSize: 12 * scale,
          fontWeight: FontWeight.w700,
          color: plainColor,
        ),
      ),
    );
  }
}
