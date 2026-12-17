class AddRsvpDetailsToGuests < ActiveRecord::Migration[8.1]
  def change
    add_column :guests, :email, :string
    add_column :guests, :phone, :string
    add_column :guests, :plus_one_rsvp_status, :integer, default: 0, null: false
    add_reference :guests, :plus_one_of, foreign_key: { to_table: :guests, on_delete: :cascade }, index: { unique: true }
  end
end
