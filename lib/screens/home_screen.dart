import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'add_item_screen.dart';
import 'price_check_screen.dart';
import 'inventory_screen.dart';
import 'selling_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: Hive.box('settings').listenable(),
      builder: (context, Box box, _) {
        final lang = box.get('language', defaultValue: 'ar');
        final isAr = lang == 'ar';

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 40),
                  Row(
                    children: [
                      Icon(
                        Icons.storefront_rounded,
                        size: 32,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        isAr ? 'ماسح البضائع' : 'Items scanner',
                        style: GoogleFonts.cairo(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.settings_outlined, size: 28),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SettingsScreen()),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    isAr ? 'إدارة سلع متجرك بسرعة' : 'Manage your store items quickly',
                    style: GoogleFonts.cairo(
                      fontSize: 16, 
                      color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.6)
                    ),
                  ),
                  const SizedBox(height: 60),
                  _MenuCard(
                    title: isAr ? 'عملية بيع' : 'Selling Process',
                    subtitle: isAr ? 'حساب السلة والدفع' : 'Cart and Payment calculation',
                    icon: Icons.point_of_sale_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    isAr: isAr,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SellingScreen()),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _MenuCard(
                    title: isAr ? 'فاحص الأسعار' : 'Price Checker',
                    subtitle: isAr ? 'امسح الباركود لرؤية السعر' : 'Scan barcode to see price',
                    icon: Icons.qr_code_scanner_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    isAr: isAr,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PriceCheckScreen()),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _MenuCard(
                    title: isAr ? 'إضافة سلعة جديدة' : 'Add New Item',
                    subtitle: isAr ? 'تسجيل باركود سلعة جديدة' : 'Register a new item barcode',
                    icon: Icons.add_business_rounded,
                    color: Theme.of(context).colorScheme.secondary,
                    isAr: isAr,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddItemScreen()),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _MenuCard(
                    title: isAr ? 'المخزون' : 'Inventory',
                    subtitle: isAr ? 'عرض وإدارة جميع السلع' : 'View and manage all items',
                    icon: Icons.inventory_2_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    isAr: isAr,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const InventoryScreen()),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MenuCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isAr;
  final VoidCallback onTap;

  const _MenuCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.isAr,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.black, 
            width: 2
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.cairo(
                      fontSize: 14, 
                      color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.5)
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, 
              color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.2)
            ),
          ],
        ),
      ),
    );
  }
}
