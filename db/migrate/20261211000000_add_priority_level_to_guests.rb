class AddPriorityLevelToGuests < ActiveRecord::Migration[8.1]
  def change
    add_column :guests, :priority_level, :integer, default: 3
  end
end
