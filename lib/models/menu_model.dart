class MenuModel {
  final int id;
  final String title;
  final String? image;
  final String? asset;
  final String? route;
  final String? actionType;
  final bool? isPages;
  final String? slug;
  final int priority;
  final int? parentId;

  MenuModel({
    required this.id,
    required this.title,
    this.image,
    this.asset,
    this.route,
    this.actionType,
    this.isPages,
    this.slug,
    required this.priority,
    this.parentId,
  });

  factory MenuModel.fromJson(Map<String, dynamic> json) {
    return MenuModel(
      id: json['id'],
      title: json['title'],
      image: json['image'],
      asset: json['asset'],
      route: json['route'],
      actionType: json['action_type'],
      isPages: json['is_pages'] == 1 || json['is_pages'] == true,
      slug: json['slug'],
      priority: json['priority'] ?? 0,
      parentId: json['parent_id'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'image': image,
      'asset': asset,
      'route': route,
      'action_type': actionType,
      'is_pages': isPages,
      'slug': slug,
      'priority': priority,
      'parent_id': parentId,
    };
  }
}

/// The three menu lists of the home screen, built from the flat list the server sends.
class MenuTree {
  /// Top level menus (parent_id null), in order.
  final List<MenuModel> main;

  /// Children of the `quran_bottom_sheet` menu: the Quran editions (Per Ayat, Indonesia, ...).
  final List<MenuModel> quran;

  /// Children of the `more_menu` menu.
  final List<MenuModel> more;

  const MenuTree({required this.main, required this.quran, required this.more});

  /// Parses `data` of `GET /api/app-menus`, which is also what is saved for offline use. Returns null
  /// when it holds no usable menu. A section the list has no parent for (e.g. no `more_menu`) comes
  /// from [orElse], and menus that cannot be parsed are skipped.
  static MenuTree? fromJson(dynamic data, {required MenuTree orElse}) {
    if (data is! List) return null;

    final menus = <MenuModel>[];
    for (final item in data) {
      try {
        menus.add(MenuModel.fromJson(Map<String, dynamic>.from(item as Map)));
      } catch (_) {
        // One broken row must not hide the rest.
      }
    }
    if (menus.isEmpty) return null;
    menus.sort((a, b) => a.priority.compareTo(b.priority));

    final main = menus.where((m) => m.parentId == null).toList();
    if (main.isEmpty) return null;

    int? idOf(String actionType) {
      for (final m in main) {
        if (m.actionType == actionType) return m.id;
      }
      return null;
    }

    List<MenuModel> childrenOf(int? parentId, List<MenuModel> fallback) =>
        parentId == null
        ? fallback
        : menus.where((m) => m.parentId == parentId).toList();

    return MenuTree(
      main: main,
      quran: childrenOf(idOf('quran_bottom_sheet'), orElse.quran),
      more: childrenOf(idOf('more_menu'), orElse.more),
    );
  }
}
