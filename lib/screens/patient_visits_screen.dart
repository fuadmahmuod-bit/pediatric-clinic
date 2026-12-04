import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/clinic_models.dart';
import '../services/database_helper.dart';

class PatientVisitsScreen extends StatefulWidget {
  final Patient patient;

  const PatientVisitsScreen({super.key, required this.patient});

  @override
  State<PatientVisitsScreen> createState() => _PatientVisitsScreenState();
}

class _PatientVisitsScreenState extends State<PatientVisitsScreen> {
  List<MedicalVisit> _visits = [];
  bool _isLoading = true;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadVisits();
  }

  Future<void> _loadVisits() async {
    if (widget.patient.id == null) return;
    final list = await DatabaseHelper.instance.getVisitsForPatient(widget.patient.id!);
    if (mounted) {
      setState(() {
        _visits = list;
        _isLoading = false;
      });
    }
  }

  Future<String?> _captureAndSavePhoto() async {
    final XFile? photo = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 70,
    );
    if (photo == null) return null;

    final appDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(appDir.path, 'clinic_images'));
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final fileName = 'visit_${DateTime.now().millisecondsSinceEpoch}${p.extension(photo.path)}';
    final savedImage = await File(photo.path).copy(p.join(imagesDir.path, fileName));
    return savedImage.path;
  }

  Future<void> _showAddVisitDialog() async {
    final autoDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final weightCtrl = TextEditingController();
    final heightCtrl = TextEditingController();
    final headCtrl = TextEditingController();
    final diagnosisCtrl = TextEditingController();
    final labsCtrl = TextEditingController();
    final radiologyCtrl = TextEditingController();
    final treatmentCtrl = TextEditingController();
    final followUpCtrl = TextEditingController();
    final List<String> capturedPaths = [];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('زيارة جديدة - ${widget.patient.fullName}', textAlign: TextAlign.right),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('تاريخ الزيارة (تلقائي): $autoDate', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'الوزن (كجم)'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: TextField(
                        controller: heightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'الطول (سم)'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: TextField(
                        controller: headCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'محيط الرأس (سم)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: diagnosisCtrl,
                  decoration: const InputDecoration(labelText: 'التشخيص *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: labsCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'الفحوصات المخبرية'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: radiologyCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'الأشعة'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: treatmentCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'العلاج والوصفة الطبية *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: followUpCtrl,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'موعد المراجعة القادمة',
                    suffixIcon: Icon(Icons.event),
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now().add(const Duration(days: 7)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      followUpCtrl.text = DateFormat('yyyy-MM-dd').format(picked);
                    }
                  },
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final path = await _captureAndSavePhoto();
                    if (path != null) {
                      setModalState(() => capturedPaths.add(path));
                    }
                  },
                  icon: const Icon(Icons.camera_alt),
                  label: Text('تصوير فحص أو روشتة (${capturedPaths.length})'),
                ),
                if (capturedPaths.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 75,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: capturedPaths.length,
                      itemBuilder: (context, i) => Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Image.file(File(capturedPaths[i]), width: 75, height: 75, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (widget.patient.id == null ||
                    diagnosisCtrl.text.trim().isEmpty ||
                    treatmentCtrl.text.trim().isEmpty) {
                  return;
                }

                final visit = MedicalVisit(
                  patientId: widget.patient.id!,
                  visitDate: autoDate,
                  weightKg: double.tryParse(weightCtrl.text.trim()),
                  heightCm: double.tryParse(heightCtrl.text.trim()),
                  headCircumferenceCm: double.tryParse(headCtrl.text.trim()),
                  diagnosis: diagnosisCtrl.text.trim(),
                  labResults: labsCtrl.text.trim(),
                  radiologyNotes: radiologyCtrl.text.trim(),
                  treatment: treatmentCtrl.text.trim(),
                  followUpDate: followUpCtrl.text.trim(),
                  imagePaths: capturedPaths,
                );

                await DatabaseHelper.instance.insertVisit(visit);
                if (ctx.mounted) Navigator.pop(ctx);
                await _loadVisits();
              },
              child: const Text('حفظ الزيارة'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _printPrescription(MedicalVisit visit) async {
    final doc = pw.Document();
    final arabicFont = await PdfGoogleFonts.cairoRegular();
    final arabicBoldFont = await PdfGoogleFonts.cairoBold();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        textDirection: pw.textDirection: ui.TextDirection.rtl,
,
        theme: pw.ThemeData.withFont(base: arabicFont, bold: arabicBoldFont),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  'وصفة طبية - عيادة الأطفال (Rx)',
                  style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.Divider(),
              pw.Text('الاسم: ${widget.patient.fullName} | الجنس: ${widget.patient.gender}'),
              pw.Text('تاريخ الزيارة: ${visit.visitDate} | الهاتف: ${widget.patient.phone}'),
              pw.Text(
                'القياسات: الوزن ${visit.weightKg ?? "-"} كجم | الطول ${visit.heightCm ?? "-"} سم | محيط الرأس ${visit.headCircumferenceCm ?? "-"} سم',
              ),
              pw.Divider(),
              pw.Text('التشخيص:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.Text(visit.diagnosis),
              pw.SizedBox(height: 8),
              pw.Text('العلاج / الوصفة الطبية:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey)),
                child: pw.Text(visit.treatment),
              ),
              if (visit.followUpDate.isNotEmpty) ...[
                pw.SizedBox(height: 10),
                pw.Text('موعد المراجعة القادمة: ${visit.followUpDate}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              ],
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => doc.save());
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('سجل: ${widget.patient.fullName}'),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Card(
                    margin: const EdgeInsets.all(10),
                    child: ListTile(
                      title: Text(widget.patient.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('العنوان: ${widget.patient.address} • الهاتف: ${widget.patient.phone}'),
                    ),
                  ),
                  Expanded(
                    child: _visits.isEmpty
                        ? const Center(child: Text('لا توجد زيارات مسجلة لهذا الطفل بعد'))
                        : ListView.builder(
                            itemCount: _visits.length,
                            itemBuilder: (context, index) {
                              final v = _visits[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text('التاريخ: ${v.visitDate}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                          IconButton(
                                            icon: const Icon(Icons.print, color: Colors.teal),
                                            tooltip: 'طباعة الروشتة',
                                            onPressed: () => _printPrescription(v),
                                          ),
                                        ],
                                      ),
                                      Text('الوزن: ${v.weightKg ?? "-"} كجم | الطول: ${v.heightCm ?? "-"} سم | محيط الرأس: ${v.headCircumferenceCm ?? "-"} سم'),
                                      const SizedBox(height: 4),
                                      Text('التشخيص: ${v.diagnosis}', style: const TextStyle(fontWeight: FontWeight.w600)),
                                      if (v.labResults.isNotEmpty) Text('الفحوصات: ${v.labResults}'),
                                      if (v.radiologyNotes.isNotEmpty) Text('الأشعة: ${v.radiologyNotes}'),
                                      Text('العلاج: ${v.treatment}'),
                                      if (v.followUpDate.isNotEmpty)
                                        Text('المراجعة: ${v.followUpDate}', style: const TextStyle(color: Colors.teal)),
                                      if (v.imagePaths.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        SizedBox(
                                          height: 80,
                                          child: ListView.builder(
                                            scrollDirection: Axis.horizontal,
                                            itemCount: v.imagePaths.length,
                                            itemBuilder: (context, i) => Padding(
                                              padding: const EdgeInsets.only(left: 6),
                                              child: Image.file(File(v.imagePaths[i]), width: 80, height: 80, fit: BoxFit.cover),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showAddVisitDialog,
          icon: const Icon(Icons.add),
          label: const Text('زيارة جديدة'),
        ),
      ),
    );
  }
}
