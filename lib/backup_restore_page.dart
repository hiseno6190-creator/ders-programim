import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'app_info_dialog.dart';
import 'app_info_dialog.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BackupRestorePage extends StatefulWidget {
  final Future<void> Function()? onRestored;
  final ValueChanged<int>? onNavigationSelected;

  const BackupRestorePage({
    super.key,
    this.onRestored,
    this.onNavigationSelected,
  });

  @override
  State<BackupRestorePage> createState() => _BackupRestorePageState();
}

class _BackupRestorePageState extends State<BackupRestorePage> {
  bool working = false;

  static const List<String> preferenceKeys = [
    'schedule',
    'periods',
    'schoolName',
    'teacherName',
    'schoolLevel',
    'schoolType',
    'grade',
    'section',
    'preLessonNotification',
    'dailyNotification',
    'vibration',
    'personalNotes',
    'personalNoteFolders',
  ];

  Future<Map<String, dynamic>> _readSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final result = <String, dynamic>{};

    for (final key in preferenceKeys) {
      result[key] = prefs.get(key);
    }

    return result;
  }

  
  Future<void> createBackup() async {
    if (working) return;

    setState(() => working = true);

    try {
      final settings = await _readSettings();
      final documents = await getApplicationDocumentsDirectory();
      final root = Directory('${documents.path}/personal_files');

      final directories = <String>[];

      final temp = await getTemporaryDirectory();
      final date = DateTime.now();
      final stamp =
          '${date.year}${date.month.toString().padLeft(2, '0')}'
          '${date.day.toString().padLeft(2, '0')}_'
          '${date.hour.toString().padLeft(2, '0')}'
          '${date.minute.toString().padLeft(2, '0')}';

      final backupFile = File(
        '${temp.path}/Ders_Programim_$stamp.dpbackup',
      );

      final encoder = ZipFileEncoder();
      var encoderCreated = false;

      try {
        encoder.create(backupFile.path);
        encoderCreated = true;

                // Dosyaları tek tek ZIP dosyasına aktar.
        if (await root.exists()) {
          await for (final entity
              in root.list(recursive: true, followLinks: false)) {

            // Sembolik bağlantılara izin verilmez.
            if (entity is Link) {
              throw FormatException(
                'Yedekleme sırasında sembolik bağlantı tespit edildi.',
              );
            }

            if (entity is Directory) {
              final relative = entity.path
                  .substring(root.path.length)
                  .replaceAll('\\', '/')
                  .replaceFirst(RegExp(r'^/'), '');

              directories.add(relative);
            } else if (entity is File) {
              final relative = entity.path
                  .substring(root.path.length)
                  .replaceAll('\\', '/')
                  .replaceFirst(RegExp(r'^/'), '');

              await encoder.addFile(
                entity,
                'personal_files/$relative',
              );
            }
          }
        }

        final manifest = {
          'format': 'ders_programim_backup',
          'version': 1,
          'createdAt': DateTime.now().toIso8601String(),
          'directories': directories,
        };

        final manifestBytes = utf8.encode(jsonEncode(manifest));
        final settingsBytes = utf8.encode(jsonEncode(settings));

        encoder.addArchiveFile(
          ArchiveFile(
            'manifest.json',
            manifestBytes.length,
            manifestBytes,
          ),
        );

        encoder.addArchiveFile(
          ArchiveFile(
            'settings.json',
            settingsBytes.length,
            settingsBytes,
          ),
        );

        await encoder.close();
        encoderCreated = false;
      } finally {
        if (encoderCreated) {
          await encoder.close();
        }
      }

      if (!await backupFile.exists() ||
          await backupFile.length() == 0) {
        throw Exception('Yedek dosyası oluşturulamadı.');
      }

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(backupFile.path)],
          subject: 'Ders Programım yedek dosyası',
          text: 'Ders Programım uygulamasının yedek dosyası.',
        ),
      );
    } catch (e) {
      _message('Yedekleme başarısız: $e');
    } finally {
      if (mounted) setState(() => working = false);
    }
  }


  String? _safeRelativePath(String value) {
    final normalized = value.replaceAll('\\', '/');

    if (normalized.isEmpty ||
        normalized.startsWith('/') ||
        normalized.contains(':')) {
      return null;
    }

    final parts = normalized.split('/');
    if (parts.any((part) =>
        part.isEmpty || part == '.' || part == '..')) {
      return null;
    }

    return parts.join(Platform.pathSeparator);
  }

  Future<void> _setPreference(
    SharedPreferences prefs,
    String key,
    dynamic value,
  ) async {
    if (value == null) {
      await prefs.remove(key);
    } else if (value is bool) {
      await prefs.setBool(key, value);
    } else if (value is int) {
      await prefs.setInt(key, value);
    } else if (value is double) {
      await prefs.setDouble(key, value);
    } else if (value is String) {
      await prefs.setString(key, value);
    } else if (value is List &&
        value.every((item) => item is String)) {
      await prefs.setStringList(key, List<String>.from(value));
    } else {
      throw FormatException('Geçersiz ayar verisi: $key');
    }
  }

  Future<void> _restorePreferences(
    SharedPreferences prefs,
    Map<String, dynamic> values,
  ) async {
    for (final key in preferenceKeys) {
      await prefs.remove(key);
    }

    for (final key in preferenceKeys) {
      if (values.containsKey(key)) {
        await _setPreference(prefs, key, values[key]);
      }
    }
  }

    Future<void> restoreBackup() async {
    if (working) return;

    InputFileStream? archiveInput;

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['dpbackup'],
        withData: false,
      );

            if (result == null) return;

      // Sıkıştırılmış yedek dosyasını sınırla.
      const maxBackupSize = 200 * 1024 * 1024;

      if (result.files.single.size > maxBackupSize) {
        throw FormatException(
          'Yedek dosyası 200 MB sınırını aşıyor.',
        );
      }

      final selectedPath = result.files.single.path;

      if (selectedPath == null) {
        throw FormatException(
          'Seçilen yedek dosyasına erişilemiyor.',
        );
      }

      // ZIP içeriğini hemen belleğe çıkarmadan oku.
      archiveInput = InputFileStream(selectedPath);

      final archive = ZipDecoder().decodeBuffer(
        archiveInput,
      );

      // Arşivdeki dosya sayısını ve toplam açılmış boyutu sınırla.
      const maxArchiveFiles = 2000;
      const maxUncompressedSize = 1000 * 1024 * 1024; // 1000 MB

      if (archive.files.length > maxArchiveFiles) {
        throw FormatException(
          'Yedekte izin verilenden fazla dosya bulunuyor.',
        );
      }

      var totalUncompressedSize = 0;
      
      
      for (final file in archive.files) {
        totalUncompressedSize += file.size;

        if (totalUncompressedSize > maxUncompressedSize) {
          throw FormatException(
            'Yedeğin açılmış toplam boyutu 1000 MB sınırını aşıyor.',
          );
        }

        // Yalnızca uygulamanın oluşturduğu dosyalara izin ver.
        if (file.name != 'manifest.json' &&
            file.name != 'settings.json' &&
            !file.name.startsWith('personal_files/')) {
          throw FormatException(
            'Yedekte tanınmayan bir dosya bulundu.',
          );
        }
      }
      
      // Manifest ve ayar dosyaları arşivde tam birer kez bulunmalı.
      final manifestFiles = archive.files
          .where((file) => file.name == 'manifest.json')
          .toList();

      final settingsFiles = archive.files
          .where((file) => file.name == 'settings.json')
          .toList();

      if (manifestFiles.length != 1 ||
          settingsFiles.length != 1) {
        throw FormatException(
          'Yedek dosyasında eksik veya tekrarlanan kayıt var.',
        );
      }

      final manifestFile = manifestFiles.single;
      final settingsFile = settingsFiles.single;


      final manifest = jsonDecode(
        utf8.decode(manifestFile.content as List<int>),
      ) as Map<String, dynamic>;

      final settings = jsonDecode(
        utf8.decode(settingsFile.content as List<int>),
      ) as Map<String, dynamic>;

      if (manifest['format'] != 'ders_programim_backup' ||
          manifest['version'] != 1) {
        throw FormatException(
          'Bu yedek dosyasının biçimi veya sürümü desteklenmiyor.',
        );
      }

      
      // Yedek içindeki ayarların türlerini doğrula.
      const stringKeys = [
        'schoolName',
        'teacherName',
        'schoolLevel',
        'schoolType',
        'grade',
        'section',
        'personalNotes',
        'personalNoteFolders',
      ];

      const boolKeys = [
        'preLessonNotification',
        'dailyNotification',
        'vibration',
      ];

      for (final key in stringKeys) {
        final value = settings[key];
        if (value != null && value is! String) {
          throw FormatException('$key ayarı geçersiz.');
        }
      }

      for (final key in boolKeys) {
        final value = settings[key];
        if (value != null && value is! bool) {
          throw FormatException('$key ayarı geçersiz.');
        }
      }

      // İlk kullanımda program henüz kaydedilmemiş olabilir.
      if (settings['schedule'] == null) {
        settings['schedule'] = '[]';
      }

      if (settings['schedule'] is! String) {
        throw FormatException('Ders programı verisi geçersiz.');
      }

      final schedule = jsonDecode(settings['schedule'] as String);

      if (schedule is! List ||
          !schedule.every((item) => item is Map)) {
        throw FormatException('Ders programı verisi hatalı.');
      }

      // İlk kullanımda ders saatleri henüz kaydedilmemiş olabilir.
      final savedPeriods = settings['periods'];

      if (savedPeriods != null &&
          (savedPeriods is! List ||
              !savedPeriods.every((item) => item is String) ||
              savedPeriods.length > 11)) {
        throw FormatException('Ders saatleri verisi hatalı.');
      }

      if (savedPeriods == null || savedPeriods.isEmpty) {
        settings.remove('periods');
      }


      
      final directories = manifest['directories'];

      if (directories is! List ||
          !directories.every((item) => item is String)) {
        throw FormatException('Klasör listesi geçersiz.');
      }

      // Klasör yollarında tekrar veya güvenlik riski bulunmasın.
      final directoryPaths = <String>{};

      for (final directoryPath in directories) {
        final safe = _safeRelativePath(directoryPath);

        if (safe == null || !directoryPaths.add(safe)) {
          throw FormatException(
            'Yedekte geçersiz veya tekrarlanan klasör yolu var.',
          );
        }
      }

      // Dosya yollarında tekrar veya güvenlik riski bulunmasın.
      final filePaths = <String>{};

      

for (final file in archive.files) {
  // Güvenlik nedeniyle sembolik bağlantıları kabul etme.
  if (file.isSymbolicLink) {
    throw FormatException(
      'Yedekte güvenlik nedeniyle izin verilmeyen '
      'sembolik bağlantı bulundu.',
    );
  }

  if (!file.isFile ||
      !file.name.startsWith('personal_files/')) {
    continue;
  }

  final relative = file.name.substring(
    'personal_files/'.length,
  );

  final safe = _safeRelativePath(relative);

  if (safe == null ||
      !filePaths.add(safe) ||
      directoryPaths.contains(safe)) {
    throw FormatException(
      'Yedekte geçersiz veya tekrarlanan dosya yolu var.',
    );
  }
}


      // Bir dosya başka bir dosyanın üst klasörü olamaz.
      final separator = Platform.pathSeparator;

      for (final filePath in filePaths) {
        final hasConflict = filePaths.any(
          (otherPath) =>
              otherPath != filePath &&
              otherPath.startsWith('$filePath$separator'),
        );

        final conflictsWithDirectory = directoryPaths.any(
          (directoryPath) =>
              directoryPath == filePath ||
              directoryPath.startsWith('$filePath$separator'),
        );

        if (hasConflict || conflictsWithDirectory) {
          throw FormatException(
            'Yedekte çakışan dosya ve klasör yolları var.',
          );
        }
      }
      

      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Yedek geri yüklensin mi?'),
          content: const Text(
            'Mevcut ders programı, ayarlar, notlar ve Dosyalarım '
            'içeriği yedekteki bilgilerle değiştirilecek. '
            'Devam etmeden önce mevcut verilerinizin yedeğini '
            'almanız önerilir.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Geri Yükle'),
            ),
          ],
        ),
      );

      if (confirm != true || !mounted) return;

      setState(() => working = true);

      final prefs = await SharedPreferences.getInstance();
      final oldSettings = await _readSettings();
      final documents = await getApplicationDocumentsDirectory();

      final root = Directory('${documents.path}/personal_files');
      final stage = Directory(
        '${documents.path}/personal_files_restore_stage',
      );
      final old = Directory(
        '${documents.path}/personal_files_restore_old',
      );

      
      // Önceki işlemden kalan geçici klasörü temizle.
      if (await stage.exists()) {
        await stage.delete(recursive: true);
      }

      // Eski kurtarma kopyasının üzerine yazma.
      if (await old.exists()) {
        throw StateError(
          'Önceki geri yüklemeden kalan kurtarma klasörü bulundu. '
          'Veri güvenliği için işlem durduruldu.',
        );
      }

      await stage.create(recursive: true);

      bool oldMoved = false;
      bool stageMoved = false;

      try {
        // Klasörleri geçici alana oluştur.
        for (final directoryPath in directories) {
          final safe = _safeRelativePath(directoryPath);
          if (safe == null) {
            throw FormatException('Güvensiz klasör yolu.');
          }

          await Directory(
            '${stage.path}${Platform.pathSeparator}$safe',
          ).create(recursive: true);
        }

        // Dosyaları geçici alana çıkar.
        for (final file in archive.files) {
          if (!file.isFile ||
              !file.name.startsWith('personal_files/')) {
            continue;
          }

          final relative = file.name.substring(
            'personal_files/'.length,
          );

          final safe = _safeRelativePath(relative);
          if (safe == null) {
            throw FormatException('Güvensiz dosya yolu.');
          }

          final output = File(
            '${stage.path}${Platform.pathSeparator}$safe',
          );

          await output.parent.create(recursive: true);
          final outputStream = OutputFileStream(output.path);

try {
  file.writeContent(outputStream);
} finally {
  outputStream.close();
}
        }

        // Mevcut dosyaları kurtarma klasörüne taşı.
        if (await root.exists()) {
          await root.rename(old.path);
          oldMoved = true;
        }

        // Yeni dosyaları asıl klasöre taşı.
        await stage.rename(root.path);
        stageMoved = true;

        // Ayarları geri yükle.
        await _restorePreferences(prefs, settings);

      } catch (error) {
        // Önce dosya sistemini eski hâline döndür.
        try {
          if (stageMoved && await root.exists()) {
            await root.delete(recursive: true);
          }

          if (oldMoved && await old.exists()) {
            await old.rename(root.path);
          }
        } finally {
          // Eski ayarları geri yüklemeyi dene.
          await _restorePreferences(prefs, oldSettings);

          if (await stage.exists()) {
            await stage.delete(recursive: true);
          }
        }

        rethrow;
      }

      // Başarılı işlemden sonra eski kopyayı temizle.
      if (await old.exists()) {
        try {
          await old.delete(recursive: true);
        } catch (_) {
          // Silinemezse kurtarma kopyası korunur.
        }
      }


      if (!mounted) return;

      await widget.onRestored?.call();

      if (mounted) {
        _message('Yedek başarıyla geri yüklendi.');
      }
    } catch (e) {
      _message('Geri yükleme başarısız: $e');
        } finally {
      archiveInput?.closeSync();

      if (mounted) setState(() => working = false);
    }
      
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      
      appBar: AppBar(
            appBar: AppBar(
        title: const Text('Yedekleme ve Geri Yükleme'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Yedekleme hakkında bilgi',
            icon: const Icon(Icons.help_outline),
            onPressed: () {
              AppInfoDialog.show(
                context,
                title: 'Yedekleme Nasıl Kullanılır?',
                items: [
                  'Şimdi Yedek Oluştur düğmesine dokunarak uygulama verilerinizi tek bir .dpbackup dosyasında toplayabilirsiniz.',
                  'Oluşturulan yedek dosyasını telefonunuzda saklayabilir veya paylaşabilirsiniz.',
                  'Yedeği geri yüklemek için Yedek Dosyasını Seç düğmesine dokunun ve daha önce oluşturduğunuz .dpbackup dosyasını seçin.',
                  'Geri yükleme işlemi mevcut uygulama verilerinizin yerine yedekteki verileri koyar.',
                  'Yedek dosyanızı kaybetmemek için telefon dışında güvenli bir yerde de saklamanız önerilir.',
                ],
              );
            },
          ),
        ],
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE3F2FD),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF1976D2),
                width: 2,
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.shield_outlined,
                  color: Color(0xFF1976D2),
                  size: 34,
                ),
                SizedBox(height: 10),
                Text(
                  'Verilerinizi güvenle saklayın',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Yedek dosyası ders programınızı, ders saatlerinizi, '
                  'okul ve öğretmen bilgilerinizi, bildirim tercihlerinizi, '
                  'notlarınızı ve Dosyalarım bölümündeki dosya ve '
                  'klasörlerinizi içerir.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(
                    Icons.backup_rounded,
                    color: Colors.blue,
                    size: 42,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Yedek oluştur',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Verilerinizi tek bir .dpbackup dosyasında '
                    'toplayıp paylaşabilirsiniz.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: working ? null : createBackup,
                      icon: const Icon(Icons.save_alt),
                      label: const Text('Şimdi Yedek Oluştur'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(
                    Icons.settings_backup_restore_rounded,
                    color: Colors.green,
                    size: 42,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Yedeği geri yükle',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Daha önce oluşturduğunuz .dpbackup dosyasını '
                    'seçerek verilerinizi geri yükleyebilirsiniz.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: working ? null : restoreBackup,
                      icon: const Icon(Icons.restore),
                      label: const Text('Yedek Dosyasını Seç'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (working) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 8),
            const Center(child: Text('İşlem devam ediyor...')),
          ],
          const SizedBox(height: 16),
          const Text(
            'Önemli: Yedek dosyanızı telefon dışında güvenli bir '
            'yerde de saklayın. Geri yükleme, mevcut uygulama '
            'verilerinizin yerine yedekteki verileri koyar.',
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
            bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        onDestinationSelected: (index) {
          widget.onNavigationSelected?.call(index);
        },
        indicatorColor: const Color(0xFFE3F2FD),
        labelTextStyle:
            WidgetStateProperty.resolveWith<TextStyle?>(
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
}
