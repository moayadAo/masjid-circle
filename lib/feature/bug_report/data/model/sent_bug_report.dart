import 'package:flutter/foundation.dart';

/// Where a report is, as far as its writer needs to know.
enum BugReportStatus {
  received('new', 'جديد'),
  inReview('in_review', 'قيد المراجعة'),
  forwarded('forwarded', 'تم تحويله'),
  duplicate('duplicate', 'مكرر'),
  closed('closed', 'مغلق'),
  unknown('', 'غير معروف');

  const BugReportStatus(this.code, this.label);
  final String code;
  final String label;

  static BugReportStatus parse(Object? code) =>
      values.firstWhere((s) => s.code == code, orElse: () => unknown);
}

/// A report the server has.
@immutable
class SentBugReport {
  const SentBugReport({
    required this.reference,
    required this.title,
    required this.status,
    required this.statusLabel,
    this.jiraKey,
    this.createdAt,
  });

  factory SentBugReport.fromJson(Map<String, dynamic> json) {
    final status = BugReportStatus.parse(json['status']);
    return SentBugReport(
      reference: json['reference'] as String,
      title: json['title'] as String? ?? '',
      status: status,
      statusLabel: json['status_label'] as String? ?? status.label,
      jiraKey: json['jira_key'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  /// `BR-12`, what the user quotes when they ask about it.
  final String reference;
  final String title;
  final BugReportStatus status;
  final String statusLabel;
  final String? jiraKey;
  final DateTime? createdAt;
}
