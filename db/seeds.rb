# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

supplier_category_names = [
  "Accommodation",
  "Accessories",
  "Bar Service",
  "Bridal Wear",
  "Catering",
  "Coordinator",
  "Decoration & Styling",
  "DJ",
  "Entertainment",
  "Florist",
  "Gifts & Favors",
  "Grazing Table",
  "Groom Wear",
  "Guest Shuttle",
  "Hair & Makeup",
  "Host / Emcee",
  "Invitations",
  "Live Band",
  "Officiant",
  "Sound & Lighting",
  "Stationery",
  "Stylist",
  "Planner",
  "Photo Booth",
  "Photography",
  "Rings & Jewellery",
  "Transportation",
  "Videography",
  "Wedding Cake",
  "Wedding Car",
  "Other"
]

supplier_category_names.each do |name|
  SupplierCategory.find_or_create_by!(name: name) do |sc|
    sc.status = :active
  end
end

puts "Seeded #{SupplierCategory.count} supplier categories."
