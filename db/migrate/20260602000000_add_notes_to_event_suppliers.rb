class AddNotesToEventSuppliers < ActiveRecord::Migration[8.1]
  def change
    add_column :event_suppliers, :notes, :text
  end
end
