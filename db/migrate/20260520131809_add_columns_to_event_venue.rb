class AddColumnsToEventVenue < ActiveRecord::Migration[8.1]
  def change
    add_column :event_venues, :status, :integer, null: false, default: 0
    add_column :event_venues, :booked_at, :datetime
    add_column :event_venues, :cancelled_at, :datetime
  end
end
