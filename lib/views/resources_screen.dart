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
import '../widgets/main_bottom_navigation.dart';

class ResourcesScreen extends StatefulWidget {
  const ResourcesScreen({super.key, this.initial});
  final ResourceModel? initial;

  @override
  State<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends State<ResourcesScreen> {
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
        await showModalBottomSheet<CourseModel>(
          context: context,
          backgroundColor: Colors.white,
          builder: (context) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Choose a course',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                ..._courses.courses.map(
                  (item) => ListTile(
                    title: Text(item.courseName),
                    subtitle: Text(item.courseCode),
                    onTap: () => Navigator.pop(context, item),
                  ),
                ),
              ],
            ),
          ),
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
    final fileSize = await file.length();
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
      _notice('PDF uploaded successfully.');
      await _load();
    } else {
      _notice(error);
    }
  }

  Future<void> _open(ResourceModel resource) async {
    try {
      final file = await _resources.downloadToFile(resource);
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              _PdfPreviewScreen(resource: resource, path: file.path),
        ),
      );
    } catch (_) {
      if (mounted) {
        _notice(
          'This PDF is unavailable. Check your Firebase Storage access and try again.',
        );
      }
    }
  }

  Future<void> _resourceMenu(ResourceModel resource) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Open PDF'),
              onTap: () => Navigator.pop(context, 'open'),
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: const Text('Generate AI summary'),
              onTap: () => Navigator.pop(context, 'summary'),
            ),
            ListTile(
              leading: const Icon(Icons.notes_outlined),
              title: const Text('Generate AI notes'),
              onTap: () => Navigator.pop(context, 'notes'),
            ),
            ListTile(
              leading: const Icon(Icons.quiz_outlined),
              title: const Text('Generate MCQs'),
              onTap: () => Navigator.pop(context, 'mcq'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.error),
              title: const Text('Delete resource'),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'open') return _open(resource);
    if (action == 'delete') return _confirmDelete(resource);
    context.push(
      '${AppRoutes.aiMaterialGenerator}?courseId=${Uri.encodeComponent(resource.courseId)}&resourceId=${Uri.encodeComponent(resource.resourceId)}&mode=$action',
    );
  }

  Future<void> _confirmDelete(ResourceModel resource) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete resource?'),
        content: Text('“${resource.title}” will be removed from this course.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await _resources.delete(resource);
    if (!mounted) return;
    _notice(error ?? 'Resource deleted.');
    if (error == null) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final filteredCourses = _courses.courses
        .map((course) {
          final items = _resources.resources
              .where(
                (item) =>
                    item.courseId == course.courseId &&
                    ('${item.title} ${item.fileName}'.toLowerCase().contains(
                      _query.toLowerCase(),
                    )),
              )
              .toList();
          return (course: course, items: items);
        })
        .where((group) => _query.isEmpty || group.items.isNotEmpty)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                  children: [
                    const Text('YOUR STUDY SPACE', style: _eyebrow),
                    const SizedBox(height: 6),
                    const Text('Resources library', style: _title),
                    const SizedBox(height: 2),
                    const Text(
                      'Everything you need, all in one place.',
                      style: _subtitle,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 48,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: AppColors.signatureGradient,
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                        child: ElevatedButton.icon(
                          onPressed: _uploading ? null : () => _pick(),
                          icon: const Icon(Icons.upload_outlined),
                          label: Text(
                            _uploading
                                ? 'Uploading ${(100 * _progress).round()}%'
                                : 'Upload PDF',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shadowColor: Colors.transparent,
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_uploading) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: _progress,
                        color: AppColors.primary,
                        backgroundColor: const Color(0xFFE2E8F0),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _search,
                      onChanged: (value) =>
                          setState(() => _query = value.trim()),
                      decoration: InputDecoration(
                        hintText: 'Search your resources',
                        prefixIcon: const Icon(
                          Icons.search,
                          color: AppColors.secondaryText,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 13,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFDCE4F0),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 21),
                    Row(
                      children: [
                        const Expanded(
                          child: Text('YOUR COURSES', style: _eyebrow),
                        ),
                        Text(
                          '${_courses.courses.length} ${_courses.courses.length == 1 ? 'course' : 'courses'}',
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.all(36),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      )
                    else if (_courses.errorMessage != null ||
                        _resources.errorMessage != null)
                      _error(_resources.errorMessage ?? _courses.errorMessage!)
                    else if (filteredCourses.isEmpty)
                      _emptySearch()
                    else
                      ...filteredCourses.map(
                        (group) => _courseGroup(group.course, group.items),
                      ),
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

  Widget _courseGroup(CourseModel course, List<ResourceModel> items) {
    if (_query.isNotEmpty && items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 27),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            course.courseName,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${items.length} ${items.length == 1 ? 'resource' : 'resources'}',
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            _emptyCourse(course)
          else
            ...items.map(_resourceCard),
        ],
      ),
    );
  }

  Widget _resourceCard(ResourceModel item) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: () => _open(item),
        onLongPress: () => _resourceMenu(item),
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 8, 12, 8),
          decoration: _cardDecoration(),
          child: Row(
            children: [
              _fileIcon(item),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.fileType} · ${_formatSize(item.fileSize)}',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert,
                  color: AppColors.secondaryText,
                  size: 19,
                ),
                onSelected: (_) => _resourceMenu(item),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'menu', child: Text('Resource options')),
                ],
              ),
              const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _emptyCourse(CourseModel course) => Container(
    margin: const EdgeInsets.only(top: 4),
    padding: const EdgeInsets.all(15),
    decoration: _cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.description_outlined,
                color: AppColors.secondaryText,
                size: 19,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'No resources yet',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  Text(
                    course.courseName,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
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
            const Expanded(
              child: Text(
                'Upload a PDF to start building\nyour study library.',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                  height: 1.35,
                ),
              ),
            ),
            TextButton(
              onPressed: () => _pick(course: course),
              child: const Text(
                'Add file  +',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _fileIcon(ResourceModel item) {
    final color = item.fileType == 'Notes'
        ? AppColors.accent
        : AppColors.primary;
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

  Widget _emptySearch() => Container(
    padding: const EdgeInsets.all(24),
    decoration: _cardDecoration(),
    child: const Text(
      'No resources match your search.',
      textAlign: TextAlign.center,
      style: TextStyle(color: AppColors.secondaryText),
    ),
  );
  Widget _error(String text) => Container(
    padding: const EdgeInsets.all(18),
    decoration: _cardDecoration(),
    child: Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.secondaryText),
        ),
        TextButton(onPressed: _load, child: const Text('Try again')),
      ],
    ),
  );
  String _formatSize(int bytes) => bytes < 1024 * 1024
      ? '${(bytes / 1024).ceil()} KB'
      : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  void _notice(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
}

class _PdfPreviewScreen extends StatelessWidget {
  const _PdfPreviewScreen({required this.resource, required this.path});
  final ResourceModel resource;
  final String path;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      title: Text(resource.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [
        PopupMenuButton<String>(
          onSelected: (value) => context.push(
            '${AppRoutes.aiMaterialGenerator}?courseId=${Uri.encodeComponent(resource.courseId)}&resourceId=${Uri.encodeComponent(resource.resourceId)}&mode=$value',
          ),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'summary', child: Text('AI summary')),
            PopupMenuItem(value: 'notes', child: Text('AI notes')),
            PopupMenuItem(value: 'mcq', child: Text('Generate MCQs')),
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
      onError: (error) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not preview this PDF: $error')),
      ),
    ),
  );
}

BoxDecoration _cardDecoration() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(13),
  border: Border.all(color: const Color(0xFFDCE4F0)),
  boxShadow: [
    BoxShadow(
      color: Colors.black.withValues(alpha: .035),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ],
);

const _eyebrow = TextStyle(
  color: AppColors.primary,
  fontSize: 10,
  fontWeight: FontWeight.w700,
);
const _title = TextStyle(
  color: AppColors.primaryText,
  fontSize: 27,
  fontWeight: FontWeight.w700,
  height: 1.2,
);
const _subtitle = TextStyle(color: AppColors.secondaryText, fontSize: 14);
