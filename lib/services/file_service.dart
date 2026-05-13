import 'dart:io';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:image_picker/image_picker.dart';

/// 文件选择服务：拍照和选择文件
class FileService {
  final ImagePicker _imagePicker = ImagePicker();

  /// 拍照获取课表图片
  Future<File?> takePhoto() async {
    final xFile = await _imagePicker.pickImage(
      source: ImageSource.camera,
      maxWidth: 2000,
      maxHeight: 2000,
      imageQuality: 90,
    );
    if (xFile == null) return null;
    return File(xFile.path);
  }

  /// 从相册选择图片
  Future<File?> pickImage() async {
    final xFile = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2000,
      maxHeight: 2000,
      imageQuality: 90,
    );
    if (xFile == null) return null;
    return File(xFile.path);
  }

  /// 选择文件（Excel / PDF / 图片）
  Future<File?> pickFile() async {
    final result = await fp.FilePicker.platform.pickFiles(
      type: fp.FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'xlsx', 'xls', 'pdf'],
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) return null;
    final path = result.files.single.path;
    if (path == null) return null;
    return File(path);
  }

  /// 根据文件扩展名判断类型
  static SupportedFileType getFileType(File file) {
    final ext = file.path.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg':
      case 'png':
        return SupportedFileType.image;
      case 'xlsx':
      case 'xls':
        return SupportedFileType.excel;
      case 'pdf':
        return SupportedFileType.pdf;
      default:
        return SupportedFileType.unknown;
    }
  }
}

enum SupportedFileType { image, excel, pdf, unknown }
