
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
  int? openSettings;
  int? openPersonal;

  bool loading = true;
  bool preLessonNotification = true;
  bool dailyNotification = true;
  bool vibration = true;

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
    '13:30 - 14:10',
    '14:20 - 15:00',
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
    if (schoolLevel == 'Ortaokul') {
      return ['5. Sınıf', '6. Sınıf', '7. Sınıf', '8. Sınıf'];
    }
    return ['9. Sınıf', '10. Sınıf', '11. Sınıf', '12. Sınıf'];
  }

  List<String> get lessons =>
      schoolLevel == 'Ortaokul' ? middleLessons : highLessons;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    schoolController.dispose();
    teacherController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    final prefs = await SharedPreferences.getInstance();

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
  }

  Future<void> saveData() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      'schedule',
      jsonEncode(schedule.map((e) => e.toJson()).toList()),
    );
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
            List<String> dialogGrades = dialogLevel == 'Ortaokul'
                ? ['5. Sınıf', '6. Sınıf', '7. Sınıf', '8. Sınıf']
                : ['9. Sınıf', '10. Sınıf', '11. Sınıf', '12. Sınıf'];

            List<String> dialogLessons =
                dialogLevel == 'Ortaokul' ? middleLessons : highLessons;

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
                        items: ['Ortaokul', 'Lise']
                            .map((v) => DropdownMenuItem(
                                  value: v,
                                  child: Text(v),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setDialogState(() {
                            dialogLevel = v;
                            dialogGrade = v == 'Ortaokul'
                                ? '5. Sınıf'
                                : '9. Sınıf';
                            dialogLesson = v == 'Ortaokul'
                                ? middleLessons.first
                                : highLessons.first;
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
                        items: ['A', 'B', 'C', 'D', 'E', 'F']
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
                        items: List.generate(7, (i) => i + 1)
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

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ders programına kaydedildi.')),
    );
  }

  Future<void> deleteLesson(ScheduleEntry entry) async {
    setState(() => schedule.removeWhere((e) => e.id == entry.id));
    await saveData();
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

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ders Programım',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: IndexedStack(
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
          setState(() => selectedMenu = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Ana sayfa',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Ayarlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_open_outlined),
            selectedIcon: Icon(Icons.folder),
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
              const Icon(Icons.menu_book, color: Colors.white, size: 42),
              const SizedBox(height: 12),
              const Text(
                'Ders Programım',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                teacherName.isEmpty ? 'Derslerinizi takip edin.' : teacherName,
                style: const TextStyle(color: Colors.white70),
              ),
              if (schoolName.isNotEmpty)
                Text(
      
