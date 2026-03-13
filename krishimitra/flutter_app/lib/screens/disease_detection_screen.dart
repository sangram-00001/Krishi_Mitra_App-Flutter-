import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/disease_service.dart';
import '../utils/app_theme.dart';

class DiseaseDetectionScreen extends StatefulWidget {
  const DiseaseDetectionScreen({super.key});

  @override
  State<DiseaseDetectionScreen> createState() =>
      _DiseaseDetectionScreenState();
}

class _DiseaseDetectionScreenState extends State<DiseaseDetectionScreen> {
  File? _selectedImage;
  bool _isDetecting = false;
  Map<String, dynamic>? _result;
  final _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 80);
      if (picked != null) {
        setState(() {
          _selectedImage = File(picked.path);
          _result = null;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e')),
      );
    }
  }

  Future<void> _detect() async {
    if (_selectedImage == null) return;
    setState(() => _isDetecting = true);

    final token = context.read<AuthService>().token ?? '';
    final ds = DiseaseService(token: token);
    final res = await ds.detectDisease(_selectedImage!);

    setState(() {
      _isDetecting = false;
      if (res['success']) _result = res['data'];
    });

    if (!res['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message']), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(title: const Text('Leaf Disease Detection')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoBanner(),
            const SizedBox(height: 20),
            _buildImageSection(),
            const SizedBox(height: 20),
            _buildPickButtons(),
            const SizedBox(height: 20),
            if (_selectedImage != null) _buildDetectButton(),
            if (_result != null) ...[
              const SizedBox(height: 24),
              _buildResultSection(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.3)),
      ),
      child: const Row(
        children: [
          Text('🍃', style: TextStyle(fontSize: 22)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Take a clear photo of the affected leaf or upload from gallery for accurate disease detection.',
              style: TextStyle(fontSize: 13, color: AppTheme.darkGreen),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageSection() {
    return Container(
      width: double.infinity,
      height: 240,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.primaryGreen.withOpacity(0.3),
          width: 2,
          style: _selectedImage == null ? BorderStyle.solid : BorderStyle.none,
        ),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: _selectedImage == null
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.image_outlined,
                    size: 60, color: AppTheme.primaryGreen.withOpacity(0.4)),
                const SizedBox(height: 12),
                const Text('No image selected',
                    style: TextStyle(
                        color: AppTheme.textLight, fontSize: 14)),
                const Text('Take a photo or choose from gallery',
                    style: TextStyle(
                        color: AppTheme.textLight, fontSize: 12)),
              ],
            )
          : ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.file(_selectedImage!,
                  fit: BoxFit.cover, width: double.infinity),
            ),
    );
  }

  Widget _buildPickButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _pickImage(ImageSource.camera),
            icon: const Icon(Icons.camera_alt, color: AppTheme.primaryGreen),
            label: const Text('Camera',
                style: TextStyle(color: AppTheme.primaryGreen)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: AppTheme.primaryGreen),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _pickImage(ImageSource.gallery),
            icon: const Icon(Icons.photo_library,
                color: AppTheme.primaryGreen),
            label: const Text('Gallery',
                style: TextStyle(color: AppTheme.primaryGreen)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: AppTheme.primaryGreen),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetectButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isDetecting ? null : _detect,
        child: _isDetecting
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2)),
                  SizedBox(width: 10),
                  Text('Analyzing...', style: TextStyle(fontSize: 16)),
                ],
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.biotech),
                  SizedBox(width: 8),
                  Text('Detect Disease', style: TextStyle(fontSize: 18)),
                ],
              ),
      ),
    );
  }

  Widget _buildResultSection() {
    final disease = _result!['disease'] ?? 'Unknown';
    final confidence = _result!['confidence'] ?? 0.0;
    final treatment = _result!['treatment'] ?? 'No treatment info available';
    final prevention = _result!['prevention'] ?? 'No prevention info available';
    final pesticides = _result!['pesticides'] as List? ?? [];
    final isHealthy = disease.toString().toLowerCase().contains('healthy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isHealthy
                ? const Color(0xFF1B5E20)
                : const Color(0xFFB71C1C),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Text(isHealthy ? '✅' : '⚠️',
                  style: const TextStyle(fontSize: 36)),
              const SizedBox(height: 8),
              Text(
                disease.toString(),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Confidence: ${(confidence * 100).toStringAsFixed(1)}%',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
        if (!isHealthy) ...[
          const SizedBox(height: 16),
          _infoCard('💊 Treatment', treatment.toString(),
              const Color(0xFF1565C0), const Color(0xFFE3F2FD)),
          const SizedBox(height: 12),
          _infoCard('🛡️ Prevention', prevention.toString(),
              AppTheme.primaryGreen, const Color(0xFFE8F5E9)),
          if (pesticides.isNotEmpty) ...[
            const SizedBox(height: 12),
            _pesticidesCard(pesticides),
          ],
        ],
      ],
    );
  }

  Widget _infoCard(
      String title, String content, Color titleColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: titleColor)),
          const SizedBox(height: 8),
          Text(content,
              style: const TextStyle(
                  fontSize: 13, color: AppTheme.textMedium, height: 1.5)),
        ],
      ),
    );
  }

  Widget _pesticidesCard(List pesticides) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🧪 Recommended Pesticides',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppTheme.accentOrange)),
          const SizedBox(height: 8),
          ...pesticides.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    const Icon(Icons.circle, size: 6, color: AppTheme.accentOrange),
                    const SizedBox(width: 8),
                    Text(p.toString(),
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.textMedium)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
