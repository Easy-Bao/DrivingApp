import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/inbox/presentation/formatters/inbox_presenter.dart';

class InboxEmptyState extends StatelessWidget {
  const InboxEmptyState({
    super.key,
    this.isGuest = false,
    this.filter = InboxFilter.all,
    this.onResetFilter,
    this.bottomPadding = 0,
  });

  final bool isGuest;
  final InboxFilter filter;
  final VoidCallback? onResetFilter;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final IconData icon;
    final String title;
    final String description;

    if (isGuest) {
      icon = AppIcons.inbox;
      title = 'Stay up to date';
      description = 'Sign in or create an account to receive ride updates and account notifications.';
    } else {
      switch (filter) {
        case InboxFilter.all:
          icon = AppIcons.inbox;
          title = 'No notifications yet';
          description = "We'll notify you about rides and account activity.";
        case InboxFilter.unread:
          icon = AppIcons.check;
          title = 'All caught up';
          description = 'You have read all of your notifications.';
        case InboxFilter.messages:
          icon = AppIcons.messageCircle;
          title = 'No messages yet';
          description = 'Messages from your driver will appear here.';
        case InboxFilter.rides:
          icon = AppIcons.receipt;
          title = 'No ride updates yet';
          description = 'Ride updates and receipts will appear here.';
      }
    }

    return AppEmptyView(
      icon: icon,
      title: title,
      message: description,
      actionKey: const ValueKey<String>('inbox-reset-filter'),
      actionLabel: isGuest || filter == InboxFilter.all ? null : 'Show all',
      onAction: onResetFilter,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.xxl,
        AppSpacing.xxl,
        AppSpacing.xxl + bottomPadding,
      ),
    );
  }
}
