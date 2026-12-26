import 'package:flutter/foundation.dart';

import '../l10n/tr.dart';
import '../services/resource_service.dart';

import 'package:url_launcher/url_launcher.dart';

import '../widgets/app_notice.dart';
import '../widgets/plan_prompt.dart';
import '../widgets/unimate_logo.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:go_router/go_router.dart';

import '../controllers/courses_controller.dart';
import '../controllers/resources_controller.dart';
import '../models/course_model.dart';
import '../models/resource_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/name_text.dart';
import '../widgets/app_dialog.dart';
import '../widgets/app_sheet.dart';
import '../widgets/app_tile.dart';
import '../widgets/icon_badge.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/custom_button.dart';

class ResourcesScreen extends StatefulWidget {
  const ResourcesScreen({super.key, this.initial});
  final ResourceModel? initial;

  @override
  State<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends State<ResourcesScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _courses = CoursesController();
  final _resources = ResourcesController();
  final _search = TextEditingController();
  String _query = '';
  bool _loading = true;
  bool _uploading = false;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _load();
    if (widget.initial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open(widget.initial!);
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    await Future.wait([_courses.load(), _resources.load()]);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pick({CourseModel? course}) async {
    if (_courses.courses.isEmpty) {
      _notice('Add a course before uploading a resource.');
      return;
    }
    final selectedCourse =
        course ??
        await chooseCourse(
          context,
          _courses.courses,
          title: tr('Choose a course'),
        );
    if (selectedCourse == null || !mounted) return;
    if (_uploading) return;
    PlatformFile? file;
    try {
      file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
    } catch (_) {
      if (mounted) _notice('Could not access the file picker.');
      return;
    }
    if (!mounted || file == null || _uploading) return;
    if (!file.name.toLowerCase().endsWith('.pdf')) {
      _notice('Choose a PDF file.');
      return;
    }
    int? fileSize;
    try {
      fileSize = await file.length();
    } catch (_) {
      if (mounted) _notice('Could not read this PDF. Choose another file.');
      return;
    }
    if (!mounted || _uploading) return;
    if (fileSize == null || fileSize > 10 * 1024 * 1024) {
      _notice('PDF files must be 10 MB or smaller.');
      return;
    }
    setState(() {
      _uploading = true;
      _progress = 0;
    });
    final error = await _resources.upload(
      file: file,
      course: selectedCourse,
      onProgress: (value) {
        if (mounted) setState(() => _progress = value);
      },
    );
    if (!mounted) return;
    setState(() => _uploading = false);
    if (error == null) {
      _notice(
        'PDF uploaded successfully. It is now available in this course.',
        success: true,
      );
      await _load();
    } else {
      await showProblem(context, _resources.limit ?? StateError(error), error);
    }
  }

  Future<void> _open(ResourceModel resource) async {
    try {
      if (kIsWeb) {
        final url = await ResourceService().previewUrl(resource);
        if (!await launchUrl(Uri.parse(url), webOnlyWindowName: '_blank')) {
          throw StateError('Allow PDF previews.');
        }
        return;
      }
      final file = await _resources.downloadToFile(resource);
      if (mounted) {
        await Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) =>
                _PdfPreviewScreen(resource: resource, path: file.path),
          ),
        );
      }
      // The copy on the phone is not needed after reading.
      await file.parent
          .delete(recursive: true)
          .then<void>((_) {}, onError: (_) {});
    } catch (_) {
      if (mounted) {
        _notice(
          'This PDF is unavailable. Check your file access and try again.',
        );
      }
    }
  }

  Future<void> _resourceMenu(ResourceModel resource) async {
    final action = await showAppSheet<String>(
      context,
      title: resource.title,
      subtitle: trJoin([resource.fileType, _formatSize(resource.fileSize)]),
      children: (context) => [
        for (final (value, icon, label) in [
          ('open', Icons.picture_as_pdf_outlined, tr('Open PDF')),
          ('summary', Icons.auto_awesome_outlined, tr('Generate AI summary')),
          ('notes', Icons.notes_outlined, tr('Generate AI notes')),
          ('mcq', Icons.quiz_outlined, tr('Generate MCQs')),
          ('delete', Icons.delete_outline, tr('Delete resource')),
        ])
          AppTile(
            icon: icon,
            color: value == 'delete' ? _colors.error : null,
            title: label,
            onTap: () => Navigator.pop(context, value),
          ),
      ],
    );
    if (!mounted || action == null) return;
    if (action == 'open') return _open(resource);
    if (action == 'delete') return _confirmDelete(resource);
    context.push(
      '${AppRoutes.aiMaterialGenerator}?courseId=${Uri.encodeComponent(resource.courseId)}&resourceId=${Uri.encodeComponent(resource.resourceId)}&mode=$action',
    );
  }

  Future<void> _confirmDelete(ResourceModel resource) async {
    final confirmed = await confirmAction(
      context,
      icon: Icons.delete_outline,
      title: tr('Delete resource?'),
      message: tr('“{title}” will be removed from this course.', {
        'title': resource.title,
      }),
      action: tr('Delete'),
      isDanger: true,
    );
    if (!confirmed) return;
    final error = await _resources.delete(resource);
    if (!mounted) return;
    _notice(error ?? 'Resource deleted.', success: error == null);
    if (error == null) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.toLowerCase();
    final found = <String, List<ResourceModel>>{};
    for (final item in _resources.resources) {
      if ('${item.title} ${item.fileName}'.toLowerCase().contains(query)) {
        found.putIfAbsent(item.courseId, () => []).add(item);
      }
    }
    final filteredCourses = _courses.courses
        .map((course) => (course: course, items: found[course.courseId] ?? []))
        .where((group) => _query.isEmpty || group.items.isNotEmpty)
        .toList();

    return Scaffold(
      backgroundColor: _colors.background,
      body: BrandedArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: _colors.primary,
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                  children: [
                    Text(tr('YOUR STUDY SPACE'), style: _eyebrow),
                    const SizedBox(height: 6),
                    Text(tr('Resources library'), style: _title),
                    const SizedBox(height: 2),
                    Text(
                      tr('Everything you need, all in one place.'),
                      style: _subtitle,
                    ),
                    const SizedBox(height: 10),
                    CustomButton(
                      label: _uploading
                          ? tr('Uploading PDF...')
                          : tr('Upload PDF'),
                      icon: Icons.upload_outlined,
                      onPressed: _uploading ? null : () => _pick(),
                    ),
                    if (_uploading) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: _progress == 0 ? null : _progress,
                        color: _colors.primary,
                        backgroundColor: _colors.divider,
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _search,
                      onChanged: (value) =>
                          setState(() => _query = value.trim()),
                      decoration: InputDecoration(
                        hintText: tr('Search your resources'),
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 21),
                    Row(
                      children: [
                        Expanded(
                          child: Text(tr('YOUR COURSES'), style: _eyebrow),
                        ),
                        Text(
                          trCount(
                            _courses.courses.length,
                            '{n} course',
                            '{n} courses',
                          ),
                          style: TextStyle(
                            color: _colors.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_loading)
                      Padding(
                        padding: EdgeInsets.all(36),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _colors.primary,
                          ),
                        ),
                      )
                    else if (_courses.errorMessage != null ||
                        _resources.errorMessage != null)
                      _error(
                        tr(_resources.errorMessage ?? _courses.errorMessage!),
                      )
                    else if (filteredCourses.isEmpty)
                      _emptySearch()
                    else
                      // Cards sit directly in the list, so that only the ones on
                      // screen are drawn.
                      for (final group in filteredCourses) ...[
                        _courseTitle(group.course, group.items.length),
                        if (group.items.isEmpty) _emptyCourse(group.course),
                        for (final item in group.items) _resourceCard(item),
                        const SizedBox(height: 27),
                      ],
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
            const MainBottomNavigation(selectedIndex: 1),
          ],
        ),
      ),
    );
  }

  Widget _courseTitle(CourseModel course, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          course.courseName,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _colors.text,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          trCount(count, '{n} resource', '{n} resources'),
          style: TextStyle(color: _colors.secondaryText, fontSize: 12),
        ),
      ],
    ),
  );

  Widget _resourceCard(ResourceModel item) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Material(
      color: _colors.surface,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: () => _open(item),
        onLongPress: () => _resourceMenu(item),
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 8, 12, 8),
          decoration: _cardDecoration(_colors),
          child: Row(
            children: [
              _fileIcon(item),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NameText(
                      item.title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _colors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      trJoin([item.fileType, _formatSize(item.fileSize)]),
                      style: TextStyle(
                        color: _colors.secondaryText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: tr('Resource options'),
                onPressed: () => _resourceMenu(item),
                icon: Icon(
                  Icons.more_vert,
                  color: _colors.secondaryText,
                  size: 19,
                ),
              ),
              Icon(Icons.chevron_right, color: _colors.hint),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _emptyCourse(CourseModel course) => Container(
    margin: const EdgeInsets.only(top: 4),
    padding: const EdgeInsets.all(15),
    decoration: _cardDecoration(_colors),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _colors.muted,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                Icons.description_outlined,
                color: _colors.secondaryText,
                size: 19,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('No resources yet'),
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  Text(
                    course.courseName,
                    style: TextStyle(
                      color: _colors.secondaryText,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                tr('Upload a PDF to start building\nyour study library.'),
                style: TextStyle(
                  color: _colors.secondaryText,
                  fontSize: 11,
                  height: 1.35,
                ),
              ),
            ),
            TextButton(
              onPressed: () => _pick(course: course),
              child: Text(
                tr('Add file  +'),
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _fileIcon(ResourceModel item) {
    final color = item.fileType == 'Notes' ? AppColors.accent : _colors.primary;
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(Icons.description_outlined, color: color, size: 19),
    );
  }

  Widget _emptySearch() => EmptyStateWidget(
    icon: Icons.search_off_rounded,
    message: tr('No resources match your search.'),
  );
  Widget _error(String text) =>
      EmptyStateWidget.failed(message: text, onRetry: _load);
  String _formatSize(int bytes) => bytes < 1024 * 1024
      ? '${(bytes / 1024).ceil()} KB'
      : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  void _notice(String message, {bool success = false}) =>
      showNotice(context, message, success: success);

  TextStyle get _eyebrow => TextStyle(
    color: _colors.primary,
    fontSize: 10,
    fontWeight: FontWeight.w700,
  );
  TextStyle get _title => TextStyle(
    color: _colors.text,
    fontSize: 27,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );
  TextStyle get _subtitle =>
      TextStyle(color: _colors.secondaryText, fontSize: 14);
}

class _PdfPreviewScreen extends StatelessWidget {
  const _PdfPreviewScreen({required this.resource, required this.path});
  final ResourceModel resource;
  final String path;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppPalette.of(context).background,
    appBar: AppBar(
      title: NameText(resource.title),
      actions: [
        PopupMenuButton<String>(
          onSelected: (value) => context.push(
            '${AppRoutes.aiMaterialGenerator}?courseId=${Uri.encodeComponent(resource.courseId)}&resourceId=${Uri.encodeComponent(resource.resourceId)}&mode=$value',
          ),
          itemBuilder: (_) => [
            for (final (value, icon, label) in [
              ('summary', Icons.auto_awesome_outlined, tr('AI summary')),
              ('notes', Icons.notes_outlined, tr('AI notes')),
              ('mcq', Icons.quiz_outlined, tr('Generate MCQs')),
            ])
              PopupMenuItem(
                value: value,
                child: Row(
                  children: [
                    IconBadge(icon, size: 34),
                    const SizedBox(width: 12),
                    Flexible(child: Text(label)),
                  ],
                ),
              ),
          ],
        ),
      ],
    ),
    body: PDFView(
      filePath: path,
      enableSwipe: true,
      swipeHorizontal: false,
      autoSpacing: true,
      pageFling: true,
      onError: (error) => showNotice(
        context,
        'Could not preview this PDF. Check that it opens on your device.',
      ),
    ),
  );
}

BoxDecoration _cardDecoration(AppPalette colors) => BoxDecoration(
  color: colors.surface,
  borderRadius: BorderRadius.circular(13),
  border: Border.all(color: colors.border),
  boxShadow: [
    BoxShadow(
      color: Colors.black.withValues(alpha: .035),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ],
);
