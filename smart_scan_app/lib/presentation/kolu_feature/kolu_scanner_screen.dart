import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_scan_app/core/theme/kolu_theme.dart';
import 'package:smart_scan_app/features/kolu/services/kolu_vision_service.dart';
import 'package:smart_scan_app/presentation/kolu_feature/kolu_result_screen.dart';

class KoluScannerScreen extends StatefulWidget {
  final String currentLang;
  const KoluScannerScreen({super.key, this.currentLang = 'ta'});

  @override
  State<KoluScannerScreen> createState() => _KoluScannerScreenState();
}

class _KoluScannerScreenState extends State<KoluScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  final KoluVisionService _visionService = KoluVisionService();
  bool _isProcessing = false;

  Future<void> _captureImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      setState(() => _isProcessing = true);

      final imageFile = File(pickedFile.path);
      final result = await _visionService.identifyCharacter(imageFile);

      if (!mounted) return;
      setState(() => _isProcessing = false);

      if (result.success && result.character != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => KoluResultScreen(
              character: result.character!,
              capturedImageFile: imageFile,
              currentLang: widget.currentLang,
            ),
          ),
        );
      } else {
        _showErrorDialog(result.errorMessage);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      _showErrorDialog(
        widget.currentLang == 'ta'
            ? 'கேமரா அணுகல் அல்லது படத்தைச் செயலாக்குவதில் பிழை ஏற்பட்டது. மீண்டும் முயற்சிக்கவும்.'
            : 'Unable to access camera or process image. Please try again.',
      );
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: KoluTheme.terracotta),
            const SizedBox(width: 8),
            Text(
              widget.currentLang == 'ta' ? 'அடையாளம் தெரியவில்லை' : 'Unclear Identification',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(fontSize: 14),
        ),
        actions: [
          ElevatedButton(
            style: KoluTheme.primaryButtonStyle,
            onPressed: () => Navigator.pop(ctx),
            child: Text(widget.currentLang == 'ta' ? 'மீண்டும் ஸ்கேன் செய்' : 'Scan Again'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTamil = widget.currentLang == 'ta';

    return Scaffold(
      backgroundColor: KoluTheme.indigoDeep,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isTamil ? 'கொலு ஸ்கேனர்' : 'Kolu Scanner',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Stack(
        children: [
          // ── SCANNING INTERFACE & INSTRUCTIONS ─────────────────────────────
          Column(
            children: [
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  isTamil ? 'கொலு பொம்மையை ஸ்கேன் செய்' : 'Scan a Kolu character',
                  style: KoluTheme.titleStyle(fontSize: 22, color: KoluTheme.goldLight),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  isTamil
                      ? 'பிரேமிற்குள் கொலு பொம்மையை வைத்து புகைப்படம் எடுக்கவும்.'
                      : 'Place the Kolu doll inside the frame and capture the image.',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ),

              const Spacer(),

              // ── SCANNING FRAME TARGET ─────────────────────────────────────
              Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: KoluTheme.goldAccent, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: KoluTheme.goldAccent.withOpacity(0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    const Center(
                      child: Icon(
                        Icons.camera_enhance_outlined,
                        size: 70,
                        color: Colors.white30,
                      ),
                    ),
                    // Frame Corner Decorative accents
                    _buildCorner(Alignment.topLeft),
                    _buildCorner(Alignment.topRight),
                    _buildCorner(Alignment.bottomLeft),
                    _buildCorner(Alignment.bottomRight),
                  ],
                ),
              ),

              const Spacer(),

              // ── BOTTOM ACTION BUTTONS ────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: Color(0xFF14142B),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // GALLERY BUTTON
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          iconSize: 32,
                          icon: const Icon(Icons.photo_library, color: KoluTheme.goldAccent),
                          onPressed: _isProcessing ? null : () => _captureImage(ImageSource.gallery),
                        ),
                        Text(
                          isTamil ? 'கேலரி' : 'Gallery',
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),

                    // CAPTURE CAMERA BUTTON
                    GestureDetector(
                      onTap: _isProcessing ? null : () => _captureImage(ImageSource.camera),
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: KoluTheme.goldGradient,
                          boxShadow: [
                            BoxShadow(
                              color: KoluTheme.goldAccent.withOpacity(0.5),
                              blurRadius: 15,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.camera_alt, size: 36, color: KoluTheme.maroonDark),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // ── LOADING OVERLAY ──────────────────────────────────────────────
          if (_isProcessing)
            Container(
              color: Colors.black87,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: KoluTheme.goldAccent),
                    const SizedBox(height: 24),
                    Text(
                      isTamil ? 'AI கதாபாத்திரத்தை அடையாளம் காண்கிறது...' : 'AI is identifying the character...',
                      style: KoluTheme.titleStyle(fontSize: 18, color: KoluTheme.goldLight),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isTamil ? 'தயவுசெய்து காத்திருக்கவும்' : 'Please wait a moment',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCorner(Alignment alignment) {
    return Align(
      alignment: alignment,
      child: Container(
        width: 20,
        height: 20,
        decoration: const BoxDecoration(
          color: KoluTheme.goldAccent,
        ),
      ),
    );
  }
}
