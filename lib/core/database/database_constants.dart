/// Konstanta nama database, tabel, kolom, dan nilai status untuk SQLite RentMDPL.
class DatabaseConstants {
  DatabaseConstants._();

  static const String databaseName = 'rent_mdpl.db';
  static const int databaseVersion = 1;
}

class TableNames {
  TableNames._();

  static const String users = 'users';
  static const String categories = 'categories';
  static const String products = 'products';
  static const String cartItems = 'cart_items';
  static const String rentals = 'rentals';
  static const String rentalItems = 'rental_items';
  static const String payments = 'payments';
}

class UserColumns {
  UserColumns._();

  static const String id = 'id';
  static const String fullName = 'full_name';
  static const String email = 'email';
  static const String phone = 'phone';
  static const String passwordHash = 'password_hash';
  static const String role = 'role';
  static const String address = 'address';
  static const String identityNumber = 'identity_number';
  static const String createdAt = 'created_at';
  static const String updatedAt = 'updated_at';
}

class CategoryColumns {
  CategoryColumns._();

  static const String id = 'id';
  static const String name = 'name';
  static const String description = 'description';
  static const String iconName = 'icon_name';
  static const String createdAt = 'created_at';
}

class ProductColumns {
  ProductColumns._();

  static const String id = 'id';
  static const String categoryId = 'category_id';
  static const String name = 'name';
  static const String description = 'description';
  static const String pricePerDay = 'price_per_day';
  static const String stock = 'stock';
  static const String imageUrl = 'image_url';
  static const String condition = 'condition';
  static const String isAvailable = 'is_available';
  static const String createdAt = 'created_at';
  static const String updatedAt = 'updated_at';
}

class CartItemColumns {
  CartItemColumns._();

  static const String id = 'id';
  static const String userId = 'user_id';
  static const String productId = 'product_id';
  static const String quantity = 'quantity';
  static const String durationDays = 'duration_days';
  static const String createdAt = 'created_at';
}

class RentalColumns {
  RentalColumns._();

  static const String id = 'id';
  static const String userId = 'user_id';
  static const String rentalCode = 'rental_code';
  static const String startDate = 'start_date';
  static const String endDate = 'end_date';
  static const String returnedAt = 'returned_at';
  static const String totalPrice = 'total_price';
  static const String lateFee = 'late_fee';
  static const String status = 'status';
  static const String notes = 'notes';
  static const String createdAt = 'created_at';
  static const String updatedAt = 'updated_at';
}

class RentalItemColumns {
  RentalItemColumns._();

  static const String id = 'id';
  static const String rentalId = 'rental_id';
  static const String productId = 'product_id';
  static const String quantity = 'quantity';
  static const String pricePerDay = 'price_per_day';
  static const String subtotal = 'subtotal';
}

class PaymentColumns {
  PaymentColumns._();

  static const String id = 'id';
  static const String rentalId = 'rental_id';
  static const String amount = 'amount';
  static const String method = 'method';
  static const String status = 'status';
  static const String proofImageUrl = 'proof_image_url';
  static const String transactionRef = 'transaction_ref';
  static const String paidAt = 'paid_at';
  static const String createdAt = 'created_at';
}

class UserRoles {
  UserRoles._();

  static const String customer = 'customer';
  static const String admin = 'admin';
}

class RentalStatus {
  RentalStatus._();

  static const String pending = 'pending';
  static const String confirmed = 'confirmed';
  static const String active = 'active';
  static const String returned = 'returned';
  static const String cancelled = 'cancelled';
}

class PaymentMethod {
  PaymentMethod._();

  static const String cash = 'cash';
  static const String transfer = 'transfer';
  static const String qris = 'qris';
  static const String ewallet = 'ewallet';
}

class PaymentStatus {
  PaymentStatus._();

  static const String unpaid = 'unpaid';
  static const String pending = 'pending';
  static const String paid = 'paid';
  static const String failed = 'failed';
  static const String refunded = 'refunded';
}
