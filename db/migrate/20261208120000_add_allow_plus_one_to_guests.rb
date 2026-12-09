class AddAllowPlusOneToGuests < ActiveRecord::Migration[8.1]
  def change
    add_column :guests, :allow_plus_one, :boolean, default: false, null: false
  end
end
