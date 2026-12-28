import 'package:masjid_core/constant/export_theme_files.dart';

/// A small page of the mushaf in its gold frame, with the pages recited on it.
/// It stands wherever something was recited, in both apps, and nowhere else.
/// The text beside it says the same, so it is not read aloud.
class PageMark extends StatelessWidget {
  const PageMark({super.key, required this.from, required this.to});

  /// The pages are unknown when a surah or verses were recited.
  const PageMark.unnumbered({super.key}) : from = null, to = null;

  /// From the server's label, where the pages only come as «4 – 5».
  factory PageMark.ofLabel(String label, {Key? key}) {
    final ends = [
      for (final n in RegExp(r'\d+').allMatches(label)) int.parse(n[0]!),
    ];
    return ends.isEmpty
        ? PageMark.unnumbered(key: key)
        : PageMark(key: key, from: ends.first, to: ends.last);
  }

  final int? from;
  final int? to;

  static const _size = Size(44, 56);

  @override
  Widget build(BuildContext context) {
    final from = this.from;
    final to = this.to;
    final style = AppTextStyle.labelLg(
      context,
      context.colors.accentStrong,
      14,
    ).copyWith(height: 1.15);
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: _size,
        child: CustomPaint(
          painter: _Frame(
            page: context.colors.accentSurface,
            line: context.colors.accent,
          ),
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: from == null
                  ? Icon(
                      Icons.menu_book_rounded,
                      size: AppIconSize.sm,
                      color: context.colors.accentStrong,
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$from', style: style),
                        if (to != null && to != from) ...[
                          Container(
                            width: 10,
                            height: 1,
                            margin: const EdgeInsets.symmetric(vertical: 1),
                            color: context.colors.accent,
                          ),
                          Text('$to', style: style),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two lines around the text, as every page of the mushaf has.
class _Frame extends CustomPainter {
  const _Frame({required this.page, required this.line});

  final Color page;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.75),
      const Radius.circular(AppRadius.xs + 1),
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = line;
    canvas
      ..drawRRect(outer, Paint()..color = page)
      ..drawRRect(outer, stroke..strokeWidth = 1.5)
      ..drawRRect(outer.deflate(3), stroke..strokeWidth = 0.75);
  }

  @override
  bool shouldRepaint(_Frame old) => old.page != page || old.line != line;
}
