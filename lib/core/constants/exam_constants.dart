/// Domain constants for PhaseCue Indian competitive, academic, and professional exams.
abstract final class ExamConstants {
  static const List<String> defaultCategories = [
    'UPSC',
    'SSC',
    'Banking',
    'Railway',
    'State PSC',
    'Defence',
    'Police Recruitment',
    'Teaching',
    'Central Govt',
    'State Govt',
    'Entrance Exam',
    'University Exam',
    'Professional / Other',
  ];

  static const Map<String, String> categoryKeys = {
    'UPSC': 'cat_upsc',
    'SSC': 'cat_ssc',
    'Banking': 'cat_banking',
    'Railway': 'cat_railway',
    'State PSC': 'cat_statePsc',
    'Defence': 'cat_defence',
    'Police Recruitment': 'cat_policeRecruitment',
    'Teaching': 'cat_teaching',
    'Central Govt': 'cat_centralGovt',
    'State Govt': 'cat_stateGovt',
    'Entrance Exam': 'cat_entranceExam',
    'University Exam': 'cat_universityExam',
    'Professional / Other': 'cat_professionalOther',
  };

  static const List<String> defaultExamTypes = [
    'Preliminary (Tier I)',
    'Main (Tier II)',
    'Single Stage CBT',
    'Written Examination',
    'Combined Competitive',
    'Departmental Exam',
    'Interview / Personality Test',
    'Skill / Typing Test',
    'Physical (PET / PST)',
    'Entrance Test',
    'Semester / Annual',
  ];

  static const Map<String, String> examTypeKeys = {
    'Preliminary (Tier I)': 'type_preliminaryTier1',
    'Main (Tier II)': 'type_mainTier2',
    'Single Stage CBT': 'type_singleStageCbt',
    'Written Examination': 'type_writtenExam',
    'Combined Competitive': 'type_combinedCompetitive',
    'Departmental Exam': 'type_departmentalExam',
    'Interview / Personality Test': 'type_interviewPersonality',
    'Skill / Typing Test': 'type_skillTypingTest',
    'Physical (PET / PST)': 'type_physicalPetPst',
    'Entrance Test': 'type_entranceTest',
    'Semester / Annual': 'type_semesterAnnual',
  };

  static const List<String> examStatuses = [
    'confirmed',
    'tentative',
    'dateAwaited',
    'upcoming',
    'ongoing',
    'postponed',
    'completed',
    'cancelled',
  ];

  static const List<String> priorities = [
    'low',
    'medium',
    'high',
    'critical',
  ];

  /// Default optional stage templates (user may select, edit, reorder, or create custom stages).
  static const List<String> defaultStageTemplates = [
    'officialNotification',
    'applicationStart',
    'applicationDeadline',
    'applicationCorrection',
    'admitCardRelease',
    'preliminaryExam',
    'mainExam',
    'physicalTest',
    'skillTest',
    'interview',
    'documentVerification',
    'medicalExam',
    'finalMeritList',
    'finalResult',
  ];

  static const List<String> resourceTypes = [
    'officialNotificationPdf',
    'advertisementPdf',
    'recruitmentAdvertisement',
    'officialWebsite',
    'applicationForm',
    'admitCardLink',
    'syllabusPdf',
    'examPatternPdf',
    'previousYearPaper',
    'answerKey',
    'resultPdf',
    'meritListPdf',
    'correctionNotice',
    'postponementNotice',
    'otherDocument',
  ];

  static const List<String> documentCategories = [
    'officialNotification',
    'advertisement',
    'applicationForm',
    'admitCard',
    'identityProof',
    'photograph',
    'signature',
    'certificates',
    'syllabus',
    'previousPapers',
    'answerKeys',
    'results',
    'otherDocuments',
  ];

  static const List<String> reminderCategories = [
    'applicationStart',
    'applicationDeadline',
    'applicationCorrection',
    'admitCardRelease',
    'examDay',
    'reportingTime',
    'examStage',
    'interview',
    'documentVerification',
    'result',
    'custom',
  ];

  static const List<int> reminderOffsetDaysPresets = [30, 15, 7, 3, 1, 0];

  static const List<String> widgetTypes = [
    'singleCountdown',
    'top5Upcoming',
    'nextExamCountdown',
    'multiExamList',
    'calendarWidget',
    'stageProgress',
    'applicationDeadline',
    'admitCardCountdown',
    'detailedCountdown',
    'examStatusSummary',
  ];

  static const List<String> widgetSizes = ['small', 'medium', 'large'];

  static const List<String> widgetLayoutStyles = [
    'card',
    'compact',
    'minimal',
    'detailed',
  ];

  static const List<String> countdownFormats = [
    'days',
    'daysHours',
    'daysHoursMinutes',
    'daysHoursMinutesSeconds',
    'monthsDays',
    'nextStage',
  ];
}
