class AddRsvpDetailsToGuests < ActiveRecord::Migration[8.1]
  def change
    add_column :guests, :email, :string
    add_column :guests, :phone, :string
    add_reference :guests, :plus_one_of, foreign_key: { to_table: :guests, on_delete: :cascade }, index: { unique: true }
  end
end
