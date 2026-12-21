import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/beach_validator.dart';
import '../models/beach.dart';
import '../providers/beach_provider.dart';

/// Layar form untuk menambah pantai favorit baru atau mengubah data pantai.
class BeachFormScreen extends StatefulWidget {
  const BeachFormScreen({
    super.key,
    this.beach,
  });

  /// Jika null berarti mode tambah; jika terisi berarti mode ubah.
  final Beach? beach;

  @override
  State<BeachFormScreen> createState() => _BeachFormScreenState();
}

class _BeachFormScreenState extends State<BeachFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;
  bool _isSaving = false;

  bool get _isEditMode => widget.beach != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.beach?.name ?? '');
    _latitudeController = TextEditingController(
      text: widget.beach?.latitude.toString() ?? '',
    );
    _longitudeController = TextEditingController(
      text: widget.beach?.longitude.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  Future<void> _saveForm() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final String name = _nameController.text.trim();
    final double latitude = parseCoordinate(_latitudeController.text)!;
    final double longitude = parseCoordinate(_longitudeController.text)!;

    final BeachProvider provider = context.read<BeachProvider>();
    final Beach savedBeach;

    if (_isEditMode) {
      savedBeach = Beach(
        id: widget.beach!.id,
        name: name,
        latitude: latitude,
        longitude: longitude,
      );
      await provider.updateBeach(savedBeach);
    } else {
      savedBeach = Beach(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: name,
        latitude: latitude,
        longitude: longitude,
      );
      await provider.addBeach(savedBeach);
    }

    if (!mounted) return;
    Navigator.of(context).pop(savedBeach);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Ubah Pantai' : 'Tambah Pantai'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Pantai',
                hintText: 'Contoh: Pantai Padang Padang, Bali',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: validateName,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _latitudeController,
              decoration: const InputDecoration(
                labelText: 'Lintang (Latitude)',
                hintText: 'Contoh: -8.8111 (antara -90 dan 90)',
                border: OutlineInputBorder(),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                signed: true,
                decimal: true,
              ),
              textInputAction: TextInputAction.next,
              validator: validateLatitude,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _longitudeController,
              decoration: const InputDecoration(
                labelText: 'Bujur (Longitude)',
                hintText: 'Contoh: 115.1038 (antara -180 dan 180)',
                border: OutlineInputBorder(),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                signed: true,
                decimal: true,
              ),
              textInputAction: TextInputAction.done,
              validator: validateLongitude,
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveForm,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
