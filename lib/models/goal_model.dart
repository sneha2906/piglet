class Goal {
  String name;
  double price;
  double saved;
  bool isPurchased;
  bool hasCelebrated; // <--- THIS WAS MISSING
  List<String> history;

  Goal({
    required this.name,
    required this.price,
    this.saved = 0,
    this.isPurchased = false,
    this.hasCelebrated = false, // Defaults to false
    List<String>? history,
  }) : this.history = history ?? [];
}