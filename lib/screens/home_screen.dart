import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/clinic_models.dart';
import '../services/database_helper.dart';
import 'patient_visits_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Patient> _patients = [];
  List<MedicalVisit> _todayFollowUps = [];
  bool _isUnlocked = false;
  bool _hasPin = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initSecurityAndData();
  }

  Future<void> _initSecurityAndData() async {
    final pinExists = await DatabaseHelper.instance.hasPinSet();
    setState(() {
      _hasPin = pinExists;
      _isUnlocked = !pinExists;
      _isLoading = false;
    });

    if (_isUnlocked) {
      await _loadClinicData();
    } else if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showUnlockDialog());
    }
  }

  Future<void> _loadClinicData() async {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final patients = await DatabaseHelper.instance.searchPatients(_searchController.text);
    final followUps = await DatabaseHelper.instance.getVisitsByFollowUpDate(todayStr);

    if (mounted) {
      setState(() {
        _patients = patients;
        _todayFollowUps = followUps;
      });
    }
  }

  Future<void> _showUnlockDialog() async {
    final pinController = TextEditingController();
    String? errorText;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('قفل التطبيق', textAlign: TextAlign.right),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('أدخل كلمة السر للدخول إلى ملفات المرضى'),
              const SizedBox(height: 12),
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                obscureText: true,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: 'كلمة السر',
                  errorText: errorText,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () async {
                final valid = await DatabaseHelper.instance.verifyPin(pinController.text.trim());
                if (valid) {
                  if (ctx.mounted) Navigator.pop(ctx);
                  setState(() => _isUnlocked = true);
                  await _loadClinicData();
                } else {
                  setDialogState(() => errorText = 'كلمة السر غير صحيحة');
                }
              },
              child: const Text('دخول'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPinSettingsDialog() async {
    final pinController = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعدادات كلمة السر', textAlign: TextAlign.right),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_hasPin
                ? 'كلمة السر مفعّلة حالياً. يمكنك تعيين كلمة سر جديدة أو إلغاؤها.'
                : 'لم يتم تعيين كلمة سر بعد.'),
            const SizedBox(height: 12),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                hintText: 'أدخل كلمة سر جديدة (أرقام)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          if (_hasPin)
            TextButton(
              onPressed: () async {
                await DatabaseHelper.instance.clearPin();
                if (ctx.mounted) Navigator.pop(ctx);
                setState(() => _hasPin = false);
              },
              child: const Text('إلغاء كلمة السر', style: TextStyle(color: Colors.red)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newPin = pinController.text.trim();
              if (newPin.isNotEmpty) {
                await DatabaseHelper.instance.setPin(newPin);
                if (ctx.mounted) Navigator.pop(ctx);
                setState(() => _hasPin = true);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم حفظ كلمة السر بنجاح')),
                  );
                }
              }
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  int _calculateAgeYears(String birthDateStr) {
    final birthDate = DateTime.tryParse(birthDateStr);
    if (birthDate == null) return 0;
    final now = DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month || (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    return age < 0 ? 0 : age;
  }

  Future<void> _showAddPatientDialog() async {
    final nameCtrl = TextEditingController();
    final birthCtrl = TextEditingController(text: '2022-01-01');
    final addressCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String gender = 'ذكر';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('إضافة طفل جديد', textAlign: TextAlign.right),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'اسم الطفل كاملاً'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: birthCtrl,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'تاريخ الميلاد',
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.tryParse(birthCtrl.text) ?? DateTime(2022),
                      firstDate: DateTime(2005),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      birthCtrl.text = DateFormat('yyyy-MM-dd').format(picked);
                    }
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: gender,
                  decoration: const InputDecoration(labelText: 'الجنس'),
                  items: const [
                    DropdownMenuItem(value: 'ذكر', child: Text('ذكر')),
                    DropdownMenuItem(value: 'أنثى', child: Text('أنثى')),
                  ],
                  onChanged: (val) => setModalState(() => gender = val ?? 'ذكر'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: addressCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان السكن'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'رقم الهاتف'),
                ),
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
                if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) return;
                final patient = Patient(
                  fullName: nameCtrl.text.trim(),
                  birthDate: birthCtrl.text.trim(),
                  gender: gender,
                  address: addressCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                );
                await DatabaseHelper.instance.insertPatient(patient);
                if (ctx.mounted) Navigator.pop(ctx);
                await _loadClinicData();
              },
              child: const Text('حفظ الملف'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentDateFormatted = DateFormat('yyyy/MM/dd').format(DateTime.now());

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: const AssetImage('assets/images/doctor_avatar.png'),
                onBackgroundImageError: (_, __) {},
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('عيادة الأطفال', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  Text('تاريخ اليوم: $currentDateFormatted', style: const TextStyle(fontSize: 12)),
                ],
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.lock),
              tooltip: 'إعدادات كلمة السر',
              onPressed: _showPinSettingsDialog,
            ),
          ],
        ),
        body: !_isUnlocked
            ? Center(
                child: ElevatedButton.icon(
                  onPressed: _showUnlockDialog,
                  icon: const Icon(Icons.lock_open),
                  label: const Text('إدخال كلمة السر'),
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => _loadClinicData(),
                      decoration: InputDecoration(
                        hintText: 'ابحث باسم الطفل أو رقم الهاتف أو العنوان...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  _loadClinicData();
                                },
                              )
                            : null,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  if (_todayFollowUps.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: Card(
                        color: Colors.teal.shade50,
                        child: ListTile(
                          leading: const Icon(Icons.event_available, color: Colors.teal),
                          title: Text('مراجعات اليوم: ${_todayFollowUps.length}'),
                          subtitle: const Text('يوجد مرضى بموعد مراجعة مسجل لتاريخ اليوم'),
                        ),
                      ),
                    ),
                  Expanded(
                    child: _patients.isEmpty
                        ? const Center(child: Text('لا توجد ملفات مرضى مطابقة حالياً'))
                        : ListView.builder(
                            itemCount: _patients.length,
                            itemBuilder: (context, index) {
                              final p = _patients[index];
                              final ageYears = _calculateAgeYears(p.birthDate);
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    child: Text(p.fullName.isNotEmpty ? p.fullName[0] : 'ط'),
                                  ),
                                  title: Text(p.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text('العمر: $ageYears سنة • العنوان: ${p.address}\nالهاتف: ${p.phone}'),
                                  isThreeLine: true,
                                  trailing: const Icon(Icons.chevron_left),
                                  onTap: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => PatientVisitsScreen(patient: p)),
                                    );
                                    await _loadClinicData();
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
        floatingActionButton: _isUnlocked
            ? FloatingActionButton.extended(
                onPressed: _showAddPatientDialog,
                icon: const Icon(Icons.person_add),
                label: const Text('مريض جديد'),
              )
            : null,
      ),
    );
  }
}
