class RemovePhoneNumberFromEventVenues < ActiveRecord::Migration[8.1]
  def change
    remove_column :event_venues, :phone_number, :string
  end
end
