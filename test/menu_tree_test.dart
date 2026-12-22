import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/models/menu_fallback.dart';
import 'package:quran_app/models/menu_model.dart';
import 'package:quran_app/routes/app_pages.dart';

Map<String, dynamic> row(
  int id,
  String title, {
  int? parent,
  int priority = 0,
  String? action,
  String? route,
  String? slug,
}) => {
  'id': id,
  'title': title,
  'parent_id': parent,
  'priority': priority,
  'action_type': action,
  'route': route,
  'slug': slug,
  'is_pages': slug != null,
};

void main() {
  final fallback = fallbackMenuTree();

  test('every route of the built-in menus is a registered page', () {
    final registered = AppPages.routes.map((p) => p.name).toSet();
    final all = [...fallback.main, ...fallback.quran, ...fallback.more];

    for (final m in all) {
      if (m.route != null) {
        expect(registered, contains(m.route), reason: '${m.title}: ${m.route}');
      } else {
        expect(m.actionType, isNotNull, reason: '${m.title} has no target');
      }
    }
  });

  test('the built-in menus show an icon on every entry', () {
    final all = [...fallback.main, ...fallback.quran, ...fallback.more];
    for (final m in all) {
      expect(m.asset, isNotEmpty, reason: m.title);
    }
    // Quran editions: the slug is what downloaded pages are saved under.
    expect(fallback.quran.where((m) => m.isPages == true).map((m) => m.slug), [
      'id',
      'id-tajwid',
      'kata-tajwid',
      'latin-tajwid',
      'md',
      'md-tajwid',
    ]);
  });

  test('groups the flat server list into main, quran and more menus', () {
    final tree = MenuTree.fromJson([
      row(3, 'Lainnya', priority: 2, action: 'more_menu'),
      row(10, 'Mp3', parent: 3, priority: 1, route: '/quran_mp3'),
      row(
        2,
        'Indonesia',
        parent: 1,
        priority: 2,
        slug: 'id',
        route: '/quran_page',
      ),
      row(1, 'Al-Quran', priority: 1, action: 'quran_bottom_sheet'),
      row(4, 'Per Ayat', parent: 1, priority: 1, route: '/quran_list'),
    ], orElse: fallback)!;

    expect(tree.main.map((m) => m.title), ['Al-Quran', 'Lainnya']);
    expect(tree.quran.map((m) => m.title), ['Per Ayat', 'Indonesia']);
    expect(tree.more.map((m) => m.title), ['Mp3']);
    expect(tree.quran.last.slug, 'id');
  });

  test('a section the server has no parent for keeps the built-in one', () {
    final tree = MenuTree.fromJson([
      row(1, 'Infaq', priority: 1, route: '/charity'),
    ], orElse: fallback)!;

    expect(tree.main.map((m) => m.title), ['Infaq']);
    expect(tree.quran, same(fallback.quran));
    expect(tree.more, same(fallback.more));
  });

  test('an empty list or garbage gives null so the saved menus are kept', () {
    expect(MenuTree.fromJson([], orElse: fallback), isNull);
    expect(MenuTree.fromJson(null, orElse: fallback), isNull);
    expect(MenuTree.fromJson('x', orElse: fallback), isNull);
    expect(MenuTree.fromJson([1, 'a', {}], orElse: fallback), isNull);
    // Only children, no top level menu.
    expect(
      MenuTree.fromJson([row(2, 'Anak', parent: 9)], orElse: fallback),
      isNull,
    );
  });

  test('one broken row is skipped, the rest is used', () {
    final tree = MenuTree.fromJson([
      {'id': 'bukan angka', 'title': null},
      row(1, 'Dzikir', priority: 1, route: '/dzikir'),
    ], orElse: fallback)!;

    expect(tree.main.map((m) => m.title), ['Dzikir']);
  });

  test('what is saved offline parses back to the same menus', () {
    final data = [
      row(1, 'Al-Quran', priority: 1, action: 'quran_bottom_sheet'),
      row(
        2,
        'Indonesia',
        parent: 1,
        priority: 1,
        slug: 'id',
        route: '/quran_page',
      ),
    ];
    // Saved as JSON text and read back, as the home screen does.
    final restored = MenuTree.fromJson(
      (data.map((e) => MenuModel.fromJson(e).toJson()).toList()),
      orElse: fallback,
    )!;

    expect(restored.quran.single.slug, 'id');
    expect(restored.quran.single.isPages, isTrue);
  });
}
