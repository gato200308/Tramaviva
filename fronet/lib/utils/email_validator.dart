final RegExp _emailPattern = RegExp(
  r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?)+$",
);

bool isValidEmail(String? value) {
  if (value == null) return false;
  final email = value.trim();
  return email.length <= 254 && _emailPattern.hasMatch(email);
}
