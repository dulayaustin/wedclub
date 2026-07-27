class AddRsvpToGuests < ActiveRecord::Migration[8.1]
  def change
    add_column :guests, :rsvp_status, :integer, null: false, default: 0
    add_column :guests, :rsvp_at, :datetime
  end
end
