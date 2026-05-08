# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

supplier_category_names = [
  "Wedding Coordinator",
  "Emcee / Host",
  "Catering",
  "Wedding Cake & Desserts",
  "Bar Service",
  "Photography",
  "Videography",
  "Photo Booth",
  "Florist",
  "Decoration & Styling",
  "Lighting & Sound",
  "Live Band",
  "DJ",
  "Hair & Makeup",
  "Bridal Wear",
  "Groom Wear",
  "Transportation",
  "Officiant",
  "Invitations & Stationery",
  "Gifts & Favors"
]

supplier_category_names.each do |name|
  SupplierCategory.find_or_create_by!(name: name) do |sc|
    sc.status = :active
  end
end

puts "Seeded #{SupplierCategory.count} supplier categories."
