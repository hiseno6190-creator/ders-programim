
import 'dart:convert';
import 'app_info_dialog.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotesFoldersPage extends StatefulWidget {
  final VoidCallback onBack;

  const NotesFoldersPage({
    super.key,
    required this.onBack,
  });

  @override
  State<NotesFoldersPage> createState() => _NotesFoldersPageState();
}

class _NotesFoldersPageState extends State<NotesFoldersPage> {
  static const String storageKey = 'personalNoteFolders';

  Map<String, dynamic> root = {
    'id': 'root',
    'name': 'Notlarım',
    'folders': <Map<String, dynamic>>[],
    'notes': <Map<String, dynamic>>[],
  };

  final List<String> folderPath = [];
  bool loading = true;

  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  @override
  void initState() {
    super.initState();
    loadFolders();
  }

  Future<void> loadFolders() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(storageKey);

    if (saved != null) {
      try {
        final decoded = jsonDecode(saved);

        if (decoded is Map) {
          root = normalizeNode(
            Map<String, dynamic>.from(decoded),
            'root',
          );
        }
      } catch (_) {
        root = {
          'id': 'root',
          'name': 'Notlarım',
          'folders': <Map<String, dynamic>>[],
          'notes': <Map<String, dynamic>>[],
        };
      }
    }

    if (mounted) {
      setState(() => loading = false);
    }
  }

  Map<String, dynamic> normalizeNode(
    Map<String, dynamic> data,
    String id,
  ) {
    final folders = data['folders'] is List
        ? data['folders'] as List
        : [];

    final notes = data['notes'] is List
        ? data['notes'] as List
        : [];

    return {
      'id': data['id']?.toString() ?? id,
      'name': data['name']?.toString() ?? 'Klasör',
      'itemOrder': data['itemOrder'] is List
    ? (data['itemOrder'] as List)
        .map((item) => item.toString())
        .toList()
    : <String>[],
            'pinnedOrder': data['pinnedOrder'] is List
          ? (data['pinnedOrder'] as List)
              .map((item) => item.toString())
              .toList()
          : <String>[],
      'folders': folders
          .whereType<Map>()
          .map((item) => normalizeNode(
                Map<String, dynamic>.from(item),
                newId(),
              ))
          .toList(),
      'notes': notes
          .whereType<Map>()
          .map((item) => {
                'id': item['id']?.toString() ?? newId(),
                'title': item['title']?.toString() ?? '',
                'content': item['content']?.toString() ?? '',
              })
          .toList(),
    };
  }

  Future<void> saveFolders() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(root));
  }

  
  Map<String, dynamic>? findFolder(
    Map<String, dynamic> node,
    String id,
  ) {
    if (node['id'] == id) return node;

    for (final folder in node['folders'] as List) {
      final found = findFolder(
        folder as Map<String, dynamic>,
        id,
      );

      if (found != null) return found;
    }

    return null;
  }


  Map<String, dynamic> get currentFolder {
    Map<String, dynamic> current = root;

    for (final id in folderPath) {
      final found = findFolder(current, id);
      if (found == null) break;
      current = found;
    }

    return current;
  }

  String get currentTitle => currentFolder['name'] as String;

  Future<String?> askName({
    required String title,
    String initial = '',
  }) async {
    final controller = TextEditingController(text: initial);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(
            labelText: 'Ad',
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

    if (result == null || result.trim().isEmpty) return null;
    return result.trim();
  }

  Future<void> addFolder() async {
    final name = await askName(title: 'Yeni Klasör');
    if (name == null) return;

    final folder = currentFolder;
    final folders = folder['folders'] as List;

    if (folders.any((item) =>
        (item['name'] as String).toLowerCase() == name.toLowerCase())) {
      message('Bu isimde bir klasör zaten var.');
      return;
    }

    setState(() {
      folders.add({
        'id': newId(),
        'name': name,
        'folders': <Map<String, dynamic>>[],
        'notes': <Map<String, dynamic>>[],
      });
    });

    await saveFolders();
  }

  
Future<void> editNote({Map<String, dynamic>? note}) async {
  final titleController = TextEditingController(
    text: note?['title'] as String? ?? '',
  );

  final contentController = TextEditingController(
    text: note?['content'] as String? ?? '',
  );

  final targetFolder = currentFolder;

  final saved = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(note == null ? 'Yeni Not' : 'Notu Düzenle'),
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
              minLines: 5,
              maxLines: 12,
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
              message('Not başlığı boş bırakılamaz.');
              return;
            }
            Navigator.pop(dialogContext, true);
          },
          child: const Text('Kaydet'),
        ),
      ],
    ),
  );

  if (saved == true) {
    final notes = List<Map<String, dynamic>>.from(
      targetFolder['notes'] as List,
    );

    final noteId = note?['id']?.toString() ?? newId();

    final data = <String, dynamic>{
      'id': noteId,
      'title': titleController.text.trim(),
      'content': contentController.text.trim(),
    };

    if (note == null) {
      notes.add(data);
    } else {
      final index = notes.indexWhere(
        (item) => item['id'].toString() == noteId,
      );

      if (index >= 0) {
        notes[index] = data;
      }
    }

    final itemOrder = (targetFolder['itemOrder'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    final pinnedOrder = (targetFolder['pinnedOrder'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    final key = 'note:$noteId';

    itemOrder.remove(key);

    if (!pinnedOrder.contains(key)) {
      itemOrder.add(key);
    }

    setState(() {
      targetFolder['notes'] = notes;
      targetFolder['itemOrder'] = itemOrder;
      targetFolder['pinnedOrder'] = pinnedOrder;
    });

    await saveFolders();

    message(
      note == null
          ? 'Yeni not kaydedildi.'
          : 'Not güncellendi.',
    );
  }

  titleController.dispose();
  contentController.dispose();
}


  Future<void> renameFolder(Map<String, dynamic> folder) async {
    final name = await askName(
      title: 'Klasörü Yeniden Adlandır',
      initial: folder['name'] as String,
    );

    if (name == null) return;

    final folders = currentFolder['folders'] as List;

    if (folders.any((item) =>
        item['id'] != folder['id'] &&
        (item['name'] as String).toLowerCase() == name.toLowerCase())) {
      message('Bu isimde bir klasör zaten var.');
      return;
    }

    setState(() => folder['name'] = name);
    await saveFolders();
  }

  Future<void> renameNote(Map<String, dynamic> note) async {
    final name = await askName(
      title: 'Not Başlığını Değiştir',
      initial: note['title'] as String,
    );

    if (name == null) return;

    setState(() => note['title'] = name);
    await saveFolders();
  }

  
bool folderContainsPinnedItems(
  Map<String, dynamic> folder,
) {
  final pinnedKeys = (folder['pinnedOrder'] as List?)
          ?.map((e) => e.toString())
          .toSet() ??
      <String>{};

  for (final item in folder['folders'] as List? ?? []) {
    final child = Map<String, dynamic>.from(item);
    final key = 'folder:${child['id']}';

    if (pinnedKeys.contains(key) ||
        folderContainsPinnedItems(child)) {
      return true;
    }
  }

  for (final item in folder['notes'] as List? ?? []) {
    final note = Map<String, dynamic>.from(item);
    final key = 'note:${note['id']}';

    if (pinnedKeys.contains(key)) {
      return true;
    }
  }

  return false;
}


Future<void> deleteFolder(Map<String, dynamic> folder) async {
  final pinned = isItemPinned(folder, true);
  final containsPinned = folderContainsPinnedItems(folder);

  final key = 'folder:${folder['id']}';

  final confirm = (pinned || containsPinned)
      ? await confirmPinnedDelete(
          'Sabitlenmiş öğe içeren klasörü sil',
          containsPinned
              ? '"${folder['name']}" klasörünün içinde '
                  'sabitlenmiş not veya alt klasörler bulunuyor. '
                  'Klasör ve bütün içeriği kalıcı olarak silinecek.'
              : '"${folder['name']}" klasörü sabitlenmiş. '
                  'Klasör ve bütün içeriği kalıcı olarak silinecek.',
        )
      : await confirmDelete(
          'Klasör silinsin mi?',
          '"${folder['name']}" klasörü ve içindeki tüm notlar '
              've alt klasörler silinecek.',
        );

  if (!confirm) return;

  final parent = currentFolder;

  setState(() {
    (parent['folders'] as List).removeWhere(
      (item) => item['id'] == folder['id'],
    );

    final pinnedOrder = (parent['pinnedOrder'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    final itemOrder = (parent['itemOrder'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    pinnedOrder.remove(key);
    itemOrder.remove(key);

    parent['pinnedOrder'] = pinnedOrder;
    parent['itemOrder'] = itemOrder;
  });

  await saveFolders();
}


Future<void> deleteNote(Map<String, dynamic> note) async {
  final pinned = isItemPinned(note, false);
  final key = 'note:${note['id']}';

  final confirm = pinned
      ? await confirmPinnedDelete(
          'Sabitlenmiş notu sil',
          '"${note['title']}" notu kalıcı olarak silinecek.',
        )
      : await confirmDelete(
          'Not silinsin mi?',
          '"${note['title']}" notu kalıcı olarak silinecek.',
        );

  if (!confirm) return;

  final parent = currentFolder;

  setState(() {
    (parent['notes'] as List).removeWhere(
      (item) => item['id'] == note['id'],
    );

    final pinnedOrder = (parent['pinnedOrder'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    final itemOrder = (parent['itemOrder'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    pinnedOrder.remove(key);
    itemOrder.remove(key);

    parent['pinnedOrder'] = pinnedOrder;
    parent['itemOrder'] = itemOrder;
  });

  await saveFolders();
}


  Future<bool> confirmDelete(String title, String content) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(content),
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
        ) ??
        false;
  }

  List<Map<String, dynamic>> destinations(
    Map<String, dynamic> node, {
    String prefix = 'Notlarım',
    String? excludedId,
  }) {
    final result = <Map<String, dynamic>>[];

    if (node['id'] != excludedId) {
      result.add({
        'id': node['id'],
        'name': prefix,
      });
    }

    for (final item in node['folders'] as List) {
      final folder = Map<String, dynamic>.from(item);
      final id = folder['id'] as String;

      if (id == excludedId) continue;

      result.addAll(
        destinations(
          folder,
          prefix: '$prefix / ${folder['name']}',
          excludedId: excludedId,
        ),
      );
    }

    return result;
  }

  bool containsFolder(
    Map<String, dynamic> node,
    String id,
  ) {
    if (node['id'] == id) return true;

    for (final item in node['folders'] as List) {
      if (containsFolder(
        Map<String, dynamic>.from(item),
        id,
      )) {
        return true;
      }
    }

    return false;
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
                onPressed: () => Navigator.pop(dialogContext, false),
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


  
Future<void> moveItem({
  required Map<String, dynamic> item,
  required bool isFolder,
}) async {
  final source = currentFolder;

  final type = isFolder ? 'folder' : 'note';
  final key = '$type:${item['id']}';

  // Taşımadan önce sabitleme durumunu sakla.
  final wasPinned = isItemPinned(item, isFolder);

  final excludedId = isFolder ? item['id'] as String : null;

  final options = destinations(
    root,
    excludedId: excludedId,
  );

  final destinationId = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Taşınacak Klasörü Seç'),
      content: SizedBox(
        width: double.maxFinite,
        height: 350,
        child: ListView.builder(
          itemCount: options.length,
          itemBuilder: (context, index) {
            final option = options[index];

            return ListTile(
              leading: const Icon(
                Icons.folder_outlined,
                color: Color(0xFF1976D2),
              ),
              title: Text(option['name'] as String),
              onTap: () => Navigator.pop(
                dialogContext,
                option['id'] as String,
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

  if (destinationId == null) return;

  final destination = findFolder(root, destinationId);
  if (destination == null) return;

  if (isFolder && containsFolder(item, destinationId)) {
    message('Bir klasör kendi içine veya alt klasörüne taşınamaz.');
    return;
  }

  if (source['id'] == destinationId) {
    message('Öğe zaten bu klasörde bulunuyor.');
    return;
  }

  setState(() {
    // Kaynak klasörden öğeyi çıkar.
    if (isFolder) {
      (source['folders'] as List).removeWhere(
        (entry) => entry['id'] == item['id'],
      );
    } else {
      (source['notes'] as List).removeWhere(
        (entry) => entry['id'] == item['id'],
      );
    }

    // Kaynak klasörün sıralama kayıtlarını temizle.
    final sourcePinned = (source['pinnedOrder'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    final sourceOrder = (source['itemOrder'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    sourcePinned.remove(key);
    sourceOrder.remove(key);

    source['pinnedOrder'] = sourcePinned;
    source['itemOrder'] = sourceOrder;

    // Hedef klasöre öğeyi ekle.
    if (isFolder) {
      (destination['folders'] as List).add(item);
    } else {
      (destination['notes'] as List).add(item);
    }

    final destinationPinned = (destination['pinnedOrder'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    final destinationOrder = (destination['itemOrder'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    destinationPinned.remove(key);
    destinationOrder.remove(key);

    // Sabitlenmişse hedefte de sabit kalır.
    if (wasPinned) {
      destinationPinned.add(key);
    } else {
      destinationOrder.add(key);
    }

    destination['pinnedOrder'] = destinationPinned;
    destination['itemOrder'] = destinationOrder;
  });

  await saveFolders();

  message(
    wasPinned
        ? 'Öğe sabitlenmiş olarak taşındı.'
        : 'Taşıma işlemi tamamlandı.',
  );
}

List<Map<String, dynamic>> get orderedItems {
  final folder = currentFolder;

  final result = <Map<String, dynamic>>[];
  final itemMap = <String, Map<String, dynamic>>{};

  for (final item in folder['folders'] as List) {
    final data = item as Map<String, dynamic>;
    itemMap['folder:${data['id']}'] = {
      'type': 'folder',
      'data': data,
    };
  }

  for (final item in folder['notes'] as List) {
    final data = item as Map<String, dynamic>;
    itemMap['note:${data['id']}'] = {
      'type': 'note',
      'data': data,
    };
  }

  final pinnedOrder = (folder['pinnedOrder'] as List?)
          ?.map((e) => e.toString())
          .toList() ??
      <String>[];

  final itemOrder = (folder['itemOrder'] as List?)
          ?.map((e) => e.toString())
          .toList() ??
      <String>[];

  final added = <String>{};

  void addItem(String key) {
    final item = itemMap[key];

    if (item != null && added.add(key)) {
      result.add(item);
    }
  }

  for (final key in pinnedOrder) {
    addItem(key);
  }

  for (final key in itemOrder) {
    addItem(key);
  }

  for (final key in itemMap.keys) {
    addItem(key);
  }

  return result;
}
  Future<void> reorderItems(int oldIndex, int newIndex) async {
    final items = orderedItems;

    final pinnedOrder =
        (currentFolder['pinnedOrder'] as List?) ?? [];

    final pinnedKeys = pinnedOrder.map((e) => e.toString()).toSet();

    final pinnedCount = items.where((entry) {
      final type = entry['type'];
      final data = entry['data'] as Map<String, dynamic>;
      return pinnedKeys.contains('$type:${data['id']}');
    }).length;

    // Pinli öğeler sürüklenerek sıralanamaz.
    if (oldIndex < pinnedCount ||
        oldIndex < 0 ||
        oldIndex >= items.length) {
      return;
    }

    if (newIndex > oldIndex) {
      newIndex--;
    }

    // Normal öğeler pinli alanın üzerine taşınamaz.
    if (newIndex < pinnedCount) {
      newIndex = pinnedCount;
    }

    if (newIndex >= items.length) {
      newIndex = items.length - 1;
    }

    final movedItem = items.removeAt(oldIndex);
    items.insert(newIndex, movedItem);

    final itemOrder = items.skip(pinnedCount).map((item) {
      final type = item['type'];
      final data = item['data'] as Map<String, dynamic>;

      return '$type:${data['id']}';
    }).toList();

    setState(() {
      currentFolder['itemOrder'] = itemOrder;
    });

    await saveFolders();
  }


  bool isItemPinned(Map<String, dynamic> item, bool isFolder) {
    final type = isFolder ? 'folder' : 'note';
    final key = '$type:${item['id']}';
    final pinnedOrder = currentFolder['pinnedOrder'];

    return pinnedOrder is List &&
        pinnedOrder.map((e) => e.toString()).contains(key);
  }

  Future<void> togglePin(
    Map<String, dynamic> item,
    bool isFolder,
  ) async {
    final type = isFolder ? 'folder' : 'note';
    final key = '$type:${item['id']}';

    final folder = currentFolder;

    final pinnedOrder = (folder['pinnedOrder'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    final itemOrder = (folder['itemOrder'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    if (pinnedOrder.contains(key)) {
      // Sabitleme kaldırılırsa normal listenin en başına gelir.
      pinnedOrder.remove(key);
      itemOrder.remove(key);
      itemOrder.insert(0, key);
    } else {
      // Yeni sabitlenen öğe mevcut sabitlerin arkasına eklenir.
      itemOrder.remove(key);
      pinnedOrder.add(key);
    }

    setState(() {
      folder['pinnedOrder'] = pinnedOrder;
      folder['itemOrder'] = itemOrder;
    });

    await saveFolders();

    message(
      pinnedOrder.contains(key)
          ? 'Öğe sabitlendi.'
          : 'Sabitleme kaldırıldı.',
    );
  }

  void goBack() {
    if (folderPath.isNotEmpty) {
      setState(() => folderPath.removeLast());
    } else {
      widget.onBack();
    }
  }

  void message(String value) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Widget buildItem(
    Map<String, dynamic> item,
    bool isFolder,
    int index,
  ) {
    final name = isFolder
        ? item['name'] as String
        : item['title'] as String;

    final subtitle = isFolder
        ? '${(item['folders'] as List).length} klasör, '
            '${(item['notes'] as List).length} not'
        : (item['content'] as String);

    return Card(
      key: ValueKey('${isFolder ? 'folder' : 'note'}_${item['id']}'),
      child: ListTile(

leading: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Icon(
      isFolder ? Icons.folder : Icons.description_outlined,
      color: isFolder
          ? Colors.amber
          : Colors.green,
    ),
    if (isItemPinned(item, isFolder)) ...[
      const SizedBox(width: 8),
      const Icon(
        Icons.push_pin,
        color: Colors.red,
        size: 21,
      ),
    ],
  ],
),

        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: () {
          if (isFolder) {
            setState(() => folderPath.add(item['id'] as String));
          } else {
            editNote(note: item);
          }
        },
        trailing: PopupMenuButton<String>(
          
onSelected: (value) {
  if (value == 'rename') {
    if (isFolder) {
      renameFolder(item);
    } else {
      renameNote(item);
    }
  } else if (value == 'move') {
    moveItem(item: item, isFolder: isFolder);
  } else if (value == 'delete') {
    if (isFolder) {
      deleteFolder(item);
    } else {
      deleteNote(item);
    }
  } else if (value == 'pin' || value == 'unpin') {
    togglePin(item, isFolder);
  }
},

          
itemBuilder: (context) => [
  PopupMenuItem(
    value: isItemPinned(item, isFolder) ? 'unpin' : 'pin',
    child: Text(
      isItemPinned(item, isFolder)
          ? 'Sabitlemeyi kaldır'
          : 'Sabitle',
    ),
  ),
  const PopupMenuItem(
    value: 'rename',
    child: Text('Yeniden adlandır'),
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

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

final items = orderedItems;


    return Scaffold(
      appBar: AppBar(
        title: Text(currentTitle),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        leading: IconButton(
          onPressed: goBack,
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
  IconButton(
    tooltip: 'Yeni klasör',
    onPressed: addFolder,
    icon: const Icon(
      Icons.create_new_folder_rounded,
      color: Colors.amber,
      size: 28,
    ),
  ),
  IconButton(
    tooltip: 'Yeni not',
    onPressed: () => editNote(),
    icon: const Icon(
      Icons.note_add_rounded,
      color: Colors.green,
      size: 28,
    ),
  ),
  IconButton(
    tooltip: 'Notlarım hakkında bilgi',
    onPressed: () {
      AppInfoDialog.show(
        context,
        title: 'Notlarım Nasıl Kullanılır?',
        
                items: [
          'Yeni klasör simgesine dokunarak klasör oluşturabilirsiniz.',
          'Yeni not simgesine dokunarak başlıklı ve içerikli not ekleyebilirsiniz.',
          'Klasörlerin içinde yeni klasörler ve notlar oluşturabilirsiniz.',
          'Notları ve klasörleri başka klasörlere taşıyabilirsiniz.',
          'Not ve klasörlerinizi menüdeki Sabitle seçeneğiyle listenin en üstüne alabilirsiniz.',
          'Öğelerin menüsünden yeniden adlandırma ve silme işlemlerini yapabilirsiniz.',
          'Sabitlenmiş bir öğeyi silerken ayrıca silme onayı vermeniz gerekir.',
          'Öğeleri basılı tutup sürükleyerek sıralayabilirsiniz.',
        ],

      );
    },
    icon: const Icon(Icons.help_outline),
  ),
],
      ),
      body: items.isEmpty
          ? const Center(
              child: Text(
                'Bu klasörde henüz içerik yok.\n'
                'Üstteki simgelerden not veya klasör ekleyebilirsin.',
                textAlign: TextAlign.center,
              ),
            )
          : ReorderableListView.builder(
              padding: const EdgeInsets.all(10),
              buildDefaultDragHandles: true,
              itemCount: items.length,
              onReorder: reorderItems,
              itemBuilder: (context, index) {
                final entry = items[index];
                final item = entry['data'] as Map<String, dynamic>;
                final isFolder = entry['type'] == 'folder';

                return buildItem(item, isFolder, index);
              },
            ),
    );
  }
}
