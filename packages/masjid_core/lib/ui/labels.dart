/// The words for a rating, the same in every app.
String ratingLabel(String rating) => switch (rating) {
  'excellent' => 'ممتاز',
  'very_good' => 'جيد جداً',
  'good' => 'جيد',
  'failed' => 'لم ينجح',
  _ => 'غير محدد',
};

/// The words for a status of attendance.
String attendanceLabel(String status) => switch (status) {
  'present' => 'حاضر',
  'late' => 'متأخر',
  'absent' => 'غائب',
  'excused' => 'غياب مبرر',
  _ => status,
};
