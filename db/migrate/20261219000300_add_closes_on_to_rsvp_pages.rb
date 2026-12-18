class AddClosesOnToRsvpPages < ActiveRecord::Migration[8.1]
  def change
    add_column :rsvp_pages, :closes_on, :date
  end
end
