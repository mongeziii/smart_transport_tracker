import 'package:flutter_test/flutter_test.dart';

import 'package:smart_transport_tracker/core/navigation/app_navigation.dart';
import 'package:smart_transport_tracker/models/app_user.dart';

void main() {
  test('sanitizeRedirect allows /admin paths', () {
    expect(AppNavigation.sanitizeRedirect('/admin'), '/admin');
    expect(AppNavigation.sanitizeRedirect('/admin/reports'), '/admin/reports');
  });

  test('postAuthLocation sends admin to /admin by default', () {
    const u = AppUser(id: 'x', email: 'a@b.com', role: 'admin');
    expect(AppNavigation.postAuthLocation(user: u, redirectTarget: null), '/admin');
  });

  test('postAuthLocation admin keeps commuter deep links', () {
    const u = AppUser(id: 'x', email: 'a@b.com', role: 'admin');
    expect(
      AppNavigation.postAuthLocation(
        user: u,
        redirectTarget: '/home/planner',
      ),
      '/home/planner',
    );
  });

  test('postAuthLocation rider defaults to /home', () {
    const u = AppUser(id: 'x', email: 'a@b.com', role: 'user');
    expect(AppNavigation.postAuthLocation(user: u, redirectTarget: null), '/home');
  });
}
