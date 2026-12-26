import 'package:flutter/material.dart';

import '../views/reset_password_screen.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/resource_model.dart';

import 'package:go_router/go_router.dart';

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
import '../views/saved_materials_screen.dart';
import '../models/ai_material_model.dart';
import '../views/login_screen.dart';
import '../views/profile_setup_screen.dart';
import '../views/profile_screen.dart';
import '../views/settings_screen.dart';
import '../views/plans_screen.dart';
import '../views/weekly_report_screen.dart';
import '../views/gpa_calculator_screen.dart';
import '../views/signup_screen.dart';
import '../views/splash_screen.dart';
import '../views/not_found_screen.dart';

class AppRoutes {
  static const resetPassword = '/reset-password';
  static const login = '/login';
  static const signup = '/signup';
  static const dashboard = '/dashboard';
  static const profileSetup = '/profile-setup';
  static const profile = '/profile';
  static const settings = '/settings';
  static const plans = '/plans';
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
  static const weeklyReport = '/learning/weekly-report';
  static const aiTutor = '/ai-tutor';
  static const aiStudyPlan = '/study-plan';
  static const aiMaterialGenerator = '/ai/materials/generate';
  static const aiSummary = '/ai/materials/summary';
  static const aiNotes = '/ai/materials/notes';
  static const savedMaterials = '/ai/materials/saved';

  static bool authReturn = false;

  /// Set when the app was started by coming back from the payment page.
  static String? paymentReturn;
  static const authLanding = '/auth-landing';
  static final GoRouter router = GoRouter(
    initialLocation: '/',
    errorBuilder: (context, state) => const NotFoundScreen(),
    redirect: (context, state) {
      final signedIn = Supabase.instance.client.auth.currentUser != null;
      final path = state.matchedLocation;
      if (path == '/' && authReturn) {
        authReturn = false;
        return authLanding;
      }
      final isPublic =
          path == authLanding || path == '/' || path == login || path == signup;
      if (!signedIn && !isPublic) return login;
      if (signedIn && (path == login || path == signup)) return authLanding;
      return null;
    },
    routes: [
      GoRoute(
        path: authLanding,
        builder: (context, state) => const SplashScreen(authReturn: true),
      ),
      GoRoute(
        path: resetPassword,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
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
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const DashboardScreen(),
        ),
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
        pageBuilder: (context, state) =>
            NoTransitionPage(key: state.pageKey, child: const ProfileScreen()),
      ),
      GoRoute(
        path: settings,
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: plans,
        name: 'plans',
        builder: (context, state) =>
            PlansScreen(payment: state.uri.queryParameters['payment']),
      ),
      GoRoute(
        path: weeklyReport,
        name: 'weeklyReport',
        builder: (context, state) => const WeeklyReportScreen(),
      ),
      GoRoute(
        path: gpaCalculator,
        name: 'gpaCalculator',
        builder: (context, state) => const GpaCalculatorScreen(),
      ),
      GoRoute(
        path: courses,
        name: 'courses',
        pageBuilder: (context, state) =>
            NoTransitionPage(key: state.pageKey, child: const CoursesScreen()),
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
        pageBuilder: (context, state) =>
            NoTransitionPage(key: state.pageKey, child: const PlannerScreen()),
      ),
      GoRoute(
        path: attendance,
        name: 'attendance',
        builder: (context, state) => const AttendanceScreen(),
      ),
      GoRoute(
        path: quiz,
        name: 'quiz',
        onExit: (context, state) => QuizScreen.confirmLeave(context),
        builder: (context, state) {
          final id = state.uri.queryParameters['id'] ?? '';
          // Another quiz, or the list of quizzes, starts a new screen.
          return QuizScreen(key: ValueKey(id), quizId: id);
        },
      ),
      GoRoute(
        path: quizResults,
        name: 'quizResults',
        builder: (context, state) {
          final id = state.uri.queryParameters['id'] ?? '';
          return QuizResultsScreen(key: ValueKey(id), attemptId: id);
        },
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
        pageBuilder: (context, state) =>
            NoTransitionPage(key: state.pageKey, child: const AiTutorScreen()),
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
        path: savedMaterials,
        name: 'savedMaterials',
        builder: (context, state) => const SavedMaterialsScreen(),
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
