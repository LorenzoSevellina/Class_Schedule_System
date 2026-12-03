import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  final List<_NavItem> _navItems = const [
    _NavItem(label: 'Dashboard', icon: Icons.dashboard_outlined),
    _NavItem(label: 'Schedules', icon: Icons.calendar_today_outlined),
    _NavItem(label: 'Rooms', icon: Icons.meeting_room_outlined),
    _NavItem(label: 'Subjects', icon: Icons.menu_book_outlined),
    _NavItem(label: 'Instructors', icon: Icons.people_outline),
    _NavItem(label: 'Sections', icon: Icons.class_outlined),
    _NavItem(label: 'Reports', icon: Icons.bar_chart_outlined),
  ];

  void _navigateTo(int index) {
    setState(() => _selectedIndex = index);
  }

  Widget _buildActivePage() {
    switch (_selectedIndex) {
      case 0:
        return _PlaceholderPage(
          title: 'Dashboard',
          subtitle: 'Overview & Quick Actions (Phase 6)',
          onQuickNavigate: _navigateTo,
        );
      case 1:
        return const _PlaceholderPage(
          title: 'Class Schedules',
          subtitle: 'Schedule Builder & Conflict Engine (Phase 5)',
        );
      case 2:
        return const _PlaceholderPage(
          title: 'Room Management',
          subtitle: 'Campus Rooms & Utilization (Phase 4)',
        );
      case 3:
        return const _PlaceholderPage(
          title: 'Subject Management',
          subtitle: 'Courses, Codes & Units (Phase 4)',
        );
      case 4:
        return const _PlaceholderPage(
          title: 'Instructor Management',
          subtitle: 'Faculty, Availability & Teachable Subjects (Phase 4)',
        );
      case 5:
        return const _PlaceholderPage(
          title: 'Section Management',
          subtitle: 'Student Sections & Grade Levels (Phase 4)',
        );
      case 6:
        return const _PlaceholderPage(
          title: 'Reports',
          subtitle: 'Printable & PDF Schedule Reports (Phase 7)',
        );
      default:
        return const SizedBox.shrink();
    }
  }

  void _showChangePasswordDialog() {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: currentCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current Password',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: newCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New Password',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v != null && v.length < 6
                    ? 'Minimum 6 characters'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm New Password',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v != newCtrl.text ? 'Passwords do not match' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final user = AuthService.instance.currentUser;
              if (user?.userId == null) return;

              final success = await AuthService.instance.changePassword(
                userId: user!.userId!,
                currentPlainPassword: currentCtrl.text,
                newPlainPassword: newCtrl.text,
              );

              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? 'Password updated successfully.'
                        : 'Current password is incorrect.',
                  ),
                  backgroundColor: success ? Colors.green : Colors.red,
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _logout() {
    AuthService.instance.logout();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Widget _buildSidebar({bool isDrawer = false}) {
    final user = AuthService.instance.currentUser;

    return Container(
      width: 240,
      color: const Color(0xFF0A1128),
      child: Column(
        children: [
          const SizedBox(height: 28),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(Icons.calendar_month, color: Color(0xFF2DD4BF), size: 28),
                SizedBox(width: 10),
                Text(
                  'SCHEDULER',
                  style: TextStyle(
                    color: Color(0xFF2DD4BF),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _navItems.length,
              itemBuilder: (context, index) {
                final item = _navItems[index];
                final isSelected = _selectedIndex == index;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: isSelected
                        ? const Color(0xFF2DD4BF)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        _navigateTo(index);
                        if (isDrawer) Navigator.pop(context);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.icon,
                              size: 20,
                              color: isSelected
                                  ? const Color(0xFF0A1128)
                                  : Colors.white70,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              item.label,
                              style: TextStyle(
                                color: isSelected
                                    ? const Color(0xFF0A1128)
                                    : Colors.white,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Signed in as ${user?.username ?? 'Admin'} (${user?.role ?? 'Admin'})',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: _showChangePasswordDialog,
                      icon: const Icon(Icons.key, size: 16, color: Colors.white70),
                      label: const Text(
                        'Password',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _logout,
                      icon: const Icon(
                        Icons.logout,
                        size: 16,
                        color: Colors.redAccent,
                      ),
                      label: const Text(
                        'Logout',
                        style: TextStyle(color: Colors.redAccent, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 800;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: isWide
          ? null
          : AppBar(
              backgroundColor: const Color(0xFF0A1128),
              foregroundColor: Colors.white,
              title: Text(_navItems[_selectedIndex].label),
            ),
      drawer: isWide ? null : Drawer(child: _buildSidebar(isDrawer: true)),
      body: Row(
        children: [
          if (isWide) _buildSidebar(),
          Expanded(child: _buildActivePage()),
        ],
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  const _NavItem({required this.label, required this.icon});
}

class _PlaceholderPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final ValueChanged<int>? onQuickNavigate;

  const _PlaceholderPage({
    required this.title,
    required this.subtitle,
    this.onQuickNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(subtitle, style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 24),
          if (onQuickNavigate != null)
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                ElevatedButton.icon(
                  onPressed: () => onQuickNavigate!(1),
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Create Schedule'),
                ),
                ElevatedButton.icon(
                  onPressed: () => onQuickNavigate!(2),
                  icon: const Icon(Icons.meeting_room),
                  label: const Text('Add Room'),
                ),
                ElevatedButton.icon(
                  onPressed: () => onQuickNavigate!(3),
                  icon: const Icon(Icons.menu_book),
                  label: const Text('Add Subject'),
                ),
                ElevatedButton.icon(
                  onPressed: () => onQuickNavigate!(4),
                  icon: const Icon(Icons.person_add),
                  label: const Text('Add Teacher'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}