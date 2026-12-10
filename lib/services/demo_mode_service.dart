import '../data/db/database_helper.dart';
import '../data/models/calendar_event.dart';
import '../data/models/exam.dart';
import '../data/models/exam_resource.dart';
import '../data/models/exam_result.dart';
import '../data/models/exam_stage.dart';
import '../data/models/note_item.dart';
import '../data/models/reminder_item.dart';
import '../data/models/study_task.dart';
import '../data/models/widget_config.dart';
import '../data/repositories/phasecue_repository.dart';

/// Creates a completely isolated in-memory demonstration database.
/// Never touches or preloads records into the user's real SQLite database.
class DemoModeService {
  static Future<({DatabaseHelper helper, PhaseCueRepository repo})>
      createDemoEnvironment() async {
    final helper = DatabaseHelper(inMemory: true);
    final repo = PhaseCueRepository(helper);
    final now = DateTime.now();

    final exam1 = Exam(
      id: 'demo_exam_1',
      name: 'State Civil Services Examination',
      organization: 'State PSC',
      department: 'Administrative Services',
      category: 'State PSC',
      examType: 'Preliminary (Tier I)',
      advtNumber: 'ADVT-2026/04',
      notificationNumber: 'NOTIF-PSC-118',
      description: 'Combined State/Upper Subordinate Services Preliminary & Mains cycle.',
      officialWebsite: 'https://upsc.gov.in',
      appStartDate: now.subtract(const Duration(days: 25)),
      appLastDate: now.add(const Duration(days: 12)),
      examDate: now.add(const Duration(days: 42)),
      reportingTime: '08:30 AM',
      examTime: '09:30 AM - 11:30 AM',
      venue: 'Central Examination Center Block A',
      city: 'Lucknow',
      status: 'confirmed',
      priority: 'critical',
      isOfficialDate: true,
      isFavorite: true,
      personalNotes: 'Focus on Polity, Modern History and State GK revision.',
      customFields: const {'Post Code': 'GEN-01', 'Vacancies': '420'},
      createdAt: now.subtract(const Duration(days: 30)),
      updatedAt: now,
    );

    final exam2 = Exam(
      id: 'demo_exam_2',
      name: 'Combined Graduate Level (Tier I)',
      organization: 'SSC',
      department: 'Central Ministries & Departments',
      category: 'SSC',
      examType: 'Single Stage CBT',
      advtNumber: 'SSC-CGL-2026',
      appStartDate: now.subtract(const Duration(days: 15)),
      appLastDate: now.add(const Duration(days: 19)),
      examDate: now.add(const Duration(days: 68)),
      reportingTime: '07:45 AM',
      examTime: '09:00 AM - 10:00 AM',
      venue: 'Digital Ion Zone Sector 5',
      city: 'New Delhi',
      status: 'tentative',
      priority: 'high',
      isOfficialDate: false,
      createdAt: now.subtract(const Duration(days: 20)),
      updatedAt: now,
    );

    final exam3 = Exam(
      id: 'demo_exam_3',
      name: 'Probationary Officer Recruitment',
      organization: 'IBPS',
      department: 'Public Sector Banks',
      category: 'Banking',
      examType: 'Preliminary (Tier I)',
      advtNumber: 'CRP-PO/MT-XVI',
      appLastDate: now.add(const Duration(days: 28)),
      examDate: now.add(const Duration(days: 86)),
      status: 'upcoming',
      priority: 'high',
      isOfficialDate: true,
      createdAt: now.subtract(const Duration(days: 12)),
      updatedAt: now,
    );

    final exam4 = Exam(
      id: 'demo_exam_4',
      name: 'Technical Grade Recruitment',
      organization: 'RRB',
      department: 'Indian Railways',
      category: 'Railway',
      examType: 'Written Examination',
      advtNumber: 'CEN-02/2026',
      examDate: now.add(const Duration(days: 93)),
      status: 'dateAwaited',
      priority: 'medium',
      isOfficialDate: false,
      createdAt: now.subtract(const Duration(days: 8)),
      updatedAt: now,
    );

    final exam5 = Exam(
      id: 'demo_exam_5',
      name: 'Combined Defence Services',
      organization: 'UPSC',
      department: 'Ministry of Defence',
      category: 'Defence',
      examType: 'Written Examination',
      examDate: now.add(const Duration(days: 108)),
      status: 'tentative',
      priority: 'medium',
      isOfficialDate: false,
      createdAt: now.subtract(const Duration(days: 5)),
      updatedAt: now,
    );

    final exam6 = Exam(
      id: 'demo_exam_6',
      name: 'Junior Assistant Qualification',
      organization: 'State Board',
      category: 'State Govt',
      examType: 'Skill / Typing Test',
      examDate: now.subtract(const Duration(days: 18)),
      status: 'completed',
      priority: 'low',
      isOfficialDate: true,
      createdAt: now.subtract(const Duration(days: 90)),
      updatedAt: now.subtract(const Duration(days: 15)),
    );

    await repo.upsertExam(
      exam1,
      stages: [
        ExamStage(
          id: 'demo_st_1',
          examId: exam1.id,
          title: 'Official Notification',
          stageOrder: 0,
          stageDate: now.subtract(const Duration(days: 30)),
          isCompleted: true,
          completedAt: now.subtract(const Duration(days: 30)),
          isOfficialDate: true,
          createdAt: now,
        ),
        ExamStage(
          id: 'demo_st_2',
          examId: exam1.id,
          title: 'Application Period',
          stageOrder: 1,
          stageDate: now.add(const Duration(days: 12)),
          isCompleted: true,
          completedAt: now.subtract(const Duration(days: 10)),
          isOfficialDate: true,
          createdAt: now,
        ),
        ExamStage(
          id: 'demo_st_3',
          examId: exam1.id,
          title: 'Admit Card Release',
          stageOrder: 2,
          stageDate: now.add(const Duration(days: 30)),
          isOfficialDate: false,
          createdAt: now,
        ),
        ExamStage(
          id: 'demo_st_4',
          examId: exam1.id,
          title: 'Preliminary Examination',
          stageOrder: 3,
          stageDate: exam1.examDate,
          stageTime: '09:30 AM',
          venue: exam1.venue,
          isOfficialDate: true,
          createdAt: now,
        ),
        ExamStage(
          id: 'demo_st_5',
          examId: exam1.id,
          title: 'Main Examination',
          stageOrder: 4,
          stageDate: now.add(const Duration(days: 130)),
          isOfficialDate: false,
          createdAt: now,
        ),
        ExamStage(
          id: 'demo_st_6',
          examId: exam1.id,
          title: 'Interview',
          stageOrder: 5,
          stageDate: now.add(const Duration(days: 190)),
          isOfficialDate: false,
          createdAt: now,
        ),
      ],
    );

    for (final e in [exam2, exam3, exam4, exam5, exam6]) {
      await repo.upsertExam(e);
    }

    await repo.upsertResource(
      ExamResource(
        id: 'demo_res_1',
        examId: exam1.id,
        stageId: 'demo_st_1',
        title: 'Official Notification & Syllabus PDF',
        resourceType: 'officialNotificationPdf',
        sourceProvider: 'googleDrive',
        url: 'https://drive.google.com/file/d/example-demo-syllabus/view',
        description: 'Sample Google Drive syllabus reference link.',
        availabilityStatus: 'onlineLink',
        isFavorite: true,
        dateAdded: now,
      ),
    );

    await repo.upsertReminder(
      ReminderItem(
        id: 'demo_rem_1',
        examId: exam1.id,
        title: 'Application Last Date Reminder',
        category: 'applicationDeadline',
        scheduledAt: now.add(const Duration(days: 5, hours: 9)),
        offsetDays: 7,
        isEnabled: true,
        notificationId: 9001,
        createdAt: now,
      ),
    );

    await repo.upsertStudyTask(
      StudyTask(
        id: 'demo_task_1',
        examId: exam1.id,
        title: 'Polity — Fundamental Rights Revision',
        topic: 'Indian Polity',
        taskType: 'daily_plan',
        dueDate: now,
        durationMinutes: 120,
        isCompleted: true,
        priority: 'high',
        createdAt: now,
      ),
    );
    await repo.upsertStudyTask(
      StudyTask(
        id: 'demo_task_2',
        examId: exam1.id,
        title: 'Current Affairs Monthly Digest',
        topic: 'General Awareness',
        taskType: 'daily_plan',
        dueDate: now,
        durationMinutes: 60,
        isCompleted: false,
        priority: 'medium',
        createdAt: now,
      ),
    );
    await repo.upsertNote(
      NoteItem(
        id: 'demo_note_1',
        examId: exam1.id,
        title: 'Negative Marking & Strategy Checklist',
        content: '1/3rd negative marking. Target 105+ accurate attempts in Paper I.',
        tags: const ['Strategy', 'Prelims'],
        isPinned: true,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await repo.upsertResult(
      ExamResult(
        id: 'demo_res_score_1',
        examId: exam6.id,
        stageName: 'Written & Typing Test',
        examDate: exam6.examDate,
        totalScore: 158.5,
        maxScore: 200,
        cutoffScore: 146.0,
        rankText: 'AIR 214',
        qualificationStatus: 'qualified',
        meritStatus: 'Selected in Final Merit',
        sectionScores: const [
          SectionScore(name: 'Reasoning', score: 44, maxScore: 50),
          SectionScore(name: 'Quantitative', score: 41.5, maxScore: 50),
          SectionScore(name: 'General Awareness', score: 36, maxScore: 50),
          SectionScore(name: 'English', score: 37, maxScore: 50),
        ],
        createdAt: now,
      ),
    );

    await repo.upsertCalendarEvent(
      CalendarEvent(
        id: 'demo_cal_1',
        examId: exam1.id,
        title: 'Mock Test Full Length #01',
        eventType: 'custom',
        eventDate: now.add(const Duration(days: 3)),
        eventTime: '10:00 AM',
        createdAt: now,
      ),
    );

    await repo.upsertWidgetConfig(
      WidgetConfig(
        id: 'demo_widget_1',
        widgetType: 'top5Upcoming',
        title: 'Top 5 Upcoming Exams',
        size: 'large',
        examIds: [exam1.id, exam2.id, exam3.id],
        createdAt: now,
        updatedAt: now,
      ),
    );

    return (helper: helper, repo: repo);
  }
}
