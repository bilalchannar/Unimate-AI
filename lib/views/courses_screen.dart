import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/courses_controller.dart';
import '../models/course_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  final _controller = CoursesController();
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _controller.load();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final courses = _controller.courses.where((course) {
      final value = _query.toLowerCase();
      return course.courseName.toLowerCase().contains(value) ||
          course.courseCode.toLowerCase().contains(value);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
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
                        const SizedBox(height: 5),
                        const Text('My courses', style: _title),
                        const SizedBox(height: 2),
                        const Text(
                          'Your learning, organized by course.',
                          style: _subtitle,
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => context.push(AppRoutes.resources),
                            icon: const Icon(
                              Icons.folder_open_outlined,
                              size: 17,
                            ),
                            label: const Text('Resources library'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => context.push(AppRoutes.attendance),
                            icon: const Icon(
                              Icons.fact_check_outlined,
                              size: 17,
                            ),
                            label: const Text('Attendance calculator'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => context.push(AppRoutes.weakTopics),
                            icon: const Icon(Icons.insights_outlined, size: 17),
                            label: const Text('Weak topics'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        TextField(
                          controller: _searchController,
                          onChanged: (value) => setState(() => _query = value),
                          decoration: InputDecoration(
                            hintText: 'Search courses',
                            prefixIcon: const Icon(
                              Icons.search,
                              color: AppColors.secondaryText,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 13,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFDCE4F0),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: Color(0xFFDCE4F0),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 27),
                        Row(
                          children: [
                            const Expanded(
                              child: Text('CURRENT SEMESTER', style: _eyebrow),
                            ),
                            Text(
                              '${_controller.courses.length} ${_controller.courses.length == 1 ? 'course' : 'courses'}',
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (_controller.isLoading)
                          const Padding(
                            padding: EdgeInsets.all(36),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            ),
                          )
                        else if (_controller.errorMessage != null)
                          _message(_controller.errorMessage!, onRetry: _load)
                        else if (courses.isEmpty)
                          _message(
                            _query.isEmpty
                                ? 'No courses yet. Add a course to get started.'
                                : 'No courses match your search.',
                          )
                        else
                          ...courses.asMap().entries.map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _CourseCard(
                                course: entry.value,
                                color: _courseColor(entry.key),
                                onTap: () async {
                                  await context.push(
                                    '${AppRoutes.courseDetail}?id=${Uri.encodeComponent(entry.value.courseId)}',
                                  );
                                  if (mounted) await _load();
                                },
                              ),
                            ),
                          ),
                        const SizedBox(height: 70),
                      ],
                    ),
                  ),
                ),
                const MainBottomNavigation(selectedIndex: 1),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final saved = await context.push<bool>(AppRoutes.addCourse);
          if (saved == true) await _load();
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 26),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _message(String message, {VoidCallback? onRetry}) => Container(
    padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
    alignment: Alignment.center,
    decoration: _cardDecoration(),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.secondaryText),
        ),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    ),
  );
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.color,
    required this.onTap,
  });
  final CourseModel course;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
        decoration: _cardDecoration(),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.menu_book_outlined, color: color, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.courseName,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${course.courseCode}  ·  ${course.creditHours} credit hours',
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Course progress',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  '${course.progress}%',
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: course.progress / 100,
                minHeight: 5,
                backgroundColor: const Color(0xFFEAF0F6),
                color: color,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

const _eyebrow = TextStyle(
  color: AppColors.primary,
  fontSize: 10,
  fontWeight: FontWeight.w800,
  letterSpacing: .15,
);
const _title = TextStyle(
  color: AppColors.primaryText,
  fontSize: 27,
  fontWeight: FontWeight.w700,
);
const _subtitle = TextStyle(color: AppColors.secondaryText, fontSize: 13);

Color _courseColor(int index) =>
    [AppColors.primary, AppColors.accent, AppColors.secondary][index % 3];

BoxDecoration _cardDecoration() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(17),
  border: Border.all(color: const Color(0xFFDCE4F0)),
  boxShadow: [
    BoxShadow(
      color: Colors.black.withValues(alpha: .035),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ],
);
