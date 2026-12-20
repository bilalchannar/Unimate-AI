import '../models/resource_model.dart';

import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../views/dashboard_screen.dart';
import '../views/course_detail_screen.dart';
import '../views/courses_screen.dart';
import '../views/resources_screen.dart';
import '../views/add_course_screen.dart';
import '../views/class_timetable_screen.dart';
import '../views/planner_screen.dart';
import '../views/attendance_screen.dart';
import '../views/quiz_screen.dart';
import '../views/quiz_results_screen.dart';
import '../views/weak_topics_screen.dart';
import '../views/exam_report_screen.dart';
import '../views/ai_tutor_screen.dart';
import '../views/ai_study_plan_screen.dart';
import '../views/ai_material_generator_screen.dart';
import '../views/ai_summary_screen.dart';
import '../views/ai_notes_screen.dart';
import '../models/ai_material_model.dart';
import '../views/login_screen.dart';
import '../views/profile_setup_screen.dart';
import '../views/profile_screen.dart';
import '../views/settings_screen.dart';
import '../views/gpa_calculator_screen.dart';
import '../views/signup_screen.dart';
import '../views/splash_screen.dart';

class AppRoutes {
  static const login = '/login';
  static const signup = '/signup';
  static const dashboard = '/dashboard';
  static const profileSetup = '/profile-setup';
  static const profile = '/profile';
  static const settings = '/settings';
  static const gpaCalculator = '/gpa-calculator';
  static const courses = '/courses';
  static const addCourse = '/courses/add';
  static const courseDetail = '/courses/detail';
  static const resources = '/resources';
  static const classTimetable = '/classes';
  static const planner = '/planner';
  static const attendance = '/attendance';
  static const quiz = '/quiz';
  static const quizResults = '/quiz/results';
  static const weakTopics = '/learning/weak-topics';
  static const examReport = '/learning/exam-report';
  static const aiTutor = '/ai-tutor';
  static const assignmentManager = '/assignments';
  static const aiStudyPlan = '/study-plan';
  static const aiMaterialGenerator = '/ai/materials/generate';
  static const aiSummary = '/ai/materials/summary';
  static const aiNotes = '/ai/materials/notes';

  static final GoRouter router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final signedIn = FirebaseAuth.instance.currentUser != null;
      final path = state.matchedLocation;
      final isPublic = path == '/' || path == login || path == signup;
      if (!signedIn && !isPublic) return login;
      if (signedIn && (path == login || path == signup)) return dashboard;
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: signup,
        name: 'signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: dashboard,
        name: 'dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: profileSetup,
        name: 'profileSetup',
        builder: (context, state) => ProfileSetupScreen(
          isEditing: state.uri.queryParameters['edit'] == 'true',
        ),
      ),
      GoRoute(
        path: profile,
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: settings,
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: gpaCalculator,
        name: 'gpaCalculator',
        builder: (context, state) => const GpaCalculatorScreen(),
      ),
      GoRoute(
        path: courses,
        name: 'courses',
        builder: (context, state) => const CoursesScreen(),
      ),
      GoRoute(
        path: addCourse,
        name: 'addCourse',
        builder: (context, state) => const AddCourseScreen(),
      ),
      GoRoute(
        path: courseDetail,
        name: 'courseDetail',
        builder: (context, state) =>
            CourseDetailScreen(courseId: state.uri.queryParameters['id'] ?? ''),
      ),
      GoRoute(
        path: resources,
        name: 'resources',
        builder: (context, state) =>
            ResourcesScreen(initial: state.extra as ResourceModel?),
      ),
      GoRoute(
        path: classTimetable,
        name: 'classTimetable',
        builder: (context, state) => const ClassTimetableScreen(),
      ),
      GoRoute(
        path: planner,
        name: 'planner',
        builder: (context, state) => const PlannerScreen(),
      ),
      GoRoute(
        path: attendance,
        name: 'attendance',
        builder: (context, state) => const AttendanceScreen(),
      ),
      GoRoute(
        path: quiz,
        name: 'quiz',
        builder: (context, state) =>
            QuizScreen(quizId: state.uri.queryParameters['id'] ?? ''),
      ),
      GoRoute(
        path: quizResults,
        name: 'quizResults',
        builder: (context, state) =>
            QuizResultsScreen(attemptId: state.uri.queryParameters['id'] ?? ''),
      ),
      GoRoute(
        path: weakTopics,
        name: 'weakTopics',
        builder: (context, state) => const WeakTopicsScreen(),
      ),
      GoRoute(
        path: examReport,
        name: 'examReport',
        builder: (context, state) => const ExamReportScreen(),
      ),
      GoRoute(
        path: aiTutor,
        name: 'aiTutor',
        builder: (context, state) => const AiTutorScreen(),
      ),
      GoRoute(
        path: aiStudyPlan,
        name: 'aiStudyPlan',
        builder: (context, state) => const AiStudyPlanScreen(),
      ),
      GoRoute(
        path: aiMaterialGenerator,
        name: 'aiMaterialGenerator',
        builder: (context, state) => AiMaterialGeneratorScreen(
          courseId: state.uri.queryParameters['courseId'],
          resourceId: state.uri.queryParameters['resourceId'],
          initialMode: state.uri.queryParameters['mode'],
          session: state.extra is MaterialSession
              ? state.extra as MaterialSession
              : null,
        ),
      ),
      GoRoute(
        path: aiSummary,
        name: 'aiSummary',
        builder: (context, state) => AiSummaryScreen(
          session: state.extra is MaterialSession
              ? state.extra as MaterialSession
              : null,
        ),
      ),
      GoRoute(
        path: aiNotes,
        name: 'aiNotes',
        builder: (context, state) => AiNotesScreen(
          session: state.extra is MaterialSession
              ? state.extra as MaterialSession
              : null,
        ),
      ),
    ],
  );
}
