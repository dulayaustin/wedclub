class ScopeSupplierCategoriesToEvents < ActiveRecord::Migration[8.1]
  def up
    # Existing supplier categories are global seed data that can't be attributed to
    # an event. Detach any references and drop them; defaults are re-seeded per event.
    execute "UPDATE event_suppliers SET supplier_category_id = NULL"
    execute "DELETE FROM supplier_categories"

    remove_index  :supplier_categories, :name
    remove_column :supplier_categories, :status
    add_reference :supplier_categories, :event, null: false, foreign_key: true
    add_index     :supplier_categories, [ :event_id, :name ], unique: true
  end

  def down
    remove_index  :supplier_categories, [ :event_id, :name ]
    remove_reference :supplier_categories, :event, foreign_key: true
    add_column    :supplier_categories, :status, :integer, null: false, default: 0
    add_index     :supplier_categories, :name, unique: true
  end
end
