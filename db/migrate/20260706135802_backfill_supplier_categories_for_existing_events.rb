class BackfillSupplierCategoriesForExistingEvents < ActiveRecord::Migration[8.1]
  def up
    Event.find_each do |event|
      SupplierCategory::DEFAULT_CATEGORIES.each do |name|
        event.supplier_categories.find_or_create_by!(name: name)
      end
    end
  end

  def down
    # No-op: cannot distinguish backfilled defaults from user-created categories.
  end
end
