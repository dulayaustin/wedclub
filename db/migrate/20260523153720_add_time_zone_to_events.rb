class AddTimeZoneToEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :events, :time_zone, :string, null: false, default: "Asia/Manila"
  end
end
