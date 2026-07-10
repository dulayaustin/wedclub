class RemoveNotesFromContactPeople < ActiveRecord::Migration[8.1]
  def change
    remove_column :contact_people, :notes, :text
  end
end
