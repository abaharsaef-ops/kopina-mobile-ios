
class MenuModel {
  final String menuId;
  final String menuName;
  final String description;
  final String icon;
  final String menuType;
  final String target;
  final int sortOrder;
  final bool isActive;

  const MenuModel({
    required this.menuId,
    required this.menuName,
    required this.description,
    required this.icon,
    required this.menuType,
    required this.target,
    required this.sortOrder,
    required this.isActive,
  });
}

