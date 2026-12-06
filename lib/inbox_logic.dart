import 'models.dart';

/// عناصر «الوارد» التي تبقى: لم تنتهِ مدتها ([days] يوماً من التقاطها)
/// ولم يحفظ المستخدم نفس المحتوى في محفوظاته.
List<Item> inboxKeep(List<Item> inbox, List<Item> saved, DateTime now, int days) {
  final savedContent = {for (final e in saved) e.content};
  return [
    for (final e in inbox)
      if (now.difference(e.createdAt).inHours < days * 24 &&
          !savedContent.contains(e.content))
        e,
  ];
}

/// الأيام المتبقية قبل حذف عنصر «الوارد» (1 على الأقل ما دام ظاهراً).
int inboxDaysLeft(Item it, DateTime now, int days) {
  final left = days - now.difference(it.createdAt).inHours / 24;
  return left <= 1 ? 1 : left.ceil();
}
