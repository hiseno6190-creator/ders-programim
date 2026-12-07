
import 'package:flutter/material.dart';

void main() {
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
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF3F7FC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1976D2),
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),
      home: const MainPage(),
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

  String schoolLevel = 'Ortaokul';
  String schoolType = 'Anadolu Lisesi';
  String grade = '5. Sınıf';
  String section = 'A';
  String selectedDay = 'Pazartesi';
  String selectedLesson = 'Türkçe';

  final List<String> middleSchoolLessons = [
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

  final List<String> highSchoolLessons = [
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

  final List<String> schoolTypes = [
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

  List<String> get lessons {
    return schoolLevel == 'Ortaokul'
        ? middleSchoolLessons
        : highSchoolLessons;
  }

  void changeLevel(String value) {
    setState(() {
      schoolLevel = value;
      grade = grades.first;
      selectedLesson = lessons.first;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ders Programım',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF1976D2),
                Color(0xFF26A6C5),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.menu_book, color: Colors.white, size: 42),
              SizedBox(height: 12),
              Text(
                'Ders Programım',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Derslerinizi kolayca takip edin.',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        buildCard(
          Icons.calendar_today,
          'Bugünkü Dersler',
          'Henüz ders programı oluşturulmadı.',
        ),
        buildCard(
          Icons.notifications_active_outlined,
          'Bildirimler',
          'Ders bildirimleri ayarlardan düzenlenebilir.',
        ),
        buildCard(
          Icons.school_outlined,
          'Okul Bilgileri',
          'Okul ve öğretmen bilgilerinizi ayarlardan girin.',
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () {
            setState(() => selectedMenu = 1);
          },
          icon: const Icon(Icons.edit_calendar),
          label: const Text('Ders Programımı Oluştur'),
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
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        buildAccordion(
          index: 0,
          title: 'Saatler ve Bildirimler',
          icon: Icons.access_time,
          child: buildTimeSettings(),
        ),
        const SizedBox(height: 12),
        buildAccordion(
          index: 1,
          title: 'Ders Programı ve Sınıf Ayarları',
          icon: Icons.calendar_month,
          child: buildProgramSettings(),
        ),
      ],
    );
  }

  Widget buildAccordion({
    required int index,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    bool isOpen = openSettings == index;

    return Card(
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            leading: Icon(icon, color: const Color(0xFF1976D2)),
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            trailing: Icon(
              isOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            ),
            onTap: () {
              setState(() {
                openSettings = isOpen ? null : index;
              });
            },
          ),
          if (isOpen)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: child,
            ),
        ],
      ),
    );
  }

  Widget buildTimeSettings() {
    return Column(
      children: [
        textField('Okul Adı', 'Okulunuzun adını girin'),
        textField('Öğretmen Adı', 'Adınızı ve soyadınızı girin'),
        const Divider(),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Ders Saatleri',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
        const SizedBox(height: 8),
        const Text('Ders başlangıç ve bitiş saatleri burada düzenlenecek.'),
        const Divider(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Ders öncesi bildirimi'),
          subtitle: const Text('Dersten 1 dakika önce'),
          value: true,
          onChanged: (value) {},
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Günlük kalıcı bildirim'),
          subtitle: const Text('İlk dersten 30 dakika önce'),
          value: true,
          onChanged: (value) {},
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Titreşim'),
          value: true,
          onChanged: (value) {},
        ),
      ],
    );
  }

  Widget buildProgramSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '1. Okul Kademesi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: schoolLevel,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Okul türü',
          ),
          items: ['Ortaokul', 'Lise']
              .map((v) => DropdownMenuItem(value: v, child: Text(v)))
              .toList(),
          onChanged: (v) {
            if (v != null) changeLevel(v);
          },
        ),
        if (schoolLevel == 'Lise') ...[
          const SizedBox(height: 16),
          const Text(
            '2. Lise Türü',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: schoolType,
            isExpanded: true,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
            ),
            items: schoolTypes
                .map((v) => DropdownMenuItem(
                      value: v,
                      child: Text(v),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => schoolType = v);
            },
          ),
        ],
        const SizedBox(height: 16),
        Text(
          '${schoolLevel == 'Lise' ? '3' : '2'}. Sınıf',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: grade,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
          items: grades
              .map((v) => DropdownMenuItem(value: v, child: Text(v)))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => grade = v);
          },
        ),
        const SizedBox(height: 16),
        const Text(
          'Şube',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: section,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
          items: ['A', 'B', 'C', 'D', 'E', 'F']
              .map((v) => DropdownMenuItem(
                    value: v,
                    child: Text(v),
                  ))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => section = v);
          },
        ),
        const SizedBox(height: 16),
        const Text(
          'Ders Seçimi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: selectedLesson,
          isExpanded: true,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Ders seçin',
          ),
          items: lessons
              .map((v) => DropdownMenuItem(
                    value: v,
                    child: Text(v),
                  ))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => selectedLesson = v);
          },
        ),
        const SizedBox(height: 16),
        const Text(
          'Gün',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: selectedDay,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
          items: [
            'Pazartesi',
            'Salı',
            'Çarşamba',
            'Perşembe',
            'Cuma',
          ].map((v) => DropdownMenuItem(
                value: v,
                child: Text(v),
              )).toList(),
          onChanged: (v) {
            if (v != null) setState(() => selectedDay = v);
          },
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFE6F3FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$schoolLevel - $grade / $section\n'
            '$selectedDay - $selectedLesson',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Not: Bu ilk aşamada seçim ekranıdır. Dersleri kaydetme ve haftalık programa ekleme özelliğini sonraki adımda kuracağız.',
          style: TextStyle(color: Colors.black54, fontSize: 12),
        ),
      ],
    );
  }

  Widget buildPersonalArea() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Kişisel Alan',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        buildPersonalAccordion(
          0,
          'Notlarım',
          Icons.note_alt_outlined,
          const Text('Kişisel not ekleme alanı sonraki aşamada hazırlanacak.'),
        ),
        const SizedBox(height: 12),
        buildPersonalAccordion(
          1,
          'Dosyalarım',
          Icons.folder_outlined,
          const Text('Dosya ve klasör saklama alanı sonraki aşamada hazırlanacak.'),
        ),
      ],
    );
  }

  Widget buildPersonalAccordion(
    int index,
    String title,
    IconData icon,
    Widget child,
  ) {
    bool isOpen = openPersonal == index;

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: Icon(icon, color: const Color(0xFF1976D2)),
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            trailing: Icon(
              isOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            ),
            onTap: () {
              setState(() {
                openPersonal = isOpen ? null : index;
              });
            },
          ),
          if (isOpen)
            Padding(
              padding: const EdgeInsets.all(16),
              child: child,
            ),
        ],
      ),
    );
  }

  Widget textField(String label, String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget buildCard(IconData icon, String title, String description) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          icon,
          color: const Color(0xFF1976D2),
          size: 30,
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(description),
      ),
    );
  }
}
