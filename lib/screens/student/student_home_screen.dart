// ─────────────────────────────────────────────────────────────────────────────
//  StudentHomeScreen — shows active subscriptions + enrolled courses + browse
//  Responsive: works on web (wider layout) + mobile
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});
  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  int _tabIndex = 0;

  User?               _user;
  SubscriptionStatus? _subStatus;
  List<Enrollment>    _enrollments   = [];
  List<Course>        _browseCourses = [];

  // Browse filters
  List<String>   _boards    = [];
  List<Standard> _standards = [];
  List<Subject>  _subjects  = [];
  String? _filterBoard;
  int?    _filterStdId;
  int?    _filterSubId;

  bool _loadingHome   = true;
  bool _loadingBrowse = false;

  @override
  void initState() {
    super.initState();
    _loadHome();
  }

  Future<void> _loadHome() async {
    setState(() => _loadingHome = true);
    try {
      final results = await Future.wait([
        ApiService.getSubscriptionStatus(),   // Map<String,dynamic>
        ApiService.getMyEnrollments(),        // List<Enrollment>
        ApiService.getBoards(),               // List<String>
      ]);
      if (!mounted) return;
      setState(() {
        _subStatus   = SubscriptionStatus.fromJson(results[0] as Map<String, dynamic>);
        _enrollments = results[1] as List<Enrollment>;
        _boards      = results[2] as List<String>;
        _loadingHome = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingHome = false);
    }
  }

  Future<void> _browseByBoard(String board) async {
    setState(() {
      _filterBoard   = board;
      _filterStdId   = null;
      _filterSubId   = null;
      _loadingBrowse = true;
    });
    try {
      final stds = await ApiService.getStandardsByBoard(board);
      if (!mounted) return;
      setState(() {
        _standards     = stds;
        _subjects      = [];
        _browseCourses = [];
        _loadingBrowse = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingBrowse = false);
    }
  }

  Future<void> _browseByStandard(int stdId) async {
    setState(() {
      _filterStdId   = stdId;
      _filterSubId   = null;
      _loadingBrowse = true;
    });
    try {
      final results = await Future.wait([
        ApiService.getSubjectsByStandard(stdId),
        ApiService.getCourses(standardId: stdId),
      ]);
      if (!mounted) return;
      setState(() {
        _subjects      = results[0] as List<Subject>;
        _browseCourses = results[1] as List<Course>;
        _loadingBrowse = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingBrowse = false);
    }
  }

  Future<void> _browseBySubject(int subId) async {
    setState(() {
      _filterSubId   = subId;
      _loadingBrowse = true;
    });
    try {
      final courses = await ApiService.getCourses(
        standardId: _filterStdId,
        subjectId: subId,
      );
      if (!mounted) return;
      setState(() {
        _browseCourses = courses;
        _loadingBrowse = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingBrowse = false);
    }
  }

  void _goToSubscription() {
    context.push('/subscription').then((_) => _loadHome());
  }

  void _goToCourse(int courseId) {
    context.push('/courses/$courseId').then((_) => _loadHome());
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 700;
    return Scaffold(
      appBar: AppBar(
        title: Text(_user != null ? 'Hi, ${_user!.firstname}! 👋' : 'YK Academy'),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(icon: const Icon(Icons.notifications_none), onPressed: () {}),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push('/profile').then((_) => _loadHome()),
          ),
        ],
      ),
      body: _loadingHome
          ? const Center(child: CircularProgressIndicator())
          : isWide
          ? _buildWideLayout()
          : _buildMobileLayout(),
      bottomNavigationBar: isWide ? null : _buildBottomNav(),
    );
  }

  Widget _buildWideLayout() => Row(
    children: [
      Container(
        width: 220,
        color: const Color(0xFFF0EEFF),
        child: ListView(children: [
          const SizedBox(height: 20),
          _navItem(Icons.home,            'Home',          0),
          _navItem(Icons.search,          'Browse',        1),
          _navItem(Icons.my_library_books,'My Courses',    2),
          _navItem(Icons.card_membership, 'Subscriptions', 3),
          _navItem(Icons.person,          'Profile',       4),
        ]),
      ),
      Expanded(child: _buildTabContent()),
    ],
  );

  Widget _buildMobileLayout() => _buildTabContent();

  Widget _navItem(IconData icon, String label, int index) => ListTile(
    leading: Icon(
      icon,
      color: _tabIndex == index ? const Color(0xFF6C63FF) : Colors.grey,
    ),
    title: Text(
      label,
      style: TextStyle(
        color: _tabIndex == index ? const Color(0xFF6C63FF) : Colors.black87,
        fontWeight: _tabIndex == index ? FontWeight.bold : FontWeight.normal,
      ),
    ),
    selected: _tabIndex == index,
    selectedTileColor: const Color(0xFF6C63FF).withValues(alpha: 0.08),
    onTap: () => setState(() => _tabIndex = index),
  );

  Widget _buildBottomNav() => NavigationBar(
    selectedIndex: _tabIndex,
    onDestinationSelected: (i) => setState(() => _tabIndex = i),
    destinations: const [
      NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home),
        label: 'Home',
      ),
      NavigationDestination(
        icon: Icon(Icons.search_outlined),
        selectedIcon: Icon(Icons.search),
        label: 'Browse',
      ),
      NavigationDestination(
        icon: Icon(Icons.my_library_books_outlined),
        selectedIcon: Icon(Icons.my_library_books),
        label: 'My Courses',
      ),
      NavigationDestination(
        icon: Icon(Icons.card_membership_outlined),
        selectedIcon: Icon(Icons.card_membership),
        label: 'Subscribe',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline),
        selectedIcon: Icon(Icons.person),
        label: 'Profile',
      ),
    ],
  );

  Widget _buildTabContent() {
    switch (_tabIndex) {
      case 0:  return _buildHomeTab();
      case 1:  return _buildBrowseTab();
      case 2:  return _buildMyCoursesTab();
      case 3:  return _buildSubscriptionsTab();
      case 4:  return _buildProfileTab();
      default: return _buildHomeTab();
    }
  }

  // ── Home Tab ───────────────────────────────────────────────────────────────

  Widget _buildHomeTab() {
    final subs = _subStatus?.subscriptions ?? [];
    return RefreshIndicator(
      onRefresh: _loadHome,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (subs.isEmpty) _subscribeCard() else _subsSummaryCard(subs),
          const SizedBox(height: 20),
          if (_enrollments.isNotEmpty) ...[
            const Text(
              'Continue Learning',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ..._enrollments.take(3).map(_enrollmentCard),
            if (_enrollments.length > 3)
              TextButton(
                onPressed: () => setState(() => _tabIndex = 2),
                child: const Text('See all enrolled courses →'),
              ),
          ],
        ],
      ),
    );
  }

  Widget _subscribeCard() => Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    color: const Color(0xFF6C63FF),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'No active subscription',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 6),
          const Text(
            'Subscribe to access courses',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF6C63FF),
            ),
            onPressed: _goToSubscription,
            child: const Text(
              'Subscribe Now',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _subsSummaryCard(List<Subscription> subs) => Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.check_circle, color: Colors.green),
            const SizedBox(width: 8),
            Text(
              '${subs.length} Active Subscription${subs.length > 1 ? "s" : ""}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => setState(() => _tabIndex = 3),
              child: const Text('Manage'),
            ),
          ]),
          const SizedBox(height: 8),
          ...subs.map((s) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(children: [
              const Icon(Icons.circle, size: 8, color: Colors.green),
              const SizedBox(width: 8),
              Text(
                '${s.board ?? ''} · ${s.standardName ?? ''}',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(width: 8),
              Text(
                s.type == 'monthly' ? 'Monthly' : 'Yearly',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ]),
          )),
          const SizedBox(height: 6),
          TextButton.icon(
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Add another board/standard'),
            onPressed: _goToSubscription,
          ),
        ],
      ),
    ),
  );

  Widget _enrollmentCard(Enrollment e) {
    final course   = e.course;
    final title    = course?['title']  as String? ?? 'Course';
    final thumb    = course?['thumbnail'] as String?;
    final courseId = course?['id']     as int?;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: thumb != null
              ? Image.network(
            '${AppConfig.baseUrl}$thumb',
            width: 56, height: 56, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _coursePlaceholder(),
          )
              : _coursePlaceholder(),
        ),
        title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: LinearProgressIndicator(
          value: e.progress / 100,
          backgroundColor: Colors.grey.shade200,
          color: const Color(0xFF6C63FF),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
        onTap: () {
          if (courseId != null) {
            _goToCourse(courseId);
          }
        },
      ),
    );
  }

  Widget _coursePlaceholder() => Container(
    width: 56, height: 56,
    color: const Color(0xFF6C63FF).withValues(alpha: 0.15),
    child: const Icon(Icons.play_circle, color: Color(0xFF6C63FF)),
  );

  // ── Browse Tab ─────────────────────────────────────────────────────────────

  Widget _buildBrowseTab() => Column(
    children: [
      // Board chips
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _boards.map((b) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(b),
                  selected: _filterBoard == b,
                  onSelected: (_) => _browseByBoard(b),
                  selectedColor: const Color(0xFF6C63FF),
                  labelStyle: TextStyle(
                    color: _filterBoard == b ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),

      // Standard chips
      if (_standards.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _standards.map((s) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(s.name),
                    selected: _filterStdId == s.id,
                    onSelected: (_) => _browseByStandard(s.id),
                    selectedColor: Colors.teal,
                    labelStyle: TextStyle(
                      color: _filterStdId == s.id ? Colors.white : Colors.black87,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

      // Subject chips
      if (_subjects.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _filterSubId == null,
                    onSelected: (_) {
                      setState(() => _filterSubId = null);
                      _browseByStandard(_filterStdId!);
                    },
                  ),
                ),
                ..._subjects.map((s) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${s.icon ?? ''} ${s.name}'),
                      selected: _filterSubId == s.id,
                      onSelected: (_) => _browseBySubject(s.id),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),

      // Courses list
      Expanded(
        child: _loadingBrowse
            ? const Center(child: CircularProgressIndicator())
            : _filterStdId == null
            ? const Center(
          child: Text(
            'Select a board and standard to browse courses',
            style: TextStyle(color: Colors.grey),
          ),
        )
            : _browseCourses.isEmpty
            ? const Center(
          child: Text(
            'No courses available for this selection',
            style: TextStyle(color: Colors.grey),
          ),
        )
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _browseCourses.length,
          itemBuilder: (_, i) =>
              _browseCourseCard(_browseCourses[i]),
        ),
      ),
    ],
  );

  Widget _browseCourseCard(Course c) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: c.thumbnail != null
            ? Image.network(
          '${AppConfig.baseUrl}${c.thumbnail}',
          width: 56, height: 56, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _coursePlaceholder(),
        )
            : _coursePlaceholder(),
      ),
      title: Text(
        c.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${c.totalVideos} videos',
        style: const TextStyle(fontSize: 12),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14),
      onTap: () => _goToCourse(c.id),
    ),
  );

  // ── My Courses Tab ─────────────────────────────────────────────────────────

  Widget _buildMyCoursesTab() => _enrollments.isEmpty
      ? Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.school_outlined, size: 80, color: Colors.grey),
        const SizedBox(height: 16),
        const Text(
          'No enrolled courses yet',
          style: TextStyle(color: Colors.grey, fontSize: 16),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () => setState(() => _tabIndex = 1),
          child: const Text('Browse Courses'),
        ),
      ],
    ),
  )
      : RefreshIndicator(
    onRefresh: _loadHome,
    child: ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _enrollments.length,
      itemBuilder: (_, i) => _enrollmentCard(_enrollments[i]),
    ),
  );

  // ── Subscriptions Tab ──────────────────────────────────────────────────────

  Widget _buildSubscriptionsTab() {
    final subs = _subStatus?.subscriptions ?? [];
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadHome,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Active Subscriptions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (subs.isEmpty)
              const Text(
                'No active subscriptions.',
                style: TextStyle(color: Colors.grey),
              )
            else
              ...subs.map((s) {
                final end = s.endDate.split('T')[0];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.green.shade200),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.check_circle, color: Colors.green),
                    title: Text(
                      '${s.board ?? ''} · ${s.standardName ?? ''}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text('${s.type} · Expires: $end'),
                    trailing: _planBadge(s.type),
                  ),
                );
              }),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Subscribe to Another Board / Standard'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _goToSubscription,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '📌 How subscriptions work:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 6),
                  Text('• Each subscription covers one Board + Standard.'),
                  Text('• Subscribe separately for different boards or classes.'),
                  Text('• You can only enroll in courses matching your subscription.'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _planBadge(String plan) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xFF6C63FF).withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      plan,
      style: const TextStyle(
        fontSize: 11,
        color: Color(0xFF6C63FF),
        fontWeight: FontWeight.bold,
      ),
    ),
  );

  // ── Profile Tab ────────────────────────────────────────────────────────────

  Widget _buildProfileTab() => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Center(
        child: CircleAvatar(
          radius: 40,
          backgroundColor: const Color(0xFF6C63FF),
          child: Text(
            _user != null
                ? '${_user!.firstname[0]}${_user!.lastname[0]}'
                : 'U',
            style: const TextStyle(
              fontSize: 28,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Center(
        child: Text(
          _user != null ? '${_user!.firstname} ${_user!.lastname}' : '',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
      Center(
        child: Text(
          _user?.email ?? '',
          style: const TextStyle(color: Colors.grey),
        ),
      ),
      const SizedBox(height: 28),
      _profileTile(
        Icons.card_membership,
        'My Subscriptions',
            () => setState(() => _tabIndex = 3),
      ),
      _profileTile(
        Icons.my_library_books,
        'My Courses',
            () => setState(() => _tabIndex = 2),
      ),
      _profileTile(
        Icons.help_outline,
        'FAQ',
            () => context.go('/browse'),
      ),
      const Divider(height: 32),
      _profileTile(
        Icons.logout,
        'Logout',
            () {
          ApiService.clearToken();
          context.go('/auth/login');
        },
        color: Colors.red,
      ),
    ],
  );

  Widget _profileTile(
      IconData icon,
      String label,
      VoidCallback onTap, {
        Color? color,
      }) =>
      ListTile(
        leading: Icon(icon, color: color ?? const Color(0xFF6C63FF)),
        title: Text(label, style: TextStyle(color: color)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      );
}