class AddWebsiteToEventSuppliers < ActiveRecord::Migration[8.1]
  def change
    add_column :event_suppliers, :website, :string
  end
end
