import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/norm.dart';
import '../../core/player.dart';
import '../themes.dart';
import '../widgets/design_system.dart';

class RadioTab extends StatefulWidget {
  final QariAppController ctrl;
  final QariPalette palette;

  const RadioTab({super.key, required this.ctrl, required this.palette});

  @override
  State<RadioTab> createState() => _RadioTabState();
}

class _RadioTabState extends State<RadioTab> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final p = widget.palette;
    final all = ctrl.catalog?.radios ?? const [];
    final stations = all.where((s) => Norm.match(s.search, _search.text)).toList();

    return SafeArea(
      child: Column(
        children: [
          QariPageHeader(
            title: 'Radio',
            subtitle: '${stations.length} live streams',
            palette: p,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: QariSearchField(
              controller: _search,
              hintText: 'Search live Quran radio stations...',
              icon: Icons.radio_rounded,
              onChanged: () => setState(() {}),
            ),
          ),
          Expanded(
            child: stations.isEmpty
                ? QariEmptyState(
                    icon: Icons.radio_rounded,
                    title: 'No matching stations',
                    message: 'Try another keyword or clear the filter.',
                    palette: p,
                    actionLabel: _search.text.isNotEmpty ? 'Clear search' : null,
                    onAction: _search.text.isNotEmpty
                        ? () {
                            _search.clear();
                            setState(() {});
                          }
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 116),
                    itemCount: stations.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      thickness: 0.7,
                      indent: 68,
                      endIndent: 16,
                      color: p.borderSubtle,
                    ),
                    itemBuilder: (_, i) {
                      final st = stations[i];
                      final active = ctrl.currentRadio?.id == st.id;
                      final fav = ctrl.store.favRadios.contains(st.id);

                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        tileColor: active ? p.live.withValues(alpha: 0.12) : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: active
                                ? p.live.withValues(alpha: 0.2)
                                : p.surfaceAlt,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active
                                  ? p.live.withValues(alpha: 0.5)
                                  : p.borderSubtle,
                            ),
                          ),
                          child: Icon(
                            active ? Icons.graphic_eq_rounded : Icons.radio_rounded,
                            color: active ? p.live : p.accent2,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          st.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: active ? p.live : p.text,
                            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                            fontSize: 14.5,
                          ),
                        ),
                        subtitle: active
                            ? Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: QariTag(
                                    label: 'Playing live',
                                    color: p.live,
                                  ),
                                ),
                              )
                            : null,
                        trailing: IconButton(
                          icon: Icon(
                            fav ? Icons.star_rounded : Icons.star_border_rounded,
                            color: fav ? p.favorite : p.muted,
                            size: 22,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            ctrl.toggleFavoriteRadio(st.id);
                          },
                        ),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          ctrl.playRadio(st);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
