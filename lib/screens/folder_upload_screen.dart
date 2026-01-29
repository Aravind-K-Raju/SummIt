import 'package:flutter/material.dart';
import '../models/folder_model.dart';
import '../theme.dart';
import '../widgets/gradient_scaffold.dart';
import '../widgets/file_uploader.dart';

class FolderUploadScreen extends StatelessWidget {
  final FolderModel folder;

  const FolderUploadScreen({super.key, required this.folder});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Text(folder.name),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        titleTextStyle: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      body: FileUploader(folder: folder),
    );
  }
}
