import 'package:material_ui/material_ui.dart';

import 'add_medical_record_screen.dart';
import '../models/medical_record.dart';
import '../repositories/medical_record_repository.dart';

class MedicalRecordsScreen extends StatefulWidget {
  final String animalId;

  const MedicalRecordsScreen({super.key, required this.animalId});

  @override
  State<MedicalRecordsScreen> createState() => _MedicalRecordsScreenState();
}

class _MedicalRecordsScreenState extends State<MedicalRecordsScreen> {
  final MedicalRecordRepository _repository = MedicalRecordRepository();

  late Future<List<MedicalRecord>> _recordsFuture;

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  void _loadRecords() {
    _recordsFuture = _repository.getMedicalRecords(widget.animalId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddRecordScreen,
        child: const Icon(Icons.add),
      ),
      appBar: AppBar(title: const Text('Medical History')),
      body: FutureBuilder<List<MedicalRecord>>(
        future: _recordsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final records = snapshot.data ?? [];

          if (records.isEmpty) {
            return const Center(child: Text('No medical records found.'));
          }

          return ListView.builder(
            itemCount: records.length,
            itemBuilder: (context, index) {
              final record = records[index];

              return Card(
                margin: const EdgeInsets.all(12),
                child: ListTile(
                  leading: const Icon(
                    Icons.medical_services,
                    color: Colors.teal,
                  ),
                  title: Text(
                    record.diagnosis.isEmpty
                        ? 'Consultation'
                        : record.diagnosis,
                  ),
                  subtitle: Text(
                    '${record.consultationDate.toLocal().toString().split(' ')[0]}\n'
                    'Symptoms: ${record.symptoms}',
                  ),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openAddRecordScreen() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AddMedicalRecordScreen(animalId: widget.animalId),
      ),
    );

    if (result == true && mounted) {
      setState(() {
        _loadRecords();
      });
    }
  }
}
