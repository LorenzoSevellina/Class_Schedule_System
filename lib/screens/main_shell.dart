import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/frosted.dart';
import 'conflicts_screen.dart';
import 'dashboard_screen.dart';
import 'database_screen.dart';
import 'instructors_screen.dart';
import 'login_screen.dart';
import 'reports_screen.dart';
import 'rooms_screen.dart';
import 'schedules_screen.dart';
import 'sections_screen.dart';
import 'subjects_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Index order is used by the dashboard quick actions, so only append.
  final List<_NavItem> _navItems = const [
    _NavItem(label: 'Dashboard', icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded),
    _NavItem(label: 'Schedules', icon: Icons.calendar_today_outlined, activeIcon: Icons.calendar_month_rounded),
    _NavItem(label: 'Rooms', icon: Icons.meeting_room_outlined, activeIcon: Icons.meeting_room_rounded),
    _NavItem(label: 'Subjects', icon: Icons.menu_book_outlined, activeIcon: Icons.menu_book_rounded),
    _NavItem(label: 'Instructors', icon: Icons.people_outline, activeIcon: Icons.people_alt_rounded),
    _NavItem(label: 'Sections', icon: Icons.class_outlined, activeIcon: Icons.class_rounded),
    _NavItem(label: 'Reports', icon: Icons.bar_chart_outlined, activeIcon: Icons.bar_chart_rounded),
    _NavItem(label: 'Conflicts', icon: Icons.warning_amber_rounded, activeIcon: Icons.warning_rounded),
    _NavItem(label: 'Database', icon: Icons.storage_outlined, activeIcon: Icons.storage_rounded),
  ];

  // Shortcuts shown in the phone bottom bar (indexes into _navItems).
  static const List<int> _bottomBarIndexes = [0, 1, 7, 6];

  void _navigateTo(int index) {
    setState(() => _selectedIndex = index);
  }

  Widget _buildActivePage() {
    switch (_selectedIndex) {
      case 0:
        return DashboardScreen(onNavigate: _navigateTo);
      case 1:
        return const SchedulesScreen();
      case 2:
        return const RoomsScreen();
      case 3:
        return const SubjectsScreen();
      case 4:
        return const InstructorsScreen();
      case 5:
        return const SectionsScreen();
      case 6:
        return const ReportsScreen();
      case 7:
        return ConflictsScreen(onNavigate: _navigateTo);
      case 8:
        return const DatabaseScreen();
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
          child: SingleChildScrollView(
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
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, _, _) => const LoginScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  // ---------------------------------------------------------------- sidebar

  /// Frosted navigation panel. [expanded] = icon + label, otherwise icon rail.
  Widget _buildSidebar({required bool expanded, bool inDrawer = false}) {
    final user = AuthService.instance.currentUser;
    final username = user?.username ?? 'Admin';
    final role = user?.role ?? 'Admin';

    return Frosted(
      borderRadius: BorderRadius.circular(inDrawer ? 0 : 26),
      blur: 24,
      tintOpacity: inDrawer ? 0.16 : 0.10,
      child: _maybeSafe(
        inDrawer,
        Column(
          children: [
            const SizedBox(height: 22),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: expanded ? 18 : 0),
              child: Row(
                mainAxisAlignment: expanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  const BrandSeal(size: 42),
                  if (expanded) ...[
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SCHEDULER',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.6,
                            ),
                          ),
                          Text(
                            'Class Scheduling',
                            style: TextStyle(
                                color: AppColors.gold, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 10),
                itemCount: _navItems.length,
                itemBuilder: (context, index) => _NavTile(
                  item: _navItems[index],
                  selected: _selectedIndex == index,
                  expanded: expanded,
                  onTap: () {
                    _navigateTo(index);
                    if (inDrawer) Navigator.pop(context);
                  },
                ),
              ),
            ),
            Divider(color: Colors.white.withValues(alpha: 0.14), height: 1),
            Padding(
              padding: EdgeInsets.all(expanded ? 14 : 8),
              child: expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _Avatar(name: username),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    username,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    role,
                                    style: const TextStyle(
                                        color: Colors.white60, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            TextButton.icon(
                              onPressed: _showChangePasswordDialog,
                              style: TextButton.styleFrom(
                                  foregroundColor: Colors.white70),
                              icon: const Icon(Icons.key, size: 16),
                              label: const Text('Password',
                                  style: TextStyle(fontSize: 12)),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: _logout,
                              style: TextButton.styleFrom(
                                  foregroundColor: Colors.redAccent.shade100),
                              icon: const Icon(Icons.logout, size: 16),
                              label: const Text('Logout',
                                  style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        IconButton(
                          tooltip: 'Change password',
                          onPressed: _showChangePasswordDialog,
                          icon: const Icon(Icons.key, color: Colors.white70),
                        ),
                        IconButton(
                          tooltip: 'Logout',
                          onPressed: _logout,
                          icon: Icon(Icons.logout,
                              color: Colors.redAccent.shade100),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _maybeSafe(bool safe, Widget child) =>
      safe ? SafeArea(child: child) : child;

  // ------------------------------------------------------------ content area

  Widget _buildContent() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.03, 0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(
        key: ValueKey(_selectedIndex),
        child: _buildActivePage(),
      ),
    );
  }

  Widget _contentPanel({required BorderRadius radius}) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.97),
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: radius, child: _buildContent()),
    );
  }

  // ----------------------------------------------------------- phone widgets

  Widget _buildPhoneHeader() {
    final user = AuthService.instance.currentUser;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Frosted(
          borderRadius: BorderRadius.circular(20),
          blur: 20,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Menu',
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  icon: const Icon(Icons.menu_rounded, color: Colors.white),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      _navItems[_selectedIndex].label,
                      key: ValueKey(_selectedIndex),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _Avatar(name: user?.username ?? 'Admin', size: 34),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    final inBar = _bottomBarIndexes.contains(_selectedIndex);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Frosted(
          borderRadius: BorderRadius.circular(24),
          blur: 22,
          tintOpacity: 0.14,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (final i in _bottomBarIndexes)
                  _BottomItem(
                    icon: _selectedIndex == i
                        ? _navItems[i].activeIcon
                        : _navItems[i].icon,
                    label: _navItems[i].label,
                    selected: _selectedIndex == i,
                    onTap: () => _navigateTo(i),
                  ),
                _BottomItem(
                  icon: Icons.apps_rounded,
                  label: 'More',
                  selected: !inBar,
                  onTap: () => _scaffoldKey.currentState?.openDrawer(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final isPhone = Responsive.isPhone(context);
    final isTablet = Responsive.isTablet(context);

    Widget body;
    if (isPhone) {
      body = Column(
        children: [
          _buildPhoneHeader(),
          Expanded(
            child: _contentPanel(
              radius: const BorderRadius.vertical(top: Radius.circular(26)),
            ),
          ),
          _buildBottomBar(),
        ],
      );
    } else {
      body = SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: isTablet ? 84 : 264,
                child: _buildSidebar(expanded: !isTablet),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _contentPanel(radius: BorderRadius.circular(26)),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.navy,
      drawer: isPhone
          ? Drawer(
              width: 290,
              backgroundColor: Colors.transparent,
              elevation: 0,
              shape: const RoundedRectangleBorder(),
              child: _buildSidebar(expanded: true, inDrawer: true),
            )
          : null,
      body: AppBackground(overlayOpacity: 0.45, child: body),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

/// Sidebar entry with hover glow, orange gradient pill + glow when selected,
/// and an icon that scales up when active.
class _NavTile extends StatefulWidget {
  final _NavItem item;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;

  const _NavTile({
    required this.item,
    required this.selected,
    required this.expanded,
    required this.onTap,
  });

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final icon = selected ? widget.item.activeIcon : widget.item.icon;

    final tile = MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.orange, AppColors.orangeDeep],
                )
              : null,
          color: !selected && _hover
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.transparent,
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.orange.withValues(alpha: 0.45),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : const [],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: widget.onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.expanded ? 14 : 0,
                vertical: 12,
              ),
              child: Row(
                mainAxisAlignment: widget.expanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    scale: selected ? 1.14 : (_hover ? 1.06 : 1.0),
                    duration: const Duration(milliseconds: 220),
                    child: Icon(
                      icon,
                      size: 22,
                      color: selected ? Colors.white : Colors.white70,
                    ),
                  ),
                  if (widget.expanded) ...[
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        widget.item.label,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    AnimatedOpacity(
                      opacity: selected ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(Icons.chevron_right_rounded,
                          color: Colors.white, size: 20),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return widget.expanded
        ? tile
        : Tooltip(message: widget.item.label, child: tile);
  }
}

/// Item of the phone bottom bar: the selected one grows into an orange pill
/// that shows its label.
class _BottomItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _BottomItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: selected ? 14 : 10,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.orange, AppColors.orangeDeep],
                )
              : null,
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.orange.withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : const [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: selected ? Colors.white : Colors.white70, size: 22),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: selected
                  ? Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;
  final double size;
  const _Avatar({required this.name, this.size = 38});

  @override
  Widget build(BuildContext context) {
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppColors.gold, AppColors.orange],
        ),
        border: Border.all(color: Colors.white54),
      ),
      child: Text(
        initial,
        style: const TextStyle(
          color: AppColors.navy,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
