import 'package:firebase_database/firebase_database.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/media_item.dart';

class DatabaseService {
  // 1. Reference for the Map-API Realtime Database
  // Use the default Firebase app instance here because it is already initialized
  // by Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform).
  static DatabaseReference mapApiDb([String? path]) {
    final instance = FirebaseDatabase.instance;
    return path != null ? instance.ref(path) : instance.ref();
  }

  Future<String> uploadMediaFile(File file, String pathInStorage) async {
    // 1. Create a reference to the storage location
    final storageRef = FirebaseStorage.instance.ref().child(pathInStorage);

    // 2. Upload the file
    final uploadTask = await storageRef.putFile(file);

    // 3. Get and return the public download URL
    final downloadUrl = await uploadTask.ref.getDownloadURL();
    return downloadUrl;
  }

  Future<MediaItem> addMediaToHazard({
    required String hazardId,
    required File mediaFile,
    File? thumbnailFile, // Optional separate thumbnail for videos
    required String type, // 'photo' or 'video'
    required String caption,
    String category = '',
    int? capturedAt,
    int durationSec = 0,
  }) async {
    final timestamp = capturedAt ?? DateTime.now().millisecondsSinceEpoch;
    final mediaReference = FirebaseDatabase.instance
        .ref('hazards/$hazardId/media')
        .push();
    final mediaId = mediaReference.key;
    if (mediaId == null) {
      throw StateError('Could not create a media record identifier.');
    }

    // 1. Upload main media file to Firebase Storage
    String mediaUrl = await uploadMediaFile(
      mediaFile,
      'hazards/$hazardId/$mediaId.${type == 'video' ? 'mp4' : 'jpg'}',
    );

    // 2. Upload thumbnail if available (otherwise reuse mediaUrl for photos)
    String thumbnailUrl = mediaUrl;
    if (thumbnailFile != null) {
      thumbnailUrl = await uploadMediaFile(
        thumbnailFile,
        'hazards/$hazardId/${mediaId}_thumb.jpg',
      );
    }

    // 3. Save the record in Realtime Database under hazards/{hazardId}/media/{mediaId}
    await mediaReference.set({
      'caption': caption,
      'category': category,
      'captured_at': timestamp,
      'duration_sec': durationSec,
      'thumbnail_url': thumbnailUrl,
      'type': type, // "photo" or "video"
      'url': mediaUrl,
    });
    return MediaItem(
      id: mediaId,
      hazardId: hazardId,
      type: type,
      category: category,
      url: mediaUrl,
      thumbnailUrl: thumbnailUrl,
      durationSec: durationSec,
      caption: caption,
      capturedAt: timestamp,
      severity: '',
      locationName: '',
    );
  }
}
