
import 'dart:io';
import 'dart:convert';
import 'app_info_dialog.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';

class PersonalFilesPage extends StatefulWidget {
  final VoidCallback? onBack;

  const PersonalFilesPage({
    super.key,
    this.onBack,
  });
  @override
  State<PersonalFilesPage> createState() => _PersonalFilesPageState();
}
class _PersonalFilesPageState extends State<PersonalFilesPage> {
  Directory? rootDirectory;
  Directory? currentDirectory;
  List<FileSystemEntity> entries = [];
  List<String> entriesStatePinned = [];

  static const String stateFileName =
      '.personal_files_state.json';

  bool loading = true;

  String get currentTitle {
    if (currentDirectory == null ||
        rootDirectory == null ||
        currentDirectory!.path == rootDirectory!.path) {
      return 'Dosyalarım';
    }

    return currentDirectory!.uri.pathSegments
        .where((part) => part.isNotEmpty)
        .last;
  }
  
  @override
  void initState() {
    super.initState();
    initializeStorage();
  }
  String itemKey(FileSystemEntity entry) {
    final name = entry.uri.pathSegments
        .where((part) => part.isNotEmpty)
        .last;

    return entry is Directory
        ? 'folder:$name'
        : 'file:$name';
  }

  Future<Map<String, dynamic>> loadFolderState(
    Directory directory,
  ) async {
    final stateFile = File(
      '${directory.path}/$stateFileName',
    );

    if (!await stateFile.exists()) {
      return {
        'pinnedOrder': <String>[],
        'itemOrder': <String>[],
      };
    }

    try {
      final decoded = jsonDecode(
        await stateFile.readAsString(),
      );

      if (decoded is Map) {
        return {
          'pinnedOrder':
              (decoded['pinnedOrder'] as List? ?? [])
                  .map((item) => item.toString())
                  .toList(),
          'itemOrder':
              (decoded['itemOrder'] as List? ?? [])
                  .map((item) => item.toString())
                  .toList(),
        };
      }
    } catch (_) {}

    return {
      'pinnedOrder': <String>[],
      'itemOrder': <String>[],
    };
  }

  Future<void> saveFolderState(
    Directory directory,
    Map<String, dynamic> state,
  ) async {
    final stateFile = File(
      '${directory.path}/$stateFileName',
    );

    await stateFile.writeAsString(
      jsonEncode(state),
      flush: true,
    );
  }

  bool isPinned(FileSystemEntity entry) {
    return entriesStatePinned.contains(itemKey(entry));
  }

  Future<void> togglePin(FileSystemEntity entry) async {
    if (currentDirectory == null) return;

    final state = await loadFolderState(
      currentDirectory!,
    );

    final pinnedOrder =
        (state['pinnedOrder'] as List).cast<String>();

    final itemOrder =
        (state['itemOrder'] as List).cast<String>();

    final key = itemKey(entry);

    if (pinnedOrder.contains(key)) {
      pinnedOrder.remove(key);
      itemOrder.remove(key);
      itemOrder.insert(0, key);
    } else {
      itemOrder.remove(key);
      pinnedOrder.add(key);
    }

    state['pinnedOrder'] = pinnedOrder;
    state['itemOrder'] = itemOrder;

    await saveFolderState(
      currentDirectory!,
      state,
    );

    await refreshFiles();

    if (!mounted) return;

    showMessage(
      pinnedOrder.contains(key)
          ? 'Öğe sabitlendi.'
          : 'Sabitleme kaldırıldı.',
    );
  }
  Future<void> initializeStorage() async {
    final appDirectory = await getApplicationDocumentsDirectory();

    final root = Directory(
      '${appDirectory.path}/personal_files',
    );

    if (!await root.exists()) {
      await root.create(recursive: true);
    }

    rootDirectory = root;
    currentDirectory = root;

    await refreshFiles();
  }

  Future<void> refreshFiles() async {
  if (currentDirectory == null) return;

  final state = await loadFolderState(currentDirectory!);

  final pinnedOrder =
      (state['pinnedOrder'] as List).cast<String>();

  final itemOrder =
      (state['itemOrder'] as List).cast<String>();

  final items = await currentDirectory!.list(
    followLinks: false,
  ).where((item) {
    return item.uri.pathSegments.last != stateFileName;
  }).toList();

  final pinnedKeys = pinnedOrder.toSet();

  items.sort((a, b) {
    final keyA = itemKey(a);
    final keyB = itemKey(b);

    final pinA = pinnedKeys.contains(keyA);
    final pinB = pinnedKeys.contains(keyB);

    if (pinA && !pinB) return -1;
    if (!pinA && pinB) return 1;

    if (pinA && pinB) {
      return pinnedOrder.indexOf(keyA).compareTo(
        pinnedOrder.indexOf(keyB),
      );
    }

    final orderA = itemOrder.indexOf(keyA);
    final orderB = itemOrder.indexOf(keyB);

    if (orderA != -1 || orderB != -1) {
      if (orderA == -1) return 1;
      if (orderB == -1) return -1;
      return orderA.compareTo(orderB);
    }

    final aIsDirectory = a is Directory;
    final bIsDirectory = b is Directory;

    if (aIsDirectory && !bIsDirectory) return -1;
    if (!aIsDirectory && bIsDirectory) return 1;

    return a.path.toLowerCase().compareTo(
      b.path.toLowerCase(),
    );
  });

  if (!mounted) return;

  setState(() {
    entries = items;
    entriesStatePinned = pinnedOrder;
    loading = false;
  });
}

  Future<void> reorderItems(int oldIndex, int newIndex) async {
    if (currentDirectory == null) return;

    final items = List<FileSystemEntity>.from(entries);

    final pinnedCount = items.where((entry) {
      return entriesStatePinned.contains(itemKey(entry));
    }).length;

    // Sabitlenmiş öğeler sürüklenerek sıralanmaz.
    if (oldIndex < pinnedCount ||
        oldIndex < 0 ||
        oldIndex >= items.length) {
      return;
    }

    if (newIndex > oldIndex) {
      newIndex--;
    }

    // Normal öğeler sabitlenmiş öğelerin üzerine taşınamaz.
    if (newIndex < pinnedCount) {
      newIndex = pinnedCount;
    }

    if (newIndex >= items.length) {
      newIndex = items.length - 1;
    }

    if (oldIndex == newIndex) return;

    final movedItem = items.removeAt(oldIndex);
    items.insert(newIndex, movedItem);

    final state = await loadFolderState(currentDirectory!);

    state['itemOrder'] = items
        .skip(pinnedCount)
        .map((entry) => itemKey(entry))
        .toList();

    await saveFolderState(currentDirectory!, state);

    if (!mounted) return;

    setState(() {
      entries = items;
    });
  }

  Future<void> importFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.any,
      withData: false,
    );

    if (result == null || currentDirectory == null) return;

    int copiedCount = 0;

    for (final selected in result.files) {
      final sourcePath = selected.path;

      if (sourcePath == null) continue;

      final sourceFile = File(sourcePath);

      if (!await sourceFile.exists()) continue;

      final targetPath = uniqueFilePath(
        currentDirectory!,
        selected.name,
      );

      await sourceFile.copy(targetPath);
      copiedCount++;
    }

    await refreshFiles();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$copiedCount dosya uygulamaya kopyalandı.'),
      ),
    );
  }

  String uniqueFilePath(Directory directory, String fileName) {
    final dotIndex = fileName.lastIndexOf('.');

    final hasExtension = dotIndex > 0;

    final baseName = hasExtension
        ? fileName.substring(0, dotIndex)
        : fileName;

    final extension = hasExtension
        ? fileName.substring(dotIndex)
        : '';

    String candidate = '${directory.path}/$fileName';
    int number = 1;

    while (File(candidate).existsSync() ||
        Directory(candidate).existsSync()) {
      candidate =
          '${directory.path}/$baseName ($number)$extension';
      number++;
    }

    return candidate;
  }

  Future<void> createFolder() async {
    final controller = TextEditingController();

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Yeni klasör'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Klasör adı',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(
                dialogContext,
                controller.text.trim(),
              );
            },
            child: const Text('Oluştur'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (name == null ||
        name.isEmpty ||
        currentDirectory == null) {
      return;
    }

    if (name.contains('/') || name.contains('\\')) {
      showMessage('Klasör adı geçersiz.');
      return;
    }

    final folder = Directory(
      '${currentDirectory!.path}/$name',
    );

    if (await folder.exists()) {
      showMessage('Bu isimde bir klasör zaten var.');
      return;
    }

    await folder.create();
    await refreshFiles();
  }

  
  Future<void> renameFolder(Directory folder) async {
    final oldName = folder.path.split(Platform.pathSeparator).last;
    final controller = TextEditingController(text: oldName);

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Klasörü yeniden adlandır'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Yeni klasör adı',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              controller.text.trim(),
            ),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (newName == null || newName.isEmpty) return;

    if (newName.contains('/') || newName.contains('\\')) {
      showMessage('Klasör adı geçersiz.');
      return;
    }

    if (newName == oldName) return;

    final newPath = '${folder.parent.path}/$newName';
    final target = Directory(newPath);

    if (await target.exists() || await File(newPath).exists()) {
      showMessage('Bu isimde bir dosya veya klasör zaten var.');
      return;
    }

    await folder.rename(newPath);
    await refreshFiles();
    showMessage('Klasör yeniden adlandırıldı.');
  }

Future<bool> folderContainsPinnedItems(
  Directory directory,
) async {
  final state = await loadFolderState(directory);

  final pinnedKeys =
      (state['pinnedOrder'] as List).cast<String>().toSet();

  await for (final entity in directory.list(
    followLinks: false,
  )) {
    final name = entity.uri.pathSegments
        .where((part) => part.isNotEmpty)
        .last;

    if (name == stateFileName) continue;

    if (pinnedKeys.contains(itemKey(entity))) {
      return true;
    }

    if (entity is Directory) {
      if (await folderContainsPinnedItems(entity)) {
        return true;
      }
    }
  }

  return false;
}

  
Future<void> deleteFolder(Directory folder) async {
  final folderName = folder.path
      .split(Platform.pathSeparator)
      .where((part) => part.isNotEmpty)
      .last;

  final containsPinned =
      await folderContainsPinnedItems(folder);

  final needsExtraConfirmation =
      isPinned(folder) || containsPinned;

  final confirm = needsExtraConfirmation
      ? await confirmPinnedDelete(
          'Sabitlenmiş öğe içeren klasörü sil',
          containsPinned
              ? '"$folderName" klasörünün içinde sabitlenmiş '
                  'dosya veya klasörler bulunuyor. '
                  'Klasör ve tüm içeriği kalıcı olarak silinecek.'
              : '"$folderName" klasörü sabitlenmiş. '
                  'Klasör ve içindeki bütün dosyalar '
                  'kalıcı olarak silinecek.',
        )
      : await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Klasör silinsin mi?'),
            content: Text(
              '"$folderName" klasörü ve içindeki bütün dosyalar '
              'kalıcı olarak silinecek. Emin misiniz?',
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, false),
                child: const Text('Vazgeç'),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, true),
                child: const Text('Sil'),
              ),
            ],
          ),
        ) ??
        false;

  if (!confirm) return;

  await folder.delete(recursive: true);
  await refreshFiles();
  showMessage('Klasör ve içeriği silindi.');
}

  List<Directory> getAllFolders() {
    final folders = <Directory>[];

    void scan(Directory directory) {
      folders.add(directory);

      for (final entity in directory.listSync(
        followLinks: false,
      )) {
        if (entity is Directory) {
          scan(entity);
        }
      }
    }

    if (rootDirectory != null) {
      scan(rootDirectory!);
    }

    return folders;
  }

  String folderDisplayName(Directory folder) {
    if (folder.path == rootDirectory?.path) {
      return 'Dosyalarım (Ana klasör)';
    }

    return folder.path.replaceFirst(
      '${rootDirectory!.path}/',
      '',
    );
  }

  Future<void> renameFile(File file) async {
    final oldName = file.uri.pathSegments.last;
    final dotIndex = oldName.lastIndexOf('.');
    final hasExtension = dotIndex > 0;

    final extension =
        hasExtension ? oldName.substring(dotIndex) : '';
    final currentName =
        hasExtension ? oldName.substring(0, dotIndex) : oldName;

    final controller = TextEditingController(text: currentName);

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Dosya adını değiştir'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Yeni dosya adı',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext, controller.text.trim());
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (newName == null || newName.isEmpty) return;

    if (newName.contains('/') || newName.contains('\\')) {
      showMessage('Dosya adında / veya \\ kullanılamaz.');
      return;
    }

    final newPath =
        '${file.parent.path}${Platform.pathSeparator}$newName$extension';

    if (newPath == file.path) return;

    if (await File(newPath).exists()) {
      showMessage('Bu isimde bir dosya zaten var.');
      return;
    }

    try {
      await file.rename(newPath);
      await refreshFiles();

      if (!mounted) return;
      showMessage('Dosya adı değiştirildi.');
    } catch (e) {
      if (!mounted) return;
      showMessage('Dosya adı değiştirilemedi.');
    }
  }
  Future<void> updateMovedItemState({
  required Directory source,
  required Directory destination,
  required String oldKey,
  required String newKey,
  required bool wasPinned,
}) async {
  final sourceState = await loadFolderState(source);
  final destinationState = await loadFolderState(destination);

  final sourcePinned =
      (sourceState['pinnedOrder'] as List).cast<String>();
  final sourceOrder =
      (sourceState['itemOrder'] as List).cast<String>();

  final destinationPinned =
      (destinationState['pinnedOrder'] as List).cast<String>();
  final destinationOrder =
      (destinationState['itemOrder'] as List).cast<String>();

  sourcePinned.remove(oldKey);
  sourceOrder.remove(oldKey);

  destinationPinned.remove(newKey);
  destinationOrder.remove(newKey);

  if (wasPinned) {
    destinationPinned.add(newKey);
  } else {
    destinationOrder.add(newKey);
  }

  sourceState['pinnedOrder'] = sourcePinned;
  sourceState['itemOrder'] = sourceOrder;

  destinationState['pinnedOrder'] = destinationPinned;
  destinationState['itemOrder'] = destinationOrder;

  await saveFolderState(source, sourceState);
  await saveFolderState(destination, destinationState);
  }
  Future<void> moveFile(File file) async {
  final folders = getAllFolders();

  final destinationPath = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Taşınacak Klasörü Seç'),
      content: SizedBox(
        width: double.maxFinite,
        height: 350,
        child: ListView.builder(
          itemCount: folders.length,
          itemBuilder: (context, index) {
            final folder = folders[index];

            return ListTile(
              leading: const Icon(
                Icons.folder_outlined,
                color: Color(0xFF1976D2),
              ),
              title: Text(folderDisplayName(folder)),
              onTap: () => Navigator.pop(
                dialogContext,
                folder.path,
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Vazgeç'),
        ),
      ],
    ),
  );

  if (destinationPath == null) return;

  final destination = Directory(destinationPath);
  final source = file.parent;

  if (source.path == destination.path) {
    showMessage('Dosya zaten bu klasörde.');
    return;
  }

  final oldKey = itemKey(file);
  final sourceState = await loadFolderState(source);
  final wasPinned =
      (sourceState['pinnedOrder'] as List).contains(oldKey);

  try {
    final newPath = uniqueFilePath(
      destination,
      file.uri.pathSegments.last,
    );

    await file.copy(newPath);
    await file.delete();

    final newFile = File(newPath);

    await updateMovedItemState(
      source: source,
      destination: destination,
      oldKey: oldKey,
      newKey: itemKey(newFile),
      wasPinned: wasPinned,
    );

    await refreshFiles();

    if (!mounted) return;
    showMessage('Dosya taşındı.');
  } catch (e) {
    if (!mounted) return;
    showMessage('Dosya taşınamadı.');
  }
  }

Future<void> moveFolder(Directory folder) async {
  final folders = getAllFolders();

  final separator = Platform.pathSeparator;
  final folderPrefix = '${folder.path}$separator';

  final destinations = folders.where((item) {
    return item.path != folder.path &&
        !item.path.startsWith(folderPrefix);
  }).toList();

  final destinationPath = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Klasörü Taşı'),
      content: SizedBox(
        width: double.maxFinite,
        height: 350,
        child: ListView.builder(
          itemCount: destinations.length,
          itemBuilder: (context, index) {
            final destination = destinations[index];

            return ListTile(
              leading: const Icon(
                Icons.folder_outlined,
                color: Color(0xFF1976D2),
              ),
              title: Text(folderDisplayName(destination)),
              onTap: () => Navigator.pop(
                dialogContext,
                destination.path,
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Vazgeç'),
        ),
      ],
    ),
  );

  if (destinationPath == null) return;

  final destination = Directory(destinationPath);
  final source = folder.parent;

  if (source.path == destination.path) {
    showMessage('Klasör zaten bu konumda.');
    return;
  }

  final folderName = folder.path
    .split(Platform.pathSeparator)
    .where((part) => part.isNotEmpty)
    .last;
  final newPath = '${destination.path}$separator$folderName';

  final targetDirectory = Directory(newPath);
  final targetFile = File(newPath);

  if (await targetDirectory.exists() ||
      await targetFile.exists()) {
    showMessage(
      'Hedef klasörde "$folderName" adında bir öğe zaten var.',
    );
    return;
  }

  final oldKey = itemKey(folder);
  final sourceState = await loadFolderState(source);

  final wasPinned =
      (sourceState['pinnedOrder'] as List).contains(oldKey);

  try {
    await folder.rename(newPath);

    final newFolder = Directory(newPath);

    await updateMovedItemState(
      source: source,
      destination: destination,
      oldKey: oldKey,
      newKey: itemKey(newFolder),
      wasPinned: wasPinned,
    );

    await refreshFiles();

    if (!mounted) return;
    showMessage('Klasör başarıyla taşındı.');
  } catch (e) {
    if (!mounted) return;
    showMessage('Taşıma hatası: $e');
  }
}

  Future<void> openFile(File file) async {
    await OpenFilex.open(file.path);
  }

  Future<void> shareFile(File file) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
      ),
    );
  }

  Future<void> deleteFile(File file) async {
  final fileName = file.uri.pathSegments.last;

  final confirm = isPinned(file)
      ? await confirmPinnedDelete(
          'Sabitlenmiş dosyayı sil',
          '$fileName dosyası kalıcı olarak silinecek.',
        )
      : await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Dosya silinsin mi?'),
            content: Text(
              '$fileName uygulamadaki dosyalarınızdan silinecek.',
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, false),
                child: const Text('Vazgeç'),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, true),
                child: const Text('Sil'),
              ),
            ],
          ),
        ) ??
        false;

  if (!confirm) return;

  await file.delete();
  await refreshFiles();
  showMessage('Dosya silindi.');
  }
Future<bool> confirmPinnedDelete(
  String title,
  String content,
) async {
  bool approved = false;

  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, updateDialog) => AlertDialog(
            title: Text(title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(content),
                const SizedBox(height: 12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: approved,
                  title: const Text(
                    'Bu sabitlenmiş öğeyi silmek istediğimi onaylıyorum.',
                  ),
                  onChanged: (value) {
                    updateDialog(() {
                      approved = value ?? false;
                    });
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, false),
                child: const Text('Vazgeç'),
              ),
              FilledButton(
                onPressed: approved
                    ? () => Navigator.pop(dialogContext, true)
                    : null,
                child: const Text('Sil'),
              ),
            ],
          ),
        ),
      ) ??
      false;
}
  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  IconData fileIcon(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();

    if (['pdf'].contains(extension)) {
      return Icons.picture_as_pdf_outlined;
    }

    if (['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(extension)) {
      return Icons.image_outlined;
    }

    if (['mp3', 'wav', 'm4a', 'ogg'].contains(extension)) {
      return Icons.audio_file_outlined;
    }

    if (['mp4', 'mov', 'avi', 'mkv'].contains(extension)) {
      return Icons.video_file_outlined;
    }

    if (['xls', 'xlsx', 'csv'].contains(extension)) {
      return Icons.table_chart_outlined;
    }

    if (['doc', 'docx', 'txt'].contains(extension)) {
      return Icons.description_outlined;
    }

    if (['ppt', 'pptx'].contains(extension)) {
      return Icons.slideshow_outlined;
    }

    if (['zip', 'rar', '7z'].contains(extension)) {
      return Icons.archive_outlined;
    }

    return Icons.insert_drive_file_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
  title: Text(currentTitle),
  backgroundColor: const Color(0xFF1976D2),
  foregroundColor: Colors.white,
        
        leading: currentDirectory != null &&
                rootDirectory != null &&
                currentDirectory!.path != rootDirectory!.path
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () async {
                  currentDirectory = currentDirectory!.parent;
                  await refreshFiles();
                },
              )
            : widget.onBack != null
                ? IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: widget.onBack,
                  )
                : null,

        actions: [
  IconButton(
    tooltip: 'Klasör oluştur',
    icon: const Icon(
      Icons.create_new_folder_rounded,
      color: Colors.amber,
      size: 29,
    ),
    onPressed: createFolder,
  ),
  IconButton(
    tooltip: 'Dosya yükle',
    icon: const Icon(
      Icons.drive_folder_upload_rounded,
      color: Colors.green,
      size: 29,
    ),
    onPressed: importFiles,
  ),
  IconButton(
    tooltip: 'Dosyalarım hakkında bilgi',
    onPressed: () {
      AppInfoDialog.show(
        context,
        title: 'Dosyalarım Nasıl Kullanılır?',
        
                items: [
          'Klasör oluştur simgesine dokunarak yeni klasör oluşturabilirsiniz.',
          'Dosya yükle simgesiyle telefonunuzdan dosya seçebilirsiniz.',
          'Klasörlerin içine girerek alt klasörler oluşturabilir ve dosyalarınızı düzenleyebilirsiniz.',
          'Dosya ve klasörleri başka klasörlere taşıyabilirsiniz. Taşıma sırasında sabitlenme özelliği korunur.',
          'Öğelerin menüsünden yeniden adlandırma, paylaşma ve silme işlemlerini yapabilirsiniz.',
          'Dosyalarınızı açmak için üzerlerine dokunabilirsiniz.',
          'Dosya ve klasörleri basılı tutup sürükleyerek sıralayabilirsiniz.',
          'Sabitlenmiş bir öğeyi silerken ayrıca silme onayı vermeniz gerekir.',
        ],

      );
    },
    icon: const Icon(Icons.help_outline),
  ),
],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: refreshFiles,
              child: entries.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 100),
                        Icon(
                          Icons.folder_open_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Center(
                          child: Text(
                            'Bu klasör henüz boş.',
                          ),
                        ),
                        SizedBox(height: 8),
                        Center(
                          child: Text(
                            'Dosya eklemek veya klasör oluşturmak için üstteki simgeleri kullanın.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    )
                  
: ReorderableListView.builder(
    padding: const EdgeInsets.only(bottom: 8),
    buildDefaultDragHandles: true,
    itemCount: entries.length,
    onReorder: reorderItems,
    itemBuilder: (context, index) {
    final entry = entries[index];
    final name = entry.path
    .split(Platform.pathSeparator)
    .where((part) => part.isNotEmpty)
    .last;

                        
                        if (entry is Directory) {
                          return Card(
                            key: ValueKey(entry.path),
  margin: const EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 5,
  ),
  child: ListTile(
                              leading: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    const Icon(
      Icons.folder,
      color: Colors.amber,
    ),
    if (isPinned(entry)) ...[
      const SizedBox(width: 8),
      const Icon(
        Icons.push_pin,
        color: Colors.red,
        size: 18,
      ),
    ],
  ],
),
    title: Text(
  name,
  maxLines: 1,
  overflow: TextOverflow.ellipsis,
),
    
    trailing: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    PopupMenuButton<String>(
      tooltip: 'Klasör işlemleri',
      onSelected: (value) {
  if (value == 'rename') {
    renameFolder(entry);
  } else if (value == 'pin' || value == 'unpin') {
    togglePin(entry);
  } else if (value == 'move') {
    moveFolder(entry);
  } else if (value == 'delete') {
    deleteFolder(entry);
  }
},
      itemBuilder: (context) => [
        
  PopupMenuItem(
  value: isPinned(entry) ? 'unpin' : 'pin',
  child: Row(
    children: [
      const Icon(
        Icons.push_pin,
        color: Colors.red,
      ),
      const SizedBox(width: 10),
      Text(
        isPinned(entry)
            ? 'Sabitlemeyi kaldır'
            : 'Sabitle',
      ),
    ],
  ),
),
  const PopupMenuItem(
    value: 'rename',
    child: Row(
      children: [
        Icon(Icons.edit_outlined),
        SizedBox(width: 10),
        Text('Yeniden adlandır'),
      ],
    ),
  ),
        const PopupMenuItem(
  value: 'move',
  child: Row(
    children: [
      Icon(Icons.drive_file_move_outline),
      SizedBox(width: 10),
      Text('Başka klasöre taşı'),
    ],
  ),
),
  const PopupMenuItem(
    value: 'delete',
    child: Row(
      children: [
        Icon(Icons.delete_outline, color: Colors.red),
        SizedBox(width: 10),
        Text('Sil'),
      ],
    ),
  ),
],
    ),
    
  ],
),
                              onTap: () async {
                                currentDirectory = entry;
                                await refreshFiles();
                              },
                            ),
                          );
                        }

                        
if (entry is File) {
  return Card(
    key: ValueKey(entry.path),
    margin: const EdgeInsets.symmetric(
      horizontal: 12,
      vertical: 5,
    ),
    child: ListTile(
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            fileIcon(name),
            color: Colors.green,
          ),
          if (isPinned(entry)) ...[
            const SizedBox(width: 8),
            const Icon(
              Icons.push_pin,
              color: Colors.red,
              size: 18,
            ),
          ],
        ],
      ),
      title: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: () => openFile(entry),
      trailing: PopupMenuButton<String>(
        onSelected: (value) {
          if (value == 'pin' || value == 'unpin') {
            togglePin(entry);
          } else if (value == 'open') {
            openFile(entry);
          } else if (value == 'rename') {
            renameFile(entry);
          } else if (value == 'share') {
            shareFile(entry);
          } else if (value == 'move') {
            moveFile(entry);
          } else if (value == 'delete') {
            deleteFile(entry);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: isPinned(entry) ? 'unpin' : 'pin',
            child: Row(
              children: [
                const Icon(
                  Icons.push_pin,
                  color: Colors.red,
                ),
                const SizedBox(width: 10),
                Text(
                  isPinned(entry)
                      ? 'Sabitlemeyi kaldır'
                      : 'Sabitle',
                ),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'open',
            child: Text('Aç'),
          ),
          const PopupMenuItem(
            value: 'rename',
            child: Text('Dosya adını değiştir'),
          ),
          const PopupMenuItem(
            value: 'share',
            child: Text('Paylaş'),
          ),
          const PopupMenuItem(
            value: 'move',
            child: Text('Başka klasöre taşı'),
          ),
          const PopupMenuItem(
            value: 'delete',
            child: Text('Sil'),
          ),
        ],
      ),
    ),
  );
}


                        return const SizedBox.shrink();
                      },
                    ),
            ),
    );
  }
}
