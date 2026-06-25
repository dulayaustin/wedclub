class RemoveAddressColumnsFromVenues < ActiveRecord::Migration[8.1]
  def change
    remove_column :venues, :address_line1, :text
    remove_column :venues, :address_line2, :text
    remove_column :venues, :city,          :string
    remove_column :venues, :state,         :string
    remove_column :venues, :country,       :string
  end
end
