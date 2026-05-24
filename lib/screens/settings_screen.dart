import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'dart:io';
import '../models/item.dart';
import '../services/drive_backup_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: ValueListenableBuilder(
          valueListenable: Hive.box('settings').listenable(),
          builder: (context, Box box, _) {
            final lang = box.get('language', defaultValue: 'ar');
            final currency = box.get('currency', defaultValue: 'SAR');
            final isDark = box.get('isDark', defaultValue: false);
            final isAr = lang == 'ar';

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 40, 24, 20),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Icon(
                        Icons.settings_rounded,
                        size: 32,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        isAr ? 'الإعدادات' : 'Settings',
                        style: GoogleFonts.cairo(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                  height: 1,
                  thickness: 2,
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      _SettingsTile(
                        title: isAr ? 'اللغة' : 'Language',
                        subtitle: isAr ? 'العربية' : 'English',
                        icon: Icons.language_rounded,
                        onTap: () => _showLanguageDialog(context, box, isAr),
                      ),
                      const SizedBox(height: 16),
                      _SettingsTile(
                        title: isAr ? 'العملة' : 'Currency',
                        subtitle: currency,
                        icon: Icons.payments_outlined,
                        onTap: () => _showCurrencyDialog(context, box, isAr),
                      ),
                      const SizedBox(height: 16),
                      _SettingsTile(
                        title: isAr
                            ? 'نقل البيانات لجهاز آخر'
                            : 'Transfer Data',
                        subtitle: isAr ? 'تصدير كملف JSON' : 'Export as JSON',
                        icon: Icons.ios_share_rounded,
                        onTap: () => _exportInventory(context, isAr),
                      ),
                      const SizedBox(height: 16),
                      _SettingsTile(
                        title: isAr ? 'استيراد البيانات' : 'Import Data',
                        subtitle: isAr
                            ? 'تحميل ملف JSON'
                            : 'Download from JSON file',
                        icon: Icons.file_download_outlined,
                        onTap: () => _importInventory(context, isAr),
                      ),
                      const SizedBox(height: 16),
                      _DriveBackupCard(isAr: isAr),
                      const SizedBox(height: 16),
                      _SettingsTile(
                        title: isAr ? 'عن التطبيق' : 'About App',
                        subtitle: isAr ? 'إصدار 0.1.0' : 'Version 0.1.0',
                        icon: Icons.info_outline_rounded,
                        onTap: () {},
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? Colors.white24
                                : Colors.black,
                            width: 2,
                          ),
                        ),
                        child: SwitchListTile(
                          value: isDark,
                          onChanged: (val) => box.put('isDark', val),
                          secondary: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              isDark
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          title: Text(
                            isAr ? 'الوضع الداكن' : 'Dark Mode',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            isAr
                                ? 'تبديل مظهر التطبيق'
                                : 'Toggle app appearance',
                            style: GoogleFonts.cairo(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _importInventory(BuildContext context, bool isAr) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final content = await file.readAsString();
      try {
        final List<dynamic> data = jsonDecode(content);
        final box = Hive.box<BarcodeItem>('items');

        int count = 0;
        for (var itemData in data) {
          final item = BarcodeItem(
            barcode: itemData['barcode'],
            name: itemData['name'],
            price: (itemData['price'] as num).toDouble(),
            description: itemData['description'],
            dateAdded: DateTime.now(),
          );
          await box.put(item.barcode, item);
          count++;
        }

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'تم استيراد $count سلع بنجاح!'
                    : 'Successfully imported $count items!',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'خطأ: تنسيق الملف غير صحيح'
                    : 'Error: Invalid file format',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _exportInventory(BuildContext context, bool isAr) async {
    final box = Hive.box<BarcodeItem>('items');
    final items = box.values.toList();

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isAr ? 'المخزون فارغ!' : 'Inventory is empty!')),
      );
      return;
    }

    final List<Map<String, dynamic>> data = items
        .map(
          (item) => {
            'barcode': item.barcode,
            'name': item.name,
            'price': item.price,
            'description': item.description,
          },
        )
        .toList();

    final jsonString = jsonEncode(data);
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/inventory_export.json');
    await file.writeAsString(jsonString);

    await Share.shareXFiles([
      XFile(file.path),
    ], text: isAr ? 'مخزون متجري' : 'My Store Inventory');
  }

  void _showLanguageDialog(BuildContext context, Box box, bool isAr) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          isAr ? 'اختر اللغة' : 'Select Language',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('العربية'),
              onTap: () {
                box.put('language', 'ar');
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('English'),
              onTap: () {
                box.put('language', 'en');
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showCurrencyDialog(BuildContext context, Box box, bool isAr) {
    final controller = TextEditingController(
      text: box.get('currency', defaultValue: 'SAR'),
    );
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          isAr ? 'أدخل العملة' : 'Enter Currency',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          maxLength: 10,
          decoration: InputDecoration(
            hintText: isAr ? 'مثال: ريال' : 'e.g. USD',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(isAr ? 'إلغاء' : 'Cancel', style: GoogleFonts.cairo()),
          ),
          ElevatedButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) {
                box.put('currency', value);
                Navigator.pop(context);
              }
            },
            child: Text(isAr ? 'حفظ' : 'Save', style: GoogleFonts.cairo()),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white24
              : Colors.black,
          width: 2,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(
          title,
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle, style: GoogleFonts.cairo(fontSize: 12)),
        trailing: const Icon(Icons.chevron_left_rounded),
      ),
    );
  }
}

class _DriveBackupCard extends StatelessWidget {
  final bool isAr;
  const _DriveBackupCard({required this.isAr});

  String _formatDate(DateTime? dt, bool isAr) {
    if (dt == null) return isAr ? 'لا يوجد نسخة احتياطية' : 'No backup yet';
    final local = dt.toLocal();
    return '${local.year}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')}  ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DriveBackupService>(
      builder: (context, service, _) {
        final borderColor = Theme.of(context).brightness == Brightness.dark
            ? Colors.white24
            : Colors.black;
        final primary = Theme.of(context).colorScheme.primary;

        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 2),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.backup_rounded, color: primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr
                              ? 'النسخ الاحتياطي على Drive'
                              : 'Google Drive Backup',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          isAr
                              ? 'احفظ بياناتك على حسابك في Google'
                              : 'Save your data to your Google account',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: Theme.of(context).textTheme.bodySmall?.color
                                ?.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Divider(color: borderColor, height: 1),
              const SizedBox(height: 16),

              // Account info
              if (service.isSignedIn) ...[
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: primary.withValues(alpha: 0.15),
                      backgroundImage: service.currentUser?.photoUrl != null
                          ? NetworkImage(service.currentUser!.photoUrl!)
                          : null,
                      child: service.currentUser?.photoUrl == null
                          ? Icon(Icons.person_rounded, color: primary, size: 22)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            service.currentUser?.displayName ?? '',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            service.currentUser?.email ?? '',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.color
                                  ?.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: service.isLoading
                          ? null
                          : () => service.signOut(),
                      child: Text(
                        isAr ? 'تسجيل خروج' : 'Sign out',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: Colors.redAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Last backup time
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.history_rounded, size: 16, color: primary),
                      const SizedBox(width: 8),
                      Text(
                        isAr
                            ? 'آخر نسخة: ${_formatDate(service.lastBackupTime, isAr)}'
                            : 'Last backup: ${_formatDate(service.lastBackupTime, isAr)}',
                        style: GoogleFonts.cairo(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Backup & Restore buttons
                if (service.isLoading) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${(service.uploadProgress * 100).toInt()}%',
                        textAlign: TextAlign.end,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: service.uploadProgress,
                        backgroundColor: primary.withValues(alpha: 0.1),
                        color: primary,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            final ok = await service.backup();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? (isAr
                                              ? 'تم الحفظ بنجاح ✓'
                                              : 'Backup successful ✓')
                                        : (isAr
                                              ? 'فشل الحفظ: ${service.lastError}'
                                              : 'Backup failed: ${service.lastError}'),
                                    style: GoogleFonts.cairo(),
                                  ),
                                  backgroundColor: ok
                                      ? Colors.green
                                      : Colors.redAccent,
                                ),
                              );
                            }
                          },
                          icon: const Icon(
                            Icons.cloud_upload_rounded,
                            size: 18,
                          ),
                          label: Text(
                            isAr ? 'حفظ الآن' : 'Backup Now',
                            style: GoogleFonts.cairo(fontSize: 13),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            _confirmRestore(context, service, isAr);
                          },
                          icon: const Icon(
                            Icons.cloud_download_rounded,
                            size: 18,
                          ),
                          label: Text(
                            isAr ? 'استعادة' : 'Restore',
                            style: GoogleFonts.cairo(fontSize: 13),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: borderColor, width: 1.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ] else ...[
                // Not signed in state
                Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 40,
                        color: Theme.of(
                          context,
                        ).textTheme.bodySmall?.color?.withValues(alpha: 0.3),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isAr
                            ? 'غير متصل بحساب Google'
                            : 'Not connected to Google',
                        style: GoogleFonts.cairo(
                          color: Theme.of(
                            context,
                          ).textTheme.bodySmall?.color?.withValues(alpha: 0.5),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: service.isLoading
                            ? null
                            : () => service.signIn(),
                        icon: service.isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.login_rounded),
                        label: Text(
                          isAr
                              ? 'تسجيل الدخول بـ Google'
                              : 'Sign in with Google',
                          style: GoogleFonts.cairo(),
                        ),
                        style: FilledButton.styleFrom(backgroundColor: primary),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _confirmRestore(
    BuildContext context,
    DriveBackupService service,
    bool isAr,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isAr ? 'استعادة البيانات؟' : 'Restore Data?',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        content: Text(
          isAr
              ? 'سيتم دمج بيانات النسخة الاحتياطية مع البيانات الحالية.'
              : 'Backup data will be merged with your current data.',
          style: GoogleFonts.cairo(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel', style: GoogleFonts.cairo()),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final count = await service.restore();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      count >= 0
                          ? (isAr
                                ? 'تم استعادة $count سلعة ✓'
                                : 'Restored $count items ✓')
                          : (isAr
                                ? 'فشل: ${service.lastError}'
                                : 'Failed: ${service.lastError}'),
                      style: GoogleFonts.cairo(),
                    ),
                    backgroundColor: count >= 0
                        ? Colors.green
                        : Colors.redAccent,
                  ),
                );
              }
            },
            child: Text(
              isAr ? 'استعادة' : 'Restore',
              style: GoogleFonts.cairo(),
            ),
          ),
        ],
      ),
    );
  }
}
