# == Schema Information
#
# Table name: supplier_categories
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  status     :integer          default("active"), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_supplier_categories_on_name  (name) UNIQUE
#
class SupplierCategory < ApplicationRecord
  enum :status, { active: 0, inactive: 1, deleted: 2 }

  validates :name, presence: true, uniqueness: { case_sensitive: false }
end
