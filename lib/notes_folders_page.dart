
import 'dart:convert';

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

  List<Map<String, dynamic>> folders = [];
  String? selectedFolderId;
  bool loading = true;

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
        final decoded = jsonDecode(saved) as List;

        folders = decoded.map((item) {
          final folder = Map<String, dynamic>.from(item as Map);

          folder['notes'] = (folder['notes'] as List? ?? [])
              .map((note) => Map<String, dynamic>.from(note as Map))
              .toList();

          return folder;
        }).toList();
      } catch (_) {
        folders = [];
      }
    } else {
      // Eski notları Genel klasörüne aktar.
      final oldNotes = prefs.getString('personalNotes');

      List<Map<String, dynamic>> notes = [];

      if (oldNotes != null) {
        try {
          notes = (jsonDecode(oldNotes) as List)
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
        } catch (_) {
          notes = [];
        }
      }

      folders = [
        {
          'id': DateTime.now().microsecondsSinceEpoch.toString(),
          'name': 'Genel',
          'notes': notes,
        }
      ];

      await saveFolders();
    }

    if (folders.isEmpty) {
      folders = [
        {
          'id': DateTime.now().microsecondsSinceEpoch.toString(),
          'name': 'Genel',
          'notes': <Map<String, dynamic>>[],
        }
      ];

      await saveFolders();
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> saveFolders() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      storageKey,
      jsonEncode(folders),
    );
  }

  Map<String, dynamic>? get selectedFolder {
    for (final folder in folders) {
      if (folder['id'] == selectedFolderId) {
        return folder;
      }
    }

    return null;
  }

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
          maxLength: 40,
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
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (result == null || result.trim().isEmpty) {
      return null;
    }

    return result.trim();
  }

  Future<void> addFolder() async {
    final name = await askName(title: 'Yeni Klasör');

    if (name == null) return;

    if (folders.any((folder) =>
        (folder['name'] as String).toLowerCase() ==
        name.toLowerCase())) {
      showMessage('Bu isimde bir klasör zaten var.');
      return;
    }

    setState(() {
      folders.add({
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'name': name,
        'notes': <Map<String, dynamic>>[],
      });
    });

    await saveFolders();
  }

  Future<void> renameFolder(Map<String, dynamic> folder) async {
    final name = await askName(
      title: 'Klasörü Yeniden Adlandır',
      initial: folder['name'] as String,
    );

    if (name == null) return;

    if (folders.any((item) =>
        item['id'] != folder['id'] &&
        (item['name'] as String).toLowerCase() ==
            name.toLowerCase())) {
      showMessage('Bu isimde bir klasör zaten var.');
      return;
    }

    setState(() {
      folder['name'] = name;
    });

    await saveFolders();
  }

  Future<void> deleteFolder(Map<String, dynamic> folder) async {
    final notes = folder['notes'] as List;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Klasör silinsin mi?'),
        content: Text(
          '"${folder['name']}" klasörü ve içindeki '
          '${notes.length} not silinecek.',
        ),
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

    if (confirm != true) return;

    setState(() {
      folders.removeWhere((item) => item['id'] == folder['id']);

      if (selectedFolderId == folder['id']) {
        selectedFolderId = null;
      }

      if (folders.isEmpty) {
        folders.add({
          'id': DateTime.now().microsecondsSinceEpoch.toString(),
          'name': 'Genel',
          'notes': <Map<String, dynamic>>[],
        });
      }
    });

    await saveFolders();
  }

  Future<void> editNote({Map<String, dynamic>? note}) async {
    final folder = selectedFolder;

    if (folder == null) return;

    final titleController = TextEditingController(
      text: note?['title'] as String? ?? '',
    );

    final contentController = TextEditingController(
      text: note?['content'] as String? ?? '',
    );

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
                minLines: 4,
                maxLines: 8,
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
                showMessage('Not başlığı boş bırakılamaz.');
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
      setState(() {
        final notes = folder['notes'] as List;

        final data = {
          'id': note?['id'] ??
              DateTime.now().microsecondsSinceEpoch.toString(),
          'title': titleController.text.trim(),
          'content': contentController.text.trim(),
        };

        if (note == null) {
          notes.add(data);
        } else {
          final index = notes.indexWhere(
            (item) => item['id'] == note['id'],
          );

          if (index >= 0) {
            notes[index] = data;
          }
        }
      });

      await saveFolders();
    }

    titleController.dispose();
    contentController.dispose();
  }

  Future<void> deleteNote(Map<String, dynamic> note) async {
    final folder = selectedFolder;

    if (folder == null) return;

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

    if (confirm != true) return;

    setState(() {
      (folder['notes'] as List).removeWhere(
        (item) => item['id'] == note['id'],
      );
    });

    await saveFolders();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    final folder = selectedFolder;

    if (folder != null) {
      final notes = folder['notes'] as List;

      return SafeArea(child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    selectedFolderId = null;
                  });
                },
                icon: const Icon(Icons.arrow_back),
              ),
              Expanded(
                child: Text(
                  folder['name'] as String,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => editNote(),
                icon: const Icon(Icons.add),
                label: const Text('Not ekle'),
              ),
            ],
          ),
          Expanded(
            child: notes.isEmpty
                ? const Center(
                    child: Text('Bu klasörde henüz not yok.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: notes.length,
                    itemBuilder: (context, index) {
                      final note = Map<String, dynamic>.from(
                        notes[index] as Map,
                      );

                      return Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.description_outlined,
                          ),
                          title: Text(
                            note['title'] as String? ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            note['content'] as String? ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => editNote(note: note),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            onPressed: () => deleteNote(note),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
        ),
      );
    }

    return SafeArea(child: ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            IconButton(
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back),
            ),
            const Expanded(
              child: Text(
                'Notlarım',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: addFolder,
              icon: const Icon(Icons.create_new_folder_outlined),
              label: const Text('Klasör'),
            ),
          ],
        ),
        ),
        const SizedBox(height: 8),
        ...folders.map((item) {
          final itemFolder = item;
          final count = (itemFolder['notes'] as List).length;

          return Card(
            child: ListTile(
              leading: const Icon(
                Icons.folder,
                color: Color(0xFF1976D2),
              ),
              title: Text(
                itemFolder['name'] as String,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text('$count not'),
              onTap: () {
                setState(() {
                  selectedFolderId = itemFolder['id'] as String;
                });
              },
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'rename') {
                    renameFolder(itemFolder);
                  } else if (value == 'delete') {
                    deleteFolder(itemFolder);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'rename',
                    child: Text('Yeniden adlandır'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Klasörü sil'),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
