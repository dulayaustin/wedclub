class AddRsvpDetailsToGuests < ActiveRecord::Migration[8.1]
  def change
    add_column :guests, :email, :string
    add_column :guests, :phone, :string
    add_column :guests, :plus_one_first_name, :string
    add_column :guests, :plus_one_last_name, :string
    add_column :guests, :plus_one_rsvp_status, :integer, default: 0, null: false
  end
end
