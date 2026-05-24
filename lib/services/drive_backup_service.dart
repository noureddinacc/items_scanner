import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../models/item.dart';

class DriveBackupService extends ChangeNotifier {
  static const _backupFileName = 'items_scanner_backup.json';
  static const _backupMimeType = 'application/json';

  final _googleSignIn = GoogleSignIn(
    scopes: [drive.DriveApi.driveAppdataScope],
  );

  GoogleSignInAccount? _currentUser;
  bool _isLoading = false;
  String? _lastError;
  DateTime? _lastBackupTime;
  double _uploadProgress = 0.0;

  GoogleSignInAccount? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;
  DateTime? get lastBackupTime => _lastBackupTime;
  double get uploadProgress => _uploadProgress;
  bool get isSignedIn => _currentUser != null;

  DriveBackupService() {
    _googleSignIn.onCurrentUserChanged.listen((account) {
      _currentUser = account;
      notifyListeners();
      if (account != null) _fetchLastBackupTime();
    });
    _googleSignIn.signInSilently();
  }

  Future<bool> signIn() async {
    try {
      _setLoading(true);
      _currentUser = await _googleSignIn.signIn();
      if (_currentUser != null) await _fetchLastBackupTime();
      return _currentUser != null;
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    _currentUser = null;
    _lastBackupTime = null;
    notifyListeners();
  }

  Future<drive.DriveApi?> _getDriveApi() async {
    final client = await _googleSignIn.authenticatedClient();
    if (client == null) return null;
    return drive.DriveApi(client);
  }

  Future<void> _fetchLastBackupTime() async {
    try {
      final api = await _getDriveApi();
      if (api == null) return;

      final fileList = await api.files.list(
        spaces: 'appDataFolder',
        q: "name = '$_backupFileName'",
        $fields: 'files(id,modifiedTime)',
        orderBy: 'modifiedTime desc',
        pageSize: 1,
      );

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        _lastBackupTime = fileList.files!.first.modifiedTime;
        notifyListeners();
      }
    } catch (_) {
      // Silently fail — not critical
    }
  }

  /// Backup all Hive items to Google Drive appDataFolder
  Future<bool> backup() async {
    try {
      _setLoading(true);
      _lastError = null;

      final api = await _getDriveApi();
      if (api == null) {
        _lastError = 'Not signed in';
        return false;
      }

      final itemsBox = Hive.box<BarcodeItem>('items');
      final items = itemsBox.values.toList();
      
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/temp_backup.json');
      final sink = tempFile.openWrite();
      sink.write('[');
      
      for (int i = 0; i < items.length; i++) {
        final item = items[i];
        String? base64Image;
        if (item.imagePath != null) {
          final file = File(item.imagePath!);
          if (await file.exists()) {
            final bytes = await file.readAsBytes();
            base64Image = base64Encode(bytes);
          }
        }

        final map = {
          'barcode': item.barcode,
          'name': item.name,
          'price': item.price,
          'description': item.description,
          'dateAdded': item.dateAdded.toIso8601String(),
          'imagePath': item.imagePath != null ? path.basename(item.imagePath!) : null,
          'imageData': base64Image,
          'quantity': item.quantity,
          'category': item.category,
        };

        if (i > 0) sink.write(',');
        sink.write(jsonEncode(map));
        
        _uploadProgress = items.isEmpty ? 0 : (i / items.length) * 0.5;
        notifyListeners();
      }
      sink.write(']');
      await sink.close();

      final totalBytes = await tempFile.length();
      int uploadedBytes = 0;
      
      final stream = tempFile.openRead().map((chunk) {
        uploadedBytes += chunk.length;
        _uploadProgress = 0.5 + (uploadedBytes / totalBytes) * 0.5;
        notifyListeners();
        return chunk;
      });

      // Check if a backup already exists to update it in-place
      final existing = await api.files.list(
        spaces: 'appDataFolder',
        q: "name = '$_backupFileName'",
        $fields: 'files(id)',
        pageSize: 1,
      );

      if (existing.files != null && existing.files!.isNotEmpty) {
        // Update existing file
        final fileId = existing.files!.first.id!;
        final media = drive.Media(stream, totalBytes, contentType: _backupMimeType);
        await api.files.update(drive.File(), fileId, uploadMedia: media);
      } else {
        // Create new file in appDataFolder
        final file = drive.File()
          ..name = _backupFileName
          ..parents = ['appDataFolder'];
        final media = drive.Media(stream, totalBytes, contentType: _backupMimeType);
        await api.files.create(file, uploadMedia: media);
      }
      
      if (await tempFile.exists()) await tempFile.delete();

      _lastBackupTime = DateTime.now();
      notifyListeners();
      return true;
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Restore items from Google Drive backup into Hive
  Future<int> restore() async {
    try {
      _setLoading(true);
      _lastError = null;

      final api = await _getDriveApi();
      if (api == null) {
        _lastError = 'Not signed in';
        return -1;
      }

      final fileList = await api.files.list(
        spaces: 'appDataFolder',
        q: "name = '$_backupFileName'",
        $fields: 'files(id)',
        orderBy: 'modifiedTime desc',
        pageSize: 1,
      );

      if (fileList.files == null || fileList.files!.isEmpty) {
        _lastError = 'No backup found';
        return -1;
      }

      final fileId = fileList.files!.first.id!;
      final media = await api.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/temp_restore.json');
      final sink = tempFile.openWrite();
      
      int downloadedBytes = 0;
      await for (final chunk in media.stream) {
        sink.add(chunk);
        downloadedBytes += chunk.length;
        _uploadProgress = 0.5; // Downloading phase indicator
        notifyListeners();
      }
      await sink.close();

      final jsonString = await tempFile.readAsString();
      final List<dynamic> data = jsonDecode(jsonString);
      
      if (await tempFile.exists()) await tempFile.delete();

      final itemsBox = Hive.box<BarcodeItem>('items');
      final directory = await getApplicationDocumentsDirectory();
      
      int count = 0;
      for (var itemData in data) {
        String? savedPath;
        if (itemData['imageData'] != null && itemData['imagePath'] != null) {
          final fileName = itemData['imagePath'];
          final imageBytes = base64Decode(itemData['imageData']);
          final imageFile = File('${directory.path}/$fileName');
          await imageFile.writeAsBytes(imageBytes);
          savedPath = imageFile.path;
        }

        final item = BarcodeItem(
          barcode: itemData['barcode'],
          name: itemData['name'],
          price: (itemData['price'] as num).toDouble(),
          description: itemData['description'],
          imagePath: savedPath,
          quantity: itemData['quantity'] ?? 0,
          category: itemData['category'],
          dateAdded: itemData['dateAdded'] != null
              ? DateTime.parse(itemData['dateAdded'])
              : DateTime.now(),
        );
        await itemsBox.put(item.barcode, item);
        count++;
      }

      notifyListeners();
      return count;
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
      return -1;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    if (!value) _uploadProgress = 0.0;
    notifyListeners();
  }
}
