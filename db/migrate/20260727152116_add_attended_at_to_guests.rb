class AddAttendedAtToGuests < ActiveRecord::Migration[8.1]
  def change
    add_column :guests, :attended_at, :datetime
  end
end
