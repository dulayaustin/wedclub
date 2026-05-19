class AddActualCostToEventVenues < ActiveRecord::Migration[8.1]
  def change
    add_column :event_venues, :actual_cost, :decimal, precision: 10, scale: 2
  end
end
