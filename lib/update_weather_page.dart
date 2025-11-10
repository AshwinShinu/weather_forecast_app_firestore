import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UpdateWeatherPage extends StatefulWidget {
  const UpdateWeatherPage({super.key});

  @override
  State<UpdateWeatherPage> createState() => _UpdateWeatherPageState();
}

class _UpdateWeatherPageState extends State<UpdateWeatherPage> {
  final _cityCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tempCtrl = TextEditingController();

  DocumentSnapshot? _foundDoc;
  String? _message;
  bool _isLoading = false;

  Future<void> _searchCity() async {
    final city = _cityCtrl.text.trim();
    if (city.isEmpty) return;

    setState(() {
      _isLoading = true;
      _foundDoc = null;
      _message = null;
    });

    try {
      final query = await FirebaseFirestore.instance
          .collection('weather')
          .where('city', isEqualTo: city)
          .get();

      if (query.docs.isEmpty) {
        setState(() => _message = 'No record found for "$city".');
      } else {
        final doc = query.docs.first;
        _descCtrl.text = doc['description'];
        _tempCtrl.text = doc['temp'].toString();
        setState(() => _foundDoc = doc);
      }
    } catch (e) {
      setState(() => _message = 'Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateWeather() async {
    if (_foundDoc == null) return;

    final desc = _descCtrl.text.trim();
    final temp = int.tryParse(_tempCtrl.text.trim()) ?? 0;

    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('weather')
          .doc(_foundDoc!.id)
          .update({
        'description': desc,
        'temp': temp,
      });
      setState(() => _message = '✅ Weather updated successfully!');
    } catch (e) {
      setState(() => _message = 'Error updating: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _cityCtrl.dispose();
    _descCtrl.dispose();
    _tempCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Update Weather Info')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: _cityCtrl,
                decoration: const InputDecoration(
                  labelText: 'Enter City Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _searchCity,
                icon: const Icon(Icons.search),
                label: const Text('Search'),
              ),
              const SizedBox(height: 16),
              if (_isLoading) const CircularProgressIndicator(),
              if (_foundDoc != null) ...[
                TextField(
                  controller: _descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Weather Description',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _tempCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Temperature (°C)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _updateWeather,
                  icon: const Icon(Icons.update),
                  label: const Text('Update Firestore'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ],
              if (_message != null) ...[
                const SizedBox(height: 16),
                Text(
                  _message!,
                  style: TextStyle(
                    color: _message!.contains('✅')
                        ? Colors.green
                        : Colors.redAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
