class CreateSupplierCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :supplier_categories do |t|
      t.string  :name,   null: false
      t.integer :status, null: false, default: 0

      t.timestamps
    end

    add_index :supplier_categories, :name, unique: true
  end
end
