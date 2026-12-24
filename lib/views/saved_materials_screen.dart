import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/tr.dart';
import '../controllers/ai_material_controller.dart';
import '../models/ai_material_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_palette.dart';
import '../widgets/app_notice.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/unimate_logo.dart';
import '../widgets/app_dialog.dart';
import '../widgets/app_tile.dart';
import '../widgets/empty_state_widget.dart';

/// Lists the AI notes and summaries that the student has saved.
class SavedMaterialsScreen extends StatefulWidget {
  const SavedMaterialsScreen({super.key});
  @override
  State<SavedMaterialsScreen> createState() => _SavedMaterialsScreenState();
}

class _SavedMaterialsScreenState extends State<SavedMaterialsScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _controller = AiMaterialController();
  List<SavedMaterial> _items = [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      _items = await _controller.loadSaved();
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _delete(SavedMaterial item) async {
    final confirmed = await confirmAction(
      context,
      icon: Icons.delete_outline,
      title: item.isSummary ? tr('Delete summary?') : tr('Delete notes?'),
      message: tr('Delete “{title}”?', {'title': item.result.documentTitle}),
      action: tr('Delete'),
      isDanger: true,
    );
    if (!confirmed) return;
    try {
      await _controller.deleteSaved(item);
      if (!mounted) return;
      showNotice(context, 'Deleted.', success: true);
      await _load();
    } catch (_) {
      if (mounted) showNotice(context, 'Could not delete. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _colors.background,
    body: BrandedArea(
      bottom: false,
      child: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 18),
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: tr('Back'),
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.go(AppRoutes.aiTutor),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      Text(
                        tr('AI TUTOR'),
                        style: TextStyle(
                          color: _colors.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr('Saved notes and summaries'),
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(36),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_failed)
                    EmptyStateWidget.failed(
                      message: tr(
                        'Your saved material could not be loaded. Check your connection and try again.',
                      ),
                      onRetry: _load,
                    )
                  else if (_items.isEmpty)
                    EmptyStateWidget(
                      icon: Icons.bookmark_outline,
                      message: tr(
                        'Nothing saved yet. Generate notes or a summary, then tap Save.',
                      ),
                      action: OutlinedButton(
                        onPressed: () => context.push(
                          '${AppRoutes.aiMaterialGenerator}?mode=notes',
                        ),
                        child: Text(tr('Generate notes')),
                      ),
                    )
                  else
                    ..._items.map(_card),
                ],
              ),
            ),
          ),
          const MainBottomNavigation(selectedIndex: 3),
        ],
      ),
    ),
  );

  Widget _card(SavedMaterial item) {
    final saved = item.savedAt;
    return AppTile(
      icon: item.isSummary ? Icons.article_outlined : Icons.notes_outlined,
      title: item.result.documentTitle,
      isName: true,
      subtitle: trJoin([
        tr('${item.type} ${item.isSummary ? 'summary' : 'notes'}'),
        item.result.courseName,
        if (saved != null) trDate('MMM d', saved),
      ]),
      trailing: IconButton(
        tooltip: tr('Delete'),
        onPressed: () => _delete(item),
        icon: Icon(Icons.delete_outline, color: _colors.error, size: 20),
      ),
      onTap: () => context.push(
        item.isSummary ? AppRoutes.aiSummary : AppRoutes.aiNotes,
        extra: MaterialSession(
          result: item.result,
          filePath: '',
          savedType: item.type,
        ),
      ),
    );
  }
}
