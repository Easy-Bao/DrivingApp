import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

IconData savedPlaceIconFromName(String iconName) {
  switch (iconName) {
    case 'house':
      return AppIcons.home;
    case 'graduation_cap':
      return AppIcons.graduationCap;
    case 'briefcase':
      return AppIcons.briefcase;
    case 'heart':
      return AppIcons.heart;
    case 'star':
      return AppIcons.star;
    case 'coffee':
      return AppIcons.coffee;
    case 'dumbbell':
      return AppIcons.dumbbell;
    case 'shopping_cart':
      return AppIcons.shoppingCart;
    case 'users':
      return AppIcons.users;
    case 'store':
      return AppIcons.store;
    case 'map_pin':
    default:
      return AppIcons.pin;
  }
}
