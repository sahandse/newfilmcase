import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('پروفایل کاربری'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User Card (Filimo Style)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.primary, width: 2),
                  ),
                  child: const Center(
                    child: Icon(Icons.person_rounded, color: AppTheme.primary, size: 30),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'کاربر فیلم‌کیس',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          fontFamily: AppTheme.fontFamily,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'استفاده مهمان • رایگان و خرید تک‌فیلم',
                        style: TextStyle(
                          color: AppTheme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFamily: AppTheme.fontFamily,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Menu Options
          _buildSectionTitle('همگام‌سازی با نسخه وب'),
          _buildSettingTile(
            icon: Icons.sync_rounded,
            title: 'کد همگام‌سازی (Sync Code)',
            subtitle: 'اتصال لیست من و تاریخچه بین وب و موبایل',
            onTap: () => _showSyncDialog(context),
          ),
          const SizedBox(height: 16),

          _buildSectionTitle('تنظیمات پخش و دانلود'),
          _buildSettingTile(
            icon: Icons.hd_rounded,
            title: 'کیفیت پیش‌فرض پخش',
            subtitle: 'انتخاب خودکار (بر اساس سرعت اینترنت)',
            onTap: () {},
          ),
          _buildSettingTile(
            icon: Icons.wifi_rounded,
            title: 'دانلود فقط با Wi-Fi',
            subtitle: 'صرفه‌جویی در اینترنت همراه',
            trailing: Switch(
              value: true,
              activeColor: AppTheme.primary,
              onChanged: (_) {},
            ),
          ),
          _buildSettingTile(
            icon: Icons.subtitles_rounded,
            title: 'زیرنویس پیش‌فرض',
            subtitle: 'فارسی (فونت وزیرمتن)',
            onTap: () {},
          ),

          const SizedBox(height: 16),
          _buildSectionTitle('عمومی'),
          _buildSettingTile(
            icon: Icons.info_outline_rounded,
            title: 'درباره فیلم‌کیس',
            subtitle: 'Filmcase • نسخه ۱.۰.۰',
            onTap: () {},
          ),
          _buildSettingTile(
            icon: Icons.support_agent_rounded,
            title: 'پشتیبانی و تماس با ما',
            subtitle: 'ارتباط با تیم توسعه',
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: AppTheme.textMuted,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          fontFamily: AppTheme.fontFamily,
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: AppTheme.primary),
        title: Text(
          title,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            fontFamily: AppTheme.fontFamily,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: AppTheme.textMuted,
            fontSize: 11,
            fontFamily: AppTheme.fontFamily,
          ),
        ),
        trailing: trailing ?? const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.textMuted),
        onTap: onTap,
      ),
    );
  }

  Future<void> _showSyncDialog(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final controller = TextEditingController(text: prefs.getString('filmcase_sync_code') ?? '');
    if (!context.mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        title: const Text(
          'کد همگام‌سازی ۱۲ کاراکتری',
          style: TextStyle(color: AppTheme.textPrimary, fontFamily: AppTheme.fontFamily, fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: controller,
          maxLength: 12,
          textCapitalization: TextCapitalization.characters,
          style: const TextStyle(color: AppTheme.textPrimary, letterSpacing: 2),
          decoration: const InputDecoration(
            hintText: 'مثلاً A4B7C9D2E5F8',
            hintStyle: TextStyle(color: AppTheme.textMuted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('بستن', style: TextStyle(fontFamily: AppTheme.fontFamily)),
          ),
          ElevatedButton(
            onPressed: () async {
              final code = controller.text.trim().toUpperCase();
              await prefs.setString('filmcase_sync_code', code);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      code.isEmpty ? 'کد همگام‌سازی پاک شد.' : 'کد همگام‌سازی ذخیره شد: $code',
                      style: const TextStyle(fontFamily: AppTheme.fontFamily),
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.black),
            child: const Text('ذخیره کد', style: TextStyle(fontFamily: AppTheme.fontFamily, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
