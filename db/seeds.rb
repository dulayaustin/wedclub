# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

# Supplier categories are now event-scoped and seeded per event on creation from
# SupplierCategory::DEFAULT_CATEGORIES (see Event#create_default_supplier_categories).
