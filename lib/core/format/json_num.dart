/// A whole number from the server: `12`, `12.0`, or [fallback] for none.
int asInt(Object? value, {int fallback = 0}) =>
    value is num ? value.toInt() : fallback;

int? asIntOrNull(Object? value) => value is num ? value.toInt() : null;
