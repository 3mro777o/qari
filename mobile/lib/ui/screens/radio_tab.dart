import 'package:material_ui/material_ui.dart';

import '../../core/norm.dart';
import '../../core/player.dart';
import '../themes.dart';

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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search live Quran radio stations...',
                prefixIcon: const Icon(Icons.radio_rounded),
                suffixIcon: _search.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _search.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              itemCount: stations.length,
              itemBuilder: (_, i) {
                final st = stations[i];
                final active = ctrl.currentRadio?.id == st.id;
                final fav = ctrl.store.favRadios.contains(st.id);
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: active ? p.surfaceAlt : p.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: active ? p.live : p.border),
                  ),
                  child: ListTile(
                    leading: Icon(
                      active ? Icons.graphic_eq_rounded : Icons.radio_rounded,
                      color: active ? p.live : p.accent2,
                    ),
                    title: Text(
                      st.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: active ? p.live : p.text,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    trailing: IconButton(
                      icon: Icon(
                        fav ? Icons.star_rounded : Icons.star_border_rounded,
                        color: fav ? p.favorite : p.muted,
                      ),
                      onPressed: () => ctrl.toggleFavoriteRadio(st.id),
                    ),
                    onTap: () => ctrl.playRadio(st),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
