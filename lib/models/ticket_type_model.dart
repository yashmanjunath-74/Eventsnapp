class TicketTypeModel {
  final String id;
  final String eventId;
  final String name;
  final double price;
  final String description;
  final List<String> benefits;
  final int maxQuantity;

  TicketTypeModel({
    required this.id,
    required this.eventId,
    required this.name,
    required this.price,
    required this.description,
    required this.benefits,
    required this.maxQuantity,
  });

  factory TicketTypeModel.fromMap(Map<String, dynamic> map) {
    return TicketTypeModel(
      id: map['id'] ?? '',
      eventId: map['event_id'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      description: map['description'] ?? '',
      benefits: List<String>.from(map['benefits'] ?? []),
      maxQuantity: map['max_quantity'] ?? 100,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'event_id': eventId,
      'name': name,
      'price': price,
      'description': description,
      'benefits': benefits,
      'max_quantity': maxQuantity,
    };
  }
}
