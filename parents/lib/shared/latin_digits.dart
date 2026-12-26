/// `٠٩٩` as `099`: an Arabic keyboard types digits the server does not read.
String latinDigits(String text) => text.replaceAllMapped(
  RegExp('[٠-٩۰-۹]'),
  (match) => '${match[0]!.codeUnitAt(0) & 0xF}',
);
