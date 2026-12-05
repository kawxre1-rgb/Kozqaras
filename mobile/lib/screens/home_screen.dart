import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../l10n.dart';
import '../models/ai_result.dart';
import '../services/api_service.dart';
import '../widgets/feature_card.dart';
import '../widgets/sos_sheet.dart';
import 'camera_screen.dart';
import 'result_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();
  final ApiService _api = ApiService();
  bool _loading = false;

  Future<void> _runMode(AppMode mode) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: Text(L.t('camera')),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: Text(L.t('gallery')),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (source == null || !mounted) return;

    // Камера: тірі камера экраны ашылады, нәтиже бірден дауыстап айтылады
    if (source == ImageSource.camera) {
      await Navigator.push(context, MaterialPageRoute(
        builder: (_) => CameraScreen(initialMode: mode.key),
      ));
      return;
    }

    final XFile? picked = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1800,
    );
    if (picked == null || !mounted) return;

    String target = '';
    if (mode.key == 'find_object') {
      final t = await _askTarget();
      if (t == null || t.trim().isEmpty) return;
      target = t.trim();
    }

    setState(() => _loading = true);
    try {
      final AiResult result = await _api.analyze(File(picked.path), mode.key, mode.endpoint, target: target);
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(
        builder: (_) => ResultScreen(result: result),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${L.t('serverError')}\n$e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<String?> _askTarget() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(L.t('whatFind')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: L.t('findHint')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
              child: Text(L.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text),
              child: Text(L.t('search'))),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final contrast = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Közqaras',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE5243B),
                foregroundColor: Colors.white,
              ),
              onPressed: () => showSos(context),
              child: Text(L.t('sos'), style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
          IconButton(
            tooltip: L.t('settings'),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SettingsScreen())),
            icon: const Icon(Icons.settings),
          ),
          IconButton(
            tooltip: L.t('info'),
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'Közqaras',
              applicationVersion: '0.3.4',
              applicationIcon: Image.asset('assets/icon.png', width: 56),
              children: [
                Text(L.t('about')),
              ],
            ),
            icon: const Icon(Icons.info_outline),
          )
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Közqaras логотипі
            Semantics(
              label: 'Közqaras',
              image: true,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                child: Image.asset('assets/logo.png', height: 130, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: contrast
                    ? null
                    : const LinearGradient(
                        colors: [Color(0xFF123F82), Color(0xFF2878D0)],
                      ),
                color: contrast ? const Color(0xFFFFD400) : null,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.visibility_outlined, color: contrast ? Colors.black : Colors.white, size: 38),
                  const SizedBox(height: 16),
                  Text(L.t('heroTitle'),
                    style: TextStyle(color: contrast ? Colors.black : Colors.white, fontSize: 27,
                      height: 1.2, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 9),
                  Text(L.t('heroSub'),
                    style: TextStyle(color: contrast ? Colors.black87 : Colors.white70, fontSize: 15)),
                  const SizedBox(height: 16),
                  // Бірден тірі камераны ашу
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: contrast ? Colors.black : Colors.white,
                      foregroundColor: contrast ? const Color(0xFFFFD400) : const Color(0xFF123F82),
                      minimumSize: const Size.fromHeight(56),
                    ),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => const CameraScreen())),
                    icon: const Icon(Icons.camera_alt),
                    label: Text(L.t('camera'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(L.t('whatToDo'),
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Builder(builder: (context) {
              // Қаріп үлкейгенде карточкалар биіктейді
              final scale = MediaQuery.textScalerOf(context).scale(1);
              return GridView.count(
                crossAxisCount: scale > 1.4 ? 1 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: scale > 1.4 ? 2.6 / scale * 1.4 : 1.08 / scale,
                children: AppMode.all.map((m) => FeatureCard(
                  icon: m.icon, title: m.title, subtitle: m.subtitle,
                  onTap: () => _runMode(m),
                )).toList(),
              );
            }),
            if (_loading) ...[
              const SizedBox(height: 24),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 8),
              Center(child: Text(L.t('processing'))),
            ],
            const SizedBox(height: 20),
            Text(
              L.t('disclaimer'),
              style: TextStyle(fontSize: 13, color: contrast ? Colors.white70 : const Color(0xFF65748A), height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
