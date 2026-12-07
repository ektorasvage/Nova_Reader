import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future < Database > get database async {
    if (_database != null) return _database!;
    _database = await _initDB('novels.db');
    return _database!;
  }

  Future < Database > _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 7, onCreate: _onCreate, onUpgrade: _onUpgrade);
  }

  Future < void > _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE novels (
        id INTEGER PRIMARY KEY AUTOINCREMENT, 
        title TEXT, 
        image_url TEXT, 
        url TEXT, 
        description TEXT, 
        author TEXT, 
        last_updated INTEGER DEFAULT 0,
        total_chapters INTEGER DEFAULT 0
      )
    ''');
    
    await db.execute('''
      CREATE TABLE chapters (
        id INTEGER PRIMARY KEY AUTOINCREMENT, 
        novel_id INTEGER, 
        chapter_number INTEGER, 
        title TEXT, 
        content TEXT, 
        FOREIGN KEY (novel_id) REFERENCES novels (id) ON DELETE CASCADE
      )
    ''');
    
    await db.execute('''
      CREATE TABLE offline_catalog (
        id INTEGER PRIMARY KEY AUTOINCREMENT, 
        title TEXT, 
        url TEXT, 
        cover_url TEXT, 
        description TEXT,
        author TEXT,
        chapter_count TEXT DEFAULT 'Unknown',
        status TEXT DEFAULT 'Ongoing',
        UNIQUE(url)
      )
    ''');
  }

  Future < void > _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute("ALTER TABLE novels ADD COLUMN image_url TEXT;");
    }
    if (oldVersion < 3) {
      await db.execute('''CREATE TABLE offline_catalog (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, url TEXT, cover_url TEXT, UNIQUE(url))''');
    }
    if (oldVersion < 4) {
      await db.execute("DROP TABLE IF EXISTS offline_catalog;");
      await db.execute('''
        CREATE TABLE offline_catalog (
          id INTEGER PRIMARY KEY AUTOINCREMENT, 
          title TEXT, 
          url TEXT, 
          cover_url TEXT, 
          chapter_count TEXT DEFAULT 'Unknown',
          status TEXT DEFAULT 'Ongoing',
          UNIQUE(url)
        )
      ''');
    }
    if (oldVersion < 5) {
      await db.execute("ALTER TABLE novels ADD COLUMN last_updated INTEGER DEFAULT 0;");
      await db.execute("ALTER TABLE novels ADD COLUMN url TEXT;");
      await db.execute("UPDATE novels SET url = (SELECT url FROM offline_catalog WHERE offline_catalog.title = novels.title) WHERE url IS NULL;");
    }
    if (oldVersion < 6) {
      await db.execute("ALTER TABLE novels ADD COLUMN description TEXT;");
      await db.execute("ALTER TABLE novels ADD COLUMN author TEXT;");
      await db.execute("ALTER TABLE offline_catalog ADD COLUMN description TEXT;");
      await db.execute("ALTER TABLE offline_catalog ADD COLUMN author TEXT;");
    }
    if (oldVersion < 7) {
      await db.execute("ALTER TABLE novels ADD COLUMN total_chapters INTEGER DEFAULT 0;");
    }
  }

  Future < int > insertNovel(String title, String imageUrl, String url, {int totalChapters = 0}) async {
    final db = await instance.database;
    final result = await db.query('novels', where: 'title = ?', whereArgs: [title]);
    if (result.isNotEmpty) {
      final updates = <String, dynamic>{'url': url};
      if (totalChapters > 0) updates['total_chapters'] = totalChapters;
      await db.update('novels', updates, where: 'id = ?', whereArgs: [result.first['id']]);
      return result.first['id'] as int;
    }
    return await db.insert('novels', {
      'title': title, 
      'image_url': imageUrl, 
      'url': url,
      'last_updated': DateTime.now().millisecondsSinceEpoch,
      'total_chapters': totalChapters,
    });
  }

  Future < void > autoLinkImportedNovels() async {
    final db = await instance.database;
    await db.rawUpdate("UPDATE novels SET url = (SELECT url FROM offline_catalog WHERE offline_catalog.title = novels.title) WHERE url IS NULL OR url = ''");
  }
  
  Future < void > updateNovelUrl(int id, String url) async {
    final db = await instance.database;
    await db.update('novels', {'url': url}, where: 'id = ?', whereArgs: [id]);
  }

Future<void> insertChapter(
  int novelId,
  int chapterNumber,
  String title,
  String content,
) async {
  final db = await database;

  // 1. Try to overwrite an existing chapter for this novel
  final int updatedRows = await db.update(
    'chapters',
    {
      'title': title,
      'content': content,
    },
    where: 'novel_id = ? AND chapter_number = ?',
    whereArgs: [novelId, chapterNumber],
  );

  // 2. If it didn't exist yet, insert it as a new row
  if (updatedRows == 0) {
    await db.insert(
      'chapters',
      {
        'novel_id': novelId,
        'chapter_number': chapterNumber,
        'title': title,
        'content': content,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}

  Future < List < Map < String, dynamic > > > getNovels() async {
    final db = await instance.database;
    return await db.query('novels');
  }

  Future < Map < String, dynamic > ? > getChapter(int novelId, int chapterNumber) async {
    final db = await instance.database;
    final result = await db.query('chapters', where: 'novel_id = ? AND chapter_number = ?', whereArgs: [novelId, chapterNumber]);
    return result.isNotEmpty ? result.first : null;
  }

  Future < List < Map < String, dynamic > > > getChapterList(int novelId) async {
    final db = await instance.database;
    return await db.query('chapters', columns: ['chapter_number', 'title'], where: 'novel_id = ?', whereArgs: [novelId], orderBy: 'chapter_number ASC');
  }

  Future < int > getTotalChapters(int novelId) async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) FROM chapters WHERE novel_id = ?', [novelId]);
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future < void > deleteNovel(int novelId) async {
    final db = await instance.database;
    await db.delete('chapters', where: 'novel_id = ?', whereArgs: [novelId]);
    await db.delete('novels', where: 'id = ?', whereArgs: [novelId]);
  }
  Future < Map < String, dynamic > ? > getNovelByUrl(String url) async {
    final db = await instance.database;
    
    // 1. Check the Explore catalog first
    final catalogResult = await db.query('offline_catalog', where: 'url = ?', whereArgs: [url]);
    if (catalogResult.isNotEmpty) {
      return catalogResult.first;
    }
    
    // 2. Fallback to checking your saved library
    final novelsResult = await db.query('novels', where: 'url = ?', whereArgs: [url]);
    if (novelsResult.isNotEmpty) {
      return novelsResult.first;
    }
    
    return null;
  }
  Future < int > updateCatalogDetails(String url, String description, String author, String totalChapters) async {
    final db = await instance.database;
    return await db.update(
      'offline_catalog',
      {
        'description': description,
        'author': author,
        'chapter_count': totalChapters,
      },
      where: 'url = ?',
      whereArgs: [url],
    );
  }

  Future < void > batchInsertCatalog(List < dynamic > catalogList) async {
    final db = await instance.database;
    await db.delete('offline_catalog');
    
    Batch batch = db.batch();
    for (var novel in catalogList) {
      batch.insert('offline_catalog', {
        'title': novel['title'],
        'url': novel['url'],
        'cover_url': novel['cover_url'],
        'description': novel['description'],
        'author': novel['author'],           
        'chapter_count': novel['chapter_count'] ?? 'Unknown', 
        'status': novel['status'] ?? 'Ongoing',
      }); 
    }
    await batch.commit(noResult: true);
  }

  Future < List < Map < String, dynamic > > > getOfflineCatalog({required int page, required String search}) async {
    final db = await instance.database;
    int limit = 20; 
    int offset = (page - 1) * limit;

    if (search.isNotEmpty) {
      return await db.query('offline_catalog', where: 'title LIKE ?', whereArgs: ['%$search%'], limit: limit, offset: offset);
    } else {
      return await db.query('offline_catalog', limit: limit, offset: offset);
    }
  }

  Future<void> updateNovelTotalChapters(int novelId, int totalChapters) async {
    final db = await instance.database;
    await db.update('novels', {'total_chapters': totalChapters}, where: 'id = ?', whereArgs: [novelId]);
  }

  Future < int > getCatalogCount({String search = ""}) async {
    final db = await instance.database;
    if (search.isNotEmpty) {
      final result = await db.rawQuery('SELECT COUNT(*) FROM offline_catalog WHERE title LIKE ?', ['%$search%']);
      return Sqflite.firstIntValue(result) ?? 0;
    }
    final result = await db.rawQuery('SELECT COUNT(*) FROM offline_catalog');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}