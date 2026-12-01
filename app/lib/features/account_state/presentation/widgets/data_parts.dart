import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

// The pieces every data tab is built from: summary tiles on top, then cards holding tables.

class GridColumn {
  final String title;
  final int flex; // share of the width; ignored when width is set
  final double? width;
  final bool numeric; // right-aligned, tabular figures

  const GridColumn(
    this.title, {
    this.flex = 1,
    this.width,
    this.numeric = false,
  });
}

class GridRow {
  final List<String> cells;
  final Color? tint; // e.g. the building being upgraded
  final VoidCallback? onTap;

  const GridRow(this.cells, {this.tint, this.onTap});
}

// Header and row widgets of a table; shared by the eager and the lazy table
class _GridLook {
  static const rowHeight = 32.0;

  final BuildContext context;
  final List<GridColumn> columns;

  const _GridLook(this.context, this.columns);

  ThemeData get _theme => Theme.of(context);

  Widget header() {
    final scheme = _theme.colorScheme;
    return Container(
      height: rowHeight,
      padding: const EdgeInsets.symmetric(horizontal: Gap.m),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: _cells(
        columns.map((c) => c.title).toList(),
        _theme.textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget row(int index, GridRow row) {
    final scheme = _theme.colorScheme;
    final onTap = row.onTap;
    final box = Container(
      height: rowHeight,
      padding: const EdgeInsets.symmetric(horizontal: Gap.m),
      color:
          row.tint ??
          (index.isOdd
              ? scheme.surfaceContainerHigh.withValues(alpha: 0.5)
              : null),
      child: _cells(row.cells, _theme.textTheme.bodyMedium),
    );
    return onTap == null ? box : InkWell(onTap: onTap, child: box);
  }

  Widget empty(String text) => Padding(
    padding: const EdgeInsets.all(Gap.m),
    child: Text(
      text,
      style: _theme.textTheme.bodySmall?.copyWith(
        color: _theme.colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _cells(List<String> cells, TextStyle? style) => Row(
    children: [
      for (var c = 0; c < columns.length; c++)
        _cell(columns[c], c < cells.length ? cells[c] : '', style),
    ],
  );

  Widget _cell(GridColumn column, String text, TextStyle? style) {
    final child = Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: column.numeric ? TextAlign.end : TextAlign.start,
      style: column.numeric
          ? style?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])
          : style,
    );
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.xs),
      child: child,
    );
    final width = column.width;
    return width != null
        ? SizedBox(width: width, child: padded)
        : Expanded(flex: column.flex, child: padded);
  }
}

// A table: header row, striped rows, numbers on the right. Builds every row: for short tables.
class GridTable extends StatelessWidget {
  final List<GridColumn> columns;
  final List<GridRow> rows;
  final String empty;

  const GridTable({
    super.key,
    required this.columns,
    required this.rows,
    this.empty = 'Không có.',
  });

  @override
  Widget build(BuildContext context) {
    final look = _GridLook(context, columns);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        look.header(),
        if (rows.isEmpty) look.empty(empty),
        for (var i = 0; i < rows.length; i++) look.row(i, rows[i]),
      ],
    );
  }
}

// A card that fills the height it is given, its rows built only when scrolled to: for long tables
// (the bag has hundreds of rows; building them all at once stalled the page)
class LazyGridCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final List<GridColumn> columns;
  final List<GridRow> rows;
  final String empty;

  const LazyGridCard({
    super.key,
    required this.title,
    required this.columns,
    required this.rows,
    this.trailing,
    this.empty = 'Không có.',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final look = _GridLook(context, columns);
    final trailing = this.trailing;
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.tile),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Gap.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: Gap.s),
            look.header(),
            Expanded(
              child: rows.isEmpty
                  ? Align(
                      alignment: Alignment.topLeft,
                      child: look.empty(empty),
                    )
                  : ListView.builder(
                      itemExtent: _GridLook.rowHeight,
                      itemCount: rows.length,
                      itemBuilder: (context, i) => look.row(i, rows[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// A titled card; `trailing` sits at the right of the title (a count, a filter)
class DataCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  const DataCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trailing = this.trailing;
    // Material, not a coloured box: switches inside need it for their ink
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.tile),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Gap.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: Gap.s),
            child,
          ],
        ),
      ),
    );
  }
}

class StatTile {
  final String label;
  final String value;
  final IconData icon;
  final bool warn;

  const StatTile(this.label, this.value, this.icon, {this.warn = false});
}

// A row of small number tiles at the top of a tab
class StatStrip extends StatelessWidget {
  static const _tileWidth = 170.0;

  final List<StatTile> tiles;

  const StatStrip(this.tiles, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Wrap(
      spacing: Gap.s,
      runSpacing: Gap.s,
      children: [
        for (final tile in tiles)
          Container(
            width: _tileWidth,
            padding: const EdgeInsets.symmetric(
              horizontal: Gap.m,
              vertical: Gap.s,
            ),
            decoration: BoxDecoration(
              color: tile.warn
                  ? scheme.errorContainer
                  : scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(Radii.tile),
            ),
            child: Row(
              children: [
                Icon(
                  tile.icon,
                  size: 18,
                  color: tile.warn ? scheme.onErrorContainer : scheme.primary,
                ),
                const SizedBox(width: Gap.s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tile.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        tile.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// A tab's body: tiles, then cards; two columns of cards when the area is wide enough
class DataPage extends StatelessWidget {
  static const _twoColumnsFrom = 1000.0;

  final List<StatTile> tiles;
  final List<Widget> cards; // in two columns when wide
  final List<Widget> wideCards; // always full width, after the others

  const DataPage({
    super.key,
    this.tiles = const [],
    this.cards = const [],
    this.wideCards = const [],
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final inner = box.maxWidth - 2 * Gap.l;
        final two = box.maxWidth >= _twoColumnsFrom && cards.length > 1;
        final half = (inner - Gap.l) / 2;
        return ListView(
          padding: const EdgeInsets.all(Gap.l),
          children: [
            if (tiles.isNotEmpty) ...[
              StatStrip(tiles),
              const SizedBox(height: Gap.l),
            ],
            if (two)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: half, child: _column(cards, 0)),
                  const SizedBox(width: Gap.l),
                  SizedBox(width: half, child: _column(cards, 1)),
                ],
              )
            else
              _column(cards, null),
            for (final card in wideCards) ...[
              const SizedBox(height: Gap.l),
              card,
            ],
          ],
        );
      },
    );
  }

  // Cards 0, 2, 4… on the left, 1, 3, 5… on the right
  static Widget _column(List<Widget> cards, int? side) {
    final mine = [
      for (var i = 0; i < cards.length; i++)
        if (side == null || i % 2 == side) cards[i],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < mine.length; i++) ...[
          if (i > 0) const SizedBox(height: Gap.l),
          mine[i],
        ],
      ],
    );
  }
}

// One line of muted text: an empty state or a note
class DataHint extends StatelessWidget {
  final String text;

  const DataHint(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

// What a tab shows before its packets arrive
class WaitingForData extends StatelessWidget {
  final String text;

  const WaitingForData(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Center(child: DataHint(text));
}

// A small drop-down: a 30 px field, its list opens right under it with 30 px rows
class CompactDropdown<T> extends StatelessWidget {
  static const _height = 30.0;

  final T value;
  final double width;
  final List<(T, String)> entries;
  final ValueChanged<T> onChanged;

  const CompactDropdown({
    super.key,
    required this.value,
    required this.entries,
    required this.onChanged,
    this.width = 170,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall;
    final shown = entries.where((e) => e.$1 == value).firstOrNull?.$2 ?? '';
    return PopupMenuButton<T>(
      position: PopupMenuPosition.under,
      constraints: BoxConstraints(minWidth: width, maxWidth: width + 80),
      padding: EdgeInsets.zero,
      tooltip: '',
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final (id, label) in entries)
          PopupMenuItem<T>(
            value: id,
            height: _height,
            child: Text(label, style: style, overflow: TextOverflow.ellipsis),
          ),
      ],
      child: Container(
        width: width,
        height: _height,
        padding: const EdgeInsets.only(left: Gap.s, right: Gap.xs),
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.outline),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(shown, style: style, overflow: TextOverflow.ellipsis),
            ),
            const Icon(Icons.arrow_drop_down_rounded, size: 20),
          ],
        ),
      ),
    );
  }
}
