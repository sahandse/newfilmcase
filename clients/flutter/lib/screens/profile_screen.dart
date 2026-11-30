import 'package:flutter/material.dart';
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
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.2),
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
                        'اشتراک ویژه طلایی تا پایان سال',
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
            subtitle: 'نسخه ۱.۰.۰ (طراحی فلاتر سبک فیلیمو)',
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
}
