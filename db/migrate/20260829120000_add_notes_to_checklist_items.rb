class AddNotesToChecklistItems < ActiveRecord::Migration[8.1]
  def change
    add_column :checklist_items, :notes, :text
  end
end
