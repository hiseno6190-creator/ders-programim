import 'notes_folders_page.dart';
import 'backup_restore_page.dart';
import 'app_info_dialog.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'notification_service.dart';
import 'personal_files_page.dart';
import 'daily_notification_service.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AndroidAlarmManager.initialize();
  DailyNotificationService.initialize();
  runApp(const DersProgramimApp());
}

class DersProgramimApp extends StatelessWidget {
  const DersProgramimApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Ders Programım',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1976D2),
        ),
        scaffoldBackgroundColor: const Color(0xFFF3F7FC),
      ),
      home: const MainPage(),
    );
  }
}

class ScheduleEntry {
  final String id;
  String level;
  String schoolType;
  String grade;
  String section;
  String lesson;
  String day;
  int period;

  ScheduleEntry({
    required this.id,
    required this.level,
    required this.schoolType,
    required this.grade,
    required this.section,
    required this.lesson,
    required this.day,
    required this.period,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'level': level,
        'schoolType': schoolType,
        'grade': grade,
        'section': section,
        'lesson': lesson,
        'day': day,
        'period': period,
      };

  factory ScheduleEntry.fromJson(Map<String, dynamic> json) {
    return ScheduleEntry(
      id: json['id'],
      level: json['level'],
      schoolType: json['schoolType'] ?? 'Anadolu Lisesi',
      grade: json['grade'],
      section: json['section'],
      lesson: json['lesson'],
      day: json['day'],
      period: json['period'],
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int selectedMenu = 0;
  bool showPersonalFiles = false;
  bool showNotesPage = false;
  int selectedDayIndex = DateTime.now().weekday >= 1 &&
        DateTime.now().weekday <= 5
    ? DateTime.now().weekday - 1
    : 0;
  int? openSettings;
  int? openPersonal;
  List<Map<String, String>> personalNotes = [];

  bool loading = true;
  bool preLessonNotification = true;
  bool dailyNotification = true;
  bool vibration = true;
  
  DateTime currentTime = DateTime.now();
Timer? clockTimer;
Timer? dailyNotificationTimer;
  String schoolName = '';
  String teacherName = '';
  String schoolLevel = 'Ortaokul';
  String schoolType = 'Anadolu Lisesi';
  String grade = '5. Sınıf';
  String section = 'A';

  final schoolController = TextEditingController();
  final teacherController = TextEditingController();

  List<ScheduleEntry> schedule = [];

  final days = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
  ];

  final periods = [
  '08:30 - 09:10',
  '09:30 - 10:10',
  '10:25 - 11:05',
  '11:20 - 12:00',
  '12:40 - 13:20',
  '13:35 - 14:15',
  '14:30 - 15:10',
  '15:20 - 16:00',
];

  final middleLessons = [
    'Türkçe',
    'Matematik',
    'Fen Bilimleri',
    'Sosyal Bilgiler',
    'T.C. İnkılap Tarihi ve Atatürkçülük',
    'Yabancı Dil',
    'Din Kültürü ve Ahlak Bilgisi',
    'Görsel Sanatlar',
    'Müzik',
    'Beden Eğitimi ve Spor',
    'Teknoloji ve Tasarım',
    'Bilişim Teknolojileri ve Yazılım',
    'Rehberlik ve Yönlendirme',
    'Kur’an-ı Kerim',
    'Peygamberimizin Hayatı',
    'Temel Dinî Bilgiler',
    'Robotik Kodlama',
    'Okuma Becerileri',
    'Yazarlık ve Yazma Becerileri',
    'Matematik Uygulamaları',
    'Bilim Uygulamaları',
    'Yapay Zekâ Uygulamaları',
    'Çevre Eğitimi ve İklim Değişikliği',
    'Medya Okuryazarlığı',
    'Hukuk ve Adalet',
    'Afet Bilinci',
    'Görgü Kuralları ve Nezaket',
    'Halk Oyunları',
    'Dijital Sanatlar',
  ];

  final highLessons = [
    'Türk Dili ve Edebiyatı',
    'Matematik',
    'Fizik',
    'Kimya',
    'Biyoloji',
    'Tarih',
    'Coğrafya',
    'Felsefe',
    'Psikoloji',
    'Sosyoloji',
    'Mantık',
    'Din Kültürü ve Ahlak Bilgisi',
    'İngilizce',
    'Almanca',
    'Arapça',
    'T.C. İnkılap Tarihi ve Atatürkçülük',
    'Beden Eğitimi ve Spor',
    'Görsel Sanatlar',
    'Müzik',
    'Bilgisayar Bilimi',
    'Bilişim Teknolojileri',
    'Kur’an-ı Kerim',
    'Peygamberimizin Hayatı',
    'Temel Dinî Bilgiler',
    'Astronomi ve Uzay Bilimleri',
    'Proje Tasarımı',
    'Girişimcilik',
    'Yapay Zekâ Uygulamaları',
  ];
  final elementaryLessons = [
  'Türkçe',
  'Matematik',
  'Hayat Bilgisi',
  'Fen Bilimleri',
  'Sosyal Bilgiler',
  'İngilizce',
  'Din Kültürü ve Ahlak Bilgisi',
  'Görsel Sanatlar',
  'Müzik',
  'Beden Eğitimi ve Oyun',
  'Serbest Etkinlikler',
  'Trafik Güvenliği',
  'İnsan Hakları, Yurttaşlık ve Demokrasi',
  'Rehberlik',
  'İlkokulda Yabancı Dil',
  'Bilişim Teknolojileri',
];

  final schoolTypes = [
    'Anadolu Lisesi',
    'Fen Lisesi',
    'Sosyal Bilimler Lisesi',
    'Anadolu İmam Hatip Lisesi',
    'Mesleki ve Teknik Anadolu Lisesi',
    'Güzel Sanatlar Lisesi',
    'Spor Lisesi',
    'Diğer Lise Türleri',
  ];

  List<String> get grades {
  if (schoolLevel == 'İlkokul') {
    return ['1. Sınıf', '2. Sınıf', '3. Sınıf', '4. Sınıf'];
  }
  if (schoolLevel == 'Ortaokul') {
    return ['5. Sınıf', '6. Sınıf', '7. Sınıf', '8. Sınıf'];
  }
  return ['9. Sınıf', '10. Sınıf', '11. Sınıf', '12. Sınıf'];
}

List<String> get lessons {
  if (schoolLevel == 'İlkokul') return elementaryLessons;
  if (schoolLevel == 'Ortaokul') return middleLessons;
  return highLessons;
}   
  @override
  void initState() {
    super.initState();

    clockTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (mounted) {
          setState(() {
            currentTime = DateTime.now();
          });
        }
      },
    );
dailyNotificationTimer = Timer.periodic(
  const Duration(seconds: 30),
  (timer) {
    if (mounted && !loading && dailyNotification) {
      ensureDailyNotification();
    }
  },
);
    loadData();
  }

  @override
  void dispose() {
    schoolController.dispose();
    clockTimer?.cancel();
    dailyNotificationTimer?.cancel();
    teacherController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPeriods = prefs.getStringList('periods');

if (savedPeriods != null && savedPeriods.isNotEmpty) {
  final savedCount =
      savedPeriods.length > 11 ? 11 : savedPeriods.length;

  for (int i = 0; i < savedCount && i < periods.length; i++) {
    periods[i] = savedPeriods[i];
  }

  if (savedCount > periods.length) {
    periods.addAll(
      savedPeriods.skip(periods.length).take(savedCount - periods.length),
    );
  }
}

    final savedSchedule = prefs.getString('schedule');
    if (savedSchedule != null) {
      try {
        final List decoded = jsonDecode(savedSchedule);
        schedule = decoded
            .map((item) => ScheduleEntry.fromJson(
                Map<String, dynamic>.from(item)))
            .toList();
      } catch (_) {
        schedule = [];
      }
    }

    final savedNotes = prefs.getString('personalNotes');

if (savedNotes != null) {      
    
  try {
    final List decodedNotes = jsonDecode(savedNotes);
    personalNotes = decodedNotes.map((item) {
      return Map<String, String>.from(item);
    }).toList();
  } catch (_) {
    personalNotes = [];
  }
}
    schoolName = prefs.getString('schoolName') ?? '';
    teacherName = prefs.getString('teacherName') ?? '';
    schoolLevel = prefs.getString('schoolLevel') ?? 'Ortaokul';
    schoolType = prefs.getString('schoolType') ?? 'Anadolu Lisesi';
    grade = prefs.getString('grade') ?? '5. Sınıf';
    section = prefs.getString('section') ?? 'A';

    preLessonNotification =
        prefs.getBool('preLessonNotification') ?? true;
    dailyNotification = prefs.getBool('dailyNotification') ?? true;
    vibration = prefs.getBool('vibration') ?? true;

    schoolController.text = schoolName;
    teacherController.text = teacherName;

    if (!grades.contains(grade)) grade = grades.first;

    if (mounted) {
      setState(() => loading = false);
    }
    await refreshLessonNotifications();
    await refreshDailyNotification();
  }

  Future<void> saveData() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      'schedule',
      jsonEncode(schedule.map((e) => e.toJson()).toList()),
    );
    await prefs.setStringList('periods', periods);
    await prefs.setString('schoolName', schoolName);
    await prefs.setString('teacherName', teacherName);
    await prefs.setString('schoolLevel', schoolLevel);
    await prefs.setString('schoolType', schoolType);
    await prefs.setString('grade', grade);
    await prefs.setString('section', section);
    await prefs.setBool('preLessonNotification', preLessonNotification);
    await prefs.setBool('dailyNotification', dailyNotification);
    await prefs.setBool('vibration', vibration);
  }

  Future<void> savePersonalNotes() async {
  final prefs = await SharedPreferences.getInstance();

  await prefs.setString(
    'personalNotes',
    jsonEncode(personalNotes),
  );
  }
  
  Future<void> refreshLessonNotifications() async {
  await NotificationService.scheduleNotifications(
    schedule: schedule.map((e) => e.toJson()).toList(),
    periods: periods,
    days: days,
    enabled: preLessonNotification,
    vibration: vibration,
  );
  }
  
Future<void> refreshDailyNotification() async {
  if (!dailyNotification) {
    await DailyNotificationService.stop();
    await DailyNotificationService.cancelAlarms();
    return;
  }

  await DailyNotificationService.refresh(
    schedule: schedule.map((e) => e.toJson()).toList(),
    periods: periods,
    days: days,
    vibration: vibration,
  );
}
  
Future<void> ensureDailyNotification() async {
  if (!dailyNotification || loading) return;

  await DailyNotificationService.start(
    schedule: schedule.map((e) => e.toJson()).toList(),
    periods: periods,
    days: days,
    vibration: vibration,
  );
}
  String? validatePeriodTime(
  int index,
  int startMinutes,
  int endMinutes,
) {
  if (startMinutes < 0 ||
      endMinutes >= 24 * 60 ||
      endMinutes <= startMinutes) {
    return 'Bitiş saati başlangıç saatinden sonra olmalıdır.';
  }

  for (int i = 0; i < periods.length; i++) {
    if (i == index) continue;

    final parts = periods[i].split(' - ');
    if (parts.length != 2) {
      return '${i + 1}. ders saatinin biçimi hatalı.';
    }

    final startParts = parts[0].split(':');
    final endParts = parts[1].split(':');

    if (startParts.length != 2 || endParts.length != 2) {
      return '${i + 1}. ders saatinin biçimi hatalı.';
    }

    final otherStartHour = int.tryParse(startParts[0]);
    final otherStartMinute = int.tryParse(startParts[1]);
    final otherEndHour = int.tryParse(endParts[0]);
    final otherEndMinute = int.tryParse(endParts[1]);

    if (otherStartHour == null ||
        otherStartMinute == null ||
        otherEndHour == null ||
        otherEndMinute == null) {
      return '${i + 1}. ders saatinin biçimi hatalı.';
    }

    final otherStart = otherStartHour * 60 + otherStartMinute;
    final otherEnd = otherEndHour * 60 + otherEndMinute;

    if (startMinutes < otherEnd && endMinutes > otherStart) {
      return '${i + 1}. ders saatiyle çakışma var.';
    }
  }

  return null;
  }
  Future<void> addPeriod() async {
  if (periods.length >= 11) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('En fazla 11 ders saati ekleyebilirsiniz.'),
      ),
    );
    return;
  }

  final lastParts = periods.last.split(' - ');
  final timeParts = lastParts[1].split(':');

  final lastEnd =
      int.parse(timeParts[0]) * 60 + int.parse(timeParts[1]);

  final startMinutes = lastEnd + 10;
  final endMinutes = startMinutes + 40;

  final validationError = validatePeriodTime(
    periods.length,
    startMinutes,
    endMinutes,
  );

  if (validationError != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(validationError)),
    );
    return;
  }

  String formatMinutes(int value) {
    final hour = value ~/ 60;
    final minute = value % 60;
    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
  }

  setState(() {
    periods.add(
      '${formatMinutes(startMinutes)} - ${formatMinutes(endMinutes)}',
    );
  });

  await saveData();
  await refreshLessonNotifications();
  await refreshDailyNotification(); 
}

Future<void> editPeriod(int index) async {
  final parts = periods[index].split(' - ');

  TimeOfDay parseTime(String value) {
    final p = value.split(':');
    return TimeOfDay(
      hour: int.parse(p[0]),
      minute: int.parse(p[1]),
    );
  }

  String formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  final start = await showTimePicker(
    context: context,
    initialTime: parseTime(parts[0]),
    helpText: '${index + 1}. ders başlangıç saati',
  );

  if (start == null || !mounted) return;

  final end = await showTimePicker(
    context: context,
    initialTime: parseTime(parts[1]),
    helpText: '${index + 1}. ders bitiş saati',
  );

  if (end == null || !mounted) return;

  final startMinutes = start.hour * 60 + start.minute;
  final endMinutes = end.hour * 60 + end.minute;

  final validationError = validatePeriodTime(
    index,
    startMinutes,
    endMinutes,
  );

  if (validationError != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(validationError)),
    );
    return;
  }

  setState(() {
    periods[index] = '${formatTime(start)} - ${formatTime(end)}';
  });

  await saveData();
  await refreshLessonNotifications();
  await refreshDailyNotification();
}
  void changeLevel(String value) {
    setState(() {
      schoolLevel = value;
      grade = grades.first;
    });
    saveData();
  }

  Future<void> addOrEditLesson({ScheduleEntry? existing}) async {
    String dialogLevel = existing?.level ?? schoolLevel;
    String dialogType = existing?.schoolType ?? schoolType;
    String dialogGrade = existing?.grade ?? grade;
    String dialogSection = existing?.section ?? section;
    String dialogLesson = existing?.lesson ?? lessons.first;
    String dialogDay = existing?.day ?? days.first;
    int dialogPeriod = existing?.period ?? 1;

    final customLessonController = TextEditingController();

    final result = await showDialog<ScheduleEntry>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            List<String> dialogGrades;
List<String> dialogLessons;

if (dialogLevel == 'İlkokul') {
  dialogGrades = ['1. Sınıf', '2. Sınıf', '3. Sınıf', '4. Sınıf'];
  dialogLessons = elementaryLessons;
} else if (dialogLevel == 'Ortaokul') {
  dialogGrades = ['5. Sınıf', '6. Sınıf', '7. Sınıf', '8. Sınıf'];
  dialogLessons = middleLessons;
} else {
  dialogGrades = ['9. Sınıf', '10. Sınıf', '11. Sınıf', '12. Sınıf'];
  dialogLessons = highLessons;
}
            if (!dialogGrades.contains(dialogGrade)) {
              dialogGrade = dialogGrades.first;
            }
            if (!dialogLessons.contains(dialogLesson)) {
              dialogLesson = dialogLessons.first;
            }

            return AlertDialog(
              title: Text(existing == null ? 'Programa Ders Ekle' : 'Dersi Düzenle'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        value: dialogLevel,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Okul kademesi',
                        ),
                        items: ['İlkokul', 'Ortaokul', 'Lise']
    .map((v) => DropdownMenuItem(
          value: v,
          child: Text(v),
        ))
    .toList(),
onChanged: (v) {
  if (v == null) return;
  setDialogState(() {
    dialogLevel = v;

    if (v == 'İlkokul') {
      dialogGrade = '1. Sınıf';
      dialogLesson = elementaryLessons.first;
    } else if (v == 'Ortaokul') {
      dialogGrade = '5. Sınıf';
      dialogLesson = middleLessons.first;
    } else {
      dialogGrade = '9. Sınıf';
      dialogLesson = highLessons.first;
    }
  });
},
                      ),
                      if (dialogLevel == 'Lise')
                        DropdownButtonFormField<String>(
                          value: dialogType,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Lise türü',
                          ),
                          items: schoolTypes
                              .map((v) => DropdownMenuItem(
                                    value: v,
                                    child: Text(v),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDialogState(() => dialogType = v);
                            }
                          },
                        ),
                      DropdownButtonFormField<String>(
                        value: dialogGrade,
                        decoration: const InputDecoration(labelText: 'Sınıf'),
                        items: dialogGrades
                            .map((v) => DropdownMenuItem(
                                  value: v,
                                  child: Text(v),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => dialogGrade = v);
                          }
                        },
                      ),
                      DropdownButtonFormField<String>(
                        value: dialogSection,
                        decoration: const InputDecoration(labelText: 'Şube'),
                        items: [
  'A', 'B', 'C', 'D', 'E',
  'F', 'G', 'H', 'I', 'J',
  'K', 'L', 'M', 'N', 'O',
  'P', 'Q', 'R', 'S', 'T'
]
                            .map((v) => DropdownMenuItem(
                                  value: v,
                                  child: Text(v),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => dialogSection = v);
                          }
                        },
                      ),
                      DropdownButtonFormField<String>(
                        value: dialogLesson,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Ders'),
                        items: dialogLessons
                            .map((v) => DropdownMenuItem(
                                  value: v,
                                  child: Text(v),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => dialogLesson = v);
                          }
                        },
                      ),
                      TextField(
                        controller: customLessonController,
                        decoration: const InputDecoration(
                          labelText: 'Özel ders adı (isteğe bağlı)',
                          hintText: 'Listede yoksa buraya yazın',
                        ),
                      ),
                      DropdownButtonFormField<String>(
                        value: dialogDay,
                        decoration: const InputDecoration(labelText: 'Gün'),
                        items: days
                            .map((v) => DropdownMenuItem(
                                  value: v,
                                  child: Text(v),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => dialogDay = v);
                          }
                        },
                      ),
                      DropdownButtonFormField<int>(
                        value: dialogPeriod,
                        decoration: const InputDecoration(
                          labelText: 'Ders saati',
                        ),
                        items: List.generate(periods.length, (i) => i + 1)
                            .map((v) => DropdownMenuItem(
                                  value: v,
                                  child: Text('$v. Ders  •  ${periods[v - 1]}'),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => dialogPeriod = v);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Vazgeç'),
                ),
                FilledButton(
                  onPressed: () {
                    final custom = customLessonController.text.trim();
                    final lessonName = custom.isNotEmpty
                        ? custom
                        : dialogLesson;

                    Navigator.pop(
                      dialogContext,
                      ScheduleEntry(
                        id: existing?.id ??
                            DateTime.now().microsecondsSinceEpoch.toString(),
                        level: dialogLevel,
                        schoolType: dialogType,
                        grade: dialogGrade,
                        section: dialogSection,
                        lesson: lessonName,
                        day: dialogDay,
                        period: dialogPeriod,
                      ),
                    );
                  },
                  child: const Text('Kaydet'),
                ),
              ],
            );
          },
        );
      },
    );

    customLessonController.dispose();

    if (result == null) return;

    final conflict = schedule.any((e) =>
        e.id != result.id &&
        e.day == result.day &&
        e.period == result.period);

    if (conflict) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu gün ve ders saatinde başka bir ders zaten var.'),
        ),
      );
      return;
    }

    setState(() {
      if (existing == null) {
        schedule.add(result);
      } else {
        final index = schedule.indexWhere((e) => e.id == existing.id);
        if (index != -1) schedule[index] = result;
      }
      schoolLevel = result.level;
      schoolType = result.schoolType;
      grade = result.grade;
      section = result.section;
    });

    await saveData();
    await refreshLessonNotifications();
    await refreshDailyNotification();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ders programına kaydedildi.')),
    );
  }

  Future<void> deleteLesson(ScheduleEntry entry) async {
    setState(() => schedule.removeWhere((e) => e.id == entry.id));
    await saveData();
    await refreshLessonNotifications();
    await refreshDailyNotification();
  }

  int dayNumber(String day) => days.indexOf(day);

  List<ScheduleEntry> sortedSchedule([String? day]) {
    final result = schedule
        .where((e) => day == null || e.day == day)
        .toList();
    result.sort((a, b) {
      final d = dayNumber(a.day).compareTo(dayNumber(b.day));
      return d != 0 ? d : a.period.compareTo(b.period);
    });
    return result;
  }
  Color lessonCardColor(ScheduleEntry entry) {
    final now = DateTime.now();

    if (now.weekday < 1 ||
        now.weekday > 5 ||
        entry.day != days[now.weekday - 1]) {
      return Colors.white;
    }

    final timeParts = periods[entry.period - 1].split(' - ');
    final startParts = timeParts[0].split(':');
    final endParts = timeParts[1].split(':');

    final start = int.parse(startParts[0]) * 60 +
        int.parse(startParts[1]);
    final end = int.parse(endParts[0]) * 60 +
        int.parse(endParts[1]);

    final current = now.hour * 60 + now.minute;

    if (current >= start && current < end) {
      return const Color(0xFFDCEEFF);
    }

    if (current >= end) {
      return const Color(0xFFE0F1E5);
    }

    return Colors.white;
  }
  Map<String, String> get timeStatus {
    if (currentTime.weekday < 1 || currentTime.weekday > 5) {
      return {'label': 'Bugün ders yok', 'time': ''};
    }

    final todayName = days[currentTime.weekday - 1];
    final todayLessons = sortedSchedule(todayName);

    if (todayLessons.isEmpty) {
      return {'label': 'Bugün ders yok', 'time': ''};
    }

    int toSeconds(String value) {
      final p = value.split(':');
      return int.parse(p[0]) * 3600 + int.parse(p[1]) * 60;
    }

    final firstParts = periods[todayLessons.first.period - 1].split(' - ');
    final lastParts = periods[todayLessons.last.period - 1].split(' - ');

    final firstStart = toSeconds(firstParts[0]);
    final lastEnd = toSeconds(lastParts[1]);

    final nowSeconds = currentTime.hour * 3600 +
        currentTime.minute * 60 +
        currentTime.second;

    final countdownStart = firstStart - 30 * 60;

    if (nowSeconds < countdownStart) {
      return {'label': 'Geri sayım henüz başlamadı', 'time': ''};
    }

    if (nowSeconds >= lastEnd) {
      return {'label': 'Bugünkü dersler tamamlandı', 'time': ''};
    }

    for (final entry in todayLessons) {
      final parts = periods[entry.period - 1].split(' - ');
      final start = toSeconds(parts[0]);
      final end = toSeconds(parts[1]);

      if (nowSeconds >= start && nowSeconds < end) {
        return {
          'label': 'Dersin bitmesine',
          'time': formatRemaining(end - nowSeconds),
        };
      }

      if (nowSeconds < start) {
        return {
          'label': nowSeconds < firstStart
              ? 'İlk dersin başlamasına'
              : 'Teneffüsün bitmesine',
          'time': formatRemaining(start - nowSeconds),
        };
      }
    }

    return {'label': 'Bugünkü dersler tamamlandı', 'time': ''};
  }

  String formatRemaining(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${remainingSeconds.toString().padLeft(2, '0')}';
    }

    return '${minutes.toString().padLeft(2, '0')}:'
        '${remainingSeconds.toString().padLeft(2, '0')}';
  }

    
  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: selectedMenu == 2 &&
        (showPersonalFiles || showNotesPage)
    ? null
    : AppBar(
        title: const Text(
          'Ders Programım',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        
        centerTitle: true,
        actions: selectedMenu == 0
            ? []
            : [
                IconButton(
                  tooltip: 'Bu bölüm hakkında bilgi',
                  icon: const Icon(Icons.help_outline),
                  onPressed: () {
                    AppInfoDialog.show(
                      context,
                      title: selectedMenu == 1
                          ? 'Ayarlar Nasıl Kullanılır?'
                          : 'Kişisel Alan Nasıl Kullanılır?',
                      items: selectedMenu == 1
                          ? [
                              'Okul adı ve öğretmen adı alanlarına bilgilerinizi yazabilirsiniz. Bu bilgiler uygulamada görüntülenir.',
                              'Yedekleme ve Geri Yükleme bölümünden uygulama verilerinizi yedekleyebilir veya daha önce aldığınız yedeği geri yükleyebilirsiniz.',
                              'Saatler ve Bildirimler bölümünden ders saatlerini düzenleyebilir, yeni ders saatleri ekleyebilir ve bildirim tercihlerinizi belirleyebilirsiniz.',
                              'Ders Programı ve Sınıf Ayarları bölümünden okul kademesini, lise türünü, sınıfı ve şubeyi seçebilirsiniz.',
                              'Programa Ders Ekle düğmesiyle gün, ders saati ve ders bilgilerini seçerek programınıza ders ekleyebilirsiniz.',
                              'Kayıtlı dersleri menülerinden düzenleyebilir veya silebilirsiniz. Yaptığınız ayarlar otomatik olarak kaydedilir.',
                            ]
                          : [
                              'Kişisel Alan, kişisel dosyalarınızı ve notlarınızı bir arada yönetmenizi sağlar.',
                              'Dosyalarım bölümünden telefonunuzdaki dosyaları uygulamaya ekleyebilir, klasörler oluşturabilir ve içeriklerinizi düzenleyebilirsiniz.',
                              'Notlarım bölümünden notlar oluşturabilir, klasörler içinde düzenleyebilir ve önemli öğeleri sabitleyebilirsiniz.',
                              'Dosya, klasör ve notlarınızı ilgili bölümün menüsündeki taşıma ve sıralama seçenekleriyle düzenleyebilirsiniz.',
                            ],
                    );
                  },
                ),
              ],
      ),

     body: selectedMenu == 2 && showPersonalFiles
    ? PersonalFilesPage(
        onBack: () {
          setState(() {
            showPersonalFiles = false;
          });
        },
      )
    : selectedMenu == 2 && showNotesPage
        ? NotesFoldersPage(
            onBack: () {
              setState(() {
                showNotesPage = false;
              });
            },
          )
        : IndexedStack(
            index: selectedMenu,
            children: [
              buildHome(),
              buildSettings(),
              buildPersonalArea(),
            ],
          ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedMenu,
        onDestinationSelected: (index) {
  setState(() {
    selectedMenu = index;
    showPersonalFiles = false;
    showNotesPage = false;
  });
},
   
        indicatorColor: const Color(0xFFE3F2FD),
        
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? const Color(0xFF1976D2)
                : Colors.grey,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.bold
                : FontWeight.normal,
          ),
        ),
        
        destinations: const [
  NavigationDestination(
    icon: Icon(Icons.home_outlined, color: Colors.grey),
    selectedIcon: Icon(
      Icons.home,
      color: Color(0xFF1976D2),
    ),
    label: 'Ana sayfa',
  ),
  NavigationDestination(
    icon: Icon(Icons.settings_outlined, color: Colors.grey),
    selectedIcon: Icon(
      Icons.settings,
      color: Color(0xFF1976D2),
    ),
    label: 'Ayarlar',
  ),
  NavigationDestination(
    icon: Icon(Icons.folder_open_outlined, color: Colors.grey),
    selectedIcon: Icon(
      Icons.folder,
      color: Color(0xFF1976D2),
    ),
    label: 'Kişisel alan',
  ),
],
      ),
    );
  }

  Widget buildHome() {
    final today = DateTime.now().weekday;
    final todayName = today >= 1 && today <= 5 ? days[today - 1] : '';

    final todayLessons =
        todayName.isEmpty ? <ScheduleEntry>[] : sortedSchedule(todayName);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1976D2), Color(0xFF26A6C5)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              LayoutBuilder(
                builder: (context, constraints) {
                  const teacherStyle = TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  );

                  final availableTextWidth =
                      constraints.maxWidth - 58 - 12;

                  final teacherPainter = TextPainter(
                    text: TextSpan(
                      text: teacherName,
                      style: teacherStyle,
                    ),
                    maxLines: 1,
                    textDirection: Directionality.of(context),
                  )..layout(maxWidth: availableTextWidth);

                  final teacherFits =
                      teacherName.isEmpty ||
                      !teacherPainter.didExceedMaxLines;

                  return Column(
                    children: [
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/ders_programim_icon.png',
                              width: 58,
                              height: 58,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  schoolName.isEmpty
                                      ? 'Ders Programım'
                                      : schoolName,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (teacherFits)
                                  Text(
                                    teacherName.isEmpty
                                        ? 'Derslerinizi takip edin.'
                                        : teacherName,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: teacherStyle,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (!teacherFits)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: SizedBox(
                            width: double.infinity,
                            child: Text(
                              teacherName,
                              textAlign: TextAlign.center,
                              style: teacherStyle,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),

              
                            const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    todayName.isEmpty ? 'Hafta sonu' : todayName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${currentTime.hour.toString().padLeft(2, '0')}:'
                    '${currentTime.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      timeStatus['label'] ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Text(
                    timeStatus['time'] ?? '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        
Container(
  margin: const EdgeInsets.only(bottom: 4),
  decoration: BoxDecoration(
    color: Colors.blue.shade50,
    borderRadius: BorderRadius.circular(10),
  ),
  child: SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: Row(
    children: List.generate(days.length, (index) {
      final selected = selectedDayIndex == index;

            return Padding(
        padding: const EdgeInsets.only(right: 2),
        child: GestureDetector(
          onTap: () {
            setState(() {
              selectedDayIndex = index;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 6,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFF1976D2)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              days[index],
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : Colors.blueGrey,
              ),
            ),
          ),
        ),
      );
    }),
  ),
  ),
),

        const SizedBox(height: 4),
if (sortedSchedule(days[selectedDayIndex]).isEmpty)
  const Card(
    child: ListTile(
      title: Text('Bugün için ders eklenmemiş.'),
    ),
  ),
...sortedSchedule(days[selectedDayIndex]).map(
  (entry) => Card(
    color: lessonCardColor(entry),
    elevation: 1,
    child: ListTile(
      title: Text(
        entry.lesson,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${entry.period}. Ders • ${entry.grade} ${entry.section}',
      ),
      trailing: Text(periods[entry.period - 1]),
    ),
  ),
),
const SizedBox(height: 24),
const Padding(
  padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
  child: Text(
    'Bu uygulama Bilgisayar ve Öğretim Teknolojileri Öğretmeni Hüseyin Yapıcı tarafından yazılmıştır. Dilediğiniz gibi bu uygulamayı kullanabilir ve arkadaşlarınıza önerebilirsiniz.',
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: 12,
      color: Colors.grey,
      height: 1.4,
    ),
  ),
),
      ],
    );
  }

  Widget buildSettings() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Ayarlar',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        
        
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: Colors.blue,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: schoolController,
                  decoration: const InputDecoration(
                    labelText: 'Okul adı',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    schoolName = value;
                    saveData();
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: teacherController,
                  decoration: const InputDecoration(
                    labelText: 'Öğretmen adı',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    teacherName = value;
                    saveData();
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
                Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.blue, width: 2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: const Icon(
              Icons.backup_rounded,
              color: Colors.blue,
            ),
            title: const Text(
              'Yedekleme ve Geri Yükleme',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text(
              'Verilerinizi yedekleyin veya geri yükleyin.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                                    builder: (context) => BackupRestorePage(
                    onRestored: () async {
                      await loadData();
                    },
                    onNavigationSelected: (index) {
                      Navigator.pop(context);

                      setState(() {
                        selectedMenu = index;
                        showPersonalFiles = false;
                        showNotesPage = false;
                      });
                    },
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
                Card(
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
  color: openSettings == 0
      ? Colors.green.withOpacity(0.06)
      : Colors.transparent,
  border: Border.all(
    color: openSettings == 0
        ? Colors.green
        : Colors.blue,
    width: 2,
  ),
  borderRadius: BorderRadius.circular(12),
),
                child: Column(
                  children: [
              ListTile(
                leading: const Icon(
  Icons.access_time,
  color: Colors.blue,
),
                title: const Text(
                  'Saatler ve Bildirimler',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: Icon(
                  openSettings == 0
                      ? Icons.expand_less
                      : Icons.expand_more,
                ),
                onTap: () {
                  setState(() {
                    openSettings = openSettings == 0 ? null : 0;
                  });
                },
              ),
              if (openSettings == 0)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      
                      const SizedBox(height: 16),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Ders Saatleri',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      ...List.generate(
  periods.length,
  (index) => ListTile(
    dense: true,
    leading: CircleAvatar(
      radius: 14,
      child: Text('${index + 1}'),
    ),
    title: Text(periods[index]),
    trailing: IconButton(
      icon: const Icon(Icons.edit_outlined),
      tooltip: 'Saati değiştir',
      onPressed: () => editPeriod(index),
    ),
  ),
),
                      if (periods.length < 11)
  Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: OutlinedButton.icon(
      onPressed: addPeriod,
      icon: const Icon(Icons.add),
      label: const Text('Ders saati ekle'),
    ),
  ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Dersten 1 dakika önce bildirim'),
                        value: preLessonNotification,
                        onChanged: (value) async {
  setState(() {
    preLessonNotification = value;
  });
  await saveData();
  await refreshLessonNotifications();
},
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Günlük ders bildirimi'),
                        value: dailyNotification,
                        onChanged: (value) async {
  setState(() {
    dailyNotification = value;
  });
  await saveData();
  await refreshDailyNotification();
},
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Titreşim'),
                        value: vibration,
                        onChanged: (value) async {
  setState(() {
    vibration = value;
  });
  await saveData();
  await refreshLessonNotifications();
  await refreshDailyNotification();
},
                      ),
                  

                      
                      
                    ],
                  ),
                ),
              ],
            ),
          ),
              const Divider(height: 1),
                       Container(
                decoration: BoxDecoration(
  color: openSettings == 1
      ? Colors.green.withOpacity(0.06)
      : Colors.transparent,
  border: Border.all(
    color: openSettings == 1
        ? Colors.green
        : Colors.blue,
    width: 2,
  ),
  borderRadius: BorderRadius.circular(12),
),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
  Icons.calendar_month,
  color: Colors.blue,
),
                      title: const Text(
                        'Ders Programı ve Sınıf Ayarları',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      trailing: Icon(
                        openSettings == 1
                            ? Icons.expand_less
                            : Icons.expand_more,
                      ),
                      onTap: () {
                        setState(() {
                          openSettings =
                              openSettings == 1 ? null : 1;
                        });
                      },
                    ),
                    if (openSettings == 1)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
              
                      DropdownButtonFormField<String>(
                        value: schoolLevel,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Okul kademesi',
                          border: OutlineInputBorder(),
                        ),
                        items: ['İlkokul', 'Ortaokul', 'Lise']
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) changeLevel(value);
                        },
                      ),
                      if (schoolLevel == 'Lise') ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: schoolType,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Lise türü',
                            border: OutlineInputBorder(),
                          ),
                          items: schoolTypes
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value),
                                ),
                              )
                              .toList(),
                                                    onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                schoolType = value;
                              });
                              saveData();
                            }
                          },
                        ),
                      ],
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: grades.contains(grade) ? grade : grades.first,
                        decoration: const InputDecoration(
                          labelText: 'Sınıf',
                          border: OutlineInputBorder(),
                        ),
                        items: grades
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => grade = value);
                            saveData();
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: section,
                        decoration: const InputDecoration(
                          labelText: 'Şube',
                          border: OutlineInputBorder(),
                        ),
                        items: [
  'A', 'B', 'C', 'D', 'E',
  'F', 'G', 'H', 'I', 'J',
  'K', 'L', 'M', 'N', 'O',
  'P', 'Q', 'R', 'S', 'T'
]
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => section = value);
                            saveData();
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => addOrEditLesson(),
                        icon: const Icon(Icons.add),
                        label: const Text('Programa Ders Ekle'),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Kayıtlı Dersler',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      if (schedule.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('Henüz ders eklenmedi.'),
                        ),
                      ...sortedSchedule().map(
                        (entry) => Card(
                          child: ListTile(
                            title: Text(entry.lesson),
                            subtitle: Text(
                              '${entry.day} • ${entry.period}. Ders • ${entry.grade} ${entry.section}',
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') {
                                  addOrEditLesson(existing: entry);
                                } else if (value == 'delete') {
                                  deleteLesson(entry);
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Düzenle'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Sil'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
       ],
      ),
     ),
    ],
  );
}

Future<void> editPersonalNote({int? index}) async {
  final titleController = TextEditingController(
    text: index == null ? '' : personalNotes[index]['title'] ?? '',
  );
  final contentController = TextEditingController(
    text: index == null ? '' : personalNotes[index]['content'] ?? '',
  );

  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(index == null ? 'Yeni Not' : 'Notu Düzenle'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Not başlığı',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: contentController,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Not içeriği',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () {
            if (titleController.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Not başlığı boş bırakılamaz.'),
                ),
              );
              return;
            }
            Navigator.pop(dialogContext, true);
          },
          child: const Text('Kaydet'),
        ),
      ],
    ),
  );

  if (result == true) {
    final note = {
      'title': titleController.text.trim(),
      'content': contentController.text.trim(),
    };

    setState(() {
      if (index == null) {
        personalNotes.add(note);
      } else {
        personalNotes[index] = note;
      }
    });

    await savePersonalNotes();
  }

  titleController.dispose();
  contentController.dispose();
}

Future<void> deletePersonalNote(int index) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Not silinsin mi?'),
      content: const Text('Bu not kalıcı olarak silinecek.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Sil'),
        ),
      ],
    ),
  );

  if (confirm == true) {
    setState(() {
      personalNotes.removeAt(index);
    });
    await savePersonalNotes();
  }
}
  
  
Widget buildPersonalArea() {
  return ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'Kişisel Alan',
        style: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.blue, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: ListTile(
          leading: const Icon(
            Icons.folder_outlined,
            color: Colors.blue,
          ),
          title: const Text('Dosyalarım'),
          subtitle: const Text(
            'Dosya ve klasörlerinizi düzenleyin.',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            setState(() {
              showPersonalFiles = true;
              showNotesPage = false;
            });
          },
        ),
      ),
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.blue, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: ListTile(
          leading: const Icon(
            Icons.note_alt_outlined,
            color: Colors.blue,
          ),
          title: const Text('Notlarım'),
          subtitle: const Text(
            'Klasör ve notlarınızı düzenleyin.',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            setState(() {
              showNotesPage = true;
              showPersonalFiles = false;
            });
          },
        ),
      ),
    ],
  );
}
}
  

      
