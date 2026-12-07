import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'database_helper.dart';
import 'package:cached_network_image/cached_network_image.dart';

// API Base URL - Insert your exact local IPv4 address here:
const String baseUrl = 'http://192.168.2.7:8000';

class AppTheme {
  final String name;
  final Color bg;
  final Color text;
  final Color appBar;
  final String? textureAsset; 
  AppTheme(this.name, this.bg, this.text, this.appBar, {this.textureAsset});
}

class AppSettings extends ChangeNotifier {
  double fontSize = 18.0;
  int appThemeIndex = 0;
  int readerThemeIndex = 0;
  int librarySortIndex = 0;

  final List < AppTheme > themes = [
    AppTheme("Dark", const Color(0xFF121212), Colors.grey[300]!, const Color(0xFF1F1F1F)),
    AppTheme("Light", const Color(0xFFF5F5F5), Colors.black87, Colors.blueGrey),
    AppTheme("Parchment", const Color(0xFFF4ECD8), Colors.brown[900]!, Colors.brown), 
    AppTheme("AMOLED", Colors.black, Colors.white60, const Color(0xFF111111)),
    AppTheme("Moon++", const Color(0xFF181C25), const Color(0xFFB0C4DE), const Color(0xFF11141A)), 
    AppTheme("Solarized", const Color(0xFFFDF6E3), const Color(0xFF657B83), const Color(0xFFEEE8D5)), 
  ];

  Color get appBgColor => themes[appThemeIndex].bg;
  Color get appTextColor => themes[appThemeIndex].text;
  Color get globalAppBarColor => themes[appThemeIndex].appBar;
  Color get readerBgColor => themes[readerThemeIndex].bg;
  Color get readerTextColor => themes[readerThemeIndex].text;
  Color get readerAppBarColor => themes[readerThemeIndex].appBar;
  String? get readerTexture => themes[readerThemeIndex].textureAsset;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    fontSize = prefs.getDouble('reader_font_size') ?? 18.0;
    appThemeIndex = prefs.getInt('app_theme_index') ?? 0;
    readerThemeIndex = prefs.getInt('reader_theme_index') ?? 0;
    librarySortIndex = prefs.getInt('library_sort_index') ?? 0;
    notifyListeners();
  }

  Future<void> updateFontSize(double val) async {
    fontSize = val;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('reader_font_size', val);
  }

  Future<void> updateAppTheme(int index) async {
    appThemeIndex = index;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('app_theme_index', index);
  }

  Future<void> updateReaderTheme(int index) async {
    readerThemeIndex = index;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reader_theme_index', index);
  }

  Future<void> updateLibrarySort(int index) async {
    librarySortIndex = index;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('library_sort_index', index);
  }
}

final appSettings = AppSettings();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appSettings.load();
  runApp(const NovelPlatformApp());
}

class NovelPlatformApp extends StatelessWidget {
  const NovelPlatformApp({super.key});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Nova Reader',
          theme: ThemeData(
            brightness: appSettings.appBgColor.computeLuminance() > 0.5 ? Brightness.light : Brightness.dark,
            primarySwatch: Colors.blueGrey,
            scaffoldBackgroundColor: appSettings.appBgColor,
            appBarTheme: AppBarTheme(
              backgroundColor: appSettings.globalAppBarColor,
              foregroundColor: appSettings.appBgColor.computeLuminance() > 0.5 ? Colors.black87 : Colors.white,
            ),
          ),
          home: const MainNavigation(),
        );
      },
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  final List < Widget > _screens = [const LibraryScreen(), const CatalogScreen()];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        return Scaffold(
          body: _screens[_currentIndex],
          bottomNavigationBar: BottomNavigationBar(
            backgroundColor: appSettings.globalAppBarColor,
            selectedItemColor: Colors.blueAccent,
            unselectedItemColor: appSettings.appTextColor.withValues(alpha: 0.5),
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.library_books), label: "My Library"),
              BottomNavigationBarItem(icon: Icon(Icons.explore), label: "Explore"),
            ],
          ),
        );
      },
    );
  }
}

void showGlobalSettings(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.blueGrey[900],
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (context) {
      return AnimatedBuilder(
        animation: appSettings,
        builder: (context, child) {
          return Padding(
            padding: const EdgeInsets.only(left: 24.0, right: 24.0, top: 24.0, bottom: 40.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("App Theme", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: List.generate(appSettings.themes.length, (index) {
                    bool isSelected = appSettings.appThemeIndex == index;
                    return GestureDetector(
                      onTap: () => appSettings.updateAppTheme(index),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: appSettings.themes[index].bg,
                          border: Border.all(color: isSelected ? Colors.blueAccent : Colors.grey[800]!, width: 2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(appSettings.themes[index].name, style: TextStyle(color: appSettings.themes[index].text, fontWeight: FontWeight.bold)),
                      ),
                    );
                  }),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

void showReaderSettings(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.blueGrey[900],
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    builder: (context) {
      return AnimatedBuilder(
        animation: appSettings,
        builder: (context, child) {
          return Padding(
            padding: const EdgeInsets.only(left: 24.0, right: 24.0, top: 24.0, bottom: 40.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Reading Theme", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: List.generate(appSettings.themes.length, (index) {
                    bool isSelected = appSettings.readerThemeIndex == index;
                    return GestureDetector(
                      onTap: () => appSettings.updateReaderTheme(index),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: appSettings.themes[index].bg,
                          border: Border.all(color: isSelected ? Colors.blueAccent : Colors.grey[800]!, width: 2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(appSettings.themes[index].name, style: TextStyle(color: appSettings.themes[index].text, fontWeight: FontWeight.bold)),
                      ),
                    );
                  }),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

enum SortOption { alphabetical, totalChapters, chaptersRead, recentlyUpdated }

// --- 1. LIBRARY SCREEN ---
// ==========================================
// 4. MY LIBRARY SCREEN (SIDELOADING & READING)
// ==========================================
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State < LibraryScreen > createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State < LibraryScreen > {
  List < Map < String, dynamic > > allNovels = [];
  List < Map < String, dynamic > > displayedNovels = [];
  bool isLoading = true;
  bool isSearching = false;
  bool isImporting = false; 
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadNovels();
  }

  Future<void> _importOldDatabase() async {
    setState(() => isImporting = true);
    String resultMessage = "Import successful!";
    
    try {
      final response = await http.get(Uri.parse('$baseUrl/sideload_old_db'));
      if (response.statusCode == 200) {
        final jsonBody = jsonDecode(response.body);
        
        if (jsonBody['status'] == 'success') {
          final List novels = jsonBody['novels'] as List? ?? [];
          final List chapters = jsonBody['chapters'] as List? ?? [];

          if (novels.isEmpty) {
            resultMessage = "Found the database, but it has 0 books inside!";
          } else {
            final Map<int, int> novelIdMap = {};
            int novelsImported = 0;

            for (var novel in novels) {
              final oldId = novel['id'] as int? ?? 0;
              final novelUrl = (novel['url'] ?? '').toString().trim();
              final novelTitle = (novel['title'] ?? '').toString().trim().toLowerCase();
              
              if (allNovels.any((n) {
                final existingUrl = (n['url'] ?? '').toString().trim();
                final existingTitle = (n['title'] ?? '').toString().trim().toLowerCase();
                return (novelUrl.isNotEmpty && existingUrl == novelUrl) ||
                       (novelTitle.isNotEmpty && existingTitle == novelTitle);
              })) {
                continue;
              }

              final int newId = await DatabaseHelper.instance.insertNovel(
                novel['title'] ?? 'Unknown',
                novel['image_url'] ?? novel['cover_url'] ?? '',
                novel['url'] ?? '',
              );
              novelIdMap[oldId] = newId;
              novelsImported++;
            }

            int chaptersImported = 0;
            for (var ch in chapters) {
              final oldNovelId = ch['novel_id'] as int? ?? 0;
              final newNovelId = novelIdMap[oldNovelId];
              if (newNovelId == null) continue; 
              await DatabaseHelper.instance.insertChapter(
                newNovelId,
                ch['chapter_number'] as int? ?? 0,
                ch['title'] ?? '',
                ch['content'] ?? '',
              );
              chaptersImported++;
            }

            await DatabaseHelper.instance.autoLinkImportedNovels();
            resultMessage = "Imported $novelsImported new novels & $chaptersImported chapters!";
          }
        } else {
          resultMessage = "Error: ${jsonBody['message']}";
        }
      } else {
        resultMessage = "Server Error: ${response.statusCode}";
      }
    } catch (e) {
      resultMessage = "Network failed. Is the Python server running? ($e)";
    }
    
    if (mounted) {
      setState(() => isImporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resultMessage, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), backgroundColor: Colors.blueGrey[800], duration: const Duration(seconds: 5))
      );
    }
    _loadNovels(); 
  }
  

  Future<void> _loadNovels() async {
    final dbData = await DatabaseHelper.instance.getNovels();
    final prefs = await SharedPreferences.getInstance();
    
    List < Map < String, dynamic > > enrichedNovels = [];
    
    for (var novel in dbData) {
      int novelId = novel['id'] as int;
      int totalChapters = await DatabaseHelper.instance.getTotalChapters(novelId);
      
      final chapters = await DatabaseHelper.instance.getChapterList(novelId);
      int firstAvailable = chapters.isNotEmpty ? chapters.first['chapter_number'] as int : 1;
      int bookmarked = prefs.getInt('bookmarked_chapter_$novelId') ?? firstAvailable;
      
      bool bookmarkExists = chapters.any((c) => c['chapter_number'] == bookmarked);
      if (!bookmarkExists && chapters.isNotEmpty) bookmarked = firstAvailable;
      
      double progress = totalChapters > 0 ? (chapters.indexWhere((c) => c['chapter_number'] == bookmarked) + 1) / totalChapters : 0.0;
      if (progress > 1.0) progress = 1.0;

      // Read total chapters directly from novels DB row
      int catalogTotal = novel['total_chapters'] as int? ?? 0;

      enrichedNovels.add({
        ...novel,
        'total_chapters': totalChapters,
        'catalog_total': catalogTotal,
        'bookmarked_chapter': bookmarked,
        'progress': progress,
      });
    }

    if (!mounted) return;
    setState(() {
      allNovels = enrichedNovels;
      displayedNovels = List.from(enrichedNovels);
      isLoading = false;
    });
    _applySort();
  }

  void _filterNovels(String query) {
    setState(() {
      displayedNovels = allNovels.where((novel) => novel['title'].toString().toLowerCase().contains(query.toLowerCase())).toList();
    });
    _applySort();
  }

  void _applySort() {
    setState(() {
      displayedNovels.sort((a, b) {
        SortOption currentSort = SortOption.values[appSettings.librarySortIndex];
        switch (currentSort) {
          case SortOption.alphabetical: return a['title'].toString().toLowerCase().compareTo(b['title'].toString().toLowerCase());
          case SortOption.totalChapters: return (b['total_chapters'] as int).compareTo(a['total_chapters'] as int);
          case SortOption.chaptersRead: return (b['bookmarked_chapter'] as int).compareTo(a['bookmarked_chapter'] as int);
          case SortOption.recentlyUpdated: return (b['last_updated'] as int).compareTo(a['last_updated'] as int);
        }
      });
    });
  }
  Future<void> _checkForUpdates(Map<String, dynamic> novel) async {
    String? targetUrl = novel['url'];
    
    if (targetUrl == null || targetUrl.isEmpty) {
      final TextEditingController urlController = TextEditingController();
      bool? submitted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: appSettings.appBgColor,
          title: Text("Link Novel", style: TextStyle(color: appSettings.appTextColor)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Paste its novelphoenix URL below to permanently link it:", style: TextStyle(color: appSettings.appTextColor)),
              const SizedBox(height: 12),
              TextField(
                controller: urlController,
                style: TextStyle(color: appSettings.appTextColor),
                decoration: InputDecoration(
                  hintText: "https://novelphoenix.com/novel/...",
                  hintStyle: TextStyle(color: appSettings.appTextColor.withValues(alpha: 0.5)),
                ),
              )
            ]
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
            TextButton(
              onPressed: () => Navigator.pop(context, true), 
              child: const Text("Link & Update", style: TextStyle(color: Colors.blueAccent))
            ),
          ]
        )
      );
      
      if (submitted == true && urlController.text.isNotEmpty) {
        targetUrl = urlController.text.trim();
        await DatabaseHelper.instance.updateNovelUrl(novel['id'], targetUrl);
        novel['url'] = targetUrl;
      } else {
        return; 
      }
    }
    
    if (!mounted) return;

    bool dialogOpen = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: appSettings.appBgColor,
        content: Row(
          children: [
            const CircularProgressIndicator(color: Colors.blueAccent),
            const SizedBox(width: 20),
            Text("Checking for new chapters...", style: TextStyle(color: appSettings.appTextColor)),
          ],
        ),
      ),
    ).then((_) => dialogOpen = false);

    try {
      final int downloadedChapters = (novel['total_chapters'] as int?) ?? 0;
      final safeUrl = Uri.encodeComponent(targetUrl);
      final response = await http.get(
        Uri.parse('$baseUrl/check_for_updates?novel_url=$safeUrl&downloaded_chapters=$downloadedChapters'),
      ).timeout(const Duration(seconds: 20));

      if (dialogOpen && mounted) {
        Navigator.pop(context);
        dialogOpen = false;
      }

      if (!mounted) return;

      if (response.statusCode != 200) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Server error: ${response.statusCode}"),
          backgroundColor: Colors.redAccent,
        ));
        return;
      }

      final data = jsonDecode(response.body);

      if (data['status'] == 'up_to_date') {
        final int liveCount = (data['live_chapters'] as int?) ?? downloadedChapters;
        await DatabaseHelper.instance.updateNovelTotalChapters(novel['id'], liveCount);
        _loadNovels();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("All caught up! Total chapters: $liveCount"),
          backgroundColor: Colors.green,
        ));
        return;
      }

      if (data['status'] == 'new_chapters') {
        final int nextChapterNum = data['next_chapter_number'] as int;
        final int liveChapters = data['live_chapters'] as int;
        final int newCount = data['new_chapter_count'] as int;

        String novelBase = (data['next_chapter_url'] as String? ?? targetUrl)
            .replaceAll(RegExp(r'/chapter-\d+.*$'), '')
            .replaceAll(RegExp(r'/chapters/?$'), '');

        final List<Map<String, dynamic>> chaptersToDownload = List.generate(newCount, (i) {
          final int chNum = nextChapterNum + i;
          return {
            'url': '$novelBase/chapter-$chNum',
            'explicit_chapter': chNum,
          };
        });

        await DatabaseHelper.instance.updateNovelTotalChapters(novel['id'], liveChapters);

        if (!mounted) return;
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => DownloadDialog(
            novel: {
              ...novel,
              'total_chapters': liveChapters,
              'cover_url': novel['cover_url'] ?? novel['image_url'] ?? '',
            },
            chaptersToDownload: chaptersToDownload,
          ),
        );
        _loadNovels();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Server response: ${data['message'] ?? data['status']}"),
          backgroundColor: Colors.orangeAccent,
        ));
      }
    } catch (e) {
      if (dialogOpen && mounted) {
        Navigator.pop(context);
        dialogOpen = false;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Update check failed: $e"),
          backgroundColor: Colors.redAccent,
        ));
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    if (isImporting) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Colors.blueAccent),
              const SizedBox(height: 24),
              Text("Importing old database...\nThis may take a minute based on chapter count.", textAlign: TextAlign.center, style: TextStyle(color: appSettings.appTextColor, fontSize: 16)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: TextStyle(color: appSettings.appBgColor.computeLuminance() > 0.5 ? Colors.black87 : Colors.white),
                decoration: InputDecoration(
                  hintText: "Search offline library...", 
                  hintStyle: TextStyle(color: (appSettings.appBgColor.computeLuminance() > 0.5 ? Colors.black87 : Colors.white).withValues(alpha: 0.7)), 
                  border: InputBorder.none
                ),
                onChanged: _filterNovels,
              )
            : const Text("My Library"),
        actions: [
          IconButton(
            icon: const Icon(Icons.system_update_alt, color: Colors.greenAccent),
            tooltip: "Import Old Database",
            onPressed: _importOldDatabase,
          ),
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                isSearching = !isSearching;
                if (!isSearching) {
                  _searchController.clear();
                  displayedNovels = List.from(allNovels);
                  _applySort();
                }
              });
            },
          ),
          PopupMenuButton < SortOption > (
            icon: const Icon(Icons.sort),
            initialValue: SortOption.values[appSettings.librarySortIndex], 
            onSelected: (SortOption result) async {
              await appSettings.updateLibrarySort(result.index);
              _applySort();
            },
            itemBuilder: (BuildContext context) => < PopupMenuEntry < SortOption > > [
              const PopupMenuItem < SortOption > (value: SortOption.alphabetical, child: Text('Alphabetical')),
              const PopupMenuItem < SortOption > (value: SortOption.totalChapters, child: Text('Total Chapters')),
              const PopupMenuItem < SortOption > (value: SortOption.chaptersRead, child: Text('Chapters Read')),
              const PopupMenuItem < SortOption > (value: SortOption.recentlyUpdated, child: Text('Recently Updated')),
            ],
          ),
          IconButton(icon: const Icon(Icons.palette), onPressed: () => showGlobalSettings(context)),

        ],
      ),
      
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: displayedNovels.length,
              itemBuilder: (context, index) {
                final novel = displayedNovels[index];
                
                return Dismissible(
                  key: Key('novel_${novel['id']}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(12)),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    child: const Icon(Icons.delete_forever, color: Colors.white, size: 32),
                  ),
                  confirmDismiss: (direction) async {
                    return await showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        backgroundColor: appSettings.appBgColor,
                        title: Text("Delete Novel?", style: TextStyle(color: appSettings.appTextColor)),
                        content: Text("This will permanently remove '${novel['title']}' and all its chapters from your device.", style: TextStyle(color: appSettings.appTextColor)),
                        actions: [
                          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text("Keep")),
                          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text("Delete", style: TextStyle(color: Colors.redAccent))),
                        ],
                      )
                    );
                  },
                  onDismissed: (direction) async {
                    await DatabaseHelper.instance.deleteNovel(novel['id']);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.remove('next_chapter_url_${novel['id']}');
                    _loadNovels(); 
                  },
                  child: Card(
                    clipBehavior: Clip.antiAlias, 
                    color: appSettings.appThemeIndex == 0 ? Colors.grey[850] : (appSettings.appBgColor.computeLuminance() > 0.5 ? Colors.white : Colors.grey[900]),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                await Navigator.push(context, MaterialPageRoute(builder: (context) => ReaderScreen(
                                  novelId: novel['id'], 
                                  novelTitle: novel['title'],
                                  initialChapter: novel['bookmarked_chapter'] 
                                )));
                                _loadNovels(); 
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6.0),
                                      child: (novel['image_url'] == null || novel['image_url'].toString().isEmpty) 
                                        ? Icon(Icons.menu_book, size: 40, color: appSettings.appTextColor) 
                                        : CachedNetworkImage(
                                            imageUrl: novel['image_url'].toString().startsWith('http') 
                                                ? novel['image_url'].toString() 
                                                : (novel['image_url'].toString().startsWith('//') 
                                                    ? 'https:${novel['image_url']}' 
                                                    : 'https://novelphoenix.com${novel['image_url']}'),
                                            httpHeaders: const {
                                              "Referer": "https://novelphoenix.com/",
                                              "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/114.0.0.0 Safari/537.36",
                                              "Accept": "image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8",
                                              "Accept-Encoding": "gzip, deflate, br"
                                            },
                                            width: 50, 
                                            height: 75, 
                                            fit: BoxFit.cover, 
                                            placeholder: (context, url) => Container(
                                              width: 50, 
                                              height: 75, 
                                              color: Colors.blueGrey.withValues(alpha: 0.3), 
                                              child: const Center(
                                                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                              )
                                            ), 
                                            errorWidget: (context, url, error) => Icon(Icons.menu_book, size: 40, color: appSettings.appTextColor)
                                          ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(novel['title'], style: TextStyle(color: appSettings.appTextColor, fontWeight: FontWeight.bold, fontSize: 16)),
                                          const SizedBox(height: 12),
                                          LinearProgressIndicator(
                                            value: novel['progress'],
                                            backgroundColor: appSettings.appTextColor.withValues(alpha: 0.1),
                                            color: Colors.blueAccent,
                                            minHeight: 6,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          const SizedBox(height: 6),
                                          Builder(builder: (context) {
                                final int downloaded = novel['total_chapters'] as int;
                                final int catalogTot = novel['catalog_total'] as int? ?? 0;
                                final String totalStr = catalogTot > downloaded ? '$catalogTot' : '$downloaded';
                                return Text("Ch. ${novel['bookmarked_chapter']} / $totalStr  (${(novel['progress'] * 100).toStringAsFixed(1)}%)", style: TextStyle(color: appSettings.appTextColor.withValues(alpha: 0.7), fontSize: 12));
                              }),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
SizedBox(
                                width: 68,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    // NEW: The Targeted Update Button
                                    Expanded(
                                      child: Material(
                                        color: Colors.greenAccent.withValues(alpha: 0.15), 
                                        child: InkWell(
                                          onTap: () => _checkForUpdates(novel),
                                          child: const Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.update, color: Colors.greenAccent, size: 24),
                                              SizedBox(height: 4),
                                              Text("UPDATE", style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold))
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    // EXISTING: The TOC Button
                                    Expanded(
                                      child: Material(
                                        color: Colors.blueAccent.withValues(alpha: 0.15), 
                                        child: InkWell(
                                          onTap: () async {
                                            await Navigator.push(context, MaterialPageRoute(builder: (context) => TocScreen(novelId: novel['id'], novelTitle: novel['title'])));
                                            _loadNovels(); 
                                          },
                                          child: const Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.format_list_bulleted, color: Colors.blueAccent, size: 24),
                                              SizedBox(height: 4),
                                              Text("TOC", style: TextStyle(color: Colors.blueAccent, fontSize: 10, fontWeight: FontWeight.bold))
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
                  ),
                );
              },
            ),
    );
  }
}

// ==========================================
// 1. EXPLORE TAB (OFFLINE CATALOG)
// ==========================================
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});
  @override
  State < CatalogScreen > createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State < CatalogScreen > {
  List < Map < String, dynamic > > offlineCatalog = [];
  Map<String, int> downloadedTrackerByUrl = {};
  Map<String, int> downloadedTrackerByTitle = {};
  bool isLoading = true;
  bool isSyncing = false;
  int currentPage = 1; 
  int totalBooksInDb = 0;
  
  bool isSearching = false;
  String currentSearchQuery = "";
  final TextEditingController _searchController = TextEditingController();
  late PageController _pageController;
  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0); // NEW
    _loadLocalCatalog();
  }

  // NEW: Always dispose controllers to prevent memory leaks
  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
Future<void> _loadLocalCatalog() async {
    final data = await DatabaseHelper.instance.getOfflineCatalog(page: currentPage, search: currentSearchQuery);
    final count = await DatabaseHelper.instance.getCatalogCount(search: currentSearchQuery);
    
    final myLibrary = await DatabaseHelper.instance.getNovels();
    Map<String, int> trackerUrl = {};
    Map<String, int> trackerTitle = {};
    
    for (var n in myLibrary) {
      int total = await DatabaseHelper.instance.getTotalChapters(n['id']);
      if (n['url'] != null && n['url'].toString().isNotEmpty) {
        trackerUrl[n['url']] = total;
      }
      // NEW: Always track the title as a fallback for older books!
      trackerTitle[n['title']] = total; 
    }
    
    if (mounted) {
      setState(() {
        offlineCatalog = data;
        totalBooksInDb = count;
        downloadedTrackerByUrl = trackerUrl;
        downloadedTrackerByTitle = trackerTitle;
        isLoading = false;
      });
    }
  }

  Future<void> _syncMasterCatalog() async {
    setState(() => isSyncing = true);
    try {
      final response = await http.get(Uri.parse('$baseUrl/download_master_catalog'));
      
      if (response.statusCode == 200) {
        final dynamic decodedData = json.decode(response.body);
        List<dynamic> catalogList = [];

        // Safely extract the list regardless of how it was wrapped!
        if (decodedData is List) {
          catalogList = decodedData;
        } else if (decodedData is Map && decodedData.containsKey('catalog')) {
          catalogList = decodedData['catalog'];
        }

        if (catalogList.isNotEmpty) {
          await DatabaseHelper.instance.batchInsertCatalog(catalogList);
          await DatabaseHelper.instance.autoLinkImportedNovels();
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Successfully synced ${catalogList.length} novels!"), backgroundColor: Colors.green)
            );
          }
        } else {
          throw Exception("Catalog file was empty.");
        }
      } else {
        throw Exception("Server Error ${response.statusCode}");
      }
    } catch (e) {
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Sync failed. Check console for error."), backgroundColor: Colors.red)
        );
      }
    }
    
    if (mounted) {
      setState(() => isSyncing = false);
      _loadLocalCatalog(); // Refresh the grid
    }
  }

  int get totalPages => (totalBooksInDb / 20).ceil() == 0 ? 1 : (totalBooksInDb / 20).ceil();

void _showPagePicker() {
    TextEditingController pageController = TextEditingController(text: currentPage.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: appSettings.appBgColor,
        title: Text("Jump to Page", style: TextStyle(color: appSettings.appTextColor)),
        content: TextField(
          controller: pageController,
          keyboardType: TextInputType.number,
          style: TextStyle(color: appSettings.appTextColor),
          decoration: InputDecoration(
            hintText: "1 to $totalPages",
            hintStyle: TextStyle(color: appSettings.appTextColor.withValues(alpha: 0.5)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              int? newPage = int.tryParse(pageController.text);
              if (newPage != null && newPage >= 1 && newPage <= totalPages) {
                // NEW: This tells the PageView to swipe instantly to the typed page!
                _pageController.jumpToPage(newPage - 1);
                Navigator.pop(context);
              }
            },
            child: const Text("Go", style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold))
          ),
        ]
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isSyncing) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Colors.blueAccent),
              const SizedBox(height: 24),
              Text("Syncing Catalog from PC...\nThis takes a few seconds.", textAlign: TextAlign.center, style: TextStyle(color: appSettings.appTextColor, fontSize: 16)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: TextStyle(color: appSettings.appBgColor.computeLuminance() > 0.5 ? Colors.black87 : Colors.white),
                decoration: InputDecoration(
                  hintText: "Search offline catalog...", 
                  hintStyle: TextStyle(color: (appSettings.appBgColor.computeLuminance() > 0.5 ? Colors.black87 : Colors.white).withValues(alpha: 0.7)), 
                  border: InputBorder.none
                ),
                onChanged: (val) {
                  setState(() { currentSearchQuery = val; currentPage = 1; });
                  if (_pageController.hasClients) _pageController.jumpToPage(0);
                  _loadLocalCatalog(); 
                },
              )
              : InkWell(
                onTap: _showPagePicker,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // NEW: Flexible prevents the overflow crash!
                      Flexible(
                        child: Text(
                          "Explore (Pg $currentPage / $totalPages)", 
                          style: const TextStyle(fontSize: 18),
                          overflow: TextOverflow.ellipsis, // Adds ... if it gets too cramped
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_drop_down, size: 24),
                    ],
                  ),
                ),
              ),
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_download, color: Colors.greenAccent),
            tooltip: "Sync Master Catalog",
            onPressed: _syncMasterCatalog,
          ),
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                isSearching = !isSearching;
                if (!isSearching && currentSearchQuery.isNotEmpty) {
                  _searchController.clear();
                  currentSearchQuery = "";
                  currentPage = 1;
                  if (_pageController.hasClients) _pageController.jumpToPage(0);
                  _loadLocalCatalog();
                }
              });
            },
          ),
        ],
      ),
      // NEW: Swappable PageView body!
      body: offlineCatalog.isEmpty && !isLoading
          ? Center(child: Text("Catalog is empty. Press the Cloud icon to sync!", style: TextStyle(color: appSettings.appTextColor)))
          : PageView.builder(
              controller: _pageController,
              itemCount: totalPages,
              onPageChanged: (index) {
                if (currentPage != index + 1) {
                  setState(() {
                    currentPage = index + 1;
                    isLoading = true;
                  });
                  _loadLocalCatalog();
                }
              },
              itemBuilder: (context, pageIndex) {
                if (pageIndex + 1 != currentPage || isLoading) {
                  return const Center(child: CircularProgressIndicator(color: Colors.blueAccent));
                }
                
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, childAspectRatio: 0.65, crossAxisSpacing: 16, mainAxisSpacing: 16,
                  ),
                  itemCount: offlineCatalog.length,
                  itemBuilder: (context, index) {
                    final novel = offlineCatalog[index];
                      bool isDownloaded = downloadedTrackerByUrl.containsKey(novel['url']) || downloadedTrackerByTitle.containsKey(novel['title']);
                      int savedChs = 0;
                      if (isDownloaded) {
                        savedChs = downloadedTrackerByUrl[novel['url']] ?? downloadedTrackerByTitle[novel['title']] ?? 0;
                      }
                      
                      int catalogChs = int.tryParse(novel['chapter_count'].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                      int missingChs = catalogChs > savedChs ? catalogChs - savedChs : 0;
                      bool isUnknown = catalogChs <= 1;
                    return Card(
                      color: appSettings.appThemeIndex == 0 ? Colors.grey[850] : (appSettings.appBgColor.computeLuminance() > 0.5 ? Colors.white : Colors.grey[900]),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () async {
                          await Navigator.push(context, MaterialPageRoute(
                            builder: (context) => NovelDetailsScreen(novel: novel)
                          ));
                          _loadLocalCatalog();
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                        Expanded(
                          // NEW: Stack allows us to place badges over the image!
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                            (novel['cover_url'] == null || novel['cover_url'].toString().isEmpty) 
                              ? Icon(Icons.book, size: 50, color: appSettings.appTextColor.withValues(alpha: 0.5)) 
                              : CachedNetworkImage(
                                  imageUrl: novel['cover_url'].toString().startsWith('http') 
                                      ? novel['cover_url'].toString() 
                                      : (novel['cover_url'].toString().startsWith('//') 
                                          ? 'https:${novel['cover_url']}' 
                                          : 'https://novelphoenix.com${novel['cover_url']}'),
                                  httpHeaders: const {
                                    "Referer": "https://novelphoenix.com/",
                                    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/114.0.0.0 Safari/537.36",
                                    "Accept": "image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8",
                                    "Accept-Encoding": "gzip, deflate, br"
                                  },
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    color: Colors.blueGrey.withValues(alpha: 0.3), 
                                    child: const Center(child: CircularProgressIndicator())
                                  ),
                                  errorWidget: (context, url, error) => Icon(Icons.book, size: 50, color: appSettings.appTextColor.withValues(alpha: 0.5)),
                                ),
                              
                              // STATUS BADGE (Top Right)
                              Positioned(
                                top: 6, right: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.75), 
                                    borderRadius: BorderRadius.circular(6)
                                  ),
                                  child: Text(
                                    novel['status'] ?? 'Ongoing', 
                                    style: TextStyle(
                                      color: novel['status'] == 'Completed' ? Colors.greenAccent : Colors.orangeAccent, 
                                      fontSize: 10, fontWeight: FontWeight.bold
                                    )
                                  ),
                                ),
                              ),

                              // CHAPTER COUNT BADGE (Bottom Left)
                              Positioned(
                                bottom: 6, left: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.75), 
                                    borderRadius: BorderRadius.circular(6)
                                  ),
                                  child: Text(
                                    isUnknown
                                        ? 'Sync to check'
                                        : (novel['chapter_count'].toString().toLowerCase().contains('ch') ? novel['chapter_count'] : "${novel['chapter_count']} Chs"), 
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)
                                  ),
                                ),
                              ),
                           // MISSING CHAPTERS BADGE (Top Left)
                              if (isDownloaded)
                                Positioned(
                                  top: 6, left: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                    decoration: BoxDecoration(
                                      // NEW: BlueGrey for Unknown, Red for Missing, Green for Up to Date
                                      color: isUnknown ? Colors.blueGrey : (missingChs > 0 ? Colors.redAccent : Colors.greenAccent), 
                                      borderRadius: BorderRadius.circular(6)
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(isUnknown ? Icons.sync : (missingChs > 0 ? Icons.warning : Icons.check_circle), size: 12, color: Colors.white),
                                        const SizedBox(width: 4),
                                        Text(
                                          isUnknown ? "Sync to check" : (missingChs > 0 ? "$missingChs Missing" : "Up to Date"), 
                                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(novel['title'], maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: appSettings.appTextColor)),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}



// 3. THE DOWNLOAD DIALOG (RESUME ENGINE)
// ==========================================
class DownloadDialog extends StatefulWidget {
  final Map<String, dynamic> novel;
  final List<Map<String, dynamic>> chaptersToDownload;
  const DownloadDialog({super.key, required this.novel, required this.chaptersToDownload});

  @override
  State<DownloadDialog> createState() => _DownloadDialogState();
}

class _DownloadDialogState extends State<DownloadDialog> {
  String statusText = "Starting Download...";
  int totalChaptersSaved = 0; 
  bool isDownloading = true;
  bool _isCancelled = false; 

  final http.Client _client = http.Client();

  @override
  void initState() {
    super.initState();
    _startDownloadLoop();
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  Future<void> _startDownloadLoop() async {
    try {
      int totalChs = 0;
      if (widget.novel['total_chapters'] is int) {
        totalChs = widget.novel['total_chapters'];
      } else if (widget.novel['total_chapters'] != null) {
        totalChs = int.tryParse(widget.novel['total_chapters'].toString().replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      } else if (widget.novel['chapter_count'] != null) {
        totalChs = int.tryParse(widget.novel['chapter_count'].toString().replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      }

      int novelId = await DatabaseHelper.instance.insertNovel(
        widget.novel['title'] ?? 'Unknown',
        widget.novel['cover_url'] ?? widget.novel['image_url'] ?? '',
        widget.novel['url'] ?? '',
        totalChapters: totalChs,
      );
      
      int chaptersInDb = await DatabaseHelper.instance.getTotalChapters(novelId);
      setState(() => totalChaptersSaved = chaptersInDb);

      for (var ch in widget.chaptersToDownload) {
        if (!mounted) return;
        if (_isCancelled) {
          setState(() { statusText = "Download Paused."; isDownloading = false; });
          break;
        }

        int currentChapter = ch['explicit_chapter'] as int? ?? 1;
        String currentUrl = (ch['url'] ?? '').toString();

        setState(() => statusText = "Scraping Chapter $currentChapter...");
        
        try {
          final safeTargetUrl = Uri.encodeComponent(currentUrl);
          final response = await _client.post(
            Uri.parse('$baseUrl/scrape_chapter?url=$safeTargetUrl&chapter_number=$currentChapter'),
          ).timeout(const Duration(seconds: 15));

          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            final int chapterNum = (data['chapter_number'] as int?) ?? currentChapter;
            final existingCh = await DatabaseHelper.instance.getChapter(novelId, chapterNum);
            
            if (existingCh == null) {
              await DatabaseHelper.instance.insertChapter(
                novelId, chapterNum, data['title'] ?? 'Chapter $chapterNum', data['content'] ?? ''
              );
              setState(() { totalChaptersSaved++; });
            } else {
              final db = await DatabaseHelper.instance.database;
              await db.update('chapters', {
                'title': data['title'] ?? 'Chapter $chapterNum',
                'content': data['content'] ?? '',
              }, where: 'novel_id = ? AND chapter_number = ?', whereArgs: [novelId, chapterNum]);
            }
            await Future.delayed(const Duration(milliseconds: 500));
          } else {
            setState(() { statusText = "Error: Server returned ${response.statusCode}\nDownload paused."; isDownloading = false; });
            return;
          }
        } catch (e) {
          if (mounted) {
            if (_isCancelled) {
              setState(() { statusText = "Download Paused."; isDownloading = false; });
            } else {
              setState(() { statusText = "Connection Failed on Ch $currentChapter.\nError: $e"; isDownloading = false; });
            }
          }
          return;
        }
      }
      
      if (!_isCancelled && mounted) {
        setState(() { statusText = "Selected chapters downloaded successfully!"; isDownloading = false; });
      }

    } catch (e) {
      if (mounted) {
        setState(() { statusText = "Engine Error: $e"; isDownloading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: appSettings.appBgColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text("Downloading ${widget.novel['title']}", style: TextStyle(color: appSettings.appTextColor, fontSize: 18)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isDownloading) const CircularProgressIndicator(color: Colors.blueAccent),
          if (isDownloading) const SizedBox(height: 24),
          Text(statusText, textAlign: TextAlign.center, style: TextStyle(color: appSettings.appTextColor)),
          const SizedBox(height: 12),
          Text("Total Chapters Saved: $totalChaptersSaved", style: const TextStyle(color: Colors.blueAccent, fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
      actions: [
        if (isDownloading)
          TextButton(
            onPressed: () {
              setState(() { _isCancelled = true; statusText = "Stopping..."; });
              _client.close(); 
            }, 
            child: const Text("Cancel", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))
          ),
        if (!isDownloading)
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Done", style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)))
      ],
    );
  }
}
// --- 4. TABLE OF CONTENTS SCREEN ---
class TocScreen extends StatefulWidget {
  final int novelId;
  final String novelTitle;
  const TocScreen({super.key, required this.novelId, required this.novelTitle});
  @override
  State<TocScreen> createState() => _TocScreenState();
}

class _TocScreenState extends State<TocScreen> {
  List < Map < String, dynamic > > allChapters = [];
  List < Map < String, dynamic > > displayedChapters = [];
  int bookmarkedChapter = 1;
  bool isSearching = false;
  
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController(); 

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final data = await DatabaseHelper.instance.getChapterList(widget.novelId);
    final prefs = await SharedPreferences.getInstance();
    
    setState(() {
      allChapters = data;
      displayedChapters = data;
      bookmarkedChapter = prefs.getInt('bookmarked_chapter_${widget.novelId}') ?? 1;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      int currentIndex = displayedChapters.indexWhere((ch) => ch['chapter_number'] == bookmarkedChapter);
      if (currentIndex != -1 && _scrollController.hasClients) {
        double offset = (currentIndex > 4) ? (currentIndex - 4) * 56.0 : 0.0;
        _scrollController.jumpTo(offset);
      }
    });
  }

  void _filterChapters(String query) {
    setState(() {
      displayedChapters = allChapters.where((chapter) {
        return chapter['title'].toString().toLowerCase().contains(query.toLowerCase()) || chapter['chapter_number'].toString().contains(query);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isLight = appSettings.appBgColor.computeLuminance() > 0.5;
    return Scaffold(
      appBar: AppBar(
        title: isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                keyboardType: TextInputType.text,
                style: TextStyle(color: isLight ? Colors.black87 : Colors.white),
                decoration: InputDecoration(
                  hintText: "Search chapter # or title...", 
                  hintStyle: TextStyle(color: (isLight ? Colors.black87 : Colors.white).withValues(alpha: 0.7)), 
                  border: InputBorder.none
                ),
                onChanged: _filterChapters,
              )
            : Text(widget.novelTitle),
        actions: [
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                isSearching = !isSearching;
                if (!isSearching) {
                  _searchController.clear();
                  displayedChapters = allChapters;
                }
              });
            },
          ),
          IconButton(icon: const Icon(Icons.palette), onPressed: () => showGlobalSettings(context)),
        ],
      ),
      body: allChapters.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              controller: _scrollController, 
              itemCount: displayedChapters.length,
              itemBuilder: (context, index) {
                final chapterNum = displayedChapters[index]['chapter_number'] as int;
                final isBookmarked = chapterNum == bookmarkedChapter;

                return ListTile(
                  title: Text(
                    displayedChapters[index]['title'] as String,
                    style: TextStyle(fontWeight: isBookmarked ? FontWeight.bold : FontWeight.normal, color: isBookmarked ? Colors.blueAccent : appSettings.appTextColor),
                  ),
                  trailing: isBookmarked ? const Icon(Icons.bookmark, color: Colors.blueAccent) : null,
                  onTap: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (context) => ReaderScreen(
                      novelId: widget.novelId, 
                      novelTitle: widget.novelTitle,
                      initialChapter: chapterNum
                    )));
                    _loadData();
                  },
                );
              },
            ),
    );
  }
}

class ReaderDrawer extends StatefulWidget {
  final List < Map < String, dynamic > > allChapters;
  final int currentVisibleChapter;
  final Function(int) onJump;
  const ReaderDrawer({super.key, required this.allChapters, required this.currentVisibleChapter, required this.onJump});

  @override
  State<ReaderDrawer> createState() => _ReaderDrawerState();
}

class _ReaderDrawerState extends State<ReaderDrawer> {
  late List < Map < String, dynamic > > displayedChapters;
  late ScrollController _scrollController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    displayedChapters = widget.allChapters;
    int currentIndex = displayedChapters.indexWhere((ch) => ch['chapter_number'] == widget.currentVisibleChapter);
    double initialOffset = (currentIndex > 4) ? (currentIndex - 4) * 56.0 : 0.0;
    _scrollController = ScrollController(initialScrollOffset: initialOffset);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _filter(String query) {
    setState(() {
      if (query.trim().isEmpty) {
        displayedChapters = widget.allChapters;
        return;
      }
      displayedChapters = widget.allChapters.where((ch) => ch['title'].toString().toLowerCase().contains(query.trim().toLowerCase())).toList();
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: appSettings.appBgColor,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: TextField(
                controller: _searchController,
                style: TextStyle(color: appSettings.appTextColor),
                decoration: InputDecoration(
                  hintText: "Search chapters...",
                  hintStyle: TextStyle(color: appSettings.appTextColor.withValues(alpha: 0.5)),
                  prefixIcon: Icon(Icons.search, color: appSettings.appTextColor),
                  filled: true,
                  fillColor: appSettings.appThemeIndex == 0 ? Colors.grey[850] : (appSettings.appBgColor.computeLuminance() > 0.5 ? Colors.grey[200] : Colors.grey[900]),
                  focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.blueAccent, width: 2), borderRadius: BorderRadius.circular(12)),
                  enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.transparent), borderRadius: BorderRadius.circular(12)),
                ),
                onChanged: _filter,
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                itemCount: displayedChapters.length,
                itemBuilder: (context, index) {
                  final chapNum = displayedChapters[index]['chapter_number'] as int;
                  final isCurrent = chapNum == widget.currentVisibleChapter;

                  return ListTile(
                    title: Text(
                      displayedChapters[index]['title'],
                      style: TextStyle(color: isCurrent ? Colors.blueAccent : appSettings.appTextColor, fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      widget.onJump(chapNum);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- 5. READER SCREEN ---
class ReaderScreen extends StatefulWidget {
  final int novelId;
  final String novelTitle;
  final int initialChapter;
  const ReaderScreen({super.key, required this.novelId, required this.novelTitle, required this.initialChapter});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  Map < String, dynamic > ? currentChapterData;
  List < String > _chapterParagraphs = [];
  List < Map < String, dynamic > > drawerChapters = [];
  
  late int currentVisibleChapter;
  int totalChapters = 1; 
  
  bool _isLoading = true;
  bool _isTransitioning = false; 
  bool _isScrubbing = false; 
  bool _isFingerDown = false; 
  
  bool _showBars = false;
  bool _isReDownloading = false;
  double _currentChapterProgress = 0.0; 
  double _textOpacity = 1.0; 
  
  final GlobalKey < ScaffoldState > _scaffoldKey = GlobalKey < ScaffoldState > ();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    currentVisibleChapter = widget.initialChapter;
    
    _loadDrawerData();
    _fetchTotalChapters();
    _loadChapter(widget.initialChapter);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _isTransitioning || currentChapterData == null) return;
    final position = _scrollController.position;
    final double offset = position.pixels;
    final double maxScroll = position.maxScrollExtent;

    if (!_isScrubbing && maxScroll > 0) {
      setState(() => _currentChapterProgress = (offset / maxScroll).clamp(0.0, 1.0));
    }

    if (_showBars && position.userScrollDirection != ScrollDirection.idle) {
      setState(() => _showBars = false);
    }

    if (_isScrubbing) return;
    if (!_isFingerDown) return;

    const double snapThreshold = 60.0; 
    if (offset >= maxScroll + snapThreshold) {
      if (currentVisibleChapter < totalChapters) _goToNextChapter();
    } else if (offset <= -snapThreshold) {
      if (currentVisibleChapter > 1) _goToPrevChapter();
    }
  }

  Future<void> _goToNextChapter() async {
    if (_isTransitioning) return;
    setState(() { _isTransitioning = true; _textOpacity = 0.0; });
    await Future.delayed(const Duration(milliseconds: 150));
    
    int next = currentVisibleChapter + 1;
    final chapterData = await DatabaseHelper.instance.getChapter(widget.novelId, next);
    
    if (chapterData != null && mounted) {
      setState(() {
        currentChapterData = chapterData;
        _chapterParagraphs = (chapterData['content'] as String).split('\n');
        currentVisibleChapter = next;
        _currentChapterProgress = 0.0; 
      });
      _updateBookmark(next);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) _scrollController.jumpTo(0.0);
        if (mounted) setState(() { _textOpacity = 1.0; _isTransitioning = false; });
      });
    } else {
      if (mounted) setState(() { _textOpacity = 1.0; _isTransitioning = false; });
    }
  }

  Future<void> _goToPrevChapter() async {
    if (_isTransitioning) return;
    setState(() { _isTransitioning = true; _textOpacity = 0.0; });
    await Future.delayed(const Duration(milliseconds: 150));
    
    int prev = currentVisibleChapter - 1;
    final chapterData = await DatabaseHelper.instance.getChapter(widget.novelId, prev);
    
    if (chapterData != null && mounted) {
      setState(() {
        currentChapterData = chapterData;
        _chapterParagraphs = (chapterData['content'] as String).split('\n');
        currentVisibleChapter = prev;
        _currentChapterProgress = 1.0; 
      });
      _updateBookmark(prev);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 50), () {
          if (_scrollController.hasClients && mounted) _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
          if (mounted) setState(() { _textOpacity = 1.0; _isTransitioning = false; });
        });
      });
    } else {
      if (mounted) setState(() { _textOpacity = 1.0; _isTransitioning = false; });
    }
  }

  Future<void> _fetchTotalChapters() async {
    final count = await DatabaseHelper.instance.getTotalChapters(widget.novelId);
    if (mounted) setState(() => totalChapters = count > 0 ? count : 1);
  }

  Future<void> _loadDrawerData() async {
    final data = await DatabaseHelper.instance.getChapterList(widget.novelId);
    if (mounted) setState(() => drawerChapters = data);
  }

  Future<void> _loadChapter(int chapNum) async {
    setState(() => _isLoading = true);
    final chapterData = await DatabaseHelper.instance.getChapter(widget.novelId, chapNum);
    
    if (chapterData != null && mounted) {
      setState(() {
        currentChapterData = chapterData;
        _chapterParagraphs = (chapterData['content'] as String).split('\n');
        currentVisibleChapter = chapNum;
        _currentChapterProgress = 0.0;
        _textOpacity = 1.0; 
        _isLoading = false;
      });
      _updateBookmark(chapNum);
      if (_scrollController.hasClients) _scrollController.jumpTo(0.0);
    } else if (mounted) {
      setState(() {
        currentChapterData = {'title': 'Error: Chapter Missing', 'content': 'This chapter was not successfully downloaded to your device.'};
        _chapterParagraphs = ['Return to the Explore tab and tap the novel again to resume downloading.'];
        _isLoading = false;
      });
    }
  }

  Future<void> _updateBookmark(int chapterNum) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('bookmarked_chapter_${widget.novelId}', chapterNum);
  }

  void _jumpToChapter(int chapterNum) {
    _loadChapter(chapterNum);
  }

  Future<void> _reDownloadChapter() async {
    if (_isReDownloading) return;
    setState(() => _isReDownloading = true);
    try {
      // Get the novel URL from DB to build the chapter URL
      final novels = await DatabaseHelper.instance.getNovels();
      final novel = novels.firstWhere(
        (n) => n['id'] == widget.novelId,
        orElse: () => <String, dynamic>{},
      );
      final String novelUrl = (novel['url'] ?? '').toString().trim();
      if (novelUrl.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("No URL linked to this novel. Link it from the Library screen first."),
            backgroundColor: Colors.orange,
          ));
        }
        return;
      }

      // Strip any trailing /chapters or /chapter-N and build the chapter URL
      final String novelBase = novelUrl
          .replaceAll(RegExp(r'/chapters/?$'), '')
          .replaceAll(RegExp(r'/chapter-\d+.*$'), '')
          .replaceAll(RegExp(r'/$'), '');
      final String chapterUrl = '$novelBase/chapter-$currentVisibleChapter';
      final String safeUrl = Uri.encodeComponent(chapterUrl);

      final response = await http.post(
        Uri.parse('$baseUrl/scrape_chapter?url=$safeUrl&chapter_number=$currentVisibleChapter'),
      ).timeout(const Duration(seconds: 20));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success' && (data['content'] as String? ?? '').isNotEmpty) {
          final int chNum = (data['chapter_number'] as int?) ?? currentVisibleChapter;
          final String title = (data['title'] as String?) ?? 'Chapter $chNum';
          final String content = data['content'] as String;

          await DatabaseHelper.instance.insertChapter(widget.novelId, chNum, title, content);

          if (!mounted) return;

          // Reload into the reader immediately
          setState(() {
            currentChapterData = {'title': title, 'content': content};
            _chapterParagraphs = content.split('\n');
            _showBars = false;
          });
          if (_scrollController.hasClients) _scrollController.jumpTo(0.0);

          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Chapter re-downloaded!"),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("Failed: ${data['message'] ?? 'Empty content returned'}"),
            backgroundColor: Colors.redAccent,
          ));
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Server error: ${response.statusCode}"),
          backgroundColor: Colors.redAccent,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Re-download failed: $e"),
          backgroundColor: Colors.redAccent,
        ));
      }
    } finally {
      if (mounted) setState(() => _isReDownloading = false);
    }
  }

  void _showFontSizeDialog() {
    final TextEditingController sizeController = TextEditingController(text: appSettings.fontSize.toInt().toString());
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: appSettings.readerBgColor,
          title: Text("Custom Font Size", style: TextStyle(color: appSettings.readerTextColor)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: sizeController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: appSettings.readerTextColor),
                decoration: InputDecoration(
                  labelText: "Enter Size (e.g., 19.5)",
                  labelStyle: TextStyle(color: appSettings.readerTextColor.withValues(alpha: 0.7)),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: appSettings.readerTextColor.withValues(alpha: 0.3))),
                  focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Colors.blueAccent)),
                ),
                onChanged: (val) {
                  final parsed = double.tryParse(val);
                  if (parsed != null && parsed >= 10.0 && parsed <= 60.0) appSettings.updateFontSize(parsed);
                },
              ),
              const SizedBox(height: 24),
              const Text("Quick Presets:", style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [14, 18, 22, 26, 30].map((size) {
                  return ActionChip(
                    backgroundColor: appSettings.readerAppBarColor,
                    labelStyle: const TextStyle(color: Colors.white),
                    label: Text(size.toString()),
                    onPressed: () { sizeController.text = size.toString(); appSettings.updateFontSize(size.toDouble()); },
                  );
                }).toList(),
              )
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Done", style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)))],
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        final Color iconColor = appSettings.readerAppBarColor.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;

        return Scaffold(
          key: _scaffoldKey,
          drawer: ReaderDrawer(key: ValueKey(currentVisibleChapter), allChapters: drawerChapters, currentVisibleChapter: currentVisibleChapter, onJump: _jumpToChapter),
          body: Container(
            decoration: appSettings.readerTexture != null
                ? BoxDecoration(image: DecorationImage(image: AssetImage(appSettings.readerTexture!), fit: BoxFit.cover))
                : BoxDecoration(color: appSettings.readerBgColor),
            child: Stack(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => setState(() => _showBars = !_showBars),
                  child: SafeArea(
                    child: _isLoading || currentChapterData == null
                        ? Center(child: CircularProgressIndicator(color: appSettings.readerTextColor))
                        : NotificationListener < ScrollNotification > (
                            onNotification: (ScrollNotification notification) {
                              if (notification is ScrollStartNotification) {_isFingerDown = notification.dragDetails != null;}
                              else if (notification is ScrollUpdateNotification) {_isFingerDown = notification.dragDetails != null;}
                              else if (notification is OverscrollNotification) {_isFingerDown = notification.dragDetails != null;}
                              else if (notification is ScrollEndNotification) {_isFingerDown = false;}
                              return false; 
                            },
                            child: AnimatedOpacity(
                              opacity: _textOpacity,
                              duration: const Duration(milliseconds: 150),
                              curve: Curves.easeInOut,
                              child: ListView(
                                controller: _scrollController,
                                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                                padding: const EdgeInsets.all(16.0),
                                children: [
                                  if (currentVisibleChapter > 1)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 24.0, top: 8.0),
                                      child: Center(child: Text(" Pull down for Chapter ${currentVisibleChapter - 1}", style: TextStyle(color: appSettings.readerTextColor.withValues(alpha: 0.4), fontSize: 12))),
                                    ),
                                  Text(currentChapterData!['title'], style: TextStyle(fontSize: appSettings.fontSize + 6, fontWeight: FontWeight.bold, color: appSettings.readerTextColor)),
                                  const SizedBox(height: 16),
                                  ..._chapterParagraphs.map((paragraph) {
                                    if (paragraph.trim().isEmpty) return const SizedBox(height: 8); 
                                    return Padding(padding: const EdgeInsets.only(bottom: 8.0), child: Text(paragraph, style: TextStyle(fontSize: appSettings.fontSize, height: 1.6, color: appSettings.readerTextColor)));
                                  }),
                                  const SizedBox(height: 60),
                                  Divider(color: appSettings.readerTextColor.withValues(alpha: 0.2), thickness: 1),
                                  if (currentVisibleChapter < totalChapters)
                                    Padding(padding: const EdgeInsets.only(top: 24.0, bottom: 40.0), child: Center(child: Text(" Pull up for Chapter ${currentVisibleChapter + 1}", style: TextStyle(color: appSettings.readerTextColor.withValues(alpha: 0.4), fontSize: 12))))
                                  else
                                    Padding(padding: const EdgeInsets.only(top: 24.0, bottom: 40.0), child: Center(child: Text("End of Novel", style: TextStyle(color: appSettings.readerTextColor.withValues(alpha: 0.4), fontSize: 12)))),
                                ],
                              ),
                            ),
                          ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 200),
                  top: _showBars ? 0 : -120,
                  left: 0,
                  right: 0,
                  child: Container(
                    color: appSettings.readerAppBarColor, 
                    child: SafeArea(
                      bottom: false,
                      child: SizedBox(
                        height: 56,
                        child: Row(
                          children: [
                            IconButton(icon: Icon(Icons.arrow_back, color: iconColor, size: 22), onPressed: () => Navigator.pop(context)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(widget.novelTitle, style: TextStyle(color: iconColor, fontSize: 18, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis)),
                            const SizedBox(width: 8),
                            _isReDownloading
                                ? const SizedBox(width: 32, height: 32, child: Padding(padding: EdgeInsets.all(6), child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)))
                                : IconButton(icon: Icon(Icons.refresh, color: iconColor, size: 22), tooltip: "Re-download Chapter", onPressed: _reDownloadChapter),
                            const SizedBox(width: 8),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 200),
                  bottom: _showBars ? 0 : -160,
                  left: 0,
                  right: 0,
                  child: Container(
                    color: appSettings.readerAppBarColor,
                    child: SafeArea(
                      top: false,
                      child: SizedBox(
                        height: 90, 
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24.0),
                              child: Row(
                                children: [
                                  Text("Ch. $currentVisibleChapter", style: TextStyle(color: iconColor.withValues(alpha: 0.8), fontSize: 12, fontWeight: FontWeight.bold)),
                                  Expanded(
                                    child: SliderTheme(
                                      data: SliderTheme.of(context).copyWith(trackHeight: 2.0, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0), overlayShape: const RoundSliderOverlayShape(overlayRadius: 14.0)),
                                      child: Slider(
                                        activeColor: Colors.blueAccent,
                                        inactiveColor: iconColor.withValues(alpha: 0.24),
                                        min: 0.0,
                                        max: 1.0,
                                        value: _currentChapterProgress,
                                        onChangeStart: (val) => setState(() => _isScrubbing = true),
                                        onChanged: (val) => setState(() => _currentChapterProgress = val),
                                        onChangeEnd: (val) {
                                          if (_scrollController.hasClients && _scrollController.position.maxScrollExtent > 0) _scrollController.jumpTo(_scrollController.position.maxScrollExtent * val);
                                          Future.delayed(const Duration(milliseconds: 50), () { if (mounted) setState(() => _isScrubbing = false); });
                                        },
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 36, child: Text("${(_currentChapterProgress * 100).toInt()}%", textAlign: TextAlign.right, style: TextStyle(color: iconColor.withValues(alpha: 0.8), fontSize: 12, fontWeight: FontWeight.bold))),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                IconButton(icon: Icon(Icons.format_list_bulleted, color: iconColor, size: 22), tooltip: "Table of Contents", onPressed: () { setState(() => _showBars = false); _scaffoldKey.currentState?.openDrawer(); }),
                                TextButton(onLongPress: _showFontSizeDialog, onPressed: () { double next = appSettings.fontSize + 4.0; if (next > 30.0) next = 14.0; appSettings.updateFontSize(next); }, child: Text("Tt", style: TextStyle(color: iconColor, fontSize: 18, fontWeight: FontWeight.bold))),
                                IconButton(icon: Icon(Icons.palette, color: iconColor, size: 22), tooltip: "Reading Theme", onPressed: () { setState(() => _showBars = false); showReaderSettings(context); }),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class NovelDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> novel;
  const NovelDetailsScreen({super.key, required this.novel});

  @override
  State<NovelDetailsScreen> createState() => _NovelDetailsScreenState();
}

class _NovelDetailsScreenState extends State<NovelDetailsScreen> {
  List<dynamic> tocChapters = [];
  bool isLoading = true;
  String errorMessage = "";
  int currentTocPage = 1;
  bool hasNextPage = false;
  
  String novelDescription = "Fetching description..."; 
  String authorName = "Loading...";
  String totalChapters = "Unknown";
  bool isFetchingDetails = true;
  int? libraryNovelId;

  Set<String> downloadedUrls = {};
  Set<int> downloadedChapterNumbers = {};
  Set<String> downloadedTitles = {};
  Set<int> selectedIndices = {};
  int lastSelectedIndex = -1;

  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _fetchNovelDetails(widget.novel['url'] ?? '').then((_) {
      _fetchTOC();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _fetchNovelDetails(String url) async {
    // 1. Cross-reference with the local database to find downloaded chapters
    final db = await DatabaseHelper.instance.database;
    int? libId;
    if (widget.novel.containsKey('id') && widget.novel['id'] is int) {
      final check = await db.query('novels', where: 'id = ?', whereArgs: [widget.novel['id']]);
      if (check.isNotEmpty) {
        libId = widget.novel['id'] as int;
      }
    }
    if (libId == null) {
      final libraryMatches = await db.query(
        'novels',
        where: 'url = ? OR title = ?',
        whereArgs: [url, widget.novel['title'] ?? ''],
      );
      if (libraryMatches.isNotEmpty) {
        libId = libraryMatches.first['id'] as int;
      }
    }
    libraryNovelId = libId;

    if (libraryNovelId != null) {
      final downloadedChaps = await DatabaseHelper.instance.getChapterList(libraryNovelId!);
      if (mounted) {
        setState(() {
          downloadedChapterNumbers = downloadedChaps
              .map((c) => c['chapter_number'] as int? ?? 0)
              .where((n) => n > 0)
              .toSet();
          downloadedTitles = downloadedChaps
              .map((c) => (c['title'] ?? '').toString().trim().toLowerCase())
              .where((t) => t.isNotEmpty)
              .toSet();
          downloadedUrls = downloadedChaps
              .where((c) => c.containsKey('url') && c['url'] != null)
              .map((c) => c['url'].toString())
              .toSet();
        });
      }
    }

    // 2. Check catalog/saved details for description and chapter count
    final savedNovel = await DatabaseHelper.instance.getNovelByUrl(url); 
    if (savedNovel != null) {
      final savedChCount = savedNovel['chapter_count']?.toString() ?? '';
      final int parsedCount = int.tryParse(savedChCount.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

      if (savedNovel['description'] != null && 
          savedNovel['description'].toString().isNotEmpty && 
          savedNovel['description'] != "Fetching description..." &&
          savedNovel['description'] != "Failed to load details." &&
          parsedCount > 1) {
        if (mounted) {
          setState(() {
            novelDescription = savedNovel['description'];
            authorName = savedNovel['author'] ?? "Unknown";
            totalChapters = savedNovel['chapter_count']?.toString() ?? "Unknown";
            isFetchingDetails = false;
          });
        }
        return;
      }
    }

    // 3. Fetch details from Python API if not cached
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/novel_details'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"url": url}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          final int count = data['total_chapters'] as int? ?? 0;
          final String fetchedTotal = count > 1 ? count.toString() : "Unknown";
          final String fetchedAuthor = (data['author'] != null && data['author'].toString().isNotEmpty) ? data['author'].toString() : "Unknown";
          final String fetchedDesc = (data['description'] != null && data['description'].toString().isNotEmpty) ? data['description'].toString() : "Description not available.";

          if (mounted) {
            setState(() {
              novelDescription = fetchedDesc;
              authorName = fetchedAuthor;
              if (fetchedTotal != "Unknown") totalChapters = fetchedTotal;
              isFetchingDetails = false;
            });
          }

          await DatabaseHelper.instance.updateCatalogDetails(url, fetchedDesc, fetchedAuthor, fetchedTotal);
          if (count > 1 && libraryNovelId != null) {
            await DatabaseHelper.instance.updateNovelTotalChapters(libraryNovelId!, count);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          if (novelDescription == "Fetching description...") {
            novelDescription = "Failed to load details.";
          }
          isFetchingDetails = false;
        });
      }
    }
  }

  Future<void> _fetchTOC() async {
    setState(() { isLoading = true; errorMessage = ""; });

    try {
      final safeUrl = Uri.encodeComponent(widget.novel['url'] ?? '');
      final response = await http.get(Uri.parse('$baseUrl/get_toc?url=$safeUrl')).timeout(const Duration(seconds: 15));
      
      if (!mounted) return; 
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body); 
        
        if (data['status'] == 'success') {
          final int apiTotal = data['total_chapters'] as int? ?? 0;
          if (apiTotal > 1 && (totalChapters == "Unknown" || totalChapters == "0" || totalChapters == "1")) {
            totalChapters = apiTotal.toString();
            DatabaseHelper.instance.updateCatalogDetails(
              widget.novel['url'] ?? '',
              novelDescription,
              authorName,
              totalChapters,
            );
            if (libraryNovelId != null) {
              DatabaseHelper.instance.updateNovelTotalChapters(libraryNovelId!, apiTotal);
            }
          }

          setState(() {
            tocChapters = data['chapters'] ?? [];
            hasNextPage = data['has_next'] ?? false;
            selectedIndices.clear(); 
            lastSelectedIndex = -1;
            isLoading = false;
          });
        } else {
          setState(() { errorMessage = data['message'] ?? 'Failed to load chapters'; isLoading = false; });
        }
      } else {
        setState(() { errorMessage = "Server error: ${response.statusCode}"; isLoading = false; });
      }
    } catch (e) {
      if (!mounted) return; 
      setState(() { errorMessage = "Failed to connect to server."; isLoading = false; });
    }
  }

  int _getChapterNumber(Map<String, dynamic> ch, int index) {
    if (ch['chapter_number'] != null) {
      if (ch['chapter_number'] is int) return ch['chapter_number'];
      final p = int.tryParse(ch['chapter_number'].toString());
      if (p != null) return p;
    }
    final title = (ch['title'] ?? '').toString();
    final match = RegExp(r'Chapter\s+(\d+)', caseSensitive: false).firstMatch(title);
    if (match != null) {
      return int.parse(match.group(1)!);
    }
    return ((currentTocPage - 1) * 50) + index + 1;
  }

  bool _isChapterDownloaded(int index) {
    if (index < 0 || index >= tocChapters.length) return false;
    final ch = tocChapters[index];
    if (ch is! Map) return false;
    final map = Map<String, dynamic>.from(ch);
    if (map['url'] != null && downloadedUrls.contains(map['url'].toString())) {
      return true;
    }
    final int chNum = _getChapterNumber(map, index);
    if (downloadedChapterNumbers.contains(chNum)) {
      return true;
    }
    final String title = (map['title'] ?? '').toString().trim().toLowerCase();
    if (title.isNotEmpty && downloadedTitles.contains(title)) {
      return true;
    }
    return false;
  }

  void _toggleSelection(int index) {
    if (_isChapterDownloaded(index)) return;
    setState(() {
      if (selectedIndices.contains(index)) {
        selectedIndices.remove(index);
        if (lastSelectedIndex == index) lastSelectedIndex = -1;
      } else {
        selectedIndices.add(index);
        lastSelectedIndex = index;
      }
    });
  }

  void _rangeSelect(int index) {
    if (_isChapterDownloaded(index)) return;
    if (lastSelectedIndex == -1) {
      _toggleSelection(index);
      return;
    }
    setState(() {
      int start = lastSelectedIndex < index ? lastSelectedIndex : index;
      int end = lastSelectedIndex > index ? lastSelectedIndex : index;
      for (int i = start; i <= end; i++) {
        if (!_isChapterDownloaded(i)) {
          selectedIndices.add(i);
        }
      }
      lastSelectedIndex = index;
    });
  }

  void _startBatchDownload() {
    List<Map<String, dynamic>> toDownload = [];
    final sortedIndices = selectedIndices.toList()..sort();
    
    for (int idx in sortedIndices) {
      final ch = Map<String, dynamic>.from(tocChapters[idx]);
      int chapterNumber = _getChapterNumber(ch, idx);
      toDownload.add({
        'url': ch['url'],
        'title': ch['title'] ?? 'Chapter $chapterNumber',
        'explicit_chapter': chapterNumber
      });
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => DownloadDialog(novel: widget.novel, chaptersToDownload: toDownload)
    ).then((_) {
      setState(() { selectedIndices.clear(); lastSelectedIndex = -1; });
      _fetchNovelDetails(widget.novel['url'] ?? '');
    });
  }

  @override
  Widget build(BuildContext context) {
    final String coverUrl = (widget.novel['cover_url'] ?? widget.novel['image_url'] ?? '').toString();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.novel['title'] ?? '', overflow: TextOverflow.ellipsis),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Builder(builder: (context) {
                final int parsed = int.tryParse(totalChapters) ?? 0;
                final int totalPages = parsed > 0 ? ((parsed - 1) ~/ 50) + 1 : (hasNextPage ? currentTocPage + 1 : currentTocPage);
                final String pageStr = totalPages > 0 ? "Pg $currentTocPage / $totalPages" : "Pg $currentTocPage";
                return Text(pageStr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16));
              }),
            )
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                coverUrl.isEmpty
                ? const Icon(Icons.book, size: 50) 
                : CachedNetworkImage(
                    imageUrl: coverUrl.startsWith('http') 
                        ? coverUrl 
                        : (coverUrl.startsWith('//') 
                            ? 'https:$coverUrl' 
                            : 'https://novelphoenix.com$coverUrl'),
                    httpHeaders: const {
                      "Referer": "https://novelphoenix.com/",
                      "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/114.0.0.0 Safari/537.36",
                      "Accept": "image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8",
                      "Accept-Encoding": "gzip, deflate, br"
                    },
                    width: 100, 
                    height: 150, 
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: Colors.blueGrey.withValues(alpha: 0.3), 
                      child: const Center(child: CircularProgressIndicator())
                    ),
                    errorWidget: (context, url, error) => const Icon(Icons.book, size: 50),
                  ),
                const SizedBox(width: 16),
                Expanded(
                  child: SizedBox(
                    height: 150,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (authorName != "Loading..." && authorName != "Unknown")
                            Text("Author: $authorName", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: appSettings.appTextColor)),
                          if (totalChapters != "Unknown")
                            Text("Chapters: $totalChapters", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 8),
                          Text(isFetchingDetails ? "Fetching description..." : novelDescription, style: TextStyle(fontSize: 14, color: appSettings.appTextColor.withValues(alpha: 0.8))),
                        ],
                      ),
                    ),
                  )
                )
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: Builder(builder: (context) {
              final int parsed = int.tryParse(totalChapters) ?? 0;
              final int totalPages = parsed > 0 ? ((parsed - 1) ~/ 50) + 1 : (hasNextPage ? currentTocPage + 1 : currentTocPage);
              return PageView.builder(
                controller: _pageController,
                itemCount: totalPages > 0 ? totalPages : 1,
                onPageChanged: (index) {
                  if (currentTocPage != index + 1) {
                    setState(() { currentTocPage = index + 1; isLoading = true; });
                    _fetchTOC();
                  }
                },
              itemBuilder: (context, pageIndex) {
                if (pageIndex + 1 != currentTocPage || isLoading) {
                  return const Center(child: CircularProgressIndicator(color: Colors.blueAccent));
                }
                if (errorMessage.isNotEmpty) return Center(child: Text(errorMessage, style: const TextStyle(color: Colors.redAccent)));
                if (tocChapters.isEmpty) return Center(child: Text("No chapters found.", style: TextStyle(color: appSettings.appTextColor)));
                
                return ListView.builder(
                  itemCount: tocChapters.length,
                  itemBuilder: (context, index) {
                    final ch = tocChapters[index];
                    final bool isDownloaded = _isChapterDownloaded(index);
                    final bool isSelected = selectedIndices.contains(index);

                    final int chapterNumber = _getChapterNumber(Map<String, dynamic>.from(ch), index);
                    final String rawTitle = (ch['title'] ?? '').toString().trim();
                    final String cleanTitle = rawTitle
                        .replaceFirst(RegExp(r'^(Chapter|Ch\.?)\s*'  '$chapterNumber'  r'[:\s\-\.]*', caseSensitive: false), '')
                        .replaceFirst(RegExp(r'^'  '$chapterNumber'  r'[:\s\-\.]+\s*'), '')
                        .trim();
                    final String displayTitle = cleanTitle.isEmpty ? "Ch. $chapterNumber" : "Ch. $chapterNumber - $cleanTitle";

                    return ListTile(
                      title: Text(displayTitle, style: TextStyle(color: isDownloaded ? Colors.green : appSettings.appTextColor)),
                      trailing: isDownloaded
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : Checkbox(
                              activeColor: Colors.blueAccent,
                              value: isSelected,
                              onChanged: (_) => _toggleSelection(index),
                            ),
                      onTap: () {
                        if (isDownloaded) return;
                        _toggleSelection(index);
                      },
                      onLongPress: () {
                        if (isDownloaded) return;
                        _rangeSelect(index);
                      },
                    );
                  },
                );
              },
            );
            }),
          )
        ],
      ),
      floatingActionButton: selectedIndices.isNotEmpty
        ? FloatingActionButton.extended(
            backgroundColor: Colors.blueAccent,
            icon: const Icon(Icons.download, color: Colors.white),
            label: Text("Download ${selectedIndices.length}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            onPressed: _startBatchDownload,
          )
        : null,
    );
  }
}
