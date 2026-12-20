class AddLeaderToGuestGroups < ActiveRecord::Migration[8.1]
  def change
    add_reference :guest_groups, :leader, foreign_key: { to_table: :guests, on_delete: :nullify }
  end
end
