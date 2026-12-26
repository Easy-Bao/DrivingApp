import 'package:sentry/sentry.dart';

const _requestDetailKeys = {'http.query', 'http.fragment'};

/// Keeps coordinates and search text out of crash reports. Both travel in the
/// query string, which Sentry copies into breadcrumbs, events and spans.
void hideRequestDetails(SentryOptions options) {
  options
    ..beforeBreadcrumb = _cleanBreadcrumb
    ..beforeSend = _cleanEvent
    ..beforeSendSpan = _cleanSpan;
}

Breadcrumb? _cleanBreadcrumb(Breadcrumb? breadcrumb, Hint _) {
  final data = breadcrumb?.data;
  if (breadcrumb == null || data == null) return breadcrumb;
  breadcrumb.data = {
    for (final MapEntry(:key, :value) in data.entries)
      if (!_requestDetailKeys.contains(key)) key: value,
  };
  return breadcrumb;
}

SentryEvent _cleanEvent(SentryEvent event, Hint _) {
  event.request
    ?..queryString = null
    ..fragment = null;
  return event;
}

void _cleanSpan(SentrySpanV2 span, Hint _) {
  _requestDetailKeys.forEach(span.removeAttribute);
}
