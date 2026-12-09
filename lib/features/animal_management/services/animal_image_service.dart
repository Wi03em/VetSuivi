import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';

class AnimalImageService {
  static const String _cloudName = 'z83lg3xm';
  static const String _uploadPreset = 'vetsuivi_animals';

  final ImagePicker _picker = ImagePicker();
  final ImageCropper _cropper = ImageCropper();

  // Sélectionner puis recadrer une photo
  Future<XFile?> _pickAndCrop(ImageSource source) async {
    final image = await _picker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 2000,
    );

    if (image == null) return null;

    // Ouvrir l'éditeur de recadrage
    final croppedImage = await _cropper.cropImage(
      sourcePath: image.path,
      maxWidth: 1200,
      maxHeight: 1200,
      compressFormat: ImageCompressFormat.jpg,
      compressQuality: 90,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Modifier la photo',
          toolbarColor: Colors.teal,
          toolbarWidgetColor: Colors.white,
          activeControlsWidgetColor: Colors.teal,
          lockAspectRatio: false,
          freeStyleCropEnabled: true,
          aspectRatioPresets: [
            CropAspectRatioPreset.original,
            CropAspectRatioPreset.square,
            CropAspectRatioPreset.ratio3x2,
            CropAspectRatioPreset.ratio4x3,
            CropAspectRatioPreset.ratio16x9,
          ],
        ),
        IOSUiSettings(
          title: 'Modifier la photo',
          aspectRatioLockEnabled: false,
          resetAspectRatioEnabled: true,
          aspectRatioPresets: [
            CropAspectRatioPreset.original,
            CropAspectRatioPreset.square,
            CropAspectRatioPreset.ratio3x2,
            CropAspectRatioPreset.ratio4x3,
            CropAspectRatioPreset.ratio16x9,
          ],
        ),
      ],
    );

    // L'utilisateur a annulé le recadrage
    if (croppedImage == null) return null;

    return XFile(croppedImage.path);
  }

  // Prendre une photo avec la caméra
  Future<XFile?> pickFromCamera() async {
    return _pickAndCrop(ImageSource.camera);
  }

  // Choisir une photo depuis la galerie
  Future<XFile?> pickFromGallery() async {
    return _pickAndCrop(ImageSource.gallery);
  }

  // Envoyer la photo recadrée vers Cloudinary
  Future<String> uploadImage(XFile image) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] = _uploadPreset;

    request.files.add(await http.MultipartFile.fromPath('file', image.path));

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 60),
    );

    final response = await http.Response.fromStream(streamedResponse);

    final Map<String, dynamic> responseData =
        jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode == 200) {
      final imageUrl = responseData['secure_url'] as String?;

      if (imageUrl == null || imageUrl.isEmpty) {
        throw Exception('Cloudinary n’a pas retourné URL de l’image.');
      }

      return imageUrl;
    }

    final error = responseData['error'] as Map<String, dynamic>?;

    throw Exception(
      error?['message'] ?? 'Échec de l’envoi de la photo vers Cloudinary.',
    );
  }
}
