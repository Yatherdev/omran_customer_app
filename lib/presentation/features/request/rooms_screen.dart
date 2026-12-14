import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../../core/error_log.dart';

/// Bundle section → the room categories the customer can pick from.
const bundleRooms = {
  'فرش أثاث كامل': [
    'المطبخ',
    'غرفة نوم ودريسنج',
    'غرفة أطفال',
    'ركنة أو أنتريه',
    'سفرة',
    'وحدة تليفزيون',
  ],
  'فرش كامل بدون مطبخ': [
    'غرفة نوم ودريسنج',
    'غرفة أطفال',
    'ركنة أو أنتريه',
    'سفرة',
    'وحدة تليفزيون',
  ],
};

/// Journey v2 screen 5b «الغرف المطلوبة» — bundle sections only. The customer
/// picks which rooms to furnish; each room later runs its own section's fields.
class RoomsScreen extends ConsumerStatefulWidget {
  const RoomsScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends ConsumerState<RoomsScreen> {
  List<Category>? _all;
  final Set<String> _selected = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(requestRepositoryProvider);
      final catalog = ref.read(catalogRepositoryProvider);
      final request = await repo.fetchRequest(widget.requestId);
      final categories = await catalog.fetchCategories();
      final bundleName = categories
          .where((c) => c.id == request?['category_id'])
          .map((c) => c.nameAr)
          .firstOrNull;
      final wanted =
          bundleRooms[bundleName] ?? bundleRooms['فرش أثاث كامل']!;
      final rooms = [
        for (final c in categories)
          if (wanted.contains(c.nameAr)) c,
      ];
      final saved = await repo.fetchRoomIds(widget.requestId);
      if (!mounted) return;
      setState(() {
        _all = rooms;
        _selected
          ..clear()
          ..addAll(saved);
        _loading = false;
      });
    } catch (e) {
      logError('rooms_screen._load', e);
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'مش قادرين نحمّل الغرف، حاول تاني';
        });
      }
    }
  }

  Future<void> _continue() async {
    if (_selected.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      final ordered = [
        for (final c in _all ?? <Category>[])
          if (_selected.contains(c.id)) c.id,
      ];
      await ref
          .read(requestRepositoryProvider)
          .saveRooms(widget.requestId, ordered);
      if (!mounted) return;
      context.push('/request/${widget.requestId}/place');
    } catch (e) {
      logError('rooms_screen._continue', e);
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مش قادرين نحفظ الغرف، حاول تاني')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rooms = _all;
    return Scaffold(
      appBar: AppBar(
        title: const Text('الغرف المطلوبة'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(24),
          child: Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text('خطوة ٣ من ٥ · الغرف'),
          ),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!),
                        TextButton(
                          onPressed: _load,
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            const Text(
                              'اختار الغرف اللي عايز تفرشها. كل غرفة بتاخد أسئلتها هي.',
                              style: TextStyle(color: Colors.black54),
                            ),
                            const SizedBox(height: 12),
                            for (final c in rooms ?? const <Category>[])
                              _RoomTile(
                                name: c.nameAr,
                                selected: _selected.contains(c.id),
                                onChanged: (v) => setState(() {
                                  if (v) {
                                    _selected.add(c.id);
                                  } else {
                                    _selected.remove(c.id);
                                  }
                                }),
                              ),
                            if (_selected.isEmpty)
                              const Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: Text(
                                  'اختار غرفة واحدة على الأقل',
                                  style: TextStyle(color: Color(0xFFA8402A)),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed:
                                _selected.isEmpty || _saving ? null : _continue,
                            child: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('كمّل'),
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _RoomTile extends StatelessWidget {
  const _RoomTile({
    required this.name,
    required this.selected,
    required this.onChanged,
  });

  final String name;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: CheckboxListTile(
        value: selected,
        onChanged: (v) => onChanged(v ?? false),
        title: Text(name),
        controlAffinity: ListTileControlAffinity.leading,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
