import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'shimmer.dart';

// Shared building blocks. Type scale: 44 hero, 24 page title, 16 heading,
// 14 value/body, 12 label. Weights: 400 text, 600 emphasis, 700 titles.
// One corner radius for surfaces (12) and one for small controls (8).

/// Equal-width digits, so prices line up in columns.
const tabularDigits = [FontFeature.tabularFigures()];

/// The one card surface. [bar] draws the 4px edge that marks direction, result
/// or a warning.
class AppCard extends StatelessWidget {
  final Widget child;
  final Color? bar;
  final Color? color;
  final EdgeInsets? padding;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.bar,
    this.color,
    this.padding,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: color ?? c.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
            color: color == null ? c.border : (bar ?? c.border).withValues(alpha: 0.35)),
      ),
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          onTap: onTap,
          // Stack, not IntrinsicHeight: intrinsic sizing mis-measures wrapped
          // text and clips the card at large font sizes.
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Padding(
                padding: padding ??
                    EdgeInsets.fromLTRB(bar == null ? 16 : 18, 14, 16, 14),
                child: child,
              ),
              if (bar != null)
                Positioned(
                  left: 0, top: 0, bottom: 0, width: 4,
                  child: ColoredBox(color: bar!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Coloured LONG or SHORT, then quiet details: 'SHORT  Algo 3 · 6h ago'.
class SideLabel extends StatelessWidget {
  final bool isLong;
  final String details;

  const SideLabel({super.key, required this.isLong, required this.details});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: 6,
      children: [
        Text(isLong ? 'LONG' : 'SHORT',
            style: TextStyle(
                color: isLong ? c.long : c.short,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
        Text(details, style: TextStyle(color: c.t2, fontSize: 12)),
      ],
    );
  }
}

/// One trade in a list: name and side on the left, what it is doing on the
/// right, then the price levels and one line of context.
class TradeCard extends StatelessWidget {
  final String title;
  final SideLabel side;
  final (String headline, String caption, Color color) status;
  final Color bar;
  final List<(String label, String value, Color? color)> levels;
  final String footer;
  final VoidCallback? onTap;

  const TradeCard({
    super.key,
    required this.title,
    required this.side,
    required this.status,
    required this.bar,
    this.levels = const [],
    this.footer = '',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (headline, caption, color) = status;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        bar: bar,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Wrap: at large font sizes the status drops under the name.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 6,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            color: c.t1, fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    side,
                  ],
                ),
                Column(
                  crossAxisAlignment:
                      largeText ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                  children: [
                    Text(headline,
                        style: TextStyle(
                          color: color,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          fontFeatures: tabularDigits,
                        )),
                    if (caption.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(caption, style: TextStyle(color: c.t2, fontSize: 12)),
                    ],
                  ],
                ),
              ],
            ),
            if (levels.isNotEmpty) ...[
              const SizedBox(height: 12),
              StatRow(levels),
            ],
            if (footer.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(footer, style: TextStyle(color: c.t2, fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Page title with an optional line under it and an optional action.
class PageTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const PageTitle(this.title, {super.key, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(title,
                    style: TextStyle(
                        color: c.t1, fontSize: 24, fontWeight: FontWeight.w700)),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: TextStyle(color: c.t2, fontSize: 14)),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Heading inside a page or card, with an optional quiet note on the right that
/// drops underneath when the two do not fit on one line.
class SectionTitle extends StatelessWidget {
  final String title;
  final String? note;

  const SectionTitle(this.title, {super.key, this.note});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 2,
        children: [
          Semantics(
            header: true,
            child: Text(title,
                style: TextStyle(
                    color: c.t1, fontSize: 16, fontWeight: FontWeight.w600)),
          ),
          if (note != null)
            Text(note!, style: TextStyle(color: c.t2, fontSize: 12)),
        ],
      ),
    );
  }
}

/// Heading with a paragraph, for the pages that are only text.
class TextSection extends StatelessWidget {
  final String title;
  final String body;

  const TextSection(this.title, this.body, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(title),
            const SizedBox(height: 4),
            Text(body,
                style: TextStyle(
                    color: context.colors.t2, fontSize: 14, height: 1.5)),
          ],
        ),
      );
}

/// Label-over-value columns that share the width evenly. When the text is large
/// or the phone is narrow a column drops to the next line, so a price is never
/// broken in the middle.
class StatRow extends StatelessWidget {
  final List<(String label, String value, Color? color)> stats;
  final Color? labelColor;
  final double valueSize;

  const StatRow(this.stats, {super.key, this.labelColor, this.valueSize = 14});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const gap = 8.0;
    return LayoutBuilder(builder: (context, box) {
      final width =
          ((box.maxWidth - gap * (stats.length - 1)) / stats.length).floorToDouble();
      return Wrap(
        spacing: gap,
        runSpacing: 10,
        children: [
          for (final (i, (label, value, color)) in stats.indexed)
            ConstrainedBox(
              // Nothing lines up after the last column, so it only takes what
              // it needs. That leaves room for three long prices next to it.
              constraints:
                  BoxConstraints(minWidth: i == stats.length - 1 ? 0 : width),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label,
                      style: TextStyle(color: labelColor ?? c.t2, fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(value,
                      style: TextStyle(
                        color: color ?? c.t1,
                        fontSize: valueSize,
                        fontWeight: FontWeight.w600,
                        fontFeatures: tabularDigits,
                      )),
                ],
              ),
            ),
        ],
      );
    });
  }
}

/// Numbers in right-aligned columns under their headers. When space is short the
/// note under a name wraps first; only then does the table scroll sideways, so a
/// number is never broken over two lines.
class ResultTable extends StatelessWidget {
  final List<String> headers;
  final List<(String name, String note, List<String> cells)> rows;

  const ResultTable({super.key, required this.headers, required this.rows});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final small = TextStyle(color: c.t2, fontSize: 12);
    const bold = TextStyle(
        fontSize: 14, fontWeight: FontWeight.w600, fontFeatures: tabularDigits);
    // Room for the longest one-line name, like 'Trend short' or 'May 2026'.
    final nameWidth = MediaQuery.textScalerOf(context).scale(70);
    return LayoutBuilder(builder: (context, box) {
      final gap = box.maxWidth < 280 ? 6.0 : 12.0;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth),
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            columnWidths: {
              0: MaxColumnWidth(FixedColumnWidth(nameWidth), const FlexColumnWidth()),
            },
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            border: TableBorder(horizontalInside: BorderSide(color: c.border)),
            children: [
              TableRow(children: [
                for (final (i, h) in headers.indexed)
                  Padding(
                    padding: EdgeInsets.only(left: i == 0 ? 0 : gap, bottom: 6),
                    child: Text(h,
                        textAlign: i == 0 ? TextAlign.left : TextAlign.right,
                        style: small),
                  ),
              ]),
              for (final (name, note, cells) in rows)
                TableRow(children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: bold.copyWith(color: c.t1)),
                        if (note.isNotEmpty) ...[
                          const SizedBox(height: 1),
                          Text(note, style: small),
                        ],
                      ],
                    ),
                  ),
                  for (final (i, value) in cells.indexed)
                    Padding(
                      padding: EdgeInsets.fromLTRB(gap, 9, 0, 9),
                      child: Text(value,
                          textAlign: TextAlign.right,
                          // Read on its own, a cell needs its column name.
                          semanticsLabel: '${headers[i + 1]} $value',
                          style: bold.copyWith(color: c.forResult(value))),
                    ),
                ]),
            ],
          ),
        ),
      );
    });
  }
}

/// One bar divided in proportion, like won against lost.
class SplitBar extends StatelessWidget {
  final List<(int share, Color color)> parts;

  const SplitBar(this.parts, {super.key});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 8,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (share, color) in parts)
                if (share > 0)
                  Expanded(flex: share, child: ColoredBox(color: color)),
            ],
          ),
        ),
      );
}

/// Rows in one card with a hairline between them, under an optional heading.
class RowsCard extends StatelessWidget {
  final String? title;
  final String? note;
  final List<Widget> rows;

  const RowsCard({super.key, this.title, this.note, required this.rows});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            SectionTitle(title!, note: note),
            const SizedBox(height: 4),
          ],
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) const Divider(),
            Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: row),
          ],
        ],
      ),
    );
  }
}

/// Name and result on one line, a quieter line of details under each.
class ResultRow extends StatelessWidget {
  final String title;
  final String value;
  final String detail;
  final String valueDetail;

  const ResultRow({
    super.key,
    required this.title,
    required this.value,
    required this.detail,
    this.valueDetail = '',
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final small = TextStyle(
        color: c.t2, fontSize: 12, height: 1.45, fontFeatures: tabularDigits);
    // Wrap: in large text the right side drops under the left one.
    Widget line(Widget left, Widget right) => Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [left, right],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line(
          Text(title,
              style: TextStyle(
                  color: c.t1, fontSize: 14, fontWeight: FontWeight.w600)),
          Text(value,
              style: TextStyle(
                color: c.forResult(value),
                fontSize: 14,
                fontWeight: FontWeight.w600,
                fontFeatures: tabularDigits,
              )),
        ),
        const SizedBox(height: 2),
        line(Text(detail, style: small), Text(valueDetail, style: small)),
      ],
    );
  }
}

/// Filter or preset choice. ChoiceChip brings the 48dp touch target and tells
/// screen readers what is selected.
class FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const FilterPill(
      {super.key, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      );
}

/// A feed page: the header scrolls away, the filters stay at the top, and the
/// list is built lazily. [itemCount] is null while the first load runs.
class FilteredFeed extends StatelessWidget {
  final RefreshCallback onRefresh;
  final List<Widget> header;
  final List<List<FilterPill>> filterRows;
  final int? itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final Widget empty;

  const FilteredFeed({
    super.key,
    required this.onRefresh,
    required this.header,
    required this.filterRows,
    required this.itemCount,
    required this.itemBuilder,
    required this.empty,
  });

  @override
  Widget build(BuildContext context) {
    const side = EdgeInsets.symmetric(horizontal: 20);
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            sliver: SliverList.list(children: header),
          ),
          PinnedHeaderSliver(
            child: ColoredBox(
              color: context.colors.bg,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final row in filterRows)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                      child: Row(spacing: 8, children: row),
                    ),
                ],
              ),
            ),
          ),
          if (itemCount == 0)
            SliverFillRemaining(hasScrollBody: false, child: empty)
          else
            SliverPadding(
              padding: side,
              sliver: SliverList.builder(
                itemCount: itemCount ?? 6,
                itemBuilder: itemCount == null
                    ? (_, _) => const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: ShimmerBox(height: 130),
                        )
                    : itemBuilder,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }
}

/// The tall gradient result card on Home and Analytics.
class PerformanceHero extends StatelessWidget {
  final String title;
  final String period;
  final String headline;
  final String caption;
  final int wins;
  final int losses;

  /// Two more numbers after won and lost.
  final List<(String label, String value)> extra;

  const PerformanceHero({
    super.key,
    required this.title,
    required this.period,
    required this.headline,
    required this.caption,
    required this.wins,
    required this.losses,
    required this.extra,
  });

  static const _won = Color(0xFF86EFAC);
  static const _lost = Color(0xFFFCA5A5);
  static const _soft = Color(0xFFDBEAFE);

  @override
  Widget build(BuildContext context) {
    final closed = wins + losses;
    final winRate = closed == 0 ? 0.0 : wins / closed;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF172554), Color(0xFF1E3A8A), Color(0xFF1E40AF)],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 2,
            children: [
              Text(title,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              Text(period, style: const TextStyle(color: _soft, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 14),
          // Shrinks instead of breaking a number over two lines.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              closed == 0 ? '-' : headline,
              style: TextStyle(
                color: closed == 0
                    ? Colors.white
                    : switch (headline[0]) {
                        '+' => _won,
                        '-' => _lost,
                        _ => Colors.white,
                      },
                fontSize: 44,
                height: 1.1,
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(caption, style: const TextStyle(color: _soft, fontSize: 12, height: 1.4)),
          const SizedBox(height: 16),
          Text(closed == 0 ? 'No closed trades yet' : '${(winRate * 100).round()}% win rate',
              style: const TextStyle(
                  color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: winRate,
                minHeight: 6,
                color: Colors.white,
                backgroundColor: const Color(0x26FFFFFF),
              ),
            ),
          ),
          const SizedBox(height: 14),
          StatRow(
            [
              ('Won', '$wins', _won),
              ('Lost', '$losses', _lost),
              for (final (label, value) in extra) (label, value, Colors.white),
            ],
            labelColor: _soft,
            valueSize: 18,
          ),
        ],
      ),
    );
  }
}
